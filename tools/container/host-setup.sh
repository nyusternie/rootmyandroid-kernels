#!/usr/bin/env bash
# tools/container/host-setup.sh — the build-host provisioning recipe
# (the RECIPE-ONLY LAW applies to the HOST too: nothing by-hand —
# owner order 2026-12-23). Idempotent — safe to re-run. Works on any
# modest Docker-capable Linux host; BUILD_ROOT is the only knob.
set -euo pipefail
BUILD_ROOT="${BUILD_ROOT:-/root/rootmyandroid-kernels}"

# 1. Swap insurance (kernel builds spike memory; swap keeps the
#    OOM-killer away from co-resident services on shared hosts).
#    4G swapfile, persisted in fstab.
if ! swapon --show=NAME --noheadings 2>/dev/null | grep -q .; then
  echo ">> no swap present — provisioning 4G swapfile"
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null
  swapon /swapfile
fi
grep -q "^/swapfile" /etc/fstab || \
  echo "/swapfile none swap sw 0 0" >> /etc/fstab
echo ">> swap: $(swapon --show=SIZE --noheadings | tr '\\n' ' ')"

# 2. The repo (thin clone — recipes only; sources land via fetch.sh).
if [ ! -d "$BUILD_ROOT/.git" ]; then
  git clone https://github.com/nyusternie/rootmyandroid-kernels.git \
    "$BUILD_ROOT"
else
  git -C "$BUILD_ROOT" pull --ff-only origin main
fi

# 3. The build container image (recipe = tools/container/Dockerfile,
#    toolchain pins inside).
docker build -t rma-kernel-builder \
  -f "$BUILD_ROOT/tools/container/Dockerfile" \
  "$BUILD_ROOT"

echo ">> host ready. Pipeline: fetch.sh redfin && integrate.sh redfin && build.sh redfin redbull_defconfig"
