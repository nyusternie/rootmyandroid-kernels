# panther (Pixel 7) — GS201 Tensor G2, the 5.10 GKI class (GOS lineage)

## The source-availability verdict (2026-12-30, live-verified)

**Google DELETED the P7/P7 Pro kernel sources** — kernel/manifest carries
no android-gs-panther/cheetah branches (felix/lynx/tangorpro survive;
panther/cheetah do NOT — the P7 series EOL'd mid-2025 and the branch wipe
followed). THE GOS-ARCHIVE ROUTE = the way in (the owner's P7 runs GOS):

- `kernel_manifest-pantah @ 14` (GrapheneOS-Archive; the P7's OWN kernel
  manifest, 57 projects; "pantah"/"cloudripper" = the GS201 dev-platform
  names). Pinned at manifest commit c3abe6f2f370dc6b7a64a6ec234c15cdd3668b8e.
- `kernel_gs @ 14` (the 5.10 slider class) WITH THE FULL PANTHER + CHEETAH
  DEVICE TREES IN-TREE: arch/arm64/boot/dts/google/gs201-panther-*.dts +
  gs201-cheetah-*.dts (verified in a local clone; NO separate device-config
  project needed). Tip 2a663ce25ef58a0061e917361c4375dc476476bd.
- The AOSP side pinned at refs/tags/android-14.0.0_r0.64 (tags survive the
  EOL wipe — reproducible).
- BUILD ENTRY: build_cloudripper.sh (→ build.config.cloudripper:
  DEFCONFIG=cloudripper_gki_defconfig + cloudripper_gki.fragment).

## THE LOCAL-MANIFEST OVERRIDE (the 2026-12-30 sync fix)

The 14-era `kernel_common-5.10` is DELETED from the archive (the sync
failed on refs/heads/14 — the repo kept only branch 15). THE FIX: the
local_manifests override pins kernel_common-5.10 → refs/heads/15 (the
surviving continuation of the SAME 5.10 GKI line — KMI-stable by design;
the build's KMI_SYMBOL_LIST_STRICT_MODE gate = the built-in coherence
check: an incompatible pair fails LOUDLY at build, not silently).
The override lives at .repo/local_manifests/common-510-fix.xml on the
build host (remove-project + re-add with revision="refs/heads/15").

## Status

- 2026-12-30: source pin banked (source.pin), the 57-project sync re-fired
  with the common-5.10 override. NEXT: the stock-shape BUILD-1
  (cloudripper_gki_defconfig, the source-tree mode decoded live per the
  bluejay mixed-build lesson), then the KSU drop-in rung
  (KPROBES+KALLSYMS in the GKI base), then the fleet-uniform animation
  vehicle (the 5.10 open-hook port), then the compose from the GOS
  factory image (the owner's device = GOS-signed; the init_boot/v3 class
  per the ledger plan) — EXPERIMENTAL label until the owner's device
  proves it (the RELEASE-LABELS law).

## BUILD-1 attempts (the receipts, 2026-12-30)

- **Attempt 1 (the pantah-14 + common-15 pairing)**: modpost failure —
  vh_sched.ko undefined on __invalid_creds/creds_are_invalid (the
  coherence gate working: the 14-era device tree vs the 15 common).
- **Attempt 2 (the 15/15 re-pin, kernel_manifest-gs @ 15)**: the sync
  completed (the survivor pins: kernel_common-5.10 @ 15 native; the
  wlan pair + tangorpro @ 15-qpr2 via local_manifests); BUILD-1
  re-fired via build_pantah.sh — **FAILED ON THE SAME SYMBOL PAIR**.
  ⇒ The 14/15 mismatch was NOT the root cause. THE OPEN QUESTION: the
  symbol provenance — creds_are_invalid = a GKI-base vendor-hook
  export; the mixed build compiles the device kernel against the
  aosp/kernel_common-5.10 @ 15 base's Module.symvers. Next: check
  whether the base exports those symbols (grep the built symvers +
  the common tree source), and try the source-tree/mixed-mode flags
  (the bluejay mixed-build lesson: the internal-only prebuilts; the
  use_source_tree_aosp class). Log: quasar /tmp/panther-build1c.log;
  workspace /root/rootmyandroid-kernels/work/panther/kernel.

## BUILD-1 ATTEMPT-3 — THE ROOT CAUSE FOUND + THE FIX (2026-12-30, late)

The vh_sched.ko undefined-symbol pair DECODED (instrument chain: the
symvers grep + cred.h + the device .config):
- `creds_are_invalid`/`__invalid_creds` live in the GKI base under
  `#ifdef CONFIG_DEBUG_CREDENTIALS` (aosp/kernel/cred.c:797 + the
  cred.h validate-creds inlines).
- The DEVICE tree's `gki_defconfig` ships `CONFIG_DEBUG_CREDENTIALS=y`
  → the device modules compile the cred.h inlines in → they reference
  the two symbols.
- The mixed build's GKI base (kernel_common-5.10 @ 15, built from
  source) has the knob OFF → vmlinux.symvers carries NEITHER symbol
  (grep = 0) → modpost fails at the last step.
