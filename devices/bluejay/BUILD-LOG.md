# BUILD-LOG — bluejay (Pixel 6a)

## 2026-12-27/28 — build-1: THE FIRST GKI-CLASS KERNEL — COMPLETE

The source-to-dist arc, one session (the fastest bring-up the pipeline
has had; redfin = weeks, crosshatch = days, bluejay = hours).

### The sync (the shallow law)

- repo sync (82 projects, manifest 3ca355a6... pinned + verified,
  device repo eaeadd8b... verified) — the FULL-HISTORY sync = 40G+
  and filled the quasar disk TWICE (0 bytes free, ENOSPC, the fetch
  retry-thrash class). THE FIX = `repo init --depth=1` (fetch-gs.sh
  carries it now): the workspace lands at **10G** — 1/4 the size.
  THE DISK LAW: check `df -h` before every big sync/build on quasar.

### The three internal-API walls (decoded, live)

Google's default device build = the MIXED build: prebuilt GKI
artifacts from `androidbuildinternal.googleapis.com` — INTERNAL-ONLY.

1. `gki_prebuilt_fips140` (fips140.ko, build 11690398) → 404.
   FIX: `--download_prebuilt_gki_fips140=false` (the disable select
   branch exists; the non-FIPS build = the community standard).
2. `gki_prebuilts_Image.lz4` (the prebuilt GKI kernel image, build
   13202960, pinned in private/devices/google/common/device.bazelrc
   KLEAF_DOWNLOAD_BUILD_NUMBER_MAP) → 404. ci.android.com does NOT
   carry these gs-pinned builds either (probed: 404).
   FIX (THE KEY): `--config=use_source_tree_aosp` — flips
   `use_prebuilt_gki=false`; the `_download_or_build` selects route
   to the LOCAL kernel build from the synced `aosp/` (kernel/common)
   source tree. NOTHING downloads; we build the whole kernel from
   the pinned public sources = the recipe law, satisfied by design.

### THE STOCK-SHAPE BUILD COMMAND (build-3, live-proven)

```
bash build_bluejay.sh --config=use_source_tree_aosp \
  --download_prebuilt_gki_fips140=false
```

**BUILD COMPLETED SUCCESSFULLY — 680/680 bazel actions** (the
whole kernel make runs inside kleaf's sandboxed actions; wall time
≈ 6h on the 4-vCPU/5.8G box with the 16G swap — but see the log
progression: the kernel action itself ≈ 30-40 min class).

### THE DIST (out/bluejay/dist/, complete)

- `boot.img` 53,477,376 B — **header v4** (the new class; our
  mkbootimg-v3 = v3-only, but NO COMPOSE IS NEEDED: the kleaf dist
  assembles the complete boot image itself)
- `Image` 35,359,232 B / `Image.gz` 14,018,071 / `Image.lz4`
  16,515,612
- `dtb.img` 535,798 + `dtbo.img` 949,810 + all 10 bluejay dtbos
- `initramfs.img` 6,435,373 + `vendor_dlkm.img` 54,804,480
- **317 device modules** (.ko) + abi_gki_aarch64_pixel +
  gki_aarch64_protected_modules

### THE KERNEL IDENTITY (in-binary receipts)

```
Linux version 6.1.124-android14-11-ga4662a84a15f
(build-user@build-host) (Android (10087095, +pgo, +bolt, +lto,
-mlgo, based on r487747c) clang version 17.0.2 ..., LLD 17.0.2)
#1 SMP PREEMPT ...
```

- **6.1.124** — the generation confirmed. The `android14-11` KMI
  name = the GKI KMI stability (the KMI name stays fixed across OS
  updates for GKI2 devices — the A16-era device runs the
  android14-6.1 KMI; expected, not a version mismatch).
- **clang 17.0.2** (r487747c-class, +pgo +bolt +lto) — fetched
  hermetically by kleaf (only the kernel-image prebuilts were
  internal; the toolchain never was).

### The rungs from here

1. **Phone-free verification** — compare against the current bluejay
   factory image (the banner + the source-commit family match).
2. **The flash-path packaging** — the AVB footer with Google's
   public key (the redfin partition-boot footer law; the v4-header
   boot.img = complete already, the footer injection = the rung).
3. **A Pixel 6a in hand** — none in the fleet; the flash + boot
   proof needs one.
4. **The KSU-Next port** to the 6.1 tree (the manual-hooks class;
   the path_umount backport DROPS — 6.1 has it natively; the
   seccomp/reboot transport = verify against the A16 policy).
5. **The animation vehicle port** — the /data/rma plaintext slot +
   the open-hook redirect on the 6.1 do_sys_open (the fleet-uniform
   law; the module script transfers verbatim).

### The panther bridge (standing)

`build_pantah.sh` sits beside `build_bluejay.sh` in the same
workspace — the Pixel 7 lane = this recipe with `--config=pantah`.
Every decode above transfers.

## 2026-12-28 — builds 2-10: THE KSU + FLEET-VEHICLE KERNEL — COMPLETE

The port arc, every rung live-paid (the full ladder; ~10 min per
rung — the kernel make = one kleaf action, silent, errors only).

### The integration class: NO manual hooks needed

The GKI base (gki_defconfig:94/44) carries CONFIG_KPROBES=y +
CONFIG_KALLSYMS_ALL=y — the KSU-Next DEFAULT kprobe mode IS the
integration. The crosshatch 0001-class manual-hook set, the 4.9
shims, the path_umount backport, the seccomp bypass: ALL NOT NEEDED.

### The source drop

