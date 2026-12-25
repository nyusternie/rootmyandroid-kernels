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

# GNU-triple binutils aliases (2026-12-24, THE CANARY FIX): the kernel
# Makefile derives clang's --target from $(CROSS_COMPILE) (line 511:
# CLANG_FLAGS += --target=$(notdir $(CROSS_COMPILE:%-=%))) — with the
# android prefix that target makes clang emit the ANDROID stack-canary
# (mrs TPIDR_EL0 + ldr [x,#40]) which is NULL at kernel entry → every
# build died pre-console in kaslr_early_init (FAR=0x28, 8351 mrs in
# our Image vs 47 in the stock). CROSS_COMPILE=aarch64-linux-gnu-
# selects the GNU canary (__stack_chk_guard) — the stock's shape — and
# these aliases give the GNU-prefixed as/ld/... the same binutils the
# official build uses (prebuilts/gas = identical binutils).
RUN mkdir -p /opt/tc/gnu-alias \
    && for t in as ar ld nm objcopy objdump readelf elfedit strip ranlib; do \
         ln -sf /opt/tc/aarch64-linux-android-4.9/bin/aarch64-linux-android-$t /opt/tc/gnu-alias/aarch64-linux-gnu-$t; \
       done \
    && for t in as ld objcopy nm; do \
         ln -sf /opt/tc/arm-linux-androideabi-4.9/bin/arm-linux-androideabi-$t /opt/tc/gnu-alias/arm-linux-gnueabi-$t; \
       done
ENV PATH=/opt/tc/gnu-alias:/opt/tc/clang/bin:/opt/tc/aarch64-linux-android-4.9/bin:/opt/tc/arm-linux-androideabi-4.9/bin:$PATH
WORKDIR /work
CMD ["/bin/bash"]
