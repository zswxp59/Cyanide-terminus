#!/usr/bin/env python3
"""Hide Page Dots is in every tweak list, hides only the dots (never the control the Search button needs) and can undo it."""
import pathlib, re, subprocess, tempfile
CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
S, M, H, P = ((CY / f).read_text() for f in ("SettingsViewController.m", "tweaks/darksword_tweaks.m", "tweaks/darksword_tweaks.h", "installer/PackageCatalog.m"))
assert S.count("kSettingsDSHidePageDots") == S.count("kSettingsDSHideDockBackground")
assert len(re.findall(r"\bhidePageDots\b", S)) == len(re.findall(r"\bhideDockBackground\b", S))
assert P.count("enabledKey:kSettingsDSHidePageDots") == 1
ids = [x.strip() for x in re.search(r"typedef enum \{([^}]*)DSTweakCount", H).group(1).split(",")]
names = re.findall(r'@"(\w+)"', re.search(r"kDSTweakNames\[DSTweakCount\] = \{(.*?)\};", M, re.S).group(1))
assert ids.index("DSTweakPageDots") == names.index("pagedots")
line = re.search(r'printf\("(\[DST\] apply [^"]*)",(.*?)\);', S, re.S); assert line[1].count("%d") == line[2].count(",") + 1
def fn(sig):
    i = M.index("\n" + sig); return M[i:M.index("\n}\n", i) + 3]
undo = fn("bool darksword_tweak_undo_in_session(DSTweak tweak)")
assert "tweak == DSTweakPageDots && entries.count" in undo and "if (!ds_set_page_dots_hidden(false)) return false;" in undo
STUB = r"""
#import <Foundation/Foundation.h>
#include <stdbool.h>
enum { DSTweakPageDots };
enum { ROOT = 6, ACC, DOTS, LAYER, OURS, THEIRS, NAME, OTHER };
static int hidden, marks, mask, named; static bool old, odd;
uint64_t r_nsstr_retained(const char *s) { return NAME; }
void log_user(const char *f, ...) {}
void ds_read_class_name(uint64_t o, char *b, size_t n) { strlcpy(b, odd ? "UIView" : "_UIPageControlIndicatorContentView", n); }
void darksword_journal_begin(int t) { assert(t == DSTweakPageDots); }
void ds_journal_record(NSString *t, uint64_t a, uint64_t b, uint64_t c, int d, uint64_t e, uint64_t f) { if (!mask) marks++; }
uint64_t r_class(const char *n) { return 1; }
bool r_is_objc_ptr(uint64_t p) { return p != 0; }
bool r_last_main_ok(void) { return true; }
bool r_responds_main(uint64_t o, const char *s) { return !old; }
uint64_t r_msg2_main(uint64_t o, const char *s, uint64_t a, uint64_t b, uint64_t c, uint64_t d) {
    if (!strcmp(s, "rootFolderView")) return ROOT;
    if (!strcmp(s, "scrollAccessoryView")) { assert(o == ROOT); return ACC; }
    if (!strcmp(s, "_pageIndicatorsView")) { assert(o == ACC); return DOTS; }
    if (!strcmp(s, "setHidden:")) { assert(o == DOTS && !a); hidden = 0; return 0; }     // never hidden: that ends the swipe
    assert(!strstr(s, "lpha") && !strstr(s, "pacity") && !strstr(s, "Interaction"));
    if (!strcmp(s, "layer")) { assert(o == DOTS); return LAYER; }
    if (!strcmp(s, "mask")) return mask;
    if (!strcmp(s, "setMask:")) { assert(o == LAYER && (!a || named)); mask = (int)a; return 0; }
    if (!strcmp(s, "new")) return OURS;
    if (!strcmp(s, "setName:")) { assert(o == OURS); named = 1; return 0; }
    if (!strcmp(s, "name")) return o == OURS ? NAME : OTHER;
    if (!strcmp(s, "isEqualToString:")) return o == a;
    if (!strcmp(s, "release")) return 0;
    return 2; }
"""
MAIN = r"""
int main(void) {
    hidden = 1;                                                      // left by the first test build
    assert(darksword_tweak_hide_page_dots_in_session() && mask == OURS && !hidden && marks == 1);
    assert(darksword_tweak_hide_page_dots_in_session() && mask == OURS);     // again
    assert(ds_set_page_dots_hidden(false) && !mask);
    assert(ds_set_page_dots_hidden(false) && !mask);
    mask = THEIRS; assert(!darksword_tweak_hide_page_dots_in_session() && mask == THEIRS);
    assert(ds_set_page_dots_hidden(false) && mask == THEIRS); mask = 0;
    odd = true; assert(!darksword_tweak_hide_page_dots_in_session() && !mask); odd = false;
    old = true; assert(!darksword_tweak_hide_page_dots_in_session() && !mask);
    puts("page dots ok"); }
"""
code = fn("static uint64_t ds_root_folder_view(void)") + fn("static bool ds_set_view_masked(uint64_t view, bool masked)") + fn("static bool ds_set_page_dots_hidden(bool hidden)") + fn("bool darksword_tweak_hide_page_dots_in_session(void)")
with tempfile.TemporaryDirectory() as tmp:
    pathlib.Path(tmp, "t.m").write_text("#include <assert.h>\n" + STUB + code + MAIN)
    subprocess.run(["clang", "-w", "-fobjc-arc", "-framework", "Foundation", f"{tmp}/t.m", "-o", f"{tmp}/t"], check=True)
    raise SystemExit(subprocess.run([f"{tmp}/t"]).returncode)
