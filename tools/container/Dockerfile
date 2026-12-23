# tools/container/Dockerfile — the RMA kernel build container (plan §5).
# Ubuntu 24.04 + the AOSP GCC 4.9 prebuilts (the faithful 4.19-era
# toolchain; old binaries = old instruction baselines = safe even on
# QEMU-vCPU hosts like quasar). Clones at tip; the pins of record:
#   aarch64-linux-android-4.9 @ 6e0928fdce95f1666f9d07191a71cc5bb79414ef
#   arm-linux-androideabi-4.9 @ 1c510fd138c9dff76cf8237e3e2d12bda8afaa9d
# (verified 2026-12-23; tools/container/toolchain.pin)
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential bc bison flex libssl-dev libelf-dev \
      python3 python-is-python3 perl cpio kmod rsync xz-utils lz4 \
      git curl ca-certificates ccache file \
    && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /opt/tc \
    && git clone --depth 1 https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9 /opt/tc/aarch64-linux-android-4.9 \
    && git clone --depth 1 https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9 /opt/tc/arm-linux-androideabi-4.9
ENV PATH=/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
WORKDIR /work
CMD ["/bin/bash"]
