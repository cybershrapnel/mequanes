# tools/eve_outfit.py — M6+ character-spec fix: red lace leggings + NCZ top.
# Sprite attrs 2/3 were NEVER used before — this milestone puts them to work:
#   pal2 (OAM attr 2, $3F19-1B) = LEGS:  c1 red $16 (leggings)
#                                          c2 white $30 (lace trim)
#                                          c3 green $1A (boots)
#   pal3 (OAM attr 3, $3F1D-1F) = TORSO: c1 purple $13 (NCZ top)
#                                          c2 white $30 (NCZ lettering)
#                                          c3 blue $11 (cheer skirt)
# The existing CHR art is TRANSFORMED mechanically (no hand-drawn shapes):
#   legs  (old pal1: band=c1, legs=c3): row0 stays (red band); row1 -> lace
#         (p0=0, p1=old p0); rows2-4 -> red (p0=old p0, p1=0); rows5-6 stay
#         (green boots); row7 empty.
#   torso (old pal1: purple=c2 p1-only, skirt=c1 p0-only): purple rows ->
#         c1 (p0=old p1, p1=0); skirt rows -> c3 (p0=p1=old p0); NCZ letters
#         (white c2 = p1 bits) overlaid on rows 1-3.
#   L-walk torso (37/38) := copy of the NEW R torso (29/30) so the NCZ
#   lettering is never mirrored.
# Expected px counts are COMPUTED from the output bytes (skill rule).
import sys

# ---- old CHR bytes, verbatim from eve.nes.asm (tiles 4-7, 29-34, 37-42) ----
OLD = {
    4:  (0x00,0x00,0x00,0x00,0x00,0x1F,0x3F,0x3F,  0x0F,0x1F,0x1F,0x1F,0x0F,0x00,0x00,0x00),
    5:  (0x00,0x00,0x00,0x00,0x00,0xF0,0xF8,0xF8,  0xC0,0xF0,0xF0,0xF0,0xC0,0x00,0x00,0x00),
    6:  (0x3F,0x18,0x18,0x18,0x18,0x3C,0x3C,0x00,  0x00,0x18,0x18,0x18,0x18,0x3C,0x3C,0x00),
    7:  (0xFC,0x18,0x18,0x18,0x18,0x3C,0x3C,0x00,  0x00,0x18,0x18,0x18,0x18,0x3C,0x3C,0x00),
    29: (0x00,0x00,0x00,0x00,0x00,0x1F,0x3F,0x3F,  0x0F,0x1F,0x1F,0x1F,0x0F,0x00,0x00,0x00),
    30: (0x00,0x00,0x00,0x00,0x00,0xF0,0xF8,0xF8,  0xC0,0xF0,0xF0,0xF0,0xC0,0x00,0x00,0x00),
    31: (0x3F,0x0C,0x18,0x30,0x30,0x60,0x70,0x00,  0x00,0x0C,0x18,0x30,0x30,0x60,0x70,0x00),
    32: (0xF8,0xC0,0x60,0x30,0x30,0x18,0x38,0x00,  0x00,0xC0,0x60,0x30,0x30,0x18,0x38,0x00),
    33: (0x3F,0x0F,0x0D,0x0D,0x0D,0x0D,0x1D,0x00,  0x00,0x0F,0x0D,0x0D,0x0D,0x0D,0x1D,0x00),
    34: (0xF8,0x00,0x80,0x80,0x80,0x80,0xC0,0x00,  0x00,0x00,0x80,0x80,0x80,0x80,0xC0,0x00),
    37: (0x00,0x00,0x00,0x00,0x00,0x0F,0x1F,0x1F,  0x03,0x0F,0x0F,0x0F,0x03,0x00,0x00,0x00),
    38: (0x00,0x00,0x00,0x00,0x00,0xF8,0xFC,0xFC,  0xF0,0xF8,0xF8,0xF8,0xF0,0x00,0x00,0x00),
    39: (0x1F,0x03,0x06,0x0C,0x0C,0x18,0x1C,0x00,  0x00,0x03,0x06,0x0C,0x0C,0x18,0x1C,0x00),
    40: (0xFC,0x30,0x18,0x0C,0x0C,0x06,0x0E,0x00,  0x00,0x30,0x18,0x0C,0x0C,0x06,0x0E,0x00),
    41: (0x1F,0x00,0x01,0x01,0x01,0x01,0x03,0x00,  0x00,0x00,0x01,0x01,0x01,0x01,0x03,0x00),
    42: (0xFC,0xF0,0xB0,0xB0,0xB0,0xB0,0xB8,0x00,  0x00,0xF0,0xB0,0xB0,0xB0,0xB0,0xB8,0x00),
}

# NCZ lettering masks (white = p1 bits under pal3), 3x3 glyphs on rows 1-3:
#   N cols3-5: #.# / ### / #.#    C cols6-7(+8 right half): ##. / #.. / ##.
#   Z cols9-11: ### / .#. / ###
# Left-half tiles (4,29): N(3,5)+C(6,7)  -> row1 $17, row2 $1E, row3 $17
# Right-half tiles (5,30): Z(9,10,11)->local bits 6,5,4 -> row1 $70, row2 $20, row3 $70
LETTER_L = {1: 0x17, 2: 0x1E, 3: 0x17}
LETTER_R = {1: 0x70, 2: 0x20, 3: 0x70}

