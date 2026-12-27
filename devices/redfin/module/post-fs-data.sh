#!/system/bin/sh
# RMA boot animation - plaintext-asset vehicle (2026-12-27).
# THE PATH LAW (fleet-uniform ruling 2026-12-27): the asset lives at
# /data/rma/ - PLAINTEXT (a NEW top-level dir under /data carries
# NO fscrypt xattr) = zero key dependency from the mount moment. The
# kernel redirect (0006) RETRIES the open on ENOENT (100ms x 80) =
# covers late mounts too. Deterministic on every device, every boot.
# The /data/rma/bootanimation.zip slot = THE third-party contract:
# drop any valid zip there, the kernel serves it; bad/missing = stock.
# Verity write attempts REMOVED: /product is dm-verity RO (the fstab
# + vbmeta lanes both broke boot - banked, reverted 2026-12-25).
MODDIR=${0%/*}
ASSET=/data/rma/bootanimation.zip
log -t rma_bootanim "post-fs-data start"
mkdir -p /data/rma
# SKIP-IF-UNCHANGED + ATOMIC MOVE: in steady state (same asset) ZERO
# writes happen - the file is guaranteed intact whenever the
# kernel hook's open fires (the 2026-12-25 update-apply boot served
# ENOENT at t=3.18s: never again). On change: temp+mv = atomic.
if ! cmp -s "$MODDIR/bootanimation.zip" "$ASSET"; then
  cp "$MODDIR/bootanimation.zip" "$ASSET.tmp" \
    || { log -t rma_bootanim "stage cp FAILED"; exit 0; }
  mv -f "$ASSET.tmp" "$ASSET"
  chmod 644 "$ASSET"
  # THE label: system_file:s0 = the STOCK animation's own label -
  # the bootanim domain is authorized for it BY DEFINITION.
  # (system_data_file:s0 = AVC-denied live 2026-12-25: avc denied
  # { read } scontext=u:r:bootanim:s0 tcontext=u:object_r:
  # system_data_file:s0 - the anim played stock instead. Never use it.)
  chcon u:object_r:system_file:s0 /data/rma "$ASSET" 2>/dev/null
  log -t rma_bootanim "asset staged $(stat -c %s "$ASSET")"
fi
mount -o bind "$ASSET" /product/media/bootanimation-dark.zip \
  && log -t rma_bootanim "dark bind OK" \
  || log -t rma_bootanim "dark bind FAILED"
mount -o bind "$ASSET" /product/media/bootanimation.zip \
  && log -t rma_bootanim "light bind OK" \
  || log -t rma_bootanim "light bind FAILED"
