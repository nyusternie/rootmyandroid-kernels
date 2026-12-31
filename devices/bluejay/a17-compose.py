#!/usr/bin/env python3
# bluejay (Pixel 6a) A17 boot-image compose — the redfin partition-footer
# law: THEIR v4 header (kernel_size patched at offset 8) + our Image.lz4 +
# THEIR last-64 AVB footer byte-identical. The A17 factory boot image =
# 64 MiB, header v4, kernel-only (ramdisk lives in init_boot, stays stock).
import struct, sys

THEIR = "/root/work/bluejay-firmware/boot.img"   # 64 MiB Android 17 factory boot
OURS_K = "/root/rootmyandroid-kernels/work/bluejay/kernel/out/slider/dist/Image.lz4"
OUT = "/root/work/bluejay-firmware/boot-bluejay-ours.img"

PART = 64 * 1024 * 1024          # 67108864 — the boot partition size
PAGE = 4096                       # v4 header page
FOOTER = 64                       # the AVB footer size

their = open(THEIR, "rb").read()
assert len(their) == PART, f"their image {len(their)} != partition size"
assert their[:8] == b"ANDROID!", "not a boot image"

ours = open(OURS_K, "rb").read()
assert ours[:4] == bytes([0x02, 0x21, 0x4C, 0x18]), "our kernel is not LZ4-framed"

hdr = bytearray(their[:PAGE])
# patch kernel_size (the v4 field at offset 8, per the unpack tool's parse)
old_ks = struct.unpack("<I", hdr[8:12])[0]
struct.pack_into("<I", hdr, 8, len(ours))
print(f"kernel_size: {old_ks} -> {len(ours)}")

img = bytes(hdr) + ours
img += b"\x00" * (PART - FOOTER - len(img))
img += their[-FOOTER:]            # their AVB footer, byte-identical
assert len(img) == PART

open(OUT, "wb").write(img)
print(f"composed {OUT} {len(img)} bytes")
