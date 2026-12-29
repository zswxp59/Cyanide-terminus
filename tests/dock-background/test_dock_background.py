#!/usr/bin/env python3
"""Every Home Screen tweak is wired into all the lists, and Hide Dock Background takes away the background but never the icons, and can undo it."""
import pathlib, re, subprocess, tempfile
CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
S, M, H, P = ((CY / f).read_text() for f in ("SettingsViewController.m", "tweaks/darksword_tweaks.m", "tweaks/darksword_tweaks.h", "installer/PackageCatalog.m"))
A, B = "kSettingsDSHideNewAppDots", "kSettingsDSHideDockBackground"
assert S.count(B) == S.count(A)                                     # the same lists as a tweak that works
assert P.count("enabledKey:" + B) == 1
ids = re.search(r"typedef enum \{([^}]*)DSTweakCount", H).group(1); names = re.search(r"kDSTweakNames\[DSTweakCount\] = \{(.*?)\};", M, re.S).group(1)
assert ids.count("DSTweak") == names.count('@"')                    # one journal name each, in the same order
assert [x.strip() for x in ids.split(",")].index("DSTweakDockBackground") == re.findall(r'@"(\w+)"', names).index("dockbg")
def fn(sig):
    i = M.index("\n" + sig); return M[i:M.index("\n}\n", i) + 3]
assert "isDescendantOfView" not in re.sub(r"//.*", "", fn("static bool ds_set_dock_background_hidden(bool hidden)"))
code = fn("static uint64_t ds_root_folder_view(void)") + fn("static uint64_t ds_dock_view(void)") + fn("static void ds_log_dock_parents(uint64_t icons, uint64_t glass)") + \
       fn("static void ds_update_dock_view(uint64_t dock)") + fn("static bool ds_replace_dock_glass_view(uint64_t dock, uint64_t glass, uint64_t icons)") + fn("static bool ds_set_dock_background_hidden(bool hidden)") + \
       fn("bool darksword_tweak_hide_dock_background_in_session(void)")
