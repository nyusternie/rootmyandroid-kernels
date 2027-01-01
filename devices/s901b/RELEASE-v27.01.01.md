# rootmyandroid-s901b v27.01.01 (EXPERIMENTAL)

The first Root My Android kernel for the Samsung Galaxy S22
(SM-S901B, Exynos 2200).

## Status: EXPERIMENTAL
Built and ABI-verified, but NEVER booted on a physical S901B — no
S901B is in our test fleet. The stock vendor modules are verified
compatible (333 modules, 17,247 ABI checksums, all matching), but
first-boot behavior is unproven. The label comes off at the first
on-device verification.

## What this is
- Kernel 5.10.237, the exact stock sublevel, config-derived from
  your phone's own stock kernel (S901BXXSPGZK3).
- KernelSU-Next integrated (root via the KernelSU-Next manager).
- The stock vendor modules load unmodified — verified by our ABI
  gate, not by theory.

## The Knox truth
The Knox warranty e-fuse trips when you UNLOCK the bootloader —
not when you flash a custom kernel. If your bootloader is already
unlocked, flashing this changes nothing about your Knox state. A
locked phone cannot flash this at all. There is no path back from
a tripped e-fuse.

## Flashing
Flash the boot image from https://rootmyandroid.com/master-key —
our own browser-based Samsung download-mode flasher (currently in
beta; it flashes the boot partition over WebUSB, nothing is
installed on your computer).

## If it does not boot
The boot partition swap never touches your data. Download mode
always remains available: reflash the stock boot image (from your
firmware, via the same tool) and the phone restores.

## Verification checklist (the label-off conditions)
1. First boot on a real SM-S901B.
2. The KernelSU-Next manager pairs ("Working").
3. `su` grants root (uid=0) through the manager.
Report results at https://github.com/nyusternie/rootmyandroid-kernels/issues
