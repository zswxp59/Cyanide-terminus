#!/usr/bin/env python3
"""Tapping a queued tweak opens its settings, or its package page when it has none."""
import pathlib, subprocess, tempfile
SRC = (pathlib.Path(__file__).resolve().parents[2] / "Cyanide/installer/QueueReviewViewController.m").read_text()
i = SRC.index("- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:"); METHOD = SRC[i:SRC.index("\n}\n", i) + 3]
assert SRC.count("UITableViewCellAccessoryDisclosureIndicator") == 1
DETAIL = (pathlib.Path(__file__).resolve().parents[2] / "Cyanide/installer/PackageDetailViewController.m").read_text()
cancel = DETAIL[DETAIL.index('title = @"Cancel";'):]
assert "secondaryLabelColor" not in cancel[:cancel.index("} else if")]   # grey reads as disabled
STUB = r'''
#import <Foundation/Foundation.h>
#include <assert.h>
@interface UIViewController : NSObject @property (strong) id opened; @end
@implementation UIViewController @end
@interface Package : NSObject @property NSInteger settingsSection; @property BOOL isInstallDisabled; @property (copy) NSString *name; @end
@implementation Package @end
@interface SettingsViewController : UIViewController @end
@implementation SettingsViewController
- (instancetype)initWithUnderlyingSection:(NSInteger)s bundleTitle:(NSString *)t { self = [super init]; self.opened = [NSString stringWithFormat:@"%ld %@", (long)s, t]; return self; }
@end
@interface PackageDetailViewController : UIViewController @end
@implementation PackageDetailViewController
- (instancetype)initWithPackage:(Package *)p { self = [super init]; self.opened = p; return self; }
@end
@interface Nav : NSObject @property (strong) UIViewController *top; @end
@implementation Nav - (void)pushViewController:(UIViewController *)v animated:(BOOL)a { self.top = v; } @end
@interface NSIndexPath (Rows) @property (readonly) NSInteger row, section; @end
@implementation NSIndexPath (Rows) - (NSInteger)row { return [self indexAtPosition:1]; } - (NSInteger)section { return [self indexAtPosition:0]; } @end
@interface UITableView : NSObject @end
@implementation UITableView - (void)deselectRowAtIndexPath:(id)p animated:(BOOL)a {} @end
@interface Queue : NSObject @property (strong) Nav *navigationController; @property (copy) NSArray *list; @end
@implementation Queue
- (NSArray<Package *> *)packagesForSection:(NSInteger)s { return self.list; }
'''
MAIN = r'''
@end
int main(void) { @autoreleasepool {
    Package *a = [Package new], *b = [Package new], *c = [Package new];
    a.settingsSection = 7; a.name = @"StatBar"; b.settingsSection = NSIntegerMax; c.settingsSection = 7; c.isInstallDisabled = YES;
    Queue *q = [Queue new]; q.navigationController = [Nav new]; q.list = @[a, b, c];
    UIViewController *(^tap)(NSUInteger) = ^(NSUInteger row) {
        NSUInteger p[2] = {0, row}; q.navigationController.top = nil;
        [q tableView:[UITableView new] didSelectRowAtIndexPath:[NSIndexPath indexPathWithIndexes:p length:2]];
        return q.navigationController.top; };
    assert([tap(0).opened isEqual:@"7 StatBar"]);
    assert(tap(1).opened == b);
    assert(tap(2).opened == c);
    assert(tap(3) == nil);      // the row was applied or cleared meanwhile
} }
'''
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(t); (t / "m.m").write_text(STUB + METHOD + MAIN)
    subprocess.run(["xcrun", "clang", "-fobjc-arc", "-Wno-everything", "-framework", "Foundation", t / "m.m", "-o", t / "t"], check=True)
    subprocess.run([t / "t"], check=True)
print("queue configure ok")
