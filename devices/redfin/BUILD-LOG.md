# redfin — build log

## 2026-12-23 — v0.1.0 flash attempt #1: BUILT + FLASHED + RESCUED, boot FAILED

- **Kernel built** (`work/redfin/Image`, sha256 48d741f3…, 18.9 MB):
  source pin android-msm-redfin-4.19-android11-qpr1 @ 11b713b…,
  clang-r377782c, KernelSU v0.9.5 (build 11872) integrated + verified
  in the binary, kprobes on, LTO/CFI/SCS parked (bring-up).
  `uname` string: **4.19.110-dirty** — the qpr1 branch's Makefile
  sublevel is .110, NOT the running .278 (Google's release kernels
  were built from newer, unpublished source).
- **Stock boot extracted** from the device itself (temporary TWRP
  boot, read-only dd; package.sh header documents the recipe + the
  exec-out stderr-truncation lesson). Rescue image = byte-exact.
- **Packaging validated**: our mkbootimg-v3 composer round-trips the
  stock image BYTE-IDENTICAL; ours = LZ4(our Image) + stock ramdisk
  + stock os fields (14.0.0 / 2023-11). boot-rootmyandroid.img
  sha256 bc3ad608….
- **Flash**: clean write to boot_b, reboot → the device fell back to
  the bootloader within ~2 min (no adb). No UART on redfin = zero
  boot visibility.
- **Rescue**: flashed the stock dump back → boots stock, uname
  4.19.278-g7b0944645172…, zero loss. §5 rescue design PROVEN live.
- **Debug ladder (next session, fastest-first)**: (a) pure
  redbull_defconfig build (no fragment, no KSU) → bisect back in;
  (b) if that fails, the .110 base can't boot this hardware → the
  newer-source procurement becomes blocking; (c) cross-
  check with the d1 branch build.
- **Module note**: vendor .ko files carry .278 vermagic — they will
  not load on a .110 kernel regardless (bring-up = degraded
  hardware until the source gap closes).

## The flash-attempt ladder + the resolution (2026-12-24 second pass)

Attempts #2–#5, every rung a recipe commit, every freeze rescued
byte-exact (~3 min, zero data loss, 4 rescues):

| # | kernel | shape | result |
|---|---|---|---|
| 2 | .269 | clang-10, GNU-ld, defconfig+fragment | frozen logo, zero USB |
| 3 | .269 | clang-12, lld, stock-config base, LTO parked | frozen |
| — | .269 | rootless (KSU+kprobes out) — memory boot | frozen |
| — | .269 | virgin tree (no KSU/patches) + USB inlined | frozen |
| — | .278 | same-source as stock, ThinLTO+CFI+KSU | frozen |
| — | .278 | virgin (no KSU/patches), ThinLTO+CFI | frozen |

The exonerations, in order: source era, toolchain, linker, config
base, KSU, kprobes, patches, compression (raw = bootloader-rejected;
gzip = accepted+jumped+frozen), LTO flavor. **The control experiment
closed the loop: the STOCK kernel bytes composed through our own
mkbootimg-v3 and memory-booted → booted Android, adb alive — the
pipeline is valid; only kernels we built died (pre-console; pstore
empty).**

The vendor-module trap was confirmed real (stock ships the USB DWC3
stack + DRM as vermagic-locked vendor modules → custom kernels boot
"alive-blind"), but inlining USB did not unfreeze the builds — see the
recipe notes in the fragments for the full closure (inline set kept as
recipe pieces).

## The resolution (state at this log entry)

- **Source of record**: android-msm-redbull-4.19-android14-release @
  7b0944645172e8b690d42f68c8973ccb0ca45730 — the stock kernel's own
  commit (see source.pin for the two lookup lessons).
