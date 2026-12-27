#!/system/bin/sh
# RMA boot animation - DE-asset vehicle (2026-12-26).
# The asset's home = /data/system_de/ (DEVICE-encrypted): readable
# from the /data mount moment (~t=2s), BEFORE the credential
# unlock - proven necessary: the boot-time animation open read a
# CE-sourced bind as garbage (white splash, 2026-12-25).
# The binds cover manual launches + boot-time when the mount wins
# the open race. The deterministic boot-time vehicle = the kernel
# hook (0005) pointing at the SAME DE path.
# Verity write attempts REMOVED: /product is dm-verity RO (the fstab
# + vbmeta lanes both broke boot - banked, reverted 2026-12-25).
MODDIR=${0%/*}
DE=/data/system_de/rma/bootanimation.zip
log -t rma_bootanim "post-fs-data start"
mkdir -p /data/system_de/rma
# SKIP-IF-UNCHANGED + ATOMIC MOVE: in steady state (same asset) ZERO
# writes happen - the DE file is guaranteed intact whenever the
# kernel hook's open fires (the 2026-12-25 update-apply boot served
# ENOENT at t=3.18s: never again). On change: temp+mv = atomic.
if ! cmp -s "$MODDIR/bootanimation.zip" "$DE"; then
  cp "$MODDIR/bootanimation.zip" "$DE.tmp" \
    || { log -t rma_bootanim "DE cp FAILED"; exit 0; }
  mv -f "$DE.tmp" "$DE"
  chmod 644 "$DE"
  # THE label: system_file:s0 = the STOCK animation's own label -
  # the bootanim domain is authorized for it BY DEFINITION.
  # (system_data_file:s0 = AVC-denied live 2026-12-25: avc denied
  # { read } scontext=u:r:bootanim:s0 tcontext=u:object_r:
  # system_data_file:s0 - the anim played stock instead. Never use it.)
  chcon u:object_r:system_file:s0 "$DE" 2>/dev/null
  log -t rma_bootanim "DE asset staged $(stat -c %s "$DE")"
fi
mount -o bind "$DE" /product/media/bootanimation-dark.zip \
  && log -t rma_bootanim "dark bind OK" \
  || log -t rma_bootanim "dark bind FAILED"
mount -o bind "$DE" /product/media/bootanimation.zip \
  && log -t rma_bootanim "light bind OK" \
  || log -t rma_bootanim "light bind FAILED"
