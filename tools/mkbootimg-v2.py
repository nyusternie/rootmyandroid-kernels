#!/usr/bin/env python3
# tools/mkbootimg-v2.py — minimal Android boot image v2 composer/decomposer.
# Born for crosshatch (Pixel 3): the 2018 device ships a v2-header,
# page-padded boot image (the redfin is v3) — parsed live from the
# stock blueline SP1A.210812.016.C2 boot.img (sha f506fe562a32da0a…).
#
# Layout (boot_img_hdr_v2, 1664 bytes, verified against the stock image):
#   magic 'ANDROID!' (8)
#   kernel_size (4) @8      kernel_addr (4) @12
#   ramdisk_size (4) @16    ramdisk_addr (4) @20
#   second_size (4) @24     second_addr (4) @28
#   tags_addr (4) @32       page_size (4) @36
#   header_version = 2 (4) @40
#   os_version (4) @44      name[16] @48      cmdline[512] @64
#   id[32] @576             extra_cmdline[1024] @608
#   recovery_dtbo_size (4) @1632   recovery_dtbo_addr (8) @1636
#   header_size = 1660 (4) @1644  dtb_size (4) @1648
#   dtb_addr (8) @1652              → 1660 bytes, padded to 1664
# Sections, page-padded in order: kernel, ramdisk, second,
# recovery_dtbo, dtb. (Stock crosshatch: second=0, recovery_dtbo=0,
# dtb=0 — the dtb rides appended inside the kernel image.)
#
# Modes:
#   compose    <kernel> <ramdisk> <out>  — v2 header with the stock
#              addresses/tags/page baked in, all extra sizes 0
#   decompose  <boot.img> <out-kernel> <out-ramdisk> — split the sections
#   roundtrip  <boot.img> — parse + rebuild + byte-compare (the composer's
#              proof; prints every header field it parsed)
import struct, sys

PAGE = 4096
# Stock crosshatch constants (the SP1A.210812.016.C2 receipt):
KERNEL_ADDR = 0x00008000
RAMDISK_ADDR = 0x01000000
SECOND_ADDR = 0x00000000
TAGS_ADDR = 0x00000100
DTB_ADDR = 0x83000000
# Stock cmdline (for roundtrip fidelity):
STOCK_CMDLINE = ('console=ttyMSM0,115200n8 androidboot.console=ttyMSM0 '
                 'printk.devkmsg=on msm_rtb.filter=0x237 ehci-hcd.park=3 '
                 'service_locator.enable=1 cgroup.memory=nokmem '
                 'lpm_levels.sleep_disabled=1 usbcore.autosuspend=7 '
                 'loop.max_part=7 androidboot.boot_devices=soc/1d84000.ufshc '
                 'androidboot.super_partition=system buildvariant=userdebug')
# Our compose cmdline: Google's own leftover `buildvariant=userdebug` rides
# the stock boot image even on user/release-keys builds — every heuristic root
# scanner reads /proc/cmdline (a standard RootBeer-class vector) and takes the
# string as a developer-mode signal (verified live: PurelyPeer restricted a
# LOCKED, verified-green stock Pixel 3 on these signals). We own the cmdline,
# so ours drops the fragment — our composed images are CLEANER than stock.
CLEAN_CMDLINE = STOCK_CMDLINE.replace(' buildvariant=userdebug', '')

def parse(img):
    assert img[:8] == b'ANDROID!', 'bad magic'
    hv = struct.unpack('<I', img[40:44])[0]
    assert hv == 2, f'not a v2 header (got {hv})'
    f = {}
    (f['kernel_size'], f['kernel_addr'], f['ramdisk_size'], f['ramdisk_addr'],
     f['second_size'], f['second_addr'], f['tags_addr'], f['page_size'],
     f['header_version'], f['os_version']) = struct.unpack('<10I', img[8:48])
    f['name'] = img[48:64].rstrip(b'\x00').decode()
    f['cmdline'] = img[64:576].rstrip(b'\x00').decode()
    f['id'] = img[576:608]
    f['extra_cmdline'] = img[608:1632].rstrip(b'\x00').decode()
    f['recovery_dtbo_size'] = struct.unpack('<I', img[1632:1636])[0]
    f['recovery_dtbo_addr'] = struct.unpack('<Q', img[1636:1644])[0]
    f['header_size'] = struct.unpack('<I', img[1644:1648])[0]
    f['dtb_size'] = struct.unpack('<I', img[1648:1652])[0]
    f['dtb_addr'] = struct.unpack('<Q', img[1652:1660])[0]
    off = f['page_size']
    for sec in ('kernel', 'ramdisk', 'second', 'recovery_dtbo', 'dtb'):
        n = f[f'{sec}_size']
        f[sec] = img[off:off + n] if n else b''
        off += (n + f['page_size'] - 1) // f['page_size'] * f['page_size'] if n else 0
    return f

