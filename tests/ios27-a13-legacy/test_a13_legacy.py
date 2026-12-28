#!/usr/bin/env python3
"""A13 RemoteCall is backed by upstream's 39-bit Legacy engine.

Cyanide's tweak helpers need SpringBoard's main thread free for synchronous
performSelectorOnMainThread calls, so the session targets the second thread.
Teardown clears the action ports through XNU's authorized null-port dance and
restores the target's machine flag.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
A13 = (ROOT / "Cyanide/kexploit/terminus_a13_legacy.m").read_text()
RC = (ROOT / "Cyanide/TaskRop/RemoteCall.m").read_text()
SET = (ROOT / "Cyanide/SettingsViewController.m").read_text()
BACK = (ROOT / "Cyanide/kexploit/terminus_backend.m").read_text()


def main():
    assert "RCDemoTargetLegacy" in A13
    assert "rc_task_threads2(task, threads, 16)" in A13
    assert "uint64_t targetThread = threads[1];" in A13
    assert "rc_session_start(&gTerminusLegacySession" in A13
    assert "rc_install_actions(gTerminusLegacyTargetThread, liveTro,\n                                  MACH_PORT_NULL)" in A13
    assert "TerminusLegacyActionsAreClear" in A13
    assert "thread_machine_flags" in A13
    assert "TerminusA13LegacySessionStop" in A13
    assert "terminus_backend_springboard_session_supported" not in A13
    # Steady-state calls must leave the ANE bulk session in favour of the
    # socket carrier; only session setup and the TRO action-clear dance need
    # kmax64. The per-call clear must be one exact write, not ANE zero+max.
    assert "krw_kmax64(thread + RC_THREAD_OPTIONS" not in A13
    assert "krw_kwrite64_exact(thread + RC_THREAD_OPTIONS," in A13
    assert "TerminusLegacyBulkEnd(&steadyBulkError)" in A13
    assert 'calls=%s' in A13
    stop = A13[A13.index("void TerminusA13LegacySessionStop"):A13.index("bool TerminusA13LegacyCallName")]
    assert stop.index("TerminusLegacyBulkBegin(&bulkError)") < stop.index("TerminusLegacyClearActions()")
    assert stop.index("TerminusLegacyBulkBegin(&bulkError)") < stop.index("TerminusLegacyClearActions()") < stop.index("rc_session_stop(")
    start = A13[A13.index("BOOL started = rc_session_start("):A13.index("void TerminusA13LegacySessionStop")]
    assert start.index("rc_session_start(") < start.index("TerminusLegacyBulkEnd(&steadyBulkError)") < start.index("gTerminusLegacyActive = YES")
    call = A13[A13.index("static uint64_t rc_session_call_core("):A13.index("static uint64_t rc_session_call(")]
    assert call.index("rc_target_clear_in_mach_exception") < call.index("s->havePending = NO;") < call.index("rc_reply(&exc, &st);")

    assert 'TerminusA13MemorySelfTest' in SET
    assert 'remote_write(remoteBuf, pattern, sizeof(pattern))' in SET
    assert 'remote_read(remoteBuf, readback, sizeof(readback))' in SET
    assert '#import "../kexploit/terminus_a13_legacy.h"' in RC
    assert "if (TerminusA13LegacySessionActive())" in RC
    assert "TerminusA13LegacyCallName(name, legacyArgs, &result)" in RC
    assert "TerminusA13LegacyCallAddress(pcAddr, legacyArgs, &result)" in RC
    assert "TerminusA13LegacySessionStart(&legacyError)" in RC
    assert "TerminusA13LegacySessionStop();" in RC
    assert "TerminusA13LegacySessionPID()" in RC
    assert "TerminusA13LegacySessionGeneration()" in RC
    assert "TerminusA13LegacyTargetVmMap()" in RC
    assert "TerminusA13LegacySessionSupported()) {" in SET

    # The 42-bit Duo support predicate must still reject A13; the Legacy bridge
    # is the only A13 session path.
    assert "return !TerminusIsA13Machine(TerminusSysctl(@\"hw.machine\"));" in BACK
    print("PASS: A13 Legacy session, non-main thread, XNU clear and RemoteCall bridge")


if __name__ == "__main__":
    main()
