# tools/analyze_eve_levelup_fceux.py — census the FCEUX level-up dumps.
# Heart band x16-55, y17-24 (5 heart slots, X=16..48). Expected red counts
# COMPUTED from the ROM's CHR bytes (tile 23 full = 32 px): level 2 = 4*32 =
# 128, level 3 = 5*32 = 160.
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
log = open(os.path.join(BUILD, "probe_fceux_levelup.txt")).read()

def grab(tag):
    m = re.search(tag + r" (.*)", log)
    assert m, "no %s line" % tag
    return dict(kv.split("=") for kv in m.group(1).split())

l1 = grab("LVL1"); l2 = grab("LVL2"); l3 = grab("LVL3")
lvl1_ok = (int(l1["MAX"]) == 3 and int(l1["HP"]) == 3
           and int(l1["s25Y"]) == 0xF0 and int(l1["s26Y"]) == 0xF0)
lvl2_ok = (int(l2["MAX"]) == 4 and int(l2["HP"]) == 4
           and int(l2["s25Y"]) == 16 and int(l2["s25t"]) == 23
           and int(l2["s25X"]) == 40 and int(l2["s26Y"]) == 0xF0)
lvl3_ok = (int(l3["MAX"]) == 5 and int(l3["HP"]) == 5
           and int(l3["s26Y"]) == 16 and int(l3["s26t"]) == 23
           and int(l3["s26a"]) == 0 and int(l3["s26X"]) == 48
           and int(l3["defeats"]) == 25)

rom = open(os.path.join(ROOT, "rom", "build", "eve.nes"), "rb").read()
chr_base = len(rom) - 8192
d = rom[chr_base + 23*16 : chr_base + 24*16]
FULL = sum(bin((d[r] >> (7-c)) & 1 or (d[8+r] >> (7-c)) & 1).count("1")
           for r in range(8) for c in range(8))

def census(raw):
    data = open(os.path.join(BUILD, raw), "rb").read()[11:]
    n = 0
    for y in range(17, 25):
        for x in range(16, 56):
            i = (y * 256 + x) * 4
            if (data[i+1], data[i+2], data[i+3]) == (219, 40, 0):
                n += 1
    return n

c2 = census("fb_eve_lvl2.raw")
c3 = census("fb_eve_lvl3.raw")
c2_ok = c2 == 4 * FULL
c3_ok = c3 == 5 * FULL
print("lvl1 ok=%s | lvl2 ok=%s census=%d exp=%d | lvl3 ok=%s census=%d exp=%d (full=%d)"
      % (lvl1_ok, lvl2_ok, c2, 4*FULL, lvl3_ok, c3, 5*FULL, FULL))

ok = lvl1_ok and lvl2_ok and lvl3_ok and c2_ok and c3_ok
print("RESULT:", "FCEUX LEVELUP OK" if ok else "FCEUX LEVELUP ISSUE")
sys.exit(0 if ok else 1)