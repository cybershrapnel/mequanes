"""pixcheck.py - sample pixel colors from a rendered NES frame PNG.

Diagnostic: settles whether maze walls render as the wall color (BG color1
$16 red-orange) and open passages as the backdrop ($0F black), or vice
versa.  Point-samples known NT_DATA cells + prints the top color histogram.

Usage: python tools/pixcheck.py <frame.png> [x,y ...]
  Extra "x,y" args sample arbitrary pixels (e.g. HUD plaque checks).
  NT_DATA row 2 = $03,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,...
  so tile(11,2)=wall, tile(5,2)=open, tile(16,2)=open, tile(25,2)=wall.
"""
import sys
from collections import Counter

try:
    from PIL import Image
except ImportError:
    print("NO PIL")
    sys.exit(0)

img = Image.open(sys.argv[1]).convert("RGB")
W, H = img.size
print("size", W, H)

# (name, tile_col, tile_row) -> pixel = tile*8 + 4 (cell center)
samples = [
    ("WALL tile(11,2)", 11, 2),
    ("OPEN tile(5,2)", 5, 2),
    ("OPEN tile(16,2)", 16, 2),
    ("WALL tile(25,2)", 25, 2),
    ("OPEN tile(2,2)spawn-ish", 2, 2),
]
for name, c, r in samples:
    x, y = c * 8 + 4, r * 8 + 4
    print("%-24s @( %3d,%3d ) = %s" % (name, x, y, img.getpixel((x, y))))

# optional extra point samples: pixel coords "x,y"
for spec in sys.argv[2:]:
    x, y = (int(v) for v in spec.split(","))
    print("POINT %-17s @( %3d,%3d ) = %s" % ("", x, y, img.getpixel((x, y))))

c = Counter(img.getdata())
print("top colors (RGB: count):")
for rgb, n in c.most_common(6):
    print("   ", rgb, n)