KernelSU-Next **v3.4.0-legacy @ 8af3d4fec33be32fa5d3f8dae4f380fac45bf2cd**
(`git fetch --depth=1 origin tag v3.4.0-legacy`) → copy kernel/ AND
uapi/ (the uapi headers are kernel-build inputs; missing them =
`'uapi/app_profile.h' file not found`) → aosp/drivers/kernelsu/.
Wire: drivers/{Kconfig (source line BEFORE endmenu),Makefile
(obj-$(CONFIG_KSU))} + ksu.fragment (CONFIG_KSU=y) + the BUILD.bazel
defconfig_fragments.

### The error ladder (each = a strict-flags rung vs the legacy source)

1. `uapi/app_profile.h not found` → the uapi/ drop (build-4).
2. `-Wimplicit-fallthrough` in policy/allowlist.c → the `fallthrough;`
   attribute (build-5).
3. implicit decls: ksu_dup/destroy_sepolicy → sepolicy.h prototypes
   (build-6).
4. `-Wformat` in supercall.c (216/222/230) → %p / %llx (build-7).
5. **THE UPSTREAM LINK BUG (build-8/9, decoded)**: rules.c defines
   SELINUX_POLICY_INSTEAD_SELINUX_SS at >=5.10 for ITS OWN translation
   unit + calls ksu_dup/destroy_sepolicy; sepolicy.c compiled its
   defining half OUT (the macro = file-local) → undefined symbols at
   link on every 5.10-6.9 kernel. THE FIX: the macro mirror in
   sepolicy.c (0005) — then the kernel LINKED.
6. **THE KLEAF ENV LESSON (decoded)**: bazel `--action_env` does NOT
   reach the kernel make (the kleaf sandbox scrubs it — the log shows
   "version fallback: 1 / tag: v0.0.1" despite the flags). THE FLEET
   PINS RIDE IN-SOURCE in the Kbuild: KSU_VERSION_OVERRIDE := 33306 +
   KSU_VERSION_TAG_OVERRIDE := v26.12.28-pixel6a.

### THE BUILD-10 RECEIPTS (COMPLETE, zero errors)

- `-- KernelSU-Next version override: 33306` + `tag: v26.12.28-pixel6a`
- Banner: `6.1.124-android14-11-ga4662a84a15f-dirty` (the -dirty =
  the source-drop class, cosmetic; the redfin/crosshatch shipped the
  same and the vendor modules loaded).
- **System.map: `T ksu_handle_bootanim_open` + `T ksu_dup_sepolicy`**
  — the root machinery AND the fleet-uniform animation vehicle both
  linked in. dist/boot.img 53,477,376 B + Image 35,559,936 B.
- The build: `build_bluejay.sh --config=use_source_tree_aosp
  --download_prebuilt_gki_fips140=false` (NO env flags — in-source now).

### The animation asset

bootanimation-new-bluejay.zip 26,899,468 B (1080×2400@60, the
new-modern-robot rev-3 motion) — generated + staged in the working
dir (media boot-anim/); the generator's bluejay line pushed to
tools/bootanim-gen-newrobot.py.

### Open (the phone-gated set)

- The AVB splice: our dist boot.img carries an UNSIGNED footer (algo
  0, pk 0 B — decoded live); the flash path needs the factory-footer
  splice (the redfin law). THE FACTORY BLUEJAY BOOT = the blocker:
  the factory-images page + the bulletin = JS walls, ci.android.com
  404, the Wayback offline, archive.today challenge-walled — the
  OWNER's 30-second browser lookup (the current bluejay factory build
  ID) unblocks the download → the splice.
- The flash/boot proof: a Pixel 6a in hand (none in the fleet).
- The KSU manager pairing test (the (33306-5) contract) = at flash day.

## 2026-12-31 — THE A17/6.18 ERA: BUILD-1 + BUILD-2 GREEN, the v26.12.31 EXPERIMENTAL RELEASE

The A16/6.1 builds above are SUPERSEDED for the current firmware (the
class shift — see source.pin + device.md's A17 recipe section).

| # | Build | Result |
|---|-------|--------|
| A17-1 | virgin `bash build_slider.sh` (the gs-android17-6.18-gs101 sync, manifest a3095c6d) | **GREEN** — the base trim action ~15 min, 336 modules, dist at out/slider/dist, Image sha fa7e1f8c… |
| A17-2 | + the KSU drop into common/ + the fragment attr | **FAILED at analysis**: `common_kernel() got unexpected keyword argument: defconfig_fragments (did you mean 'pre_defconfig_fragments'?)` |
| A17-3 | the attr fixed → `pre_defconfig_fragments` | **GREEN** — the build action reads "(rma-ksu.fragment;trim)"; the base+KSU compiled; KSU rides clean on 6.18 (no ladder) |

- The disk crisis: the sync+build hit 100%/0 bytes MID-BUILD-2; the
  emergency reclaim (.repo 6.8G + the panther zip + the backup stage)
  landed in time — the build survived (see device.md's disk-budget law).
- The verify chain (raw-grep, no binutils on quasar): vmlinux
  KernelSU = 430, ksu_handle_execveat = 8; Image.lz4 21,260,721 B sha
  c48e1f1d…; 336 modules.
- The compose: boot-bluejay-v26.12.31.img 67,108,864 B sha b8373041…
  (the factory nested-zip boot.img + our kernel + their AVB footer).
- **RELEASED**: rootmyandroid-bluejay-v26.12.31 — EXPERIMENTAL (the
  second one; panther was first). The label comes off at the first
  on-device verification.
- The /kernels card: handed off to the web lane (the admin repo
  HANDOFF-2026-12-31-web-bluejay-card.md — the ready-to-paste row).
