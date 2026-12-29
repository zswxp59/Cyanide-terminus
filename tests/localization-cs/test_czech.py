#!/usr/bin/env python3
"""Czech language pack: complete key/pattern coverage and intact format syntax."""
import plistlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "Cyanide"
DE = plistlib.loads((BASE / "Localization-de.plist").read_bytes())
CS = plistlib.loads((BASE / "Localization-cs.plist").read_bytes())
LANG = (BASE / "Localization/CyanideLanguage.m").read_text()

FORMAT = re.compile(r"%(?:[0-9]+\$)?[-+ #0]*[0-9]*(?:\\.[0-9]+)?(?:hh|h|ll|l|z|t|j)?[@dDuUxXoOfeEgGcCsSpaAn%]")


def placeholders(text):
    return sorted(m.group(0) for m in FORMAT.finditer(text) if m.group(0) != "%%")


def main():
    assert set(CS) == {"strings", "patterns"}
    assert list(CS["strings"]) == list(DE["strings"])
    assert len(CS["strings"]) == len(DE["strings"]) == 510
    assert CS["patterns"] and len(CS["patterns"]) == len(DE["patterns"]) == 13
    for de, cs in zip(DE["patterns"], CS["patterns"]):
        assert de["pattern"] == cs["pattern"], de["pattern"]
        assert placeholders(de["template"]) == placeholders(cs["template"])
        assert cs["template"].strip()
    for key, value in CS["strings"].items():
        assert value.strip(), key
        assert placeholders(key) == placeholders(value), key
    assert '@"cs"' in LANG and '@"Čeština"' in LANG
    assert 'hasPrefix:@"cs"' in LANG
    print("PASS: Czech localization covers every key and preserves format placeholders")


if __name__ == "__main__":
    main()
