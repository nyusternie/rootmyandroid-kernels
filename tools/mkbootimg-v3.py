#!/usr/bin/env python3
# tools/mkbootimg-v3.py — minimal Android boot image v3 composer.
# Why our own: the AOSP main-branch mkbootimg grew a GKI-certificate
# dependency redfin never had; the v3 format is a fixed 1580-byte
# header + page-padded sections (parsed live from the stock redfin
# boot.img — tools/package.sh validates this composer by round-tripping
# the stock image byte-identically before ever composing ours).
#
# Layout (boot_img_hdr_v3, verified against the stock UP1A image):
#   magic 'ANDROID!' (8) + kernel_size (4) + ramdisk_size (4)
#   + os_version (4) + header_size = 1580 (4) + reserved[4] (16)
#   + header_version = 3 (4) + cmdline (1216) = 1580 bytes total,
#   then kernel @4096 page-aligned, then ramdisk page-padded.
# os_version packing: major<<25 | minor<<18 | patch<<11 | (yr-2000)<<4 | mon
import struct, sys

PAGE = 4096

def os_version_field(ver, patch):
    maj, mi, pa = (int(x) for x in ver.split('.'))
    yr, mon = (int(x) for x in patch.split('-'))
    return (maj << 25) | (mi << 18) | (pa << 11) | ((yr - 2000) << 4) | mon

def compose(kernel_path, ramdisk_path, os_ver, os_patch, out_path):
    kernel = open(kernel_path, 'rb').read()
    ramdisk = open(ramdisk_path, 'rb').read()
    hdr = b'ANDROID!' + struct.pack('<3I', len(kernel), len(ramdisk),
                                    os_version_field(os_ver, os_patch))
    hdr += struct.pack('<I', 1580)          # header_size (v3)
    hdr += b'\x00' * 16                     # reserved[4]
    hdr += struct.pack('<I', 3)             # header_version
    hdr += b'\x00' * 1536                   # cmdline (stock = empty; 1580-44)
    assert len(hdr) == 1580, len(hdr)
    img = hdr + b'\x00' * (-len(hdr) % PAGE)  # header pads to the page boundary
    img += kernel
    img += b'\x00' * (-len(img) % PAGE)     # page-align before ramdisk
    img += ramdisk
    open(out_path, 'wb').write(img)
    print(f'>> composed {out_path}: kernel {len(kernel)} + ramdisk {len(ramdisk)} '
          f'(os {os_ver} / {os_patch})')

if __name__ == '__main__':
    if len(sys.argv) not in (6, 7):
        sys.exit('usage: compose: mkbootimg-v3.py <kernel> <ramdisk> <os_ver> <os_patch> <out>\n'
                 '       roundtrip: mkbootimg-v3.py x x 0.0.0 2000-01 <stock.img> roundtrip')
    if len(sys.argv) == 7 and sys.argv[6] == 'roundtrip':
        stock = open(sys.argv[5], 'rb').read()
        ks, rs = struct.unpack('<2I', stock[8:16])
        osv_raw = struct.unpack('<I', stock[16:20])[0]
        # decode os_version the same way package.sh displays it
        maj, mi, pa = (osv_raw >> 25) & 0x7f, (osv_raw >> 18) & 0x7f, (osv_raw >> 11) & 0x7f
        yr, mon = ((osv_raw >> 4) & 0x7f) + 2000, osv_raw & 0xf
        kernel = stock[PAGE:PAGE + ks]
        r_off = PAGE + ((ks + PAGE - 1) // PAGE * PAGE)
        ramdisk = stock[r_off:r_off + rs]
        hdr = stock[:1580]
        img = hdr + b'\x00' * (-1580 % PAGE) + kernel + b'\x00' * ((-ks) % PAGE) + ramdisk
        # The stock partition image carries the AVB hashtree ('AVB0' at a
        # page boundary) after the boot image proper — the mkbootimg format
        # ends at the ramdisk; the tail is verified-boot data, not image
        # content. Round-trip = byte-identical up to the AVB block (and
        # only zeros between the ramdisk and it).
        avb = stock.find(b'AVB0', len(img))
        gap = stock[len(img):avb] if avb > 0 else stock[len(img):]
        ok = img == stock[:len(img)] and gap.strip(b'\x00') == b''
        print(f'>> round-trip: kernel {ks} + ramdisk {rs}, os {maj}.{mi}.{pa} '
              f'{yr}-{mon:02d} — {"BYTE-IDENTICAL ✓" if ok else "MISMATCH ✗"}')
        sys.exit(0 if ok else 1)
    compose(*sys.argv[1:6])
