# Cyanide Terminus — Beta 5 preview 3

> ⚠️ **Still an early beta.** On iOS 27, a tweak run can crash or restart your iPhone. Back up anything important first.

Beta 5 is an upstream-core preview: it replaces Cyanide's vendored Terminus exploit core with the newer upstream version. It keeps Cyanide's kernelcache download path.

Beta 5 preview 3 is shown as version 2.0.6. It adds the A13 socket-carrier and teardown fix and preliminary A13 support on iOS 27.0.1 (`24A446`) and 27.0 (`24A437`). It includes all Beta 5 preview 2 changes.

The local iPad Air 5 (M1) support branch is still being ported. The iPad Air 5 remains disabled in this build and must not be armed with this preview.

The app shows this preview as version 2.0.6. Beta 5 preview 2 was 2.0.5, the first Beta 5 preview was 2.0.4 and Beta 4 was 2.0.3.

**Before you update:** restart your iPhone, then install this refreshed preview over Beta 4 or the earlier Beta 5 preview.

**On iOS 17, 18 or 26?** Stay on [Beta 2](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-2). Beta 5 only runs on iOS 27.

## Changed in Beta 5 preview 3

- **A13 speed and teardown fix:** steady-state A13 Legacy target calls now use the socket carrier instead of keeping the temporary ANE bulk session open. On the iPhone 11 Pro (27.2.1), the A13 self-test dropped from 132 s to 39.5 s, and Hide App Library applied in 0.07 s (whole run 65 s) with no SpringBoard restart. The bulk session is reopened only for the TRO action-clear and final teardown so the target thread resumes in the proven order.
- **Preliminary A13 27.0.1 and 27.0:** iPhone 11 / 11 Pro / 11 Pro Max / SE (2nd generation) are now admitted on 27.0.1 (`24A446`) and 27.0 (`24A437`). Apple's 27.0 and 27.0.1 A13 kernel and ANE driver are byte-identical. This is for tester validation: Cyanide has not yet run these builds on an A13 device. Report whether the A13 Legacy session opens, whether a short tweak applies, and whether SpringBoard stays up.
- **A13 target data:** corrected the three `24A446` A13 selector rows' `thread_mach_exc_type` from `0xefc` to `0x3ac`, matching the live layout resolver.

## Changed in Beta 5 preview 2

- **RemoteCall speed:** normal exact kernel writes use the socket fast path again. On the iPhone 17 Pro Max (27.0.1), a 3,355-call tweak run completed in 23.0 s with 0.1 ms average per dispatch. A TRO worker's blocked writes use the dedicated blocked-write path.
- **KASLR failure recovery:** when the disclosure cannot find a usable kernel frame, Cyanide now tells you to restart the iPhone instead of retrying into a dead primitive.
- **Kernelcache downloads:** restore IPSWs are preferred over OTA sources, known restore URLs are pinned for the supported devices, and a source that omits `Accept-Ranges` is probed with a one-byte range request before the download fails.
- **PR #38 offsets:** the iPhone 17 (`iPhone18,3`) on 24B119 now has the corrected allproc and kernproc addresses and the wide-VA `vm_named_entry_size`. The iPhone 17 was not run on-device for this refresh.
- **PR #70 RemoteCall target:** the A14/H13 target for the iPhone 12 (`iPhone13,2`) and iPhone 12 Pro (`iPhone13,3`) on 24A446 is now admitted. The iPhone 12 mini (`iPhone13,1`) and iPhone 12 Pro Max (`iPhone13,4`) remain blocked. This target has not been run on a device.
- **A13 SpringBoard RemoteCall:** the iPhone 11 family and SE 2 now use upstream's 39-bit Legacy engine, running on a non-main SpringBoard thread so the main thread stays available to Cyanide tweaks. The iOS 27 tagged `vm_map` entry layout is used for target memory. On the iPhone 11 Pro (27.2.1), the Legacy `getpid` self-test, target memory read/write and a Zero Wake Animation run passed; the SpringBoard channel released cleanly. The other A13 models and 24B119 were not run on-device. A13 target-memory operations are slower than the 42-bit path.
- **Czech:** added a complete Česká localization pack.

