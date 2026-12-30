# tools/eve_gate.py — M6 overworld: CHR tiles 44 (gate arch top) + 45 (gate body).
# BG palette 0 (attr table stays zero): white = c1, dark brown = c3. Monkey-patches
# eve_art.LETTER for BG colors, reuses the verified planar encoder.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eve_art
eve_art.LETTER = {"W": (0, 1), "B": (0, 3)}     # BG pal0: c1 white, c3 dark brown
from eve_art import encode_tile

GATE_TOP = [
    "..WWWW..",
    ".WWWWWW.",
    "WBBBBBBW",
    "WBBBBBBW",
    "WBBBBBBW",
    "WBBBBBBW",
    "WBBBBBBW",
    "WBBBBBBW",
]
GATE_BODY = ["WBBBBBBW"] * 8

for name, art in (("44 (gate top)", GATE_TOP), ("45 (gate body)", GATE_BODY)):
    for r in art:
        assert len(r) == 8, r
    data, clash = encode_tile(art, 0)
    assert clash is None, clash
    w = sum(r.count("W") for r in art)
    b = sum(r.count("B") for r in art)
    print("; tile %s: white=%d brown=%d" % (name, w, b))
    print("  .byte " + ",".join("$%02X" % x for x in data))

wt = sum(r.count("W") for r in GATE_TOP)
bt = sum(r.count("B") for r in GATE_TOP)
wb = sum(r.count("W") for r in GATE_BODY)
bb = sum(r.count("B") for r in GATE_BODY)
print("; on-screen gate (top + 2 bodies, one nametable shown): white=%d brown=%d total=%d"
      % (wt + 2*wb, bt + 2*bb, wt + bt + 2*(wb + bb)))