# tools/container/Dockerfile — the RMA kernel build container (plan §5).
# Ubuntu 24.04 + the KERNEL-BRANCH-PINNED toolchain (the minimal-
# explainable-delta principle: build the branch the way ITS OWN
# build.config builds it).
# TOOLCHAIN RE-PIN 2026-12-24 (flash attempts #1/#2 both hung — the
# stock-kernel ground truth says why): the shipping .278 banner reads
# "Android (7284624, based on r416183b) clang version 12.0.5 + LLD
# 12.0.5" and its config carries CONFIG_LD_IS_LLD=y + CONFIG_RELR=y
# (an LLD-only relocation feature) — AND the android13-qpr3 branch's
# own build.config.common pins CLANG_PREBUILT_BIN=clang-r416183b. The
# android11-era r377782c + GNU-ld-2.27 pairing was the qpr1-era pin
# carried over to a tree Google linked with clang-12 + lld; both hung
# kernels were GNU-ld-2.27-linked. The new pin (public source: the
# prebuilts repo's llvm-r416183 branch, dir clang-r416183 — the r416183
# release family; the stock banner's r416183b = the respin of it):
#   clang-r416183 @ llvm-r416183 branch (clang 12.0.5 + LLD 12.0.5)
# The GCC-4.9 prebuilts stay for GAS/binutils (Google's own build keeps
# prebuilts/gas for the assembler — -fno-integrated-as paths).
# The pins of record (verified 2026-12-23/24; tools/container/toolchain.pin):
#   aarch64-linux-android-4.9 @ android11-d1-release = 043dc0ad16a73e0e1973132d00fa6265ab4fa6ba
#   arm-linux-androideabi-4.9 @ android11-d1-release = 5ac02a0ba9f39591758bab4516dd0725747af0c3
#   clang-r416183 @ llvm-r416183 (sparse checkout — the branch carries
#   many snapshots; we pull exactly one)
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential bc bison flex libssl-dev libelf-dev \
      python3 python-is-python3 perl cpio kmod rsync xz-utils lz4 \
      git curl ca-certificates ccache file \
    && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /opt/tc \
    && git clone --depth 1 --single-branch --branch android11-d1-release https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9 /opt/tc/aarch64-linux-android-4.9 \
    && git clone --depth 1 --single-branch --branch android11-d1-release https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9 /opt/tc/arm-linux-androideabi-4.9
RUN git clone --depth 1 --single-branch --branch llvm-r416183 --filter=blob:none --sparse https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86 /opt/tc/clang-repo \
    && cd /opt/tc/clang-repo \
    && git sparse-checkout set clang-r416183 \
    && mv clang-r416183 /opt/tc/clang \
    && cd /opt/tc \
    && rm -rf /opt/tc/clang-repo
ENV PATH=/opt/tc/clang/bin:/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
ENV PATH=/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
WORKDIR /work
CMD ["/bin/bash"]
