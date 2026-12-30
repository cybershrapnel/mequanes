# tools/analyze_eve_score_fceux.py — census the FCEUX score-HUD dump.
# Log-derived expectation (position-independent): the band y16-24 x216-240
# holds ONLY the score digits (white, sprite pal0 cid 3 = $3F13); expected
# white count = sum of white_count(d) over the digits the ROM says are
# visible (ones always; tens when score>=10; hundreds when >=100), computed
# from tools/eve_digits.py — never hand-counted. Also checks the ZP odometer
# against E_DEFEATS and the OAM slot state (hide = Y=240=$F0).
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from eve_digits import white_count
BUILD = os.path.join(ROOT, "rom", "build")
data = open(os.path.join(BUILD, "fb_eve_score.raw"), "rb").read()[11:]
log = open(os.path.join(BUILD, "probe_fceux_score.txt")).read()

m = re.search(r"SCORE_ONES=(\d+) SCORE_TENS=(\d+) SCORE_HUND=(\d+) "
              r"E_DEFEATS=(\d+) EVE_HP=(\d+) cyc=(\d+)", log)
assert m, "no score ground-truth line found"
ones, tens, hund, defeats, hp, cyc = (int(g) for g in m.groups())
m2 = re.search(r"ONES_Y=(\d+) ONES_TILE=(\d+) ONES_ATTR=(\d+) ONES_X=(\d+) "
               r"TENS_Y=(\d+) HUND_Y=(\d+)", log)
assert m2, "no OAM ground-truth line found"
oy, ot, oa, ox, ty, hy = (int(g) for g in m2.groups())
print("ground truth: score=%d%d%d (defeats=%d hp=%d cyc=%d)" % (hund, tens, ones, defeats, hp, cyc))
print("OAM: ones(Y=%d tile=%d attr=%d X=%d) tens_Y=%d hund_Y=%d" % (oy, ot, oa, ox, ty, hy))

score = hund*100 + tens*10 + ones
odometer_ok = (score == defeats and hp == 3
               and oy == 16 and ot == 55 + ones and oa == 0 and ox == 232
               and (ty == 240) == (score < 10) and (hy == 240) == (score < 100))

WHITE = (255, 255, 255)
white = 0
for y in range(16, 25):
    for x in range(216, 241):
        i = (y*256 + x)*4
        if (data[i+1], data[i+2], data[i+3]) == WHITE:
            white += 1
exp = white_count(ones)
if score >= 10: exp += white_count(tens)
if score >= 100: exp += white_count(hund)
print("digit-band census: white=%d (expect %d)" % (white, exp))

ok = odometer_ok and white == exp
print("RESULT:", "FCEUX SCORE OK" if ok else
      "FCEUX SCORE ISSUE oam_ok=%s white=%d exp=%d" % (odometer_ok, white, exp))
sys.exit(0 if ok else 1)