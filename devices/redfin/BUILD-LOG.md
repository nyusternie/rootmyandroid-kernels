# redfin — build log

## 2026-12-23 — v0.1.0 flash attempt #1: BUILT + FLASHED + RESCUED, boot FAILED

- **Kernel built** (`work/redfin/Image`, sha256 48d741f3…, 18.9 MB):
  source pin android-msm-redfin-4.19-android11-qpr1 @ 11b713b…,
  clang-r377782c, KernelSU v0.9.5 (build 11872) integrated + verified
  in the binary, kprobes on, LTO/CFI/SCS parked (bring-up).
  `uname` string: **4.19.110-dirty** — the qpr1 branch's Makefile
  sublevel is .110, NOT the running .278 (Google's release kernels
  were built from newer, unpublished source; see plan §3).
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
  newer-source procurement (plan §3.2) becomes blocking; (c) cross-
  check with the d1 branch build.
- **Module note**: vendor .ko files carry .278 vermagic — they will
  not load on a .110 kernel regardless (bring-up = degraded
  hardware until the source gap closes).