def transform_torso(p0, p1, letters):
    """old pal1 torso -> new pal3 torso + NCZ letters."""
    n0 = [0]*8; n1 = [0]*8
    for r in range(8):
        if p1[r] and not p0[r]:          # purple top (old cid2) -> c1 (p0 only)
            n0[r] = p1[r]
        elif p0[r] and not p1[r]:        # blue skirt (old cid1) -> c3 (p0+p1)
            n0[r] = p0[r]; n1[r] = p0[r]
        else:
            assert p0[r] == p1[r] == 0 or (p0[r] == 0 and p1[r] == 0), r
    for r, m in letters.items():         # white NCZ (c2 = p1 bits) on rows 1-3:
        n0[r] &= ~m & 0xFF               # letter px must CLEAR the purple p0 bit
        n1[r] |= m                       # (cid 2 = p1 only), not sit on it
    return tuple(n0), tuple(n1)

def transform_legs(p0, p1):
    """old pal1 legs -> new pal2 legs: row0 band stays (red), row1 lace,
    rows2-4 red, rows5-6 green boots stay."""
    n0 = [0]*8; n1 = [0]*8
    for r in range(8):
        if r == 0:                       # waist band (old c1) -> red c1, same bits
            n0[r] = p0[r]
        elif r == 1:                     # lace trim: white c2 (p1 only)
            n1[r] = p0[r]
        elif 2 <= r <= 4:                # leggings: red c1 (p0 only)
            n0[r] = p0[r]
        elif 5 <= r <= 6:                # boots: green c3, unchanged
            n0[r] = p0[r]; n1[r] = p1[r]
    return tuple(n0), tuple(n1)

def counts(data):
    """cid histogram from planar bytes (cid = (p1<<bit)|p0 per column)."""
    h = [0]*4
    for plane in (0, 1):
        pass
    p0 = data[:8]; p1 = data[8:]
    for r in range(8):
        for c in range(8):
            bit = 7 - c
            cid = (((p1[r] >> bit) & 1) << 1) | ((p0[r] >> bit) & 1)
            h[cid] += 1
    return h

def main():
    out = {}
    # torsos: 4/5 idle, 29/30 walk-R; 37/38 walk-L := copy of 29/30
    for t, let in ((4, LETTER_L), (5, LETTER_R), (29, LETTER_L), (30, LETTER_R)):
        o = OLD[t]
        n0, n1 = transform_torso(o[:8], o[8:], let)
        out[t] = n0 + n1
    out[37] = out[29]
    out[38] = out[30]
    # legs: 6/7 idle, 31-34 walk-R, 39-42 walk-L
    for t in (6, 7, 31, 32, 33, 34, 39, 40, 41, 42):
        o = OLD[t]
        n0, n1 = transform_legs(o[:8], o[8:])
        out[t] = n0 + n1

    names = {4:"torso L idle",5:"torso R idle",29:"torso L walkR",30:"torso R walkR",
             37:"torso L walkL",38:"torso R walkL",
             6:"legs L idle",7:"legs R idle",31:"legsA L walkR",32:"legsA R walkR",
             33:"legsB L walkR",34:"legsB R walkR",39:"legsA L walkL",40:"legsA R walkL",
             41:"legsB L walkL",42:"legsB R walkL"}
    torso_ids = (4,5,29,30,37,38)
    tot = {"torso": [0,0,0,0], "legs": [0,0,0,0]}
    for t in sorted(out):
        data = out[t]
        assert len(data) == 16
        h = counts(data)
        grp = "torso" if t in torso_ids else "legs"
        for i in range(4): tot[grp][i] += h[i]
        # L torso must equal its R counterpart (never mirrored)
        print("; tile %d (%s):" % (t, names[t]))
        print("  .byte " + ",".join("$%02X" % b for b in data[:8]))
        print("  .byte " + ",".join("$%02X" % b for b in data[8:]))
    print("; sanity: torso37==torso29:", out[37] == out[29], " torso38==torso30:", out[38] == out[30])
    # per-pose totals (idle = 4+5 / 6+7; walkR = 29+30 / 31+32 / 33+34; walkL = 37+38 / 39+40 / 41+42)
    def pose(ids, grp):
        s = [0]*4
        for t in ids:
            h = counts(out[t])
            for i in range(4): s[i] += h[i]
        return s
    print("; idle torso  (purple,white,blue):", pose((4,5), "t"))
    print("; idle legs   (red,white,green)  :", pose((6,7), "l"))
    print("; walkR torsoR (29+30):", pose((29,30), "t"))
    print("; walkR legsA (31+32):", pose((31,32), "l"))
    print("; walkR legsB (33+34):", pose((33,34), "l"))
    print("; walkL torso (37+38):", pose((37,38), "t"))
    print("; walkL legsA (39+40):", pose((39,40), "l"))
    print("; walkL legsB (41+42):", pose((41,42), "l"))

if __name__ == "__main__":
    main()