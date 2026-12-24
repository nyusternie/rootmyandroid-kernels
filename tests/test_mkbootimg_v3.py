# tests/test_mkbootimg_v3.py — unit tests for the boot image composer.
# The ground truth everywhere = the STOCK redfin boot.img parsed live
# (2026-12-23): header 1580 bytes, os_version 0x1c00017b = 14.0.0 /
# 2023-11, kernel section LZ4 at page 4096, ramdisk page-aligned after.
import importlib.util
import struct
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1] / 'tools'
_spec = importlib.util.spec_from_file_location(
    'mkbootimg_v3', TOOLS / 'mkbootimg-v3.py')
mk = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(mk)

PAGE = 4096
STOCK_OS_RAW = 0x1C00017B  # decoded live from the stock UP1A image


def test_os_version_encoding_matches_stock():
    # The live-parsed stock field is the regression anchor.
    assert mk.os_version_field('14.0.0', '2023-11') == STOCK_OS_RAW


def test_os_version_decode_roundtrip():
    v = mk.os_version_field('11.0.0', '2020-09')
    assert ((v >> 25) & 0x7f, (v >> 18) & 0x7f, (v >> 11) & 0x7f) == (11, 0, 0)
    assert (((v >> 4) & 0x7f) + 2000, v & 0xF) == (2020, 9)


def _compose(tmp_path, kernel=b'K' * 100, ramdisk=b'R' * 50):
    k, r = tmp_path / 'k.bin', tmp_path / 'r.img'
    k.write_bytes(kernel)
    r.write_bytes(ramdisk)
    out = tmp_path / 'boot.img'
    mk.compose(str(k), str(r), '14.0.0', '2023-11', str(out))
    return out.read_bytes(), kernel, ramdisk


def test_compose_header_fields(tmp_path):
    img, kernel, ramdisk = _compose(tmp_path)
    assert img[:8] == b'ANDROID!'
    ks, rs, osv, hsz = struct.unpack('<4I', img[8:24])
    assert ks == len(kernel) and rs == len(ramdisk)
    assert osv == STOCK_OS_RAW
    assert hsz == 1580
    assert struct.unpack('<I', img[40:44])[0] == 3   # header_version
    assert len(img) == PAGE + ks + (PAGE - ks % PAGE) % PAGE + rs


def test_compose_kernel_starts_on_page_boundary(tmp_path):
    img, kernel, _ = _compose(tmp_path)
    assert img[PAGE:PAGE + len(kernel)] == kernel   # kernel @ 4096


def test_compose_ramdisk_page_aligned(tmp_path):
    import math
    img, _, ramdisk = _compose(tmp_path, kernel=b'K' * 100)
    r_off = PAGE + math.ceil(100 / PAGE) * PAGE
    assert img[r_off:r_off + len(ramdisk)] == ramdisk
    # and everything between kernel end and ramdisk start is padding
    assert img[PAGE + 100:r_off].strip(b'\x00') == b''


def test_roundtrip_accepts_composed_image(tmp_path, monkeypatch, capsys):
    img, _, _ = _compose(tmp_path, kernel=b'K' * 4096, ramdisk=b'R' * 4096)
    stock = tmp_path / 'stock.img'
    stock.write_bytes(img)
    monkeypatch.setattr(sys, 'argv', ['x', 'x', 'x', '0.0.0', '2000-01',
                                     str(stock), 'roundtrip'])
    mk.__name__ = '__main__'  # force the entry block if run via import
    try:
        exec(compile(open(TOOLS / 'mkbootimg-v3.py').read(), 'mk', 'exec'),
             {'__name__': '__not_main__'})  # import side is inert
    except SystemExit as e:
        assert e.code in (0, None)
    out = capsys.readouterr().out
    assert 'kernel 4096 + ramdisk 4096' in out
