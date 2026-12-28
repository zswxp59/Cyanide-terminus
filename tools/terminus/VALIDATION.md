# Terminus validation

The Terminus backend in Cyanide is gated by exact machine/build rows in
`Cyanide/kexploit/terminus_backend.m`. It currently admits:

| Device | iOS | Build | Status |
| --- | --- | --- | --- |
| iPhone 11 / 11 Pro / 11 Pro Max / SE (2nd gen) | 27.2.1 | `24B156` | iPhone 11 Pro: Terminus KRW, kernel-header read, bulk session, and fast SpringBoard lookup validated. RemoteCall init is being ported to the Terminus H12 max/exact carriers; the latest build is awaiting a clean on-device run. `iPhone12,1` / `iPhone12,8` use the same A13 offsets and have allproc anchors, but have not been run in Cyanide. |
| iPhone 17 Pro Max (`iPhone18,2`) | 27.0.1 | `24A446` | Candidate, not yet runtime-validated in Cyanide |

## Build

```sh
cd Cyanide
CONFIG=Release ARCHS=arm64e ./build.sh
```

The IPA is written to `build/Cyanide-<version>.ipa`.

## iPhone 11 Pro (27.2.1, `24B156`)

1. Install the IPA and open Cyanide. The first run needs network access: the
   Terminus KASLR resolver downloads the exact `24B156` kernelcache from the
   Apple firmware CDN. Later runs reuse the cached image and slide.
2. Tap **Run** and watch the log. A successful startup includes:
   - `[TERMINUS] starting profile=iphone12,3-24B156`
   - `[TERMINUS] ... KASLR ...`
   - `[TERMINUS] KRW_API INIT ready slide=... base=...`
   - `[TERMINUS] KRW_API bulk_session_begin PASS`
   - `[TERMINUS] kernel header probe com.apple.kernel ... magic=0x100000cfeedfacf`
   - `[+] Terminus kernel_base:  ...`
   The `iPhone12,3` target is an ANE per-operation profile, not a socket-carrier
   target. Cyanide opens Terminus's acknowledged bulk `host_statistics64`
   session for reads. Do not expect a `SOCKET_CARRIER` line.
3. The first process lookup used to walk allproc and exceed the 12-second
   RemoteCall init watchdog. The iPhone12,3 profile now resolves SpringBoard
   from `kernproc` (`0xfffffff007c82d90` + slide): `kernproc->le_prev` is
   launchd, and SpringBoard is normally one hop away. The boot anchor found
   `kernproc=0xffffffe20e21a410`, `tail=launchd`, then SpringBoard
   `proc=0xffffffe20e902c30 pid=37` in about 0.5 s.
4. Our own proc still uses the allproc head (`0xfffffff00ad68200` + slide).
   `task_self()` now lazily calls the Terminus `proc_self()` path; without
   that, RemoteCall failed with `invalid self task task=0`.
5. The `proc_find` PID hash descriptor for `24B156` is
   `0xfffffff00ada7058`; the bucket link is `proc+0xa0` and the pid sits at
   `link-0x40`. The separate table at `0xfffffff00ada7068` is a `struct pid`
   hash, not the `proc` hash; do not substitute it for `proc_find`.

## RemoteCall on A13/H12

The RemoteCall init is now past the proc lookup and self-task check. The
remaining work is carrier-specific:

- The H12 max carrier needs both 32-bit lanes of the target qword nonzero. A
  32-bit exact store for the JOP bit at `thread+0x100` is rejected, leaving the
  target unchanged and tripping the 12 s init watchdog.
- The target's `TH_IN_MACH_EXCEPTION` bit at `thread+0xc8` must be cleared with
  `krw_kwrite64_exact(...,0)` and restored with
  `krw_kmax64(...,(1ULL<<32)|options)`, matching the Terminus demo.
- The TRO-dance helper's options, mutex and saved TRO slot must use the max /
  exact / write-buffer carriers rather than raw 16/32-bit writes.

The latest build ports those writes from the Terminus demo into
`Thread.m`, `kutils.m` and `RemoteCall.m`. The next clean on-device run should
retry the `-TerminusSelfTest YES -TerminusRemoteCallSelfTest YES` probe.

## Bulk-session lease (important)

`Documents/bulk_session.open` is written before `krw_kread_bulk_session_begin`
and removed only after `krw_kread_bulk_session_end` succeeds. A clean SIGTERM
shutdown removes it. If Cyanide is killed while a run or the kernel session is
still active, the marker remains and the next launch refuses to initialize
Terminus until the device is rebooted. This guard is deliberate: a stale bulk
host_statistics64 session left by a killed run caused the next `krw_init` to
panic during exact-scratch setup.

