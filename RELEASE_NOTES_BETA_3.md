# Cyanide Terminus — Beta 3

> ⚠️ **Still an early beta.** On iOS 27, a tweak run can crash or restart your iPhone. Tweaks last until the next respring or reboot. Back up anything important first.

Beta 3 fixes a cause of restarts during a run, brings back the first file tools, and lets many more iPhones try Cyanide.

The app shows this beta as version 2.0.2. Beta 2 was 2.0.1.

**Before you update:** restart your iPhone, then install Beta 3 over Beta 2.

**On iOS 17, 18 or 26?** Stay on [Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2). Beta 3 only runs on iOS 27.

## Supported iPhones on iOS 27

Both the model and the exact iOS build must match. You can find your build in Settings → General → About by tapping iOS Version. The first iOS 27.0 release and its betas aren't supported.

**Tweaks confirmed**

| iPhone | iOS |
| --- | --- |
| iPhone 17 Pro Max | 27.0.1 (`24A446`) |

**Tweaks enabled, but not confirmed with Cyanide**

| iPhone | iOS |
| --- | --- |
| iPhone 12 mini, 12, 12 Pro, 12 Pro Max | 27.0.1 (`24A446`), 27.2 (`24B119`), 27.2.1 (`24B156`) |
| iPhone 13 mini, 13, 13 Pro, 13 Pro Max | 27.0.1, 27.2, 27.2.1 |
| iPhone SE (3rd generation) | 27.0.1, 27.2, 27.2.1 |
| iPhone 14, 14 Plus, 14 Pro, 14 Pro Max | 27.0.1, 27.2, 27.2.1 |
| iPhone 15, 15 Plus, 15 Pro, 15 Pro Max | 27.0.1, 27.2, 27.2.1 |
| iPhone 16, 16 Plus, 16 Pro, 16 Pro Max, 16e | 27.0.1, 27.2, 27.2.1 |
| iPhone 17, 17 Pro, 17e, Air | 27.0.1, 27.2, 27.2.1 |
| iPhone 17 Pro Max | 27.2, 27.2.1 |
| iPhone 18 Pro, 18 Pro Max | 27.0.1, 27.2, 27.2.1 |
| iPhone Duo | 27.1 (`24A94425`, `24A94232`), 27.2.1 (`24B91034`) |

Most of the new entries were worked out from Apple's kernel files, without the phone. A run may do nothing, or it may crash or restart the phone.

**Tweaks don't work yet**

| iPhone | iOS |
| --- | --- |
| iPhone 11, 11 Pro, 11 Pro Max | 27.2 (`24B119`), 27.2.1 (`24B156`) |
| iPhone SE (2nd generation) | 27.2 (`24B119`), 27.2.1 (`24B156`) |

Kernel access is confirmed only on the iPhone 11 Pro with 27.2.1. The step that applies tweaks still fails there.

**Removed for now:** the iPhone SE (2nd generation) on 27.0.1. Beta 2 accepted it, but its profile isn't safe to run. The iPhone 11, 11 Pro and 11 Pro Max aren't supported on 27.0.1 either.

## Fixed

- **Restarts during a run:** Cyanide could hold a lock that iOS's power monitoring was waiting for, until iOS restarted the iPhone. Power monitoring now skips that thread. If you still get restarts, please send the log.
- **Wrong kernel offsets** on the iPhone 13 Pro, 15 Pro, 15 Pro Max, 16 Pro, 16 Pro Max and 16e with 27.0.1. This may help with the lockups on the iPhone 15 Pro Max ([#3](https://github.com/kolbicz/Cyanide-terminus/issues/3)), but nobody has confirmed it yet.
- **When only a restart helps,** Cyanide now tells you to restart instead of offering another run. The **Restart…** button explains how, and can start a shortcut named "Restart Device" if you create one.
- **Background battery use:** Cyanide no longer keeps itself awake in the background if you haven't run anything since opening it. After a run it still stays awake, so close it in the app switcher when you're done.

## Available again on iOS 27

- **File Browser, Wallet Card Art, Tendies Wallpapers and Passcode Style** work without a tweak run. They only reach files in `/private/var/mobile`. File Browser was tried on an iPhone 17 Pro Max with 27.0.1. The other three haven't been tried on a phone yet.
- **App Switcher Grid** stays on after you close Cyanide. To turn it off, respring.
- **System Info** reads the battery only when you tap it, which may need a run first. The Apps list isn't available on iOS 27.
- **Reboot** needs a successful run since you last opened Cyanide.

## Changed

- **Run Exploit** is gone from the Home screen. You don't need it, because Cyanide gets kernel access by itself when you apply a tweak.

## Still turned off on iOS 27

These stay visible but are disabled, and Cyanide shows the reason.

- **Live tweaks:** StatBar, NSBar, NiceBar Lite, Axon Lite, Gravity Lite, SnowBoard Lite, LiveWP, Dynamic Stage Lite, FastLockX Lite, QuickLoader and RepoTweaks
- **Tools that need more file access:** Cache Cleaner, MobileGestalt, Call Recording Sound, Hide Home Bar, OTA Updates, Supervision, Watch Pairing Override, Font Overwrite, App Decrypt, JIT Enabler and 3-App Limit
- **Tools that need other system processes:** Process Viewer, Daemon Manager, Location Simulator, Powercuff and CarPlay without Siri
- **Not adapted to iOS 27:** iPad Dock and SpringBoard Tools

## Help us confirm your iPhone

If your iPhone is in the "not confirmed" table, start with one simple tweak, such as Disable App Library, and tell us whether it applied. Open an [issue](https://github.com/kolbicz/Cyanide-terminus/issues/new/choose) with your model, build and Cyanide log, plus the panic log if it restarted. To get a new iPhone or build added, use the device profile request form there.

## Credits

iOS 27 support is built on [Terminus](https://github.com/Revealer-team/Terminus) by the Revealer team. See the [Terminus credits](https://github.com/Revealer-team/Terminus#credits) for the full list. The file tools use [hotd0g](https://github.com/lostfnm/hotd0g) by Simon Münch (lostfnm), through its version in [WQ Files](https://github.com/kolbicz/WQFiles). Cyanide's Terminus code is under GPL-3.0 and the rest is under AGPL-3.0. You can read both licenses in the app under Settings → About → Licenses.

New device support in this beta also builds on work by:

- **iPhone 15:** MakrSas
- **iPhone 14 Pro:** aAneiber
- **iPhone Air (27.0.1):** Cheese333334 and [Terminus PR 48](https://github.com/Revealer-team/Terminus/pull/48)

The contributors from [Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2) are credited in its notes.

## Source code

This build was made from commit `c9c6881` (tag `beta-3`).
