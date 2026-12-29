#!/usr/bin/env python3
"""Parallax, AirDrop and glass switches: only their own keys change, and off puts back what was there."""
import os, pathlib, plistlib, re, subprocess, tempfile
CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
MAIN = r"""
#import "preference_switches.h"
#include <stdarg.h>
void log_user(const char *f, ...) { va_list a; va_start(a, f); vfprintf(stderr, f, a); va_end(a); }
static bool gRoot;
bool terminus_sbx_is_escaped(void) { return gRoot; }
bool terminus_sbx_escape(NSString **e) { return gRoot = getenv("ROOT") != NULL; }
BOOL file_access_ensure(NSString **m) { return NO; }
BOOL file_access_ensure_path(NSString *p) { return NO; }
// The real writer is covered by tests/update-blocker.
BOOL cy_preference_file_change(NSString *p, NSDictionary *c) {
    if (getenv("REFUSE") && !gRoot) return NO;
    fprintf(stderr, "WRITE\n");
    if (getenv("LOST")) return YES;
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithContentsOfFile:p] ?: [NSMutableDictionary dictionary];
    for (NSString *k in c) d[k] = c[k] == NSNull.null ? nil : c[k];
    return [d writeToFile:p atomically:YES]; }
int main(int c, char **v) { @autoreleasepool {
    CYSwitchFile f = v[1][0] == 's' ? CYSwitchFileSharing : CYSwitchFileGlobal; BOOL ok = YES;
    NSMutableDictionary *ch = [NSMutableDictionary dictionary]; NSMutableArray *keys = [NSMutableArray array];
    for (int i = 2; i < c; i++) { NSArray *p = [@(v[i]) componentsSeparatedByString:@"="]; [keys addObject:p[0]];
        if (p.count > 1) ch[p[0]] = @([p[1] boolValue]); }
    if (ch.count) ok = cy_switches_set(f, ch);
    NSDictionary *r = cy_switches_read(f, keys); NSMutableString *s = [NSMutableString string];
    for (NSString *k in keys) [s appendString:r ? [r[k] stringValue] : @"-"];
    fprintf(stderr, "RESULT %d %s\n", ok, s.UTF8String);
} }
"""
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(os.path.realpath(t)); prefs = t / "p"; prefs.mkdir()
    glob, own, share = (prefs / n for n in (".GlobalPreferences.plist", "com.apple.springboard.plist", "com.apple.sharingd.plist"))
    (t / "main.m").write_text(MAIN)
    exe = t / f"cyswitchtest{os.getpid()}"
    subprocess.run(["xcrun", "--sdk", "macosx", "clang", "-fobjc-arc", "-Wno-everything", "-DCY_SWITCH_TEST", f'-DCY_SWITCH_FOLDER=@"{prefs}"',
                    "-I", CY / "tweaks", t / "main.m", CY / "tweaks/preference_switches.m", "-framework", "Foundation", "-o", exe], check=True)
    def run(*a, **env):
        err = subprocess.run([exe, *a], capture_output=True, text=True, timeout=40, env={**os.environ, **env}).stderr
        return re.search(r"RESULT (.*)", err).group(1), err.count("WRITE")
    def load(p): return plistlib.loads(p.read_bytes())
    def save(p, d): p.write_bytes(plistlib.dumps(d))
    P, D, F = "SBDisableParallax", "SBDisableDockSpecular", "SBDisableFolderSpecular"
    LSD = {"AppleLocale": "de_DE", "SBMinimumLockscreenIdleTime": 45.0}
    try:
        save(glob, LSD); save(own, {"Other": 1})
        assert run("g", P) == ("1 0", 0)
        assert run("g", P + "=1") == ("1 1", 1); assert load(glob) == {**LSD, P: True}
        assert run("g", P + "=1") == ("1 1", 0)                       # already on: nothing written
        assert run("g", D + "=1", F + "=1") == ("1 11", 1)            # several values, one write
        assert run("g", P + "=0") == ("1 0", 1); assert load(glob) == {**LSD, D: True, F: True}   # the others stay
        assert run("g", D + "=0", F + "=0") == ("1 00", 1); assert load(glob) == LSD
        assert load(own) == {"Other": 1}
        save(glob, {**LSD, P: False})                                 # an earlier value comes back
        assert run("g", P + "=1") == ("1 1", 1); assert run("g", P + "=0") == ("1 0", 1); assert load(glob) == {**LSD, P: False}
        save(glob, {**LSD, P: True})                                  # set by another tool: off still means off
        assert run("g", P + "=0") == ("1 0", 1); assert load(glob) == LSD
        # A write that didn't last isn't reported as saved.
        assert run("g", P + "=1", LOST="1")[0] == "0 0"; assert load(glob) == LSD
        # File access refused: root access if there is any, else a failure.
        assert run("g", P + "=1", REFUSE="1")[0] == "0 0"
        assert run("g", P + "=1", REFUSE="1", ROOT="1")[0] == "1 1"; assert run("g", P + "=0")[0] == "1 0"
        # SpringBoard's own value wins, so a stuck opposite one is a failure.
        save(own, {P: True, "Other": 1}); assert run("g", P)[0] == "1 1"
        subprocess.run(["chflags", "uchg", own], check=True)
        try: assert run("g", P + "=0")[0] == "0 1"
        finally: subprocess.run(["chflags", "nouchg", own], check=True)
        # AirDrop has its own file, created if needed; the global one isn't touched.
        A = "OverrideTimeLimitEveryoneMode"
        assert run("s", A + "=1") == ("1 1", 1); assert load(share) == {A: True} and load(glob) == LSD
        save(share, {A: True, "DiscoverableMode": "Everyone"})
        assert run("s", A + "=0") == ("1 0", 1); assert load(share) == {"DiscoverableMode": "Everyone"}
        share.write_text("broken"); assert run("s", A + "=1")[0] == "0 -"; assert share.read_text() == "broken"
    finally:
        subprocess.run(["defaults", "delete", exe.name], capture_output=True)

S = (CY / "SettingsViewController.m").read_text()
i = S.index("- (NSArray<NSDictionary *> *)allTweakBundleRows\n"); rows = S[i:S.index("\n}\n", i)]
gate = rows.index("if (!file_access_applies()) return rows;")
for section in ("SectionParallax", "SectionAirDrop", "SectionLiquidGlass"):
    assert rows.index(f"@({section})") > gate, f"{section} must stay hidden before iOS 27"
i = S.index("- (NSArray<NSDictionary *> *)parallaxRows"); page = S[i:S.index("- (NSArray<NSDictionary *> *)automationBannersRows", i)]
i = S.index("- (void)runSwitchAction:"); act = S[i:S.index("\n}\n", i)]
for a in re.findall(r'@"action": @"([\w-]+)"', page): assert f'isEqualToString:@"{a}"' in act, a
assert 'if (row[@"switch"]) return;' in S      # choosing glass must not write or start anything
# Liquid Glass: switched off for now, code kept.
assert "#if CYANIDE_LIQUID_GLASS_AVAILABLE\n" in rows[gate:rows.index("@(SectionLiquidGlass)")]
assert "#define CYANIDE_LIQUID_GLASS_AVAILABLE 0" in (CY / "tweaks/preference_switches.h").read_text()
print("preference switches ok")
