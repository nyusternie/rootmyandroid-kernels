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
