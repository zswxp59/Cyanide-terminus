#!/usr/bin/env python3
"""The update blocker runs on real files here: it keeps other settings and can be undone."""
import os, pathlib, plistlib, subprocess, tempfile
ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "Cyanide/tweaks/update_blocker.m"
STUBS = r'''
#import <Foundation/Foundation.h>
#include <stdbool.h>
#include <sys/stat.h>
extern int gFailWrites;
void log_user(const char *f, ...) { va_list a; va_start(a, f); vfprintf(stderr, f, a); va_end(a); }
bool terminus_sbx_escape(NSString **e) { return true; }
bool terminus_sbx_is_escaped(void) { return !getenv("NOROOT"); }
int vnode_apfs_chmod(const char *p, mode_t m) { return chmod(p, m & 07777); }
int vnode_apfs_chown(const char *p, uid_t u, gid_t g) { return -1; }
'''
MAIN = r'''
int main(int c, char **v) { @autoreleasepool {
    if (c == 3 && !strcmp(v[1], "client")) { printf("%d", cy_update_notice_is_update_client(@(v[2]))); return 0; }
    if (c == 5 && !strcmp(v[1], "set")) { printf("%d", cy_preference_file_set(@(v[2]), @(v[3]), v[4][0] == '-' ? nil : @(atof(v[4])))); return 0; }
    if (c == 4 && !strcmp(v[1], "change")) { printf("%d", cy_preference_file_change(@(v[2]), @{ @(v[3]): @YES, @"Gone": NSNull.null })); return 0; }
    if (c == 3) { NSString *e = nil;
        printf("%d ", cy_update_notices_set_hidden(v[2][0] == 'h', &e)); printf("%d", cy_update_notices_hidden()); return 0; }
    for (int i = 1; i < c; i++) { NSString *e = nil; printf("%d", cy_update_block_set(atoi(v[i]), &e)); }
    for (NSString *p in cy_update_block_files()) printf(" %ld", (long)cy_update_block_read_file(p));
    for (NSString *p in cy_update_block_files()) fprintf(stderr, "%lu ", (unsigned long)cy_update_block_other_settings(p).count);
    printf(" pending=%d", [NSUserDefaults.standardUserDefaults dictionaryForKey:kUBFolderKey] != nil);
} }'''
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(t).resolve()
    user, managed = t / "user/a.plist", t / "managed/mobile/a.plist"
    code = SRC.read_text().replace("/private/var/mobile/Library/Preferences/com.apple.MobileAsset.plist", str(user)) \
        .replace("/private/var/Managed Preferences/mobile/com.apple.MobileAsset.plist", str(managed))
    service = t / "service/s.plist"
    code = code.replace("/private/var/mobile/Library/Preferences/com.apple.softwareupdateservicesd.plist", str(service))
    code = "\n".join(l for l in code.split("\n") if not l.startswith('#import "../'))
    for h in ("update_blocker.h", "file_protection.h"): (t / h).write_text((ROOT / "Cyanide/tweaks" / h).read_text())
    # macOS has no data-protection classes: treat every file as having the wanted one.
    code = code.replace('#import "file_protection.h"', STUBS + "static int cy_protection_class_of(const char *p) { return 4; }\n"
        "#define open_dprotected_np(p, f, c, d, m) open(p, f, m)\n#include <fcntl.h>\n#include <unistd.h>\n")
    code = code.replace("fcntl(fd, F_GETPROTECTIONCLASS)", "4")
    (t / "m.m").write_text(code + MAIN)
    subprocess.run(["xcrun", "clang", "-Wno-everything", "-fobjc-arc", "-framework", "Foundation", t / "m.m", "-o", t / "ubtest"], check=True)
    def run(*levels):
        return subprocess.run([t / "ubtest", *map(str, levels)], capture_output=True, text=True, check=True).stdout
    def load(p): return plistlib.loads(p.read_bytes())
    def reset(u=None, m=None, mode=0o755):
        for p, d in ((user, u), (managed, m)):
            p.parent.mkdir(parents=True, exist_ok=True); p.parent.chmod(0o755)
            for f in p.parent.iterdir(): f.unlink()
            if d is not None: p.write_bytes(plistlib.dumps(d)); p.chmod(0o640)
        managed.parent.chmod(mode)
    URL, AUD = "MobileAssetServerURL-com.apple.MobileAsset.SoftwareUpdate", "MobileAssetAssetAudience"
    try:
        one = managed.parent / "b.plist"                          # one value in any preference file
        reset()
        assert run("set", one, "K", 45) == "1"; assert load(one) == {"K": 45}
        assert run("set", one, "K", 60) == "1"; assert run("set", one, "K", "-") == "1"; assert not one.exists()
        one.write_bytes(plistlib.dumps({"K": 5, "Other": 1}))
        assert run("set", one, "K", "-") == "1"; assert load(one) == {"K": 5, "Other": 1}   # not Cyanide's: kept
        assert run("set", one, "K", 45) == "1"; assert load(one) == {"K": 45, "Other": 1}
        assert run("set", one, "K", "-") == "1"; assert load(one) == {"K": 5, "Other": 1}
        one.write_bytes(plistlib.dumps({"Gone": 1, "Other": 1}))    # several values at once, no backup kept
        assert run("change", one, "K") == "1"; assert load(one) == {"K": True, "Other": 1}
        one.unlink(); assert run("change", one, "K") == "1"; assert load(one) == {"K": True}
        one.write_text("broken"); assert run("change", one, "K") == "0"; assert one.read_text() == "broken"
        one.unlink(); managed.parent.chmod(0o555); os.environ["NOROOT"] = "1"   # no root: never opens a closed folder
        assert run("change", one, "K") == "0"; assert managed.parent.stat().st_mode & 0o777 == 0o555
        del os.environ["NOROOT"]; assert run("change", one, "K") == "1"; assert managed.parent.stat().st_mode & 0o777 == 0o555
        managed.parent.chmod(0o755)
        reset()                                                   # no files: created, then removed again
        assert run(1) == "1 1 1 pending=0"; assert AUD not in load(user)
        assert run(2) == "1 2 2 pending=0"; assert load(managed)[AUD] == "null"
        assert run(1) == "1 1 1 pending=0"                        # weaker again drops the audience
        assert run(0) == "1 0 0 pending=0"; assert not user.exists() and not managed.exists()
        beta = {URL: "https://mesu.example/seed", AUD: "beta", "Other": 5}
        reset({"Mine": True}, beta)                               # a beta profile and other settings survive
        # A leftover block of another tool is named, and Allow Updates Again removes it.
        subprocess.run(["defaults", "delete", "ubtest"], capture_output=True)
        def others(): return subprocess.run([t / "ubtest"], capture_output=True, text=True).stderr.split()[-2:]
        assert others() == ["0", "2"]                             # the profile shows up in the status
        run(1, 2, 2); assert others() == ["0", "0"]; assert load(user)["Mine"] is True and load(managed)["Other"] == 5 and load(managed)[URL] == "null"
        assert managed.stat().st_mode & 0o777 == 0o640
        run(0); assert load(user) == {"Mine": True} and load(managed) == beta
        run(2); d = load(managed); d[AUD] = "new"; managed.write_bytes(plistlib.dumps(d))
        run(0); assert load(managed) == {**beta, AUD: "new"}      # a value iOS changed meanwhile stays
        reset({URL: "null", "Mine": 1})
        assert others() == ["1", "0"]; run(0); assert load(user) == {"Mine": 1}
        reset(mode=0o555)                                         # locked folder: opened, then closed again
        assert run(1) == "1 1 1 pending=0"; assert managed.parent.stat().st_mode & 0o777 == 0o555
        run(0); reset({"Mine": 1})
        managed.write_bytes(b"broken")                            # unreadable: left alone, the other one undone
        assert run(1) == "0 0 -1 pending=0"
        assert load(user) == {"Mine": 1} and managed.read_bytes() == b"broken"
        assert not list(t.glob("*/**/*.tmp"))
        # New update messages: other settings stay, and only Cyanide's own value is taken back.
        def notices(what): return subprocess.run([t / "ubtest", "n", what], capture_output=True, text=True, check=True).stdout
        service.parent.mkdir(); service.write_bytes(plistlib.dumps({"SULastDownload": "x"}))
        assert notices("h") == "1 1" and notices("h") == "1 1"
        assert load(service) == {"SULastDownload": "x", "SUDisableFollowUps": True}
        assert notices("a") == "1 0" and load(service) == {"SULastDownload": "x"}
        service.write_bytes(plistlib.dumps({"SUDisableFollowUps": True}))   # set by someone else: kept
        notices("a"); assert load(service) == {"SUDisableFollowUps": True}
        # Only Software Update's follow-ups are cleared, never another service's.
        def client(what): return subprocess.run([t / "ubtest", "client", what], capture_output=True, text=True, check=True).stdout
        assert client("com.apple.SoftwareUpdateServices.followup.updateAvailable") == "1"
        assert client("com.apple.softwareupdateservicesui.followup.postupdate") == "1"
        assert client("com.apple.softwareupdated.followup") == "1"
        assert client("com.apple.followup.group.account") == "0"
        assert client("com.apple.iCloud.FollowUp") == "0"
    finally:
        managed.parent.chmod(0o755)
        subprocess.run(["defaults", "delete", "ubtest"], capture_output=True)
S = (ROOT / "Cyanide/SettingsViewController.m").read_text()
assert "Stasis" in S and "MIT License" in (ROOT / "Cyanide/tweaks/update_blocker.h").read_text()
# Allowing updates also undoes the service block of earlier versions.
allow = S[S.index("- (void)runUpdateBlockAction:"):S.index("- (void)readUpdateBlockOfferingRun:(BOOL)offerRun\n{")]
assert "level == CYUpdateBlockOff && darksword_ota_read_disabled() != 0" in allow and "darksword_ota_set_disabled(false)" in allow
print("update blocker ok")
