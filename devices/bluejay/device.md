# bluejay (Pixel 6a) — device #3 — the A16/6.1 GKI class

Device #3, owner-ordered 2026-12-27 ("THEN I WANT TO BEGIN BUILDING
KERNELS FOR THE MOST POPULAR"). The plan of record:
`docs/KERNEL-PLAN-2026-12-27-bluejay.md` in the admin planning repo.

## The verified facts

- Pixel 6a = "bluejay", GS101 Tensor (shared with raven/oriole),
  launched 2022-07 with Android 12 + a 5.10 kernel.
- **THE CURRENT GENERATION = Android 16 + a 6.1 kernel** (verified
  live 2026-12-27: the branch family `android-gs-bluejay-6.1-android16`
  exists on kernel/devices/google/bluejay; the plan doc's 5.10-era
  assumption = CORRECTED — 5.10 was the launch spec, 6.1 is what
  updated devices run today).
- **THE SOURCE CLASS = GKI/Bazel (a NEW class for this pipeline):**
  - NOT a single kernel repo. The workspace = a MANIFEST (82 projects:
    `kernel/common` @ the branch + `private/google-modules/*` + the
    device-config repo) assembled by the `repo` tool.
  - The device repo = a thin config layer: `bluejay_defconfig`
    (module-heavy — the GKI world), `build_bluejay.sh` (Google's own
    build entry: `tools/bazel run --config=stamp --config=bluejay
    //private/devices/google/bluejay:gs101_bluejay_dist`), the dts/,
    the dtbo list (10 dtbos), the vendor_ramdisk module list, the
    insmod configs, the vendor_dlkm blocklist.
  - The old fetch.sh/clang/msm recipe does NOT apply; the build =
    kleaf/Bazel.
- **The PANTHER BRIDGE (verified):** `android-gs-pantah-6.1-android16`
  exists on kernel/devices/google/gs201 — the SAME class, one SoC
  apart (GS101 -> GS201). Every bluejay step transfers to the Pixel 7
  lane.

## The recipe state

- PINNED: `devices/bluejay/source.pin` (manifest commit 3ca355a6...,
  device-repo tip eaeadd8b...).
- FETCH: `tools/fetch-gs.sh bluejay` (repo init + sync, detached on
  the build host).
- BUILD (stock-shape rung): Google's own `build_bluejay.sh` at the
  workspace root.
- The KSU integration + the fleet-uniform animation vehicle = the
  AFTER-stock-boot rungs (the 6.1/GKI port: the path_umount backport
  DROPS — 6.1 has it natively; the KSU-Next manual-hooks class + the
  engine contract 33306-5 unchanged).

## The boot-image class (to verify at the first compose)

The A16-era Pixel = the boot image v4/v5 + vendor_boot class (GKI
devices boot via vendor_boot with the ramdisk modules). Our compose
tool is v3-only — the extraction + header read is the FIRST compose
step; a v4/v5 header = the tool extension rung.

## The build recipe (live-proven 2026-12-27, the internal-API decode)

Google's default device build = the MIXED build: prebuilt GKI
artifacts pulled from `androidbuildinternal.googleapis.com` —
**INTERNAL-ONLY** (three walls hit live: fips140.ko build 11690398,
Image.lz4 build 13202960, both 404 publicly; ci.android.com does
not carry these gs-pinned builds either). THE DECODE:

1. `--download_prebuilt_gki_fips140=false` — drops the fips140.ko
   prebuilt (the `disable_download_fips140` select branch exists for
   exactly this; the non-FIPS build = the community standard).
2. `--config=use_source_tree_aosp` — THE KEY: flips
   `use_prebuilt_gki` to false; the `_download_or_build` selects
   route to the LOCAL kernel build from the synced `aosp/` (kernel/
   common) source tree. No downloads at all.

**THE STOCK-SHAPE BUILD COMMAND (build-3):**
```
bash build_bluejay.sh --config=use_source_tree_aosp \
  --download_prebuilt_gki_fips140=false
```
Analysis passes; the kernel config (bluejay;gs101;lto=default)
creates; `@//aosp:kernel_aarch64` compiles locally. Expect the
hours class on the 4-vCPU box (kleaf/bazel, ~16G swap present).

The `stamp` config stays (the version stamping); the mixed-build
prebuilt path = documented above for provenance, never used by us.

## BUILD-1: COMPLETE (2026-12-28) — see BUILD-LOG.md

The stock-shape dist landed (boot.img v4-header 53.5 MB, Image/dtb/
dtbo/initramfs/vendor_dlkm, 317 modules). Kernel = **6.1.124**
(`android14-11` KMI, clang 17.0.2 hermetic). THE BUILD COMMAND:
`build_bluejay.sh --config=use_source_tree_aosp
--download_prebuilt_gki_fips140=false` — the local-source mode
(the mixed-build prebuilts = internal-only; decoded, never used).
Next: the phone-free factory verification, the AVB-footer
packaging, a device in hand, then the KSU port.

## BUILD-10: THE KSU FLEET KERNEL — COMPLETE (2026-12-28, see BUILD-LOG.md)