## Recommended first SpringBoard test

Use **SBCustomizer** (Settings → Home Screen → SBCustomizer):

- Set **Home columns** to `5` for a five-column Home Screen. Set **Dock icons**
  to `5` (4–7) for a five-icon Dock.
- SBCustomizer is RemoteCall-only and verifies each setter, so a renamed iOS 27
  SpringBoard class or selector fails in the log instead of writing blindly.
- StatBar, NSBar, NiceBarLite, AxonLite, Themer, Live Wallpaper and GravityLite
  depend more heavily on SpringBoard view classes; test them only after the
  basic RemoteCall arm and SBCustomizer layout change work.

The first arm is now fast (the SpringBoard tail lookup is a few reads), but the
H12 carrier writes still need the clean run above. If Cyanide goes to the
background, the arm is refused by design.

## iPhone 17 Pro Max (27.0.1, `24A446`) — candidate

Use the same steps. The expected profile is `iphone18,2-24A446`. The kernel
addresses, bulk cache slots and H18 carrier geometry were derived from the
exact `24A446` kernelcache and the device's native H18 models; the HWX CPU
subtype is 10. The profile has **not** been run on hardware yet.

If the ANE model admission fails, the log will stop before any kernel write.
The candidate should remain disabled in `terminus_backend.m` until the
on-device read/write/proof and cleanup pass.

## What is not yet ported

- Terminus persistence across app launches. Cyanide re-exploits on every
  launch on iOS 27; the old launchd-anchored socket recovery is disabled.
- Cyanide offsets outside the RemoteCall/primitive set. Tweak-specific
  structures still inherit nearby iOS 26 values where no iOS 27 measurement is
  available, so individual tweaks need validation separately.
- The iPad profiles (`iPad16,1`, `iPad13,17`, and the remaining iPad set) are
  not admitted for normal tweak runs; Cyanide's iPad VM-map, RemoteCall, and
  process-viewer offsets are not ported. The `iPhone19,2` and `iPhone19,4`
  profiles are admitted on their listed exact builds.

## Complete iPhone main-build coverage (27.0.1 / 27.2 / 27.2.1)

All 102 available iPhone 12–19 model/build pairs on the three main builds now
have exact-build target profiles and RemoteCall targets. None has been run on
hardware. The 31 profiles added in this pass cover the remaining 11 Pro/Pro Max
and SE 2 builds on 24B119, the 14 Pro Max / iPhone 15 / 16 family builds, and
the 17/18-family builds. Each profile uses the exact kernelcache SHA; shared
kernel groups were grouped by SHA rather than by model name.

The new RemoteCall targets are build-specific even where rcfinder returned the
same fields for two builds. The resolved per-target globals and slides include
A16/A20 `task_shared_region_slide 0x724`, A17 `0x648`, and A13 `0x540`.
Existing A13 24B156 12,3/5 now select the complete `24B156A13Pro` target;
`24B156A13` remains for compatibility. A13 `thread_mach_exc_type` in the new
24B119/24B156 targets is kept at the A13-layout `0x3ac`. The three 24A446 A13
selector rows had `0xefc`, past the end of the `0x5d0` thread; they were
corrected to `0x3ac` on 2026-12-28, matching the live resolver's
`thread_mach_exc_os_reason + 4`. The A13 rcfinder values were low-confidence on
some kernels.

The iPhone 11, 11 Pro, 11 Pro Max and SE 2 on 24A446 are **preliminary tester
targets**. The earlier static-Duo findings still describe those old rows: the
11 family has no exact-write template and the wrong zero template hash, and the
SE 2's planes 93/94 need the two-map zero and read values its row does not have.
They no longer gate the new path: the current core selects carriers from the
exact kernelcache and live ANE, and the A13 Legacy session uses the live layout
resolver. No Cyanide on-device run on 24A446 has been reported yet.

Still blocked: the beta-only iPhone 14 Pro Max (`iPhone15,3`) `24B5089g` build,
for which no firmware/kernelcache or thread/task layout is available in this
workspace. The 48 iPad model/build pairs also remain; Cyanide's iPad VM-map,
RemoteCall, and process-viewer offsets are not ported.

## Community Terminus PR profiles (ported 2026-12-27, untested in Cyanide)

Ported from Revealer-team/Terminus pull requests. Each was runtime-validated
by its PR author on the physical device (except where noted); none has been
run with Cyanide. Offsets were trusted from the PR, not re-derived from the
kernelcache here. Treat every row as a candidate until a tester posts a log
of a clean run.

