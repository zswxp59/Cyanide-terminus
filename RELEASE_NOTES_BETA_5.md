# Cyanide Terminus — Beta 5

> ⚠️ **Still an early beta.** On iOS 27, a tweak run can crash or restart your iPhone. Most tweaks last until the next respring or reboot, but tools that change files or settings, such as Block Updates and Lock Screen Duration, stay on until you undo them. Back up anything important first.

Beta 5 has a new Terminus core with much faster runs, brings tweaks to the iPhone 11 Pro and fixes a crash that could restart your iPhone after you closed Cyanide. It includes everything from the three Beta 5 previews.

The app shows this beta as version 2.0.7. The previews were 2.0.4 to 2.0.6, and Beta 4 was 2.0.3.

**Before you update:** restart your iPhone, then install Beta 5 over Beta 4 or a preview. The first run downloads the kernelcache again, so it takes longer.

**On iOS 17, 18 or 26?** Stay on [Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2). Beta 5 only runs on iOS 27.

## If you used a preview

**Update as soon as you can.** The previews could restart your iPhone when iOS closed Cyanide while it still had kernel access, even minutes after a run had finished.

Cyanide now gives up kernel access about 10 seconds after you leave it, and before a respring. Tools that need it then ask for a new run. **Still don't close Cyanide during a run or respring**, because that can crash your iPhone.

## New

- **Hide Dock Background** removes the glass behind the Dock icons and keeps the icons. It also works with five Dock icons.
- **Hide Page Dots** removes the dots on the Home Screen. You can still swipe quickly across them to change pages.
- **Remove Update Notice** clears the update badge and message already shown in Settings. You'll find it in Settings → Tweaks → OTA Updates while **Block Updates** is on.
- **Parallax** stops the wallpaper and icons from moving when you tilt the iPhone. It's under Settings → Tweaks and hasn't been confirmed on a phone yet.
- **AirDrop for Everyone** removes the 10-minute limit. It's under Settings → Tweaks and hasn't been confirmed on a phone yet.
- **Czech (Čeština)** is available as a language.

The Dock and page dot tweaks were tested on an iPhone 17 Pro Max with 27.0.1, and Remove Update Notice on an iPhone 11 Pro with 27.2.1.

## Tweak queue

- **Tap a queued tweak** to change its settings.
- **Apply a single tweak** without clearing the rest of the queue.
- **Cancel** no longer looks disabled.

## Faster and more reliable runs

- **Faster:** on an iPhone 17 Pro Max with 27.0.1, a run with 3,355 calls took 23 seconds. On a tester's iPhone Air, a run that took ten minutes with the first preview took about ten seconds with the third.
- **Fewer built-in tables:** Cyanide now works out most kernel details from your iPhone's exact kernelcache and hardware.
- **Cleaner end of a run:** Cyanide removes its handler from the Home Screen process and checks that it's gone.
- **Better downloads:** the kernelcache download prefers Apple's full restore files and handles servers that don't announce partial downloads.
- **Clearer messages:** Cyanide tells you when closing and reopening it is enough, and when your iPhone really needs a restart.

## Fixed

- **Second run in the same launch:** it could hang for five minutes or ask for a restart. Cyanide now asks you to close and reopen it, and offers a **Close…** button.
- **Lock Screen Duration** crashed an iPhone 11 Pro in Beta 4. It now works there with 27.2.1.
- **Auto-add selected app to Dock** changed WhatsApp back to Watusi at every launch. If you had picked WhatsApp, choose it once more. The log now says why an app couldn't be added.
- **Choose Dock App** and **Choose Apps** could show an empty list. If that happens, they now list your Home Screen apps.
- **Block Updates** could get stuck after you applied tweaks.
- **Root Access in File Browser** now offers to start a run when it needs kernel access.

## Supported iPhones on iOS 27

Both the model and the exact iOS build must match.

**Tweaks confirmed with Beta 5 or a preview**

| iPhone | iOS |
| --- | --- |
| iPhone 11 Pro | 27.2.1 (`24B156`) |
| iPhone 12 Pro | 27.0.1 (`24A446`) |
| iPhone 13 | 27.0 (`24A435`) |
| iPhone 17 Pro | 27.0 (`24A437`), 27.2.1 (`24B156`) |
| iPhone 17 Pro Max | 27.0 (`24A437`), 27.0.1 (`24A446`) |
| iPhone Air | 27.0.1 (`24A446`) |
| iPhone 18 Pro Max | 27.2 (`24B119`), 27.2.1 (`24B156`) |

The iPhone 11 Pro and the iPhone 17 Pro Max with 27.0.1 were tested by the developer. The rest comes from testers. Thank you!

