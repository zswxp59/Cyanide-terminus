#!/usr/bin/env python3
"""One-shot tweaks live in Settings > Tweaks only, never in the package list."""
import pathlib
import re

CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
catalog = (CY / "installer/PackageCatalog.m").read_text()
settings = (CY / "SettingsViewController.m").read_text()
gates = (CY / "ios27_availability.m").read_text()


def method(name):
    start = settings.index(f"- (NSArray<NSDictionary *> *){name}\n")
    return settings[start:settings.index("\n}\n", start)]


tweaks, system = method("allTweakBundleRows"), method("allSystemBundleRowsUnfiltered")
for section, title in {
    "SectionLockScreenDuration": "Lock Screen Duration",
    "SectionAutomationBanners": "Automation Banners",
    "SectionPasscodeTheme": "Passcode Style",
    "SectionOTA": "OTA Updates",
    "SectionNanoRegistry": "Watch Pairing",
    "SectionCallRecordingSound": "Call Recording Sound",
    "SectionHideHomeBar": "Hide Home Bar",
    "SectionParallax": "Parallax",
    "SectionAirDrop": "AirDrop for Everyone",
    "SectionLiquidGlass": "Liquid Glass",
}.items():
    assert f'name:@"{title}' not in catalog, f"{title} is still a package"
    assert section not in catalog, f"{section} is still used by a package"
    assert tweaks.count(f"@({section})") == 1, f"{title} is missing from Settings > Tweaks"
    assert section not in system, f"{title} is still under System"
    assert re.search(rf"case {section}:\s+return self\.\w+Rows;", settings), f"{title} has no page"
    assert f"if (s == {section})" in settings, f"{title} has no explanation"

# Both used to be blocked on iOS 27 through the package list.
assert re.search(r'SectionHideHomeBar:\s+return ios27_unavailable_tool\(@"homebar"\)', gates)
assert re.search(r'SectionCallRecordingSound:\s+return ios27_unavailable_tool\(@"callrecording"\)', gates)
print("one-shot tweaks tests OK")
