#!/usr/bin/env python3
"""hexview.py — NES-aware hex viewer / dumper (mequanes RE tool).

Classic hex+ASCII dump of a ROM with the iNES header decoded inline, plus a CHR
tile ASCII-art mode so you can eyeball a ROM's graphics right in the terminal.

Usage:
    python tools/hexview.py <rom>                          # NES-annotated dump
    python tools/hexview.py <rom> --addr 0x8000 --len 256  # a slice
    python tools/hexview.py <rom> --chr                    # CHR tiles 0..15
    python tools/hexview.py <rom> --chr --tiles 2 6        # tiles 2..5
"""
import sys, os, argparse
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from nesemu import parse_ines


def nes_header(data):
    if len(data) < 16 or data[:4] != b"NES\x1a":
        print("(not an iNES ROM — raw dump)")
        return
    prg, chr8 = data[4], data[5]
    f6, f7 = data[6], data[7]
    mapper = (f6 >> 4) | ((f7 >> 4) << 4)
    mir = "vertical" if (f6 & 1) else ("four-screen" if (f6 & 8) else "horizontal")
    trainer = 512 if (f6 & 4) else 0
    prg_b, chr_b = prg * 16384, chr8 * 8192
    print("iNES: PRG %dx16KiB  CHR %dx8KiB  mapper %d  mirror %s%s" %
          (prg, chr8, mapper, mir, "  +battery" if (f6 & 2) else ""))
    print("  header @0x0000 (16B) | PRG @0x%04X (%dB) | CHR @0x%04X (%dB)%s" %
          (16 + trainer, prg_b, 16 + trainer + prg_b, chr_b,
           " | trainer 512B" if trainer else ""))
    print()


def hexdump(data, base=0, length=None):
    view = data[base:base + length] if length else data[base:]
    for off in range(0, len(view), 16):
        chunk = view[off:off + 16]
        hx = " ".join("%02X" % b for b in chunk).ljust(16 * 3 - 1)
        asc = "".join(chr(b) if 32 <= b < 127 else "." for b in chunk)
        print("%08X  %s  |%s|" % (base + off, hx, asc))


def chr_art(chr_rom, t0, t1):
    t1 = min(t1, len(chr_rom) // 16)
    for t in range(t0, t1):
        base = t * 16
        print("tile $%02X:" % t)
        for row in range(8):
            p0 = chr_rom[base + row]
            p1 = chr_rom[base + 8 + row]
            cells = []
            for c in range(8):
                bit = 7 - c
                ci = ((p0 >> bit) & 1) | (((p1 >> bit) & 1) << 1)
                cells.append("#" if ci else ".")
            print("   " + "".join(cells))
        print()


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rom")
    ap.add_argument("--addr", type=lambda x: int(x, 0), default=0)
    ap.add_argument("--len", type=int, default=256)
    ap.add_argument("--chr", action="store_true", help="CHR tiles as ASCII art")
    ap.add_argument("--tiles", nargs=2, type=lambda x: int(x, 0), default=[0, 16],
                    metavar=("T0", "T1"))
    a = ap.parse_args()

    data = open(a.rom, "rb").read()
    if a.chr:
        prg, chr_rom, mirror = parse_ines(a.rom)
        chr_art(chr_rom, a.tiles[0], a.tiles[1])
    else:
        nes_header(data)
        hexdump(data, a.addr, a.len)


if __name__ == "__main__":
    main()