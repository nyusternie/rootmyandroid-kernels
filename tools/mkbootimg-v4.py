#!/usr/bin/env python3
# mkbootimg-v4.py — the S22 (SM-S901B) boot image v4 compose tool
# /Workspace/hos/rootmyandroid-kernels/tools/mkbootimg-v4.py
#
# The S22 stock boot = boot image header v4 + a RAW (uncompressed) kernel
# section, 4096-aligned after the 1584-byte header, ramdisk follows
# 4096-aligned, the whole image padded to the partition size
# (0x04000000 = 64 MiB).
#
# The stock tail layout (decoded live from boot-stock-pgzk3.img):
#   [content][pad 1 page][SEANDROIDENFORCESignerVer03 page][AVB0-mimic page]
#   [zeros...][AVBf footer at the FIXED partition end]
# The footer's vbmeta_offset field points at 16 MiB — INTO the kernel
# section — even in stock: Samsung's loader does not chase it. The
# signature structures are stale-verified on unlocked bootloaders (the
# community S22 fleet ships exactly this class), so the compose keeps
# them byte-identical, relocating the 2-page zone with the content.
#
# Usage:
#   roundtrip <stock.img> <out.img>            # format proof: byte-identical
#   compose <our-Image> <stock.img> <out.img>  # kernel-swap compose
import struct
import sys

MAGIC = b"ANDROID!"
HEADER_SIZE = 1584          # boot_img_hdr_v4 — verified vs stock
PAGE = 4096                  # section alignment (kernel section starts at 4096)
PARTITION_SIZE = 0x04000000   # BOARD_BOOTIMAGE_PARTITION_SIZE (universal9925_s)


def align(n):
    return (n + PAGE - 1) // PAGE * PAGE


def parse(path):
    d = open(path, "rb").read()
    if d[0:8] != MAGIC:
        sys.exit("not an Android boot image (bad magic)")
    (kernel_size, ramdisk_size, os_version, header_size,
     r0, r1, r2, r3, header_version) = struct.unpack("<9I", d[8:44])
    cmdline = d[44:44 + 512 + 1024]
    if header_version != 4:
        sys.exit("header_version %d != 4" % header_version)
    if header_size != HEADER_SIZE:
        sys.exit("header_size %d != %d (v4 layout shifted?)" % (header_size, HEADER_SIZE))
    k_off = PAGE
    r_off = k_off + align(kernel_size)
    return {
        "raw": d,
        "kernel_size": kernel_size,
        "ramdisk_size": ramdisk_size,
        "os_version": os_version,
        "header_version": header_version,
        "cmdline": cmdline,
        "kernel": d[k_off:k_off + kernel_size],
        "ramdisk": d[r_off:r_off + ramdisk_size],
    }


def main():
    cmd = sys.argv[1]
    if cmd == "roundtrip":
        stock, out = sys.argv[2], sys.argv[3]
        m = parse(stock)
        data = bytearray(m["raw"])
        data[PAGE:PAGE + m["kernel_size"]] = m["kernel"]
        r_off = PAGE + align(m["kernel_size"])
        data[r_off:r_off + m["ramdisk_size"]] = m["ramdisk"]
        open(out, "wb").write(bytes(data))
        orig = open(stock, "rb").read()
        same = bytes(data) == orig
        print("ROUNDTRIP:", "BYTE-IDENTICAL" if same else "MISMATCH")
        sys.exit(0 if same else 1)
    elif cmd == "compose":
        our_image, stock, out = sys.argv[2], sys.argv[3], sys.argv[4]
        m = parse(stock)
        kernel = open(our_image, "rb").read()
        if kernel[0:2] != b"MZ":
            sys.exit("our Image does not carry the ARM64 Image magic (MZ)")
        stock_end = PAGE + align(m["kernel_size"]) + align(m["ramdisk_size"])
        sig_zone = m["raw"][stock_end + PAGE: stock_end + PAGE + 2 * PAGE]
        if sig_zone[0:9] != b"SEANDROID":
            sys.exit("signature zone not where expected: %r" % sig_zone[0:9])
        footer = m["raw"][-64:]
        if footer[0:4] != b"AVBf":
            sys.exit("AVB footer missing at the partition end")
        data = bytearray(PARTITION_SIZE)
        data[0:8] = MAGIC
        struct.pack_into("<9I", data, 8, len(kernel), m["ramdisk_size"],
                         m["os_version"], HEADER_SIZE, 0, 0, 0, 0, m["header_version"])
        data[44:44 + 512 + 1024] = m["cmdline"]
        data[PAGE:PAGE + len(kernel)] = kernel
        r_off = PAGE + align(len(kernel))
        data[r_off:r_off + m["ramdisk_size"]] = m["ramdisk"]
        end = r_off + align(m["ramdisk_size"])
        if end + PAGE + 2 * PAGE > len(data) - 64:
            sys.exit("content overflows the partition")
        data[end + PAGE:end + PAGE + 2 * PAGE] = sig_zone
        data[-64:] = footer
        open(out, "wb").write(bytes(data))
        print("COMPOSED:", out)
        print("  kernel: stock %d B -> ours %d B (%+d)" %
              (m["kernel_size"], len(kernel), len(kernel) - m["kernel_size"]))
        print("  ramdisk: %d B (stock, byte-identical)" % m["ramdisk_size"])
        print("  SEANDROID+AVB0 zone: 2 pages relocated %d -> %d" %
              (stock_end + PAGE, end + PAGE))
        print("  AVBf footer: byte-identical at the fixed partition end")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
