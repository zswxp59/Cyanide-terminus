#!/usr/bin/env python3
"""iOS 27: the app picker falls back to the apps in the Home Screen layout."""
import re, subprocess, tempfile
from pathlib import Path
CY = Path(__file__).resolve().parents[2] / "Cyanide"
SRC = (CY / "FBAppContainers.m").read_text()
def cut(head): return re.search(re.escape(head) + r".*?\n}\n", SRC, re.S)[0]
MAIN = r"""
#import <Foundation/Foundation.h>
enum { FBContainerKindData = 1 };
@interface FBAppContainer : NSObject
@property int kind; @property (copy) NSString *identifier, *displayName; @property BOOL systemApp; @property id icon;
@end
@implementation FBAppContainer @end
static id fb_app_icon(NSString *p, NSString *b) { return nil; }
""" + cut("static void fb_collect_layout_apps(") + cut("NSArray<FBAppContainer *> *fb_home_screen_apps(void)") + r"""
static void save(NSString *name, id plist) {
    [[NSPropertyListSerialization dataWithPropertyList:plist format:200 options:0 error:nil] writeToFile:[@"ROOT" stringByAppendingPathComponent:name] atomically:YES]; }
int main(void) { @autoreleasepool {
    assert(fb_home_screen_apps().count == 0);                      // nothing readable: empty, no crash
    save(@"DesiredIconState.plist", @{ @"buttonBar": @[ @"com.apple.mobilesafari" ] });
    assert(fb_home_screen_apps().count == 1);
    save(@"IconState.plist", @{ @"buttonBar": @[ @"com.apple.mobilephone" ], @"ignored": @[ @"org.library.only" ],
        @"iconLists": @[ @[ @"net.whatsapp.WhatsApp", @"0123456789ABCDEF0123456789ABCDEF",
            @{ @"iconType": @"custom", @"elements": @[ @{ @"containerBundleIdentifier": @"com.widget.app" } ] } ],
          @[ @{ @"listType": @"folder", @"displayName": @"My.Folder", @"iconLists": @[ @[ @"com.in.folder", @"net.whatsapp.WhatsApp" ] ] } ] ] });
    NSArray *ids = [fb_home_screen_apps() valueForKey:@"identifier"];
    NSArray *want = @[ @"com.apple.mobilephone", @"net.whatsapp.WhatsApp", @"com.in.folder", @"org.library.only" ];
    assert([ids isEqual:want]);
    assert([fb_home_screen_apps()[0] systemApp] && ![fb_home_screen_apps()[1] systemApp]);
} return 0; }
"""
with tempfile.TemporaryDirectory() as d:
    p = Path(d); (p / "t.m").write_text("#include <assert.h>\n" + MAIN.replace("/private/var/mobile/Library/SpringBoard", d).replace("ROOT", d))
    subprocess.run(["clang", "-w", "-fobjc-arc", "-framework", "Foundation", str(p / "t.m"), "-o", str(p / "t")], check=True)
    subprocess.run([str(p / "t")], check=True, stdout=subprocess.DEVNULL)
picker = (CY / "AppPickerViewController.m").read_text()
assert "if (!found.count) found = fb_home_screen_apps();" in picker
print("app picker ok")
