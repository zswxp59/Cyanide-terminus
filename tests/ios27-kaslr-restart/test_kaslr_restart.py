#!/usr/bin/env python3
"""A KASLR no-slide failure asks the user to restart, not to retry.

The disclosure depends on freed kernel stacks that this boot does not expose;
the observed recovery is a device restart. Only the disclosure's NotFound
result sets the restart latch. A missing or malformed kernelcache is a download
problem and must not send the user to reboot.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CY = ROOT / "Cyanide"


def read(relative):
    return (CY / relative).read_text()


def between(text, start, end):
    begin = text.index(start)
    return text[begin:text.index(end, begin)]


def main():
    krw = read("terminus/sources/krw/krw.m")
    assert "_kaslrRecoveryFailed = (status == KSLideStatusNotFound);" in krw

    api = read("terminus/sources/krw/krw_api.m")
    assert "static BOOL gLastInitRequiresRestart = NO;" in api
    init = between(api, "int krw_init(krw_log_block_t logger)", "\nint krw_deinit")
    assert "BOOL requiresRestart = gContext.kaslrRecoveryFailed;" in init
    assert "gLastInitRequiresRestart = requiresRestart;" in init
    assert "BOOL krw_last_init_requires_restart(void)" in api

    header = read("terminus/sources/krw/krw.h")
    assert "FOUNDATION_EXPORT BOOL krw_last_init_requires_restart(void);" in header

    backend = read("kexploit/terminus_backend.m")
    start = between(backend, "int terminus_backend_start(void)", "\nbool terminus_backend_needs_restart")
    assert "gTerminusKASLRRestartRequired = krw_last_init_requires_restart();" in start
    assert "a device restart is " in start
    needs = between(backend, "bool terminus_backend_needs_restart(void)",
                    "\nbool terminus_backend_kaslr_restart_required")
    assert "gTerminusKASLRRestartRequired" in needs
    assert "bool terminus_backend_kaslr_restart_required(void)" in backend

    settings = read("SettingsViewController.m")
    message = between(settings, "NSString * const kSettingsRunKASLRFailedMessage =",
                      "\n\n// Auto-retry")
    assert "KASLR recovery failed. Restart your device, then run Terminus again." in message
    failure = between(settings, 'settings_progress(&step, total, "Racing kernel allocator',
                      "log_user(\"[RUN] %s\\n\", runCompletionMessage.UTF8String);")
    assert "terminus_backend_kaslr_restart_required()" in failure
    assert "kSettingsRunKASLRFailedMessage" in failure
    # The KASLR message differs from the plain KRW failure, so the auto-retry
    # loop (which matches only that plain message) does not retry a dead boot.
    assert "kSettingsRunKASLRFailedMessage" != "kSettingsRunKRWFailedMessage"

    installer = read("installer/InstallProgressViewController.m")
    assert "[message isEqualToString:kSettingsRunKASLRFailedMessage]" in installer
    assert "self.needsRestart" in installer


if __name__ == "__main__":
    main()
    print("PASS: KASLR no-slide failure sets the restart latch and UI restart action")
