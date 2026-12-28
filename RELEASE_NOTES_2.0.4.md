# Cyanide 2.0.4 (Beta 5 preview)

The app's What's New screen shows the bullets below. The full notes are in
RELEASE_NOTES_BETA_5.md.

- Beta 5 preview replaces the Terminus core with the newer upstream version.
- Kernel, ANE model and 42-bit RemoteCall layouts are now derived from the exact kernelcache and live kernel objects instead of the old target profile table.
- A normal 42-bit Duo session now clears SpringBoard's exception handler through XNU, so it should not need a restart.
- Cyanide's kernelcache retry and KASLR memory tuning are kept. The new core uses a new cache format, so the first run downloads the kernelcache again.
- Tested by Cyanide on the iPhone 11 Pro with 27.2.1 (kernel read/write) and iPhone 17 Pro Max with 27.0.1 (kernel read/write, layout and Duo RemoteCall self-tests).
- The iPad Air 5 and the iPhone 11 A13 RemoteCall path are not in this preview; the local support work is being ported.
