#!/usr/bin/env bash
# tools/integrate.sh — stage 2: root-solution integration (plan §5).
# TWO LANES (2026-12-25, post-first-boot):
#   KSU_CLASS=next (DEFAULT — the recipe of record): KernelSU-Next
#     v3.4.0-legacy-pixel5 @ 8869bd76, MANUAL HOOKS — the
#     community-verified class (7WayneLee/pixel5-kernelsu-next,
#     boot + ADB root PROVEN on this exact tree + firmware
#     UP1A.231105.001.B2; their integrate() decoded + replicated
#     line for line). Manual hooks = the MINIMAL-DELTA class: the
#     stock kernel ships "# CONFIG_KPROBES is not set", so zero
#     kprobe instrumentation rides. Patch 0002 removes KSU-Next's
#     runtime seccomp.h self-mutation — preserving the stock module
#     ABI the vermagic trick (vendor modules loading) depends on.
#   KSU_CLASS=v095 (documented fallback): KernelSU v0.9.5, the
#     kprobe lane — non-GKI ceiling, setup.sh -s v0.9.5. If this
#     lane ever fires, rebase its fragment onto the stockshape
#     first (ksu.fragment's ThinLTO/inline parks are pre-solve DEAD).
# Idempotent per stage; every applied piece is logged.
set -euo pipefail

DEVICE="${1:?usage: integrate.sh <device>}"
KSU_CLASS="${KSU_CLASS:-next}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HERE/work/$DEVICE"
KSU_VER="v0.9.5"   # PINNED — the v095 fallback lane's ceiling, never bump casually

cd "$WORK/src"

# ---------- the KSU-Next lane (recipe of record) ----------
KSU_NEXT_REPO="https://github.com/KernelSU-Next/KernelSU-Next.git"
KSU_NEXT_SHA="8869bd768d6650198810f2395c2762fabefc8557"   # their profile next_revision
KSU_NEXT_TAG="v3.4.0-legacy-pixel5"                        # their profile next_version_tag
NEXT="$WORK/src/KernelSU-Next"
NPATCH="$HERE/devices/$DEVICE/patches-next"

if [ "$KSU_CLASS" = next ]; then
  if [ -d "$NEXT" ] && [ "$(cat "$NEXT/.pinned-next" 2>/dev/null)" = "$KSU_NEXT_SHA" ]; then
    echo ">> KernelSU-Next $KSU_NEXT_TAG already integrated ✓"
  else
    echo ">> integrating KernelSU-Next $KSU_NEXT_TAG @ $KSU_NEXT_SHA"
    mkdir -p "$NEXT"
    git init --quiet "$NEXT"
    git -C "$NEXT" remote add origin "$KSU_NEXT_REPO" 2>/dev/null \
      || git -C "$NEXT" remote set-url origin "$KSU_NEXT_REPO"
    git -C "$NEXT" fetch --depth=1 origin "$KSU_NEXT_SHA"
    git -C "$NEXT" checkout --quiet --detach FETCH_HEAD
    echo "$KSU_NEXT_SHA" > "$NEXT/.pinned-next"
    # Their build.py: pin version metadata — the shallow clone must
    # NEVER trigger the Kbuild's own unshallow fetch (network-in-make).
    # Same replace, same count==1 sanity check, fail loud on drift.
    python3 - "$NEXT/kernel/Kbuild" <<'PYEOF'
import sys
path = sys.argv[1]
text = open(path).read()
old = "$(shell cd $(GIT_ROOT) && [ -f .git/shallow ] && $(LPATH) git fetch --unshallow 2>/dev/null || true)"
new = "# History fetch disabled: version is pinned by the build profile."
if new in text:
    print(">> Kbuild history-fetch already disabled ✓")
elif text.count(old) == 1:
    open(path, "w").write(text.replace(old, new))
    print(">> Kbuild history-fetch disabled (version pinned by recipe)")
else:
    sys.exit("!! unexpected KernelSU-Next Kbuild — the version hook drifted; review needed")
