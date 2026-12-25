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
FRAG="${FRAGMENT:-$HERE/devices/$DEVICE/config/ksu.fragment}"
# bare fragment names live in the device config dir (same CWD lesson as
# BASE_CONFIG — merge_config resolves against the src tree)
[ -f "$FRAG" ] || FRAG="$HERE/devices/$DEVICE/config/$FRAG"
DEFCONFIG="${2:-$(source "$HERE/devices/$DEVICE/source.pin" >/dev/null 2>&1; echo "$DEFCONFIG")}"

cd "$WORK/src"
# The KSU-dir guard: mandatory for product builds, bypassed by the
# ALLOW_ROOTLESS test class (the virgin-tree discriminator build).
# 2026-12-25: class-aware — the next lane stages KernelSU-Next (not
# KernelSU); either marker satisfies the guard.
if [ -z "${ALLOW_ROOTLESS:-}" ]; then
  [ -d KernelSU ] || [ -d KernelSU-Next ] \
    || { echo "!! run integrate.sh first" >&2; exit 1; }
fi

# CLEAN-TREE GUARANTEE (paid for 2026-12-24, the build-5 4-minute
# "rebuild"): make reuses objects across toolchain swaps when the
# command lines read the same — a config flip + a killed build left a
# mixed clang-10/clang-12 tree. mrproper at build start = the pipeline
# is deterministic every run; 15 min for a clean build beats an
# unexplainable artifact.
make mrproper -s

# BASE CONFIG: stock-base.cfg (the device's OWN shipping config,
# devices/<device>/config/stock-base.cfg — extracted live via
# "adb shell zcat /proc/config.gz") when present, else the branch
# defconfig. The stock base = the minimal-delta principle taken to the
# logical end: the exact resolution the .278 stock kernel runs, minus
# whatever the .269 tree lacks (olddefconfig reconciles). The fragment
# rides on top (KSU + kprobe delta).
BASE="${BASE_CONFIG:-$HERE/devices/$DEVICE/config/stock-base.cfg}"
if [ -n "${BASE_CONFIG:-}" ]; then
  CFG_BASE="$BASE"
  # bare names live in the device config dir (merge_config resolves
  # against the src-tree CWD, not the repo root — paid for 2026-12-24,
  # build-23 first launch)
  [ -f "$CFG_BASE" ] || CFG_BASE="$HERE/devices/$DEVICE/config/$BASE"
  echo ">> config base: BASE_CONFIG=$BASE (forced)"
elif [ -f "$BASE" ]; then
  CFG_BASE="$BASE"
  echo ">> config base: stock-base.cfg (the device's shipping config)"
else
  CFG_BASE="arch/arm64/configs/$DEFCONFIG"
  echo ">> config base: $DEFCONFIG (no stock-base.cfg present)"
fi

# defconfig + our fragment (fragment wins — kprobe + CONFIG_KSU).
# FULL toolchain env on the merge line too: merge_config.sh runs its own
# internal make to resolve the merged text — if that resolution sees
# GNU ld, it writes "# CONFIG_LTO_CLANG is not set" into .config and every
# later olddefconfig FAITHFULLY PRESERVES the drop (paid for 2026-12-24,
# build-3 AND build-4 logs: "Value requested for CONFIG_LTO_CLANG not in
# final .config"). One env prefix everywhere, no exceptions.
# KSU lane (2026-12-25): next = the recipe of record (KernelSU-Next
# v3.4.0-legacy manual hooks — the community-verified class); v095 =
# the documented fallback. The class picks the config gate below and
# the pinned version overrides on the make line (KernelSU-Next's
# kernel/Kbuild reads them; the history-fetch disable in
# integrate.sh pairs with these — version metadata comes from the
# RECIPE, never from git history at build time).
KSU_CLASS="${KSU_CLASS:-next}"
KSU_NEXT_VERSION_OVERRIDE=33306
KSU_NEXT_VERSION_TAG_OVERRIDE="v3.4.0-legacy-pixel5"