## Base Beta 5 preview

- **New Terminus core:** kernel addresses and ANE models are now derived from the exact kernelcache and the running ANE hardware instead of Cyanide's large static target table. This is the main change from upstream Terminus.
- **Socket carrier:** the newer core uses its persistent socket path for kernel reads and writes on supported targets. Cyanide's KASLR memory tuning and its kernelcache download retry/error reporting are kept.
- **Kernelcache download cache:** the new core uses a new cache format, so the first run after updating downloads the kernelcache again. The log still shows each failed attempt and the reason.
- **Kernel read/write tested:** the new core passed the KASLR, carrier and kernel-header read test on an iPhone 11 Pro with iOS 27.2.1 and an iPhone 17 Pro Max with iOS 27.0.1.
- **RemoteCall layout and teardown:** upstream's live layout resolver is included. On a 42-bit kernel it proves the process, task, thread, TRO and IPC relationships from the exact kernelcache and requires the socket carrier. The layout-only self-test passed on the iPhone 17 Pro Max with iOS 27.0.1. The 42-bit Duo one-shot and general-session self-tests also passed there, including consecutive sessions; on normal session end the handler is cleared through XNU and the machine flags are restored, so cleanup did not ask for a restart.

## Testing focus

- **Preliminary A13 27.0.1 and 27.0:** testers on the iPhone 11, 11 Pro, 11 Pro Max or SE 2 on `24A446` or `24A437` should run Terminus, apply one short tweak and share the log. Report any failure to open the A13 Legacy session, a target write timeout, or a SpringBoard restart.
- **A13 Legacy path:** the iPhone 11 Pro (27.2.1) completed the A13 Legacy RemoteCall self-test, target `malloc`/write/read/free, and a Zero Wake Animation run. Testers on the iPhone 11, 11 Pro Max, SE 2 or 27.2 (24B119) should report whether the Legacy session opens and a single tweak applies. The socket-carrier fix should make A13 target writes much faster; report any remaining timeout.
- **42-bit RemoteCall and MTE panics:** this preview includes upstream's live RemoteCall layout, 42-bit MTE tag preservation, socket carrier and XNU exception-handler teardown. Reports of a kernel tag-check panic while applying a SpringBoard tweak are especially relevant.
- **S9 and zero-store failures:** the new core derives the ANE carrier from the exact kernelcache and the live hardware. Cyanide's S9 store proof is retained. Reports where the zero carrier loaded but did not store (`zero64`/`S9` carriers) are especially relevant.
- **Kernelcache download failures:** report the log lines for the chosen restore source, the range probe and the final attempt.
- Please attach the newest `chain-*.log` and the panic log if the device restarts.

## Not included in this preview

- **iPad Air 5 (`iPad13,17`, M1):** not enabled in this preview. A diagnostic self-test using the new core without Cyanide's local M1 carrier path panicked in a kernel data abort with a tagged 42-bit pointer. The local M1 carrier, h13 clone fallback and RemoteCall offsets are still being ported into the new core. This build blocks the iPad Air 5 even with the hidden `-TerminusSelfTest YES` argument; do not arm Terminus on it with this preview.
- **Other 42-bit orchestration:** A13 now uses upstream's 39-bit Legacy RemoteCall engine. The 42-bit Duo path still uses Cyanide's existing orchestration layer; the newer upstream 42-bit orchestration engine is not part of this preview.
- **Other iPhones:** the new core, layout resolver and 42-bit Duo session path have been tested by Cyanide on the iPhone 11 Pro and iPhone 17 Pro Max. The A13 Legacy path has only been tested on the iPhone 11 Pro with 27.2.1; the 27.0 and 27.0.1 A13 targets are preliminary. Treat tweak results on other models as unconfirmed.

## Also in this preview

Beta 5 includes the Beta 4 changes: the iOS 27.0 enablement, OTA update blocking, the restart-recovery fixes, the three-attempt kernelcache download, Process Viewer, System Info, file tools and the localization fixes. See [Beta 4](https://github.com/kolbicz/Cyanide-terminus/releases/tag/beta-4) for those notes.