- **Toolchain of record**: clang-r416183b (the stock's exact compiler)
  @ prebuilts 537e01a6ff78, fetched via the Gitiles +archive tarball
  (tools/container/Dockerfile).
- **Build shape of record** (the verified-booting community recipe,
  replicated in devices/redfin/config/test-community.fragment):
  redbull_defconfig + ThinLTO ON + CFI OFF (build.config.redbull.no-cfi)
  + CONFIG_LOCALVERSION="-g7b0944645172-ab10812814" — the release
  string matches the stock so the stock vendor modules LOAD (vermagic +
  MODVERSIONS CRCs) → USB/display alive with zero inlining.
- Next: build-23 (the community-exact base, no KSU yet) → memory-boot
  → adb expected; then the KSU integration (v3.4.0-legacy manual hooks
  class), then the module set, then the §6 verification → v0.1.0.

## THE ROOT CAUSE FOUND — and the first boot (2026-12-25)

Seven frozen kernels, one NULL register. The complete chain:

1. Our builds passed `CROSS_COMPILE=aarch64-linux-android-`; the kernel
   Makefile (line 511) derives clang's `--target` from CROSS_COMPILE —
   and a later flag beats any target embedded in `CC`.
2. On the Android triple, clang's `-fstack-protector-strong` reads the
   canary from **TPIDR_EL0** — which is **NULL at kernel entry**.
   (Compiler-proven: same clang, `--target=aarch64-linux-gnu` → the
   global `__stack_chk_guard`; `--target=aarch64-linux-android` →
   `mrs TPIDR_EL0`. Binary-proven: 8,351 `mrs TPIDR_EL0` instructions
   in our Image vs **47** in the stock.)
3. Every instrumented function's prologue load faulted at NULL+40.
   The first one to run — `kaslr_early_init+0x20` (FAR=0x28) — took a
   data abort whose handler took more aborts ("Insufficient stack space
   to handle exception", panic "kernel stack overflow"), all
   pre-console: frozen Google logo, zero USB, empty pstore. Every config
   died identically because every config was instrumented identically.
4. **The fix**: `CROSS_COMPILE=aarch64-linux-gnu-` (the stock's own
   triple, derived into `--target` by the Makefile itself) + GNU-aliased
   binutils (tools/container/Dockerfile) — build-33.
5. **The proof ladder**: virt-oracle trace 325,351 unique blocks (the
   stock binary calibrates at ~324K; every dead build measured ~400–
   4,000) → memory-boot on the device → **adb alive**:
   `Linux version 4.19.278-g7b0944645172-ab10812814 (root@<container>)
   (Android (7284624, based on r416183b) clang 12.0.5, LLD 12.0.5)
   #1 SMP PREEMPT <build date>` — our kernel, the stock's exact
   toolchain, the vermagic-matched release string loading the stock
   vendor modules (USB/display alive with zero inlining).

Dead-run forensics came from the new oracle instruments
(tools/oracle/): the ring-buffer dump read the panic + register state
without any console, and the trace oracle measured execution depth
against the stock's calibration. Both are now tracked tools.

Next: KernelSU integration on this booting base, then the matched
module set, then v0.1.0.

## BUILD-34 — THE KSU KERNEL: BUILT, BOOTED, ROOTED (2026-12-25)

The first KernelSU kernel from this pipeline, live on the device:

- **Recipe**: stock-base.cfg + ksu-stockshape.fragment (build-33's proven
  booting shape + the KSU-Next config delta) — KernelSU-Next
  v3.4.0-legacy-pixel5 @ 8869bd76, manual hooks (6 call sites, kprobes
  OFF exactly as stock ships), the seccomp-ABI patch, the umount
  backport vendored as patch 0003 (the Kbuild's own sed payload — a
  single-pass deterministic build must never depend on a mid-build
  source mutation; their flow escapes via SKIP_MRPROPER two-pass
  incrementals, ours carries the mutation as recipe).
- **Build lessons paid for live**: (1) `make mrproper` descends
  empty-suffix `obj-` entries (Makefile.clean:30) — the bare
  `obj-$(CONFIG_KSU)` wiring broke the clean; the ifeq-guarded form
  keeps build-time semantics identical; (2) the drivers/Kconfig wiring
  must exist before build.sh's olddefconfig or the KSU symbols drop;
  (3) the v3.4.0-legacy Kbuild self-patches sources at the drivers
  descent — AFTER fs/ compiles (4.19 core-y walks before drivers-y) —
  vendoring the umount part as 0003 fixed the undefined `path_umount`.
- **Oracle**: 328,229 unique blocks (the stock's class; build-33 =
  325,351) — alive before the phone ever saw it.
- **Device**: memory-booted — adb alive, all vendor modules loaded
  (the `-dirty` suffix setlocalversion adds to the release string did
  NOT block the vendor modules — measured, 20+ live) — and the
  MANAGER PAIRED: KernelSU-Next manager v3.4.2 (33355-5, UAPI 5 —
  the official v3.4.0 APK warning only ever applied to the 33294
  build) shows **"Working — Version: v3.4.0-legacy-pixel5 (33306-5)"**
  via the kernel's own supercall.
- **ROOT PROVEN**: manager Superuser grant for com.android.shell →
  `su -c id` → **`uid=0(root) gid=0(root) context=u:r:ksu:s0`** on
  `uname -r` = `4.19.278-g7b0944645172-ab10812814-dirty` (ours,
  built in our container today).
- **Phone state**: memory-booted (a power cycle returns to byte-exact
  stock); the grant + manager persist in /data; rescue = boot-stock.img.
- **Next rungs**: the permanent-flash gate (§6 — flash boot_b + cold
  boot), the release packaging (boot.img + recipe + tag
  rootmyandroid-redfin-v0.1.0 + GitHub Release per the
  binaries-never-in-repos law), then the Pixel 3 (crosshatch) lane.

---

## §6 — THE PERMANENT FLASH — CLOSED 2026-12-25 (the release rung)

**BOOT_B = OUR KERNEL. ROOT SURVIVES POWER CYCLES.** Reboot-verified
twice: `uname -r` = 4.19.278-g7b0944645172-ab10812814-dirty,
`sys.boot_completed=1`, `su -c id` = uid=0(root) context=u:r:ksu:s0.

### The release artifact

`boot-rootmyandroid-v0.1.0.img` — 100,663,296 B (full partition),
sha256 caadff4c622e324518c92cc971d196c74a9480e7e6d022d23e99c692d8de6b8b.
Structure: our v3 boot image (kernel 12,026,087 lz4 + stock recovery
ramdisk 2,045,801) at offset 0, zero padding, the FACTORY vbmeta
block (2,368 B, Google key + signature, STALE factory digest per the
Magisk recipe) at offset 14,082,048, the factory AvbFooter (patched:
image_size + vbmeta_offset = 14,082,048) at the tail. Flash:
`fastboot flash boot_b <image>`.

### The partition-boot footer law (hard-won)

- **Short composed images (head-only, no footer) CANNOT partition-boot
  this device** — `fastboot boot` works (memory path never reads the
  partition) but `fastboot flash` + reboot falls straight to the
  bootloader. The bootloader requires the AVB footer to locate the
  image on the partition path.
- **The avbtool add_hash_footer with a fresh RSA key FAILS**: the
  bootloader checks the vbmeta descriptor's PUBLIC KEY against the
  expected (Google) key even unlocked — the hash itself is NOT
  checked (orange state). avbtool-generated footers boot-loop into
  recovery.
- **THE WORKING RECIPE = THE MAGISK RECIPE**: copy the factory
  vbmeta block + footer byte-identical (Google key, factory digest,
  stale relative to content — verified: Magisk's own booted image
  ships the stale factory digest fab4a486…), patch only the footer's
  image_size + vbmeta_offset fields to the new content extent.

### The failed-slot trap (the white-screen saga — NOT a kernel bug)

A failed flash (the footer-less attempts) marks the SLOT failed in
the bootloader's own storage (misc-erased + set_active do NOT touch
it). Every subsequent boot lands in the recovery "Cannot load
Android system" UI; its **[Try again]** runs a special rescue-flow
boot (its own boot flags) — **OUR KERNEL WHITE-SCREEN-DIED ONLY IN
THAT RESCUE FLOW**; every healthy-slot normal boot of the same image
works perfectly. The cure for a wedged state: restore FULL stock
(boot + vbmeta), then one clean reboot (a TWRP memory-boot's `adb
reboot` suffices) — the successful stock boot marks the slot healthy
— then flash our image and boot NORMALLY. Do not chase footers or
vbmeta flags before checking whether the slot itself is simply
marked failed.

Red herrings ruled out along the way (all live-tested): the misc
erase (the Pixel keeps A/B state in the bootloader's own storage —
zeroed misc did not cause the loop); the empty/flagged vbmeta flash
(reverted to factory vbmeta; unnecessary); the SELinux "Could not
set SELinux context" adbd crash in recovery (STOCK kernels show it
too — environmental to the user-build recovery, not ours);
`fastboot set_active b` (claims OKAY, did not heal the failed slot).

## The v0.2.0 boot-animation lane (2026-12-25)

- **The mmap finding:** the stock animation reader consumes the zip
  via mmap (fd pos frozen, r--s mappings live-observed) — a read_iter
  proxy can never see it. The vehicle = the open-time redirect
  (patches 0004 + 0005, this repo).
- **PROVEN on the clean build-35:** memory-booted, the redirect fired
  live ("stock animation open, trying substitute" → "serving
  /data/local/rma/bootanimation.zip (9705930 bytes)") and the custom
  animation played. Fail-open verified both ways (no substitute =
  stock passthrough, no crash).
- **THE INCREMENTAL-BUILD LAW, re-proven the hard way:** three
  diagnostic builds made as raw incremental makes (no mrproper)
  PANICKED at boot, and the fastboot memory-boot path silently fell
  back to the flashed slot — every "silent" test ran on the WRONG
  kernel (the v0.1.0 slot image, which contains no bootanim code).
  The tell: the running kernel's build stamp matched the flashed
  v0.1.0 artifact's own extracted stamp, not the dbg build's.
  Diagnostic kernels go through tools/build.sh (mrproper), no
  exceptions; and EVERY fastboot-boot test opens by verifying the
  running kernel's identity (extract the artifact's "SMP PREEMPT"
  stamp from the lz4'd kernel section first, then compare uname -v —
  incremental builds inherit version.o's stale stamp, so the
  artifact cross-check is the gate).
- **Open:** whether the BOOT-TIME (t≈3s) animation open crosses
  do_sys_open at all (it showed no redirect lines even on the
  firing boot) — the instrumented clean build (call-site print)
  answers it; then the dbg prints strip and the release build ships
  0004+0005 only.

## v0.2.0 — RELEASED (2026-12-25)

The branded boot animation shipped as a KernelSU-Next module
(`devices/redfin/module/`, assembled by `tools/module-build.sh`):
the post-fs-data bind-mount over both stock animation paths, proven
live on the released v0.1.0 kernel — manual launch AND the boot-time
play across a real reboot (the early-boot animation process played
the branded asset; the mounts survive). Fail-open (mount failure =
stock animation). Install via the KernelSU manager, no reflash.
Release: rootmyandroid-redfin-v26.12.25 (asset 9,706,768 B). The
in-kernel open-redirect patches (0004/0005) remain as the documented
alternative — the module covers every open path at the VFS level.

## Naming (owner order 2026-12-25): DATE-BASED VERSIONING

The kernel lane adopts the app's rule-10 convention — releases named
`vYY.MM.DD`. The brand-pack release (module, asset
`rma-bootanimation-v26.12.25.zip`, sha256 `d8fec473f219819eca5ee6cc…`)
= **rootmyandroid-redfin-v26.12.25**; the module.prop carries
version=v26.12.25 / versionCode=20261225. All future kernel-lane
releases follow this scheme.

## 2026-12-26 — the FBE/label discoveries + build-38 (the DE-path hook)

Live-fire forensics on the boot-time animation (all receipts in
admin plan §23-era session banks):

- **FBE WALL**: the first module revision staged the asset at
  /data/local/rma (credential-encrypted). At boot-time the anim's
  open read the CE-sourced bind as ENCRYPTED GARBAGE → the stuck
  white splash (owner-seen). FIX: the asset lives at
  /data/system_de/rma/ (device-encrypted, readable from ~t=2s).
- **SELINUX LABEL**: system_data_file:s0 on the asset = AVC-DENIED
  for the bootanim domain (the anim silently fell back to stock).
  FIX: chcon u:object_r:system_file:s0 — the STOCK animations' own
  label, authorized by definition.
- **THE RACE, MEASURED**: module post-fs-data binds vs the anim's
  ~3.3s open — consecutive reboots flipped the winner (one boot the
  branded anim played at boot (owner-seen), the next the stock).
  Manual/anytime opens = 100% ours.
- **DEAD LANES, both reverted with rescues**: the vendor_boot fstab
  edit (rw/no-avb) broke the boot pre-adb; the vbmeta flags=3 patch
  triggered the bootloader's recovery fallback + a STICKY BCB (misc)
  recovery loop (cure: stock reflash + erase misc + set_active).
- **Build-38** = 0001-0005 clean (dbg prints GONE — banked: five
  instrumented builds all died, the clean one booted; dbg prints in
  do_sys_open paths on this tree are fatal) + the 0005 substitute
  repointed at the DE path. The deterministic boot-time vehicle.

## 2026-12-26 — PRODUCT COMPLETE: the branded boot, deterministic + permanent

- **Build-38 FLASHED to boot_b** (replaces v0.1.0 on the dev phone) —
  the hook kernel is the permanent boot. Owner-verified THREE times
  (two memory boots + the permanent flash): the branded animation at
  true boot time, receipts `bootanim: serving /data/system_de/rma/
  bootanimation.zip (N bytes)` at t≈3.0s every time.
- **The ENOENT lesson (the module-update boot)**: ksud's update-apply
  boot delayed the /data path past the anim's 3.18s open → the hook
  failed open (stock, one boot, no white screen). Fix shipped: the
  module script is now SKIP-IF-UNCHANGED + atomic temp+mv — in steady
  state the DE asset file is never written, so it is guaranteed
  intact whenever the hook's open fires.
- **The asset pass 2 (owner design review)**: the icon's dark tile
  stripped (the glow sprite had been rendering the TILE's rounded
  square as a green halo = the "borders"), icon halved (1000px →
  500px class render). New zip 7,299,598 B. Generator updated in the
  media repo (the tile-strip flood fill preserves the robot's own
  dark interior details).
- **The honest residual (fail-open)**: a boot where /data mounts
  unusually late plays the stock animation for that one boot (the
  hook finds nothing → passthrough). No hang, no white screen, next
  boot branded. Empirically 3-for-3 branded boots on the product.
- **Release: rootmyandroid-redfin-v26.12.26** — the complete package:
  the hook kernel boot image + the race-proof module (final asset).
  The v26.12.25 release's "including the boot-time play" claim is
  corrected there (the module alone = the asset delivery + manual/
  anytime path; boot-time = the kernel hook's doing).

## 2026-12-27 — build-39: the fleet-uniform v26.12.27 (the display tag + the plaintext retry) — SHIPPED

- **Build-39** = 0001-0006 (the NEW **0006-rma-plaintext-retry-next**:
  the /data/rma plaintext substitute + the bounded ENOENT-only retry,
  the fleet-uniform vehicle per the owner ruling "I WOULD MUCH RATHER
  BE CONSISTENT ACROSS ALL BUILDS... SAFER WAY TO MANAGE OUR MODULES
  (BY 3RD-PARTIES)") + the build.sh pins (KSU_NEXT_VERSION_OVERRIDE=
  33306 + KSU_NEXT_VERSION_TAG_OVERRIDE=v26.12.27-pixel5 — the
  version-display fleet law). The tag verified in-binary.
- **Composed** (package.sh, the stock roundtrip BYTE-IDENTICAL):
  boot-rootmyandroid.img, kernel section 12,026,066 B, sha256
  2d2e2501… (the full image) — staged as
  boot-rootmyandroid-redfin-v26.12.27.img.
- **FLASHED boot_b** after pre-staging /data/rma/bootanimation.zip
  (the rev-3 20,357,863-B asset, system_file label) — the FIRST
  boot: dmesg `[3.16] /data not ready, waiting for the mount` →
  `[5.03] serving /data/rma/bootanimation.zip (20357863 bytes)` —
  the retry worked on its first live run; the branded animation
  played boot one (owner-confirmed: "yes! i see the animation");
  the manager display owner-confirmed ("looks GREAT!" —
  Working — Version v26.12.27-pixel5 (33306-5)).
- **THE RELEASE IS LIVE:**
  https://github.com/nyusternie/rootmyandroid-kernels/releases/tag/rootmyandroid-redfin-v26.12.27
  — boot image (GitHub digest sha256:2d2e2501… = the staged file,
  API-verified) + rma-bootanimation-redfin-v26.12.27.zip (the rev-3
  asset + the owner's-text module.prop: author "Root My Android";
  digest sha256:21bf5197…).
- **The module author sweep (owner order)**: rootzd's author = "Root
  My Android" too (the phone's live module + the monorepo source
  apps/rootzd/module/module.prop, commit 2577c18, CI green). The
  droidspaces module on the phone = THIRD-PARTY (ravindu644) — the
  owner ordered it REMOVED (the F-Droid-review-era leftover); the
  remove flag is SET, applies at the next reboot.
- **The crosshatch sibling shipped same-day** (device #2, the
  repeatability proof): the crosshatch BUILD-LOG carries its arc
  (the 4.9 FBE discoveries: the session-keyring fix 0010, the
  borrow-on-demand 0013, the plaintext+retry 0014 — the /data-mount
  race t=5.0s measured live). THE FLEET: both devices on the uniform
  vehicle, both releases live.

## THE RETROFIT v2→v3 ARC — PHASE-1 PASS, THE MULTI-REPO TRUTH, THE BASELINE TAINT, THE RE-FIRE (2027-01-02)

**PHASE-1 (crosshatch) CLOSED at 21:45:24Z:** ours DONE + **ABI GATE
rc=0** — "EXPORTED-SYMBOL PARITY: baseline 10892 symbols, ours 10892;
ABI GATE: PASS" (work/crosshatch/gate.log). The fput repair +
recipe repairs #2/#3 carried through the full build and the gate.

**PHASE-2 failed twice, two INDEPENDENT root causes found + fixed:**

1. **THE MULTI-REPO KERNEL TRUTH.** The redfin tree is NOT one repo:
   the kernel manifest overlays ~14 companion repos into it
   (techpack/camera ← msm-extra/camera-kernel, techpack/audio ←
   msm-extra, + dataipa/display/video; the wlan/touch/data modules
   in msm-google-modules/). Our fetch pulled the kernel repo only —
   the in-tree techpack/stub carries Image-only builds, and the
   FIRST modules build hit it: `vd6281_module.c:33: fatal error:
   'media/cam_sensor.h' file not found` (the module's Makefile -I
   points at techpack/camera/include/uapi, which only exists with
   the companion overlay). Fix: `devices/redfin/techpacks.pin` (the
   5 techpack companions @ their android14-release branch HEADs,
   sha-pinned) + fetch.sh companion-overlay support (any device
   with a techpacks.pin; the techpack Kbuild wiring is WILDCARD —
   any dir dropped into techpack/ builds).

2. **THE BASELINE TAINT (caught BEFORE any gate ran — the vd6281
   error was the accidental savior).** build.sh is the OURS builder:
   it ASSERTS CONFIG_KSU=y (its fail-fast gate) — and the KSU
   Kconfig is `default y` — so v2's baseline2 had CONFIG_KSU=y in
   the BASELINE config: Proof-1 would have compared KSU-vs-KSU, a
   guaranteed meaningless PASS. Fix: the BASELINE PURITY lines in
   test-stockshape.fragment (`# CONFIG_KSU is not set` + the manual
   hook) + the baseline build runs under build.sh's own
   ALLOW_ROOTLESS class (the documented KSU-less rung; "never ship
   an ALLOW_ROOTLESS build" — the baseline is never shipped, it is
   the gate's reference half) + the v3 driver ASSERTS KSU OFF on
   the baseline and KSU ON on the ours side (the inverse-taint
   gate, both phases).

**The v3 driver** (PHASE-1 skip-guard: the crosshatch gate receipt
in the state log short-circuits the rebuild; the two config asserts;
otherwise the v2 chain verbatim) fired 18:12:36Z — PHASE-1 SKIP ✓,
PHASE-2 baseline2 building. The external-module companions
(wlan/touch/data-kernel) are NOT fetched yet — deferred until the
gate reports which stock-module imports reference symbols outside
our symvers (scope empirically; extend only if flagged).