| Device | iOS | Build | RemoteCall | Source | Upstream evidence |
| --- | --- | --- | --- | --- | --- |
| iPhone 15 Pro (`iPhone16,1`) | 27.0.1 | `24A446` | yes (shares the `iPhone16,2` block and kernelcache) | PR #33 | KRW proof + animated SpringBoard overlay, `getpid=37`, exact restore |
| iPhone 17 (`iPhone18,3`) | 27.0.1 | `24A446` | yes (shares the `iPhone18,2` block and kernelcache) | Cyanide PR #16 | KRW probe passed on the phone (`capabilities=0xbff`); no SpringBoard run reported |
| iPhone 17 (`iPhone18,3`) | 27.2.1 | `24B156` | yes (own block) | PR #34 | KRW proof + SpringBoard overlay on two boots |
| iPhone Air (`iPhone18,4`) | 27.0.1 | `24A446` | yes (own block) | PR #48, Cheese333334/terminus-iphone-air | KRW proof and SpringBoard demo on the phone, outside Cyanide |
| iPhone Air (`iPhone18,4`) | 27.2.1 | `24B156` | yes (own block) | PR #38, Fluidity PR #4 | KRW proof and SpringBoard animation changes in Fluidity on the phone |
| iPhone 15 (`iPhone15,4`) | 27.0.1 | `24A446` | yes (own block) | PR #51 | KRW proof and SpringBoard demo on the phone, outside Cyanide |
| iPhone 14 Pro (`iPhone15,2`) | 27.0.1 | `24A446` | yes (`iPhone15,4` fields, own globals) | PR #40 | addresses run on the phone in Terminus with other ANE carriers; nothing in Cyanide |
| iPhone 14 Pro Max (`iPhone15,3`) | 27.0.1 | `24A446` | yes (shares the `iPhone15,2` block and kernelcache) | PR #40 | none on this phone |
| iPhone 14 Pro (`iPhone15,2`) | 27.2 | `24B119` | no | PR #37 | KRW proof on device (`capabilities=0xbff`) |
| iPhone 14 Pro (`iPhone15,2`) | 27.2.1 | `24B156` | no | PR #37 | offsets-verified, on-device validation pending |
| iPhone 16 Pro Max (`iPhone17,2`) | 27.0.1 | `24A446` | yes (shares the `iPhone17,1` profile, block and kernelcache) | Cyanide PR #10 | none on this phone; the PR author reports a SpringBoard session and a tweak on `iPhone17,1` |
| iPhone 16 (`iPhone17,3`) | 27.0.1 | `24A446` | yes (shares the `iPhone17,1` block and kernelcache) | PR #30 | none on this phone |
| iPhone 13 Pro Max (`iPhone14,3`) | 27.0.1 | `24A446` | yes (shares the `iPhone14,2` block and kernelcache) | PR #18 | none on this phone |
| iPhone 16 Pro Max (`iPhone17,2`) | 27.2.1 | `24B156` | no | C4rl0sG fork | none — no device logs or evidence in the fork |

Notes:

- `iPhone16,1` reuses the kernel-R/W profile, RemoteCall block and completed
  model-load acceptance of `iPhone16,2` / 24A446 (identical kernelcache,
  sha256 `71d3232a…feea6f243`). Its only device-specific change is a larger
  KASLR squeeze headroom (1536 MiB), because the 15 Pro jetsams earlier than
  the Pro Max during the disclosure fill.
- `iPhone18,4` / `24B156` takes its RemoteCall block from RomashkaTea/Fluidity PR #4.
  `rcfinder`, ported from `iPhone18,3` / 24B156 on Apple's exact kernelcache
  (sha256 `d2847124…c359270`), gives the same globals and thread fields.
- The `iPhone15,2` rows for 24B119 and 24B156 carry a kernel-R/W profile but **no RemoteCall offset
  table**, so SpringBoard tweaks cannot inject yet; kernel read/write and the
  offset probe run. RemoteCall offsets for these still have to be derived (see
  `tools/terminus/rcfinder`).
- `iPhone15,2` is A16 (HWX subtype 6) and reuses the existing subtype-6
  carriers shared with `iPhone15,3`; no new templates were added.
- `iPhone17,2` / 24A446 uses the `iPhone17,1` / 24A446 values throughout: both
  of Apple's kernelcaches have sha256 `fa07057b…876e5f95`. The fork's row for
  this build used a one-map zero and direct exact writes, which do not fit this
  ANE driver.
