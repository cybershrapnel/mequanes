# tools/analyze_eve_combat.py — pixel census of the FCEUX combat captures.
# Parses the 11-byte-hdr + 256x240x4 ARGB .raw dumps and counts enemy / whip sprite
# pixels in their screen regions (Eve is parked at x=120..135, so x>=140 is enemy-only).
import sys, os
BUILD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "rom", "build")

def parse(path):
    data = open(path, "rb").read()
    px = data[11:]
    W, H = 256, 240
    def get(x, y):
        i = (y * W + x) * 4
        return (px[i+1], px[i+2], px[i+3])   # ARGB -> RGB
    return get

# nesemu master-palette RGBs for the sprite colors we care about
PURPLE=(130,0,243); GREEN=(0,170,0); BLUE=(0,113,239); RED=(219,40,0)
def close(c, t, tol=64):
    return (c[0]-t[0])**2 + (c[1]-t[1])**2 + (c[2]-t[2])**2 <= tol*tol
def count(get, x0, x1, y0, y1, targets):
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            c = get(x, y)
            if any(close(c, t) for t in targets):
                n += 1
    return n

e = parse(os.path.join(BUILD, "fb_eve_enemy.raw"))
w = parse(os.path.join(BUILD, "fb_eve_whip.raw"))
sky = e(230, 30)
print("sky sample (230,30) =", sky)

# enemy: pal1 colors right of Eve (x>=140), body band y=190..220
enemy_px = count(e, 140, 240, 190, 216, [PURPLE, GREEN, BLUE])  # y<216 excludes the green ground rows
# whip: pal0 red beyond Eve's 16px width, waist band
whip_px  = count(w, 137, 153, 197, 212, [RED])
# sanity: whip red should be ~0 in the enemy frame (whip not yet active)
whip_in_enemy = count(e, 137, 153, 197, 212, [RED])

print("ENEMY frame: enemy-colored px (x>=140,y190-220) = %d" % enemy_px)
print("WHIP  frame: whip-red px (x137-153,y197-212)   = %d" % whip_px)
print("CONTROL: whip-red in ENEMY frame (expect ~0)    = %d" % whip_in_enemy)
# show a few real pixels from each region so FCEUX palette drift is visible
print("enemy-region samples:", [e(x, 205) for x in (160, 170, 180)])
print("whip-region samples:  ", [w(x, 204) for x in (138, 142, 148)])

ok = enemy_px > 20 and whip_px > 2 and whip_in_enemy < whip_px
print("RESULT:", "FCEUX COMBAT RENDER OK" if ok else "FCEUX ISSUE enemy=%d whip=%d ctl=%d" % (enemy_px, whip_px, whip_in_enemy))
sys.exit(0 if ok else 1)