#!/usr/bin/env python3
"""PR #70's still-applicable A14/H13 RemoteCall integration.

The new Terminus core resolves the H13 carriers itself, so the old carrier and
profile-table parts of PR #70 are not ported. The validated A14/H13 RemoteCall
offsets, the iPhone13,2/iPhone13,3 admission, and the 39-bit pointer/guard
handling are still Cyanide-specific and are kept here.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OFF = (ROOT / "Cyanide/terminus/sources/krw/offsets_24a94425.h").read_text()
DUO = (ROOT / "Cyanide/terminus/sources/krw/duo_milestone.m").read_text()
BACK = (ROOT / "Cyanide/kexploit/terminus_backend.m").read_text()
KUTILS = (ROOT / "Cyanide/kexploit/kutils.m").read_text()
PROFILE = (ROOT / "Cyanide/terminus/sources/krw/target_profile.m").read_text()
TARGET = "KRWDuoRemoteCallTarget24A446H13Phone13_3"


def main():
    assert TARGET in OFF
    mapping = re.search(
        r'else if \(\(KRWDuoSystemValueEquals\("hw\.machine", "iPhone13,2"\).*?target = ' + TARGET + r';',
        OFF, re.S)
    assert mapping and '"iPhone13,3"' in mapping.group(0) and '"24A446"' in mapping.group(0)

    block = re.search(
        r'if \(target == ' + TARGET + r'\) \{\s*static dispatch_once_t once;.*?offsets = kKRWDuoRemoteCallOffsets24A94425;(.*?)if \(TerminusResolvedProcTaskOffset\)',
        OFF, re.S)
    assert block, "A14 RemoteCall offsets block missing"
    actual = {}
    for m in re.finditer(r'offsets\.(\w+)\s*=\s*(?:UINT64_C\()?(0x[0-9a-fA-F]+|0)', block.group(1)):
        actual[m.group(1)] = int(m.group(2), 0)
    expected = {
        "allproc": 0xfffffff00ad34580, "pid_hash_descriptor": 0xfffffff00ad73288,
        "platform_task_policy": 0, "proc_list_next": 0, "proc_ro": 0x18,
        "proc_ro_ucred": 0x30, "proc_pid": 0x60, "proc_name": 0x55c,
        "proc_task": 0, "proc_pid_hash_link": 0xa0, "proc_uthlist": 0x90,
        "proc_sigacts": 0x190, "proc_sigmask": 0x548, "proc_sigignore": 0x54c,
        "proc_sigcatch": 0x550, "task_threads": 0x50, "task_map": 0x28,
        "task_itk_space": 0x310, "task_exc_guard": 0x5f4,
        "task_map_access_flags": 0x6c8, "task_shared_region_slide": 0x624,
        "vm_map_pmap": 0x58, "pmap_tte": 0, "pmap_ttep": 0x8, "pmap_min": 0x10,
        "pmap_max": 0x18, "pmap_pt_attr": 0x20, "thread_task_threads": 0x3f8,
        "thread_t_tro": 0x408, "thread_options": 0xc8, "thread_machine_flags": 0x100,
        "thread_control_port": 0x440, "thread_machine_user_state": 0x110,
        "thread_machine_kstackptr": 0x150, "thread_machine_cpu_data": 0x1b0,
        "thread_rop_pid": 0x1c8, "thread_jop_pid": 0x1d0,
        "thread_mutex_lck_mtx_data": 0x430, "thread_ctid": 0x4e0,
        "thread_mach_exc_os_reason": 0x3a8, "thread_mach_exc_type": 0x3ac,
        "thread_mach_exc_code": 0x3b0, "thread_mach_exc_subcode": 0x3b8,
        "thread_ipc_active": 0x423, "thread_ast": 0x424, "thread_size": 0x588,
        "cpu_active_thread": 0x30, "cpu_pending_ast": 0x4c,
        "uthread_siglist": 0xf4, "uthread_sigmask": 0xfc, "uthread_list": 0x118,
        "thread_zone_element_size": 0x788, "thread_ro_owner": 0,
        "thread_ro_task": 0x28, "thread_ro_exc_actions": 0x30,
        "arm_kernel_saved_state_sp": 0x60, "ipc_space_table": 0x48,
        "ipc_entry_object": 0, "ipc_entry_size": 0x18, "ipc_port_kobject": 0x50,
    }
    for key, value in expected.items():
        assert actual.get(key) == value, f"{key}: got {actual.get(key)!r}, expected {value:#x}"
    assert set(actual) == set(expected)

    gate = BACK[BACK.index('// iPhone 12 (iPhone13,2) and iPhone 12 Pro'):
                BACK.index('// Not admitted: iPhone 12 mini')]
    assert '"iPhone13,2"' in gate and '"iPhone13,3"' in gate and '"24A446"' in gate
    assert "TerminusSelfTest" not in gate
    old = re.search(r'static BOOL RCIsOldKernelVALayout\(void\) \{(.*?)^\}', DUO, re.S | re.M)
    assert old and TARGET in old.group(1)
    derive = re.search(r'static void RCDeriveProcTaskOffset\(uint64_t proc\) \{(.*?)\n\}', DUO, re.S)
    assert derive and TARGET in derive.group(1)
    assert 'strncmp(profile, "iphone13,2-", 11) == 0' in KUTILS
    assert 'strncmp(profile, "iphone13,3-", 11) == 0' in KUTILS
    assert '{ .identifier = "iphone13,2-24A446"' in PROFILE
    assert '{ .identifier = "iphone13,3-24A446"' in PROFILE
    print("PASS: A14/H13 RemoteCall offset table, admission and 39-bit handling")


if __name__ == "__main__":
    main()
