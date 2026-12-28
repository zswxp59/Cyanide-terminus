#!/usr/bin/env python3
"""Terminus derives carriers dynamically; shipped model templates must stay intact.

Upstream removed the per-target static carrier table. The KRW target plan now
comes from the exact kernelcache plus the live ANE subtype, and the sealed HWX
files in target.m are the only model identities left to check. Cyanide keeps a
small machine/build identifier manifest for its own offset allowlist.
"""
import hashlib, pathlib, re, sys
SRC = pathlib.Path(__file__).resolve().parents[2] / "Cyanide" / "terminus"
TARGET = (SRC / "sources/krw/target.m").read_text()
IDENTITIES = (SRC / "sources/krw/target_profile.m").read_text()
bad = 0

templates = {}
for block in re.findall(r'static const KRWTemplate \w+ = \{(.*?)\};', TARGET, re.S):
    name = re.search(r'"([^"]+)"', block)[1]
    size = int(re.search(r',\s*(\d+)\s*,', block)[1])
    sha = re.search(r'"([0-9a-f]{64})"', block)[1]
    templates[name] = (size, sha)

required = {
    "read_template", "read_h12_template", "read_h13_template", "read_s6_template",
    "read_s9_template", "write_max_template", "write_exact6_template",
    "zero_template", "zero_h12_template", "zero_h18_template",
    "zero_s6_template", "zero_s9_template",
}
for name, (size, sha) in sorted(templates.items()):
    file = SRC / "resources" / (name + ".hwx")
    if not file.is_file():
        print("FAIL", name, "missing"); bad += 1; continue
    data = file.read_bytes()
    ok = (len(data), hashlib.sha256(data).hexdigest()) == (size, sha)
    print("ok  " if ok else "FAIL", name, f"{len(data)} bytes")
    bad += not ok
bad += required != set(templates)
for name in sorted(required ^ set(templates)):
    print("FAIL template set mismatch:", name)

# Identity rows must be unique machine/build pairs with the canonical name.
rows = re.findall(r'\.identifier = "([^"]+)", \.machine = "([^"]+)", \.build = "([^"]+)"', IDENTITIES)
seen = set()
for ident, machine, build in rows:
    key = (machine, build)
    ok = key not in seen and ident.startswith(machine.lower() + "-" + build)
    seen.add(key)
    if not ok:
        print("FAIL identity", ident, machine, build); bad += 1
print("ok  " if len(rows) == 108 == len(seen) else "FAIL", f"{len(rows)} identity rows")
bad += len(rows) != 108 or len(seen) != 108
sys.exit(bool(bad))
