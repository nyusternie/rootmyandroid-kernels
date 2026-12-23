#!/usr/bin/env bash
# tools/integrate.sh — stage 2: KernelSU v0.9.5 integration (plan §5).
# Non-GKI procedure, verified against KernelSU's own integration guide
# (kernelsu.org/guide/how-to-integrate-for-non-gki.html, fetched
# 2026-12-23):
#   - setup.sh with -s v0.9.5 (v1.0+ DROPPED non-GKI — never newer)
#   - kprobe method: CONFIG_KPROBES=y CONFIG_HAVE_KPROBES=y
#     CONFIG_KPROBE_EVENTS=y (fallback CONFIG_MODULES=y)
#   - CONFIG_KSU=y in the defconfig (manual method fallback if kprobe
#     proves broken on this kernel — their doc's own diagnostic)
#   - pre-5.9 kernels: path_umount backport into fs/namespace.c
#     (4.19 needs it for the Umount-module feature)
# Idempotent per stage; every applied piece is logged.
set -euo pipefail

DEVICE="${1:?usage: integrate.sh <device>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HERE/work/$DEVICE"
KSU_VER="v0.9.5"   # PINNED — non-GKI ceiling, never bump casually

cd "$WORK/src"

if [ -d KernelSU ] && grep -q "$KSU_VER" KernelSU/.pinned 2>/dev/null; then
  echo ">> KernelSU $KSU_VER already integrated ✓"
else
  echo ">> integrating KernelSU $KSU_VER (setup.sh)"
  curl -LSs "https://raw.githubusercontent.com/tiann/KernelSU/main/kernel/setup.sh" | bash -s "$KSU_VER"
  echo "$KSU_VER" > KernelSU/.pinned
fi

# kprobe configs — appended to the device's defconfig fragment, which
# build.sh merges. The fragment is the recipe; the source tree stays
# pristine (fetch.sh re-runs clean).
FRAG="$HERE/devices/$DEVICE/config/ksu.fragment"
if [ -f "$FRAG" ]; then
  echo ">> ksu.fragment present (kprobe + CONFIG_KSU=y):"
  cat "$FRAG"
else
  echo "!! missing $FRAG" >&2; exit 1
fi

# path_umount backport check (pre-5.9 kernels only — 4.19 needs it).
if ! grep -q "path_umount" fs/namespace.c; then
  echo ">> NOTE: fs/namespace.c lacks path_umount — the Umount-module" >&2
  echo ">> feature needs the pre-5.9 backport (their doc documents the" >&2
  echo ">> recipe). Apply as a tracked patch in devices/$DEVICE/patches/." >&2
fi
# RECIPE-ONLY LAW (owner order 2026-12-23: "WE ONLY USE RECIPES,
# NOTHING BY-HAND"): every source-tree change ships as a tracked
# patch in devices/<device>/patches/ and is applied HERE, by this
# script. A hand-edit on a workdir is a bug — if the build needs it,
# it must exist as a patch first. Idempotent: applied patches are
# detected, drifted trees fail loudly.
PATCHES="$HERE/devices/$DEVICE/patches"
if compgen -G "$PATCHES/*.patch" >/dev/null; then
  for p in "$PATCHES"/*.patch; do
    if git apply --check "$p" 2>/dev/null; then
      git apply "$p"
      echo ">> recipe patch applied: $(basename "$p")"
    elif git apply --check --reverse "$p" 2>/dev/null; then
      echo ">> recipe patch already applied: $(basename "$p") ✓"
    else
      echo "!! $(basename "$p") fits neither a clean nor a patched tree —" >&2
      echo "!! the workdir drifted from the recipe. Refetch (fetch.sh) + rerun." >&2
      exit 1
    fi
  done
fi

echo ">> integration staged. Build with build.sh $DEVICE"
