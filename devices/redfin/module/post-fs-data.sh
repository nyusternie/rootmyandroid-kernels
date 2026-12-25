#!/system/bin/sh
# RMA boot animation - the bind-mount vehicle (proven on redfin 2026-12-25:
# manual mount + launch served the substitute with zero AVC denials).
# Runs at post-fs-data, BEFORE the bootanimation service opens its zip.
# Fail-open: if anything here fails, the stock animation simply plays.
MODDIR=${0%/*}
ASSET=/data/local/rma/bootanimation.zip
mkdir -p /data/local/rma
cp "$MODDIR/bootanimation.zip" "$ASSET" || exit 0
chmod 644 "$ASSET"
chcon u:object_r:system_data_file:s0 "$ASSET" 2>/dev/null
mount -o bind "$ASSET" /product/media/bootanimation-dark.zip
mount -o bind "$ASSET" /product/media/bootanimation.zip
