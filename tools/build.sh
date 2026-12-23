#!/usr/bin/env bash
# tools/build.sh — stage 3: build the kernel (Image + dtb) in the
# container, then record the .config hash (plan §5). GCC-first: the
# 4.19-era msm kernels were GCC-built; the AOSP prebuilt
# aarch64-linux-android-4.9 is the faithful toolchain (fetched by the
# Dockerfile, commit-pinned). Clang probe is a later refinement.
# Runs on quasar (slow vCPUs — overnight cadence is by design).
set -euo pipefail

DEVICE="${1:?usage: build.sh <device>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HERE/work/$DEVICE"
FRAG="$HERE/devices/$DEVICE/config/ksu.fragment"
DEFCONFIG="${2:-$(source "$HERE/devices/$DEVICE/source.pin" >/dev/null 2>&1; echo defconfig)}"

cd "$WORK/src"
[ -d KernelSU ] || { echo "!! run integrate.sh first" >&2; exit 1; }

# defconfig + our fragment (fragment wins — kprobe + CONFIG_KSU).
echo ">> defconfig: $DEFCONFIG + ksu.fragment"
ARCH=arm64 scripts/kconfig/merge_config.sh arch/arm64/configs/"$DEFCONFIG" "$FRAG" 2>/dev/null \
  || { echo "!! merge_config failed — check the defconfig name" >&2; exit 1; }
ARCH=arm64 make olddefconfig -s

# FAIL-FAST GATE: the fragment must have survived the merge. A silent
# drop of CONFIG_KSU builds a rootless "custom kernel" — worse than
# no build at all.
for sym in CONFIG_KSU CONFIG_KPROBES CONFIG_KPROBE_EVENTS; do
  grep -q "^$sym=y" .config \
    || { echo "!! $sym did not survive the config merge — aborting" >&2; exit 1; }
done
echo ">> config gate passed (KSU + kprobes present)"

echo ">> building (this is the long stage — quasar is slow by design)"
make -j"${JOBS:-$(nproc)}" \
  ARCH=arm64 \
  CROSS_COMPILE=aarch64-linux-android- \
  CROSS_COMPILE_ARM32=arm-linux-androideabi- \
  KCFLAGS="-w" 2>&1 | tail -5

[ -f arch/arm64/boot/Image ] || { echo "!! no Image produced" >&2; exit 1; }
sha256sum .config | tee "$WORK/config.sha256"
cp arch/arm64/boot/Image "$WORK/Image"
for dtb in arch/arm64/boot/dts/qcom/*.dtb; do
  [ -e "$dtb" ] && cp "$dtb" "$WORK/" 2>/dev/null || true
done
echo ">> Image + dtbs staged in work/$DEVICE/ (config hash above)"
