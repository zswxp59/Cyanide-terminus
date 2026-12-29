# Cyanide Terminus — Beta 4

> ⚠️ **Still an early beta.** On iOS 27, a tweak run can crash or restart your iPhone. Most tweaks last until the next respring or reboot, but tools that change files, such as Block Updates, stay on until you undo them. Back up anything important first.

Beta 4 fixes a cause of resprings and adds iOS 27.0. It also brings back Process Viewer and several file tools, and can block iOS updates again.

The app shows this beta as version 2.0.3. Beta 3 was 2.0.2.

**Before you update:** restart your iPhone, then install Beta 4 over Beta 3.

**On iOS 17, 18 or 26?** Stay on [Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2). Beta 4 only runs on iOS 27.

## Fixed

- **Resprings during a run:** a run could keep the Home Screen busy for so long that iOS restarted it. Cyanide now pauses regularly so the Home Screen can respond. A test run on an iPhone 17 Pro Max with 27.0.1 finished without a respring.
- **Cyanide using too much power after a run:** a helper thread could keep running until iOS closed Cyanide. It now stops when it's no longer needed.
- **Restart needed after force-closing Cyanide:** if Cyanide was closed during a session, it refused to run again until you restarted. It can now clean up the old session and continue, which worked in a test on a phone. If a restart is still needed, Cyanide tells you.
- **Kernel download failures:** Cyanide now tries up to three times. If it still fails, the log shows the reason.
- **Uneven icon sizes:** with a custom icon size, neighbouring Home Screen icons could differ by a pixel. They're now all the same size.
- **Phone freezing after setting Lock Screen Duration:** Cyanide kept its connection to the Home Screen open for too long. It now closes it straight away. Reading the current value is also much faster, and slow steps show their progress.
- **Update check:** Cyanide looked in the old project and never found a beta. This also means Betas 1 to 3 can't tell you about Beta 4.
- **Main screen on small iPhones:** long texts, for example in German, ran past the edge of their cards. They now wrap, and the tool descriptions that were still in English are translated.

## New: iOS 27.0

The first iOS 27.0 release is now enabled. It uses the same setup as 27.0.1, because the parts of Apple's kernel that Cyanide needs are identical in both. It hasn't been tested on a phone with 27.0 yet. Betas of iOS 27 still aren't supported.

## Available again on iOS 27

- **Process Viewer** shows running processes with their CPU use and other live details, and can refresh by itself. It doesn't need a run or kernel access. Force Quit isn't available on iOS 27 yet.
- **System Info** is available from the Home tab again. Battery details may need kernel access, and Cyanide asks before starting a run. The rest works without one.
- **OTA Updates** can block iOS updates again, in a new way. See below.

The following tools change system files. **They haven't been confirmed on a phone yet, so use them at your own risk.** If kernel access is needed, Cyanide asks before it starts.

| Tool | Status |
| --- | --- |
| Supervision, MobileGestalt, Watch Pairing, Call Recording Sound, 3-App Limit | Not confirmed yet |
| Root Access (read-only) in File Browser | Not confirmed yet |
| Daemon Manager and System Cleanup | Not confirmed yet |

These tools can't get the file access they need on every iPhone yet. They should have it on:

- **27.0 and 27.0.1:** iPhone 14 Pro, 14 Pro Max, 15, 15 Pro, 15 Pro Max, 16, 16 Pro, 16 Pro Max, 16e, 17, 17 Pro, 17 Pro Max, Air, 18 Pro and one of the two 18 Pro Max models (`iPhone19,3`)
- **27.1:** iPhone Duo
- **27.2.1:** iPhone 11, 11 Pro, SE (2nd generation), 17 Pro, 17 Pro Max, Air and Duo

## Blocking iOS updates

iOS 27 can force its update services to stay on, so turning them off no longer works. Where Cyanide detects this, Settings → Tweaks → OTA Updates now has **Block Updates**, which makes those services look for updates in the wrong place. It worked on an iPhone 11 Pro with 27.2.1: after a restart, Software Update can no longer check for updates. Other iPhones haven't been tested yet.

