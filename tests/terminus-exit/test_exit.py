#!/usr/bin/env python3
"""iOS 27: kernel access must be closed before iOS can end Cyanide.

Ending the process with the socket carrier open panics in sbflush
(uipc_socket2.c): panic-full-2026-12-28-183155, -183656 and -192151.
"""
from pathlib import Path
src = (Path(__file__).resolve().parents[2] / "Cyanide/SettingsViewController.m").read_text()
def body(sig):
    at = src.index(sig + "\n{"); return src[at:src.index("\n}\n", at)]
idle = body("static BOOL settings_terminus_close_if_idle(void)")
assert idle.index("settings_try_claim_action_slot()") < idle.index("kexploit_terminal_cleanup()") < idle.index("settings_release_actions_lock()")
for guard in ("g_app_in_background", "!g_springboard_rc_ready", "!settings_any_registered_live_loop_running()", "remote_call_inflight_count() == 0"):
    assert idle.index(guard) < idle.index("kexploit_terminal_cleanup()"), guard
close = body("static void settings_terminus_close_for_background(void)")
assert "expirationHandler" in close and close.count("settings_terminus_close_if_idle()") == 2 and close.count("endTask()") + close.count(", endTask)") == 2
enter = body("void settings_application_did_enter_background(void)")
assert "settings_terminus_close_for_background();" in enter
term = body("void settings_best_effort_termination_cleanup(const char *reason)")
skipped = term[term.index("if (!locked)"):]
assert skipped.index("kexploit_terminal_cleanup()") < skipped.index("return;")
prep = body("static BOOL settings_prepare_for_restart_sync(BOOL reboot)")
assert "(reboot || !terminus) && settings_ensure_kexploit_for_read()" in prep   # no session just to respring
assert prep.index("} else if (!terminus) {") < prep.index("respring_schedule_in_session(")
assert "g_kexploit_done || terminus_backend_is_active()" in prep
print("terminus exit ok")
