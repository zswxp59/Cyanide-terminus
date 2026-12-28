#!/usr/bin/env python3
"""Upstream's live RemoteCall layout is used for 42-bit targets."""
import pathlib, unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
CY = ROOT / "Cyanide"
KRW = CY / "terminus/sources/krw"


def body(text, head, end="\n}\n"):
    start = text.index(head)
    return text[start:text.index(end, start) + len(end)]


class RemoteCallLayoutTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.layout = (KRW / "rc_layout.m").read_text()
        cls.layout_h = (KRW / "rc_layout.h").read_text()
        cls.offsets = (KRW / "offsets_24a94425.h").read_text()
        cls.duo = (KRW / "duo_milestone.m").read_text()
        cls.selftest = (CY / "kexploit/terminus_duo_selftest.m").read_text()
        cls.settings = (CY / "SettingsViewController.m").read_text()

    def test_resolver_uses_runtime_kernel_derived_inputs(self):
        self.assertIn("krw_pid_hash_descriptor(&layout.pid_hash_descriptor)", self.layout)
        self.assertIn("krw_remotecall_stack_layout(&stack)", self.layout)
        self.assertIn(
            "layout.kernel_va_bits = (info.kernelBase >> 40) == 0xffffff ? 39 : 42;",
            self.layout)
        self.assertIn("RCResolveProc(&layout, getpid(), &layout.self_proc, error)", self.layout)
        self.assertIn("!RCResolveTaskAndThread(&layout, error)", self.layout)
        self.assertIn("!RCResolveIPC(&layout, error)", self.layout)
        self.assertIn("layout->target = layout->kernel_va_bits == 42 ?", self.layout)

    def test_layout_is_not_a_machine_build_table(self):
        self.assertNotIn("KRWTargetProfile", self.layout)
        self.assertNotIn("hw.machine", self.layout)
        self.assertNotIn("kern.osversion", self.layout)
        self.assertIn("RCDemoResolveTarget", self.layout_h)
        self.assertIn("RCDemoResolveProcByPID", self.layout_h)
        self.assertIn("RCDemoResolveTaskForProc", self.layout_h)

    def test_effective_offsets_overlay_only_proven_42bit_fields(self):
        self.assertIn("const KRWDuoRemoteCallOffsets *KRWDuoRemoteCallOffsetsEffective(void)",
                      self.layout)
        self.assertIn("layout->kernel_va_bits == 42", self.layout)
        self.assertIn("layout->kernel_va_bits == 39", self.layout)
        self.assertIn("layout->pid_hash_descriptor > info.kernelSlide", self.layout)
        self.assertIn("layout->pid_hash_descriptor - info.kernelSlide", self.layout)
        self.assertIn("effective.thread_ro_exc_actions =", self.layout)
        self.assertIn("effective.exception_action_size =", self.layout)
        self.assertIn("effective.tro_lock_return = layout->tro_lock_return;", self.layout)
        self.assertIn("effective.tro_spill_from_fp = layout->tro_spill_from_fp;", self.layout)
        self.assertIn("KRWDuoRemoteCallOffsetsEffective(void);", self.offsets)
        self.assertIn("(*KRWDuoRemoteCallOffsetsEffective())", self.offsets)

    def test_duo_requires_live_layout_and_socket_for_42bit(self):
        run = body(self.duo, "static BOOL RCRunDuoRemoteCall(")
        self.assertIn('#import "rc_layout.h"', self.duo)
        self.assertIn("RCDemoResolveTarget(&layoutError)", run)
        self.assertIn("RCDemoCurrentTarget() != RCDemoTargetDuo", run)
        self.assertIn("krw_uses_socket_carrier()", run)
        self.assertIn("const BOOL kernel42 = (info.kernelBase >> 40) != 0xffffff;", run)

    def test_pointer_width_and_mte_follow_the_resolved_layout(self):
        self.assertIn("static uint32_t RCResolvedVABits(void)", self.duo)
        self.assertIn("layout->kernel_va_bits == 39", self.duo)
        self.assertIn("return RCResolvedVABits() == 39 ? 0x7fffffffffULL : kDuoVAMask;",
                      self.duo)
        self.assertIn("return RCResolvedVABits() == 42;", self.duo)

    def test_layout_selftest_is_reachable_without_installing_a_handler(self):
        self.assertIn("BOOL TerminusDynamicLayoutSelfTest(", self.selftest)
        self.assertIn("RCDemoResolveTaskForProc(layout->self_proc", self.selftest)
        self.assertIn("TerminusDynamicLayoutSelfTest(&layoutError)", self.settings)
        self.assertIn('@"TerminusLayoutSelfTest"', self.settings)

    def test_a13_support_gate_also_covers_the_ui_predicate(self):
        supported = body(self.selftest, "BOOL TerminusDuoRemoteCallSupported(void) {\n")
        self.assertIn("terminus_backend_springboard_session_supported()", supported)
        start = body(self.selftest, "BOOL TerminusDuoGeneralSessionStartWithLogger(")
        self.assertIn("!terminus_backend_springboard_session_supported()", start)

    def test_successful_session_end_clears_actions_through_xnu(self):
        self.assertIn("static BOOL RCExceptionActionPortsAreClear(", self.duo)
        self.assertIn("static BOOL RCClearTargetExceptionAction(", self.duo)
        clear = self.duo[self.duo.index("static BOOL RCClearTargetExceptionAction("):]
        self.assertIn("masks, MACH_PORT_NULL,", clear)
        self.assertIn("EXCEPTION_STATE | MACH_EXCEPTION_CODES", clear)
        self.assertIn("RCExceptionActionPortsAreClear(", clear)
        self.assertIn("clearedActionPorts", clear)
        cleanup = self.duo[self.duo.index("RCClearTargetExceptionAction(\n                selfTask"):]
        self.assertIn("actionsMayBeInstalled = NO;", cleanup)
        self.assertIn("handler_clear_failed", cleanup)
        self.assertIn("if (!actionsMayBeInstalled) RCDestroyPort(exceptionPort);",
                      self.duo)

    def test_cleared_action_provenance_and_machine_flags_restore(self):
        self.assertIn("BOOL originalActionPortsClear = YES;", self.duo)
        self.assertIn("RCExceptionActionPortsAreClear(", self.duo)
        self.assertIn("inheritedStaleActions = YES;", self.duo)
        self.assertIn("RC DUO HANDLER allocated_actions=1 selected_ports=clear",
                      self.duo)
        self.assertIn("uint64_t restoredFlags = inheritedStaleActions ?", self.duo)
        self.assertIn("targetOriginalMachineFlagsWord &", self.duo)
        self.assertIn("machine_flags_restore_failed", self.duo)
        self.assertIn("targetNoPtrauthEnabled = NO;", self.duo)

    def test_legacy_direct_writes_skip_bulk_only_observed_path_on_socket(self):
        write = self.duo[self.duo.index("static BOOL RCWrite64("):]
        write = write[:write.index("static BOOL RCWriteMonotonicMax64(")]
        self.assertIn("if (krw_uses_socket_carrier()) {", write)
        self.assertIn("status = krw_kwrite64_exact(address, value);", write)
        maxwrite = self.duo[self.duo.index("static BOOL RCWriteMonotonicMax64("):]
        self.assertIn("krw_uses_socket_carrier() ?", maxwrite[:900])

    def test_worker_uses_dynamic_tro_signature_for_42bit(self):
        worker = (KRW / "duo_worker_io.m").read_text()
        self.assertIn("static BOOL RCIOWorkerFindTROStackSignature(", worker)
        self.assertIn("fp - kernelSP > 0x4000", worker)
        self.assertIn("candidate == masks", worker)
        signature = worker[worker.index("const BOOL kernel42 ="):]
        self.assertIn("RCIOWorkerFindTROStackSignature(", signature[:900])
        self.assertIn("RCIOWorkerA13TROSlot(", signature)
        self.assertIn("kDuoWorkerTROStackSlot", signature)


if __name__ == "__main__":
    unittest.main()
