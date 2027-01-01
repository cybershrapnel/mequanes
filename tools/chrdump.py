#!/usr/bin/env python3
"""chrdump.py — extract CHR graphics from an iNES ROM as a PNG sprite sheet
(mequanes RE tool).

CHR ROM stores 2bpp PLANAR tiles: every 8x8 tile is 16 bytes — bytes 0-7 are
plane0 (bit0 of each pixel's colour) for rows 0-7, bytes 8-15 are plane1 (bit1).
    colour = plane0_bit | (plane1_bit << 1)        (0..3)
This renders every tile into one PNG sprite sheet so you can SEE a ROM's
graphics (sprites, tiles, font) instead of reading hex.  CHR carries no palette
information (palettes live in PRG/palette-RAM), so tiles are drawn with a
grayscale ramp: 0=black 1=dark-grey 2=light-grey 3=white.

Usage:
    python tools/chrdump.py <rom.nes> [-o sheet.png] [--cols 16] [--scale 4]
                            [--max N]
"""
import sys, os, argparse
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from nesemu import parse_ines, write_png

RAMP = [(0, 0, 0), (85, 85, 85), (170, 170, 170), (255, 255, 255)]


def render_tile(chr_rom, tile, scale):
    """Return an (8*scale)x(8*scale) RGB bytearray for one CHR tile, or None."""
    base = tile * 16
    if base + 16 > len(chr_rom):
        return None
    W = 8 * scale
    px = bytearray(W * W * 3)
    for row in range(8):
        p0 = chr_rom[base + row]
        p1 = chr_rom[base + 8 + row]
        for col in range(8):
            bit = 7 - col
            ci = ((p0 >> bit) & 1) | (((p1 >> bit) & 1) << 1)
            r, g, b = RAMP[ci]
            for sy in range(scale):
                for sx in range(scale):
                    x = col * scale + sx
                    y = row * scale + sy
                    i = (y * W + x) * 3
                    px[i], px[i + 1], px[i + 2] = r, g, b
    return px


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("rom")
    ap.add_argument("-o", "--out", default=None)
    ap.add_argument("--cols", type=int, default=16)
    ap.add_argument("--scale", type=int, default=4)
    ap.add_argument("--max", type=int, default=0, help="limit tile count (0=all)")
    a = ap.parse_args()

    prg, chr_rom, mirror = parse_ines(a.rom)
    ntiles = len(chr_rom) // 16
    if a.max:
        ntiles = min(ntiles, a.max)
    cols = min(a.cols, ntiles) if ntiles else 1
    rows = (ntiles + cols - 1) // cols if ntiles else 1
    scale = a.scale
    TW = 8 * scale
    W, H = cols * TW, rows * TW
    sheet = bytearray(W * H * 3)
    for t in range(ntiles):
        tp = render_tile(chr_rom, t, scale)
        if tp is None:
            break
        cx, cy = (t % cols) * TW, (t // cols) * TW
        for y in range(TW):
            src = y * TW * 3
            dst = ((cy + y) * W + cx) * 3
            sheet[dst:dst + TW * 3] = tp[src:src + TW * 3]

    out = a.out or (os.path.splitext(os.path.basename(a.rom))[0] + "_chr.png")
    write_png(out, W, H, sheet)
    print("wrote %s — %d tiles in a %dx%d grid (each tile %dx%d px)"
          % (out, ntiles, cols, rows, TW, TW))


if __name__ == "__main__":
    main()