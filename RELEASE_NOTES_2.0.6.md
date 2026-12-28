# Cyanide 2.0.6 (Beta 5 preview 3)

The app's What's New screen shows the bullets below. The full notes are in
RELEASE_NOTES_BETA_5.md.

- Beta 5 preview 3 (version 2.0.6, build 2000006): A13 Legacy target calls now use the socket carrier, so tweak runs are much faster. On the iPhone 11 Pro (27.2.1), the A13 self-test took 39.5 s instead of 132 s, and Hide App Library applied in 0.07 s without a SpringBoard restart.
- Preliminary A13 support: iPhone 11 / 11 Pro / 11 Pro Max / SE (2nd generation) on iOS 27.0.1 (`24A446`) and 27.0 (`24A437`). Cyanide has not yet run these builds on an A13 device; tester reports are wanted.
- Corrected the A13 `24A446` thread layout value and verified that Apple's A13 27.0 and 27.0.1 kernel and ANE driver are identical.
- Includes all Beta 5 preview 2 changes: RemoteCall speed, KASLR recovery, kernelcache download hardening, PR #38/#70 offsets, the A13 SpringBoard Legacy path and Czech localization.
