#!/usr/bin/env python3
"""Terminus bulk-session and carrier-recovery tests; source-level only.

Upstream krw_init owns the persistent carrier and krw_deinit ends any temporary
bulk overlay, quiesces ANE, restores the socket queue, and closes its sockets.
Cyanide's old backend-side lease/marker logic is therefore gone. The durability
fixes that still matter live in the upstream split bulk implementation: both
host_statistics64 output pointers are restored before the first prime, and the
primary pointer is verified and repaired after the H18 freeze.
"""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
CY = ROOT / "Cyanide"


def body(text, signature, end="\n}\n"):
    start = text.index("\n" + signature)
    return text[start:text.index(end, start) + len(end)]


class BulkRecoveryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.backend = (CY / "kexploit/terminus_backend.m").read_text()
        cls.bulk = (CY / "terminus/sources/krw/krw_bulk.m").read_text()
        cls.settings = (CY / "SettingsViewController.m").read_text()

    def test_backend_lets_krw_own_the_bulk_lifecycle(self):
        start = body(self.backend, "int terminus_backend_start(void)")
        self.assertIn("int status = krw_init(", start)
        self.assertNotIn("KRWStatusSlideStaged", start)
        self.assertNotIn("TerminusBulkSessionAdmit", start)
        self.assertNotIn("TerminusBulkSessionBegin", start)
        self.assertNotIn("krw_kread_bulk_session_begin", start)
        shutdown = body(self.backend, "bool terminus_backend_shutdown(void)")
        self.assertIn("int status = krw_deinit();", shutdown)
        self.assertNotIn("TerminusBulkSessionEnd", shutdown)
        self.assertNotIn("krw_kread_bulk_session_end", shutdown)
        self.assertIn("gTerminusCleanupIncomplete = true", shutdown)
        restart = body(self.backend, "bool terminus_backend_needs_restart(void)")
        self.assertIn("gTerminusCleanupIncomplete", restart)
        self.assertIn("TerminusDuoCleanupRequiresReboot()", restart)
        self.assertNotIn("TerminusBulkSessionLeftOpen", restart)
        self.assertNotIn("TerminusBulkMarkerPath", self.backend)

    def test_bulk_begin_restores_output_pointers_before_prime(self):
        begin = body(self.bulk, "- (BOOL)beginBulkReadSessionWithError:(NSError **)error {")
        restore = begin.index("composedWrite64AtAddress:control + 0x18")
        restore_ack = begin.index("composedWrite64AtAddress:ackControl + 0x18")
        prime = begin.index("BulkHostStatisticsCacheCopy(")
        self.assertLess(restore, prime)
        self.assertLess(restore_ack, prime)
        self.assertIn("value:originalData", begin[restore:prime])
        self.assertIn("value:ackOriginalData", begin[restore_ack:prime])
        self.assertIn("bulk pre-prime output pointer restore failed", begin)

    def test_bulk_freeze_repairs_the_primary_pointer(self):
        begin = body(self.bulk, "- (BOOL)beginBulkReadSessionWithError:(NSError **)error {")
        freeze = begin.index("KBULK FREEZE_POINTER")
        repair = begin.index("write64ExactAtAddress:primaryPointerField", freeze)
        self.assertIn("copyBulkReadAcknowledgedPointer:&pointerAfterFreeze", begin)
        self.assertIn("waitForBulkReadDataPointer:originalData", begin[repair:])
        self.assertIn("bulk primary-cache pointer restore failed", begin)

    def test_termination_always_closes_an_active_terminus_backend(self):
        inner = body(self.settings, "static void settings_terminal_kexploit_cleanup_sync_internal(const char *reason)")
        self.assertIn("if (!g_kexploit_done && !terminus_backend_is_active())", inner)
        self.assertIn("no local KRW or Terminus session", inner)
        outer = body(self.settings, "void settings_best_effort_termination_cleanup(const char *reason)")
        self.assertIn("!pm_fastkill_warm_session_exists() && !terminus_backend_is_active()", outer)

    def test_root_access_reopens_reads_a_springboard_session_closed(self):
        resume = body(self.backend, "bool terminus_backend_resume_bulk_reads(void)")
        # Never while the SpringBoard session owns it, and never twice.
        self.assertLess(resume.index("TerminusDuoGeneralSessionActive()"), resume.index("krw_kread_bulk_session_begin()"))
        self.assertLess(resume.index("krw_kread_bulk_session_active()"), resume.index("krw_kread_bulk_session_begin()"))
        sbx = (CY / "kexploit/terminus_sbx.m").read_text()
        for name, first_read in (("static bool TSEscapeLocked(", "TSFindSelfProc()"),
                                 ("int terminus_apfs_chown(", "TSWriteSelfProcOrZero()"),
                                 ("int terminus_apfs_chmod(", "TSWriteSelfProcOrZero()")):
            text = body(sbx, name)
            self.assertLess(text.index("terminus_backend_resume_bulk_reads()"), text.index(first_read), name)


if __name__ == "__main__":
    unittest.main()
