# tools/analyze_eve_boss_fceux.py — census the FCEUX boss dumps.
# Bar region x96-160 y8-16 (8 white segments = 512 px over the baseline);
# STAGE CLEAR text region x80-168 y64-72, expected px COMPUTED from the
# ROM's CHR glyph bytes (S,T,A,G,E,_,C,L,E,A,R).
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
log = open(os.path.join(BUILD, "probe_fceux_boss.txt")).read()

def grab(tag):
    m = re.search(tag + r" (.*)", log)
    assert m, "no %s line" % tag
    return dict(kv.split("=") for kv in m.group(1).split())

sp = grab("SPAWN"); win = grab("WIN"); hub = grab("HUB")
hits = [int(m) for m in re.findall(r"HIT hp=(\d+)", log)]
spawn_ok = (int(sp["ST"]) == 1 and int(sp["HP"]) == 8 and int(sp["AL"]) == 0
            and int(sp["s27Y"]) == 193 and int(sp["s27t"]) == 66
            and int(sp["s27a"]) == 1
            and int(sp["s35Y"]) == 209 and int(sp["s35t"]) == 74)
hits_ok = hits == [7, 6, 5, 4, 3, 2, 1, 0]
win_ok = (int(win["ST"]) == 2 and int(win["GS"]) == 3
          and int(win["s27Y"]) == 0xF0)
hub_ok = int(hub["GS"]) == 2 and int(hub["ST"]) == 2

rom = open(os.path.join(ROOT, "rom", "build", "eve.nes"), "rb").read()
chr_base = len(rom) - 8192
def tile_px(t):
    d = rom[chr_base + t*16 : chr_base + t*16 + 16]
    n = 0
    for r in range(8):
        for c in range(8):
            bit = 7 - c
            if ((d[r] >> bit) & 1) or ((d[8+r] >> bit) & 1):
                n += 1
    return n
EXP_TEXT = (tile_px(12) + tile_px(13) + tile_px(14) + tile_px(75) + tile_px(8)
            + tile_px(76) + tile_px(77) + tile_px(8) + tile_px(14) + tile_px(11))

def census(raw, x0, x1, y0, y1):
    data = open(os.path.join(BUILD, raw), "rb").read()[11:]
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y * 256 + x) * 4
            if (data[i+1], data[i+2], data[i+3]) == (255, 255, 255):
                n += 1
    return n

base = census("fb_eve_bossbase.raw", 96, 160, 8, 16)
bar = census("fb_eve_boss.raw", 96, 160, 8, 16)
text = census("fb_eve_win.raw", 80, 168, 64, 72)
bar_ok = bar - base == 8 * 64
text_ok = text == EXP_TEXT
print("spawn ok=%s | hits=%s | bar %d-%d=%d (exp 512) | text=%d exp=%d | win ok=%s hub ok=%s"
      % (spawn_ok, hits, bar, base, bar - base, text, EXP_TEXT, win_ok, hub_ok))

ok = spawn_ok and hits_ok and bar_ok and text_ok and win_ok and hub_ok
print("RESULT:", "FCEUX BOSS OK" if ok else "FCEUX BOSS ISSUE")
sys.exit(0 if ok else 1)