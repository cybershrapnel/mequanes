# tools/analyze_eve_heartdrop_fceux.py — census the FCEUX heart-drop dump.
# Log-derived window (standing FCEUX rule): the heart sits at (DROP_X, 208),
# sprite top = 209; census red in x DROP_X..+7, y 209..216. Expected red count
# is COMPUTED from the ROM's CHR bytes (tile 23), never hand-counted.
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
log = open(os.path.join(BUILD, "probe_fceux_heartdrop.txt")).read()

m = re.search(r"DROP ST=(\d+) X=(\d+) Y=(\d+) DEFEATS=(\d+) HP=(\d+) cyc=(\d+)", log)
assert m, "no DROP line"
st, dx, dy, defeats, hp, cyc = (int(g) for g in m.groups())
m2 = re.search(r"SLOT24 Y=(\d+) tile=(\d+) attr=(\d+) X=(\d+)", log)
assert m2, "no SLOT24 line"
s_y, s_tile, s_attr, s_x = (int(g) for g in m2.groups())
m3 = re.search(r"FINAL DROP_ST=(\d+) HP=(\d+) P_X=(\d+) walked=(\d+) waited=(\d+)", log)
assert m3, "no FINAL line"
f_st, f_hp = int(m3.group(1)), int(m3.group(2))

drop_ok = (st == 1 and dy == 208 and defeats == 2 and hp == 3)
slot_ok = (s_y == 208 and s_tile == 23 and s_attr == 0 and s_x == dx)
final_ok = (f_st == 0 and f_hp == 3)

rom = open(os.path.join(ROOT, "rom", "build", "eve.nes"), "rb").read()
chr_base = len(rom) - 8192
t23 = rom[chr_base + 23*16 : chr_base + 24*16]
exp_red = 0
for r in range(8):
    for c in range(8):
        bit = 7 - c
        cid = (((t23[8+r] >> bit) & 1) << 1) | ((t23[r] >> bit) & 1)
        if cid == 1:
            exp_red += 1

data = open(os.path.join(BUILD, "fb_eve_heartdrop.raw"), "rb").read()[11:]
RED = (219, 40, 0)
n = 0
for y in range(209, 217):
    for x in range(dx, dx + 8):
        i = (y * 256 + x) * 4
        if (data[i+1], data[i+2], data[i+3]) == RED:
            n += 1
census_ok = n == exp_red
print("drop: st=%d@( %d,%d) defeats=%d hp=%d | slot24 Y%d t%d a%d X%d | final st=%d hp=%d"
      % (st, dx, dy, defeats, hp, s_y, s_tile, s_attr, s_x, f_st, f_hp))
print("census red=%d expect=%d" % (n, exp_red))

ok = drop_ok and slot_ok and final_ok and census_ok
print("RESULT:", "FCEUX HEARTDROP OK" if ok else "FCEUX HEARTDROP ISSUE")
sys.exit(0 if ok else 1)