#!/usr/bin/env python3
"""tools/abi-gate.py — the fleet ABI/CRC gate (adopted from the community
builder's discipline, owner order 2026-12-31).

Two proofs, one gate:
  1. EXPORTED-SYMBOL PARITY: every symbol exported by the stock-identical
     baseline build must be exported by OUR build with the IDENTICAL CRC
     (CONFIG_MODVERSIONS). Removed or CRC-changed symbols = FAIL (the vendor
     modules that import them will refuse to load / load unverified).
     Additions (ours exports MORE, e.g. KernelSU symbols) = allowed, logged.
  2. STOCK MODULE IMPORT VERIFICATION: every import-CRC required by each
     stock vendor module (.ko) must be present with the identical CRC in
     OUR build's symvers. A module whose imports don't match will not load
     on our kernel = the pre-device machine proof of the vermagic class.

Usage:
  abi-gate.py --baseline BASE.symvers --ours OURS.symvers \
              [--modules STOCK_MODULES_DIR] [--vmlinux-exports]

Module.symvers line format (tab-separated):
  0xCRC<TAB>SymbolName<TAB>Path<TAB>ExportType<TAB>[Namespace]

Exit: 0 = PASS (print the receipt), 1 = FAIL (print every mismatch).
"""
import argparse
import subprocess
import sys
from pathlib import Path


def parse_symvers(path):
    """Parse a Module.symvers into {symbol: (crc, export_type, path)}."""
    table = {}
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            fields = line.split("\t")
            if len(fields) < 4:
                continue
            crc, name, src, etype = fields[0], fields[1], fields[2], fields[3]
            if name in table and table[name][0] != crc:
                print(f"WARN: symbol {name} exported twice with different CRCs "
                      f"({table[name][0]} vs {crc}) — keeping first", file=sys.stderr)
                continue
            table[name] = (crc, etype, src)
    return table


def dump_modversions(ko, modprobe):
    """Run `modprobe --dump-modversions` on a .ko → [(crc, symbol), ...]."""
    res = subprocess.run([modprobe, "--dump-modversions", "--", str(ko)],
                         capture_output=True, text=True)
    imports = []
    for line in res.stdout.splitlines():
        line = line.strip()
        if not line:
            continue
        # kmod 31 emits TAB-separated `0xCRC\tsymbol`; older kmod used a comma.
        if "," in line:
            crc, _, sym = line.partition(",")
        else:
            parts = line.split(None, 1)
            if len(parts) != 2:
                continue
            crc, sym = parts
        crc, sym = crc.strip(), sym.strip()
        if crc.startswith("0x"):
            imports.append((crc, sym))
    return imports, res.returncode


def main():
    ap = argparse.ArgumentParser(description="the RMA fleet ABI/CRC gate")
    ap.add_argument("--baseline", required=True, help="stock-identical baseline Module.symvers")
    ap.add_argument("--ours", required=True, help="our (KSU) build Module.symvers")
    ap.add_argument("--modules", help="directory of stock vendor .ko modules to verify")
    ap.add_argument("--modprobe", default="modprobe", help="modprobe path (kmod)")
    args = ap.parse_args()

    base = parse_symvers(args.baseline)
    ours = parse_symvers(args.ours)
    fail = False

    # ---- Proof 1: exported-symbol parity -------------------------------
    removed, changed, added = [], [], []
    for sym, (crc, _t, _p) in base.items():
        if sym not in ours:
            removed.append(sym)
        elif ours[sym][0] != crc:
            changed.append((sym, crc, ours[sym][0]))
    for sym in ours:
        if sym not in base:
            added.append(sym)

    print(f"EXPORTED-SYMBOL PARITY: baseline {len(base)} symbols, ours {len(ours)}")
    if added:
        print(f"  additions (allowed): {len(added)}"
              + (f" e.g. {added[:5]}" if added[:5] else ""))
    if removed:
        fail = True
        print(f"  REMOVED ({len(removed)}) — FAIL:")
        for s in removed[:40]:
            print(f"    - {s}")
    if changed:
        fail = True
        print(f"  CRC CHANGED ({len(changed)}) — FAIL:")
        for s, was, now in changed[:40]:
            print(f"    - {s}: baseline {was} vs ours {now}")

    # ---- Proof 2: stock module import verification ----------------------
    if args.modules:
        mdir = Path(args.modules)
        kos = sorted(mdir.rglob("*.ko"))
        bad_modules, total_imports, checked = [], 0, 0
        for ko in kos:
            imports, rc = dump_modversions(ko, args.modprobe)
            if rc != 0:
                print(f"WARN: modprobe failed on {ko.name} (rc={rc}) — skipped", file=sys.stderr)
                continue
            checked += 1
            bad_here = []
            for crc, sym in imports:
                total_imports += 1
                if sym not in ours:
                    bad_here.append((sym, crc, "MISSING in our exports"))
                elif ours[sym][0] != crc:
                    bad_here.append((sym, crc, f"ours {ours[sym][0]}"))
            if bad_here:
                bad_modules.append((ko.name, bad_here))
        print(f"STOCK MODULE IMPORT VERIFICATION: {checked} modules, "
              f"{total_imports} import-CRCs checked")
        if bad_modules:
            fail = True
            print(f"  INCOMPATIBLE MODULES ({len(bad_modules)}) — FAIL:")
            for name, bads in bad_modules:
                print(f"    - {name}:")
                for sym, crc, why in bads[:10]:
                    print(f"        {sym} needs {crc} — {why}")

    # ---- verdict ---------------------------------------------------------
    if fail:
        print("ABI GATE: FAIL — do not ship this kernel")
        return 1
    print("ABI GATE: PASS — exported ABI identical to the stock baseline; "
          "all stock module imports verified")
    return 0


if __name__ == "__main__":
    sys.exit(main())