- `iPhone17,4` (16 Plus) / 24A446 has the same kernelcache sha256 as
  `iPhone17,1` / `iPhone17,2` (`fa07057b…876e5f95`), so it reuses the 16 Pro
  row and the shared `KRWDuoRemoteCallTarget24A446H17Phone17_1` target. Not run
  on an iPhone 16 Plus yet.
- `iPhone12,3`/`12,5` (iPhone 11 Pro/Pro Max) share a 24A446 kernelcache
  (`f5366830…`); `iPhone12,1` (iPhone 11) has its own (`a1918ee9…`). The A13
  24B156 reference supplies allproc, while the PID hashes
  (`0xfffffff00ad56f88` / `0xfffffff00ad62f88`) and A13 thread/IPC fields
  came from a rcfinder draft against the full A14 24A446 reference. The
  A13-specific fields (threads 0x3f8, mach code 0x3b0, guard 0x5ec) were kept
  from the A13 layout. Not run on hardware.
- All four A14 iPhone 12 variants also share the 24B119 kernelcache
  (`5edba8ba…`); the rcfinder result matches 24B156, so they reuse
  `24B156A14`. Not run on hardware.
- The A15 iPhone 13 family has its own 24B156 and 24B119 kernel groups. On
  24B156, `iPhone14,2`–`14,5` share `fed58902…a267`, `iPhone14,6` is
  `7963edd8…cda4`, and `iPhone14,7`/`14,8` share `3bdfeb70…9b6b`. On 24B119
  the corresponding SHAs are `eca347bf…5561`, `61b0a7e7…0974` and
  `c81fb9d2…410a`. Each group gets its own target profile from
  `target_profile.py`. The H18/template geometry follows the existing
  same-build A15 row (`iPhone14,5` on 24B156, `iPhone14,4` on 24B119); that
  is an assumption, not a hardware measurement. The 24B119 and 24B156
  RemoteCall targets stay separate because the kernel SHAs differ, even
  though rcfinder returns the same A15 fields and PID hashes per group
  (`0xfffffff00adf42d8`, `0xfffffff00ae402d8`, `0xfffffff00add42d8`).
  `task_shared_region_slide 0x648` was a low-confidence (2/10) draft value.
  Allproc and platform policy stay zero. No A15 24B119/24B156 row has run
  on hardware in Cyanide.
- All four A14 iPhone 12 variants also share the 24B156 kernelcache
  (`2f50ac8d…`). `rcfinder` gives PID hash `0xfffffff00adb4368`, the A14
  thread layout, and `task_shared_region_slide 0x4d4`; allproc/policy stay
  zero. They use `24B156A14`. Not run on hardware.
- `iPhone14,5` (iPhone 13) / 24A446 has the same kernelcache as the 13 Pro
  (`d99b7719…`), while `iPhone14,4` (13 mini) has its own (`8998bb19…`).
  rcfinder on the 13 mini returns the same A15 thread/task layout and PID hash
  `0xfffffff00adb41f8`, so both use `24A446H18Phone14`; no allproc/policy.
- `iPhone13,1` / `iPhone13,4` (iPhone 12 mini / 12 Pro Max) also share the
  exact 24A446 kernelcache with `iPhone13,2`/`13,3`, so all four A14 iPhone 12
  variants use the one `24A446Phone12` target and target profile geometry.
- `iPhone13,2` / `iPhone13,3` (iPhone 12 / 12 Pro) share the 24A446
  kernelcache (`76e0da78…1fd4`). The ANE is `AppleH11ANEInterface`; the hwx-4
  H18 carrier geometry is an assumption from the A13/A15/A16 progression. The
  rcfinder draft from `24A446H18Phone14` gives the A14 thread layout and PID
  hash `0xfffffff00ad73288`, with no allproc/policy. `task_shared_region_slide`
  at `0x4c4` was lower confidence. Not run on hardware.
- `iPhone14,8` (14 Plus) / 24A446 has the same kernelcache sha256 as
  `iPhone14,7` (`c28f4fc9…0445`), so it reuses the iPhone 14 row and the
  `KRWDuoRemoteCallTarget24A446H18Phone14_7` target. `iPhone14,6` (SE 3) has
  its own kernelcache (`786677a1…9e71`), with the same A15/H11 geometry as
  iPhone14,7. rcfinder gives the A15 thread fields and PID hashes
  (`0xfffffff00ad941f8` for 14/14 Plus; `0xfffffff00adfc1f8` for SE 3);
  `allproc` and platform policy are zero, so both are PID-hash-only like the
  13 Pro row. All three are unverified on hardware.
