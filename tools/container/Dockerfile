# tools/container/Dockerfile — the RMA kernel build container (plan §5).
# Ubuntu 24.04 + the Android-11-era RMA kernel build toolchain
# (faithful to how Google actually built this kernel — CLANG, with the
# GCC-4.9 prebuilts supplying binutils; old binaries = old instruction
# baselines = safe even on QEMU-vCPU hosts like quasar).
# LESSON (2026-12-23): the master AND android11-d1-release branches of
# the GCC-4.9 prebuilts are BINUTILS-ONLY trees — Google pruned the gcc
# driver binary when the platform went clang-only. So the build is
# clang-first, with our kernel's own era snapshot:
#   clang-r377782c — the last clang snapshot on the android11-d1-release
#   branch of platform/prebuilts/clang/host/linux-x86 (matches our
#   android11-qpr1 source lineage).
# The pins of record (verified 2026-12-23; tools/container/toolchain.pin):
#   aarch64-linux-android-4.9 @ android11-d1-release = 043dc0ad16a73e0e1973132d00fa6265ab4fa6ba
#   arm-linux-androideabi-4.9 @ android11-d1-release = 5ac02a0ba9f39591758bab4516dd0725747af0c3
#   clang-r377782c from the android11-d1-release branch (sparse checkout —
#   the branch carries many snapshots; we pull exactly one)
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential bc bison flex libssl-dev libelf-dev \
      python3 python-is-python3 perl cpio kmod rsync xz-utils lz4 \
      git curl ca-certificates ccache file \
    && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /opt/tc \
    && git clone --depth 1 --single-branch --branch android11-d1-release https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9 /opt/tc/aarch64-linux-android-4.9 \
    && git clone --depth 1 --single-branch --branch android11-d1-release https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9 /opt/tc/arm-linux-androideabi-4.9
RUN git clone --depth 1 --single-branch --branch android11-d1-release --filter=blob:none --sparse https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86 /opt/tc/clang-repo \
    && cd /opt/tc/clang-repo \
    && git sparse-checkout set clang-r377782c \
    && mv clang-r377782c /opt/tc/clang \
    && cd /opt/tc \
    && rm -rf /opt/tc/clang-repo
ENV PATH=/opt/tc/clang/bin:/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
ENV PATH=/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
WORKDIR /work
CMD ["/bin/bash"]