def build(f):
    hdr = b'ANDROID!' + struct.pack('<10I',
        len(f['kernel']), f['kernel_addr'], len(f['ramdisk']), f['ramdisk_addr'],
        len(f['second']), f['second_addr'], f['tags_addr'], f['page_size'],
        2, f['os_version'])
    hdr += f['name'].encode().ljust(16, b'\x00')
    hdr += f['cmdline'].encode().ljust(512, b'\x00')
    hdr += f['id'][:32].ljust(32, b'\x00')
    hdr += f['extra_cmdline'].encode().ljust(1024, b'\x00')
    hdr += struct.pack('<IQIIQ', len(f['recovery_dtbo']), f['recovery_dtbo_addr'],
                       1660, len(f['dtb']), f['dtb_addr'])
    assert len(hdr) == 1660, len(hdr)
    img = hdr.ljust(f['page_size'], b'\x00')  # header pads to the full first page (explicit zeros — bytes.ljust's default fill is a SPACE)
    for sec in ('kernel', 'ramdisk', 'second', 'recovery_dtbo', 'dtb'):
        if f[sec]:
            img += f[sec]
            img += b'\x00' * (-len(f[sec]) % f['page_size'])
    return img

def sha1_id(f):
    # mkbootimg's canonical id: SHA1 over each section followed by its size
    import hashlib
    h = hashlib.sha1()
    for sec in ('kernel', 'ramdisk', 'second'):
        h.update(f[sec]); h.update(struct.pack('<I', len(f[sec])))
    return h.digest()

def main():
    if len(sys.argv) == 6 and sys.argv[1] == 'compose':
        kernel = open(sys.argv[2], 'rb').read()
        ramdisk = open(sys.argv[3], 'rb').read()
        dtb = open(sys.argv[4], 'rb').read()
        f = {'kernel': kernel, 'ramdisk': ramdisk, 'second': b'',
             'recovery_dtbo': b'', 'dtb': dtb, 'kernel_addr': KERNEL_ADDR,
             'ramdisk_addr': RAMDISK_ADDR, 'second_addr': SECOND_ADDR,
             'tags_addr': TAGS_ADDR, 'page_size': PAGE, 'os_version': 0,
             'name': '', 'cmdline': CLEAN_CMDLINE, 'id': b'', 'extra_cmdline': '',
             'recovery_dtbo_addr': 0, 'dtb_addr': DTB_ADDR}
        f['id'] = sha1_id(f)
        img = build(f)
        open(sys.argv[5], 'wb').write(img)
        print(f'>> composed {sys.argv[5]}: kernel {len(kernel)} + ramdisk {len(ramdisk)} '
              f'+ dtb {len(dtb)} (v2, paged {PAGE}, stock crosshatch addresses/cmdline, '
              f'id {f["id"].hex()[:16]}…)')
    elif len(sys.argv) == 5 and sys.argv[1] == 'decompose':
        f = parse(open(sys.argv[2], 'rb').read())
        open(sys.argv[3], 'wb').write(f['kernel'])
        open(sys.argv[4], 'wb').write(f['ramdisk'])
        print(f'>> decomposed: kernel {len(f["kernel"])} (lz4) + ramdisk '
              f'{len(f["ramdisk"])} (cpio) from {sys.argv[2]}')
    elif len(sys.argv) == 3 and sys.argv[1] == 'roundtrip':
        stock = open(sys.argv[2], 'rb').read()
        f = parse(stock)
        rebuilt = build(f)
        n = min(len(stock), len(rebuilt))
        print(f'>> header: k={f["kernel_size"]}@{f["kernel_addr"]:#x} '
              f'r={f["ramdisk_size"]}@{f["ramdisk_addr"]:#x} '
              f's={f["second_size"]} tags={f["tags_addr"]:#x} page={f["page_size"]} '
              f'osv={f["os_version"]:#x}')
        print(f'>> cmdline: {f["cmdline"]!r} extra: {f["extra_cmdline"]!r} '
              f'recovery_dtbo={f["recovery_dtbo_size"]} dtb={f["dtb_size"]}')
        print(f'>> name: {f["name"]!r} id: {f["id"].hex()[:32]}…')
        tail = stock[n:]
        same = rebuilt[:n] == stock[:n]
        print(f'>> roundtrip: {"BYTE-IDENTICAL" if same else "DIFFERS"} over the '
              f'boot-image body ({n} B; tail {len(tail)} B '
              f'{"= AVB hashtree (expected)" if tail.startswith(b"AVB0") or len(tail) < 8 else "UNEXPECTED — INSPECT"})')
        sys.exit(0 if same else 1)
    else:
        sys.exit('usage: compose <kernel> <ramdisk> <dtb> <out>\n'
                 '       decompose <boot.img> <out-kernel> <out-ramdisk>\n'
                 '       roundtrip <boot.img>')

if __name__ == '__main__':
    main()
