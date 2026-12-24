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
