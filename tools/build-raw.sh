#!/usr/bin/env bash
# tools/build-raw.sh — the robust detached build wrapper.
# Born 2026-12-26 (the crosshatch build-1 silent container death: the
# docker run died mid-compile, zero error lines, no OOM receipt — the
# same class the redfin lane hit at build-38 time; that lane's ad-hoc
# wrapper never got committed. This one is the cure of record).
#
# Usage (ON THE BUILD HOST, from the repo root or anywhere):
#   nohup bash tools/build-raw.sh <work-src-dir> <targets...> \
#     > <build-log> 2>&1 &
# Example:
#   nohup bash tools/build-raw.sh work/crosshatch/src Image.gz dtbo.img \
#     > /root/work/crosshatch/build-1.log 2>&1 &
#
# Mechanics: N retry attempts; each attempt runs the containerized make
# against the MOUNTED tree — a death mid-compile resumes incrementally
# (the same command line, the same objects: NOT a frankenbuild; the
# mrproper law guards config swaps, not crash resumes). The loop exits
# when all target artifacts exist, or after the last attempt.
set -u

SRC="${1:?usage: build-raw.sh <work-src-dir> <targets...>}"
shift
# docker -v needs the ABSOLUTE host path (the relative-path volume
# name = the instant-death class, caught live 2026-12-26)
SRC="$(readlink -f "$SRC")"
TARGETS="$*"
[ -n "$TARGETS" ] || TARGETS="Image.gz dtbo.img"

# The 4.9-era env (CC=clang class — LLVM=1 does not exist on 4.9;
# the crosshatch tree's own build.config.common + bluecross recipe).
MAKE_ENV="ARCH=arm64 CC=clang CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- CLANG_TRIPLE=aarch64-linux-gnu-"

ATTEMPTS=4
for i in $(seq 1 $ATTEMPTS); do
  echo "== attempt $i/$ATTEMPTS: $(date -u +%H:%M:%SZ)"
  docker run --rm -v "$SRC":/src -w /src rma-kernel-builder:latest \
    make $MAKE_ENV -j2 $TARGETS
  # all targets present -> done
  ok=1
  for t in $TARGETS; do
    [ -f "$SRC/arch/arm64/boot/$t" ] || ok=0
  done
  [ "$ok" = 1 ] && { echo "== COMPLETE: $TARGETS ($i attempts)"; exit 0; }
  echo "== attempt $i ended without all artifacts; retrying"
  sleep 5
done
echo "== GAVE UP after $ATTEMPTS attempts — inspect the log + dmesg"
exit 1
