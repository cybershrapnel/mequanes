#!/usr/bin/env python3
"""plat_sim.py — platform.nes verification harness (nesemu-driven).

Modes:
  python tools/plat_sim.py texpx          expected text pixel counts computed
                                          FROM THE CHR BYTES in the .asm
                                          (never hand-count — skill rule)
  python tools/plat_sim.py title          render the title on nesemu and count
                                          exact sand-colored pixels in the
                                          three text regions vs texpx values
  python tools/plat_sim.py sim [rom]      full gameplay logic suite on nesemu
                                          with per-frame button scripting
                                          (default rom/build/platform.nes)
  python tools/plat_sim.py stomp          stomp-variant test (platform_stomp.nes)
  python tools/plat_sim.py win0           win-variant test  (platform_win0.nes)

nesemu button bits (joy1): bit0=A bit1=B bit2=Select bit3=Start bit6=Left
bit7=Right.  The ROM's ReadPad lands them as bit0=R bit1=L bit3=U bit4=Start
bit7=A (pattern-13 order) — the harness only ever sets joy1.

State mirrors (from platform.nes.asm):
  $0300 SCORE  $0301 LIVES  $0302 GAME_OVER  $0303 P_Y  $0304 P_X
  $0305 E_X    $0306 E_AL   $0307 SCORE hi   $0308 GAME_STATE (late)
  $030B FRAME  $030C CMASK  $030D INVULN     $030E P_VY      $030F P_GR
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import nesemu  # noqa: E402

ASM = os.path.join(ROOT, "rom", "src", "platform.nes.asm")
SAND = (255, 154, 56)     # $27 — text + border-checker color A
GREEN = (0, 170, 0)       # $1A — platform / checker color B
SKY = (93, 150, 255)      # $22 — backdrop

BTN_A = 0x01
BTN_START = 0x08
BTN_LEFT = 0x40
BTN_RIGHT = 0x80


# --------------------------------------------------------------------------
# texpx: parse the .asm, compute expected text pixel totals from CHR bytes
# --------------------------------------------------------------------------
def _val(tok):
    tok = tok.strip()
    if tok.startswith("$"):
        return int(tok[1:], 16)
    if tok.startswith("%"):
        return int(tok[1:], 2)
    return int(tok)


def parse_asm():
    text = open(ASM, encoding="utf-8").read()
    syms = {}
    for line in text.splitlines():
        code = line.split(";")[0].strip()
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.+)$", code)
        if m:
            syms[m.group(1)] = _val(m.group(2))
    # CHRDATA bytes in order
    def _resolve(tok):
        tok = tok.strip()
        # NOTE: tok[0].isalpha() — NOT `in "A-Za-z_"` (that is plain string
        # membership, not a regex class: 'T' is not a member of "A-Za-z_"!)
        if tok and (tok[0].isalpha() or tok[0] == "_") and tok in syms:
            return syms[tok]
        return _val(tok)

    chr_bytes = []
    in_chr = False
    for line in text.splitlines():
        if '.segment "CHRDATA"' in line:
            in_chr = True
            continue
        if in_chr and line.startswith(".segment"):
            in_chr = False
        if in_chr:
            code = line.split(";")[0]
            m = re.search(r"\.byte\s+(.*)", code)
            if m:
                for tok in m.group(1).split(","):
                    tok = tok.strip()
                    if tok:
                        chr_bytes.append(_resolve(tok))
    # TXT_ tables
    txt = {}
    for line in text.splitlines():
        code = line.split(";")[0]
        m = re.match(r"^\s*(TXT_[A-Z]+):\s*\.byte\s+(.*)$", code)
        if m:
            tiles = [_resolve(t) for t in m.group(2).split(",") if t.strip()]
            txt[m.group(1)] = tiles
    return chr_bytes, txt


def glyph_px(chr_bytes, tile):
    """Pixel count of a text tile = popcount of plane0 (text is plane0-only)."""
    return sum(bin(b).count("1") for b in chr_bytes[tile * 16: tile * 16 + 8])


def texpx():
    chr_bytes, txt = parse_asm()
    exp = {}
    for name, tiles in sorted(txt.items()):
        exp[name] = sum(glyph_px(chr_bytes, t) for t in tiles)
    return exp


# --------------------------------------------------------------------------
# nesemu frame-stepping sim with per-frame button scripting
# --------------------------------------------------------------------------
class Sim:
    def __init__(self, rom_path, sav_path=None):
        prg, chr_rom, mirror = nesemu.parse_ines(rom_path)
        # sav_path: optional battery-SRAM .sav.  nesemu's Bus writes through to
        # it on every $6000 write and loads it on init ("same .sav convention as
        # FCEUX"), so two Sims sharing a path = a real cross-session save.  None
        # (the default every existing test uses) keeps SRAM file-less + zeroed.
        self.bus = nesemu.Bus(prg, chr_rom, mirror, sav_path)
        self.cpu = nesemu.CPU(self.bus)
        self.bus.cpu = self.cpu
        self.cpu.reset()
        self.bus.ppu.joy1 = 0
        self.frame_no = 0
        self.cyc = 0
        self.in_vblank = False

    def step_frame(self):
        """Advance exactly one emulated frame — nesemu.run()'s inner loop
        (one CPU step is only ~2-7 cycles; a frame is ~29780).  NMI is
        armed at vblank start, delivered on the next step, exactly like
        run() does."""
        while True:
            cost = self.cpu.step()
            self.cyc += cost
            wrapped = self.cyc >= nesemu.FRAME_CYCLES
            if wrapped:
                self.cyc -= nesemu.FRAME_CYCLES
                self.frame_no += 1
            vb = nesemu.VBLANK_START <= self.cyc < nesemu.FRAME_CYCLES
            if vb and not self.in_vblank:
                if self.bus.ppu.ctrl & 0x80:
                    self.cpu.nmi_pending = True
            self.in_vblank = vb
            self.bus.cyc_in_frame = self.cyc
            if wrapped:
                return

    def run(self, n, btn=0):
        for _ in range(n):
            self.bus.ppu.joy1 = btn
            self.step_frame()

    def hold_until(self, pred, btn, maxf):
        """Step frames with btn held until pred() (mirrors are polled AFTER
        the frame's NMI+logic — event-based, never frame-count-based)."""
        for i in range(maxf):
            self.bus.ppu.joy1 = btn
            self.step_frame()
            if pred():
                return True, i + 1
        return False, maxf

    def rd(self, a):
        return self.bus.read(a)

    # mirrors
    @property
    def score(self):
        return self.rd(0x0300)

    @property
    def lives(self):
        return self.rd(0x0301)

    @property
    def over(self):
        return self.rd(0x0302)

    @property
    def py(self):
        return self.rd(0x0303)

    @property
    def px(self):
        return self.rd(0x0304)

    @property
    def ex(self):
        return self.rd(0x0305)

    @property
    def eal(self):
        return self.rd(0x0306)

    @property
    def state(self):
        return self.rd(0x0308)

    @property
    def frame(self):
        return self.rd(0x030B)

    @property
    def cmask(self):
        return self.rd(0x030C)

    @property
    def invuln(self):
        return self.rd(0x030D)

    @property
    def vy(self):
        return self.rd(0x030E)

    @property
    def gr(self):
        return self.rd(0x030F)


RESULTS = []


def check(tag, cond, detail=""):
    RESULTS.append((tag, bool(cond)))
    print("  [%s] %s %s" % (tag, "PASS" if cond else "FAIL", detail))


# --------------------------------------------------------------------------
# title: exact pixel counts in the three text regions
# --------------------------------------------------------------------------
def do_title():
    exp = texpx()
    rom = os.path.join(ROOT, "rom", "build", "platform.nes")
    outdir = os.path.join(ROOT, "rom", "build", "plat_title_frames")
    captured, paths, cpu, bus = nesemu.run(rom, 30, outdir)
    px = captured[max(captured)]

    def count_region(x0, x1, y0, y1, color):
        n = 0
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                o = (y * 256 + x) * 3
                if (px[o], px[o + 1], px[o + 2]) == color:
                    n += 1
        return n

    print("title pixel check (sand pixels per text region):")
    regions = [
        ("MEQUANES   ", 96, 167, 112, 119, exp["TXT_TITLE"]),
        ("TO THE TOP ", 88, 167, 136, 143, exp["TXT_GOAL"]),
        ("PRESS START", 80, 175, 160, 167, exp["TXT_START"]),
    ]
    ok = True
    for name, x0, x1, y0, y1, want in regions:
        got = count_region(x0, x1, y0, y1, SAND)
        good = got == want
        ok = ok and good
        print("  [%s] %s: got %d want %d" % ("PASS" if good else "FAIL", name, got, want))
        RESULTS.append((name.strip(), good))
    # backdrop sanity: interior pixel is sky, border pixel is sand-or-green
    o = (40 * 256 + 128) * 3
    check("backdrop-sky", (px[o], px[o + 1], px[o + 2]) == SKY)
    o = (4 * 256 + 4) * 3
    check("border-color", (px[o], px[o + 1], px[o + 2]) in (SAND, GREEN))
    check("bad-opcodes", not cpu.bad_ops, str(sorted(hex(b) for b in cpu.bad_ops)))
    return ok


# --------------------------------------------------------------------------
# sim: full gameplay logic suite
# --------------------------------------------------------------------------
def do_sim(rom_rel="rom/build/platform.nes"):
    rom = os.path.join(ROOT, rom_rel)
    s = Sim(rom)
    print("gameplay sim: %s" % rom_rel)

    # S1: boot -> TITLE
    s.run(6)
    check("S1 boot->TITLE", s.state == 0, "state=%d" % s.state)
    f0 = s.frame
    s.run(10)
    check("S1 FRAME climbs", s.frame > f0, "%d -> %d" % (f0, s.frame))

    # S2: START -> PLAY
    ok, n = s.hold_until(lambda: s.state == 1, BTN_START, 90)
    s.bus.ppu.joy1 = 0
    check("S2 START->PLAY", ok, "after %d frames" % n)
    s.run(3)   # let _commit publish the PLAY mirrors

    # S3: fresh mirrors
    check("S3 baseline", s.score == 0 and s.lives == 3 and s.px == 8 and s.py == 208
          and s.gr == 1 and s.eal == 1 and s.cmask == 0,
          "score=%d lives=%d px=%d py=%d gr=%d eal=%d cmask=%02X"
          % (s.score, s.lives, s.px, s.py, s.gr, s.eal, s.cmask))

    # S4: walk right to x=68 (event-based: 1-frame NMI input latency makes
    # frame-count math off by one), coin 1 collected en route, no enemy contact
    ok, n = s.hold_until(lambda: s.px >= 68, BTN_RIGHT, 40)
    check("S4 walk-right", ok and s.px == 68, "px=%d after %d f" % (s.px, n))
    check("S4 coin1", (s.cmask & 1) != 0 and s.score >= 1,
          "cmask=%02X score=%d" % (s.cmask, s.score))
    check("S4 no-hit", s.lives == 3, "lives=%d" % s.lives)

    # S5: walk left back to the spawn wall x=8
    ok, n = s.hold_until(lambda: s.px <= 8, BTN_LEFT, 40)
    check("S5 walk-left", ok and s.px == 8, "px=%d after %d f" % (s.px, n))

    # S6: jump arc (A edge): rises, then lands grounded at 208.  Poll the
    # STABLE grounded state (py==208 AND gr==1) — a mid-jitter frame can
    # show py==208 with gr==0 for one frame.
    s.bus.ppu.joy1 = BTN_A
    s.step_frame()
    s.bus.ppu.joy1 = 0
    ok, n = s.hold_until(lambda: s.py < 200, 0, 20)
    check("S6 jump-rise", ok, "py=%d after %d f" % (s.py, n))
    ok, n = s.hold_until(lambda: s.py == 208 and s.gr == 1, 0, 60)
    check("S6 jump-land", ok, "py=%d gr=%d after %d f" % (s.py, s.gr, n))

    # S7: held A does NOT double-jump
    s.run(40, BTN_A)
    check("S7 no-double-jump", s.py == 208 and s.gr == 1, "py=%d gr=%d" % (s.py, s.gr))

    # S8: walk into the patrolling enemy -> hit: lives 3->2, respawn x8
    ok, n = s.hold_until(lambda: s.lives < 3, BTN_RIGHT, 90)
    check("S8 enemy-hit", ok and s.lives == 2, "lives=%d after %d f" % (s.lives, n))
    check("S8 respawn", s.px == 8 and s.py == 208 and s.invuln >= 50,
          "px=%d py=%d invuln=%d" % (s.px, s.py, s.invuln))
    s.bus.ppu.joy1 = 0

    # S9: (invulnerable) walk into the pit -> lives 2->1, respawn x8
    ok, n = s.hold_until(lambda: s.lives < 2, BTN_RIGHT, 90)
    check("S9 pit-death", ok and s.lives == 1, "lives=%d after %d f" % (s.lives, n))
    check("S9 respawn", s.px == 8 and s.py == 208, "px=%d py=%d" % (s.px, s.py))
    s.bus.ppu.joy1 = 0

    # S10: one more pit death -> lives 0 -> GAME OVER screen
    ok, n = s.hold_until(lambda: s.state == 2, BTN_RIGHT, 120)
    check("S10 game-over", ok and s.lives == 0 and s.over == 1,
          "state=%d lives=%d over=%d after %d f" % (s.state, s.lives, s.over, n))
    s.run(25)  # settle (transition frame renders mid-switch)

    # S11: START -> TITLE -> START -> fresh PLAY
    ok, n = s.hold_until(lambda: s.state == 0, BTN_START, 90)
    check("S11 over->title", ok, "state=%d after %d f" % (s.state, n))
    ok, n = s.hold_until(lambda: s.state == 1, BTN_START, 90)
    s.bus.ppu.joy1 = 0
    s.run(3)   # let _commit publish the fresh PLAY mirrors
    check("S11 replay->PLAY", ok and s.score == 0 and s.lives == 3
          and s.px == 8 and s.cmask == 0,
          "state=%d score=%d lives=%d px=%d" % (s.state, s.score, s.lives, s.px))

    # S12: idle 300f — enemy patrol stays in bounds, player stays grounded
    bounds_ok = True
    ground_ok = True
    for _ in range(300):
        s.step_frame()
        if not (32 <= s.ex <= 104):
            bounds_ok = False
        if s.py != 208:
            ground_ok = False
    check("S12 enemy bounds", bounds_ok, "ex=%d" % s.ex)
    check("S12 player idle", ground_ok, "py=%d" % s.py)
    check("bad-opcodes", not s.cpu.bad_ops, str(sorted(hex(b) for b in s.cpu.bad_ops)))
    return all(r[1] for r in RESULTS)


def do_stomp():
    rom = os.path.join(ROOT, "rom", "build", "platform_stomp.nes")
    s = Sim(rom)
    print("stomp sim: platform_stomp.nes (player spawns airborne above enemy)")
    s.run(6)
    ok, n = s.hold_until(lambda: s.state == 1, BTN_START, 90)
    s.bus.ppu.joy1 = 0
    check("ST boot->PLAY", ok, "state=%d" % s.state)
    ok, n = s.hold_until(lambda: s.eal == 0, 0, 40)
    check("ST enemy stomped", ok, "eal=%d after %d f" % (s.eal, n))
    check("ST score=5", s.score == 5, "score=%d" % s.score)
    ok, n = s.hold_until(lambda: s.py == 208 and s.gr == 1, 0, 60)
    check("ST bounce+land", ok, "py=%d gr=%d after %d f" % (s.py, s.gr, n))
    check("bad-opcodes", not s.cpu.bad_ops, str(sorted(hex(b) for b in s.cpu.bad_ops)))
    return all(r[1] for r in RESULTS)


def do_win0():
    rom = os.path.join(ROOT, "rom", "build", "platform_win0.nes")
    s = Sim(rom)
    print("win sim: platform_win0.nes (flag rect at spawn -> instant WIN)")
    s.run(6)
    ok, n = s.hold_until(lambda: s.state == 3, BTN_START, 120)
    s.bus.ppu.joy1 = 0
    check("WIN flag->WIN screen", ok, "state=%d after %d f" % (s.state, n))
    s.run(25)  # settle
    ok, n = s.hold_until(lambda: s.state == 0, BTN_START, 90)
    check("WIN screen->title", ok, "state=%d after %d f" % (s.state, n))
    check("bad-opcodes", not s.cpu.bad_ops, str(sorted(hex(b) for b in s.cpu.bad_ops)))
    return all(r[1] for r in RESULTS)


def do_dump(x0, x1, y0, y1):
    """ASCII-dump a region of the rendered title (last frame) + NT rows."""
    rom = os.path.join(ROOT, "rom", "build", "platform.nes")
    outdir = os.path.join(ROOT, "rom", "build", "plat_title_frames")
    captured, paths, cpu, bus = nesemu.run(rom, 30, outdir)
    px = captured[max(captured)]
    nt = bus.ppu.nt[0]
    for r in range(y0 // 8, y1 // 8 + 1):
        print("NT row %2d: %s" % (r, nt[r * 32:(r + 1) * 32].hex(" ")))
    print("region x%d-%d y%d-%d (# = sand, G = green, . = sky, ? = other):" % (x0, x1, y0, y1))
    for y in range(y0, y1 + 1):
        row = []
        for x in range(x0, x1 + 1):
            o = (y * 256 + x) * 3
            c = (px[o], px[o + 1], px[o + 2])
            row.append("#" if c == SAND else ("G" if c == GREEN else ("." if c == SKY else "?")))
        print("  %3d %s" % (y, "".join(row)))


def do_trace():
    """Per-frame PC + state mirrors for the first N frames (no buttons):
    shows exactly where the machine goes after each transition."""
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 80
    lo = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    s = Sim(os.path.join(ROOT, "rom", "build", "platform.nes"))
    s.bus.ppu.joy1 = BTN_START   # hold START: watch the title->play transition
    print("trace: frames %d..%d (START held), pc + ZP + mirrors per frame:" % (lo, n))
    for i in range(n):
        s.step_frame()
        if i < lo:
            continue
        print("  f=%3d pc=$%04X sp=$%02X | ZP: FRAME=%3d GATE=%d GAME_STATE=%d DTICK=%2d "
              "| mirrors: $0308=%d $0309=%d $030A=%2d $030B=%3d"
              % (s.frame_no, s.cpu.pc, s.cpu.sp, s.rd(0x0002), s.rd(0x0003),
                 s.rd(0x0009), s.rd(0x000A), s.rd(0x0308), s.rd(0x0309),
                 s.rd(0x030A), s.rd(0x030B)))


def do_watch(addr, n=40, rom_rel="rom/build/platform.nes"):
    """Log every CPU write to ZP/RAM `addr` with the issuing PC — finds
    exactly who clobbers a variable.  Also logs every entry into the
    RESET area ($8000-$803F) from outside it."""
    s = Sim(os.path.join(ROOT, rom_rel))
    s.bus.ppu.joy1 = BTN_START
    orig_write = s.bus.write
    log = []

    def watched(a, v):
        if a == addr:
            log.append((s.frame_no, s.cpu.pc, v, s.cpu.sp))
        orig_write(a, v)

    s.bus.write = watched
    orig_step = s.cpu.step

    def wstep():
        before = s.cpu.pc
        r = orig_step()
        after = s.cpu.pc
        if (0x8000 <= after < 0x8040) and not (0x8000 <= before < 0x8040):
            print("  !! ENTER RESET AREA: f=%d pc $%04X -> $%04X sp=$%02X"
                  % (s.frame_no, before, after, s.cpu.sp))
        return r

    s.cpu.step = wstep
    for i in range(n):
        s.step_frame()
    print("writes to $%04X (frame, pc, value, sp):" % addr)
    for f, pc, v, sp in log:
        print("  f=%3d pc=$%04X val=%3d sp=$%02X" % (f, pc, v, sp))


def do_playtrace(n=80):
    """Boot -> START -> PLAY, then hold RIGHT: per-frame PC + player/enemy
    ZP.  A stuck PC = an infinite loop inside the play tick."""
    s = Sim(os.path.join(ROOT, "rom", "build", "platform.nes"))
    print("playtrace: %d frames (START 25f, then RIGHT held):" % n)
    for i in range(n):
        s.bus.ppu.joy1 = BTN_START if i < 25 else BTN_RIGHT
        s.step_frame()
        if i == 10:
            # runtime ROWPTR audit: rows 26-29 pointers + what they point at
            ld = 0x8A33   # LEVEL_DATA (verified: row28 pattern at $8DB3 = LD+28*32)
            for r in (26, 27, 28, 29):
                lo = s.rd(0x0023 + 2 * r)
                hi = s.rd(0x0023 + 2 * r + 1)
                ptr = lo | (hi << 8)
                want = (ld + 32 * r) & 0xFFFF
                rowbytes = "".join("%02X" % s.rd(ptr + c) for c in range(0, 8))
                print("  ROWPTR[%2d] = $%04X (want $%04X %s) first8: %s"
                      % (r, ptr, want, "OK" if ptr == want else "MISMATCH", rowbytes))
        print("  f=%3d pc=$%04X sp=$%02X | P_X=%3d P_Y=%3d P_VY=%3d P_GR=%d "
              "E_X=%3d E_VX=%3d E_AL=%d | st=%d solid(r=%2d c=%2d t=%02X)"
              % (s.frame_no, s.cpu.pc, s.cpu.sp, s.rd(0x000E), s.rd(0x000F),
                 s.rd(0x0010), s.rd(0x0011), s.rd(0x0012), s.rd(0x0013),
                 s.rd(0x0014), s.rd(0x0009), s.rd(0x0310), s.rd(0x0311),
                 s.rd(0x0312)))


def do_speedrun(n=1800):
    """Full playthrough: level 1 staircase -> flag -> level 2 zigzag ->
    flag -> YOU WIN.  Event-based jump taps (poll P_X/P_Y/P_GR) so +-1-frame
    NMI latency can't break it.  Level detected via the $0310 mirror."""
    s = Sim(os.path.join(ROOT, "rom", "build", "platform.nes"))
    ok, nframes = s.hold_until(lambda: s.state == 1, BTN_START, 60)
    s.bus.ppu.joy1 = 0
    s.run(3)
    print("speedrun: PLAY after %d frames; climbing..." % nframes)
    # Jump tap windows: (grounded P_Y, px lo, px hi, air-drift button).
    # Geometry from the generator-validated layouts; windows avoid the
    # head-bonk zone (jumping under the NEXT platform) and guarantee a
    # landing on it.  The drift button is held through the whole jump —
    # level 2's zigzag hops LEFT, level 1's (and the pit hop) drift RIGHT.
    # level 1: P1 r24 c6-10 (x48-87) ... P5 r8 c26-30; pit c14-16; flag x224
    phases_l1 = [
        (208,  28,  40, BTN_RIGHT),   # ground -> P1
        (176,  64,  80, BTN_RIGHT),   # P1 -> P2
        (144, 104, 120, BTN_RIGHT),   # P2 -> P3
        (112, 144, 160, BTN_RIGHT),   # P3 -> P4
        (80,  184, 197, BTN_RIGHT),   # P4 -> P5 (flag x224-231: walk right)
    ]
    # level 2 (zigzag, climb up-LEFT after P1): P1 r24 c21-25 (x168-207),
    # P2 r20 c16-20, P3 r16 c11-15, P4 r12 c6-10, P5 r8 c1-5; pit c14-16;
    # flag x16-23 on P5 (walk LEFT).  Enemy patrols the RIGHT ground.
    phases_l2 = [
        (208, 102, 108, BTN_RIGHT),   # pit jump (land x136-142, past pit)
        (208, 144, 162, BTN_RIGHT),   # ground -> P1 (up-jump drift +25)
        (176, 172, 184, BTN_LEFT),    # P1 -> P2
        (144, 132, 142, BTN_LEFT),    # P2 -> P3
        (112,  92, 102, BTN_LEFT),    # P3 -> P4
        (80,   52,  62, BTN_LEFT),    # P4 -> P5 (flag x16-23: walk left)
    ]
    # level 3 ("island staircase", rightward with 8px gaps): P1 r24 c2-6
    # (x16-55, almost above the spawn — open with an immediate hop), P2 r20
    # c8-12, P3 r16 c14-18, P4 r12 c20-24, P5 r8 c26-30 (x208-247); flag
    # x224 on P5 (walk RIGHT).  Pit c14-16 window = fall safety only.
    # UP-jumps land after ~12-13 air frames -> drift ~+25px, NOT +34 (the
    # flat-jump arc): windows below use jump+25 in [target_lo, target_hi].
    phases_l3 = [
        (208,   0,  11, BTN_RIGHT),   # spawn -> P1 (land 25-36)
        (208, 102, 108, BTN_RIGHT),   # pit jump (flat: land 136-142)
        (176,  39,  54, BTN_RIGHT),   # P1 -> P2 (land 64-79)
        (144,  87, 102, BTN_RIGHT),   # P2 -> P3 (land 112-127)
        (112, 135, 150, BTN_RIGHT),   # P3 -> P4 (land 160-175)
        (80,  183, 198, BTN_RIGHT),   # P4 -> P5 (land 208-223)
    ]
    last_lives = s.lives
    last_level = 0
    drift = BTN_RIGHT     # horizontal button held while airborne
    for step in range(n):
        st = s.state
        if st == 3:
            print("  WIN at step %d: score=%d lives=%d coins=%02X"
                  % (step, s.score, s.lives, s.cmask))
            return True
        if st == 2 or s.lives == 0:
            print("  GAME OVER at step %d" % step)
            return False
        if st != 1:
            s.bus.ppu.joy1 = BTN_START
            s.step_frame()
            continue
        if s.lives != last_lives:
            print("  step %4d: LIVES %d -> %d (px=%d py=%d)"
                  % (step, last_lives, s.lives, s.px, s.py))
            last_lives = s.lives
        level = s.rd(0x0310)
        if level != last_level:
            print("  step %4d: LEVEL %d -> %d (px=%d py=%d score=%d)"
                  % (step, last_level, level, s.px, s.py, s.score))
            last_level = level
        phases = (phases_l1 if level == 0 else
                  phases_l2 if level == 1 else phases_l3)
        px, py, gr = s.px, s.py, s.gr
        ex, eal = s.rd(0x0305), s.rd(0x0306)
        if gr == 0:
            btn = drift          # hold the jump's drift direction
        elif py == 48:
            btn = BTN_LEFT if level == 1 else BTN_RIGHT  # P5 -> flag
        else:
            btn = BTN_RIGHT
            win = None
            for w in phases:
                if w[0] == py:
                    win = w
                    break
            if win is not None and level == 1 and py != 208:
                # zigzag platform: steer toward its single jump window
                # (landings tend to be RIGHT of the window — walk left)
                _, lo, hi, d = win
                if lo <= px <= hi:
                    btn = BTN_A
                    drift = d
                elif px > hi:
                    btn = BTN_LEFT
                else:
                    btn = BTN_RIGHT
            else:
                for want_y, lo, hi, d in phases:
                    if py == want_y and lo <= px <= hi:
                        btn = BTN_A
                        drift = d
                        break
                # safety net: hop over a patrolling enemy at ground level
                if py == 208 and eal and 6 <= ex - px <= 20:
                    btn = BTN_A
                    drift = BTN_RIGHT
        s.bus.ppu.joy1 = btn
        s.step_frame()
    print("  TIMEOUT after %d steps: state=%d level=%d px=%d py=%d lives=%d"
          % (n, s.state, s.rd(0x0310), s.px, s.py, s.lives))
    return False


def do_caper(lo, hi, n=30, f0=25):
    """Instruction-level capture: log every step with pc in [lo,hi) during
    frames f0..n (START for the first 25 frames, then RIGHT)."""
    s = Sim(os.path.join(ROOT, "rom", "build", "platform.nes"))
    orig_step = s.cpu.step

    cap = []

    def wstep():
        pc = s.cpu.pc
        r = orig_step()
        if lo <= pc < hi and f0 <= s.frame_no <= n:
            cap.append((s.frame_no, pc, s.cpu.a, s.cpu.x, s.cpu.y, s.cpu.sp))
        return r

    s.cpu.step = wstep
    for i in range(n):
        s.bus.ppu.joy1 = BTN_START if i < 25 else BTN_RIGHT
        s.step_frame()
    print("capture pc [$%04X,$%04X) frames %d..%d: %d steps" % (lo, hi, f0, n, len(cap)))
    for f, pc, a, x, y, sp in cap:
        print("  f=%3d pc=$%04X A=%02X X=%02X Y=%02X sp=$%02X" % (f, pc, a, x, y, sp))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "sim"
    if mode == "texpx":
        for k, v in sorted(texpx().items()):
            print("%-12s %d" % (k, v))
    elif mode == "speedrun":
        sys.exit(0 if do_speedrun() else 1)
    elif mode == "caper":
        do_caper(int(sys.argv[2], 16), int(sys.argv[3], 16),
                 int(sys.argv[4]) if len(sys.argv) > 4 else 30,
                 int(sys.argv[5]) if len(sys.argv) > 5 else 25)
    elif mode == "playtrace":
        do_playtrace(int(sys.argv[2]) if len(sys.argv) > 2 else 80)
    elif mode == "watch":
        do_watch(int(sys.argv[2], 16), int(sys.argv[3]) if len(sys.argv) > 3 else 40,
                 sys.argv[4] if len(sys.argv) > 4 else "rom/build/platform.nes")
    elif mode == "trace":
        do_trace()
    elif mode == "dump":
        do_dump(int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]))
    elif mode == "title":
        sys.exit(0 if do_title() else 1)
    elif mode == "sim":
        rom = sys.argv[2] if len(sys.argv) > 2 else "rom/build/platform.nes"
        sys.exit(0 if do_sim(rom) else 1)
    elif mode == "stomp":
        sys.exit(0 if do_stomp() else 1)
    elif mode == "win0":
        sys.exit(0 if do_win0() else 1)
    else:
        print(__doc__)
        sys.exit(2)