The full port shipped in-session (builds 2-10): KernelSU-Next
v3.4.0-legacy @ 8af3d4f (kernel/ + uapi/ → aosp/drivers/kernelsu;
KPROBES+KALLSYMS in the GKI base = the drop-in class, NO manual
hooks) + the fleet-uniform animation vehicle (the 6.1 do_sys_openat2
hook + the /data/rma plaintext redirect). The receipts: version
override **33306** + tag **v26.12.28-pixel6a** in-binary;
System.map carries `ksu_handle_bootanim_open` + `ksu_dup_sepolicy`.
Patches 0001-0005 tracked. The upstream sepolicy link bug (the
5.10-6.9 macro file-locality bug) decoded + fixed. The kleaf env
lesson: the fleet pins ride IN-SOURCE in the Kbuild (--action_env
never reaches the kernel make).

THE FLASH GATE (the two owner items): (1) the current bluejay
factory build ID (the JS walls blocked every programmatic route —
the owner's 30-second browser lookup) → the tgz → the stock
boot.img → the AVB footer splice (our dist footer = unsigned;
the redfin law); (2) a Pixel 6a in hand. Then: splice → release
packaging (`rootmyandroid-bluejay-v26.12.28` class) → flash day →
the manager pairing proof ((33306-5)) → the animation vehicle
live proof.

## THE A17 RECIPE (as-built 2026-12-31 — BUILD-1 + BUILD-2 GREEN, the v26.12.31 release)

**THE CLASS SHIFT**: the current bluejay firmware = Android 17
(CP4A.261205.008.B2) riding the 6.18 GKI — `gs-android17-6.18-gs101`
is the branch (the device-named bluejay branches ended at A16). The A17
manifest = 58 projects, NO per-device config repo — the device config
lives in `private/google-modules/soc/gs` (the slider build) + the
device.bazelrc `raviole` aliases. **The source pin**: manifest @
a3095c6d (RECORD MODE pinned at first sync — fetch-gs.sh supports the
empty-pin record flow now).

**THE BUILD STRUCTURE (decoded live)**: `bash build_slider.sh` →
`tools/bazel run --config=raviole --config=fast
//private/google-modules/soc/gs:slider_dist`. The slider kernel_build =
MODULES-ONLY (make_goals=["modules"]) on `base_kernel =
//common:kernel_aarch64` — **the 6.18 GKI base builds FROM SOURCE
natively (NO prebuilt flip exists in the A17 kleaf — the A16
use_prebuilt_gki trap and the panther prebuilt-artifacts trap are BOTH
absent here)**. The dist lands at `out/slider/dist/`; the boot kernel
= the BASE's Image.lz4. The slider modules (336) build against it.

**THE KSU RECIPE (a17-ksu-drop.sh — the panther class translated to
kleaf)**: because the boot Image = the BASE's output, KSU must land in
`common/` (the base tree), not the device layer:
1. `cp -a KernelSU-Next/{kernel,uapi}` → `common/drivers/kernelsu/`
   (the uapi headers are build inputs — the A16 lesson);
2. the fleet pins IN-SOURCE in the dropped Kbuild (the bazel sandbox
   strips .git — the fallback would report 1/v0.0.1): version 33306 +
   tag v26.12.31-pixel6a, with a filter-out scrub of the fallback -D
   pair;
3. `source "drivers/kernelsu/Kconfig"` before endmenu +
   `obj-$(CONFIG_KSU) += kernelsu/` in common/drivers/;
4. `CONFIG_KSU=y` in `common/arch/arm64/configs/rma-ksu.fragment` +
   **`pre_defconfig_fragments = [...]` on the kernel_aarch64 target in
   common/BUILD.bazel** — THE ATTR LAW: `defconfig_fragments` on
   `common_kernel()` = an instant analysis error ("did you mean
   pre_defconfig_fragments?"); the A17 kleaf renamed the base's
   fragment attr.
5. KernelSU-Next v3.4.2 @ 4c706b59 (the panther pin; KPROBES+KALLSYMS
   are on in the GKI base) — **it compiles on 6.18 CLEAN: no
   strict-flags ladder, no sepolicy link bug** (the A16 6.1 needed
   0005-class fixes; v3.4.2 does not).

**THE COMPOSE (a17-compose.py)**: the factory zip = the NESTED
`image-bluejay-*.zip` inside the outer factory zip (extract the inner
first); boot.img = 64 MiB, header v4, kernel-only (os fields None on
the factory image); android-info "require version-bootloader=
bluejay-17.0-16466738" = the A17 proof. The redfin partition-footer
law transfers 1:1: THEIR header (kernel_size @ offset 8 patched) + our
Image.lz4 @ page 2 + pad to 64 MiB − 64 + THEIR AVB footer
byte-identical. Roundtrip-parse to verify.

**THE RECEIPTS (all artifact-verified)**: BUILD-1 virgin green (Image
sha fa7e1f8c…); BUILD-2 KSU green — Image.lz4 21,260,721 B sha
c48e1f1d…; the vmlinux raw-grep (QUASAR HAS NO BINUTILS — grep the
bytes, never nm/strings): KernelSU = 430 hits,
ksu_handle_execveat = 8; 336 modules; the composed
boot-bluejay-v26.12.31.img 67,108,864 B sha b8373041…; RELEASED as
rootmyandroid-bluejay-v26.12.31 (EXPERIMENTAL — the second one).

**THE DISK BUDGET LAW (the 100% crisis, paid live)**: the A17 lane
needs ~50G (sync 30G + out/ 16G + headroom) — the box at 87% could not
carry it; the pre-sync reclaim (the completed lanes' trees) is
MANDATORY. Mid-build at 0 bytes: the SAFE emergency reclaim =
`.repo` (6.8G — bazel never reads it; re-creatable from the pin) +
the panther firmware zip (re-downloadable) + the transient backup
stage. The build SURVIVED the 100% window.
