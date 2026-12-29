## Supported devices

**Selected iPhones on iOS 27.0 – 27.2.1, through the Terminus ANE primitive.** Each model and build needs its own offsets, so only the ones listed here work.

| | |
| --- | --- |
| 🧪 Terminus (beta) | Tweaks confirmed with Beta 5 or its previews: iPhone 11 Pro on **27.2.1**, iPhone 12 Pro on **27.0.1**, iPhone 13 on **27.0** (`24A435`), iPhone 17 Pro on **27.0** and **27.2.1**, iPhone 17 Pro Max on **27.0** and **27.0.1**, iPhone Air on **27.0.1**, iPhone 18 Pro Max on **27.2** and **27.2.1**; see [Beta 5](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-5). The rows below may still list some of these as untested |
| 🧪 Terminus (untested) | iPhone 17 Pro (`iPhone18,1`) and iPhone 17 (`iPhone18,3`, from PR #16) on iOS **27.0.1** (`24A446`) — same kernel and offsets as the 17 Pro Max, but no tweaks run on these phones yet |
| 🧪 Terminus (untested) | Community profiles from Terminus pull requests, not yet run with Cyanide: iPhone 17 Pro / 17 Pro Max (`iPhone18,1` / `iPhone18,2`) on **27.2.1** (`24B156`); iPhone 16e (`iPhone17,5`), iPhone 17e (`iPhone18,5`, new kernelcache, address profile + rcfinder-drafted RemoteCall, unverified), iPhone 18 Pro Max non-US (`iPhone19,7`, same kernel as the 18 Pro), iPhone 16 Pro (`iPhone17,1`, from PR #10), iPhone 16 Pro Max (`iPhone17,2`), iPhone 16 (`iPhone17,3`) and iPhone 16 Plus (`iPhone17,4`), all with the same kernel and offsets as the 16 Pro, `iPhone19,3`, iPhone 13 Pro (`iPhone14,2`) and iPhone 13 Pro Max (`iPhone14,3`, same kernel and offsets as the 13 Pro) on **27.0.1** (`24A446`); iPhone 15 (`iPhone15,4`, from PR #51) and iPhone 15 Plus (`iPhone15,5`, same kernel and offsets), iPhone 14 Pro (`iPhone15,2`) and iPhone 14 Pro Max (`iPhone15,3`), both from PR #40 with the iPhone 15's offsets, on **27.0.1** (`24A446`); iPhone Duo (`iPhone19,4`) on `24B91034`; iPhone 15 Pro (`iPhone16,1`) on **27.0.1** (`24A446`, from PR #33); iPhone 17 (`iPhone18,3`) on **27.2.1** (`24B156`, from PR #34); iPhone Air (`iPhone18,4`) on **27.0.1** (`24A446`, from PR #48 and [terminus-iphone-air](https://github.com/Cheese333334/terminus-iphone-air)) and **27.2.1** (`24B156`, from PR #38 and Fluidity PR #4). The iPhone 14 (`iPhone14,7`), iPhone 14 Plus (`iPhone14,8`) and iPhone SE 3 (`iPhone14,6`) are on 27.0.1 (`24A446`); the first two share a kernelcache and the SE 3 has its own. The A15 iPhone 13 family now also has 27.2 (`24B119`) and 27.2.1 (`24B156`) targets: `iPhone14,2`–`14,5` share one exact kernel per build, `iPhone14,6` has its own, and `iPhone14,7`/`14,8` share another. The derived PID hashes and A15 thread fields agree between the two builds, but the kernel SHAs differ, so the builds use separate RemoteCall targets. The iPhone 12 (`iPhone13,2`) and iPhone 12 Pro (`iPhone13,3`) on 27.0.1 (`24A446`) now have the A14/H13 RemoteCall target ported from PR #70; a tester has run tweaks on the 12 Pro, but not on the 12 yet. The iPhone 12 mini (`iPhone13,1`) and iPhone 12 Pro Max (`iPhone13,4`) remain blocked. The iPhone 13 (`iPhone14,5`) shares the 13 Pro's 24A446 kernelcache, and the 13 mini (`iPhone14,4`) has its own. All `iPhone14,x`–`iPhone19,x` model/build pairs on 27.0.1, 27.2 and 27.2.1 now have exact-build target profiles and RemoteCall targets; testers have confirmed tweaks on the iPhone 18 Pro and iPhone Air on 27.0.1 and the iPhone 17 on 27.2, and I have on the iPhone 17 Pro Max on 27.0.1. The beta-only 24B5089g iPhone 14 Pro Max target remains blocked. On the iPhone 13, iPhone 13 mini, iPhone 13 Pro, 13 Pro Max, iPhone 14, iPhone 14 Plus and iPhone SE 3, the RemoteCall target is PID-hash-only (`allproc`/platform policy are zero), so tools that need the process list may not work. Reports welcome: apply SBCustomizer and post the log on a [device profile issue](https://github.com/kolbicz/Cyanide-terminus/issues/new/choose) |
| 🧪 Terminus (untested) | iPhone 13 to iPhone 17 models (including SE 3, 16e, 17e and Air) on iOS **27.0** (`24A437`) and its release candidate (`24A435`), and iPhone 18 Pro / 18 Pro Max on `24A437`. They use their 27.0.1 profiles, because Apple's kernel and Neural Engine driver are identical in both versions. Testers have run Cyanide on 27.0 on the iPhone 13, 17 Pro and 17 Pro Max |
| 🧪 Terminus (beta, A13) | iPhone 11 / 11 Pro / 11 Pro Max / SE (2nd generation) on iOS **27.2** (`24B119`) and **27.2.1** (`24B156`) — SpringBoard RemoteCall restored through upstream's 39-bit Legacy engine. Kernel read/write, target memory read/write and a Zero Wake Animation run were confirmed on the iPhone 11 Pro with 27.2.1. The other A13 models and 24B119 have not been run on a device; A13 target memory is slower than the 42-bit path |
| 🧪 Terminus (preliminary, A13) | iPhone 11 / 11 Pro / 11 Pro Max / SE (2nd generation) on iOS **27.0.1** (`24A446`) and iOS **27.0** (`24A437`) — newly admitted for tester validation. Apple's 27.0 and 27.0.1 A13 kernel and ANE driver are byte-identical. A tester's iPhone 11 on 27.0.1 stopped before getting kernel access ([#53](https://github.com/kolbicz/Cyanide-terminus/issues/53)); the others have not been run. Reports welcome. |
| ❌ Not supported | iOS 26 and earlier, iOS **27.3** and later, and any iOS 27 device or build not listed above |

**Device not listed?** On iOS 27 each device and build needs its own offsets. See [Adding a device](CONTRIBUTING-offsets.md): you can request yours from the app's **Share Device Info** button, derive offsets from Apple's kernelcache without the device, or test unverified profiles.

**Memory Integrity Enforcement (iPhone 17 / A19 and M5) blocks the DarkSword exploit, not the Terminus ANE primitive.** On iOS 27, Cyanide uses [Terminus](https://github.com/Revealer-team/Terminus) and admits only exact machine/build pairs whose kernel offsets and ANE geometry have been ported. The iPhone 17 Pro Max has now been run on-device and applies tweaks; the A13 SpringBoard Legacy RemoteCall path is enabled and the iPhone 11 Pro applied a tweak in testing. Unknown iOS 27 targets fail before ANE initialization.

> **Terminus status (Beta 5, iOS 27 is early beta — expect breakage):** Beta 5 moves the primitive to the newer upstream Terminus core. On the iPhone 11 Pro (27.2.1) it passes kernel read/write, the A13 Legacy RemoteCall and target-memory self-tests, and a Zero Wake Animation run; steady-state A13 calls now use the socket carrier, cutting the self-test from 132 s to 39.5 s and the Hide App Library run to 65 s without restarting SpringBoard. The same A13 path is enabled on 27.2, but other A13 models and builds have not been run on-device. A13 on 27.0.1 (`24A446`) and 27.0 (`24A437`) is preliminary and failed on a tester's iPhone 11 with 27.0.1. On the iPhone 17 Pro Max (27.0.1) the new core, live layout resolver and 42-bit Duo RemoteCall self-tests pass, including handler cleanup, and a 3,355-call tweak run completed in 23.0 s after the RemoteCall speed fix. **The iPad Air 5 (`iPad13,17`) remains disabled in Beta 5: its local M1 support branch is still being ported.** Other device results in the table come from earlier betas unless the first row lists them. The 39-bit Legacy RemoteCall engine now backs A13 sessions; the 42-bit path still uses Cyanide's existing orchestration layer.

**On iOS 17.0 – 18.7.1 or 26.0 – 26.0.1?** Stay on
[Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2), the
last version that supports them. Newer versions only run on iOS 27.

Cyanide does not jailbreak the device: tweaks are applied in memory for the
current boot. It is tied to exact machine and build profiles, and refuses to run
on anything else.

## Tweaks

Installed from the in-app Installer, except the one-shot tweaks under
[Settings → Tweaks](#settings--tweaks). Most tweaks are applied in memory for the
current boot, and a respring undoes them. A few write files or system settings
that last beyond a respring or reboot: the OTA blocker, the call recording
sound, Passcode Style, Lock Screen Duration, Parallax, AirDrop for
Everyone, Automation Banners, Watch Pairing, Supervision and the Daemon Manager stay until you switch them off in Cyanide, and
the Cache Cleaner deletes what you select.

On iOS 27 (Terminus), **OTA Updates**, **Supervision**, **Watch Pairing Override**,
**MobileGestalt** and **Call Recording Sound** use Terminus sandbox-extension
tokens for `/` and `/private/var` plus APFS inode owner/mode writes, so they edit
data-volume files rather than the sealed system volume. They are enabled in the
UI but **not yet tested on a physical device** (see
[FILE-BASED-TWEAKS-PLAN.md](FILE-BASED-TWEAKS-PLAN.md) for verification steps and
remaining tools). Hide Home Bar remains off on iOS 27 for now. Block Updates
in **OTA Updates** was tested on an iPhone 11 Pro with 27.2.1.

### Home Screen

| Tweak | What it does |
| --- | --- |
| **SBCustomizer** | Custom dock, grid, app placement, and page counts |
| **Home Layout Extras** | Extra home/dock padding and per-icon scaling |

### SpringBoard

| Tweak | What it does |
| --- | --- |
| **Axon Lite** | Group Notification Center requests by app |
| **App Switcher Grid** | Grid-style app switcher |
| **iPad Dock** | iPad-style Dock with the App Library button |
| **Locked App Previews** | Notification previews for apps locked with Face ID (iOS 18+) |
| **CarPlay without Siri** | Lifts iOS 18's "To use CarPlay, enable Siri" lock-out while Siri stays off, per connection: Control Center button, Shortcuts action (for a "When CarPlay connects" automation), `cyanide://carplay` or Run |
| **SpringBoard Tools** | Apply the dock, folder and Control Center look from Settings → Lara with the other tweaks |
| **QuickLoader** | Executes custom .js code |
| **Disable App Library** | Remove the App Library page |
| **Disable Icon Fly-In** | Skip the icon spring animation |
| **Hide New App Dots** | No blue dot next to new or updated apps |
| **Hide Dock Background** | No glass or blur behind the Dock icons |
| **Hide Page Dots** | No page dots on the Home Screen; the Search button stays |
| **Zero Wake Animation** | Snap on instantly when waking |
| **Zero Backlight Fade** | Instant lock/unlock backlight |
| **Double-Tap to Lock** | Lock with a wallpaper double-tap |
| **Drag Coefficient** | Custom SpringBoard animation speed multiplier |

### Status Bar

| Tweak | What it does |
| --- | --- |
| **StatBar** | Battery temperature + free RAM overlay |
| **NSBar** | Network speed overlay in the status bar |
| **NiceBar Lite** | NiceBar-style status labels |

### Theming

| Tweak | What it does |
| --- | --- |
| **SnowBoard Lite** | Local SnowBoard-style icon themes |
| **LiveWP** | Video wallpaper for Home and Lock Screen |

### System

| Tweak | What it does |
| --- | --- |
| **Powercuff** | Underclock the CPU/GPU thermal pressure |
| **Location Simulator** | CoreLocation static point simulation, plus a Location Services on/off switch |
| **Supervision** | Mark the device as supervised (organization "Cyanide"), so supervised-only profile restrictions can be installed |

### Beta

| Tweak | What it does |
| --- | --- |
| **Dynamic Stage Lite** | Two floating app windows, iPad-style |
| **FastLockX Lite** | Face ID retry + unlock controls |

## Tools

On iOS 27, File Browser, Wallet Card Art, Tendies and Passcode Style open files
through hotd0g, so they need no exploit run. They reach folders under
`/private/var/mobile` only, and root access in the File Browser is off. Only the
File Browser has been tried on a phone so far. The other file tools are disabled
on iOS 27 for now. To back up app data or clean app caches on iOS 27, use
[WQ Files](https://github.com/kolbicz/WQFiles), which needs no kernel access.

System Info works on iOS 27 without its app sizes list. Its battery details
need kernel access, and it asks before starting a run. The Reboot button needs a
Run since Cyanide was last opened.

### Settings → Lara

Ideas from [lara](https://github.com/rooootdev/lara) by rooootdev, ported with
his permission.

| Tool | What it does |
| --- | --- |
| **Performance HUD** | Core Animation's frame-rate and GPU overlay, until you turn it off or restart |
| **Debug Overlay** | Apple's internal UIKit inspector; double-tap the status bar to open it |
| **Upside Down** | Let the Home Screen and Lock Screen rotate upside down |
| **Hidden Settings** | Hidden iOS preferences |
| **JIT Enabler** | Open a development-signed app with JIT (emulators and similar) |
| **3-App Limit** | Free the 3-app slots of a free Apple ID's sideloaded apps |
| **Wallet Card Art** | Replace a Wallet card's picture with your own (cosmetic, restorable) |
| **App Decrypt** | Make a decrypted IPA of an installed App Store app |
| **SpringBoard Tools** | Your own tint and blur, or none, for the dock, folders, Control Center, notifications and the app switcher |
| **Font Overwrite** | Replace the system font, its italic and monospaced variants, or the Lock Screen clock, in memory only; plain fonts are adapted on the device |

### Settings → Gravity Lite

Make home-screen icons fall with physics, steered by tilting the device. Not
an Installer package: Activate and Deactivate on its Settings page.

### Settings → Tweaks

These write a file or setting once, so they are not in the Installer.

| Tweak | What it does |
| --- | --- |
| **Lock Screen Duration** | Keep the lock screen awake longer |
| **Parallax** | Stop the wallpaper and icons from moving when you tilt the phone (iOS 27) |
| **AirDrop for Everyone** | Remove the 10-minute limit on receiving from everyone (iOS 27) |
| **Automation Banners** | Hide Shortcuts' "Running your automation" banner |
| **Passcode Style** | Custom Lock Screen passcode keypad artwork |
| **OTA Updates** | Enable or disable over-the-air system updates. Where iOS 27 forces its update services on, it blocks their update checks instead |
| **Watch Pairing** | Pair a newer watch or revive an older one |
| **Call Recording Sound** | Silence disclosure start/stop sounds |
| **Hide Home Bar** | Hide the bottom home indicator, until the next reboot |

### Settings → System

| Tool | What it does |
| --- | --- |
| **Process Viewer** | Userspace process snapshots, live metrics and details; Force Quit uses the kernel-backed viewer (not on iOS 27) |
| **File Browser** | Browse the file system, with a plist editor and optional read-only root access |
| **Daemon Manager** | Turn system daemons off or on (persists) |
| **System Info** | Device, battery and kernel access details |
| **Cache Cleaner** | Delete selected caches. On iOS 27 it is called **System Cleanup** and only deletes crash logs; use [WQ Files](https://github.com/kolbicz/WQFiles) for app caches |

Process Viewer uses MetricMeasurement userspace APIs. Opening and refreshing it
does not start Terminus or acquire kernel R/W. The timer button sets **Auto
Refresh** to Off, 1, 2, 5 or 10 seconds; it pauses while the viewer or app is
in the background, and captures never overlap.

**Location Services** can also be switched from a Control Center control
(iOS 18) or a Shortcuts / Action button action (iOS 17 and later).

**Respring** and **Reboot** are also Control Center buttons (iOS 18) and
Shortcuts / Siri / Action button actions (iOS 17 and later), and can be opened
as `cyanide://respring` and `cyanide://reboot` links once "Respring and reboot
links" is on. Reboot needs kernel access from an earlier run.

**CarPlay without Siri** is also a Control Center button (iOS 18), a Shortcuts
action and a `cyanide://carplay` link. For hands-free use, create a personal
automation in Shortcuts: **CarPlay → Connects → Run Immediately**, with the
"CarPlay without Siri" action. It needs the package turned on and kernel
access from an earlier run.

## Options

Under **Settings → Launch Options**:

| Option | |
| --- | --- |
| **A18 exploit path** | `pe_v3` (default), `pe_v1` (compatibility) or `pe_v2` (legacy fallback). A18/M4 only. |
| **A18 interleaved search, memory shaping, bounded search** | Fine-tuning for the `pe_v1` path. A18/M4 only. |
| **Auto-retry failed chain runs** | Re-run the chain automatically after a miss, up to an attempt cap. |
| **Controlled panic on injection wedge** | Diagnostic: write the log and panic on purpose instead of waiting for a watchdog reset. |
| **Tweak apply speed** | Compatible / Fast / Fastest. Higher settings cut the delay paid between the remote calls that apply a tweak. |
| **Verbose logging** | Full RemoteCall internals in the log, for bug reports. |
| **Location Services links** | Allow `cyanide://location-services` links (off by default). |
| **Respring and reboot links** | Allow `cyanide://respring` and `cyanide://reboot` links (off by default). |
| **Repo sources** | Show or hide the Sources tab and repo tweaks. |
| **Apply Installer changes right away** | With saved kernel access, activating or deactivating a tweak applies just that tweak at once instead of queueing it (on by default). |
| **Keep app alive in background** | Needed by tweaks that keep running while Cyanide is backgrounded. |

Each tweak has its own section in Settings once installed.

## Project status

This repository is a fork of
[`zeroxjf/cyanide`](https://github.com/zeroxjf/cyanide), maintained by
[Kolbicz](https://github.com/kolbicz). Maintenance is focused primarily on
Kolbicz-based tweaks. No other changes are planned, and support is not provided
for tweaks that are not maintained by Kolbicz.

The original Cyanide project is no longer maintained by `zeroxjf`. Anyone may
fork this repository and continue development in accordance with the license.
The original authors and upstream projects remain credited below.

The old README is preserved below for historical context and build details.
Some of its information may be outdated.

<details>
<summary>Archived project README</summary>

<p align="center">
  <img src="https://raw.githubusercontent.com/kolbicz/Cyanide-terminus/main/Cyanide/Assets.xcassets/AppIcon.appiconset/icon-ios-1024x1024.png" alt="Cyanide" width="160">
</p>

<h1 align="center">Cyanide</h1>

**By [@zeroxjf](https://github.com/zeroxjf)** — an iOS tweak runner built on top of the DarkSword kernel r/w primitive.

Cyanide is a fork of [`wh1te4ever/darksword-kexploit-fun`](https://github.com/wh1te4ever/darksword-kexploit-fun)
for iOS kernel research. It wraps the native DarkSword kernel stages in an
Objective-C iOS app, restructures the UI as an Installer/Settings split, and
adds a few reliability fixes for repeated local testing. It does not ship
the browser-delivered WebKit/dyld parts of the original DarkSword chain.

## Project Status

As of v1.3.6, Patreon integration has been removed. All installable Cyanide
tweaks are free and no tweak access depends on account linking.

Previously unreleased work-in-progress tweak code has been opened under the
same AGPL-3.0 license as the rest of the project. Some unfinished entries remain
visible in the app so contributors can find them, but installation stays
disabled until someone finishes and verifies them.

`zeroxjf` is stepping away from active Cyanide development. The code is now
open under AGPL-3.0 so anyone can fork it, study it, reuse it, or continue it
under the license terms.

## Install

Open this page on your iPhone/iPad and tap one of the buttons below.

<p align="center">
  <a href="https://celloserenity.github.io/altdirect/?url=https://raw.githubusercontent.com/kolbicz/Cyanide-terminus/main/source.json" target="_blank">
    <img src="https://github.com/CelloSerenity/altdirect/blob/main/assets/png/AltSource_Blue.png?raw=true" alt="Add AltSource" width="200">
  </a>
  <a href="https://github.com/kolbicz/Cyanide-terminus/releases" target="_blank">
    <img src="https://github.com/CelloSerenity/altdirect/blob/main/assets/png/Download_Blue.png?raw=true" alt="Download .ipa" width="200">
  </a>
</p>

## Feedback

- [Report a bug](https://github.com/kolbicz/Cyanide-terminus/issues/new?template=bug_report.yml)
- [Request a feature](https://github.com/kolbicz/Cyanide-terminus/issues/new?template=feature_request.yml)

## Beta Tweaks

Beta tweaks are free and visible without account linking. They are unstable and
intended for testers who are comfortable with SpringBoard glitches, crashes, or
partial behavior.

## Tweaks

These tweaks have been tested on iOS 18.x and 26.x. Expect version drift in
SpringBoard and related daemons to break things on other releases.

### Status Bar

- **StatBar**: battery temperature and free-RAM overlay anchored to the
  SpringBoard status bar, with optional C/F and network-speed display.
- **NSBar**: compact live download/upload speed overlay for the status bar,
  with selectable corner/center positions. Ported from
  [`d1y/cyanide-ios`](https://github.com/d1y/cyanide-ios).
- **NiceBar Lite**: configurable status-bar-adjacent labels for custom text,
  date/time formats, battery, memory, traffic, uptime, IP address, disk,
  thermal state, and other live readouts. Ported from
  [`d1y/cyanide-ios`](https://github.com/d1y/cyanide-ios).

### Home Screen Layout

- **SBCustomizer**: dock icon count, home-screen columns/rows, and hidden icon
  labels.
- **Home Layout Extras**: extra padding around the home grid and dock, plus
  per-icon scale for home and dock icons. Stacks on top of SBCustomizer.

### Performance

- **Powercuff**: CPU/GPU underclocking through simulated `thermalmonitord`
  pressure levels (off, nominal, light, moderate, heavy). Lasts until reboot.
  Port of [`rpetrich/Powercuff`](https://github.com/rpetrich/Powercuff).

### SpringBoard Tweaks

Ported from [`kolbicz/DarkSword-Tweaks`](https://github.com/kolbicz/DarkSword-Tweaks):

- **Disable App Library**: removes the App Library page past the last home screen.
- **Disable Icon Fly-In**: skips the spring-in animation when icons appear.
- **Zero Wake Animation**: snaps the display on instantly when waking.
- **Zero Backlight Fade**: instant lock/unlock backlight.
- **Double-Tap to Lock**: lock the device with a wallpaper double-tap.

### System Updates

- **Disable OTA Updates**: toggles the launchd OTA `disabled.plist` to block or
  unblock update prompts. Persists across reboots.
- **Block Updates** (iOS 27, where the update services can't be turned off):
  gives them an invalid update address and audience. Works after a restart and
  can also stop other Apple downloads. **Allow Updates Again** undoes it.
- **Remove Update Notice**: clears the Settings icon's update badge and any
  "update available" follow-ups still pending for Settings. The badge comes
  from SpringBoard's update-badge preference and the follow-ups live behind
  CoreFollowUp, so the clear runs inside SpringBoard (which holds the needed
  entitlement) and requires kernel access. It removes the notice, not the
  Software Update row itself. The button is only offered while Block Updates
  is on; the action refuses to run if the block is not fully in place.
- **Supervision** (Settings → Supervision): Activate / Deactivate set the
  `IsSupervised` flag in the configuration profiles'
  `CloudConfigurationDetails.plist`, with "Cyanide" as the organization. No
  device management is involved. Takes effect without a restart and persists
  across reboots; Deactivate restores the previous values, and a device
  supervised by a real organization is left alone.

### Beta

> ⚠︎ Work in progress — these may crash SpringBoard, glitch layout, work only
> partially, or need re-applying between builds.

- **Gravity Lite**: core port of Julio Verne's classic Gravity tweak. Applies
  UIDynamicAnimator physics to home-screen and dock icons — gravity, collisions,
  bounce, friction, accelerometer steering, shake pulses, and an explosion
  button. Use Restore Icon Layout if icons stay displaced after deactivating.
- **Axon Lite**: groups Notification Center requests by app with a SpringBoard
  overlay and dedups duplicates while the RemoteCall session is alive.
- **Dynamic Stage Lite**: brings Stage Manager-style split-view to iPhone over
  RemoteCall — no jailbreak required. Hosts a second app's scene alongside
  SpringBoard using the same scene-hosting design as [`tomt000`'s Dynamic Stage](https://havoc.app/package/dynamicstage).
- **FastLockX Lite**: keeps Face ID retry/unlock requests armed through
  SpringBoard timers so pickup-to-unlock can work after Cyanide closes.
- **Cyanide Themer**: per-bundle icon theme engine. Walks SpringBoard's
  SBIconView hierarchy and swaps each icon's image with a PNG matched on bundle
  ID. Ships with iOS 6 Theme; also accepts a custom folder of `<bundleID>.png`
  files or a binary plist. Pick a theme in Settings before running.
- **SnowBoard Lite**: imports SnowBoard/IconBundles-style theme folders or
  archives into Cyanide's local theme library, then applies the selected theme
  through the existing icon replacement pipeline. Ported from
  [`d1y/cyanide-ios`](https://github.com/d1y/cyanide-ios).
- **LiveWP**: copies a selected MP4/MOV/M4V into Cyanide's app container and
  plays it behind SpringBoard's home and lock screen windows while the live
  RemoteCall session is active. Ported from
  [`d1y/cyanide-ios`](https://github.com/d1y/cyanide-ios).
- **Watch Pairing Override**: edits the watchOS pairing range stored on the
  iPhone so you can pair a newer Apple Watch or revive an older one. Persists
  across reboots; respring before pairing.
- **Location Simulator**: drives Apple's CoreLocation simulation path from a
  RemoteCall host process and sets a static target coordinate. Simulated
  locations may violate app terms, platform rules, game rules, ride-share or
  delivery policies, or local law depending on how they are used. Use only where
  you have permission; you are responsible for your use and apply or restore it
  at your own risk. It may also affect location-tied system behavior such as
  time zone/date/time handling and can have unintended consequences; only use it
  if you know what you're doing. Credits: `kolbicz` provided the
  RemoteCall/CLSimulationManager GPS spoofer prototype, and `ezzuldinSt`'s
  LSpoof provided the app-side spoofing, picker, bookmarks, and route-simulation
  reference.
- **Call Recording Sound**: replaces the CallServices
  `StartDisclosureWithTone` and `StopDisclosure` audio files with Cyanide's
  bundled silent payloads, with separate Silence and Restore actions. Cyanide
  backs up the first originals into its app container before replacement, but
  this is still a persistent system-file edit under
  `/var/mobile/Library/CallServices/Greetings/default`. Disclosure sounds may be
  legally required where you live; you are responsible for your use and should
  restore the originals before removing Cyanide if you want Cyanide's backups
  written back. Credits: `YangJiiii` (`@duongduong0908`) for the EnsWilde and
  Disable Call Recording BookRestore reference tools, and `@Little_34306` as
  credited by the original projects for the Disable Call Recording concept.

### In Development

> These entries are visible but not installable because they do not work yet.
> Their app/source paths are left in place so someone can pick them up later.

- **Signal Readouts**: unfinished status-bar numeric signal readouts.
- **TypeBanner**: unfinished iMessage typing banner experiment.
- **Notification Island**: unfinished Dynamic Island notification mirror.
- **IPA Decryptor**: unfinished local IPA decryptor workflow.

## Supported Targets

Tested target range:

- iOS/iPadOS 17.0 through 18.7.1
- iOS/iPadOS 26.0 through 26.0.1
- A19/M5 devices are not supported

The kernel bugs used here, `CVE-2025-43510` and `CVE-2025-43520`, were fixed in
iOS/iPadOS 18.7.2 and 26.1. Later builds are outside this kernel exploit window.

## What This Fork Changes

- Cleans shared exploit state before each attempt.
- Matches the target process with an explicit marker.
- Validates sockets before using the spray path.
- Treats missed races as retryable failures instead of hard failures.
- Tightens the A18/M4 `pe_v2` path with initialized target-file contents,
  stable local remap addresses, bounded page freeing, socket-spray preflight
  checks, and controlled zone-trim retries.

## Kernel Research Features

- Escape the app sandbox.
- Control or crash userspace processes from the app.
- Change UID, GID, and sticky bits on target files.
- Disable ASLR by setting `P_DISABLE_ASLR` in `launchd`'s `proc->p_flag`.

## Credits

- [`opa334`](https://github.com/opa334): original [`darksword-kexploit`](https://github.com/opa334/darksword-kexploit), ChOma, and XPF — the kernel r/w primitive Cyanide is built on.
- [Terminus](https://github.com/Revealer-team/Terminus) by the Revealer team: the iOS 27 kernel read/write primitive, KASLR resolver and RemoteCall code Cyanide uses on iOS 27 (GPL-3.0). See the [Terminus credits](https://github.com/Revealer-team/Terminus#credits) for everyone involved.
- [FilzaJailed27](https://github.com/34306/FilzaJailed27) by [Huy Nguyen](https://github.com/34306) (`@Little_34306`): the sandbox token method Cyanide's root file access on iOS 27 is based on. See the [FilzaJailed27 credits](https://github.com/34306/FilzaJailed27#credit) for the full list.
- [hotd0g](https://github.com/lostfnm/hotd0g) by Simon Münch (`lostfnm`): file access on iOS 27 without the exploit, taken from [WQ Files](https://github.com/kolbicz/WQFiles) (GPL-3.0-or-later).
- [Stasis](https://github.com/forcequitOS/Stasis) by `forcequitOS` (MIT, © 2025 Taj • forcequitOS), based on OTADisabler by `ichitaso`: the settings Block Updates uses on iOS 27.
- [Facet](https://github.com/huami1314/Facet) by `huamidev`, which credits [Nugget](https://github.com/leminlimez/Nugget) by `leminlimez`: the setting names for Parallax and AirDrop for Everyone.
- [SysMetricMeasurement](https://github.com/abooodix0/SysMetricMeasurement) by `abooodix0`: the research behind the Process Viewer, which reads processes without kernel access.
- [`wh1te4ever`](https://github.com/wh1te4ever): [`kfun` / `darksword-kexploit-fun`](https://github.com/wh1te4ever/darksword-kexploit-fun) — the RemoteCall implementation that lets a sideloaded app apply tweaks inside SpringBoard. Cyanide is a fork of this project.
- [`rooootdev`](https://github.com/rooootdev): working kexploit behavior used to stabilize this fork, and [lara](https://github.com/rooootdev/lara), whose ideas App Decrypt, SpringBoard Tools and Font Overwrite are ported from (with permission).
- [`neonmodder123`](https://github.com/neonmodder123): Web Respring method.
- [`kolbicz`](https://github.com/kolbicz): OTA Disabler, SpringBoard tweaks, and
  the RemoteCall/CLSimulationManager GPS spoofer prototype used as the starting
  point for Location Simulator.
- `ezzuldinSt`: LSpoof app-side `CLLocationManager` spoofing, picker,
  bookmarks, and route-simulation reference used while shaping Location
  Simulator.
- `YangJiiii` (`@duongduong0908`): EnsWilde and Disable Call Recording
  BookRestore reference tools used while shaping Call Recording Sound.
- `@Little_34306`: credited by the original call-recording projects for the
  Disable Call Recording concept.
- [`rpetrich`](https://github.com/rpetrich): Powercuff.
- [Julio Verne](https://github.com/julioverne): the original [Gravity](https://github.com/julioverne/Gravity) tweak that Gravity Lite is a core port of.
- [`d1y`](https://x.com/chenhonzhou): [`cyanide-ios`](https://github.com/d1y/cyanide-ios)
  AGPL-3.0 sources used for the NSBar, NiceBar Lite, SnowBoard Lite, and
  LiveWP ports.
- Banana ([`hxhlb/cyanide`](https://github.com/hxhlb/cyanide)): iPad Dock, ported with changes for iOS 18 and a separate App Library for the Dock.
- [`tomt000`](https://github.com/tomt000): [Dynamic Stage](https://havoc.app/package/dynamicstage) — the original Stage Manager-for-iPhone tweak whose split-view + scene-hosting design Dynamic Stage Lite re-implements over RemoteCall.

### UI inspiration

- The classic [Installer.app](https://github.com/AppTapp/Installer-3) (Ripdev & Nullriver Software, now maintained by AppTapp and the Legacy Jailbreak community) — the iPhoneOS 1 package-manager look that the Cyanide Installer tab is modeled after.
- The [Sileo Project](https://github.com/Sileo/Sileo) (the Sileo Team) — the queue → review → confirm install flow and the bottom queue-popup pattern.

## Build

```sh
./scripts/build.sh
```

The build script uses the `Cyanide` scheme, disables code signing, and writes
an unsigned IPA to:

```text
build/Cyanide.ipa
```

Equivalent manual build:

```sh
xcodebuild \
  -project Cyanide.xcodeproj \
  -scheme Cyanide \
  -sdk iphoneos \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## License

Cyanide is licensed under **AGPL-3.0**. See [`LICENSE`](LICENSE).

The iOS 27 support includes and adapts code from
[Terminus](https://github.com/Revealer-team/Terminus), Copyright (C) 2026
Terminus contributors. Those parts remain under **GPL-3.0**; section 13 of both
licenses permits combining them. They are the
[`Cyanide/terminus`](Cyanide/terminus) folder, plus the parts of
`Cyanide/TaskRop` and `Cyanide/kexploit/kutils.m` marked in those files. See the
[notice](Cyanide/terminus/NOTICE-Terminus.txt), the
[GPL-3.0 text](Cyanide/terminus/LICENSE-Terminus-GPL-3.0.txt) and the
[list of changes](Cyanide/terminus/PROVENANCE.txt). The app shows the same texts
under Settings → About → Licenses.

`Cyanide/utils/WQHotdog.h` and `WQHotdog.m` come from
[WQ Files](https://github.com/kolbicz/WQFiles) and
[hotd0g](https://github.com/lostfnm/hotd0g) and remain under
**GPL-3.0-or-later**.

The NSBar, NiceBar Lite, SnowBoard Lite, and LiveWP ports adapt AGPL-3.0 code
from [`d1y/cyanide-ios`](https://github.com/d1y/cyanide-ios) and remain in the
AGPL-covered tree.

## JavaScript Tweaks

Cyanide includes two JavaScript tweak runners contributed by Iggy05:

- **QuickLoader** imports a local `.js` file from Files and exposes declared
  `@param` values as settings rows.
- **RepoTweaks Store** imports HTTPS JSON repositories and downloads selected
  JavaScript tweaks from those sources. Cyanide seeds MinePlayer16's source at
  `https://raw.githubusercontent.com/MinePlayer16/MinePlayer16.github.io/refs/heads/main/repotweaks.json`
  by default.

Only run scripts and repositories you trust; JavaScript tweaks can call Cyanide
RemoteCall helpers and may destabilize SpringBoard if the script is buggy.


</details>
