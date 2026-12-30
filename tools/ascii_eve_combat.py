# tools/ascii_eve_combat.py — ASCII map of the FCEUX combat frames so the enemy/whip
# positions (or absence) are visible in text. Colors -> letters; sky -> '.'.
import sys, os
BUILD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "rom", "build")
def parse(path):
    px = open(path, "rb").read()[11:]
    W = 256
    def get(x, y):
        i = (y*W + x)*4
        return (px[i+1], px[i+2], px[i+3])
    return get
PURPLE=(130,0,243); GREEN=(0,170,0); BLUE=(0,113,239); RED=(219,40,0)
SKY=(93,150,255); WHITE=(255,255,255); SKIN=(255,190,178)
def classify(c):
    def close(t): return (c[0]-t[0])**2+(c[1]-t[1])**2+(c[2]-t[2])**2 <= 50**2
    if close(SKY): return '.'
    if close(WHITE): return 'W'
    if close(PURPLE): return 'P'
    if close(GREEN): return 'G'
    if close(BLUE): return 'B'
    if close(RED): return 'R'
    if close(SKIN): return 'S'
    return '?'
X0, X1, Y0, Y1 = 108, 205, 186, 222
for name in ("fb_eve_enemy.raw", "fb_eve_whip.raw"):
    get = parse(os.path.join(BUILD, name))
    print("=== %s  (x=%d..%d, y=%d..%d) ===" % (name, X0, X1, Y0, Y1))
    print("     " + "".join(str(((X0+i)//10)%10) for i in range(X1-X0+1)))
    print("     " + "".join(str((X0+i)%10) for i in range(X1-X0+1)))
    for y in range(Y0, Y1):
        print("%3d  %s" % (y, "".join(classify(get(x, y)) for x in range(X0, X1+1))))
    print()