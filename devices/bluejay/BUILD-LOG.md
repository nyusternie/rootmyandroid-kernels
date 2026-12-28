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
