# tools/probe_eve_pad.py — diagnostic: map nesemu joy1 bits -> eve PAD_STATE/PAD_EDGE.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim

PAD_STATE = 0x0A
PAD_EDGE  = 0x0B
NES = ["A","B","Select","Start","Up","Down","Left","Right"]  # nesemu joy1 bit0..7

s = Sim(os.path.join(ROOT, "rom", "build", "eve.nes"))
s.run(6)
print("joy1 bit -> PAD_STATE / PAD_EDGE (eve BTN: R=$01 L=$02 D=$04 U=$08 Start=$10 Sel=$20 B=$40 A=$80)")
for b in range(8):
    v = 1 << b
    s.run(1, v)                 # press for one frame
    pe = s.rd(PAD_EDGE)         # edge is only valid on the press frame
    ps = s.rd(PAD_STATE)
    print("  joy1 $%02X (%-6s) -> PAD_STATE $%02X  PAD_EDGE $%02X  edgeBits %s"
          % (v, NES[b], ps, pe, [i for i in range(8) if (pe >> i) & 1]))
    s.run(1, 0)                 # release