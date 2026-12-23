#!/usr/bin/env bash
# tools/container/host-setup-quasar.sh — the build-host provisioning
# recipe (the RECIPE-ONLY LAW applies to the HOST too: nothing by-hand.
# Owner order 2026-12-23). Quasar = the services host (4 QEMU vCPUs,
# 5.8G RAM, Docker proven). Idempotent — safe to re-run.
set -euo pipefail

# 1. Swap insurance (the host runs Weblate + services at ~3.4G; a
#    kernel build needs headroom so the OOM-killer never touches the
#    production stack). 4G swapfile, persisted in fstab.
if ! swapon --show=NAME --noheadings 2>/dev/null | grep -q .; then
  echo ">> no swap present — provisioning 4G swapfile"
  fallocate -l 4G /root/swapfile
  chmod 600 /root/swapfile
  mkswap /root/swapfile >/dev/null
  swapon /root/swapfile
fi
grep -q "^/root/swapfile" /etc/fstab || \
  echo "/root/swapfile none swap sw 0 0" >> /etc/fstab
echo ">> swap: $(swapon --show=SIZE --noheadings | tr '\\n' ' ')"

# 2. The repo (thin clone — recipes only; sources land via fetch.sh).
if [ ! -d /root/rootmyandroid-kernels/.git ]; then
  git clone https://github.com/nyusternie/rootmyandroid-kernels.git \
    /root/rootmyandroid-kernels
else
  git -C /root/rootmyandroid-kernels pull --ff-only origin main
fi

# 3. The build container image (recipe = tools/container/Dockerfile,
#    toolchain pins inside).
docker build -t rma-kernel-builder \
  -f /root/rootmyandroid-kernels/tools/container/Dockerfile \
  /root/rootmyandroid-kernels

echo ">> host ready. Pipeline: fetch.sh redfin && integrate.sh redfin && build.sh redfin redbull_defconfig"
