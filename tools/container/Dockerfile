# tools/container/Dockerfile — the RMA kernel build container (plan §5).
# Ubuntu 24.04 + the AOSP GCC 4.9 prebuilts (the faithful 4.19-era
# toolchain; old binaries = old instruction baselines = safe even on
# QEMU-vCPU hosts like quasar). Cloned from the android11-d1-release
# branches — matching our source lineage (master of these prebuilt
# repos is an EMPTY tree; the binaries live on release branches).
# The pins of record (verified 2026-12-23; tools/container/toolchain.pin):
#   aarch64-linux-android-4.9 @ android11-d1-release = 043dc0ad16a73e0e1973132d00fa6265ab4fa6ba
#   arm-linux-androideabi-4.9 @ android11-d1-release = 5ac02a0ba9f39591758bab4516dd0725747af0c3
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential bc bison flex libssl-dev libelf-dev \
      python3 python-is-python3 perl cpio kmod rsync xz-utils lz4 \
      git curl ca-certificates ccache file \
    && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /opt/tc \
    && git clone --depth 1 --single-branch --branch android11-d1-release https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9 /opt/tc/aarch64-linux-android-4.9 \
    && git clone --depth 1 --single-branch --branch android11-d1-release https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9 /opt/tc/arm-linux-androideabi-4.9
ENV PATH=/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
WORKDIR /work
CMD ["/bin/bash"]