echo ">> merging $FRAG over the base (merge-only; resolution follows with the LLVM=1 vars on the make command line)"
# 2026-12-24 ROOT FIX: this tree's OWN Makefile carries the LLVM toolchain
# block (CC=clang LD=ld.lld AR=llvm-ar ... gated on `ifneq ($(LLVM),)`;
# the else-branch = GNU ld-2.27 + the gcc wrapper). Makefile assignments
# BEAT environment variables — so a merge_config env prefix could never
# deliver lld to the kconfig probes: the internal make resolved every
# probe under GNU ld ("Value requested for CONFIG_LTO_CLANG not in
# final .config" ×3 builds) and olddefconfig then PRESERVED the drops.
# The stock .278 is an LLVM=1 lld-linked build; both hung kernels were
# else-branch GNU-ld links. THE TREE-NATIVE GATE IS THE FIX: -m merges
# the text, then OUR make invocation carries LLVM=1 as a COMMAND-LINE
# variable (command line beats Makefile assignments) so the probes
# AND the link AND the compile all see the same tools.
ARCH=arm64 LLVM=1 CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- \
  scripts/kconfig/merge_config.sh -m "$CFG_BASE" "$FRAG" \
  || { echo "!! merge_config failed — check the base/fragment names" >&2; exit 1; }

# resolve with the full LLVM toolchain visible to kconfig
ARCH=arm64 LLVM=1 CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- make olddefconfig -s
# ^ the toolchain vars MATTER here (paid for 2026-12-24): kconfig probes
# $(LD)/$(CC) to set LD_IS_LLD/CC_IS_CLANG and their dependents — without
# LD=ld.lld the resolver sees GNU ld and SILENTLY DROPS the whole LTO/
# CFI family ("Value requested for CONFIG_LTO_CLANG not in final
# .config"), building a wrong-shape kernel with a clear log line nobody
# reads. The config step and the build step must see the same tools.

# FAIL-FAST GATE: the fragment must have survived the merge. A silent
# drop of CONFIG_KSU builds a rootless "custom kernel" — worse than
# no build at all. ALLOW_ROOTLESS=1 unlocks the bisect rung (a
# deliberately KSU-less build to split "KSU vs everything else" —
# the 2026-12-24 hang-ladder rung; never ship an ALLOW_ROOTLESS build).
if [ -n "${ALLOW_ROOTLESS:-}" ]; then
  echo ">> ALLOW_ROOTLESS=1 — the KSU gate is SKIPPED for this test rung"
else
  if [ "$KSU_CLASS" = next ]; then
    # The manual-hook class: KSU built-in + manual hooks (kprobes stay
    # OFF exactly as stock ships them — the minimal-delta lane).
    for sym in CONFIG_KSU CONFIG_KSU_MANUAL_HOOK; do
      grep -q "^$sym=y" .config \
        || { echo "!! $sym did not survive the config merge — aborting" >&2; exit 1; }
    done
  else
    # The v095 kprobe lane's gate (original).
    for sym in CONFIG_KSU CONFIG_KPROBES CONFIG_KPROBE_EVENTS; do
      grep -q "^$sym=y" .config \
        || { echo "!! $sym did not survive the config merge — aborting" >&2; exit 1; }
    done
  fi
  echo ">> config gate passed ($KSU_CLASS lane: KSU present)"
fi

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
  LLVM=1 \
  CROSS_COMPILE=aarch64-linux-gnu- \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  CC="clang --target=aarch64-linux-gnu-" \
  HOSTCC="clang" \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  KCFLAGS="-w" \
  KSU_VERSION_OVERRIDE="$KSU_NEXT_VERSION_OVERRIDE" \
  KSU_VERSION_TAG_OVERRIDE="$KSU_NEXT_VERSION_TAG_OVERRIDE" \
  Image \
  || { echo "!! make failed" >&2; exit 1; }

[ -f arch/arm64/boot/Image ] || { echo "!! no Image produced" >&2; exit 1; }
sha256sum .config | tee "$WORK/config.sha256"
cp arch/arm64/boot/Image "$WORK/Image"
for dtb in arch/arm64/boot/dts/qcom/*.dtb; do
  [ -e "$dtb" ] && cp "$dtb" "$WORK/" 2>/dev/null || true
done
echo ">> Image + dtbs staged in work/$DEVICE/ (config hash above)"
