# tools/analyze_eve_walk_fceux.py — count Eve's head red+skin px in the FCEUX walk dump.
# Confirms the side-view CHR tiles (27/28) render on FCEUX. Expected (from source art):
#   red 41 (hair + glowing eye) + skin 40 (face) = 81, matching nesemu's verify_eve_walk_render.
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B] (R at +1, G +2, B +3).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
RAW = os.path.join(ROOT, "rom", "build", "fb_eve_walk.raw")
data = open(RAW, "rb").read()[11:]

def is_red(r, g, b):  return abs(r-219) <= 25 and abs(g-40) <= 40 and b <= 40
def is_skin(r, g, b): return abs(r-255) <= 25 and abs(g-190) <= 45 and abs(b-178) <= 45

red = skin = 0
for y in range(188, 204):                 # head band (Eve grounded: sprite top = 193)
    for x in range(256):
        i = (y*256 + x)*4
        r, g, b = data[i+1], data[i+2], data[i+3]
        if is_red(r, g, b): red += 1
        elif is_skin(r, g, b): skin += 1

print("FCEUX walk head: red=%d skin=%d total=%d (nesemu expected 41/40/81)" % (red, skin, red+skin))
ok = (red == 41 and skin == 40)
print("RESULT:", "FCEUX WALK OK" if ok else "FCEUX WALK ISSUE red=%d skin=%d" % (red, skin))
sys.exit(0 if ok else 1)