#!/usr/bin/env python3
"""Applying one queued tweak runs only that tweak and leaves the rest of the queue alone."""
import pathlib, subprocess, tempfile
D = pathlib.Path(__file__).resolve().parents[2] / "Cyanide/installer"
Q, V, P = ((D / f).read_text() for f in ("PackageQueue.m", "QueueReviewViewController.m", "InstallProgressViewController.m"))
def method(src, sig):
    i = src.index(sig + "\n{"); return src[i:src.index("\n}\n", i) + 3]
CODE = method(Q, "- (BOOL)commitOnlyPackage:(Package *)package") + method(Q, "- (Package *)packageInArray:(NSArray<Package *> *)array matching:(Package *)package")
assert "keepsQueueOpen = YES" in method(V, "- (void)applyOnly:(Package *)pkg")
done = method(P, "- (void)didTapDone")
assert done.index("keepsQueueOpen && [PackageQueue sharedQueue].pendingCount > 0") < done.index("removeObjectAtIndex")
STUB = r'''
#import <Foundation/Foundation.h>
#include <assert.h>
typedef enum { PackageInstallKindToggle, PackageInstallKindRepoTweak } PackageInstallKind;
typedef enum { PackageQueueIntentNone, PackageQueueIntentInstall, PackageQueueIntentUninstall } PackageQueueIntent;
static BOOL running; BOOL settings_run_in_flight(void) { return running; }
@interface Package : NSObject @property PackageInstallKind kind; @property (copy) NSString *enabledKey, *identifier; @property BOOL isInstallDisabled, on; @end
@implementation Package
- (BOOL)applyCommittedState:(BOOL)s { self.on = s; return YES; }
@end
static Package *pkg(NSString *n) { Package *p = [Package new]; p.identifier = n; p.enabledKey = n; return p; }
@interface Queue : NSObject
@property (strong) NSMutableArray *installs, *uninstalls; @property BOOL isCommitting, awaitingRunCompletion; @property (copy) NSSet *runOnlyKeys, *ran;
@end
@implementation Queue
- (PackageQueueIntent)intentForPackage:(Package *)p { return [self packageInArray:self.uninstalls matching:p] ? PackageQueueIntentUninstall : [self packageInArray:self.installs matching:p] ? PackageQueueIntentInstall : PackageQueueIntentNone; }
- (void)notifyChange {}
- (void)finishCommitRunningActions:(BOOL)r allApplied:(BOOL)a { assert(r && a); self.ran = self.runOnlyKeys; self.runOnlyKeys = nil; }
'''
MAIN = r'''
@end
int main(void) { @autoreleasepool {
    Queue *q = [Queue new]; Package *a = pkg(@"a"), *b = pkg(@"b"), *c = pkg(@"c"), *active = pkg(@"d"); c.on = active.on = YES;
    q.installs = [@[a, b] mutableCopy]; q.uninstalls = [@[c] mutableCopy];
    assert([q commitOnlyPackage:pkg(@"a")] && [q.ran isEqual:[NSSet setWithObject:@"a"]]);
    assert([q.installs isEqual:@[b]] && [q.uninstalls isEqual:@[c]] && !b.on && c.on);     // the rest is untouched
    assert(![q commitOnlyPackage:b]); q.isCommitting = NO;                                 // one run at a time
    running = YES; assert(![q commitOnlyPackage:b] && q.installs.count == 1); running = NO;
    assert([q commitOnlyPackage:c] && !c.on && q.uninstalls.count == 0 && [q.installs isEqual:@[b]]); q.isCommitting = NO;   // a queued removal turns it off
    assert([q commitOnlyPackage:active] && active.on && [q.ran isEqual:[NSSet setWithObject:@"d"]]); q.isCommitting = NO;   // already active: again
    Package *repo = pkg(@"r"); repo.kind = PackageInstallKindRepoTweak; assert(![q commitOnlyPackage:repo]);
    b.isInstallDisabled = YES; assert(![q commitOnlyPackage:b] && !b.on && !q.isCommitting);
} }
'''
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(t); (t / "m.m").write_text(STUB + CODE + MAIN)
    subprocess.run(["xcrun", "clang", "-fobjc-arc", "-Wno-everything", "-framework", "Foundation", t / "m.m", "-o", t / "t"], check=True)
    subprocess.run([t / "t"], check=True)
print("queue apply one ok")
