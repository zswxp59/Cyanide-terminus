#!/usr/bin/env python3
"""The chosen Dock app stays chosen, and the log says why it wasn't added.

Every launch used to replace WhatsApp with the default Watusi, so nothing was
added on a phone that only has WhatsApp.
"""
import re
from pathlib import Path
CY = Path(__file__).resolve().parents[2] / "Cyanide"
S = (CY / "SettingsViewController.m").read_text()
assert "net.whatsapp.WhatsApp" not in S
writes = re.findall(r"setObject:(\w+)\s+forKey:kSettingsSBCDockAppBundleID", S)
assert sorted(writes) == ["bundleID", "kSBCDefaultDockAppBundleID"], writes   # the picker and Reset only
i = S.index("void settings_reset_sbc_defaults(void)"); assert "kSBCDefaultDockAppBundleID forKey:" in S[i:S.index("\n}\n", i)]
T = (CY / "tweaks/sbcustomizer.m").read_text()
i = T.index("static bool auto_add_app_to_dock("); add = T[i:T.index("\n}\n", i)]
for reason in ("app not installed", "dock full", "top-level source not found"):
    at = add.index(reason); assert "log_user(" in add[at:add.index("return", at)], reason
print("dock app ok")