PYEOF
  fi

  # 0002 — applied to the KSU-Next repo (NOT the kernel): removes the
  # runtime seccomp.h self-mutation, preserving the stock module ABI.
  for p in "$NPATCH"/*next*.patch; do
    [ -e "$p" ] || continue
    if git -C "$NEXT" apply --check --reverse "$p" 2>/dev/null; then
      echo ">> $(basename "$p") already applied ✓"
    elif git -C "$NEXT" apply --check "$p" 2>/dev/null; then
      git -C "$NEXT" apply "$p"
      echo ">> next-repo patch applied: $(basename "$p")"
    else
      echo "!! $(basename "$p") fits neither a clean nor a patched KernelSU-Next —" >&2
      echo "!! drift detected. Remove $NEXT and re-run." >&2
      exit 1
    fi
  done

  # The wiring (their build.py lines 50-54, verbatim semantics):
  # drivers/kernelsu -> ../KernelSU-Next/kernel symlink + Makefile +
  # Kconfig hooks — all grep-guarded for idempotency.
  if [ -e drivers/kernelsu ] || [ -L drivers/kernelsu ]; then
    echo ">> drivers/kernelsu symlink present ✓"
  else
    ln -s ../KernelSU-Next/kernel drivers/kernelsu
    echo ">> drivers/kernelsu -> ../KernelSU-Next/kernel symlinked"
  fi
  # The wiring (their build.py lines 50-54 semantics + ONE kbuild fix
  # we must carry): `obj-$(CONFIG_KSU) += kernelsu/` degrades to `obj-`
  # at make-mrproper time (no .config → CONFIG_KSU empty), and
  # Makefile.clean:30 descends into empty-suffix (subdir-) entries —
  # the clean then hits KernelSU-Next/kernel/Kbuild, which is not
  # clean-compatible (paid for live, build-34 first launch). The
  # ifeq-guarded form preserves the exact build-time semantics
  # (obj-y += kernelsu/ when CONFIG_KSU=y) while staying invisible
  # to the clean descent. Self-healing: an old-form line migrates.
  if grep -q 'ifeq (\$(CONFIG_KSU),y)' drivers/Makefile \
     && grep -q 'obj-y += kernelsu/' drivers/Makefile; then
    echo ">> drivers/Makefile wired (ifeq-guarded) ✓"
  elif grep -q 'obj-\$(CONFIG_KSU) += kernelsu/' drivers/Makefile; then
    sed -i 's|obj-\$(CONFIG_KSU) += kernelsu/|ifeq (\$(CONFIG_KSU),y)\nobj-y += kernelsu/\nendif|' drivers/Makefile
    echo ">> drivers/Makefile rewired: old-form line → ifeq-guarded"
  else
    printf '\nifeq ($(CONFIG_KSU),y)\nobj-y += kernelsu/\nendif\n' >> drivers/Makefile
    echo ">> drivers/Makefile wired (ifeq (\$(CONFIG_KSU),y): obj-y += kernelsu/)"
  fi
  grep -q 'source "drivers/kernelsu/Kconfig"' drivers/Kconfig \
    || { printf '\nsource "drivers/kernelsu/Kconfig"\n' >> drivers/Kconfig
         echo ">> drivers/Kconfig wired (source drivers/kernelsu/Kconfig)"; }

  # The manual-hooks patch — applies to the KERNEL repo (flows through
  # the universal patch loop below; listed here for the lane's manifest).
  echo ">> manual-hooks patch expected in the kernel-repo loop: $NPATCH/0001-redfin-manual-hooks.patch"
fi

# ---------- the v095 fallback lane (documented, not default) ----------
if [ "$KSU_CLASS" = v095 ]; then
  if [ -d KernelSU ] && grep -q "$KSU_VER" KernelSU/.pinned 2>/dev/null; then
    echo ">> KernelSU $KSU_VER already integrated ✓"
  else
    echo ">> integrating KernelSU $KSU_VER (setup.sh)"
    curl -LSs "https://raw.githubusercontent.com/tiann/KernelSU/main/kernel/setup.sh" | bash -s "$KSU_VER"
    echo "$KSU_VER" > KernelSU/.pinned
  fi

  FRAG="$HERE/devices/$DEVICE/config/ksu.fragment"
  if [ -f "$FRAG" ]; then
    echo ">> ksu.fragment present (v095 kprobe lane — REBASE onto stockshape before use):"
    cat "$FRAG"
  else
    echo "!! missing $FRAG" >&2; exit 1
  fi
  if ! grep -q "path_umount" fs/namespace.c; then
    echo ">> NOTE: fs/namespace.c lacks path_umount — the Umount-module" >&2
    echo ">> feature needs the pre-5.9 backport (their doc documents the" >&2
    echo ">> recipe). Apply as a tracked patch in devices/$DEVICE/patches/." >&2
  fi
fi

# RECIPE-ONLY LAW (owner order 2026-12-23: "WE ONLY USE RECIPES,
# NOTHING BY-HAND"): every source-tree change ships as a tracked
# patch in devices/<device>/patches[-next]/ and is applied HERE, by
# this script. A hand-edit on a workdir is a bug — if the build
# needs it, it must exist as a patch first. Idempotent: applied
# patches are detected, drifted trees fail loudly.
# Kernel-repo patches: patches/ (class-neutral) + the next-lane
# manual-hooks patch (its hooks are CONFIG_KSU-gated in the source,
# so it is inert on KSU-less builds).
PATCHES="$HERE/devices/$DEVICE/patches"
# 0001 (manual hooks) + 0003 (the umount backport) target the KERNEL
# repo; 0002 targets the KernelSU-Next repo (applied in the next lane
# above). The umount backport = the KSU-Next Kbuild's own build-time
# sed payload, vendored as a tracked artifact so the link never depends
# on a mid-build source mutation (their flow ships SKIP_MRPROPER=1
# two-pass incrementals; ours = deterministic single-pass — the patch
# replaces the surprise).
for p in "$PATCHES"/*.patch "$NPATCH"/{000[1347],0011}-*.patch; do
  [ -e "$p" ] || continue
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

echo ">> integration staged ($KSU_CLASS lane). Build with build.sh $DEVICE"
