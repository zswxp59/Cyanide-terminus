#!/usr/bin/env python3
"""PR #38's two 24B119 offset corrections.

The iPhone18,3 24B119 kernel has allproc/kernproc anchors that differ from the
older 24B156 tables, and its wide VA window uses the shifted vm_named_entry
layout. The reporter validated kernel R/W and a SpringBoard tweak on the phone.
"""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
OFF = (ROOT / "Cyanide/kexploit/offsets.m").read_text()
BACK = (ROOT / "Cyanide/kexploit/terminus_backend.m").read_text()


def main():
    wide = OFF[OFF.index('if ((duo->allproc >> 40) == 0xFFFFFE)'):]
    assert "off_vm_named_entry_size = 0x28;" in wide[:800]
    assert "t1sz_boot = 0x11;" in wide[:800]
    assert 'strcmp(identifier, "iphone18,3-24B119") == 0' in BACK
    assert "return 0xfffffe000b868940ULL;" in BACK
    assert "return 0xfffffe0007f14fa8ULL;" in BACK
    print("PASS: iPhone18,3 24B119 anchors and wide-VA vm_named_entry shift")


if __name__ == "__main__":
    main()
