# Device dossier — Pixel 5 (redfin)

The per-device facts of record (all verified 2026-12-23 unless noted).

## The device

- Codename **redfin**, redbull platform family (Pixel 4a 5G / Pixel 5).
- OUR unit: serial `0C151FDD400648`, build `UP1A.231105.001.B2`
  (slot _b), bootloader unlocked, unrooted since 2026-12-20.
- **Kernel: 4.19.278-g7b0944645172-ab10812814** — verified live via
  `adb shell uname -r` on our own unit. This is Google's FINAL
  redfin kernel (Nov 2023 SPL era).
- **No init_boot partition** — the kernel rides `boot` (verified in
  our own Magisk flow; session records). Custom kernels flash via
  `fastboot flash boot`.
- EOL: Google's last update + upstream 4.19.y EOL (final patch
  4.19.325, 2024-12-05) = **fully orphaned** (the orphaned-kernel thesis this pipeline inherits).

## Build inputs

- **Defconfig: `arch/arm64/configs/redbull_defconfig`** (verified in
  the fetched tree; `redbull-gki_defconfig` also exists — the
  non-gki one is ours). `CONFIG_MODULES=y` is already set; kprobes
  and CONFIG_KSU arrive via `config/ksu.fragment`.
- **Source:** `source.pin` (newest PUBLIC branch; the running-line
  source is not public — procurement is an open item — the running kernel's source commit is not public).
- **Toolchain:** AOSP prebuilt `aarch64-linux-android-4.9` (GCC 4.9,
  the faithful 4.19-era toolchain) — fetched commit-pinned by the
  build container. Clang probe = later refinement.
- **mkbootimg args:** extracted from `device/google/redbull-kernel`
  (public AOSP) or the stock boot.img of the matching factory image
  at package time (stage 4).

## Boot-image discipline

- Stock boot.img of the CURRENT Google build = the rescue image,
  saved before every flash (test protocol §6).
- Our boot images flash unsigned on the unlocked bootloader (the
  Magisk-flow precedent proves the partition discipline).
- "Match the build" applies to US: releases name the SPL baseline
  they were built against.
