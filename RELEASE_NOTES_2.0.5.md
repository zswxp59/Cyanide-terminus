# Cyanide 2.0.5 (Beta 5 preview 2)

The app's What's New screen shows the bullets below. The full notes are in
RELEASE_NOTES_BETA_5.md.

- Beta 5 preview 2 (version 2.0.5, build 2000005): RemoteCall writes use the socket fast path again. A 3,355-call tweak run took 23.0 s on the iPhone 17 Pro Max.
- A failed KASLR disclosure now tells you to restart the iPhone instead of retrying into a dead primitive.
- Kernelcache downloads prefer Apple restore IPSWs, pin known restore URLs, and probe a range-less source before failing.
- Ported PR #38 and #70: iPhone 17 (`iPhone18,3`) 24B119 allproc/kernproc offsets, plus the A14/H13 RemoteCall target for iPhone 12 (`iPhone13,2`) and iPhone 12 Pro (`iPhone13,3`) on 24A446. The iPhone 12 mini and 12 Pro Max remain blocked.
- Restored the iPhone 11 Pro's SpringBoard RemoteCall with upstream's 39-bit Legacy engine; target memory read/write and a Zero Wake Animation run passed.
- Added Czech localization (Čeština).
- The iPad Air 5 is still disabled in this preview.