**THE COHERENCE FIX** = the device fragment overrides the knob off
(the production-GKI state): `# CONFIG_DEBUG_CREDENTIALS is not set`
appended to `arch/arm64/configs/cloudripper_gki.fragment` —
tracked as `devices/panther/patches/0001-cloudripper-disable-debug-
credentials.patch` (apply to the nested `private/gs-google` repo
post-sync). Attempt-3 log: quasar /tmp/panther-build1d.log.

## THE FULL RECIPE (as-built, 2026-12-31 — BUILD-7 GREEN, the KSU kernel)

**THE MIXED-BUILD TRUTH (the big lesson of the night)**: the default
pantah build = the MIXED mode — the GKI base Image = the PREBUILT at
`prebuilts/boot-artifacts/kernel/Image.lz4` (Google's binary; OUR
source built only the 243 device modules). The KSU can never ride a
prebuilt. **THE SOURCE-BUILD SWITCH: `GKI_DEFCONFIG_FRAGMENT=<file>`**
(the slider's own mechanism — sets MAKE_CORE_KERNEL=1 AND injects the
fragment into the base config):

```
cd work/panther/kernel
GKI_DEFCONFIG_FRAGMENT=$REPO/devices/panther/rma-ksu.fragment ./build_pantah.sh
```

Prerequisites (all tracked here):
- patches 0001 (the DEBUG_CREDENTIALS coherence fix) + 0002 (the wlan
  skip — the phone's stock vendor_boot wlan stays) applied to
  private/gs-google post-sync;
- patch 0003 (the aosp drivers/Makefile ifeq-guarded entry + the
  Kconfig source line) applied to aosp post-sync;
- `ln -s ../../KernelSU-Next/kernel aosp/drivers/kernelsu` (NOTE THE
  DEPTH: TWO ups from aosp/drivers/ — one-up = the dangling symlink
  that breaks make mrproper with a misleading "No such file" and a
  false KSU-absent verdict);
- KernelSU-Next v3.4.2 @ 4c706b5938665866ebe16944a481a7b91e3396af
  fetched beside the workspace root + the Kbuild history-fetch
  disabled (the pinned-version rule);
- the guarded Makefile form is MANDATORY (`ifeq ($(CONFIG_KSU),y)`
  obj-y) — the bare `obj-$(CONFIG_KSU)` breaks make mrproper.

**Verdict chain (all verified on the artifact)**: base .config
CONFIG_KSU=y; the vmlinux carries 430 "KernelSU" strings + all ten
ksu_handle_* symbols (raw-byte grep — QUASAR HAS NO binutils: nm/strings
are ABSENT, every strings-based check must use grep on the raw file);
dist/Image.lz4 = sha-identical to the base's own build (21,124,928 B,
sha256 6b67681f4a1d2e14951983f81b3ab6a488edf4ec638802ad8a9fd62683f38f72);
243 device modules built against OUR base.

**THE COMPOSE (the redfin partition-footer law)**: the GOS install zip
(panther-install-2026122600.zip — the FULL fastboot image set, NOT a
payload; the current GOS P7 build = ANDROID 17 userspace on the same
5.10 GKI — android-info "require version-bootloader=cloudripper-17.0",
boot header v4, kernel-only, ramdisk lives in init_boot): keep THEIR
v4 header (patch only kernel_size @ offset 8) + THEIR last-64 AVB
footer byte-identical + our Image.lz4 at page 2 + pad to the 64 MiB
partition size. Composed: boot-panther-ours.img 67,108,864 B, sha256
ab8d13bc52aac46fe6a7bce4b0a3221fdd76e06d29e6ea65daf5da98c064d387,
roundtrip-parsed by the AOSP unpack_bootimg (hv=4, our size, os
17.0.0/2026-12).

**Flash scope**: boot ONLY (fastboot flash boot_<slot>); init_boot,
vendor_boot, dtbo, the vendor partitions = all stay stock. The wlan
module = the stock vendor_boot copy (the KMI-compatible base = the
load test at first boot — the EXPERIMENTAL label governs).
