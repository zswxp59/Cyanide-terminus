#!/usr/bin/env python3
"""A run asks for a restart only for a carrier cleanup failure or a held handler.

Upstream krw_init/krw_deinit own the temporary bulk session, so the old
same-boot marker is no longer a restart reason. The remaining latches are a
failed krw_deinit (process lifetime) and the Duo handler quarantine.
"""
import pathlib, re, subprocess, tempfile
SRC = (pathlib.Path(__file__).resolve().parents[2] / "Cyanide/kexploit/terminus_backend.m").read_text()
def cut(head): return re.search(re.escape(head) + r".*?\n}\n", SRC, re.S)[0]
MAIN = r"""
#import <Foundation/Foundation.h>
#import <stdbool.h>
static bool supported = true, duo, gTerminusCleanupIncomplete;
static bool gTerminusKASLRRestartRequired;
static int gTerminusHelperClient;
static bool terminus_backend_target_supported(void) { return supported; }
static BOOL TerminusDuoCleanupRequiresReboot(void) { return duo; }
""" + cut("bool terminus_backend_needs_restart(void)") + r"""
#define CHECK(want, what) do { bool got = terminus_backend_needs_restart(); \
    printf("%s %s\n", got == (want) ? "ok  " : "FAIL", what); bad += got != (want); } while (0)
int main(void) { @autoreleasepool {
    int bad = 0;
    CHECK(false, "nothing left behind");
    gTerminusCleanupIncomplete = true; CHECK(true, "krw_deinit could not restore the carrier");
    gTerminusCleanupIncomplete = false;
    gTerminusHelperClient = 1; CHECK(false, "helper client does not own a local carrier");
    gTerminusCleanupIncomplete = true; CHECK(false, "helper client ignores the local latch");
    gTerminusCleanupIncomplete = false; gTerminusHelperClient = 0;
    supported = false; duo = true; CHECK(false, "unsupported device");
    supported = true; CHECK(true, "SpringBoard still holds a handler");
    duo = false; gTerminusCleanupIncomplete = true; CHECK(true, "cleanup failure is process lifetime");
    gTerminusCleanupIncomplete = false;
    gTerminusKASLRRestartRequired = true; CHECK(true, "KASLR found no slide");
    supported = false; CHECK(false, "unsupported device ignores KASLR latch");
    gTerminusKASLRRestartRequired = false; supported = true;
    return bad != 0;
} }
"""
with tempfile.TemporaryDirectory() as tmp:
    pathlib.Path(tmp, "t.m").write_text(MAIN)
    subprocess.run(["clang", "-w", "-fobjc-arc", "-framework", "Foundation", f"{tmp}/t.m", "-o", f"{tmp}/t"], check=True)
    raise SystemExit(subprocess.run([f"{tmp}/t"]).returncode)
