#!/usr/bin/env python3
"""RMA vendor_boot patcher — DEAD-LANE RECORD (kept for the compose pipeline).

LIVE-FIRE VERDICT (2026-12-25/26): BOTH vendor_boot patch lanes BROKE
THE BOOT and were reverted. This bootloader/userland rejects
verification tampering:

  * The fstab lane (what this tool currently writes: /product entry
    flipped ro->rw with the 'avb' flag dropped) never reached adb —
    first-stage init failed with the patched fstab.
  * The vbmeta flags=3 lane (the classic Magisk --disable-verity
    --disable-verification, patched directly into the factory
    vbmeta header) was treated by the bootloader as a FAILED BOOT:
    recovery fallback + a STICKY BCB (misc) recovery loop.
    Cure (both): stock partition reflash + `fastboot erase misc`
    + `fastboot set_active b`.

WHAT REMAINS VALUABLE — the vendor_boot v3 COMPOSE PIPELINE, every
step live-proven against a real partition dump and a successful
memory boot of a patched image:

  * vendor_boot v3 header parse (magic/ver/page; the live dump
    carries hdr_size=0/dtb_size=0 in the fields but a REAL 405,504 B
    factory DTB page-aligned AFTER the ramdisk — preserved verbatim).
  * AVB structures are BIG-ENDIAN (the footer's >Q fields) — the
    classic boot-image gfooter recipe extended to vendor_boot:
    factory vbmeta block moved to the new content end, footer
    original_image_size patched, everything else byte-identical.
  * The kernel's initramfs unpacker accepts RAW uncompressed cpio
    ("070701" magic) — the repacked ramdisk ships plain.
  * The 96 MiB/slot partition tolerates the content growth
    (~79 MiB patched, ~21 MiB headroom).

The WORKING boot-animation vehicles live elsewhere: the KernelSU
module (DE asset + system_file label + binds — manual/anytime opens,
plus boot-time when the post-fs-data race is won) and the kernel
open-hook (patches 0004/0005 — the deterministic boot-time vehicle).
See docs/bootanimation.md for the full verdict.

Usage:
  vendorboot-anim.py <vendor_boot-live.img> <animation.zip> <out.img>
"""
import subprocess, sys, os, struct, shutil, tempfile

PAGE = 4096
CMDLINE_SIZE = 2112  # vendor_boot_img_hdr_v3: magic+ver+page+kaddr+raddr+vrsize, then cmdline[2112]

def die(msg):
    sys.exit("!! " + msg)

