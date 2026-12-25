# crosshatch — Pixel 3 (blueline) / Pixel 3 XL (crosshatch)

Device #2 of the rootmyandroid-kernels pipeline — the repeatability
proof for everything the redfin lane established.

## Facts

- SoC: Qualcomm SDM845. Security chip: Google Titan M (the Pixel 3
  was the FIRST Titan M phone).
- Kernel: 4.9 (the msm crosshatch tree). Last OS: Android 12 — the
  final source branch is `android-msm-crosshatch-4.9-android12`
  (commit `862f51ba…`, verified via ls-remote 2026-12-26; no later
  branch exists).
- Boot format (VERIFY when the phone connects): the 2018 launch
  device → the classic SINGLE boot.img (no vendor_boot, no dynamic
  partitions — those arrived with Android 10 launch devices), dtbo
  partition present. The 4.9 qcom dtb style (appended vs dtbo) is a
  tree question — read `arch/arm64/boot/dts/qcom/` + the defconfig
  once the source is fetched.
- Bootloader: unlocked required (the same `fastboot flashing
  unlock` class). AVB present (vbmeta partition, same class as
  redfin).

## The hide-root tier table (the theory test this device exists for)

| Tier | What the app/Play does | Kernel root (ours) | Naive (Magisk-on-stock, hidden) |
|---|---|---|---|
| 1 | Build fingerprint / basic root detection | passes | passes |
| 2 | Software attestation (Play Integrity MEETS_BASIC/DEVICE heuristics) | passes | passes (hides) |
| 3 | HARDWARE attestation — Titan M signs the verified-boot state of the bootloader | **unpassable by ANY method** (unlocked bootloader = signed into the attestation) | unpassable |

**The Titan M hardware-attests the UNLOCKED bootloader state —
tier-3 apps are unpassable by ANY method, ours or anyone's.** Kernel
root beats naive for tier-1/2 (nothing to hide — no boot fingerprints
altered). THE OWNER'S APP LIST = OPEN: which apps actually matter
decides the winnability verdict (banked 2026-12-23; ask first).

## Standing laws (all inherited from redfin, all binding)

- NEVER relock the bootloader with a custom kernel (the AVB brick).
- The MRPROPER law; the kernel-ID verification gate (uname stamp
  before trusting any test); the dbg-prints-in-open-paths ban.
- The stock boot image gets extracted + staged as the rescue BEFORE
  any flash (the redfin recipe: exec-out dd, truncate stderr tail).
- vbmeta tampering (flags=3) = a FAILED BOOT on this bootloader
  class + the sticky-BCB/misc recovery loop (cure: stock reflash +
  `fastboot erase misc` + `set_active`). Do not repeat the lane.
- Binaries never in this repo (Releases only); recipes only.

## KernelSU on 4.9 (the integration class question — ANSWERED)

The vehicle = the **KSU-Next `legacy` branch** (the live non-GKI lane:
the manual-hooks + compat/ class, actively maintained — the same
class that works on redfin 4.19). The -legacy tag line ends at
v3.2.0-legacy; the live `legacy` BRANCH carries the fixes (recent
commits = manual-hook compile fixes for CONFIG_KSU_KPROBES_HOOK /
the hook manager). 4.9 < 5.9 → the path_umount backport applies
(the same class the redfin lane knows). The Evo oracle's in-tree
KernelSU-Next dir = UNWIRED (zero references outside its own dir —
their kernel ships without KSU; a dead end for integration reading,
kept as the qcacld source + the build.config oracle). NOTE: the
repo's kernel-su/PIN.md (the original KernelSU v0.9.5 plan-stage
record) = STALE vs the redfin as-built (KernelSU-Next class) —
reconcile the PIN.md with the integrate.sh reality in the next
pipeline pass.

## State

- 2026-12-26: BOTH sources cloned + verified on the build host
  (kernel 1,017 MB @ 862f51ba; msm-extra @ 11cdada7 for the wlan).
  The tree facts are ALL banked in source.pin (the toolchain oracle:
  clang-r416183b + the GCC-4.9 binutils = ALREADY IN OUR CONTAINER
  from the redfin lane — the container is reusable as-is; the
  targets: Image.gz/lz4 + dtbo.img + the appended dtb; the wlan.ko
  = the separate msm-extra source, the vermagic trap applies).
  Recipe skeleton only — no build, no flash. Phone NOT connected;
  the first phone-contact steps: `uname -r` (the banner-commit
  re-pin) + bootloader state + the stock boot/dtbo extraction
  (the rescue + the boot-header receipt) + the owner's app list.
