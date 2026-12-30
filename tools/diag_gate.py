# tools/diag_gate.py — one-off diagnostic: walk to overworld screen 2 and dump
# an ASCII map of the gate region (W=white B=brown G=green .=other) to find
# what covers the gate art.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

BTN_START = 0x08; BTN_RIGHT = 0x80
OW_SCR = 0x27
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
WHITE = (255, 255, 255); BROWN = (65, 44, 0); GREEN = (0, 170, 0)

s = Sim(ROM); s.run(30); s.run(3, BTN_START)
f = 0
while s.rd(OW_SCR) != 2 and f < 600:
    s.run(1, BTN_RIGHT); f += 1
print("OW_SCR=%d after %d frames; P_X=%d" % (s.rd(OW_SCR), f, s.rd(0x10)))
ppu = s.bus.ppu
print("at render point: ppu.oam[3]=%02X ram0203=%02X GATE=%02X PPUCTRL=%02X FRAME=%02X"
      % (ppu.oam[3], s.bus.ram[0x203], s.rd(0x09), ppu.ctrl, s.rd(0x02)))
for k in range(4):
    s.run(1)
    print("  +%d frame: ppu.oam[3]=%02X ram0203=%02X GATE=%02X PPUCTRL=%02X FRAME=%02X"
          % (k+1, ppu.oam[3], s.bus.ram[0x203], s.rd(0x09), ppu.ctrl, s.rd(0x02)))
print("PPU state: scroll_x=%d scroll_y=%d fine_x=%d t=$%04X v=$%04X "
      "write_seq=%d scroll_phase=%d ctrl=$%02X mask=$%02X"
      % (ppu.scroll_x, ppu.scroll_y, ppu.fine_x, ppu.t, ppu.v,
         ppu.write_seq, ppu.scroll_phase, ppu.ctrl, ppu.mask))
print("attr nt[960..1023]:", " ".join("%02X" % b for b in ppu.nt[ppu.nt_phys(0)][960:1024]))
print("palram[0..15]:", " ".join("%02X" % b for b in ppu.palram[0:16]))
for tl in (44, 45, 54):
    print("chr tile %2d: %s" % (tl, " ".join("%02X" % b for b in ppu.chr[tl*16:tl*16+16])))
print("OAM slots 0-20 (Y,X,tl,attr):")
for i in range(21):
    o = i*4
    print("  %2d: %3d %3d %3d %02X" % (i, ppu.oam[o], ppu.oam[o+1], ppu.oam[o+2], ppu.oam[o+3]))
print("OAM slots 21-63 (Y,X,tl,attr) — only non-all-zero:")
for i in range(21, 64):
    o = i*4
    e = ppu.oam[o:o+4]
    if any(e):
        print("  %2d: %3d %3d %3d %02X" % (i, e[0], e[1], e[2], e[3]))
print("RAM $0200-$02FF:")
ram = s.bus.ram
for r0 in range(0x200, 0x300, 16):
    print("  %04X: %s" % (r0, " ".join("%02X" % b for b in ram[r0:r0+16])))
nt0 = ppu.nt[ppu.nt_phys(0)]
print("NT0 tile indices, rows 23-28 x cols 22-31:")
for r in range(23, 29):
    print("%3d " % r + " ".join("%3d" % nt0[r*32+c] for c in range(22, 32)))
fb = s.bus.ppu.render(pal)
print("region x228-255, y188-220:")
for y in range(188, 221):
    row = ""
    for x in range(228, 256):
        i = (y*256 + x)*3
        c = (fb[i], fb[i+1], fb[i+2])
        if c == WHITE: row += "W"
        elif c == BROWN: row += "B"
        elif c == GREEN: row += "G"
        else: row += "."
    print("%3d %s" % (y, row))
for (px, py) in [(245,194),(247,194),(246,193),(244,200),(242,216)]:
    i = (py*256+px)*3
    print("fb(%d,%d) = %s" % (px, py, tuple(fb[i:i+3])))
fb2 = s.bus.ppu.render(pal)
print("render deterministic:", bytes(fb) == bytes(fb2))
# manual recompute of the renderer's math for (245,194)
sy, sx = 194, 245
ty, tx = (sy >> 3) & 31, (sx >> 3) & 31
tile = nt0[(ty*32 + tx) & 0x3FF]
attr = nt0[(0x23C0 + (ty>>2)*8 + (tx>>2)) & 0x3FF]
taddr = tile*16 + (sy & 7)
p0 = ppu.chr[taddr]; p1 = ppu.chr[taddr+8]
bit = 7 - (sx & 7)
cid = (((p1 >> bit) & 1) << 1) | ((p0 >> bit) & 1)
print("manual (245,194): tile=%d attr=%d taddr=%d p0=%02X p1=%02X bit=%d cid=%d"
      % (tile, attr, taddr, p0, p1, bit, cid))