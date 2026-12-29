#!/usr/bin/env python3
"""A run asks for a restart only for a carrier cleanup failure or a held handler.

Upstream krw_init/krw_deinit own the temporary bulk session, so the old
same-boot marker is no longer a restart reason. The remaining restart latches
are a failed krw_deinit (process lifetime), a KASLR failure, and the Duo
handler quarantine. A clean Duo session end only needs a new Cyanide process,
because the worker accepts one connection per process.
"""
import pathlib, re, subprocess, tempfile
SRC = (pathlib.Path(__file__).resolve().parents[2] / "Cyanide/kexploit/terminus_backend.m").read_text()
def cut(head): return re.search(re.escape(head) + r".*?\n}\n", SRC, re.S)[0]
MAIN = r"""
#import <Foundation/Foundation.h>
#import <stdbool.h>
static bool supported = true, duo, reopen, used, a13, a13Unsafe;
static bool gTerminusCleanupIncomplete, gTerminusKASLRRestartRequired;
static int gTerminusHelperClient;
static bool terminus_backend_target_supported(void) { return supported; }
static BOOL TerminusDuoCleanupRequiresReboot(void) { return duo; }
static BOOL TerminusDuoCleanupReopenSuffices(void) { return duo && reopen; }
static BOOL TerminusDuoSessionUsedUp(void) { return used; }
static bool TerminusA13LegacyDevice(void) { return a13; }
static bool TerminusA13LegacyNeedsRestart(void) { return a13Unsafe; }
""" + cut("bool terminus_backend_needs_restart(void)") + cut("bool terminus_backend_needs_reopen(void)") + cut("bool terminus_backend_kaslr_restart_required(void)") + r"""
#define CHECK_RESTART(want, what) do { bool got = terminus_backend_needs_restart(); \
    printf("%s restart: %s\n", got == (want) ? "ok  " : "FAIL", what); bad += got != (want); } while (0)
#define CHECK_REOPEN(want, what) do { bool got = terminus_backend_needs_reopen(); \
    printf("%s reopen: %s\n", got == (want) ? "ok  " : "FAIL", what); bad += got != (want); } while (0)
int main(void) { @autoreleasepool {
    int bad = 0;
    CHECK_RESTART(false, "nothing left behind");
    CHECK_REOPEN(false, "no session used");
    a13Unsafe = true; CHECK_RESTART(false, "the A13 state means nothing on other phones");
    a13 = true; CHECK_RESTART(true, "an A13 session ended badly");
    a13 = a13Unsafe = false;
    gTerminusCleanupIncomplete = true;
    CHECK_RESTART(true, "krw_deinit could not restore the carrier");
    gTerminusCleanupIncomplete = false;
    gTerminusHelperClient = 1;
    CHECK_RESTART(false, "helper client does not own a local carrier");
    gTerminusCleanupIncomplete = true;
    CHECK_RESTART(false, "helper client ignores the local latch");
    gTerminusCleanupIncomplete = false;
    gTerminusHelperClient = 0;

    supported = false; duo = true; used = true;
    CHECK_RESTART(false, "unsupported device");
    CHECK_REOPEN(false, "unsupported device");
    supported = true;

    CHECK_RESTART(true, "SpringBoard still holds a handler");
    CHECK_REOPEN(false, "a held handler needs a restart, not a reopen");
    duo = false;
    CHECK_REOPEN(true, "one session already used, no held handler");
    duo = true;
    CHECK_REOPEN(false, "held handler takes precedence");
    duo = false; used = false;
    CHECK_RESTART(false, "no restart latch");
    CHECK_REOPEN(false, "no session used");
    used = true;
    CHECK_REOPEN(true, "session used up after a clean end");
    duo = true; reopen = true;
    CHECK_RESTART(false, "clean Duo end: reopening Cyanide is enough");
    CHECK_REOPEN(true, "clean Duo end still needs a new process");
    used = false;
    CHECK_REOPEN(false, "clean end before the worker used its one session");

    duo = false; reopen = false;
    gTerminusKASLRRestartRequired = true;
    CHECK_RESTART(true, "KASLR found no slide");
    supported = false;
    CHECK_RESTART(false, "unsupported device ignores the KASLR latch");
    gTerminusKASLRRestartRequired = false; supported = true;
    CHECK_RESTART(false, "KASLR latch cleared");
    return bad != 0;
} }
"""
ROOT = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
duo = (ROOT / "terminus/sources/krw/duo_milestone.m").read_text()
clean = duo[duo.index("    gRCDuoCleanupReopenSuffices = success"):].split(";")[0]
for flag in ("helpersReleased", "!machineFlagsLeft", "!gRCDuoHelperQuarantined", "!targetParked", "!injectionPatched", "!guardPatched", "!guardFieldsPatched"):
    assert flag in clean, flag
run = (ROOT / "SettingsViewController.m").read_text()
assert run.index("terminus_backend_needs_reopen()") < run.index('"Racing kernel allocator for r/w primitives"')
latch = duo[duo.index("BOOL TerminusDuoCleanupRequiresReboot(void) {"):].split("\n}\n")[0]
assert "RCDuoProbePID(gRCDuoCleanupRebootTargetPID) == ESRCH" in latch
assert "RCTargetPIDFromArguments" not in latch
self = (ROOT / "kexploit/terminus_duo_selftest.m").read_text()
start = self[self.index("BOOL TerminusDuoGeneralSessionStartWithLogger("):].split("\n}\n")[0]
assert (start.index("krw_duo_general_session_active()") <
        start.index("TerminusDuoSessionUsedUp()") <
        start.index("krw_kread_bulk_session_end()") <
        start.index("RCDuoWorkerIOConnect("))
assert "gTerminusDuoWorkerUsed = YES;" in self[self.index("static void TerminusDuoStartWorker(void) {"):].split("dispatch_once")[0]
with tempfile.TemporaryDirectory() as tmp:
    pathlib.Path(tmp, "t.m").write_text(MAIN)
    subprocess.run(["clang", "-w", "-fobjc-arc", "-framework", "Foundation", f"{tmp}/t.m", "-o", f"{tmp}/t"], check=True)
    raise SystemExit(subprocess.run([f"{tmp}/t"]).returncode)