- `iPhone18,5` (17e) / 24A446 has its own kernelcache
  (sha256 `d9c88fa5…cfd1de`). Target-profile base addresses come from that
  kernelcache and the H16/hwx-10 ANE geometry matches iPhone18,3; the allproc
  `0xfffffe000b8d4840`, PID hash `0xfffffe000b98b618` and policy
  `0xfffffe0007ebd600` plus the shared H18 thread fields are an `rcfinder`
  draft from `24A446H18`. Not run on a 17e yet; target profile and RemoteCall
  are unverified.
- `iPhone19,7` (18 Pro Max non-US) / 24A446 has the same kernelcache sha256
  as `iPhone19,2` (`dec73956…b3e13`), so it reuses the 18 Pro row and the
  shared `KRWDuoRemoteCallTarget24A446` RemoteCall target. Not run on this
  phone yet.
- `iPhone15,5` (15 Plus) / 24A446 has the same kernelcache sha256 as
  `iPhone15,4` (`b508b34e…0071b2`), so it reuses the iPhone 15 row and
  `KRWDuoRemoteCallTarget24A446Phone15`. Not run on an iPhone 15 Plus yet.
- `iPhone12,5` (11 Pro Max) / 24B156 shares the exact IPSW and kernelcache with
  `iPhone12,3` (sha256 `5f5e7db8…268584`), so it reuses the A13 row, the A13
  allproc anchor and `KRWDuoRemoteCallTarget24B156A13`. Not run on an 11 Pro Max
  yet; like the other A13 rows, the SpringBoard tweak layer is still in
  progress.
- `iPhone15,2` and `iPhone15,3` / 24A446 share one kernelcache (sha256
  `21a5fb87…271abb`). Its kernel and `AppleH11ANEInterface` have the same
  LC_UUID as the `iPhone15,4`'s (sha256 `b508b34e…0071b2`), so the struct
  offsets and ANE geometry are the same; its data segment sits 0x230000 lower.
- `iPhone12,8` / 24A446 is **not admitted**. In Apple's kernelcache (sha256
  `db2e20b3…140146`) the three host statistics data addresses are 0x8000 lower
  than in the Terminus row, and its ANE planes belong to 24B156.
- `iPhone17,3` / 24A446 has the same kernelcache as `iPhone17,1` (sha256
  `fa07057b…876e5f95`), and its profile matched field for field except for the
  scratch address. It now uses that phone's scratch, which has been run.
- `iPhone14,3` / 24A446 has the same kernelcache as `iPhone14,2` (sha256
  `d99b7719…`) and an identical profile. No allproc address is known for it.
- `iPhone17,2` / 24B156 (16 Pro Max) came from the external
  `C4rl0sG/Cyanide-terminus-16-pro-max` fork, **not** an upstream Terminus
  PR, and the fork carries no test logs or evidence record — treat it as the
  least trusted row here. A18 Pro, HWX subtype 9; `read_s9_template.hwx` is
  byte-identical to ours and `zero_s9_template.hwx` is a new carrier whose
  sha256 matches the profile. No RemoteCall offsets were ported.

## iOS 27.0 (`24A435`, `24A437`) uses the 27.0.1 profiles

Compared on 2026-12-28 with `compare_kernelcaches.py`, using Apple's release
kernelcaches from the IPSWs. For every phone below, the 27.0 and 27.0.1
(`24A446`) kernelcaches have the same size, segments and component addresses,
and `com.apple.kernel` and the ANE drivers are byte-for-byte the same. The 6 to
10 KB that differ are in audio, touch, display and similar drivers, and in
metadata. `build_alias.h` maps these pairs to `24A446`:

- `24A435` and `24A437`: `iPhone14,2`-`14,8`, `iPhone15,2`-`15,5`,
  `iPhone16,1`-`16,2`, `iPhone17,1`-`17,5`, `iPhone18,1`-`18,5`
- `24A437` only (no `24A435` firmware exists): `iPhone19,2`, `iPhone19,3`,
  `iPhone19,7`, `iPhone12,1`, `iPhone12,3`, `iPhone12,5`, `iPhone12,8`

This proves the kernel addresses and layouts, not a run: no phone on 27.0 has
run Cyanide with these profiles yet. The A13 iPhone 11 family and SE 2 are now
mapped on 24A437 only; they are preliminary 24A446 targets. The A14 iPhone 12
family remains unmapped on 27.0: `iPhone13,1`/`iPhone13,4` are blocked on
24A446, and `iPhone13,2`/`iPhone13,3` are admitted only on 24A446.
