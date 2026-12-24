# tools/container/Dockerfile — the RMA kernel build container (plan §5).
# Ubuntu 24.04 + the KERNEL-BRANCH-PINNED toolchain (the minimal-
# explainable-delta principle: build the branch the way ITS OWN
# build.config builds it).
# TOOLCHAIN RE-PIN 2 (2026-12-24, the community-exact): the booting
# community kernel (7WayneLee/pixel5-kernelsu-next — Pixel 5 UP1A
# verified) builds with clang-r416183b — the EXACT toolchain in the
# stock kernel banner ("7284624, based on r416183b" clang 12.0.5) —
# pinned at prebuilts commit 537e01a6ff78 ("Update hwasan runtimes in
# clang-r416183b"). Fetched as the Gitiles +archive tarball (no
# sparse-clone dance). Our prior r416183 (12.0.4) = the same family,
# one respin off; the b-snapshot closes the last toolchain delta.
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
RUN mkdir -p /opt/tc/clang \
    && curl -LSs "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/537e01a6ff78/clang-r416183b.tar.gz" \
       | tar -xz -C /opt/tc/clang
ENV PATH=/opt/tc/clang/bin:/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
ENV PATH=/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
WORKDIR /work
CMD ["/bin/bash"]
