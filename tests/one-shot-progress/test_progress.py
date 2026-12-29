#!/usr/bin/env python3
"""Lock Screen Duration reads its file first, and slow one-shot actions show progress until the result."""
import pathlib
S = (pathlib.Path(__file__).resolve().parents[2] / "Cyanide/SettingsViewController.m").read_text()
def body(sig):
    i = S.index("\n" + sig + "\n{") if not sig.endswith("(") else S.index("\n" + sig)
    return S[i:S.index("\n}\n", i)]
read = body("- (void)runLockScreenDurationRead")
assert read.index("settings_read_lock_screen_duration_file(") < read.index("settings_ensure_explicit_krw_async(")
f = body("static BOOL settings_read_lock_screen_duration_file(long long *seconds)")
assert "cy_lock_duration_read(seconds)" in f and "cy_lock_duration_set" not in f
L = (pathlib.Path(__file__).resolve().parents[2] / "Cyanide/tweaks/lock_duration.m").read_text()
assert '@"com.apple.springboard"' in L and '@"SBMinimumLockscreenIdleTime"' in L
i = L.index("static BOOL lsd_read("); f = L[i:L.index("\n}\n", i)]
assert "if (!plist) {" in f and "CFPreferences" not in f     # unreadable isn't "not set"
# Shown before the work starts, removed before the result or an early return.
for sig, work in {
    "- (void)performLockScreenDurationRead": "settings_read_lock_screen_duration()",
    "- (void)performLockScreenDurationApply:(BOOL)remove": "settings_apply_lock_screen_duration(seconds)",
    "- (void)performAutomationBannersOp:(SettingsAutomationBannersOp)op": "settings_automation_banners_action(op)",
}.items():
    b = body(sig)
    done = b.index("settings_remove_followup_progress();")
    assert b.index("settings_show_springboard_progress(") < b.index(work) < done, sig
    assert "if (!strongSelf) return" not in b[:done], sig
assert "userInteractionEnabled = YES" in body("static void settings_show_springboard_progress(NSString *toolName)")
# The SpringBoard connection isn't left open: it freezes the phone once Cyanide is left.
assert "settings_close_springboard_session_locked(" in body("static long long settings_read_lock_screen_duration(void)")
assert "if (!ok) settings_close_springboard_session_locked(" in body("static bool settings_apply_lock_screen_duration_body(long long seconds)")
i = S.index("\n- (void)presentRespringPromptWithTitle:"); ask = S[i:S.index("\n}\n", i)]
assert ask.count("settings_close_springboard_session_async(") == 2 and "UIApplicationWillResignActiveNotification" in ask
assert ask.count("stopObserving();") == 3
print("one-shot progress ok")
