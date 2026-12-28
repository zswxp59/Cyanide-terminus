#!/usr/bin/env python3
"""iOS 27 xnu-13432 vm_map layout and page-mapping path."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OFF = (ROOT / "Cyanide/kexploit/offsets.m").read_text()
VM = (ROOT / "Cyanide/TaskRop/VM.m").read_text()
VMH = (ROOT / "Cyanide/TaskRop/VM.h").read_text()
RC = (ROOT / "Cyanide/TaskRop/RemoteCall.m").read_text()


def main():
    for assignment in (
        "off_vm_map_hdr = 0x0;",
        "off_vm_map_header_links_next = 0x0;",
        "off_vm_map_header_nentries = 0x28;",
        "off_vm_map_entry_vme_object_or_delta = 0x28;",
        "off_vm_map_entry_vme_alias = 0x30;",
    ):
        assert assignment in OFF, assignment
    assert "struct vm_map_entry27_raw" in VM
    assert "off_vm_map_hdr == 0x0" in VM
    assert "off_vm_map_entry_vme_object_or_delta == 0x28" in VM
    assert "off_vm_map_entry_vme_alias == 0x30" in VM
    assert "uint64_t raw = entry.objectWord;" in VM
    assert "(entry.flags >> 4) & 7" in VM
    assert "objectWord;        // +0x28" in VM
    assert "aliasOffset;       // +0x30" in VM
    assert "entryByteSize" in VM and "sizeof(struct vm_map_entry27_raw)" in VM
    assert "vm_decode_27_kernel_ptr(kread64(shmemVMCopyAddr + 0x00))" in VM
    assert "vm_map_entry_needs_fault" in VM and "vm_map_entry_needs_fault" in VMH
    assert "vm_map_entry_needs_fault(g_RC_vmMap, pageAddr, &faultProt)" in RC
    assert "VM_PROT_WRITE" in RC
    print("PASS: iOS 27 map offsets, 0x40-byte entries, and anonymous-page fault path")


if __name__ == "__main__":
    main()
