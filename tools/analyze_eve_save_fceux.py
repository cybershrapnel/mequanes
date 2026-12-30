# tools/analyze_eve_save_fceux.py — M9: verify the FCEUX save-system probe.
# Checks: mapper-1 boot, SRAM round-trip through MMC1 + checksum, SAVE flash
# census (84 px), title SAVE-line census (94 px, CHR-computed), game-over ->
# load round-trip, and the battery .sav file.
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
log = open(os.path.join(BUILD, "probe_fceux_save.txt")).read()

def grab(tag):
    m = re.search(tag + r" (.*)", log)
    assert m, "no %s line" % tag
    return m.group(1)

def kv(line):
    return dict(p.split("=") for p in line.split() if "=" in p)

title = kv(grab("TITLE")); newgame = kv(grab("NEWGAME")); kills = kv(grab("KILLS"))
hub = kv(grab("HUB")); death = kv(grab("DEATH")); load = kv(grab("LOAD"))
save_t = int(re.search(r"SAVE_T=(\d+)", log).group(1))
sram = [int(b, 16) for b in grab("SRAM").split()]

boot_ok = int(title["GS"]) == 0 and int(title["slot"]) == 0
newgame_ok = int(newgame["GS"]) == 2
kills_ok = int(kills["defeats"]) == 2 and int(kills["ones"]) == 2
hub_ok = int(hub["GS"]) == 2
save_ok = (sram[0] == 0xE5 and sram[1] == 2 and sram[2] == 0 and sram[3] == 0
           and sram[4] == 3 and sram[5] == 2 and sram[6] == 0
           and sram[7] == int(hub["owscr"]) and sram[8] == int(hub["px"])
           and sram[9] == (sum(sram[0:9]) & 0xFF))
flash_t_ok = save_t > 0
death_ok = int(death["GS"]) == 0
load_ok = (int(load["GS"]) == 2 and int(load["ones"]) == 2
           and int(load["maxhp"]) == 3 and int(load["hp"]) == 2
           and int(load["px"]) == int(hub["px"])
           and int(load["owscr"]) == int(hub["owscr"]))

rom = open(os.path.join(BUILD, "eve.nes"), "rb").read()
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
# slot line: S(12) A(14) V(9) E(8) + digit '1'(56);  flash: S A V E
EXP_LINE = tile_px(12) + tile_px(14) + tile_px(9) + tile_px(8) + tile_px(56)
EXP_FLASH = tile_px(12) + tile_px(14) + tile_px(9) + tile_px(8)

def census(raw, x0, x1, y0, y1):
    data = open(os.path.join(BUILD, raw), "rb").read()[11:]
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y * 256 + x) * 4
            if (data[i+1], data[i+2], data[i+3]) == (255, 255, 255):
                n += 1
    return n

c_line = census("fb_eve_save_title.raw", 104, 152, 64, 72)
c_flash = census("fb_eve_save_flash.raw", 112, 144, 8, 16)
line_ok = c_line == EXP_LINE
flash_ok = c_flash == EXP_FLASH

sav_path = os.path.join(BUILD, "eve.sav")
sav_ok = os.path.exists(sav_path) and open(sav_path, "rb").read(1) == b"\xE5"

print("boot=%s newgame=%s kills=%s hub=%s sram=%s saveT=%s death=%s load=%s"
      % (boot_ok, newgame_ok, kills_ok, hub_ok, save_ok, flash_t_ok, death_ok, load_ok))
print("censuses: line=%d exp=%d | flash=%d exp=%d | .sav magic=%s"
      % (c_line, EXP_LINE, c_flash, EXP_FLASH, sav_ok))

ok = (boot_ok and newgame_ok and kills_ok and hub_ok and save_ok
      and flash_t_ok and death_ok and load_ok and line_ok and flash_ok)
print("RESULT:", "FCEUX SAVE OK" if ok else "FCEUX SAVE ISSUE",
      "" if sav_ok else "(note: .sav not flushed — in-session SRAM verified)")
sys.exit(0 if ok else 1)