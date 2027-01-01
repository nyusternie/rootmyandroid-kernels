# SM-S901B — the Samsung Galaxy S22 (Exynos 2200, s5e9925)

**STATUS: EXPERIMENTAL — built + ABI-gated, NEVER booted (no S901B in
the fleet). The label comes off at first on-device verification.**

## The device
- SoC: Exynos 2200 (S5E9925) · PMIC: MAX77705
- Stock: S901BXXSPGZK3 (OneUI 8 / OS16), kernel 5.10.237,
  vermagic `5.10.237-android12-9-31999025-abS901BXXSPGZK3`
- NO fastboot — download mode only (Odin-class protocol).
- The unlock ladder (Knox truth: the e-fuse trips at UNLOCK, not at
  flashing a custom kernel): Wi-Fi connected → Developer options →
  OEM unlocking toggle → reboot to download (VolUp+VolDown+USB) →
  long-press VolUp → the wipe. The Knox warranty bit burns there.

## The build recipe (BUILD-2 = the KSU kernel of record)
1. Clone the tree + KernelSU-Next per source.pin (the clone INSIDE
   the tree; symlink drivers/kernelsu → ../KernelSU-Next/kernel).
2. Base config: `stock-pgzk3.config` (the IKCONFIG extraction from the
   stock kernel — config-identical to stock by construction) + the
   delta fragment (below).
3. Wire: drivers/Makefile ifeq-guarded `obj-y += kernelsu/` +
   fs/Kconfig `source "drivers/kernelsu/Kconfig"`.
4. Apply patches/0001 (the max77705C_pass2_extra1.h transplant).
5. Build (container, the ONLY make line — every variable is load-bearing):
   make ARCH=arm64 LLVM=1 LLVM_IAS=1 CROSS_COMPILE=aarch64-linux-gnu- \
        CROSS_COMPILE_COMPAT=arm-linux-gnueabi- TARGET_SOC=s5e9925 \
        LOCALVERSION= Image modules
   - TARGET_SOC=s5e9925: the tree's own build-config env; without it the
     UFS/FMP include paths break (ufs-vs-mmio.h not found).
   - LOCALVERSION= (set-but-empty): WITHOUT it setlocalversion appends
     "+" for a dirty tree and BREAKS the vermagic. Samsung's own build
     sets LOCALVERSION (the tree's own comment).
6. THE MRPROPER LAW: every build through mrproper (the fleet law —
   incremental frankenbuilds panic). Back up the .config first.

## The config delta vs stock (the milxnaq-proven class)
The Samsung security family OFF (all module-invisible — zero exports,
zero imports across the 333 stock modules — and the OSRC-class
community fleet runs exactly this against stock vendor modules):
  # CONFIG_RKP is not set
  # CONFIG_KDP is not set        (+ CRED/NS children)
  # CONFIG_SECURITY_DEFEX is not set
  # CONFIG_PROCA is not set      (+ GKI_10/S_OS children — the GAF trap:
                                  gaf_v6.c falls to the non-GKI branch
                                  without PROCA_GKI_10 and breaks)
  # CONFIG_GAF is not set        (own Kconfig, survives PROCA — flip it
                                  separately)
  # CONFIG_SECURITY_DSMS is not set
  CONFIG_KSU=y                    (KernelSU-Next @ b0eef84d)
FIVE stays stock-ON (module-invisible, PROCA-independent, proca.h
stubs the calls). The security/Makefile descends ALL samsung/* subdirs
unconditionally ("ADDED BY LEGO" obj-y lines) — configs gate only the
inner objects; a parent-off walk is normal.

## The ABI/CRC gate (the release gate)
tools/abi-gate.py --baseline <baseline>.symvers --ours <ours>.symvers \
  --modules <stock-ramdisk>/lib/modules/
BUILD-2 PASS: 333 modules, 17,247 import-CRCs, all matching. The
clang 12.0.4→12.0.5 question answered by data: zero CRC movement.

## The compose (boot image v4)
tools/mkbootimg-v4.py compose <our-Image> <boot-stock-pgzk3.img> <out>
Roundtrip first (byte-identical = the format proof). The stock
SEANDROID/AVB structures ride stale (the unlocked-bootloader class —
the community S22 fleet ships exactly this); the ramdisk + header
fields byte-identical; the AVBf footer fixed at the partition end.
