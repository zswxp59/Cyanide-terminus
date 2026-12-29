#!/usr/bin/env python3
"""Lock Screen Duration saves one key and leaves the others alone, also where iOS blocks SpringBoard's file."""
import os, pathlib, plistlib, subprocess, tempfile
CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
MAIN = """
#import "lock_duration.h"
#include <stdarg.h>
void log_user(const char *f, ...) { va_list a; va_start(a, f); vfprintf(stderr, f, a); va_end(a); }
bool terminus_sbx_is_escaped(void) { return false; }
bool terminus_sbx_escape(NSString **e) { return getenv("ROOT") != NULL; }
// The real one is covered by tests/update-blocker.
BOOL cy_preference_file_set(NSString *p, NSString *k, id v) {
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithContentsOfFile:p] ?: [NSMutableDictionary dictionary];
    d[k] = v; return [d writeToFile:p atomically:YES]; }
BOOL file_access_ensure(NSString **m) { return NO; }
BOOL file_access_ensure_path(NSString *p) { return NO; }
int main(int c, char **v) { @autoreleasepool {
    long long s = -1; BOOL ok = YES;
    if (c > 1) ok = cy_lock_duration_set(atoll(v[1]));
    BOOL read = cy_lock_duration_read(&s);
    fprintf(stderr, "RESULT %d %d %lld\\n", ok, read, s);
} }
"""
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(os.path.realpath(t))
    prefs = t / "Library/Preferences"; prefs.mkdir(parents=True)
    plist = prefs / "com.apple.springboard.plist"
    (t / "main.m").write_text(MAIN)
    subprocess.run(["xcrun", "--sdk", "macosx", "clang", "-fobjc-arc", "-Wno-nullability-completeness", "-DCY_LSD_TEST", f'-DCY_LSD_HOME=@"{t}"', f'-DCY_LSD_MANAGED=@"{t}/managed"',
                    "-I", CY / "tweaks", t / "main.m", CY / "tweaks/lock_duration.m", "-framework", "Foundation", "-o", t / "t"], check=True)
    def run(*a, root=False):
        env = {**os.environ, **({"ROOT": "1"} if root else {})}
        out = subprocess.run([t / "t", *a], capture_output=True, text=True, timeout=40, env=env).stderr
        return [l for l in out.splitlines() if l.startswith("RESULT")][0].split()[1:]
    assert run("30")[0] == "0"                    # no file to open: refused, nothing created
    assert not plist.exists()
    plist.write_bytes(plistlib.dumps({"Other": "kept"}))
    assert run() == ["1", "1", "0"]
    assert run("45") == ["1", "1", "45"]
    assert plistlib.loads(plist.read_bytes()) == {"Other": "kept", "SBMinimumLockscreenIdleTime": 45.0}
    assert run("45") == ["1", "1", "45"]
    assert run("0") == ["1", "1", "0"]            # removed, not stored as 0
    assert plistlib.loads(plist.read_bytes()) == {"Other": "kept"}
    managed = t / "managed/com.apple.springboard.plist"; managed.parent.mkdir()
    def log(*a):
        return subprocess.run([t / "t", *a], capture_output=True, text=True, timeout=40, env={**os.environ, "ROOT": "1"}).stderr
    glob = prefs / ".GlobalPreferences.plist"
    glob.write_bytes(plistlib.dumps({"AppleLocale": "de_DE"}))
    flag = lambda f: subprocess.run(["chflags", f, plist], check=True)
    own = plist.read_bytes()
    flag("uchg")                                  # readable, but nothing may change or replace it, as on 27.2.1
    try:
        out = log("50")
        assert "global settings: saved" in out and "RESULT 1 1 50" in out, out
        assert plistlib.loads(glob.read_bytes()) == {"AppleLocale": "de_DE", "SBMinimumLockscreenIdleTime": 50.0}
        assert plist.read_bytes() == own and not managed.exists()
        assert "RESULT 1 1 0" in log("0")         # removed again, the rest stays
        assert plistlib.loads(glob.read_bytes()) == {"AppleLocale": "de_DE"}
        assert "RESULT 1 1 40" in log("40")
    finally:
        flag("nouchg")
    # The own file works again: the value moves there, and none stays behind.
    assert run("70", root=True) == ["1", "1", "70"]
    assert plistlib.loads(glob.read_bytes()) == {"AppleLocale": "de_DE"}
    # The own file wins, so a value stuck in it must not be reported as replaced.
    flag("uchg")
    try:
        assert "RESULT 0 1 70" in log("20")
        assert plistlib.loads(glob.read_bytes()) == {"AppleLocale": "de_DE"}
    finally:
        flag("nouchg")
    # Nothing readable: refused.
    plist.chmod(0)
    assert "RESULT 0" in log("60")
    plist.chmod(0o600)
    # A managed value of a beta build doesn't outlive a new save.
    managed.write_bytes(plistlib.dumps({"SBMinimumLockscreenIdleTime": 45.0, "Other": 1}))
    assert run("80", root=True) == ["1", "1", "80"]
    assert plistlib.loads(managed.read_bytes()) == {"Other": 1}
print("lock duration ok")
