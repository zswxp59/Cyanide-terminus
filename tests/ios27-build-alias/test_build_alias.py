#!/usr/bin/env python3
"""iOS 27.0 uses the 27.0.1 profile and offsets only on phones whose kernels were compared."""
import pathlib, subprocess, sys, tempfile
HERE = pathlib.Path(__file__).resolve().parent
KRW = HERE.parent.parent / "Cyanide" / "terminus" / "sources" / "krw"
BOTH = [f"iPhone{a},{b}" for a, n in ((14, range(2, 9)), (15, range(2, 6)), (16, (1, 2)), (17, range(1, 6)), (18, range(1, 6))) for b in n]
RELEASE_ONLY = ["iPhone19,2", "iPhone19,3", "iPhone19,7"] + [f"iPhone12,{n}" for n in (1, 3, 5, 8)]
OTHERS = [f"iPhone13,{n}" for n in (1, 2, 3, 4)] + ["iPhone19,4", "iPad13,17"]
bad = 0
with tempfile.TemporaryDirectory() as tmp:
    exe = f"{tmp}/alias"
    subprocess.run(["clang", "-w", "-fobjc-arc", "-framework", "Foundation", "-I", str(KRW), str(HERE / "alias.m"), "-o", exe], check=True)
    look = lambda m, b: subprocess.run([exe, m, b], check=True, capture_output=True, text=True).stdout.strip()
    for m in BOTH + RELEASE_ONLY + OTHERS:
        base = look(m, "24A446")
        for b in ("24A435", "24A437"):
            shared = m in BOTH or (m in RELEASE_ONLY and b == "24A437")
            ok = look(m, b) == (base if shared else "unsupported 0") and (not shared or not base.endswith(" 0"))
            bad += not ok
            print("ok  " if ok else "FAIL", m, b, "same as 24A446" if shared else "no profile")
        ok = look(m, "24A5390f") == "unsupported 0"
        bad += not ok
        if not ok: print("FAIL", m, "a 27.0 beta must not match")
sys.exit(bool(bad))