**New since Beta 4, not confirmed yet**

| iPhone | iOS |
| --- | --- |
| iPhone 11 | 27.0 (`24A437`), 27.2 (`24B119`), 27.2.1 (`24B156`) |
| iPhone 11 Pro Max, SE (2nd generation) | 27.0 (`24A437`), 27.0.1 (`24A446`), 27.2 (`24B119`), 27.2.1 (`24B156`) |
| iPhone 11 Pro | 27.0 (`24A437`), 27.0.1 (`24A446`), 27.2 (`24B119`) |
| iPhone 12 | 27.0.1 (`24A446`) |

All other models enabled in [Beta 4](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-4) are still enabled, but not confirmed with the new core.

**Not supported:** the iPhone 12 mini and 12 Pro Max, the iPhone 12 and 12 Pro on other builds, betas of iOS 27, and iPads. A test on an iPad Air 5 (M1) ended in a crash, so Cyanide blocks it.

## Known problems

- **One run per launch:** to apply more tweaks, close Cyanide and open it again. Tools that connect to the Home Screen, such as Automation Banners and Remove Update Notice, count as a run too. They may only say that SpringBoard could not be reached.
- **iPhone 11 on 27.0.1:** Cyanide accepts it, but a tester's runs stopped before getting kernel access ([#53](https://github.com/kolbicz/Cyanide-terminus/issues/53)). The other iPhone 11 models may have the same problem on 27.0 and 27.0.1.
- **iPhone 16 models on 27.2.1:** the first preview still failed on the 16 Pro ([#32](https://github.com/kolbicz/Cyanide-terminus/issues/32)). On the 16, a tester reports that Cyanide closes while it's getting kernel access ([#92](https://github.com/kolbicz/Cyanide-terminus/issues/92)).
- **iPhone 15 Pro:** on 27.0.1, one tester's iPhone restarted twice while Cyanide was getting kernel access ([#40](https://github.com/kolbicz/Cyanide-terminus/issues/40)). On 27.2.1, a run couldn't connect to the Home Screen ([#49](https://github.com/kolbicz/Cyanide-terminus/issues/49)).
- **Five Dock icons:** on an iPhone 17 Pro with 27.2.1, the Dock went back to four icons after several minutes and the fifth app was missing from the Home Screen ([#8](https://github.com/kolbicz/Cyanide-terminus/issues/8)). Call Recording Sound didn't work there either.
- **Disable App Library:** on an iPhone 18 Pro Max with 27.2, the App Library still appears for a moment before it closes ([#84](https://github.com/kolbicz/Cyanide-terminus/issues/84)).
- **Daemon Manager** can't get file access on the iPhone 13 with 27.0.1 ([#48](https://github.com/kolbicz/Cyanide-terminus/issues/48), [#155](https://github.com/kolbicz/Cyanide-terminus/issues/155)). Other tools that change files may fail there too.
- **Crashes reported with Beta 3** on the iPhone 14 Pro ([#63](https://github.com/kolbicz/Cyanide-terminus/issues/63)) and iPhone 15 ([#47](https://github.com/kolbicz/Cyanide-terminus/issues/47)) with 27.0.1 haven't been retested yet.
- **Icons can move after a restart** if you use a larger Home Screen grid or Dock.

The live tweaks and tools that were turned off on iOS 27 in Beta 4 are still turned off.

## Help us confirm your iPhone

Start with one simple tweak, such as Disable App Library, and tell us whether it applied. Reports from the iPhone 11 family, iPhone 12, 15 Pro and iPhone 16 models help most. Open an [issue](https://github.com/kolbicz/Cyanide-terminus/issues/new/choose) with your model, build and newest Cyanide log, plus the panic log if it restarted.

## Credits

The new core and the connection method for the iPhone 11 family come from [Terminus](https://github.com/Revealer-team/Terminus) by the Revealer team. See the [Terminus credits](https://github.com/Revealer-team/Terminus#credits) for the full list. The setting names for Parallax and AirDrop for Everyone come from [Facet](https://github.com/huami1314/Facet) by huamidev, which credits [Nugget](https://github.com/leminlimez/Nugget) by leminlimez. File access is based on [FilzaJailed27](https://github.com/34306/FilzaJailed27) by [Huy Nguyen](https://github.com/34306) (`@Little_34306`); see its [credits](https://github.com/34306/FilzaJailed27#credit). Block Updates uses the settings from [Stasis](https://github.com/forcequitOS/Stasis) by forcequitOS.

Everyone else is credited in the [Beta 4 notes](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-4). Cyanide's Terminus code is under GPL-3.0 and the rest is under AGPL-3.0. You can read both licenses in the app under Settings → About → Licenses.
