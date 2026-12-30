# tools/eve_laser.py — M6 red eye laser: emit CHR tile 43 (beam segment) as asm bytes.
# Art: red glow (pal0 c1) frame around a white-hot core (pal0 c3), rows 2-5 only,
# so two adjacent slots read as one continuous beam. Uses eve_art's verified encoder.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from eve_art import LETTER, encode_tile

LASER = [
    "........",
    "........",
    ".RRRRRR.",
    "RWWWWWWR",
    "RWWWWWWR",
    ".RRRRRR.",
    "........",
    "........",
]

for r in LASER:
    assert len(r) == 8, r
assert LETTER.get("R") == (0, 1) and LETTER.get("W") == (0, 3), "Laser needs pal0 R=c1, W=c3"

data, clash = encode_tile(LASER, 0)   # pal0
assert clash is None, clash
assert len(data) == 16
print("; tile 43 (M6 laser segment, pal0 red+white):")
print("  .byte " + ",".join("$%02X" % b for b in data))
red = sum(r.count("R") for r in LASER)
white = sum(r.count("W") for r in LASER)
print("; expected px per tile: red=%d white=%d total=%d (x2 slots: red %d white %d)"
      % (red, white, red + white, red*2, white*2))