def main():
    if len(sys.argv) != 4:
        die("usage: vendorboot-anim.py <vendor_boot-live.img> <animation.zip> <out.img>")
    src, asset, out = sys.argv[1], sys.argv[2], sys.argv[3]
    blob = open(src, "rb").read()
    if blob[:8] != b"VNDRBOOT":
        die("not a vendor_boot image")
    part_size = len(blob)
    header_version, page_size = struct.unpack_from("<II", blob, 8)
    if page_size != PAGE:
        die(f"unexpected page size {page_size}")
    kernel_addr, ramdisk_addr, vrd_size = struct.unpack_from("<III", blob, 16)
    print(f">> header v{header_version}, vendor_ramdisk_size {vrd_size}")

    # header tail fields: after cmdline[2112] -> tags_addr, name[16], header_size, dtb_size, dtb_addr(u64)
    off = 28 + CMDLINE_SIZE
    tags_addr, = struct.unpack_from("<I", blob, off)
    name = blob[off+4:off+20].rstrip(b"\0")
    header_size, dtb_size = struct.unpack_from("<II", blob, off+20)
    print(f">> tags {hex(tags_addr)} name {name!r} hdr_size {header_size} dtb_size {dtb_size}")

    # factory footer (last 64 bytes; AVB structures are BIG-ENDIAN) + factory vbmeta
    footer = blob[part_size-64:]
    if footer[:4] != b"AVBf":
        die("no AVB footer at the partition tail")
    f_orig_size, = struct.unpack_from(">Q", footer, 12)
    f_vbmeta_off, = struct.unpack_from(">Q", footer, 20)
    f_vbmeta_size, = struct.unpack_from(">Q", footer, 28)
    vbmeta = blob[f_vbmeta_off:f_vbmeta_off+f_vbmeta_size]
    print(f">> footer: image_size {f_orig_size}, vbmeta @{f_vbmeta_off} ({f_vbmeta_size} B)")

    # the factory DTB rides page-aligned after the ramdisk, up to the
    # footer's original_image_size (verified: d00dfeed magic at the
    # aligned ramdisk end) — preserved verbatim in the compose.
    dtb_start = ((PAGE + vrd_size + PAGE - 1) // PAGE) * PAGE
    dtb = blob[dtb_start:f_orig_size]
    if not dtb.startswith(b"\xd0\x0d\xfe\xed"):
        die(f"no DTB magic at {dtb_start} (got {dtb[:4].hex()})")
    print(f">> factory DTB preserved: {len(dtb)} B @ {dtb_start}")

    # 1. extract + decompress the ramdisk (lz4 legacy frame -> raw cpio)
    tmp = tempfile.mkdtemp(prefix="vbootanim-")
    rdk = os.path.join(tmp, "ramdisk.lz4")
    with open(rdk, "wb") as f:
        f.write(blob[PAGE:PAGE+vrd_size])
    cpio = subprocess.run(["lz4cat", rdk], check=True, capture_output=True).stdout
    print(f">> ramdisk decompressed: {len(cpio)} bytes cpio")

    tree = os.path.join(tmp, "tree")
    os.makedirs(tree)
    subprocess.run(["cpio", "-idmu", "--no-absolute-filenames"], cwd=tree,
                   input=cpio, check=True, capture_output=True)

    # 2. patch the first-stage fstab: /product drops verity, mounts rw
    fstab = os.path.join(tree, "first_stage_ramdisk", "fstab.sm7250")
    if not os.path.exists(fstab):
        die("first_stage_ramdisk/fstab.sm7250 not found in the vendor ramdisk")
    text = open(fstab).read()
    old_line = "product                                                 /product               ext4    ro,barrier=1                                         wait,slotselect,avb,logical,first_stage_mount"
    new_line = "product                                                 /product               ext4    rw,barrier=1                                         wait,slotselect,logical,first_stage_mount"
    if old_line not in text:
        die("the /product fstab line drifted from the expected stock form")
    open(fstab, "w").write(text.replace(old_line, new_line))
    print(">> fstab patched: /product = rw, no avb (verity off)")

    # 5. repack as RAW cpio (kernel initramfs accepts plain cpio)
    new_cpio = subprocess.run(
        ["find", ".", "-print0"], cwd=tree, check=True, capture_output=True).stdout
    packed = subprocess.run(["cpio", "--null", "-o", "-H", "newc"], cwd=tree,
                            input=new_cpio, check=True, capture_output=True).stdout
    print(f">> repacked cpio: {len(packed)} bytes (raw, uncompressed)")

    # 6. compose: header (patched vrsize) + raw cpio (page-padded) + factory
    # DTB (page-padded) + factory vbmeta + footer (all offsets BE-patched)
    header = bytearray(blob[:PAGE])
    struct.pack_into("<I", header, 24, len(packed))
    cpio_padded = ((PAGE + len(packed) + PAGE - 1) // PAGE) * PAGE
    dtb_off = cpio_padded
    new_content_size = dtb_off + len(dtb)
    if new_content_size + f_vbmeta_size + 64 > part_size:
        die(f"content {new_content_size} + vbmeta + footer exceeds partition {part_size}")
    image = bytearray(part_size)
    image[:PAGE] = header
    image[PAGE:PAGE+len(packed)] = packed
    image[dtb_off:dtb_off+len(dtb)] = dtb
    vb_off = new_content_size
    image[vb_off:vb_off+f_vbmeta_size] = vbmeta
    new_footer = bytearray(footer)
    struct.pack_into(">Q", new_footer, 12, new_content_size)  # original_image_size
    struct.pack_into(">Q", new_footer, 20, vb_off)            # vbmeta_offset
    image[part_size-64:] = new_footer
    with open(out, "wb") as f:
        f.write(image)
    print(f">> composed {out}: content {new_content_size} (dtb @{dtb_off}), "
          f"vbmeta @{vb_off}, footer patched (image_size {new_content_size}, vbmeta_offset {vb_off})")
    shutil.rmtree(tmp)

if __name__ == "__main__":
    main()
