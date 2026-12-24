#!/usr/bin/env bash
# tools/package.sh — stage 4: compose a flashable boot.img from the
# built Image + the device's own stock parts. The v0.1.0 flow,
# verified live 2026-12-23 (see devices/redfin/BUILD-LOG notes):
#
#   1. The STOCK boot.img comes from the device itself (fastbootd and
#      the 2020-era bootloader both lack `fetch`; the extraction =
#      `fastboot boot` a temporary TWRP (nothing flashed) → root adb →
#      `adb exec-out dd if=/dev/block/by-name/boot_<slot>` streamed to
#      the host — ZERO writes to the device. TRUNCATE to the partition
#      size: exec-out interleaves dd's stderr summary into the stream
#      (live lesson — the last 89 bytes were the "records out" text).
#      The dump doubles as the §5 rescue image (byte-exact restore,
#      rescue-proven live: flash back → stock boots in one command).
#   2. Parse: v3 header (1580 bytes: kernel_size, ramdisk_size,
#      os_version, header_size=1580, reserved, header_version=3,
#      cmdline 1536 — all offsets verified against the stock bytes).
#      Stock kernel section = LZ4 frame (NOT gzip, NOT raw Image);
#      stock ramdisk = LZ4 too; NO dtb rides in the boot image and
#      redfin has NO dtb partition (the dtbo carries the trees —
#      untouched by a boot_a/b flash). The partition tail past the
#      image = the AVB hashtree ('AVB0' at a page boundary) — ignored
#      on the unlocked bootloader.
#   3. Compose: our Image → lz4 -9; mkbootimg-v3.py (our minimal
#      composer — VALIDATED by the byte-identical stock round-trip
#      first; the AOSP main mkbootimg grew a GKI dependency redfin
#      never had); stock ramdisk verbatim; stock os fields verbatim.
#   4. Flash: fastboot flash boot_<slot> (current slot for the test
#      protocol) → reboot → §6 checks. RESCUE on failure:
#      fastboot flash boot_<slot> boot-stock.img → reboot.
#
# v0.1.0 FLASH RESULT (2026-12-23): flash OK, boot FAILED — the device
# fell back to the bootloader within ~2 min (18d1:4ee0); no adb/USB.
# The 4.19.110 base (qpr1 branch) vs the stock .278 source gap is the
# prime suspect (the running kernel's source commit is not public —
# the plan §3 gap). Debug ladder:
#   (a) pure redbull_defconfig build (NO ksu.fragment, NO KSU) → if
#       that boots, bisect KSU then the fragment back in;
#   (b) SUPERSEDED 2026-12-24 by the re-pin: the board-name search
#       found android-msm-redbull-4.19-android13-qpr3 (4.19.269, the
#       closest public source to the stock .278) — the era-matched
#       rebuild IS this fix; flash attempt #2 = the .269 kernel with
#       the stock ramdisk + stock DTBO, one variable at a time;
#   (c) the d1 branch (older, has qcom-base) as a cross-check build.
set -euo pipefail
DEVICE="${1:-redfin}"
SLOT="${2:-$(adb shell getprop ro.boot.slot_suffix | tr -d '_\r\n')}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HERE/work/$DEVICE"
cd "$WORK"

echo ">> packaging $DEVICE (slot $SLOT) from $(pwd)"
[ -f Image ] || { echo "!! build first (build.sh)" >&2; exit 1; }
[ -f boot-stock.img ] || { echo "!! boot-stock.img missing — extraction recipe in this header" >&2; exit 1; }

# The composer self-validates against the stock image EVERY run —
# a drift in either artifact fails the packaging, never the flash.
python3 "$HERE/tools/mkbootimg-v3.py" x x 0.0.0 2000-01 boot-stock.img roundtrip
lz4 -f -9 Image Image.lz4 >/dev/null 2>&1

# v3 layout (mkbootimg-v3.py, round-trip-verified): kernel_size @8,
# ramdisk_size @12, os_version @16. NOTE: an earlier revision of these
# extractions read os_version from [12:16] (the ramdisk size — the
# attempt-1 image carried a garbage os field, boot-harmless but wrong);
# fixed to [16:20] before attempt 2.
OS_VER="$(python3 -c "import struct; f=open('boot-stock.img','rb').read(20); v=struct.unpack('<I', f[16:20])[0]; print(f'{(v>>25)&0x7f}.{(v>>18)&0x7f}.{(v>>11)&0x7f}')")"
OS_PATCH="$(python3 -c "import struct; f=open('boot-stock.img','rb').read(20); v=struct.unpack('<I', f[16:20])[0]; print(f'{((v>>4)&0x7f)+2000}-{v&0xf:02d}')")"
RAMDISK_OFF="$(python3 -c "import struct; f=open('boot-stock.img','rb').read(16); ks=struct.unpack('<I', f[8:12])[0]; print(4096 + (ks+4095)//4096*4096)")"
RAMDISK_SZ="$(python3 -c "import struct; print(struct.unpack('<I', open('boot-stock.img','rb').read(16)[12:16])[0])")"
dd if=boot-stock.img of=stock-ramdisk.img bs=1 skip="$RAMDISK_OFF" count="$RAMDISK_SZ" status=none

python3 "$HERE/tools/mkbootimg-v3.py" Image.lz4 stock-ramdisk.img "$OS_VER" "$OS_PATCH" "boot-rootmyandroid.img"
sha256sum boot-rootmyandroid.img boot-stock.img Image | tee SHA256SUMS
echo ">> rescue (if the test boot fails): fastboot flash boot$SLOT $PWD/boot-stock.img"
echo ">> ready: fastboot flash boot$SLOT $PWD/boot-rootmyandroid.img"