STUB = r'''
#import <Foundation/Foundation.h>
#include <stdbool.h>
#define R_TIMEOUT 1
enum { DSTweakDockBackground };
enum { DOCK = 6, BG, ICONS, PLAIN };
static int hidden[10], glass[10], parent[10], hooks, marks, held; static bool iPad, modern, unknown, stuckIvar, stuckIcons;
void log_user(const char *f, ...) {}
void ds_read_class_name(uint64_t o, char *b, size_t n) { *b = 0; }
void darksword_journal_begin(int t) {}
void ds_journal_record(NSString *t, uint64_t a, uint64_t b, uint64_t c, int d, uint64_t e, uint64_t f) { if (!hooks && held == BG && !hidden[BG]) marks++; }
bool ds_force_method_zero(const char *c, const char *s) { assert((!strcmp(c, "UIView") && strstr(s, "sbh_applyDockGlass")) || (!strcmp(c, "SBDockView") && !strcmp(s, "_applyGlass"))); hooks++; return true; }
uint64_t r_class(const char *n) { return 1; }
bool r_is_objc_ptr(uint64_t p) { return p != 0; }
bool r_last_main_ok(void) { return true; }
uint64_t ds_ivar_name_ptr(const char *n) { assert(!strcmp(n, "_glassView")); return 99; }
uint64_t ds_object_class(uint64_t o) { assert(o == DOCK); return 1; }
uint64_t r_dlsym_call(int t, const char *f, uint64_t a, uint64_t b, uint64_t c, uint64_t d, uint64_t e, uint64_t g, uint64_t h, uint64_t i) {
    if (!strcmp(f, "class_getInstanceVariable")) return unknown ? 0 : 50;
    if (!strcmp(f, "object_getIvar")) { assert(a == DOCK && b == 50); return held; }
    assert(!strcmp(f, "object_setIvarWithStrongDefault") && a == DOCK && b == 50 && c);
    assert(parent[held]);                                           // the old view must outlive the swap
    if (!stuckIvar) held = (int)c; return 0; }
bool r_responds_main(uint64_t o, const char *s) { return !(iPad && !strcmp(s, "dockView")) && !(!modern && !strcmp(s, "_applyGlass")); }
uint64_t r_msg2_main(uint64_t o, const char *s, uint64_t a, uint64_t b, uint64_t c, uint64_t d) {
    if (!strcmp(s, "dockView")) return DOCK;
    if (!strcmp(s, "backgroundView")) { assert(o == DOCK); return held; }
    if (!strcmp(s, "dockListView")) return ICONS;
    if (!strcmp(s, "superview")) return parent[o];
    if (!strcmp(s, "new")) return PLAIN;
    if (!strcmp(s, "addSubview:")) { if (!(stuckIcons && a == ICONS)) parent[a] = (int)o; return 0; }
    if (!strcmp(s, "removeFromSuperview")) { assert(parent[ICONS] != (int)o); parent[o] = 0; return 0; }     // never with the icons inside
    if (!strcmp(s, "setHidden:")) { assert(o == BG && !modern); hidden[BG] = (int)a; return 0; }
    if (!strcmp(s, "isHidden")) return hidden[o];
    if (!strcmp(s, "_applyGlass")) { assert(o == DOCK); if (!hooks) glass[held] = 1; return 0; }
    if (!strncmp(s, "_update", 7) || strstr(s, "ayout")) { assert(o == DOCK); return 0; }
    return o + 1; }
static void reset(bool m) { memset(hidden, 0, sizeof hidden); memset(glass, 0, sizeof glass); memset(parent, 0, sizeof parent);
    glass[BG] = 1; held = BG; parent[BG] = DOCK; parent[ICONS] = m ? BG : DOCK; hooks = marks = 0; modern = m; unknown = stuckIvar = stuckIcons = iPad = false; }
static bool shown(void) { return parent[ICONS] == held && parent[held] == DOCK && !hidden[held]; }
'''
MAIN = r'''
int main(void) {
    reset(true);                                                     // iOS 27
    assert(darksword_tweak_hide_dock_background_in_session() && marks == 1 && hooks == 2 + CYANIDE_LIQUID_GLASS_AVAILABLE);
    assert(held == PLAIN && shown() && !glass[PLAIN] && !parent[BG]);   // icons on a plain view, the glass one gone
    hooks = 0;                                                       // the undo restores the methods first
    assert(ds_set_dock_background_hidden(false) && glass[PLAIN] && shown());
    reset(true); unknown = true;   assert(!darksword_tweak_hide_dock_background_in_session() && held == BG && shown());
    reset(true); stuckIvar = true; assert(!darksword_tweak_hide_dock_background_in_session() && held == BG && shown());
    reset(true); stuckIcons = true; assert(!darksword_tweak_hide_dock_background_in_session() && held == BG && shown());
    reset(false);                                                    // earlier iOS
    assert(darksword_tweak_hide_dock_background_in_session() && hidden[BG] && !hidden[ICONS] && !hooks && held == BG);
    assert(ds_set_dock_background_hidden(false) && !hidden[BG]);
    reset(true); iPad = true; assert(!darksword_tweak_hide_dock_background_in_session() && shown());
    puts("dock background ok"); }
'''
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(t)
    (t / "m.m").write_text(STUB + code + MAIN)
    for glass in (0, 1):   # the _applyGlass hook comes back with the Liquid Glass settings
        subprocess.run(["xcrun", "clang", "-Wno-everything", f"-DCYANIDE_LIQUID_GLASS_AVAILABLE={glass}", "-include", "assert.h", "-framework", "Foundation", t / "m.m", "-o", t / "t"], check=True)
        subprocess.run([t / "t"], check=True, stdout=subprocess.PIPE)
undo = M[M.index("bool darksword_tweak_undo_in_session("):]
assert undo.index("method_setImplementation") < undo.index("ds_set_dock_background_hidden(false)")
assert "if (!ds_set_dock_background_hidden(false)) return false;" in undo[:undo.index("removeObjectForKey:me")]
print("dock background ok")
