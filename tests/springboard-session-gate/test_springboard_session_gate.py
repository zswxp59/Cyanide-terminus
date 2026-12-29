#!/usr/bin/env python3
"""Beta 5: A13 uses the Legacy session; the Duo session must stay closed there."""
import pathlib
CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
settings = (CY / "SettingsViewController.m").read_text()
duo = (CY / "kexploit/terminus_duo_selftest.m").read_text()
backend = (CY / "kexploit/terminus_backend.m").read_text()
GATE = "settings_springboard_session_blocked()"


def body(source, head):
    start = source.index(head)
    return source[start:source.index("\n}\n", start)]


def before(source, head, first, then):
    b = body(source, head)
    assert first in b and then in b and b.index(first) < b.index(then), head


gate = body(settings, "static BOOL settings_springboard_session_blocked(void)\n{")
assert "if (!file_access_applies()) return NO;" in gate
assert "if (terminus_backend_springboard_session_supported()) return NO;" in gate
assert "return !TerminusA13LegacyDevice();" in gate
legacy = (CY / "kexploit/terminus_a13_legacy.m").read_text()
legacy_device = body(legacy, "bool TerminusA13LegacyDevice(void) {")
assert "TerminusLegacyIsA13()" in legacy_device
assert "terminus_backend_target_supported()" in legacy_device
assert "!TerminusIsA13Machine(" in body(backend, "bool terminus_backend_springboard_session_supported(void)")
for model in ("iPhone12,1", "iPhone12,3", "iPhone12,5", "iPhone12,8"):
    assert model in body(backend, "static bool TerminusIsA13Machine(")
# The session itself, before the first kernel read.
before(duo, "BOOL TerminusDuoGeneralSessionStartWithLogger(", "terminus_backend_springboard_session_supported()",
       "terminus_backend_transition_to_helper")
before(settings, "static BOOL settings_ensure_springboard_remote_call_locked(void)\n{", GATE, "TerminusDuoGeneralSessionStart")
# The tools say so before they ask for or start a kernel run.
# Lock Screen Duration needs no session on iOS 27, so it works there too.
before(settings, "static bool settings_apply_lock_screen_duration_body(long long seconds)\n{",
       "if (file_access_applies()) return cy_lock_duration_set(seconds);", "settings_ensure_springboard_remote_call_locked")
before(settings, "static long long settings_read_lock_screen_duration(void)\n{",
       "file_access_applies()", "settings_ensure_springboard_remote_call_locked")
before(settings, "- (void)runAutomationBannersOp:(SettingsAutomationBannersOp)op\n{", GATE, "settings_ensure_explicit_krw_async")
before(settings, "void settings_springboard_tool_async(const char *tag", GATE, "settings_ensure_kexploit_for_read")
before(settings, "static void settings_run_actions_internal(BOOL pendingOnly, NSSet<NSString *> *requestedKeys, BOOL freshRequest)\n{",
       "needsSpringBoard && " + GATE, "!settings_ensure_kexploit()")
print("springboard session gate ok")
