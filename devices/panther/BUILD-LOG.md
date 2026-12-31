# Panther (Pixel 7, GS201) — build log

All times 2026-12-30/31 UTC. The full recipe + as-built: device.md.

## Attempt ledger

| # | Config | Result |
|---|--------|--------|
| 1 | pantah-14 + common-15 pairing | modpost FAIL: vh_sched.ko __invalid_creds/creds_are_invalid (the 14/15 incoherence gate) |
| 2 | the 15/15 re-pin (survivor branches) | the SAME modpost failure — the 14/15 mismatch was NOT the root |
| 3 | +0001 (DEBUG_CREDENTIALS off in the fragment) | modpost PASSED; NEW wall: the bcmdhd4389 wlan compile errors (the 15-qpr2 survivor vs the 15-common cfg80211) |
| 4 | +0002 (the wlan skip — the stock vendor_boot copy stays) | **BUILD1F EXIT=0** — the first green; BUT the Image = Google's prebuilt (see 7) |
| 5-6 | +KSU into the gs tree (the first wiring went into aosp — the wrong tree: the mixed kernel = private/gs-google) | config-merge + mrproper symlink errors; fixed (the three-up symlink + the ifeq-guarded entry) |
| 7 | BUILD6: CONFIG_KSU=y in the merged config, EXIT=0 | **FALSE GREEN: the Image byte-identical to attempt 4** — the dist Image = `prebuilts/boot-artifacts/kernel/Image.lz4`, GOOGLE'S PREBUILT GKI. The mixed build only ever compiles the device modules. |
| 8 | BUILD7: `GKI_DEFCONFIG_FRAGMENT=rma-ksu.fragment ./build_pantah.sh` (MAKE_CORE_KERNEL=1 — the base built from the aosp source) | **EXIT=0 — THE REAL KERNEL: OUR 5.10 GKI base + KSU built-in** |

## The verdict chain (BUILD-7)

- Base config: CONFIG_KSU=y (the fragment injection; KPROBES=y +
  KALLSYMS_ALL=y already on in the GKI base defconfig).
- **QUASAR HAS NO BINUTILS** (nm/strings absent — every "0 symbols"
  verdict through them = a TOOL FAILURE, not a fact). The raw-grep
  verdict: `grep -c ksu_handle_execveat vmlinux` = **10**;
  `grep -c KernelSU vmlinux` = **430**. The KSU is in the linked image.
- dist/Image.lz4 = 21,124,928 B, sha256
  `6b67681f4a1d2e14951983f81b3ab6a488edf4ec638802ad8a9fd62683f38f72`,
  sha-identical to the base's own build output.
- 243 device modules rebuilt against OUR base (vh_sched.ko included).

## The firmware truth (the GOS archive receipt)

The current GrapheneOS panther release (2026122600) = **Android 17
userspace riding the same 5.10 GKI kernel** — android-info.txt "require
version-bootloader=cloudripper-17.0", boot header v4, os 17.0.0 /
patch 2026-12, kernel-only boot image (the ramdisk lives in init_boot).
The GKI promise in action — and proof the 15-class kernel is the
correct pairing for the phone's CURRENT firmware.

## The compose + the release

- The compose (the redfin partition-footer law): THEIR v4 header
  (kernel_size patched @ offset 8) + our Image.lz4 @ page 2 + pad to
  64 MiB − 64 + THEIR AVB footer byte-identical. Roundtrip-parsed by
  the AOSP unpack_bootimg (hv=4, our size, os 17.0.0/2026-12).
- `boot-panther-v26.12.31.img` sha256
  `ab8d13bc52aac46fe6a7bce4b0a3221fdd76e06d29e6ea65daf5da98c064d387`.
- Release LIVE: rootmyandroid-panther-v26.12.31 (GitHub Releases) —
  the FIRST EXPERIMENTAL label under the label law. The /kernels card
  is live with the amber chip.
