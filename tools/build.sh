#!/usr/bin/env bash
# tools/build.sh — stage 3: build the kernel (Image + dtb) in the
# container, then record the .config hash (plan §5). CLANG-first: the
# public GCC-4.9 prebuilts lost their gcc driver to the clang-era prune
# (see tools/container/Dockerfile), so we build with our kernel's own
# era snapshot, clang-r377782c, with the GCC-4.9 prebuilts supplying
# binutils — the exact shape Google built this kernel with.
# Runs on the build host (modest vCPUs — overnight cadence is by design).
set -euo pipefail

DEVICE="${1:?usage: build.sh <device>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HERE/work/$DEVICE"
FRAG="$HERE/devices/$DEVICE/config/ksu.fragment"
DEFCONFIG="${2:-$(source "$HERE/devices/$DEVICE/source.pin" >/dev/null 2>&1; echo "$DEFCONFIG")}"

cd "$WORK/src"
[ -d KernelSU ] || { echo "!! run integrate.sh first" >&2; exit 1; }

# defconfig + our fragment (fragment wins — kprobe + CONFIG_KSU).
# FULL toolchain env on the merge line too: merge_config.sh runs its own
# internal make to resolve the merged text — if that resolution sees
# GNU ld, it writes "# CONFIG_LTO_CLANG is not set" into .config and every
# later olddefconfig FAITHFULLY PRESERVES the drop (paid for 2026-12-24,
# build-3 AND build-4 logs: "Value requested for CONFIG_LTO_CLANG not in
# final .config"). One env prefix everywhere, no exceptions.
echo ">> defconfig: $DEFCONFIG + ksu.fragment"
ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy STRIP=llvm-strip \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  scripts/kconfig/merge_config.sh arch/arm64/configs/"$DEFCONFIG" "$FRAG" \
  || { echo "!! merge_config failed — check the defconfig name" >&2; exit 1; }
ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy STRIP=llvm-strip \
  CLANG_TRIPLE=aarch64-linux-gnu- make olddefconfig -s
# ^ the toolchain vars MATTER here (paid for 2026-12-24): kconfig probes
# $(LD)/$(CC) to set LD_IS_LLD/CC_IS_CLANG and their dependents — without
# LD=ld.lld the resolver sees GNU ld and SILENTLY DROPS the whole LTO/
# CFI family ("Value requested for CONFIG_LTO_CLANG not in final
# .config"), building a wrong-shape kernel with a clear log line nobody
# reads. The config step and the build step must see the same tools.

# FAIL-FAST GATE: the fragment must have survived the merge. A silent
# drop of CONFIG_KSU builds a rootless "custom kernel" — worse than
# no build at all.
for sym in CONFIG_KSU CONFIG_KPROBES CONFIG_KPROBE_EVENTS; do
  grep -q "^$sym=y" .config \
    || { echo "!! $sym did not survive the config merge — aborting" >&2; exit 1; }
done
echo ">> config gate passed (KSU + kprobes present)"

echo ">> building (this is the long stage — the build host is modest by design)"
# Target = Image ONLY (vmlinux link + objcopy). The default `make` target
# also sweeps modules + dtbs: vendor modules stay stock on the device
# (same source pin ⇒ same exported symbols; we ship no modules in v0.1.0 —
# the CONFIG_INPUT_VD6281 park rationale). Flash attempt #2 (the .269
# re-pin) swaps ONLY the kernel section of the stock boot.img — one
# variable at a time, the stock DTBO stays. The MATCHED dtbo (buildable
# now: qcom-base is present in the android13-qpr3 tree) is the follow-up
# stage if the kernel-only flash fails — it becomes a tracked recipe
# (mkdtboimg compose) when it fires.
# LINKER = lld (the 2026-12-24 toolchain re-pin: the stock .278 kernel
# is LLD-12-linked — CONFIG_LD_IS_LLD=y + CONFIG_RELR=y in its shipping
# config — and the branch's own build.config pins r416183b/LLVM=1.
# The explicit tool vars = the LLVM=1 equivalent for raw 4.19 make;
# CROSS_COMPILE stays for GAS (-fno-integrated-as) from the 4.9 binutils,
# matching Google's own build (prebuilts/gas).
make -j"${JOBS:-$(nproc)}" \
  HOSTCFLAGS="-fcommon" HOSTLDFLAGS="-fcommon" \
  ARCH=arm64 \
  CC=clang \
  LD=ld.lld \
  AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy STRIP=llvm-strip \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-android- \
  CROSS_COMPILE_ARM32=arm-linux-androideabi- \
  KCFLAGS="-w" \
  Image

[ -f arch/arm64/boot/Image ] || { echo "!! no Image produced" >&2; exit 1; }
sha256sum .config | tee "$WORK/config.sha256"
cp arch/arm64/boot/Image "$WORK/Image"
for dtb in arch/arm64/boot/dts/qcom/*.dtb; do
  [ -e "$dtb" ] && cp "$dtb" "$WORK/" 2>/dev/null || true
done
echo ">> Image + dtbs staged in work/$DEVICE/ (config hash above)"
