# tools/analyze_eve_hearts_fceux.py — census the FCEUX hearts dump (HP=3 => 3 full hearts).
# Hearts: OAM slots 13-15 at Y=16 (screen rows 17-24), X=16/24/32, tile 23, pal0 red.
# Reference (both emulators, M3+): 96 red px, x-bbox (16,39). The probe now dumps the
# OVERWORLD hub (hearts show there too since M6) — same HUD, same census.
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
RAW = os.path.join(ROOT, "rom", "build", "fb_eve_hearts.raw")
data = open(RAW, "rb").read()[11:]

red = 0
xs = []
for y in range(10, 32):
    for x in range(0, 64):
        i = (y*256 + x)*4
        r, g, b = data[i+1], data[i+2], data[i+3]
        if r > 180 and g < 90 and b < 90:
            red += 1
            xs.append(x)
bbox = (min(xs), max(xs)) if xs else None
print("FCEUX hearts: red=%d (expect 96)  x-bbox=%s (expect (16, 39))" % (red, bbox))
ok = (red == 96 and bbox == (16, 39))
print("RESULT:", "FCEUX HEARTS OK" if ok else "FCEUX HEARTS ISSUE red=%d bbox=%s" % (red, bbox))
sys.exit(0 if ok else 1)