The method comes from [Stasis](https://github.com/forcequitOS/Stasis) by [forcequitOS](https://github.com/forcequitOS). Thank you!

- **Restart** after blocking updates or allowing them again.
- **An update message or badge that is already shown can stay.** iOS doesn't let Cyanide remove it.
- **Other Apple downloads can stop too**, such as fonts or Siri voices.
- **Allow Updates Again** puts the previous settings back. Use it before you delete Cyanide.

It needs the same file access as the tools above. Daemon Manager also marks other services that iOS won't let you turn off.

## Changed

- **Cache Cleaner is now System Cleanup on iOS 27.** It only deletes crash logs. For app caches, use [WQ Files](https://github.com/kolbicz/WQFiles), a separate app from the same developer that doesn't need kernel access. System Cleanup and File Browser both link to it.
- **One-time tweaks moved to Settings → Tweaks:** Lock Screen Duration, Automation Banners, Watch Pairing, Call Recording Sound and Hide Home Bar. They save a change once, so they no longer appear as packages.
- **Terminus Offset Probe is gone.** To report a problem, send the newest log from Cyanide's Log tab instead.

## Supported iPhones on iOS 27

Both the model and the exact iOS build must match. You can find your build in Settings → General → About by tapping iOS Version.

**Tweaks confirmed**

Everything here except the iPhone 17 Pro Max was confirmed by testers with Beta 3. Thank you!

| iPhone | iOS |
| --- | --- |
| iPhone 14 Pro, 15 Pro | 27.0.1 (`24A446`) |
| iPhone 17 | 27.2 (`24B119`) |
| iPhone 17 Pro | 27.2.1 (`24B156`) |
| iPhone 17 Pro Max | 27.0.1 (`24A446`) |
| iPhone Air | 27.0.1 (`24A446`) |
| iPhone 18 Pro | 27.0.1 (`24A446`) |

**Tweaks enabled, but not confirmed with Cyanide**

This covers every other combination in the table. iOS 27.0 means `24A437`, or `24A435` on the iPhone 13 to 17 models.

| iPhone | iOS |
| --- | --- |
| iPhone 13 mini, 13, 13 Pro, 13 Pro Max | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone SE (3rd generation) | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone 14, 14 Plus, 14 Pro, 14 Pro Max | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone 15, 15 Plus, 15 Pro, 15 Pro Max | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone 16, 16 Plus, 16 Pro, 16 Pro Max, 16e | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone 17, 17 Pro, 17 Pro Max, 17e, Air | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone 18 Pro, 18 Pro Max | 27.0, 27.0.1, 27.2, 27.2.1 |
| iPhone Duo | 27.1 (`24A94425`, `24A94232`), 27.2.1 (`24B91034`) |

The iPhone 16, 16 Plus, 16 Pro and 16 Pro Max probably don't work on 27.2 and 27.2.1 yet. See [Known problems](#known-problems).

On the iPhone 14 with 27.2.1, a tester confirmed kernel access with Terminus itself ([#123](https://github.com/kolbicz/Cyanide-terminus/issues/123)), but not tweaks in Cyanide yet.

**Tweaks don't work yet**

| iPhone | iOS |
| --- | --- |
| iPhone 11, 11 Pro, 11 Pro Max | 27.2, 27.2.1 |
| iPhone SE (2nd generation) | 27.2, 27.2.1 |

Tools that only change files can still work on these. Block Updates did on an iPhone 11 Pro with 27.2.1.

**Removed for now:** the iPhone 12 mini, 12, 12 Pro and 12 Pro Max. Beta 3 accepted them, but kernel access fails on real phones ([#88](https://github.com/kolbicz/Cyanide-terminus/issues/88), [#91](https://github.com/kolbicz/Cyanide-terminus/issues/91)).

iPads aren't supported yet.

## Known problems

- **iPhone 16, 16 Plus, 16 Pro and 16 Pro Max on 27.2 and 27.2.1:** tweaks probably don't work yet. Beta 4 tried to fix the "zero64 did not reach the pinned post-store failure" error ([#32](https://github.com/kolbicz/Cyanide-terminus/issues/32), [#81](https://github.com/kolbicz/Cyanide-terminus/issues/81), [#92](https://github.com/kolbicz/Cyanide-terminus/issues/92)), but on an iPhone 16 Pro with 27.2.1 the run still fails, now with "S9 carriers loaded but their stores were not observed". Cyanide stops there, before it applies any tweaks.
- **Lock Screen Duration and Automation Banners can restart the iPhone 11, 11 Pro, 11 Pro Max and SE (2nd generation) on iOS 27.** Don't use either on these models with Beta 4. Saving Lock Screen Duration crashed an iPhone 11 Pro on 27.2.1, and Automation Banners uses the same connection to the Home Screen. We're working on a fix, but iOS 27.2.1 also protects the file that stores the lock screen setting, so it may stay unavailable there.
- **Block Updates can get stuck after you apply tweaks:** it seems to do nothing for a few minutes, then fails without blocking updates. Restart your iPhone and use Block Updates before you apply any tweaks. This is fixed for the next beta.
- **Crashes that Beta 4 may not fix:** Beta 3 testers reported them on the iPhone 15 with 27.0.1 ([#47](https://github.com/kolbicz/Cyanide-terminus/issues/47)), the iPhone 18 Pro Max with 27.2.1 ([#59](https://github.com/kolbicz/Cyanide-terminus/issues/59)), the iPhone 14 Pro with 27.0.1 ([#63](https://github.com/kolbicz/Cyanide-terminus/issues/63)) and the iPhone Air with 27.0.1 ([#21](https://github.com/kolbicz/Cyanide-terminus/issues/21)).
- **iPhone 18 Pro:** Drag Coefficient and Auto-Close Switcher Cards may not apply ([#12](https://github.com/kolbicz/Cyanide-terminus/issues/12)).
- **Icons can move after a restart:** if you use a larger Home Screen grid or Dock, iOS may move the extra icons to another page.

## Still turned off on iOS 27

These stay visible but are disabled, and Cyanide shows the reason.

- **Live tweaks:** StatBar, NSBar, NiceBar Lite, Axon Lite, Gravity Lite, SnowBoard Lite, LiveWP, Dynamic Stage Lite, FastLockX Lite, QuickLoader and RepoTweaks
- **Tools that change protected system files:** Hide Home Bar and Font Overwrite
- **Tools that need other system processes:** Location Simulator, Powercuff, CarPlay without Siri, JIT Enabler and App Decrypt
- **Not adapted to iOS 27:** iPad Dock and SpringBoard Tools

## Help us confirm your iPhone

If your iPhone isn't confirmed yet, start with one simple tweak, such as Disable App Library, and tell us whether it applied. We'd especially like to hear from anyone with an iPhone on 27.0. Open an [issue](https://github.com/kolbicz/Cyanide-terminus/issues/new/choose) with your model, build and newest Cyanide log, plus the panic log if it restarted.

## Credits

iOS 27 support is built on [Terminus](https://github.com/Revealer-team/Terminus) by the Revealer team. See the [Terminus credits](https://github.com/Revealer-team/Terminus#credits) for the full list. The new file access is based on the sandbox token method from [FilzaJailed27](https://github.com/34306/FilzaJailed27) by [Huy Nguyen](https://github.com/34306) (`@Little_34306`). See the [FilzaJailed27 credits](https://github.com/34306/FilzaJailed27#credit) for the full list. Block Updates uses the settings from [Stasis](https://github.com/forcequitOS/Stasis) by forcequitOS (MIT License, © 2025 Taj • forcequitOS), which is based on OTADisabler by ichitaso. Process Viewer is based on research from [SysMetricMeasurement](https://github.com/abooodix0/SysMetricMeasurement) by abooodix0. Other file tools use [hotd0g](https://github.com/lostfnm/hotd0g) by Simon Münch (lostfnm), through its version in [WQ Files](https://github.com/kolbicz/WQFiles). Cyanide's Terminus code is under GPL-3.0 and the rest is under AGPL-3.0. You can read both licenses in the app under Settings → About → Licenses.

The contributors from [Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2) and [Beta 3](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-3) are credited in their notes.

## Source code

This build was made from commit `01f4382` (tag `beta-4`).
