# crosshatch BUILD-LOG — Pixel 3 (blueline) / Pixel 3 XL (crosshatch)

## 2026-12-26 — BUILD-1: the virgin stock-shape kernel, GREEN END-TO-END

The first crosshatch build of the pipeline. No KSU, no patches — the
b1c1_defconfig verbatim (the full-LTO+CFI stock shape), the tree's own
toolchain pin (clang-r416183b), the virgin rung of the redfin ladder.

**Artifacts:**
- `arch/arm64/boot/Image.gz` — 15,758,134 B, sha256 `6ab02f14ae19b984…`
- `arch/arm64/boot/dtbo.img` — 1,777,664 B, sha256 `7ab15adafc8f001e…`
  (14/14 dtbos packed via libufdt's mkdtboimg.py)
- `vmlinux` — 338,251,440 B (the debug oracle)
- Banner: `Linux version 4.9.270 (root@<container>)` — the android12
  branch base; the scmversion/vermagic rider lands when the phone's
  `uname -r` is read (the stock-string match, the redfin trick).

**The invocation-quirk ladder (all live-paid, all banked in
device.md's build recipe of record):** CROSS_COMPILE_ARM32 (the 4.9
hard-stop) → the mdss/gpu trace -I entries → the camera -I union (53
dirs) → the LLVMgold LD_LIBRARY_PATH → the thermal `<../` -I entry →
dtc (the Google prebuilt via the gitiles +archive) + mkdtimg (the
libufdt mkdtboimg.py, host-side python3 — the C tool's libacpi.h
dependency = a rabbit hole; the python = the Evo oracle's own
solution) → the concurrent-container kill (TWO containers on one tree
= the corruption window, caught live) → the full-LTO link on the
5.8G box (the 4+16G swap absorbed it — ~65 min for the link alone).

**The untouched-stock discriminator for the boot test:** our zip's
parts vs stock (the redfin class); the dtbo.img = ours end-to-end
(the stock dtbo extraction = a phone-contact step for the byte-diff
baseline).

**NEXT (phone-gated):** the stock boot.img extraction (the compose
base + the rescue), the boot-header receipt (2018 device = the v0/v1
era — the mkbootimg adaptation = a pipeline work item), the memory
boot, then the KSU-Next legacy integration rung.

## BUILD-2 — the vermagic kernel — FLASHED + BOOTED + VERIFIED (2026-12-26)

- mrproper full rebuild (frankenbuild law) with `CONFIG_LOCALVERSION="-g862f51bac900-ab7613625"`
  + `LOCALVERSION_AUTO` disabled. Image.gz 15,757,931 B.
- Banner in-binary: `Linux version 4.9.270-g862f51bac900-ab7613625 (root@4adec41294ce)
  (Android (7284624, based on r416183b) clang version 12.0.5 ...) #0 SMP PREEMPT
  Sat Dec 26 01:20:53 UTC 2026`.
- Boot image: v2 compose (ours) = BUILD-2 kernel + stock ramdisk + stock dtb,
  CLEAN cmdline (`buildvariant=userdebug` dropped — Google's own leftover; see
  tools/mkbootimg-v2.py). boot-ours-v0.2.img 30,973,952 B.
- FLASHED to boot_a (slot a active; boot_b = untouched stock fallback).
  First boot: Google animation → G-logo first-boot init → system. Owner-verified.
- LIVE UNAME: `4.9.270-g862f51bac900-ab7613625 #0 SMP PREEMPT Sat Dec 26 01:20:53
  UTC 2026` — our builder stamp, our build date.
- **VENDOR WLAN MODULE LOADED on our kernel (`wlan` 9,609,216 B)** — the vermagic
  gate proven; the exact failure that killed naive builds does not exist here.
- Bootloader unlocked this session (owner-confirmed wallet seeds first; wipe
  accepted). Full pre-wipe backup taken: sdcard + adb backup (SMS/telephony,
  launcher) + app inventory; pipeline artifacts tarballed off-box.
