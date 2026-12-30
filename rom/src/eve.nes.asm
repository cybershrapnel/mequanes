; ============================================================================
; mequanes EVE (from template) — minimal, correct, verified NES ROM framework
; ----------------------------------------------------------------------------
; Starting point for a real game.  Shows a checker border around a clear
; canvas and cycles the border color every 32 frames so you can SEE the
; whole pipeline (scaffold -> build -> emulate -> verify) working.
;
; Distilled from the proven title.nes.  Hard-won rules baked in:
;
;   1. The 4 BG palettes live at $3F00/$3F04/$3F08/$3F0C (color0 each), so
;      color1 = $3F01/$3F05/$3F09/$3F0D.  NEVER write BG colors to $3F10+
;      (sprite-palette/mirror region) — that exact bug greyed out the title
;      screen.  See PROGRESS.md "Palette bug".
;   2. Palette RAM bytes are 6-bit INDICES into the 64-color master palette
;      (emulator/src/palettes/palettes.h, "pal palette[512]"), NOT R/G/B.
;   3. PPUMASK (FCEUX ppu.cpp:50-56): bit0=greyscale, bit1=BGLeft8,
;      bit2=SpriteLeft8, bit3=ScreenON(BG), bit4=SpriteON, bits5-7=emphasis.
;      %00001010 = BG on, cosmetics off.  bit0 MUST stay 0.
;   4. Nametable fill: count rows from $00 (ldx #$00 + cpx #30).  ldx #30
;      wraps X and sweeps 256 rows, zeroing all palette RAM.
;   5. CHR tiles are 2bpp PLANAR in 8+8 layout: bytes 0-7 = plane0 rows 0-7,
;      bytes 8-15 = plane1 rows 0-7.  Pixel color = (plane1 bit << 1) | plane0 bit -> 0..3.
;      Fetch: p0 = chr[tile*16 + fine_y], p1 = chr[tile*16 + fine_y + 8].  NOT interleaved (2n/2n+1).
;   6. The attribute table ($23C0-$23FF, 64 bytes) is undefined at power-on
;      on real hardware — clear it with EXACTLY 64 writes (more overflows
;      into the $2400 mirror of nametable row 0).
;   7. APU: write $4017=$80 to inhibit the level-triggered frame IRQ.
;   8. $2006/$2007 writes during rendering corrupt the current scanline's
;      fetches — do PPU updates in vblank (the NMI handler below).
;   9. $2006 writes set T AND the scroll latches (FCEUX ppu.cpp B2006:
;      ppur._ht = V & 31).  After ANY mid-frame $2006 write, restore a known
;      good state: PPUADDR -> $2000 FIRST, THEN two $2005 writes (scroll 0).
;      A bare $2005 pair leaves T in the pattern table ($3F00 & $8C1F =
;      $0C00) -> all-black screen.  FCEUX reproduces this faithfully;
;      nesemu does NOT model it and will never catch it.  This applies to
;      RESET init too: a bare $2005 pair right after $3Fxx palette writes
;      banded the BG (runner.nes, pre-fix).
;   10. SCROLLING?  Fill BOTH nametables.  The BG fetcher wraps past
;      nametable col 31 (ht carry -> h bit -> $2400+ fetch), but FCEUX's
;      NROM::Power maps $2400 to SEPARATE storage (vnapage[1]=NTARAM+$400),
;      ignoring this header's horizontal-mirror bit — a single-NAM fill
;      leaves the wrap reading blank: black wedge on the right growing as
;      256-(scroll mod 256) px.  Real HW mirrors $2400==$2000 (seamless)
;      and nesemu wraps correctly, so ONLY FCEUX shows it.  Fill $2000 and
;      $2400 (+ both attr tables $23C0/$27C0) and verify scroll PAST the
;      256px wrap (frames 270/350 — short tests never cross it).
;      Reference impl: rom/src/runner.nes.asm (_fill_stripes/_clear_attrs);
;      full story: PROGRESS.md "Wrap wedge".
;
; Patterns 11-15 below are distilled from reverse-engineering BombSweeper
; (SnowBro, public domain) — full analysis: re/RE-NOTES.md.  They are the
; architecture of a real, shipped NES game, not theory.
;
;  11. NMI-SINGLE-WRITER PPU.  The main loop never writes $2000-$2007 for
;      presentation; it preps OAM shadow / nametable data / zero-page state,
;      and the NMI owns every PPU register write (PPUCTRL/PPUMASK mirrored in
;      ZP, scroll in ZP).  This makes the rule-9 T-latch race impossible by
;      construction — runner.nes hit exactly that race during screen
;      transitions; this design kills the whole bug class.
;  12. FRAME-PACING GATE.  NMI sets GATE=*** when it runs its body; the main
;      loop clears GATE each iteration; `lda GATE; bne done` skips the body
;      if it already ran.  BombSweeper uses this because its busy-wait loop
;      can miss vblanks — the gate degrades gracefully (a skipped frame)
;      instead of double-DMA / double-ticking.  Cheap insurance for any
;      loop that is not hard-locked to vblank.
;  13. INPUT SAMPLED IN THE NMI + EDGE DETECT.  Strobe $4016, shift 8 reads
;      into PAD_STATE (bit0=Right ... bit7=A — same order as our shift-in
;      read loop), then (old EOR new) AND new = PAD_EDGE "just pressed".
;      Deterministic timing vs main-loop jitter; menus/jumps get free edges.
;      The main loop consumes PAD_STATE (held) / PAD_EDGE (tap).
;  14. MASTER TIMER FAN-OUT.  One counter ticks down each frame; on expiry it
;      reloads and bumps a phase byte (here: the palette-cycle index).  One
;      timer can drive N independent animations/cooldowns — BombSweeper fans
;      one tick out to 8 entity timers ($15-$1C).
;  15. TABLE-DRIVEN STATES.  BombSweeper's whole game is a 2-byte-per-state
;      handler table + a stack trampoline dispatcher (pop return addr, push
;      table[state], RTS — the handler's RTS lands back in the main loop).
;      States become data; transitions are `STA state; JMP`.  Not inline
;      here (the template stays minimal) — copy the pattern from
;      re/RE-NOTES.md "State dispatch" when a game outgrows an if/else.
;
;   PRG: 32 KiB @ $8000 (mapper 0, horizontal mirror).  CHR: 8 KiB.
;
; Toolkit (from repo root):
;   python tools/mk.py new   <name>    scaffold rom/src/<name>.nes.asm
;   python tools/mk.py build <name>    ca65 + ld65 -> rom/build/<name>.nes
;   python tools/mk.py check <name>    render via nesemu.py + diagnostics
;   python tools/mk.py fceu  <name>    render via real FCEUX + PNG + block map
;   python tools/mk.py all   <name>    build + check + fceu
; ============================================================================

; ---- PPU / APU / I/O registers ----
PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014

; ---- tile indices ----
TILE_BLANK   = $00
TILE_CHECKER = $01
; tiles 2-7: Eve sprite (OAM only)
; tiles 8-14: font glyphs  15: ground
T_E = 8
T_V = 9
T_P = 10
T_R = 11
T_S = 12
T_T = 13
T_A = 14
T_GROUND = 15
T_CLOUD  = 25
T_HILL   = 26
T_SW_R   = 27   ; M5 side-view walk (right): +0/1 head, +2/3 torso, +4/5 legsA, +6/7 legsB
T_SW_L   = 35   ; M5 side-view walk (left, mirrored): same offsets
T_GATE_TOP = 44 ; M6 overworld: arena-gate arch (BG pal0: white+brown)
T_GATE_BODY= 45 ; M6 overworld: arena-gate door body
T_TREE_TOP = 52 ; M6 screen variety: tree canopy (BG pal0 green)
T_TRUNK    = 53 ; M6 screen variety: tree trunk (BG pal0 brown)
T_STONE    = 54 ; M6 screen variety: road stone (BG pal0 white)
T_DIG0     = 55 ; M6+ score HUD: white digit 0-9 (sprite pal0; tools/eve_digits.py)
T_BAR      = 65 ; M8 boss: HP-bar segment (solid white, BG pal0 cid1)
T_BOSS     = 66 ; M8 boss: 3x3 = 24x24 demon crawler, tiles 66-74 (pal1 B/P/G)
T_G        = 75 ; M8 glyphs for "STAGE CLEAR": G (platformer verbatim)
T_C        = 76 ; M8 glyph C (blocky, matches E)
T_L        = 77 ; M8 glyph L (blocky, matches E)
T_ROCK     = 78 ; M10 lair: jagged brown spire
T_BONE     = 79 ; M10 lair: white crossed bones
T_SKULL    = 80 ; M10 lair: white skull, brown eye sockets
T_WTR_A    = 81 ; M10+ lake: water surface variant A (BG pal2)
T_WTR_B    = 82 ; M10+ lake: water surface variant B (BG pal2)
T_WTR_D    = 83 ; M10+ lake: deep water (BG pal2)
T_CAV_C    = 84 ; M10+ cave: rock mass (BG pal0 brown + 3 white speckles)
T_CAV_S    = 85 ; M10+ cave: stalactite (BG pal0 brown)
T_CRY      = 86 ; M10+ cave: glow crystal (BG pal0 white)
CAVE_DARK  = $2F ; M10+ cave backdrop (black void; $3F00 switched per screen)
; ---- input bits (template ReadPad order: bit0=R 1=L 2=D 3=U 4=Start 5=Sel 6=B 7=A) ----
BTN_R     = %00000001
BTN_L     = %00000010
BTN_START = %00010000
BTN_A     = %10000000
BTN_B     = %01000000
BTN_SELECT= %00100000   ; M6: SELECT fires the red eye laser
BTN_DOWN  = %00000100   ; M6: DOWN+B throws the black-hole bomb
BTN_UP    = %00001000   ; M9: title save-slot cycling
; ---- game constants ----
GROUND_Y  = 192         ; Eve's OAM Y when standing (feet on the ground row)
P_SPEED   = 2           ; walk speed px/frame

; ---- zero-page variables (nes.cfg places ZEROPAGE at $0002; $00/$01 unused) ----
; Budget: nes.cfg ZEROPAGE = $0002 size $001A (26 bytes).  Currently 13 used.
.segment "ZEROPAGE"
FRAME:   .res 1       ; incremented once per NMI body (vblank)
TMP:     .res 1       ; scratch lo
TMP2:    .res 1       ; scratch hi
; --- pattern 11: NMI-single-writer PPU state (main loop writes these, NMI applies) ---
PPUCTRL_M: .res 1     ; PPUCTRL value the NMI writes to $2000 every frame
PPUMASK_M: .res 1     ; PPUMASK value the NMI writes to $2001 every frame
SCROLL_X:  .res 1     ; scroll X the NMI writes to $2005 (first write)
SCROLL_Y:  .res 1     ; scroll Y the NMI writes to $2005 (second write)
; --- pattern 12: frame-pacing gate ---
GATE:      .res 1     ; NMI sets 1 when body runs; main loop clears each iteration
; --- pattern 13: NMI-sampled input ---
PAD_STATE: .res 1     ; controller held state (bit0=R 1=L 2=D 3=U 4=Start 5=Sel 6=B 7=A)
PAD_EDGE:  .res 1     ; just-pressed this frame (state AND (old EOR state))
; --- pattern 14: master timer fan-out ---
MTIMER:    .res 1     ; counts down each NMI body
MRELOAD:   .res 1     ; reload value (set in RESET)
COLORIDX:  .res 1     ; fan-out output: palette-cycle index (0-15)
; --- EVE game state ---
GAME_STATE:.res 1     ; 0=TITLE  1=PLAY(arena)  2=OVERWORLD
P_X:       .res 1     ; Eve x (OAM X of her left column)
P_Y:       .res 1     ; Eve y (OAM Y of her top row)
P_VY:      .res 1     ; vertical velocity (signed -8..+8)
P_GR:      .res 1     ; grounded flag (1 = standing on ground)
; --- M3 combat state ---
P_FACE:    .res 1     ; 0 = facing right, 1 = facing left
WHIP_T:    .res 1     ; whip active timer (0 = idle)
E_X:       .res 1     ; enemy x (OAM X of its left column)
E_VX:      .res 1     ; enemy patrol velocity (signed, two's complement)
E_ALIVE:   .res 1     ; 1 = enemy active, 0 = defeated
EVE_HP:    .res 1     ; M3+: current HP (0 = game over -> TITLE)
INVNC_T:   .res 1     ; invincibility frames after a hit (0 = vulnerable)
; --- M4 wave system (needs the big-ZP eve.cfg) ---
E_DEFEATS: .res 1     ; M4: enemies defeated (drives the respawn speed ramp)
RESPAWN_T: .res 1     ; M4: frames until the next crawler respawns (0 = none pending)
ANIM_T:   .res 1     ; M5: walk-cycle timer (advances while moving; bit3 picks the leg frame)
SPR_H0:   .res 1     ; M5: selected sprite tiles — head L/R, torso L/R, legs L/R
SPR_H1:   .res 1
SPR_T0:   .res 1
SPR_T1:   .res 1
SPR_L0:   .res 1
SPR_L1:   .res 1
; --- M6 abilities: red eye laser (SELECT) ---
LASER_T:  .res 1     ; M6: beam range timer (0 = no beam in flight)
LASER_X:  .res 1     ; M6: beam left-edge x
LASER_DIR:.res 1     ; M6: 0 = flying right, 1 = flying left
OW_SCR:   .res 1     ; M6/M10: overworld screen (0 plains, 1 road, 2 lair, 3 gate)
; --- M6 ability #2: black-hole bomb (DOWN+B) ---
BOMB_ST:  .res 1     ; M6: 0 idle, 1 in flight (arc), 2 vortex open
BOMB_X:   .res 1
BOMB_Y:   .res 1
BOMB_VX:  .res 1     ; signed horizontal velocity (+4 / -4)
BOMB_VY:  .res 1     ; signed vertical velocity (gravity +1/frame)
BH_T:     .res 1     ; M6: vortex frames remaining (90 on landing)
; --- M6 ability #3: Magenta Madness (orb power-up) ---
ORB_ST:   .res 1     ; M6: 0 none, 1 orb afloat (drops every 4th kill)
ORB_X:    .res 1
ORB_Y:    .res 1
MADNESS_T:.res 1     ; M6: madness ticks left (150 @ quarter-rate = ~600 frames)
; --- M6+ score HUD: kill odometer (carry chain in _ct_kill) ---
SCORE_ONES:.res 1    ; M6+: kill counter digits, 0-9 each
SCORE_TENS:.res 1
SCORE_HUND:.res 1
; --- M7a: heart item drop (every 4th kill offset; picked up when damaged) ---
DROP_ST:  .res 1     ; 0 = none on the ground, 1 = heart dropped
DROP_X:   .res 1
DROP_Y:   .res 1
; --- M7b: level system — max HP grows (level 2 @ 10 kills, level 3 @ 25) ---
MAX_HP:   .res 1     ; hearts-HUD capacity; 3 at new game, +1 per level
; --- M8: boss (trigger: 15 kills in an arena visit; once per run) ---
BOSS_ST:   .res 1    ; 0 dormant, 1 fight, 2 down (stays down for the run)
BOSS_HP:   .res 1    ; 8 max; phase 2 (speed 2) at <= 4
BOSS_X:    .res 1
BOSS_Y:    .res 1
BOSS_DIR:  .res 1    ; +1 right / -1 (255) left; flips at bounds 24/216
BOSS_HIT_T:.res 1    ; flash + damage cooldown (30f after each hit)
SAVE_SLOT:.res 1     ; M9: selected save slot 0-2 (title "SAVE n" line)
SAVE_T:.res 1        ; M9: frames left on the hub "SAVE" flash
SUM_T:.res 1         ; M9: save checksum accumulator
; --- M10: overworld music (square2, $4004-$4007) — GAME_STATE-driven ---
MUSIC_T:  .res 1     ; frames left on the current note (0 = advance)
MUSIC_NOTE:.res 1    ; current melody index (0..MUS_LEN-1)
MUSIC_ON: .res 1     ; 1 = playing, 0 = stopped/silent
MELODY_PTR:.res 2    ; M10: ptr to the current song's note table (lo, hi)
MELODY_LEN:.res 1    ; M10: current song's note count (loop wrap)
MUSIC_MODE:.res 1    ; M10: current song (0 = title/overworld, 1 = arena)
SHAKE_T:   .res 1     ; M10 polish: frames left of hit-feedback screen shake
; ---- M12 scroll stage (column-shift scrolling level, GAME_STATE 5) ----
; The PPU has no nametable switching (MMC1, 2 nametables), so a level wider
; than one screen scrolls by keeping NT0 = the visible 32-column window and
; re-rendering it from a WRAM tile buffer every 8 px of camera travel; SCROLL_X
; = CAM & 7 supplies the sub-tile smoothness between re-renders.
SCRL_PTR:  .res 2     ; scratch: 16-bit WRAM buffer pointer (gen / render)
SCRL_ROW:  .res 1     ; _scroll_gen: current row (0-29)
SCRL_COL:  .res 1     ; _scroll_gen: current column (0-95)
SCRL_NTL:  .res 1     ; _scroll_render: NT0 row-address lo (starts $2000)
SCRL_NTH:  .res 1     ; _scroll_render: NT0 row-address hi (starts $20)
SCRL_NT1L: .res 1     ; _scroll_render: NT1 row-address lo (starts $2400)
SCRL_NT1H: .res 1     ; _scroll_render: NT1 row-address hi (starts $24)
SCRL_R:    .res 1     ; _scroll_render / _scroll_redraw: row counter
SCRL_PX:   .res 2     ; Eve's level-space X in px (lo/hi), 0 .. SCRL_W*8
SCRL_CAM:  .res 2     ; camera X in px (lo/hi), clamped 0 .. (SCRL_W-32)*8
SCRL_TILE: .res 1     ; camera tile column last rendered (SCRL_CAM >> 3)
SCRL_SURF: .res 1     ; M12b: target P_Y for Eve's column (ground top - 24)
SCRL_SAFE: .res 2     ; M12c: last-safe level X (pit-fall respawn point)
SCRL_SAFEY: .res 1    ; M12c: Eve's P_Y at that last-safe spot
; --- M12d scroll-enemy vars APPENDED at the very end of ZEROPAGE.  Inserting a
; new ZP var mid-block shifts every later address (EVE_HP/E_DEFEATS/SCORE/...),
; breaking the tests that hardcode them -- so new ZP vars ALWAYS go down here. ---
E_LX:      .res 1     ; M12d: scroll enemy level X (<256; screen X = E_LX - camera)
E_DEAD:    .res 1     ; M12d: 1 = scroll enemy destroyed (stays hidden)
H_GOT:     .res 1     ; M12f: 1 = scroll heart collectible picked up
COIN_GOT:   .res 1     ; M13: bitmask, bit i = coin i collected
BONUS_GOT:  .res 1     ; M14: 1 = bonus coin (springboard) collected
TRG_GOT:    .res 1     ; M16: 1 = end-of-trail treasure collected

; ============================================================================
; iNES header (must be the first 16 bytes of the file)
; ============================================================================
.segment "HEADER"
  .byte $4E, $45, $53, $1A   ; "NES" + $1A EOF marker
  .byte 2                    ; PRG banks: 2 x 16 KiB = 32 KiB
  .byte 1                    ; CHR banks: 1 x 8 KiB
  .byte %00010011            ; M9: mapper 1 (MMC1) + battery-backed SRAM +
                             ; vertical mirroring.  MMC1 reset defaults
                             ; (DRegs[0]=$1F, DRegs[3]=0) already map
                             ; $8000=bank0 / $C000=bank1(last) / SRAM enabled
                             ; (FCEUX mmc1.cpp), so NO control-register
                             ; writes are needed; SRAM lives at $6000-$7FFF.
  .byte 0                    ; PRG-RAM banks: 0 (FCEUX detects 8 KiB WRAM)
  .byte 0, 0, 0, 0, 0, 0, 0  ; padding

; ============================================================================
; Interrupt vectors (last 6 bytes of the 32 KiB PRG block)
; ============================================================================
.segment "VECTORS"
  .word NMI
  .word RESET
  .word IRQ

; ============================================================================
; Code
; ============================================================================
.segment "CODE"

RESET:
  sei
  cld
  ldx #$FF
  txs

  ; wait for reliable vblanks (power-on PPU needs a beat)
  jsr WaitVBlank
  jsr WaitVBlank

  ; APU: enable pulse 0 (sfx) + pulse 1 (M10 music) + inhibit the frame IRQ
  lda #$03
  sta $4015
  lda #$80
  sta $4017

  ; PPUCTRL: NMI on vblank, nametable base $2000, BG+sprite CHR base $0000
  lda #%10000000
  sta PPUCTRL          ; direct write: the first NMI cannot fire until this bit is set
  sta PPUCTRL_M        ; pattern 11: mirror — the NMI re-applies it every frame

  ; rendering OFF while initializing
  lda #$00
  sta PPUMASK
  lda #%00011010
  sta PPUMASK_M        ; pattern 11: first NMI after cli turns rendering on (BG + SPRITES)

  ; zero $0200-$02FF, then DMA it into OAM (all sprites off-screen)
  ldx #$00
  lda #$00
_zero_oam_src:
  sta $0200,x
  inx
  bne _zero_oam_src        ; 256 stores (X wraps $FF -> $00)
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA

  ; ---- EVE: 6 OAM slots, idle sprite at screen center.  shadow $0200+4i:
  ;      +0=Y +1=tile +2=attr +3=X; the NMI DMAs this shadow every frame.
  ;      head Y=100 (tiles 2,3 attr0), torso Y=108 (tiles 4,5 M6+ attr3),
  ;      legs Y=116 (tiles 6,7 M6+ attr2); left col X=120, right col X=128. ----
  lda #$64
  sta $0200
  lda #2
  sta $0201
  lda #$00
  sta $0202          ; attr0 = pal0 (red/skin/white)
  lda #$78
  sta $0203
  lda #$64
  sta $0204
  lda #3
  sta $0205
  lda #$00
  sta $0206
  lda #$80
  sta $0207
  lda #$6C
  sta $0208
  lda #4
  sta $0209
  lda #$03
  sta $020A          ; M6+ attr3 = pal3 (purple top / white NCZ / blue skirt)
  lda #$78
  sta $020B
  lda #$6C
  sta $020C
  lda #5
  sta $020D
  lda #$03
  sta $020E          ; M6+ attr3 = pal3
  lda #$80
  sta $020F
  lda #$74
  sta $0210
  lda #6
  sta $0211
  lda #$02
  sta $0212          ; M6+ attr2 = pal2 (red leggings / white lace / green boots)
  lda #$78
  sta $0213
  lda #$74
  sta $0214
  lda #7
  sta $0215
  lda #$02
  sta $0216          ; M6+ attr2 = pal2
  lda #$80
  sta $0217

  ; ---- palette (rules 1 + 2) ----
  ; $3F00 = universal backdrop = sky blue ($22).  BG palette 0 (attr table is
  ; all-zero -> everything uses pal0): c1 white (text), c2 green (grass),
  ; c3 dark brown (dirt).  NMI cycling is DISABLED so text stays white.
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$22          ; $3F00 sky-blue backdrop
  sta PPUDATA
  lda #$30          ; $3F01 white  (title / HUD text)
  sta PPUDATA
  lda #$1A          ; $3F02 green  (grass)
  sta PPUDATA
  lda #$08          ; $3F03 dark brown (dirt)
  sta PPUDATA
  ; M9: BG pal1 color 3 = white.  The title slot digit (tiles 56-58, pixel
  ; index 3 — designed for the score HUD sprites, where index 3 = sprite
  ; pal0 white) renders white as BG only through pal1; every screen's attr
  ; table is cleared to 0, so pal1 is otherwise unused and this is safe.
  lda #$3F
  sta PPUADDR
  lda #$07
  sta PPUADDR
  lda #$30
  sta PPUDATA
  ; M10+ lake: BG pal2 ($3F09-0B) = water blues.  pal2 is otherwise unused
  ; (every screen's attr table is cleared to 0 = pal0); only the lake's water
  ; cells point their attr bytes at pal2, so nothing else can reach these.
  lda #$3F
  sta PPUADDR
  lda #$09
  sta PPUADDR
  lda #$12          ; $3F09 deep water blue    (32,56,239)
  sta PPUDATA
  lda #$21          ; $3F0A surface blue       (60,190,255)
  sta PPUDATA
  lda #$30          ; $3F0B white ripple       (255,255,255)
  sta PPUDATA

  ; ---- sprite palettes (nesemu.py:694 / FCEUX ppu.cpp:1595: sprite pal
  ;      base = $3F10 + (attr&3)*4, colors 1-3 at +1..+3) ----
  ; pal0 (OAM attr bit0=0 -> Eve's HEAD): red / skin / white
  lda #$3F
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda #$16          ; $3F11 red    (hair, glowing eyes)
  sta PPUDATA
  lda #$36          ; $3F12 skin   (warm peach — $36=(255,190,178))
  sta PPUDATA
  lda #$30          ; $3F13 white  (highlight)
  sta PPUDATA
  ; pal1 (OAM attr bit0=1 -> Eve's TORSO/LEGS): blue / purple / green
  lda #$3F
  sta PPUADDR
  lda #$15
  sta PPUADDR
  lda #$11          ; $3F15 blue    (cheer skirt)
  sta PPUDATA
  lda #$13          ; $3F16 purple  (NCZ sports top)
  sta PPUDATA
  lda #$1A          ; $3F17 green   (boots)
  sta PPUDATA
  ; pal2 (OAM attr 2 -> M6+ EVE LEGGS: red leggings / white lace / green boots)
  lda #$3F
  sta PPUADDR
  lda #$19
  sta PPUADDR
  lda #$16          ; $3F19 red    (lace leggings)
  sta PPUDATA
  lda #$30          ; $3F1A white  (lace trim)
  sta PPUDATA
  lda #$1A          ; $3F1B green  (boots)
  sta PPUDATA
  ; pal3 (OAM attr 3 -> M6+ EVE TORSO: purple top / white NCZ / blue skirt)
  lda #$3F
  sta PPUADDR
  lda #$1D
  sta PPUADDR
  lda #$13          ; $3F1D purple (NCZ sports top)
  sta PPUDATA
  lda #$30          ; $3F1E white  (NCZ lettering)
  sta PPUDATA
  lda #$11          ; $3F1F blue   (cheer skirt)
  sta PPUDATA

  ; ---- nametable @ $2000: clear all 30 rows x 32 cols (rule 4) ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_clear_row:
  ldy #32
_clear_col:
  lda #TILE_BLANK
  sta PPUDATA
  dey
  bne _clear_col
  inx
  cpx #30
  bne _clear_row

  ; ---- attribute table: exactly 64 zero writes (rule 6) ----
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  ldx #64
_attr_loop:
  lda #$00
  sta PPUDATA
  dex
  bne _attr_loop

  ; ---- checker border ----
  ; top row: $2000..$201F
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #32
_border_top:
  lda #TILE_CHECKER
  sta PPUDATA
  dex
  bne _border_top
  ; bottom row: row 29 -> $2000 + 29*32 = $23A0
  lda #$23
  sta PPUADDR
  lda #$A0
  sta PPUADDR
  ldx #32
_border_bottom:
  lda #TILE_CHECKER
  sta PPUDATA
  dex
  bne _border_bottom
  ; left column: rows 1..28, addr = $2000 + r*32, step +32 per row
  lda #$20
  sta TMP2
  lda #$20
  sta TMP
  ldx #28
_border_left:
  lda TMP2
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #TILE_CHECKER
  sta PPUDATA
  clc
  lda TMP
  adc #32
  sta TMP
  lda TMP2
  adc #0
  sta TMP2
  dex
  bne _border_left
  ; right column: rows 1..28, addr = $2000 + r*32 + 31
  lda #$20
  sta TMP2
  lda #$3F
  sta TMP
  ldx #28
_border_right:
  lda TMP2
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #TILE_CHECKER
  sta PPUDATA
  clc
  lda TMP
  adc #32
  sta TMP
  lda TMP2
  adc #0
  sta TMP2
  dex
  bne _border_right

  ; ---- TITLE screen (rule 10: clear + border + EVE/PRESS START on BOTH
  ;      nametables), then boot into the TITLE state.  draw_title re-clears
  ;      NT0/NT1 so the NT0-only border above is simply overwritten. ----
  ; Hold the NMI OFF across the one-shot title draw.  The NMI re-writes
  ; $2005 (scroll) every frame; a vblank landing mid-burst clobbers v/t and
  ; drops nametable writes (FCEUX/real HW render a garbled "ESS STA").  draw_title
  ; is long (both nametables) so it spans a vblank; with the NMI held off the
  ; whole draw is atomic.  Re-arm after; the first vblank post-cli turns rendering on.
  lda #0
  sta SAVE_SLOT       ; M9: slot 1 ("SAVE 1") selected by default
  sta SAVE_T          ; no flash pending
  lda #$00
  sta PPUCTRL
  jsr draw_title
  jsr _restore_scroll   ; rule 9: T -> $2000, scroll latches -> 0
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M
  lda #0
  sta GAME_STATE
  sta MUSIC_T         ; M10: init music ZP — FCEUX / real HW do NOT zero ZP at
  sta MUSIC_NOTE      ; power-on, and the title now takes _mus_play (not the
  sta MUSIC_ON        ; old _mus_off self-correct), so garbage MUSIC_ON would
  sta MUSIC_MODE      ; skip the start path; seed to 0 (song 0 = title/overworld)
  sta SHAKE_T         ; M10 polish: no shake carried from power-on garbage
  lda #<MUS_DATA      ; point MELODY_PTR/LEN at the overworld song so the first
  sta MELODY_PTR      ; _mus_start reads valid note data (never power-on garbage)
  lda #>MUS_DATA
  sta MELODY_PTR+1
  lda #MUS_LEN
  sta MELODY_LEN

  ; scroll + VRAM latch initial values (pattern 11: the NMI re-writes scroll
  ; from SCROLL_X/Y every frame; these seed the latches for the pre-NMI period)
  lda #$00
  sta SCROLL_X
  sta SCROLL_Y
  sta PPUSCROLL
  sta PPUSCROLL

  ; patterns 12-14: gate open, input/timer state armed
  sta GATE
  sta PAD_STATE
  sta PAD_EDGE
  sta COLORIDX
  lda #32
  sta MTIMER
  sta MRELOAD

  cli                  ; NMIs may fire now — the first one applies PPUMASK_M

MAIN:
  ; --- pattern 12: pacing handshake — let the next NMI run its body ---
  lda #$00
  sta GATE
  jsr WaitVBlank              ; frame pacing: vblank start -> vblank end
  jsr _mus_tick              ; M10: overworld music (GAME_STATE-driven)
  ; === GAME DISPATCH (runs once per frame, after the NMI sampled input) ===
  lda GAME_STATE
  beq _st_title
  cmp #1
  beq _st_play
  cmp #3
  beq _st_win
  cmp #4
  beq _st_map              ; M11: world map
  cmp #5
  beq _st_scroll           ; M12: scroll stage
  jsr _ow_tick             ; state 2: M6 overworld — explore / transitions
  jmp MAIN
_st_play:
  jsr _play_tick           ; state 1: Eve runs / jumps on the ground
  jmp MAIN
_st_title:
  jsr _title_tick          ; state 0: title — wait for START
  jmp MAIN
_st_map:
  jsr _map_tick            ; M11: world map — wait for START to close
  jmp MAIN
_st_scroll:
  jsr _scroll_tick         ; M12: scrolling stage — run / column-shift scroll
  jmp MAIN
_st_win:
  ; ---- M8: STAGE CLEAR — START returns to the hub (score + boss-run
  ; status persist; BOSS_ST stays 2 so the boss never re-arms) ----
  lda PAD_EDGE
  and #BTN_START
  beq _sw_done
  lda #$00
  sta WHIP_T
  sta LASER_T
  sta BOMB_ST
  sta ORB_ST
  sta MADNESS_T
  sta DROP_ST
  lda #2
  sta GAME_STATE
  jsr _ow_load
_sw_done:
  jmp MAIN

; ---- wait for start of vblank, then for its end ----
WaitVBlank:
  lda PPUSTATUS
  and #$80
  beq WaitVBlank
_wait_end:
  lda PPUSTATUS
  and #$80
  bne _wait_end
  rts

; ---- write PAL_CYCLE[Y] to BG palette 0 color 1 ($3F01) ----
; CRITICAL (header rule 9): the $2006 writes set the ENTIRE T register —
; including its scroll fields — so after any mid-frame $2006 write you MUST
; re-assert the scroll with two $2005 writes, or every later frame renders
; corrupted.  FCEUX catches this; nesemu does not model T and will not.
SetPalCycle:
  lda #$3F
  sta PPUADDR
  lda #$01
  sta PPUADDR
  lda PAL_CYCLE,y
  sta PPUDATA
  ; Restore a known good PPU state: point PPUADDR at the nametable base
  ; FIRST, then zero the scroll latches.  A bare $2005 pair would leave T
  ; pointing into the pattern table ($3F00 & $8C1F = $0C00) -> black screen.
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL
  rts

; ---- NMI: the single writer of all PPU presentation state (pattern 11) ----
; Structure mirrors BombSweeper's NMI (re/RE-NOTES.md "Frame structure"):
; save regs -> pacing gate -> frame counter -> apply PPU state from ZP ->
; OAM DMA -> input sample -> timer fan-out -> restore regs.
NMI:
  pha
  txa
  pha
  tya
  pha
  ; --- pattern 12: pacing gate — skip the body if it already ran this loop ---
  lda GATE
  bne _nmi_done
  inc GATE
  inc FRAME
  ; --- pattern 11: apply PPU state from ZP (only the NMI writes these regs) ---
  lda PPUCTRL_M
  sta PPUCTRL
  lda PPUMASK_M
  sta PPUMASK
  lda PPUSTATUS          ; read: clears VBlank flag + resets the T latch
  ; --- M10 polish: screen shake — jitter X by ±2 px while SHAKE_T is active.
  ; T-latch safe: the NMI read PPUSTATUS above (resetting T) and it owns both
  ; $2005 writes every frame, so offsetting the scroll here can't desync T. ---
  lda SHAKE_T
  beq _nmi_scroll_plain
  lda FRAME
  and #%00000001
  beq _nmi_shk_neg
  lda SCROLL_X
  clc
  adc #$02
  jmp _nmi_shk_xw
_nmi_shk_neg:
  lda SCROLL_X
  sec
  sbc #$02
_nmi_shk_xw:
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  dec SHAKE_T
  jmp _nmi_scrolled
_nmi_scroll_plain:
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
_nmi_scrolled:
  ; --- OAM: DMA the $0200 shadow every frame (single-writer OAM) ---
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  ; --- pattern 13: sample the controller + compute just-pressed edges ---
  jsr ReadPad
  ; --- pattern 14: master timer fan-out ---
  dec MTIMER
  bne _nmi_done
  lda MRELOAD
  sta MTIMER
  ; palette cycling DISABLED — stable white text.  (SetPalCycle kept below for
  ; later flash/cycle effects; just not called every reload.)
_nmi_done:
  pla
  tay
  pla
  tax
  pla
  rti

; ---- pattern 13: read $4016 into PAD_STATE, compute PAD_EDGE ----
; Bit order after the 8 rotations: bit0=Right bit1=Left bit2=Down bit3=Up
; bit4=Start bit5=Select bit6=B bit7=A  (same as our shift-in read loop).
; Edge = (old EOR new) AND new  ->  bits pressed THIS frame only.
ReadPad:
  lda PAD_STATE
  pha                    ; old state
  ldy #$01
  sty $4016              ; strobe high
  dey
  sty $4016              ; strobe low
  ldy #$08
_rdp_loop:
  lda $4016
  lsr a                  ; carry = button bit
  rol PAD_STATE          ; rotate into the state byte (shifts left)
  dey
  bne _rdp_loop
  pla
  eor PAD_STATE          ; bits that changed
  and PAD_STATE          ; ... and are now held = just pressed
  sta PAD_EDGE
  rts

; ============================================================================
; EVE game subroutines
; ============================================================================

; ---- rule 9: after $2006 writes, restore a known-good PPU state ----
_restore_scroll:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL
  rts

; ---- clear 30 rows x 32 cols blank at the current PPUADDR (rule 4) ----
_clear_nt:
  ldx #$00
_cn_row:
  ldy #32
_cn_col:
  lda #TILE_BLANK
  sta PPUDATA
  dey
  bne _cn_col
  inx
  cpx #30
  bne _cn_row
  rts

; ---- clear 64 attribute bytes at the current PPUADDR (rule 6) ----
_clear_attrs:
  ldx #64
_ca_loop:
  lda #$00
  sta PPUDATA
  dex
  bne _ca_loop
  rts

; ---- checker border on the nametable whose base HI byte is in A ----
; (NT0=$20, NT1=$24; lo byte always $00).  Clobbers A,X,TMP,TMP2 (Y safe).
_border:
  pha                   ; save base hi for the right column
  sta TMP2
  ; top row: TMP2:00, 32 tiles
  lda TMP2
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #32
_b_top:
  lda #TILE_CHECKER
  sta PPUDATA
  dex
  bne _b_top
  ; bottom row: (TMP2+3):A0, 32 tiles
  lda TMP2
  clc
  adc #3
  sta PPUADDR
  lda #$A0
  sta PPUADDR
  ldx #32
_b_bot:
  lda #TILE_CHECKER
  sta PPUDATA
  dex
  bne _b_bot
  ; left column: rows 1..28, addr TMP2:20 then +=32/row
  lda #$20
  sta TMP
  ldx #28
_b_left:
  lda TMP2
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #TILE_CHECKER
  sta PPUDATA
  clc
  lda TMP
  adc #32
  sta TMP
  lda TMP2
  adc #0
  sta TMP2
  dex
  bne _b_left
  ; right column: restore base hi, TMP=$3F
  pla
  sta TMP2
  lda #$3F
  sta TMP
  ldx #28
_b_right:
  lda TMP2
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #TILE_CHECKER
  sta PPUDATA
  clc
  lda TMP
  adc #32
  sta TMP
  lda TMP2
  adc #0
  sta TMP2
  dex
  bne _b_right
  rts

; ---- TITLE: EVE + PRESS START + border on BOTH nametables (rule 10) ----
draw_title:
  ; NT0
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$20
  jsr _border
  lda #$20              ; "EVE" row6 col13 = $20CD
  sta PPUADDR
  lda #$CD
  sta PPUADDR
  ldy #$00
_dt_eve:
  lda TXT_EVE,y
  sta PPUDATA
  iny
  cpy #5
  bne _dt_eve
  lda #$22              ; "PRESS START" row20 col10 = $228A
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_dt_start:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt_start
  ; M9: "SAVE n" slot line — row8 col13 = $210D (S A V E _ <digit>)
  lda #$21
  sta PPUADDR
  lda #$0D
  sta PPUADDR
  lda #T_S
  sta PPUDATA
  lda #T_A
  sta PPUDATA
  lda #T_V
  sta PPUDATA
  lda #T_E
  sta PPUDATA
  lda #0
  sta PPUDATA         ; space
  lda SAVE_SLOT
  clc
  adc #T_DIG0
  adc #1              ; slot 0-2 displays as digit 1-3
  sta PPUDATA
  ; NT1 (rule 10 — FCEUX shows NT1)
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$24
  jsr _border
  lda #$24              ; EVE  = $24CD
  sta PPUADDR
  lda #$CD
  sta PPUADDR
  ldy #$00
_dt1_eve:
  lda TXT_EVE,y
  sta PPUDATA
  iny
  cpy #5
  bne _dt1_eve
  lda #$26              ; PRESS START = $268A
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_dt1_start:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt1_start
  ; M9: "SAVE n" on NT1 — row8 col13 = $250D
  lda #$25
  sta PPUADDR
  lda #$0D
  sta PPUADDR
  lda #T_S
  sta PPUDATA
  lda #T_A
  sta PPUDATA
  lda #T_V
  sta PPUDATA
  lda #T_E
  sta PPUDATA
  lda #0
  sta PPUDATA
  lda SAVE_SLOT
  clc
  adc #T_DIG0
  adc #1
  sta PPUDATA
  ; M9: the slot digit (index 3) renders white only via BG pal1.  Attr
  ; bytes cover 4x4-tile blocks (nesemu render: attr_row = $23C0+(ty>>2)*8),
  ; and the digit tile (row8/col18) picks its palette from attr bits 2-3
  ; ((tx&2)|((ty&2)<<1) = 2).  Its block = attr row 2, col 4 -> $23D4/$27D4;
  ; value %00000100 puts pal1 on the digit cell only (the block's other
  ; tiles are the E glyph / blank sky and keep pal0).
  lda #$23
  sta PPUADDR
  lda #$D4
  sta PPUADDR
  lda #%00000100
  sta PPUDATA
  lda #$27
  sta PPUADDR
  lda #$D4
  sta PPUADDR
  lda #%00000100
  sta PPUDATA
  rts

; ---- M8: STAGE CLEAR + PRESS START on BOTH nametables (rule 10) ----
; Caller keeps rendering OFF (same NMI-off blit discipline as draw_title).
draw_win:
  ; NT0
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$20
  jsr _border
  lda #$21              ; "STAGE CLEAR" row8 col10 = $210A
  sta PPUADDR
  lda #$0A
  sta PPUADDR
  ldy #$00
_dw_win:
  lda TXT_WIN,y
  sta PPUDATA
  iny
  cpy #11
  bne _dw_win
  lda #$22              ; "PRESS START" row20 col10 = $228A (as title)
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_dw_start:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dw_start
  ; NT1 (rule 10 — FCEUX shows NT1)
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$24
  jsr _border
  lda #$25              ; STAGE CLEAR = $250A
  sta PPUADDR
  lda #$0A
  sta PPUADDR
  ldy #$00
_dw1_win:
  lda TXT_WIN,y
  sta PPUDATA
  iny
  cpy #11
  bne _dw1_win
  lda #$26              ; PRESS START = $268A
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_dw1_start2:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dw1_start2
  rts

; ---- PLAY: sky (backdrop) + ground rows 27-28 on BOTH nametables ----
draw_play:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$23              ; NT0 ground rows 27-28 = $2360, 64 tiles
  sta PPUADDR
  lda #$60
  sta PPUADDR
  ldx #64
_gp0:
  lda #T_GROUND
  sta PPUDATA
  dex
  bne _gp0
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$27              ; NT1 ground = $2760
  sta PPUADDR
  lda #$60
  sta PPUADDR
  ldx #64
_gp1:
  lda #T_GROUND
  sta PPUDATA
  dex
  bne _gp1
  ; ---- M4 gfx: rolling-hill horizon (row 26) + scattered clouds ----
  lda #$23
  sta PPUADDR
  lda #$40
  sta PPUADDR
  ldx #32
_g_hill0:
  lda #T_HILL
  sta PPUDATA
  dex
  bne _g_hill0
  lda #$27
  sta PPUADDR
  lda #$40
  sta PPUADDR
  ldx #32
_g_hill1:
  lda #T_HILL
  sta PPUDATA
  dex
  bne _g_hill1
  ldx #0
_g_cloud:
  lda CLOUD_ADR,x
  sta PPUADDR
  inx
  lda CLOUD_ADR,x
  sta PPUADDR
  inx
  lda #T_CLOUD
  sta PPUDATA
  cpx #16
  bne _g_cloud
  rts

; ---- TITLE state: START -> safe transition to PLAY ----
_title_tick:
  lda PAD_EDGE
  and #BTN_START
  beq _tt_up           ; M9: no START -> fall into the save menu checks
  lda #$00
  sta PPUMASK_M         ; NMI keeps rendering OFF ...
  sta PPUMASK           ; ... and so does this (rule 8)
  lda #0
  sta OW_SCR          ; M6: the hub starts at the plains (screen 0)
  jsr _ow_draw        ; M6: base scenery + per-screen extras (gate on 2)
  jsr _restore_scroll   ; rule 9
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK           ; rendering ON
  lda #2
  sta GAME_STATE      ; M6: START -> OVERWORLD hub
  lda #120
  sta P_X
  lda #GROUND_Y
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  lda #0
  sta P_FACE        ; face right
  lda #0
  sta WHIP_T        ; whip idle
  sta LASER_T       ; M6: no beam in flight
  sta BOMB_ST       ; M6: no bomb in flight
  sta ORB_ST        ; M6 ability #3: no orb/madness
  sta MADNESS_T
  sta DROP_ST        ; M7a: no heart drop carries into a new game
  sta SCORE_ONES     ; M6+: new game zeroes the kill odometer
  sta SCORE_TENS
  sta SCORE_HUND
  lda #3
  sta EVE_HP         ; M3+: 3 HP (hearts HUD shows on the hub too)
  sta MAX_HP         ; M7b: capacity 3; level 2 @ 10 kills -> 4, level 3 @ 25 -> 5
  lda #0
  sta BOSS_ST        ; M8: the boss re-arms for the new run
  jsr _boss_hide
  lda #0
  sta INVNC_T        ; start vulnerable
  sta ANIM_T         ; M5: walk cycle idle (A is still 0 here)
  jsr _commit_eve
  jmp _tt_done
; ---- M9: title save menu — UP/DOWN cycles the slot (redraws the SAVE n
; line), A loads it (magic + checksum checked; empty/corrupt = no-op) ----
_tt_up:
  lda PAD_EDGE
  and #BTN_UP
  beq _tt_noup
  lda SAVE_SLOT
  beq _tt_upw           ; 0 wraps to 2
  dec SAVE_SLOT
  jmp _tt_redraw
_tt_upw:
  lda #2
  sta SAVE_SLOT
  jmp _tt_redraw
_tt_noup:
  lda PAD_EDGE
  and #BTN_DOWN
  beq _tt_nodown
  lda SAVE_SLOT
  cmp #2
  beq _tt_dnw           ; 2 wraps to 0
  inc SAVE_SLOT
  jmp _tt_redraw
_tt_dnw:
  lda #0
  sta SAVE_SLOT
_tt_redraw:
  lda #$00
  sta PPUMASK_M
  sta PPUMASK           ; rendering OFF for the re-blit (rule 8)
  jsr draw_title
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  jmp _tt_done
_tt_nodown:
  lda PAD_EDGE
  and #BTN_A
  beq _tt_noa
  jsr _load_game        ; valid slot -> hub at the saved position
_tt_noa:
_tt_done:
  rts

; ============================================================================
; ---- M9 SAVE SYSTEM: battery SRAM (mapper 1), 3 slots of 16 bytes ----
; Slot n lives at $6000 + n*16:
;   +0 magic $E5 | +1..3 score digits | +4 MAX_HP | +5 EVE_HP | +6 BOSS_ST |
;   +7 OW_SCR | +8 P_X | +9 checksum (sum of +0..+8 & $FF) | +10..15 unused
; MMC1 reset defaults already enable SRAM (DRegs[0]=$1F bit3) and map the
; banks we use, so no control-register writes are needed (FCEUX mmc1.cpp);
; nesemu exposes SRAM at $6000-$7FFF unconditionally (same effective layout).
; ============================================================================
_save_game:
  lda SAVE_SLOT
  asl
  asl
  asl
  asl                   ; A = slot * 16
  tax
  lda #0
  sta SUM_T
  lda #$E5
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda SCORE_ONES
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda SCORE_TENS
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda SCORE_HUND
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda MAX_HP
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda EVE_HP
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda BOSS_ST
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda OW_SCR
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda P_X
  sta $6000,X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda SUM_T
  sta $6000,X           ; checksum at +9
  ; "SAVE" flash: row1 col14-17 = $202E / $242E, both NTs (rule 10)
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  lda #$20
  sta PPUADDR
  lda #$2E
  sta PPUADDR
  lda #T_S
  sta PPUDATA
  lda #T_A
  sta PPUDATA
  lda #T_V
  sta PPUDATA
  lda #T_E
  sta PPUDATA
  lda #$24
  sta PPUADDR
  lda #$2E
  sta PPUADDR
  lda #T_S
  sta PPUDATA
  lda #T_A
  sta PPUDATA
  lda #T_V
  sta PPUDATA
  lda #T_E
  sta PPUDATA
  jsr _restore_scroll   ; rule 9
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #90
  sta SAVE_T
  jsr SfxLaser
  rts

_load_game:
  lda SAVE_SLOT
  asl
  asl
  asl
  asl                   ; A = slot * 16
  tax
  lda $6000,X           ; magic
  cmp #$E5
  beq _lg_magic
  jmp _lg_fail          ; empty or corrupt slot: no-op (branch-range safe)
_lg_magic:
  lda $6000,X
  sta SUM_T
  inx
  lda $6000,X
  sta SCORE_ONES
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta SCORE_TENS
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta SCORE_HUND
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta MAX_HP
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta EVE_HP            ; clamped below now that MAX_HP is restored
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta BOSS_ST
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta OW_SCR
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X
  sta P_X
  clc
  adc SUM_T
  sta SUM_T
  inx
  lda $6000,X           ; checksum byte
  cmp SUM_T
  beq _lg_chk
  jmp _lg_fail
_lg_chk:
  ; HP sanity: 1 <= EVE_HP <= MAX_HP
  lda EVE_HP
  bne _lg_hp1
  lda MAX_HP
  sta EVE_HP
_lg_hp1:
  cmp MAX_HP
  bcc _lg_hpok
  lda MAX_HP
  sta EVE_HP
_lg_hpok:
  ; drop into the hub at the saved position (rendering OFF for the blit)
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  jsr _ow_draw          ; draws the saved OW_SCR screen
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #2
  sta GAME_STATE
  lda #GROUND_Y
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  lda #0
  sta P_FACE
  lda #0
  sta WHIP_T
  sta LASER_T
  sta BOMB_ST
  sta ORB_ST
  sta MADNESS_T
  sta DROP_ST
  jsr _commit_eve
  rts
_lg_fail:
  rts

_ow_saveflash:
  lda SAVE_T
  beq _ow_sf_done
  dec SAVE_T
  bne _ow_sf_done
  ; expired: blank row1 col14-17 on both NTs.  Row 1 is pure sky on every
  ; overworld screen (clouds live on rows 5/9), so blanks are the correct
  ; restore — and a late erase after a screen transition is harmless.
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  lda #$20
  sta PPUADDR
  lda #$2E
  sta PPUADDR
  lda #0
  sta PPUDATA
  sta PPUDATA
  sta PPUDATA
  sta PPUDATA
  lda #$24
  sta PPUADDR
  lda #$2E
  sta PPUADDR
  lda #0
  sta PPUDATA
  sta PPUDATA
  sta PPUDATA
  sta PPUDATA
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
_ow_sf_done:
  rts

; ============================================================================
; ---- M6 OVERWORLD: discrete screens (Zelda-1 style), hub before the arena ----
; Screen 0 plains -> 1 road -> 2 arena gate. Walk east into the gate = fresh
; combat arena; START in the arena returns here. The hub is safe: no crawler,
; no whip/beam (those live in _combat_tick, which only _play_tick runs).
; ============================================================================
; _ow_draw: base scenery + per-screen extras. CALLER keeps rendering OFF
; (NMI-off blit discipline — same as the title / game-over swaps).
_ow_draw:
  jsr draw_play
  lda OW_SCR
  cmp #1
  beq _owd_s1
  cmp #2
  beq _owd_s2
  cmp #3
  beq _owd_s3
  cmp #4
  beq _owd_s4
  cmp #5
  beq _owd_s5
  jmp _owd_done           ; screen 0: open plains (verified baseline)
_owd_s1:
  jsr _owd_trees3         ; forest road: trees at cols 4, 13, 22
  jsr _owd_road           ; white road stripe, row 27
  jmp _owd_done
_owd_s2:
  jsr _owd_lair           ; M10: boss-lair approach — rocky badlands
  jmp _owd_done
_owd_s3:
  jsr _owd_lake           ; M10+: lake crossing — water replaces hills+ground
  jmp _owd_done
_owd_s4:
  jsr _owd_cave           ; M10+: cave interior (dark void backdrop)
  jmp _owd_done
_owd_s5:
  jsr _owd_gate           ; arena gate, col 30 rows 24-26
  jsr _owd_trees2         ; gate-approach trees, cols 24, 26
  jsr _owd_road           ; road leading up to the gate
_owd_done:
  rts

; --- screen 2: the arena gate, col 30 rows 24-26 (x240-247, y192-215) ---
_owd_gate:
  lda #$23              ; NT0 row 24 col 30 = $231E
  sta PPUADDR
  lda #$1E
  sta PPUADDR
  lda #T_GATE_TOP
  sta PPUDATA
  lda #$23              ; row 25 = $233E
  sta PPUADDR
  lda #$3E
  sta PPUADDR
  lda #T_GATE_BODY
  sta PPUDATA
  lda #$23              ; row 26 = $235E (overwrites the hill tile)
  sta PPUADDR
  lda #$5E
  sta PPUADDR
  lda #T_GATE_BODY
  sta PPUDATA
  lda #$27              ; NT1 mirror: $271E / $273E / $275E
  sta PPUADDR
  lda #$1E
  sta PPUADDR
  lda #T_GATE_TOP
  sta PPUDATA
  lda #$27
  sta PPUADDR
  lda #$3E
  sta PPUADDR
  lda #T_GATE_BODY
  sta PPUDATA
  lda #$27
  sta PPUADDR
  lda #$5E
  sta PPUADDR
  lda #T_GATE_BODY
  sta PPUDATA
  rts

; --- white road stripe: row 27 (lo $60), all 32 cols, both NTs ---
_owd_road:
  ldx #0
_owr_loop:
  lda #$23
  sta PPUADDR
  txa
  clc
  adc #$60              ; row 27 lo = $60 + col
  sta PPUADDR
  lda #T_STONE
  sta PPUDATA
  lda #$27              ; NT1 mirror
  sta PPUADDR
  txa
  clc
  adc #$60
  sta PPUADDR
  lda #T_STONE
  sta PPUDATA
  inx
  cpx #32
  bne _owr_loop
  rts

; --- trees: canopy row 25 (lo $20) + trunk row 26 (lo $40), cols from table ---
_owd_trees3:
  ldy #0
_owt3_loop:
  lda TREE_COL,y
  clc
  adc #$20
  tax
  lda #$23
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TREE_TOP
  sta PPUDATA
  lda #$27
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TREE_TOP
  sta PPUDATA
  lda TREE_COL,y
  clc
  adc #$40
  tax
  lda #$23
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TRUNK
  sta PPUDATA
  lda #$27
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TRUNK
  sta PPUDATA
  iny
  cpy #3
  bne _owt3_loop
  rts

_owd_trees2:
  ldy #0
_owt2_loop:
  lda GATE_TREE_COL,y
  clc
  adc #$20
  tax
  lda #$23
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TREE_TOP
  sta PPUDATA
  lda #$27
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TREE_TOP
  sta PPUDATA
  lda GATE_TREE_COL,y
  clc
  adc #$40
  tax
  lda #$23
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TRUNK
  sta PPUDATA
  lda #$27
  sta PPUADDR
  txa
  sta PPUADDR
  lda #T_TRUNK
  sta PPUDATA
  iny
  cpy #2
  bne _owt2_loop
  rts

; _owd_lair: M10 boss-lair approach (screen 2) — rocky badlands on the
; row-26 horizon: brown spires + white bones + a skull centerpiece.  Same
; table-driven both-nametable writes as the trees (rule 10).
_owd_lair:
  ldy #0
_owl_loop:
  lda LAIR_COL,y
  clc
  adc #$40              ; row 26 lo
  tax
  lda #$23
  sta PPUADDR
  txa
  sta PPUADDR
  lda LAIR_TILE,y
  sta PPUDATA
  lda #$27
  sta PPUADDR
  txa
  sta PPUADDR
  lda LAIR_TILE,y
  sta PPUDATA
  iny
  cpy #6
  bne _owl_loop
  rts

; _owd_lake: M10+ lake crossing (screen 3).  Water replaces the hills+ground
; rows 26-29: surface row 26 alternates T_WTR_A/B (shimmer), rows 27-29 deep
; T_WTR_D.  Water uses BG pal2 — attr row 6 bottom field + row 7 top field
; point at pal2 ($A0 / $0A).  Both nametables (rule 10).  Eve wades at
; GROUND_Y so her feet sit on the surface row.  Same rendering-off context as
; _owd_lair (called from _ow_draw inside _ow_load), so no extra NMI guard.
_owd_lake:
  ; --- surface row 26: alternating A/B, NT0 ($2340) ---
  lda #$23
  sta PPUADDR
  lda #$40
  sta PPUADDR
  ldx #0
_owk_s0:
  txa
  and #1
  beq _owk_sa
  lda #T_WTR_B
  jmp _owk_w0
_owk_sa:
  lda #T_WTR_A
_owk_w0:
  sta PPUDATA
  inx
  cpx #32
  bne _owk_s0
  ; --- surface row 26, NT1 ($2740) ---
  lda #$27
  sta PPUADDR
  lda #$40
  sta PPUADDR
  ldx #0
_owk_s1:
  txa
  and #1
  beq _owk_sb
  lda #T_WTR_B
  jmp _owk_w1
_owk_sb:
  lda #T_WTR_A
_owk_w1:
  sta PPUDATA
  inx
  cpx #32
  bne _owk_s1
  ; --- deep rows 27-29 (96 tiles), NT0 ($2360..$23BF) ---
  lda #$23
  sta PPUADDR
  lda #$60
  sta PPUADDR
  ldx #0
_owk_d0:
  lda #T_WTR_D
  sta PPUDATA
  inx
  cpx #96
  bne _owk_d0
  ; --- deep rows 27-29, NT1 ($2760..$27BF) ---
  lda #$27
  sta PPUADDR
  lda #$60
  sta PPUADDR
  ldx #0
_owk_d1:
  lda #T_WTR_D
  sta PPUDATA
  inx
  cpx #96
  bne _owk_d1
  ; --- attr NT0: row 6 = $A0 (rows 26-27 -> pal2), row 7 = $0A (rows 28-29) ---
  lda #$23
  sta PPUADDR
  lda #$F0
  sta PPUADDR
  ldx #8
_owk_a0:
  lda #$A0
  sta PPUDATA
  dex
  bne _owk_a0
  ldx #8
_owk_a1:
  lda #$0A
  sta PPUDATA
  dex
  bne _owk_a1
  ; --- attr NT1 ---
  lda #$27
  sta PPUADDR
  lda #$F0
  sta PPUADDR
  ldx #8
_owk_a2:
  lda #$A0
  sta PPUDATA
  dex
  bne _owk_a2
  ldx #8
_owk_a3:
  lda #$0A
  sta PPUDATA
  dex
  bne _owk_a3
  rts

; _owd_cave: M10+ cave interior (screen 4).  _ow_backdrop switches $3F00 to
; black, so the cave void (rows 3-25) reads as darkness.  Framed by a rock
; ceiling (rows 0-2) + floor (rows 26-29); stalactites hang from the ceiling
; (row 3, cols 5/12/19/26) and glow crystals / bones / a skull sit on the floor
; line (row 26).  The base clouds (rows 5/9) are erased to tile 0 (= backdrop)
; so nothing floats in the void.  BG pal0 (attr 0) — no attr writes.  Both
; nametables (rule 10).  Same rendering-off context as _owd_lair.
_owd_cave:
  ; --- erase the base clouds: CLOUD_ADR = 8 hi/lo pairs -> tile 0 (= backdrop)
  ldx #0
_owc_cloud:
  lda CLOUD_ADR,x
  sta PPUADDR
  inx
  lda CLOUD_ADR,x
  sta PPUADDR
  inx
  lda #0
  sta PPUDATA
  cpx #16
  bne _owc_cloud
  ; --- ceiling rows 0-2 (3x32 = 96 tiles T_CAV_C), NT0 ($2000) ---
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldy #3
_owc_crow0:
  ldx #0
_owc_ctile0:
  lda #T_CAV_C
  sta PPUDATA
  inx
  cpx #32
  bne _owc_ctile0
  dey
  bne _owc_crow0
  ; --- ceiling rows 0-2, NT1 ($2400) ---
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldy #3
_owc_crow1:
  ldx #0
_owc_ctile1:
  lda #T_CAV_C
  sta PPUDATA
  inx
  cpx #32
  bne _owc_ctile1
  dey
  bne _owc_crow1
  ; --- stalactites row 3 (CAV_STAL_COL), NT0 ($20) ---
  ldy #0
_owc_st0:
  lda #$20
  sta PPUADDR
  lda CAV_STAL_COL,y
  sta PPUADDR
  lda #T_CAV_S
  sta PPUDATA
  iny
  cpy #4
  bne _owc_st0
  ; --- stalactites row 3, NT1 ($24) ---
  ldy #0
_owc_st1:
  lda #$24
  sta PPUADDR
  lda CAV_STAL_COL,y
  sta PPUADDR
  lda #T_CAV_S
  sta PPUDATA
  iny
  cpy #4
  bne _owc_st1
  ; --- floor rows 26-29 (4x32 = 128 tiles T_CAV_C), NT0 ($2340) ---
  lda #$23
  sta PPUADDR
  lda #$40
  sta PPUADDR
  ldy #4
_owc_frow0:
  ldx #0
_owc_ftile0:
  lda #T_CAV_C
  sta PPUDATA
  inx
  cpx #32
  bne _owc_ftile0
  dey
  bne _owc_frow0
  ; --- floor rows 26-29, NT1 ($2740) ---
  lda #$27
  sta PPUADDR
  lda #$40
  sta PPUADDR
  ldy #4
_owc_frow1:
  ldx #0
_owc_ftile1:
  lda #T_CAV_C
  sta PPUDATA
  inx
  cpx #32
  bne _owc_ftile1
  dey
  bne _owc_frow1
  ; --- floor detail row 26 (CAV_DET_COL/CAV_DET_TILE), NT0 ($23) ---
  ldy #0
_owc_d0:
  lda #$23
  sta PPUADDR
  lda CAV_DET_COL,y
  sta PPUADDR
  lda CAV_DET_TILE,y
  sta PPUDATA
  iny
  cpy #4
  bne _owc_d0
  ; --- floor detail row 26, NT1 ($27) ---
  ldy #0
_owc_d1:
  lda #$27
  sta PPUADDR
  lda CAV_DET_COL,y
  sta PPUADDR
  lda CAV_DET_TILE,y
  sta PPUDATA
  iny
  cpy #4
  bne _owc_d1
  rts

; _ow_backdrop: M10+ per-screen backdrop ($3F00).  The cave (screen 4) needs a
; black void; every other screen keeps the sky-blue $22.  NMI-off across the
; $2006/$2007 palette write (the T-latch is sacred — same discipline as the HP
; bar), then _restore_scroll + re-arm.  Called at the top of _ow_load, so the
; backdrop is correct for the screen being drawn and is restored on every exit
; (OW_SCR is already the NEW screen when _ow_load runs).
_ow_backdrop:
  lda OW_SCR
  cmp #4
  bne _owb_sky
  lda #CAVE_DARK
  jmp _owb_hold
_owb_sky:
  lda #$22
_owb_hold:
  pha                   ; hold the color across the PPUADDR writes
  lda #$00
  sta PPUCTRL           ; NMI OFF (long-blit discipline)
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  pla
  sta PPUDATA           ; $3F00 = backdrop color
  jsr _restore_scroll   ; rule 9
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M         ; re-arm
  rts

; _ow_load: (re)draw the current overworld screen, rendering OFF then ON.
_ow_load:
  lda #0
  sta PAD_EDGE          ; consume input edges on (re)entering the overworld: a
                        ; START that triggered THIS transition (arena->hub, win
                        ; ->hub, map close) must not be re-seen by _ow_tick the
                        ; next frame and instantly reopen the world map.  The
                        ; NMI recomputes it, so a held button yields edge=0.
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  jsr _ow_backdrop      ; M10+: per-screen $3F00 (cave = black void, else sky)
  jsr _ow_draw
  jsr _restore_scroll   ; rule 9
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  rts

; ============================================================================
; M11: WORLD MAP.  START on the overworld opens a map of the whole journey:
; one 4x4-tile cell per location (0 plains, 1 road, 2 lair, 3 lake, 4 cave,
; 5 gate, 6 the arena) in a horizontal strip, each filled with that area's
; representative tile; the CURRENT screen (OW_SCR) is marked solid white.
; _ow_load on close restores the per-screen backdrop.  Both nametables (rule
; 10).  The lake cell points its attr at BG pal2 so its water tile is blue;
; the marker cell is forced back to pal0 so the white marker stays white on
; every screen (incl. the lake).
; ============================================================================

; _open_map: rendering OFF, black map backdrop ($3F00, NMI-off palette write),
; draw, rendering ON, then GAME_STATE 4.
_open_map:
  lda #$00
  sta PPUMASK_M
  sta PPUMASK          ; rendering off
  lda #$00
  sta PPUCTRL          ; NMI off across the palette write (rule 9 discipline)
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$2F             ; map backdrop = black "map table"
  sta PPUDATA
  jsr _restore_scroll
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M        ; re-arm the NMI
  jsr draw_map
  jsr _restore_scroll  ; rule 9
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK          ; rendering on
  lda #0
  sta PAD_EDGE         ; consume the opening edge — _map_tick runs next frame
                       ; and would otherwise see the stale START press (the
                       ; NMI-off palette window above can skip a sample) and
                       ; instantly re-close the map
  lda #4
  sta GAME_STATE
  rts

; _map_tick: the map waits for a fresh START press to close.  PAD_EDGE only
; fires on a new press, so the START that OPENED the map (held) can't instantly
; re-close it — the player must release and press again.
_map_tick:
  lda PAD_EDGE
  and #BTN_START
  beq _mt_wait
  lda #2
  sta GAME_STATE
  jsr _ow_load         ; redraw the overworld (restores screen + backdrop)
  rts
_mt_wait:
  rts

; _map_row: write ONE nametable row = 7 map cells (4 tiles each) + 4 margin
; blanks.  The current cell (OW_SCR) renders solid white (T_BAR) as the
; "you are here" marker.  Clobbers A, X, Y, TMP.  Auto-increment lands on the
; next row after the 32 tiles, so four calls fill rows 12-15.
_map_row:
  ldx #0               ; cell index 0..6
_mr_cell:
  lda MAP_TILES,x      ; that area's representative tile
  cpx OW_SCR
  bne _mr_tile
  lda #T_BAR           ; current screen -> white marker
_mr_tile:
  sta TMP
  ldy #4               ; 4 tiles wide
_mr_px:
  lda TMP
  sta PPUDATA
  dey
  bne _mr_px
  inx
  cpx #7
  bne _mr_cell
  ldy #4               ; 4 margin blanks (cols 28-31)
_mr_bl:
  lda #TILE_BLANK
  sta PPUDATA
  dey
  bne _mr_bl
  rts

; draw_map: render the whole map (caller _open_map owns the rendering gate).
draw_map:
  ; ---- NT0 ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$21             ; row 12 = $2180; four _map_row calls fill rows 12-15
  sta PPUADDR
  lda #$80
  sta PPUADDR
  jsr _map_row
  jsr _map_row
  jsr _map_row
  jsr _map_row
  ; lake cell (3) attr -> pal2 so its water tile is blue
  lda #$23
  sta PPUADDR
  lda #$DB
  sta PPUADDR
  lda #$AA
  sta PPUDATA
  ; current cell attr -> pal0 (white marker on any screen, incl. the lake)
  lda OW_SCR
  clc
  adc #$D8             ; $23D8 + OW_SCR (attr row 3, col OW_SCR)
  sta TMP
  lda #$23
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #$00
  sta PPUDATA
  ; "PRESS START" row 20 col 10 = $228A
  lda #$22
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_mr_ps0:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _mr_ps0
  ; ---- NT1 (rule 10) ----
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$25             ; row 12 = $2580
  sta PPUADDR
  lda #$80
  sta PPUADDR
  jsr _map_row
  jsr _map_row
  jsr _map_row
  jsr _map_row
  lda #$27
  sta PPUADDR
  lda #$DB
  sta PPUADDR
  lda #$AA
  sta PPUDATA
  lda OW_SCR
  clc
  adc #$D8
  sta TMP
  lda #$27
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #$00
  sta PPUDATA
  lda #$26             ; PRESS START NT1 = $268A
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_mr_ps1:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _mr_ps1
  rts

; ============================================================================
; M12: SCROLL STAGE — a level wider than one screen that scrolls by the
; column-shift method (GAME_STATE 5).  Entered with DOWN on the overworld,
; exited with START.  MMC1 + two nametables means no nametable switching, so
; the level lives in a WRAM tile buffer (SCRL_BUF, row-major 30 x SCRL_W);
; NT0 holds the visible 32-column window and is re-rendered from the buffer
; every 8 px of camera travel, with SCROLL_X = CAM & 7 giving sub-tile
; smoothness between re-renders.  Eve runs in level space (SCRL_PX); the
; camera (SCRL_CAM) follows her, clamped to the level ends.  Only the varied
; rows (25-26) are re-rendered per step — sky (0-24) and sub-surface dirt
; (27-29) are uniform, so a window shift never changes them.
; ============================================================================
SCRL_BUF = $6040          ; WRAM level buffer (the save slots use $6000-$602F)
SCRL_W   = 96             ; level width in tiles (3 screens = 768 px)

_scroll_init:
  lda #0
  sta PAD_EDGE            ; eat the DOWN that entered (stale-edge rule)
  lda #0
  sta E_DEAD              ; M12d: scroll enemy starts alive (not destroyed)
  sta H_GOT               ; M12f: heart collectible starts un-collected
  sta COIN_GOT            ; M13: coins start un-collected
  sta BONUS_GOT            ; M14: bonus coin starts un-collected
  sta TRG_GOT             ; M16: treasure starts un-collected
  sta BOSS_ST
  sta WHIP_T
  sta LASER_T
  sta BOMB_ST
  sta ORB_ST
  sta MADNESS_T
  sta DROP_ST
  sta SHAKE_T
  lda #148                ; M12d: enemy level X — flat col 18, just past the first pit
  sta E_LX
  lda #1
  sta E_VX                ; M12e: patrol velocity +1 (paces east in [148,160])
  lda #1
  sta E_ALIVE             ; M12d: crawler active; _scroll_tick hides it when off-screen
  jsr _scroll_gen         ; build the level in WRAM
  lda #40
  sta SCRL_PX             ; Eve starts near the west edge ...
  lda #0
  sta SCRL_PX+1
  sta SCRL_CAM            ; ... camera at 0
  sta SCRL_CAM+1
  sta SCRL_TILE
  lda #40                 ; M12c: pit respawn point starts at her start spot
  sta SCRL_SAFE
  lda #0
  sta SCRL_SAFE+1
  lda #GROUND_Y
  sta SCRL_SAFEY
  lda #$00
  sta PPUCTRL             ; one NMI-off window: sky backdrop + level blit
  sta PPUMASK
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$22                ; sky = universal background color
  sta PPUDATA
  jsr _scroll_render
  jsr _restore_scroll     ; rule 9
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #%10000000
  sta PPUCTRL             ; re-arm NMI
  sta PPUCTRL_M
  lda #GROUND_Y
  sta P_Y
  lda #40
  sta P_X                 ; screen X == level X (camera 0)
  lda #0
  sta P_FACE
  sta P_VY
  lda #1
  sta P_GR
  lda #5
  sta GAME_STATE          ; set BEFORE _commit_eve (hearts/enemy key off it)
  jsr _commit_eve
  rts

_scroll_gen:
  lda #<SCRL_BUF
  sta SCRL_PTR
  lda #>SCRL_BUF
  sta SCRL_PTR+1
  lda #0
  sta SCRL_ROW
  ldy #0                  ; (SCRL_PTR),y with Y=0 -> [SCRL_PTR]
_gen_row:
  lda #0
  sta SCRL_COL
_gen_col:                 ; M12c: hills + pits — HILL_PAT 5 = gap (pit column)
  lda SCRL_COL
  and #15
  tax
  lda HILL_PAT,X
  cmp #5
  beq _gen_blank          ; pit column: every row is sky (a hole to fall into)
  lda #27
  sec
  sbc HILL_PAT,X          ; surface = 27 - height
  cmp SCRL_ROW            ; surface row vs current row
  bcc _gen_ground         ; surface < row  -> ground
  beq _gen_ground         ; surface == row -> ground (the surface tile)
  jmp _gen_blank          ; surface > row  -> sky
_gen_ground:
  lda #T_GROUND
  jmp _gen_store
_gen_store:
  sta (SCRL_PTR),y
  inc SCRL_PTR
  bne _gen_ptr
  inc SCRL_PTR+1
_gen_ptr:
  inc SCRL_COL
  lda SCRL_COL
  cmp #SCRL_W
  bne _gen_col
  inc SCRL_ROW
  lda SCRL_ROW
  cmp #30
  bne _gen_row
  rts
_gen_blank:
  lda #TILE_BLANK
  jmp _gen_store

_scroll_render:
  ; attribute tables -> all pal0 (NT0 $23C0, NT1 $27C0, 64 bytes each)
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  ldx #64
_ren_a0:
  lda #0
  sta PPUDATA
  dex
  bne _ren_a0
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  ldx #64
_ren_a1:
  lda #0
  sta PPUDATA
  dex
  bne _ren_a1
  ; tiles: NT0 = buffer cols 0-31, NT1 = cols 32-63, rows 0-29
  lda #<SCRL_BUF
  sta SCRL_PTR
  lda #>SCRL_BUF
  sta SCRL_PTR+1
  lda #$00
  sta SCRL_NTL
  lda #$20
  sta SCRL_NTH
  lda #$00
  sta SCRL_NT1L
  lda #$24
  sta SCRL_NT1H
  lda #0
  sta SCRL_R
_ren_row:
  lda SCRL_NTH
  sta PPUADDR
  lda SCRL_NTL
  sta PPUADDR
  ldy #0
  ldx #32
_ren_t0:
  lda (SCRL_PTR),y
  sta PPUDATA
  iny
  dex
  bne _ren_t0
  lda SCRL_NT1H
  sta PPUADDR
  lda SCRL_NT1L
  sta PPUADDR
  ldx #32
_ren_t1:
  lda (SCRL_PTR),y        ; Y runs 32..63 -> buffer cols 32-63
  sta PPUDATA
  iny
  dex
  bne _ren_t1
  clc
  lda SCRL_PTR
  adc #96
  sta SCRL_PTR
  lda SCRL_PTR+1
  adc #0
  sta SCRL_PTR+1
  clc
  lda SCRL_NTL
  adc #32                ; next nametable ROW is 32 tiles on (was `inc`=+1)
  sta SCRL_NTL
  bcc _ren_n0
  inc SCRL_NTH
_ren_n0:
  clc
  lda SCRL_NT1L
  adc #32
  sta SCRL_NT1L
  bcc _ren_n1
  inc SCRL_NT1H
_ren_n1:
  inc SCRL_R
  lda SCRL_R
  cmp #30
  bne _ren_row
  rts

_scroll_redraw:
  ; A = new SCRL_TILE.  M12c: re-render the varied rows 25-29 (pits make the
  ; sub-surface rows vary too): NT0 window cols TILE..TILE+31 + NT1 col 0 wrap.
  sta SCRL_TILE
  lda #0
  sta SCRL_R               ; i = 0..4  (row 25+i)
_rr_row:
  ldx SCRL_R
  lda RR_BLO,X
  clc
  adc SCRL_TILE
  sta SCRL_PTR             ; buffer row base + TILE
  lda RR_BHI,X
  adc #0
  sta SCRL_PTR+1
  lda RR_NTL,X
  sta SCRL_NTL             ; NT row lo for rows 25-29
  lda #$23
  sta PPUADDR
  lda SCRL_NTL
  sta PPUADDR              ; NT0 row 25+i
  ldy #0
  ldx #32
_rr_t:
  lda (SCRL_PTR),y
  sta PPUDATA
  iny
  dex
  bne _rr_t
  lda #$27
  sta PPUADDR
  lda SCRL_NTL
  sta PPUADDR              ; NT1 row 25+i
  lda (SCRL_PTR),y         ; Y == 32 -> col TILE+32 (the SCROLL_X=7 wrap)
  sta PPUDATA
  inc SCRL_R
  lda SCRL_R
  cmp #5
  bne _rr_row
  rts

_scroll_tick:
  lda PAD_EDGE
  and #BTN_START
  beq _sc_nostart
  lda #2                  ; START -> back to the overworld
  sta GAME_STATE
  jsr _ow_load
  rts
_sc_nostart:
_sc_move:
  lda PAD_STATE
  and #BTN_R
  beq _sc_left
  clc
  lda SCRL_PX
  adc #P_SPEED
  bcc _sc_rx
  inc SCRL_PX+1
_sc_rx:
  sta SCRL_PX
  lda SCRL_PX+1
  cmp #3
  bcc _sc_rmv             ; hi < 3 -> level X <= 767
  lda #$FF
  sta SCRL_PX
  lda #2
  sta SCRL_PX+1
_sc_rmv:
  lda #0
  sta P_FACE
  jmp _sc_cam
_sc_left:
  lda PAD_STATE
  and #BTN_L
  beq _sc_cam
  sec
  lda SCRL_PX
  sbc #P_SPEED
  sta SCRL_PX
  lda SCRL_PX+1
  sbc #0
  sta SCRL_PX+1
  lda SCRL_PX+1
  bpl _sc_lmv
  lda #0                 ; west clamp
  sta SCRL_PX
  sta SCRL_PX+1
_sc_lmv:
  lda #1
  sta P_FACE
_sc_cam:
  sec
  lda SCRL_PX
  sbc #120               ; keep Eve ~120 px from the left edge ...
  sta SCRL_CAM
  lda SCRL_PX+1
  sbc #0
  sta SCRL_CAM+1
  lda SCRL_CAM+1
  bpl _sc_cpos
  lda #0                 ; ... clamped west
  sta SCRL_CAM
  sta SCRL_CAM+1
  jmp _sc_ctile
_sc_cpos:
  cmp #2
  bcc _sc_ctile           ; hi 0-1 -> fine
  bne _sc_cclamp
  lda SCRL_CAM
  bne _sc_cclamp          ; hi == 2: lo must be 0 (cam <= 512)
  jmp _sc_ctile
_sc_cclamp:
  lda #0
  sta SCRL_CAM
  lda #2
  sta SCRL_CAM+1          ; ... clamped east (512)
_sc_ctile:
  lda SCRL_CAM+1          ; SCRL_TILE = SCRL_CAM >> 3
  asl A
  asl A
  asl A
  asl A
  asl A
  sta SCRL_R
  lda SCRL_CAM
  lsr A
  lsr A
  lsr A
  ora SCRL_R
  cmp SCRL_TILE
  beq _sc_fine            ; same 8 px column -> no redraw
  jsr _scroll_redraw      ; stores SCRL_TILE from A
_sc_fine:
  lda SCRL_CAM
  and #7
  sta SCROLL_X            ; sub-tile smoothness (the NMI applies it)
  lda #0
  sta SCROLL_Y
  sec
  lda SCRL_PX
  sbc SCRL_CAM
  sta P_X                 ; Eve's screen X = level X - camera
  ; --- M12c: hills + pits — terrain-follow, jump, pit fall/respawn ---
  lda SCRL_PX             ; PAT index = (SCRL_PX >> 3) & 15  (bits 3-6)
  lsr A
  lsr A
  lsr A
  and #%00001111
  tax
  lda HILL_PAT,X
  cmp #5
  beq _sc_gap             ; HILL_PAT 5 = pit: no ground under her column
  lda #27
  sec
  sbc HILL_PAT,X          ; ground surface row = 27 - hill height
  asl A
  asl A
  asl A                   ; * 8 = ground-top Y of her column
  sec
  sbc #24
  sta SCRL_SURF           ; target P_Y (her feet land on the ground top)
  lda P_GR                ; grounded?
  beq _sc_air
  lda SCRL_PX+1           ; M14 springboard: pad at level 224-231 only
  bne _sc_spno
  lda SCRL_PX
  sec
  sbc #224
  cmp #8
  bcs _sc_spno
  jmp _sc_bounce          ; over the pad -> big bounce
_sc_spno:
  lda PAD_STATE
  and #BTN_A              ; jump: A while grounded
  beq _sc_ground
  lda #$F8                ; VY = -8
  sta P_VY
  lda #0
  sta P_GR
  jmp _sc_air
_sc_ground:
  lda SCRL_SURF           ; grounded: follow the terrain (8 px steps)
  sta P_Y
  lda SCRL_PX             ; remember this safe spot (pit respawn point)
  sta SCRL_SAFE
  lda SCRL_PX+1
  sta SCRL_SAFE+1
  lda P_Y
  sta SCRL_SAFEY
  jmp _sc_commit
_sc_air:
  clc
  lda P_Y
  adc P_VY                ; move by velocity ...
  sta P_Y
  clc
  lda P_VY
  adc #1                  ; ... then gravity +1
  sta P_VY
  bpl _sc_land            ; falling / at apex -> check the ground
  jmp _sc_commit          ; still rising
_sc_land:
  lda P_Y
  cmp SCRL_SURF
  bcs _sc_lnd             ; P_Y >= ground line -> land (short branch)
  jmp _sc_commit          ; still above -> commit.  jmp not bcc: the M12d enemy
                          ; block now sits between here and _sc_commit (range).
_sc_lnd:
  lda SCRL_SURF           ; landed on the terrain
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  jmp _sc_commit
_sc_gap:
  ; over a pit: no ground — airborne, fall, no landing
  lda #0
  sta P_GR
  clc
  lda P_Y
  adc P_VY
  sta P_Y
  clc
  lda P_VY
  adc #1
  sta P_VY
  lda P_Y
  cmp #212                ; fell below the ground line -> respawn BEFORE the
  bcs _sc_resp            ; horizontal drift can carry her across a narrow pit
  jmp _sc_commit          ; still above the line: keep falling.  jmp not bcc —
                          ; _sc_commit moved past the M12d enemy block (range).
_sc_resp:
  lda SCRL_SAFE           ; respawn at the last safe spot
  sta SCRL_PX
  lda SCRL_SAFE+1
  sta SCRL_PX+1
  lda SCRL_SAFEY
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  jmp _sc_commit          ; respawn done -> commit.  The M12d enemy block below
                          ; is a subroutine now (entered via _sc_commit's jsr),
                          ; NOT fall-through code.
  ; ======== M12d: scroll-stage enemy + whip (B) + contact damage ========
  ; B tap (not DOWN) cracks the whip; WHIP_T drives the _ce_whip OAM draw.
  ; SUBROUTINE — _sc_commit jsrs here every frame (every physics path
  ; converges on _sc_commit), so enemy/whip/contact run grounded, airborne,
  ; or falling alike.  Entered via jsr, never fall-through (see _sc_gap).
_scroll_enemy:
  lda PAD_EDGE
  and #BTN_B
  beq _sce_wt
  lda PAD_STATE
  and #BTN_DOWN
  bne _sce_wt
  lda #16
  sta WHIP_T
  jsr SfxWhip
_sce_wt:
  lda WHIP_T
  beq _sce_pat
  dec WHIP_T
; --- M12e: patrol — E_LX += E_VX, bouncing inside flat cols [148,160] ---
_sce_pat:
  lda E_DEAD
  bne _sce_en             ; destroyed: hold still (hidden)
  lda E_LX
  clc
  adc E_VX
  sta E_LX
  cmp #148
  bcs _sce_ph
  lda #148                ; west edge: clamp + reverse
  sta E_LX
  lda E_VX
  eor #$FF
  clc
  adc #1
  sta E_VX
  jmp _sce_en
_sce_ph:
  cmp #161
  bcc _sce_en             ; 148..160: keep patrolling
  lda #160                ; east edge: clamp + reverse
  sta E_LX
  lda E_VX
  eor #$FF
  clc
  adc #1
  sta E_VX
; --- enemy: active only while on/near screen; level X -> screen X ---
_sce_en:
  lda E_DEAD
  beq _sce_ec1
  jmp _sce_hide           ; destroyed -> stay hidden
_sce_ec1:
  lda SCRL_CAM+1
  beq _sce_ec2
  jmp _sce_hide           ; camera >= 256: enemy long passed
_sce_ec2:
  lda SCRL_CAM
  cmp E_LX
  bcc _sce_on             ; camera < E_LX -> enemy still ahead/right
  jmp _sce_hide           ; passed it -> hidden
_sce_on:
  lda E_LX
  sec
  sbc SCRL_CAM
  sta E_X                 ; screen X = level X - camera
  lda #1
  sta E_ALIVE
  lda WHIP_T
  beq _sce_contact        ; whip idle -> contact check
  lda P_FACE
  bne _sce_wl
  lda E_X                 ; facing right: (E_X - P_X) < 44 -> kill
  sec
  sbc P_X
  cmp #44
  bcs _sce_wl2
  jmp _sce_kill
_sce_wl2:
  jmp _sce_contact
_sce_wl:
  lda P_X                 ; facing left: (P_X - E_X) < 44 -> kill
  sec
  sbc E_X
  cmp #44
  bcs _sce_wl3
  jmp _sce_kill
_sce_wl3:
  jmp _sce_contact
; --- contact damage: grounded + not invincible + overlapping -> HP-1 ---
_sce_contact:
  lda E_ALIVE
  beq _sce_done
  lda P_GR
  beq _sce_done           ; airborne (jumped over): no contact
  lda INVNC_T
  bne _sce_done           ; invincibility frames: no contact
  lda E_X
  sec
  sbc P_X
  bpl _sce_ca
  eor #$FF
  clc
  adc #1
_sce_ca:
  cmp #14
  bcs _sce_done           ; not touching
  dec EVE_HP
  jsr SfxHurt
  lda #60
  sta INVNC_T
  lda #12
  sta SHAKE_T
  lda EVE_HP
  bne _sce_done           ; still alive
  jmp _sce_gameover       ; HP 0 -> title
_sce_hide:
  lda #0
  sta E_ALIVE
_sce_done:
  rts                     ; return to _sc_commit (which commits the sprites)
_sce_kill:
  lda #0
  sta E_ALIVE
  lda #1
  sta E_DEAD
  inc SCORE_ONES          ; score odometer +1 (carry ones->tens->hundreds)
  lda SCORE_ONES
  cmp #10
  bne _sce_sc
  lda #0
  sta SCORE_ONES
  inc SCORE_TENS
  lda SCORE_TENS
  cmp #10
  bne _sce_sc
  lda #0
  sta SCORE_TENS
  inc SCORE_HUND
_sce_sc:
  jsr SfxHit
  jmp _sce_contact        ; enemy gone now; contact check will skip
_sce_gameover:
  lda #0
  sta E_ALIVE
  sta E_DEAD
  lda #$00
  sta PPUCTRL             ; NMI OFF before the long title blit
  sta PPUMASK
  sta SHAKE_T
  jsr draw_title
  jsr _restore_scroll
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M
  lda #%00011010
  sta PPUMASK
  lda #$F0                ; hide Eve (0-5) + crawler (6-9) + whip (10-12)
  sta $0200
  sta $0204
  sta $0208
  sta $020C
  sta $0210
  sta $0214
  sta $0218
  sta $021C
  sta $0220
  sta $0224
  sta $0228
  sta $022C
  sta $0230
  lda #0
  sta GAME_STATE
  rts

; --- M12f: heart collectible - a level-space heart at level X=220 (flat col 27)
; rendered through the arena's DROP_ heart path (tile 23, OAM slot 24).  Touch it
; while damaged to heal +1 (Zelda rule: a full-HP Eve leaves it on the ground). ---
HEART_LX = 220
HEART_Y  = 184
_scroll_collect:
  lda H_GOT
  beq _scol_show           ; not collected -> process
  jmp _scol_hide           ; collected -> hidden
_scol_show:
  lda SCRL_CAM+1
  beq _scol_c2
  jmp _scol_hide           ; camera >= 256: long past
_scol_c2:
  lda SCRL_CAM
  cmp #HEART_LX
  bcc _scol_on             ; camera < 220: heart ahead / on-screen
  jmp _scol_hide           ; camera >= 220: behind
_scol_on:
  lda #HEART_LX
  sec
  sbc SCRL_CAM
  sta DROP_X               ; screen X = level X - camera
  lda #HEART_Y
  sta DROP_Y
  lda #1
  sta DROP_ST              ; present -> _ce_hd draws it this frame
  lda EVE_HP
  cmp MAX_HP
  bcs _scol_done           ; full health: the heart stays for later
  lda P_X                  ; |(P_X+4) - DROP_X| < 16 ?
  clc
  adc #4
  sec
  sbc DROP_X
  bpl _scol_hx
  eor #$FF
  clc
  adc #1
_scol_hx:
  cmp #16
  bcs _scol_done
  lda P_Y                  ; |P_Y - DROP_Y| < 24 ?
  sec
  sbc DROP_Y
  bpl _scol_hy
  eor #$FF
  clc
  adc #1
_scol_hy:
  cmp #24
  bcs _scol_done
  inc EVE_HP               ; heal 1 (the cmp MAX_HP guard above caps it)
  inc H_GOT                ; collected
  lda #0
  sta DROP_ST              ; hide it
  jsr SfxLaser             ; bright pickup chime
_scol_done:
  rts
_scol_hide:
  lda #0
  sta DROP_ST
  rts
; ---- M13: coin trail — 3 run-through coins (+score), flat cols 10-12 before the pit ----
T_COIN    = 87
T_COIN_L0 = 82
T_COIN_L1 = 90
T_COIN_L2 = 98
_scroll_coins:
; coin 0 (level T_COIN_L0, OAM slot 36 $0290, bit #$01)
  lda COIN_GOT
  and #$01
  bne _scl_0hide
  lda SCRL_CAM+1
  bne _scl_0hide
  lda #T_COIN_L0
  sec
  sbc SCRL_CAM
  bcc _scl_0hide
  tax
  lda #196
  sta $0290
  lda #T_COIN
  sta $0291
  lda #$00
  sta $0292
  txa
  sta $0293
  lda P_X
  clc
  adc #4
  sec
  sbc $0293
  bpl _scl_0x
  eor #$FF
  clc
  adc #1
_scl_0x:
  cmp #12
  bcs _scl_0n
  lda P_Y
  sec
  sbc #196
  bpl _scl_0y
  eor #$FF
  clc
  adc #1
_scl_0y:
  cmp #16
  bcs _scl_0n
  lda COIN_GOT
  ora #$01
  sta COIN_GOT
  jsr _scl_pts
  lda #$F0
  sta $0290
  jmp _scl_0n
_scl_0hide:
  lda #$F0
  sta $0290
_scl_0n:
; coin 1 (level T_COIN_L1, OAM slot 37 $0294, bit #$02)
  lda COIN_GOT
  and #$02
  bne _scl_1hide
  lda SCRL_CAM+1
  bne _scl_1hide
  lda #T_COIN_L1
  sec
  sbc SCRL_CAM
  bcc _scl_1hide
  tax
  lda #196
  sta $0294
  lda #T_COIN
  sta $0295
  lda #$00
  sta $0296
  txa
  sta $0297
  lda P_X
  clc
  adc #4
  sec
  sbc $0297
  bpl _scl_1x
  eor #$FF
  clc
  adc #1
_scl_1x:
  cmp #12
  bcs _scl_1n
  lda P_Y
  sec
  sbc #196
  bpl _scl_1y
  eor #$FF
  clc
  adc #1
_scl_1y:
  cmp #16
  bcs _scl_1n
  lda COIN_GOT
  ora #$02
  sta COIN_GOT
  jsr _scl_pts
  lda #$F0
  sta $0294
  jmp _scl_1n
_scl_1hide:
  lda #$F0
  sta $0294
_scl_1n:
; coin 2 (level T_COIN_L2, OAM slot 38 $0298, bit #$04)
  lda COIN_GOT
  and #$04
  bne _scl_2hide
  lda SCRL_CAM+1
  bne _scl_2hide
  lda #T_COIN_L2
  sec
  sbc SCRL_CAM
  bcc _scl_2hide
  tax
  lda #196
  sta $0298
  lda #T_COIN
  sta $0299
  lda #$00
  sta $029A
  txa
  sta $029B
  lda P_X
  clc
  adc #4
  sec
  sbc $029B
  bpl _scl_2x
  eor #$FF
  clc
  adc #1
_scl_2x:
  cmp #12
  bcs _scl_2n
  lda P_Y
  sec
  sbc #196
  bpl _scl_2y
  eor #$FF
  clc
  adc #1
_scl_2y:
  cmp #16
  bcs _scl_2n
  lda COIN_GOT
  ora #$04
  sta COIN_GOT
  jsr _scl_pts
  lda #$F0
  sta $0298
  jmp _scl_2n
_scl_2hide:
  lda #$F0
  sta $0298
_scl_2n:
  rts
_scl_pts:
  inc SCORE_ONES
  lda SCORE_ONES
  cmp #10
  bne _scl_ptsn
  lda #0
  sta SCORE_ONES
  inc SCORE_TENS
  lda SCORE_TENS
  cmp #10
  bne _scl_ptsn
  lda #0
  sta SCORE_TENS
  inc SCORE_HUND
_scl_ptsn:
  jsr SfxLaser
  rts

; ---- M14: springboard bounce (jmp'd here from the grounded path) ----
_sc_bounce:
  lda #$F4                ; VY = -12 (big bounce; a normal jump is -8)
  sta P_VY
  lda #0
  sta P_GR
  jmp _sc_air
; ---- M14: bonus coin over the springboard (level 228, Y=136). Only the
; bounce (apex ~114) gets within 16 of it; a normal jump (apex ~156) can't.
_scroll_bonus:
  lda BONUS_GOT
  bne _sb_hide
  lda SCRL_CAM+1
  bne _sb_hide
  lda #228
  sec
  sbc SCRL_CAM
  bcc _sb_hide
  tax
  lda #136
  sta $029C               ; OAM slot 39 Y
  lda #T_COIN
  sta $029D               ; tile 87 (reuse the coin)
  lda #$00
  sta $029E               ; attr
  txa
  sta $029F               ; X
  lda P_X
  clc
  adc #4
  sec
  sbc $029F
  bpl _sbx
  eor #$FF
  clc
  adc #1
_sbx:
  cmp #12
  bcs _sb_done
  lda P_Y
  sec
  sbc #136
  bpl _sby
  eor #$FF
  clc
  adc #1
_sby:
  cmp #16
  bcs _sb_done
  lda #1
  sta BONUS_GOT
  jsr _scl_pts
  lda #$F0
  sta $029C
  rts
_sb_hide:
  lda #$F0
  sta $029C
_sb_done:
  rts
; --- M16: end-of-trail treasure/goal at level 250 (the trail's end). A gem
; (tile 86, T_CRY crystal) pays +5 when Eve touches it. Touch-to-collect ONLY
; -- no stage transition (M15's overworld-exit path is what froze FCEUX). ---
TREA_LX = 250
TREA_Y  = 184
_scroll_treasure:
  lda TRG_GOT
  bne _st_hide
  lda SCRL_CAM+1
  bne _st_hide              ; camera >= 256: treasure long passed
  lda #TREA_LX
  sec
  sbc SCRL_CAM
  bcc _st_hide              ; behind the camera -> hide
  tax
  lda #TREA_Y
  sta $02A0                 ; OAM slot 40 Y
  lda #86                   ; tile 86 (T_CRY crystal)
  sta $02A1
  lda #$00
  sta $02A2
  txa
  sta $02A3
  lda P_X
  clc
  adc #4
  sec
  sbc $02A3            ; A = (P_X+4) - screenX; carry = (P_X+4 >= screenX)
  bcc _stx_neg         ; borrow: Eve is LEFT of the gem
  cmp #12              ; Eve right/equal: distance = A
  bcs _st_done         ; A >= 12 -> too far
  jmp _stx_near        ; A < 12 -> X close
_stx_neg:
  cmp #245             ; Eve left: true distance = 256-A; < 12 only when A >= 245
  bcs _stx_near        ; A >= 245 -> distance <= 11 -> X close
  jmp _st_done         ; else too far — fixes the 8-bit-wrap left-edge exploit
_stx_near:
  lda P_Y
  sec
  sbc #TREA_Y
  bpl _sty
  eor #$FF
  clc
  adc #1
_sty:
  cmp #16
  bcs _st_done
  lda #1                    ; collected: latch + pay +5
  sta TRG_GOT
  jsr _scl_pts
  jsr _scl_pts
  jsr _scl_pts
  jsr _scl_pts
  jsr _scl_pts
  jsr SfxLaser
  lda #2                    ; M17: stage clear — back to the overworld
  sta GAME_STATE            ; (same exit path the START button uses)
  jsr _ow_load
  rts
_st_done:
  rts
_st_hide:
  lda #$F0
  sta $02A0
  rts

_sc_commit:
  jsr _scroll_enemy       ; M12d: enemy/whip/contact every frame; may set
                          ; GAME_STATE=0 on game over
  lda GAME_STATE
  cmp #5
  bne _sc_nc              ; game over -> TITLE: skip the sprite commit
  jsr _scroll_collect     ; M12f: heart collectible (arms DROP_ for _ce_hd)
  jsr _scroll_coins       ; M13: coin trail (run-through, +score)
  jsr _scroll_bonus       ; M14: bonus coin above the springboard
  jsr _scroll_treasure    ; M16: end-of-trail treasure (+5); M17 clears the stage
  lda GAME_STATE
  cmp #5
  bne _sc_nc              ; M17: stage cleared -> skip the sprite commit
  jsr _commit_eve
_sc_nc:
  rts

_ow_tick:
  lda PAD_EDGE
  and #BTN_START
  beq _ow_nomap
  jsr _open_map           ; M11: START = world map
  rts
_ow_nomap:
  lda PAD_EDGE
  and #BTN_SELECT
  beq _ow_nosave
  jsr _save_game        ; M9: SELECT = save run stats to the chosen slot
_ow_nosave:
  lda PAD_EDGE          ; M12: UP = enter the scroll stage (training run).
  and #BTN_UP           ; (DOWN would collide with the bomb test's DOWN+B-hub
  beq _ow_nomove        ;  check; UP is unused on the overworld + untested.)
  jsr _scroll_init
  rts
_ow_nomove:
  jsr _ow_saveflash     ; M9: "SAVE" flash countdown/erase
  jsr _ow_move
  jsr _ow_trans
  jsr _commit_eve       ; Eve + hearts; crawler/whip/beam hidden via GAME_STATE=2
  rts

_ow_move:
  lda PAD_STATE
  and #BTN_R
  beq _owm_left
  lda #0
  sta P_FACE        ; M6: facing follows direction (the arena does this in _combat_tick)
  clc
  lda P_X
  adc #P_SPEED          ; no right clamp — the east edge transitions instead
  sta P_X
  jmp _owm_vert
_owm_left:
  lda PAD_STATE
  and #BTN_L
  beq _owm_vert
  lda #1
  sta P_FACE
  sec
  lda P_X
  sbc #P_SPEED
  bcs _owm_lx
  lda #0                ; west clamp (screen 0 has no further left)
_owm_lx:
  sta P_X
_owm_vert:
  lda P_GR              ; jump: A while grounded — same physics as the arena
  beq _owm_grav
  lda PAD_STATE
  and #BTN_A
  beq _owm_grav
  lda #$F8              ; VY = -8
  sta P_VY
  lda #0
  sta P_GR
_owm_grav:
  lda P_GR
  bne _owm_done
  clc
  lda P_Y
  adc P_VY              ; move by velocity ...
  sta P_Y
  clc
  lda P_VY
  adc #1                ; ... then gravity +1
  sta P_VY
  sec
  lda P_Y
  sbc #GROUND_Y
  bcc _owm_done         ; still above ground
  lda #GROUND_Y         ; landed
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
_owm_done:
  rts

_ow_trans:
  lda PAD_STATE
  and #BTN_R
  beq _owt_west
  lda OW_SCR
  cmp #5
  bne _owt_east
  lda P_X               ; screen 5: the gate (x240) IS the way east
  cmp #232
  bcs _owt_gate
  jmp _owt_done
_owt_east:
  lda P_X
  cmp #244
  bcs _owt_east_go      ; M10: inverted — a SHAKE_T insert pushed the old
  jmp _owt_done         ; `bcc _owt_done` past +127; short branch over an
_owt_east_go:           ; absolute jmp (the standing branch-range rule)
  inc OW_SCR            ; east: next screen
  lda OW_SCR
  cmp #6
  bne _owt_e6
  lda #0                ; defensive wrap (the gate blocks screen 5 anyway)
  sta OW_SCR
_owt_e6:
  lda #0
  sta P_X               ; enter the next screen from the left edge
  jmp _ow_load
_owt_west:
  lda PAD_STATE
  and #BTN_L
  beq _owt_done
  lda P_X
  bne _owt_done         ; still mid-screen (the west clamp holds at 0)
  lda OW_SCR
  beq _owt_done         ; screen 0: nothing further west
  dec OW_SCR
  lda #240
  sta P_X               ; enter the previous screen from the right edge
  jmp _ow_load
_owt_gate:
  ; --- the gate opens: fresh arena, screen swap with rendering OFF ---
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  jsr draw_play         ; arena scenery (no gate)
  jsr _restore_scroll   ; rule 9
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #120
  sta P_X
  lda #GROUND_Y
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  lda #0
  sta P_FACE
  lda #0
  sta WHIP_T
  sta LASER_T
  sta BOMB_ST
  sta ORB_ST
  sta MADNESS_T
  sta DROP_ST           ; M7a: fresh arena — no leftover heart drop
  lda #200
  sta E_X               ; crawler respawns on the right ...
  lda #255
  sta E_VX              ; ... patrolling left first (255 = -1)
  lda #1
  sta E_ALIVE
  lda MAX_HP
  sta EVE_HP            ; M7b: fresh arena = full (max HP grows with level)
  lda #0
  sta INVNC_T
  sta E_DEFEATS         ; kill counter restarts
  sta RESPAWN_T
  sta ANIM_T
  sta SHAKE_T           ; M10 polish: fresh arena — no residual shake
  lda #1
  sta GAME_STATE
  rts
_owt_done:
  rts

; ---- PLAY state: Eve runs / jumps on flat ground ----
_play_tick:
  lda PAD_EDGE        ; M6: START -> back to the overworld hub
  and #BTN_START
  beq _pt_nostart
  lda #$00
  sta WHIP_T          ; no frozen whip/beam/bomb/orb on the hub
  sta LASER_T
  sta BOMB_ST
  sta ORB_ST
  sta MADNESS_T
  sta DROP_ST           ; M7a: the hub never carries a heart drop
  sta SHAKE_T           ; M10 polish: no shake carried to the safe hub
  lda BOSS_ST           ; M8: leaving a live fight resets it (2 = down stays)
  cmp #1
  bne _pt_keepboss
  lda #0
  sta BOSS_ST
  jsr _boss_hide
_pt_keepboss:
  lda #2
  sta GAME_STATE
  jsr _ow_load
_pt_nostart:
  jsr _combat_tick  ; M3: facing / whip / enemy patrol / hit
  lda PAD_STATE
  and #BTN_R
  beq _pt_left
  clc
  lda P_X
  adc #P_SPEED
  cmp #240
  bcc _pt_rx
  lda #240
_pt_rx:
  sta P_X
  jmp _pt_vert
_pt_left:
  lda PAD_STATE
  and #BTN_L
  beq _pt_vert
  sec
  lda P_X
  sbc #P_SPEED
  bcs _pt_lx
  lda #0
_pt_lx:
  sta P_X
_pt_vert:
  lda P_GR              ; jump: A while grounded
  beq _pt_grav
  lda PAD_STATE
  and #BTN_A
  beq _pt_grav
  lda #$F8              ; VY = -8
  sta P_VY
  lda #0
  sta P_GR
_pt_grav:
  lda P_GR
  bne _pt_commit
  clc
  lda P_Y
  adc P_VY              ; move by velocity ...
  sta P_Y
  clc
  lda P_VY
  adc #1                ; ... then gravity +1 (apex 36px)
  sta P_VY
  sec
  lda P_Y
  sbc #GROUND_Y
  bcc _pt_commit        ; still above ground
  lda #GROUND_Y         ; landed
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
_pt_commit:
  jsr _commit_eve
  rts

; ---- M5: choose Eve's sprite tiles into SPR_* ----
; idle (ANIM_T==0) -> front-facing tiles 2-7. Moving -> side-view:
; P_FACE picks right (T_SW_R) / left (T_SW_L) base; ANIM_T bit3 picks
; stride (legsA +4/+5) vs passing (legsB +6/+7).
_sel_eve:
  ; M5: advance the walk-cycle timer while a direction is held; reset when idle.
  ; This lives HERE (not in _play_tick) because grounded Eve branches straight
  ; to _pt_commit, skipping any walk code placed before it — _sel_eve always runs.
  lda PAD_STATE
  and #BTN_R
  bne _sev_mv
  lda PAD_STATE
  and #BTN_L
  beq _sev_reset
_sev_mv:
  inc ANIM_T
  jmp _sev_pick
_sev_reset:
  lda #0
  sta ANIM_T
_sev_pick:
  lda ANIM_T
  beq _sev_idle
  lda P_FACE
  bne _sev_left
  lda #T_SW_R+0
  sta SPR_H0
  lda #T_SW_R+1
  sta SPR_H1
  lda #T_SW_R+2
  sta SPR_T0
  lda #T_SW_R+3
  sta SPR_T1
  lda ANIM_T
  and #8
  bne _sev_rB
  lda #T_SW_R+4
  sta SPR_L0
  lda #T_SW_R+5
  sta SPR_L1
  rts
_sev_rB:
  lda #T_SW_R+6
  sta SPR_L0
  lda #T_SW_R+7
  sta SPR_L1
  rts
_sev_left:
  lda #T_SW_L+0
  sta SPR_H0
  lda #T_SW_L+1
  sta SPR_H1
  lda #T_SW_L+2
  sta SPR_T0
  lda #T_SW_L+3
  sta SPR_T1
  lda ANIM_T
  and #8
  bne _sev_lB
  lda #T_SW_L+4
  sta SPR_L0
  lda #T_SW_L+5
  sta SPR_L1
  rts
_sev_lB:
  lda #T_SW_L+6
  sta SPR_L0
  lda #T_SW_L+7
  sta SPR_L1
  rts
_sev_idle:
  lda #2
  sta SPR_H0
  lda #3
  sta SPR_H1
  lda #4
  sta SPR_T0
  lda #5
  sta SPR_T1
  lda #6
  sta SPR_L0
  lda #7
  sta SPR_L1
  rts

; ---- write Eve's 6 OAM slots (shadow $0200+) from P_X/P_Y ----
; slots: head L/R, torso L/R, legs L/R — tile numbers come from SPR_* (M5 _sel_eve)
_commit_eve:
  jsr _sel_eve
  lda P_Y
  sta $0200
  lda SPR_H0
  sta $0201
  lda #$00
  sta $0202
  lda P_X
  sta $0203
  lda P_Y
  sta $0204
  lda SPR_H1
  sta $0205
  lda #$00
  sta $0206
  lda P_X
  clc
  adc #8
  sta $0207
  lda P_Y
  clc
  adc #8
  sta $0208
  lda SPR_T0
  sta $0209
  lda #$03          ; M6+: torso attr 3 -> pal3 (purple/white NCZ/blue)
  sta $020A
  lda P_X
  sta $020B
  lda P_Y
  clc
  adc #8
  sta $020C
  lda SPR_T1
  sta $020D
  lda #$03          ; M6+: torso attr 3 -> pal3
  sta $020E
  lda P_X
  clc
  adc #8
  sta $020F
  lda P_Y
  clc
  adc #16
  sta $0210
  lda SPR_L0
  sta $0211
  lda #$02          ; M6+: legs attr 2 -> pal2 (red/lace/green)
  sta $0212
  lda P_X
  sta $0213
  lda P_Y
  clc
  adc #16
  sta $0214
  lda SPR_L1
  sta $0215
  lda #$02          ; M6+: legs attr 2 -> pal2
  sta $0216
  lda P_X
  clc
  adc #8
  sta $0217
  ; ---- M3+ heart HUD: slots 13-15 ($0234-$023F), PLAY only, pal0 red ----
  lda GAME_STATE
  cmp #2
  beq _ce_hshow          ; M6: the overworld hub shows hearts too
  cmp #1
  beq _ce_hshow          ; arena: show
  cmp #5
  beq _ce_hshow          ; M12d: scroll stage shows hearts (enemy contact hurts)
  jmp _ce_hhide          ; TITLE / game-over -> hide the hearts (inverted
                         ; test: _ce_hhide is out of branch range now that
                         ; the score HUD block sits between here and it)
_ce_hshow:
  lda EVE_HP             ; heart 0 (left, slot 13): full if HP>=1
  cmp #1
  bcs _ce_h0f
  lda #24
  jmp _ce_h0s
_ce_h0f:
  lda #23
_ce_h0s:
  sta $0235             ; tile
  lda #$00
  sta $0236             ; attr 0 (pal0 = red)
  lda #16
  sta $0234             ; Y
  lda #16
  sta $0237             ; X
  lda EVE_HP             ; heart 1 (mid, slot 14): full if HP>=2
  cmp #2
  bcs _ce_h1f
  lda #24
  jmp _ce_h1s
_ce_h1f:
  lda #23
_ce_h1s:
  sta $0239
  lda #$00
  sta $023A
  lda #16
  sta $0238
  lda #24
  sta $023B
  lda EVE_HP             ; heart 2 (right, slot 15): full if HP>=3
  cmp #3
  bcs _ce_h2f
  lda #24
  jmp _ce_h2s
_ce_h2f:
  lda #23
_ce_h2s:
  sta $023D
  lda #$00
  sta $023E
  lda #16
  sta $023C
  lda #32
  sta $023F             ; X
  ; ---- M7b: heart 3 (slot 25, X=40) + heart 4 (slot 26, X=48) — shown only
  ; when MAX_HP covers them (level 2 @ 10 kills -> 4, level 3 @ 25 -> 5) ----
  lda MAX_HP
  cmp #4
  bcc _ce_h3hide
  lda EVE_HP             ; heart 3: full if HP>=4
  cmp #4
  bcs _ce_h3f
  lda #24
  jmp _ce_h3s
_ce_h3f:
  lda #23
_ce_h3s:
  sta $0265             ; tile
  lda #$00
  sta $0266             ; attr 0 (pal0 = red)
  lda #16
  sta $0264             ; Y
  lda #40
  sta $0267             ; X
  jmp _ce_h4
_ce_h3hide:
  lda #$F0
  sta $0264             ; Y off-screen — hide
_ce_h4:
  lda MAX_HP
  cmp #5
  bcc _ce_h4hide
  lda EVE_HP             ; heart 4: full if HP>=5
  cmp #5
  bcs _ce_h4f
  lda #24
  jmp _ce_h4s
_ce_h4f:
  lda #23
_ce_h4s:
  sta $0269             ; tile
  lda #$00
  sta $026A             ; attr 0
  lda #16
  sta $0268             ; Y
  lda #48
  sta $026B             ; X
  jmp _ce_score
_ce_h4hide:
  lda #$F0
  sta $0268             ; Y off-screen — hide
_ce_score:
  ; ---- M6+ score HUD: slots 21-23 ($0254-$025F), top-right, pal0 white ----
  ; layout (Y, tile, attr, X).  Ones slot 23 @ X=232 always shows; tens slot
  ; 22 @ X=224 blank while score < 10; hundreds slot 21 @ X=216 blank while
  ; score < 100 (leading-zero blanking, same rule as the platformer odometer).
  lda SCORE_ONES
  clc
  adc #T_DIG0
  sta $025D           ; tile
  lda #$00
  sta $025E           ; attr 0 = pal0 (white)
  lda #16
  sta $025C           ; Y
  lda #232
  sta $025F           ; X
  lda SCORE_HUND      ; tens: show when score >= 10
  bne _ce_s2_show
  lda SCORE_TENS
  beq _ce_s2_hide
_ce_s2_show:
  lda SCORE_TENS
  clc
  adc #T_DIG0
  sta $0259           ; tile
  lda #$00
  sta $025A           ; attr 0 = pal0 (white)
  lda #16
  sta $0258           ; Y
  lda #224
  sta $025B           ; X
  jmp _ce_s3
_ce_s2_hide:
  lda #$F0
  sta $0258           ; Y off-screen — hide (tile/attr/X keep old values)
_ce_s3:
  lda SCORE_HUND      ; hundreds: show when score >= 100
  beq _ce_s3_hide
  lda SCORE_HUND
  clc
  adc #T_DIG0
  sta $0255           ; tile
  lda #$00
  sta $0256           ; attr 0 = pal0 (white)
  lda #16
  sta $0254           ; Y
  lda #216
  sta $0257           ; X
  jmp _ce_hd
_ce_s3_hide:
  lda #$F0
  sta $0254           ; Y off-screen — hide
  jmp _ce_hd
_ce_hhide:
  lda #$F0              ; off-screen: hide all three
  sta $0234
  sta $0238
  sta $023C
  sta $0264             ; M7b: hide hearts 4-5 too
  sta $0268
  sta $0254             ; M6+: hide the score digits too
  sta $0258
  sta $025C
; --- M7a: heart drop, OAM slot 24 ($0260-$0263), tile 23 pal0 red ---
_ce_hd:
  lda DROP_ST
  beq _ce_hdhide
  lda DROP_Y
  sta $0260           ; Y
  lda #23
  sta $0261           ; tile = full heart
  lda #$00
  sta $0262           ; attr 0 = pal0 (red)
  lda DROP_X
  sta $0263           ; X
  jmp _ce_boss        ; M8: route through the boss commit (was skipping it)
_ce_hdhide:
  lda #$F0
  sta $0260           ; Y off-screen — hide
; ---- M8: boss OAM — slots 27-35 ($026C-$028F), 3x3 = tiles 66-74, pal1 ----
_ce_boss:
  lda BOSS_ST
  cmp #1
  beq _ceb_chk       ; active -> blink check (near target; _ceb_hide sits
  jmp _ceb_hide      ; past +127 below the 9-slot commit — inverted test)
_ceb_chk:
  lda BOSS_HIT_T      ; flash: blink off on odd frames
  beq _ceb_show
  lda FRAME
  and #1
  beq _ceb_show
  jmp _ceb_hide
_ceb_show:
  lda BOSS_Y          ; row 0 (slots 27-29)
  sta $026C
  sta $0270
  sta $0274
  lda BOSS_Y
  clc
  adc #8              ; row 1 (slots 30-32)
  sta $0278
  sta $027C
  sta $0280
  lda BOSS_Y
  clc
  adc #16             ; row 2 (slots 33-35)
  sta $0284
  sta $0288
  sta $028C
  lda BOSS_X          ; col 0 (slots 27, 30, 33)
  sta $026F
  sta $027B
  sta $0287
  clc
  adc #8              ; col 1 (slots 28, 31, 34)
  sta $0273
  sta $027F
  sta $028B
  clc
  adc #8              ; col 2 (slots 29, 32, 35)
  sta $0277
  sta $0283
  sta $028F
  lda #T_BOSS         ; tiles 66-74, row-major
  sta $026D
  lda #T_BOSS+1
  sta $0271
  lda #T_BOSS+2
  sta $0275
  lda #T_BOSS+3
  sta $0279
  lda #T_BOSS+4
  sta $027D
  lda #T_BOSS+5
  sta $0281
  lda #T_BOSS+6
  sta $0285
  lda #T_BOSS+7
  sta $0289
  lda #T_BOSS+8
  sta $028D
  lda #$01            ; attr 1 = pal1 (blue horns / purple / green eyes)
  sta $026E
  sta $0272
  sta $0276
  sta $027A
  sta $027E
  sta $0282
  sta $0286
  sta $028A
  sta $028E
  jmp _ce_enemy
_ceb_hide:
  jsr _boss_hide
  ; fall through to the enemy commit
_ce_enemy:
  ; ---- M3 enemy OAM: slots 6-9 ($0218-$0227), 2x2 tiles 19-22, pal1 ----
  lda GAME_STATE
  cmp #2
  beq _ce_ehide          ; M6: the overworld hub has no crawler
  lda E_ALIVE
  beq _ce_ehide
  lda #200            ; top row Y (feet land level with Eve's)
  sta $0218
  lda #19
  sta $0219
  lda #$01
  sta $021A
  lda E_X
  sta $021B
  lda #200
  sta $021C
  lda #20
  sta $021D
  lda #$01
  sta $021E
  lda E_X
  clc
  adc #8
  sta $021F
  lda #208            ; bottom row Y
  sta $0220
  lda #21
  sta $0221
  lda #$01
  sta $0222
  lda E_X
  sta $0223
  lda #208
  sta $0224
  lda #22
  sta $0225
  lda #$01
  sta $0226
  lda E_X
  clc
  adc #8
  sta $0227
  jmp _ce_madsec   ; M6: enemy path falls through the madness+bomb+laser commits
_ce_ehide:
  lda #$F0            ; Y=240 -> off the bottom of the screen
  sta $0218
  sta $021C
  sta $0220
  sta $0224
  ; ---- M6 ability #3 OAM: orb slot 20 ($0250-$0253) tile 51 + aura slot 19
  ;      ($024C-$024F) tiles 49/50, both pal1 (attr 1) ----
_ce_madsec:
  lda ORB_ST
  bne _ce_og
  lda #$F0
  sta $0250
  jmp _ce_ag
_ce_og:
  lda ORB_Y
  sta $0250
  lda ORB_X
  sta $0253
  lda #51
  sta $0251
  lda #1
  sta $0252
_ce_ag:
  lda MADNESS_T
  beq _ce_ahide
  lda P_Y
  sec
  sbc #8
  sta $024C           ; aura floats above Eve's head
  lda P_X
  clc
  adc #4
  sta $024F
  lda MADNESS_T
  and #1
  bne _ce_ag2
  lda #49
  jmp _ce_atile
_ce_ag2:
  lda #50
_ce_atile:
  sta $024D
  lda #1
  sta $024E
  jmp _ce_bombsec
_ce_ahide:
  lda #$F0
  sta $024C
  jmp _ce_bombsec
  ; ---- M6 bomb OAM: slot 18 ($0248-$024B), tiles 46-48, pal1 (attr 1) ----
_ce_bombsec:
  lda BOMB_ST
  bne _ce_bgo
  lda #$F0
  sta $0248
  jmp _ce_laser
_ce_bgo:
  lda BOMB_Y
  sta $0248
  lda BOMB_X
  sta $024B
  lda BOMB_ST
  cmp #2
  bne _ce_bfly
  lda BH_T            ; vortex: pulse tiles 47/48 every 4 frames
  lsr A
  lsr A
  and #1
  bne _ce_bv2
  lda #47
  jmp _ce_btile
_ce_bv2:
  lda #48
_ce_btile:
  sta $0249
  lda #1              ; attr 1 -> sprite palette 1 (blue/purple)
  sta $024A
  jmp _ce_laser
_ce_bfly:
  lda #46             ; in-flight sphere
  sta $0249
  lda #1
  sta $024A
  jmp _ce_laser
  ; ---- M6 laser OAM: slots 16-17 ($0240-$024F), tile 43, pal0 (attr 0) ----
_ce_laser:
  lda LASER_T
  bne _ce_lgo
  lda #$F0             ; Y=240 -> off the bottom (hidden)
  sta $0240
  sta $0244
  jmp _ce_whip
_ce_lgo:
  lda P_Y
  sta $0240            ; slot 16 Y (beam at eye height)
  sta $0244            ; slot 17 Y
  lda LASER_X
  sta $0243            ; slot 16 X
  clc
  adc #8
  sta $0247            ; slot 17 X (beam is 16 px long)
  lda #43              ; tile 43 = laser segment
  sta $0241
  sta $0245
  lda #0               ; attr 0 -> sprite palette 0 (red/white)
  sta $0242
  sta $0246
  jmp _ce_whip
  ; ---- M3 whip OAM: slots 10-12 ($0228-$0233), tiles 16-18, pal0 ----
_ce_whip:
  lda WHIP_T
  bne _ce_wgo
  jmp _ce_whide
_ce_wgo:
  lda P_Y
  clc
  adc #8
  tax                 ; X = whip row (Eve's waist)
  lda P_FACE
  bne _ce_wleft
  lda #$00            ; facing right: attr $00 (no flip)
  sta $022A
  sta $022E
  sta $0232
  lda #16
  sta $0229
  lda #17
  sta $022D
  lda #18
  sta $0231
  lda P_X
  clc
  adc #8
  sta $022B
  lda P_X
  clc
  adc #16
  sta $022F
  lda P_X
  clc
  adc #24
  sta $0233
  txa
  sta $0228
  sta $022C
  sta $0230
  rts
_ce_wleft:
  lda #$40            ; facing left: attr $40 = horizontal flip (bit6)
  sta $022A
  sta $022E
  sta $0232
  lda #16
  sta $0229
  lda #17
  sta $022D
  lda #18
  sta $0231
  lda P_X
  sec
  sbc #8
  sta $022B
  lda P_X
  sec
  sbc #16
  sta $022F
  lda P_X
  sec
  sbc #24
  sta $0233
  txa
  sta $0228
  sta $022C
  sta $0230
  rts
_ce_whide:
  lda #$F0
  sta $0228
  sta $022C
  sta $0230
  rts

; ---- M3 combat tick: facing / whip trigger+timer / enemy patrol / hit ----
; ---- M4: APU sfx (pulse 0, recipes ported from platform/runner — proven) ----
; nesemu ignores APU writes (no audio model); FCEUX / real hardware plays these.
SfxWhip:                   ; bright crack ~990 Hz when the whip is cracked
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$70
  sta $4002
  lda #$10
  sta $4003
  rts

SfxHit:                    ; mid thud ~330 Hz when a crawler is defeated
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$52
  sta $4002
  lda #$11
  sta $4003
  rts

SfxHurt:                   ; low thump ~120 Hz when Eve takes a hit
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A3
  sta $4002
  lda #$23
  sta $4003
  rts

SfxLaser:                  ; M6: bright zap — the eye laser fires
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$2F
  sta $4002
  lda #$11
  sta $4003
  rts

SfxBomb:                   ; M6: dark whoosh — the black-hole bomb is thrown
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$C0
  sta $4002
  lda #$21
  sta $4003
  rts

; ---- M10: music (square2 $4004-$4007) — GAME_STATE-driven, two songs ----
; One routine in MAIN picks the song from GAME_STATE: state 1 (arena) plays the
; combat theme MUS_ARENA, states 0/2 (title/overworld) play MUS_DATA, state 3
; (win) stops.  MELODY_PTR/LEN point at the current song's note table; on a song
; change the pointer is reloaded and playback restarts at note 0 — so title ->
; overworld flows seamlessly (song 0 continues) and arena -> overworld swaps
; songs.  Notes are legato (length index 31 = sustain + constant volume);
; MUSIC_T (frames) advances to the next note.  nesemu has no APU (logic via ZP);
; FCEUX hears it.
_mus_tick:
  lda GAME_STATE
  cmp #3
  bne _mus_song_sel          ; not win -> pick the song
  jmp _mus_off               ; win (3) -> stop (abs jmp: no range limit)
_mus_song_sel:               ; A still holds GAME_STATE
  ldx #0                     ; default song 0 = title/overworld theme
  cmp #1
  bne _mus_have_song
  ; arena (state 1): song 2 (boss) while the boss is active, else song 1
  lda BOSS_ST
  cmp #1
  bne _mus_arena
  ldx #2                     ; boss active -> song 2 = boss theme
  jmp _mus_have_song
_mus_arena:
  ldx #1                     ; arena waves -> song 1 = combat theme
_mus_have_song:
  cpx MUSIC_MODE
  beq _mus_continue          ; same song as last frame -> keep playing
  ; --- song changed: reload the note-table pointer + length, restart at 0 ---
  stx MUSIC_MODE
  cpx #2
  bne _mus_not_boss
  lda #<MUS_BOSS
  sta MELODY_PTR
  lda #>MUS_BOSS
  sta MELODY_PTR+1
  lda #MUS_BLEN
  sta MELODY_LEN
  jmp _mus_start
_mus_not_boss:
  cpx #1
  bne _mus_song0
  lda #<MUS_ARENA
  sta MELODY_PTR
  lda #>MUS_ARENA
  sta MELODY_PTR+1
  lda #MUS_ALEN
  sta MELODY_LEN
  jmp _mus_start
_mus_song0:
  lda #<MUS_DATA
  sta MELODY_PTR
  lda #>MUS_DATA
  sta MELODY_PTR+1
  lda #MUS_LEN
  sta MELODY_LEN
_mus_start:
  lda #0
  sta MUSIC_NOTE
  lda #1
  sta MUSIC_ON
  jsr _mus_play_note
  rts
_mus_continue:
  lda MUSIC_ON
  beq _mus_start             ; same song but stopped (e.g. boot) -> start it
  lda MUSIC_T                ; playing -> tick the note timer
  beq _mus_next
  sec
  sbc #1
  sta MUSIC_T
  rts
_mus_next:
  inc MUSIC_NOTE
  lda MUSIC_NOTE
  cmp MELODY_LEN             ; wrap at the CURRENT song's length
  bne _mus_load
  lda #0
  sta MUSIC_NOTE
_mus_load:
  jsr _mus_play_note
  rts
_mus_off:
  lda MUSIC_ON
  beq _mus_off_done          ; already silent
  lda #$10
  sta $4004                  ; constant volume 0 -> square2 silent
  lda #0
  sta MUSIC_ON
_mus_off_done:
  rts

_mus_play_note:              ; MUSIC_NOTE -> write (MELODY_PTR)[note] to square2
  lda MUSIC_NOTE
  asl A                      ; note*2
  clc
  adc MUSIC_NOTE             ; note*3
  tay                        ; indirect-indexed uses Y (Y is free across jsr)
  lda (MELODY_PTR),y
  sta $4006                  ; freq lo
  iny
  lda (MELODY_PTR),y
  ora #$F8                   ; length index 31 (sustain) | freq hi
  sta $4007
  iny
  lda (MELODY_PTR),y
  sta MUSIC_T                ; note duration (frames)
  lda #$9F
  sta $4004                  ; 12.5% duty, constant volume 15
  lda #$08
  sta $4005                  ; sweep quirk (same as the sfx recipe)
  rts

; ============================================================================
; M8: BOSS — a 24x24 demon crawler appears after 30 kills in an arena visit
; (once per run: BOSS_ST 2 = down, stays down).  8 HP, phase 2 (speed 2) at
; <= 4. Whip / laser / vortex / madness each deal 1 damage with a 30f flash
; cooldown. Contact hurts unless madness is active. Death -> STAGE CLEAR
; screen (state 3). HP bar: 8 white segments, NT row 1 cols 12-19 (both NTs).
; ============================================================================
_boss_tick:
  lda BOSS_ST
  beq _bt_trigger        ; 0: dormant — trigger check right below
  cmp #1
  beq _bt_fight          ; 1: active — the fight logic sits below
  rts                    ; 2: down — nothing to do
_bt_trigger:
  lda E_DEFEATS
  cmp #30               ; 30 kills — after both level-ups (10/25): the run's climax
  bcs _bt_spawn
  rts
_bt_spawn:
  lda #1
  sta BOSS_ST
  lda #8
  sta BOSS_HP
  lda #200
  sta BOSS_X
  lda #193               ; feet (grid row 21) land on the ground line 215
  sta BOSS_Y
  lda #255               ; -1: enters from the right, moving left
  sta BOSS_DIR
  lda #0
  sta BOSS_HIT_T         ; vulnerable from the first frame
  lda #0
  sta E_ALIVE            ; the crawler vanishes ...
  sta RESPAWN_T          ; ... and stays gone (RESPAWN_T 0 = nothing pending)
  jsr _boss_bar          ; HP bar: 8 white segments, both nametables
  rts
_bt_fight:
  ; ---- fight: flash timer ----
  lda BOSS_HIT_T
  beq _bt_mv
  dec BOSS_HIT_T
_bt_mv:
  ; speed: phase 2 (HP <= 4) moves 2, else 1
  lda BOSS_HP
  cmp #5
  bcs _bt_s1
  lda #2
  jmp _bt_sp
_bt_s1:
  lda #1
_bt_sp:
  sta TMP
  lda BOSS_DIR
  bpl _bt_add
  sec
  lda BOSS_X
  sbc TMP
  jmp _bt_bst
_bt_add:
  clc
  lda BOSS_X
  adc TMP
_bt_bst:
  sta BOSS_X
  cmp #24
  bcs _bt_hi
  lda #24
  sta BOSS_X
  lda #0                 ; flip direction: 0 - DIR = -DIR
  sec
  sbc BOSS_DIR
  sta BOSS_DIR
  jmp _bt_whip
_bt_hi:
  cmp #216
  bcc _bt_whip
  lda #216
  sta BOSS_X
  lda #0
  sec
  sbc BOSS_DIR
  sta BOSS_DIR
_bt_whip:
  ; whip vs boss — the crawler's _ct_hit path is unreachable while the
  ; crawler is dead (patrol branch skipped), so the boss check lives here
  lda WHIP_T
  beq _bt_contact
  lda P_FACE
  bne _bt_wl
  lda BOSS_X
  sec
  sbc P_X
  cmp #44
  bcc _bt_wdmg
  jmp _bt_contact
_bt_wl:
  lda P_X
  sec
  sbc BOSS_X
  cmp #44
  bcc _bt_wdmg
_bt_wdmg:
  jsr _boss_dmg
  jmp _bt_contact
_bt_contact:
  ; contact damage: grounded, no invincibility, |BOSS_X - P_X| < 20
  lda P_GR
  beq _bt_rts
  lda INVNC_T
  bne _bt_rts
  lda BOSS_X
  sec
  sbc P_X
  bpl _bt_cx
  eor #$FF
  clc
  adc #1
_bt_cx:
  cmp #20
  bcs _bt_rts
  lda MADNESS_T
  bne _bt_mad            ; madness bounces the hit: boss takes 1, Eve safe
  dec EVE_HP
  jsr SfxHurt
  lda #60
  sta INVNC_T
  lda #12
  sta SHAKE_T         ; M10 polish: hit feedback — screen shake
  lda EVE_HP
  bne _bt_rts
  jmp _ct_gameover       ; shared game-over block
_bt_mad:
  jsr _boss_dmg
_bt_rts:
  rts

; ---- shared damage: 1 HP, 30f flash cooldown, bar update, death check ----
_boss_dmg:
  lda BOSS_HIT_T
  bne _bd_done           ; flash frames: no stacking damage
  dec BOSS_HP
  lda #30
  sta BOSS_HIT_T
  jsr SfxHit
  jsr _boss_bar_upd      ; erase the rightmost lit segment (both NTs)
  lda BOSS_HP
  bne _bd_done
  jmp _boss_down
_bd_done:
  rts
; ---- victory: hide the boss, STAGE CLEAR screen, state 3 ----
_boss_down:
  lda #2
  sta BOSS_ST
  jsr _boss_hide
  lda #$00
  sta PPUCTRL            ; NMI OFF first (long-blit discipline)
  sta PPUMASK
  sta SHAKE_T            ; M10 polish: fight over — no shake on the win screen
  jsr draw_win
  jsr _restore_scroll    ; rule 9
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M
  lda #%00011010
  sta PPUMASK
  lda #3
  sta GAME_STATE
  rts
; ---- HP bar draw: 8 white segments, row 1 cols 12-19, BOTH nametables ----
_boss_bar:
  lda #$00
  sta PPUCTRL            ; NMI off: short blit, but the T-latch is sacred
  lda #$20
  sta PPUADDR
  lda #$2C
  sta PPUADDR
  ldx #8
_bb1:
  lda #T_BAR
  sta PPUDATA
  dex
  bne _bb1
  lda #$24
  sta PPUADDR
  lda #$2C
  sta PPUADDR
  ldx #8
_bb2:
  lda #T_BAR
  sta PPUDATA
  dex
  bne _bb2
  jsr _restore_scroll
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M
  rts
; ---- bar update: erase segment (12 + BOSS_HP), both NTs ----
_boss_bar_upd:
  lda BOSS_HP
  clc
  adc #$2C               ; row 1 col 12 = $202C; segment = $202C + HP
  sta TMP
  lda #$00
  sta PPUCTRL
  lda #$20
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #0
  sta PPUDATA
  lda #$24
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #0
  sta PPUDATA
  jsr _restore_scroll
  lda #%10000000
  sta PPUCTRL
  sta PPUCTRL_M
  rts
; ---- hide the 9 boss OAM slots (27-35; Y bytes at $026C + 4i) ----
_boss_hide:
  ldx #0
_bh:
  lda #$F0
  sta $026C,X
  inx
  inx
  inx
  inx
  cpx #36
  bne _bh
  rts

_combat_tick:
; ---- M6 ability #3: Magenta Madness — quarter-rate timer + orb pickup ----
  lda MADNESS_T
  beq _cm_tick
  lda FRAME
  and #3
  bne _cm_tick        ; quarter rate: 150 ticks ~= 600 frames
  dec MADNESS_T
_cm_tick:
  lda ORB_ST
  beq _cm_done        ; no orb afloat
  lda P_X             ; |(P_X+4) - ORB_X| < 16 ? (Eve center vs orb center)
  clc
  adc #4
  sec
  sbc ORB_X
  bpl _cm_x1
  eor #$FF
  clc
  adc #1
_cm_x1:
  cmp #16
  bcs _cm_done
  lda P_Y             ; |P_Y - ORB_Y| < 24 ?
  sec
  sbc ORB_Y
  bpl _cm_y1
  eor #$FF
  clc
  adc #1
_cm_y1:
  cmp #24
  bcs _cm_done
  lda #0              ; picked up!
  sta ORB_ST
  lda #150            ; ~600 frames of madness
  sta MADNESS_T
  jsr SfxLaser        ; bright pickup chime
_cm_done:
  jsr _boss_tick          ; M8: boss trigger / movement / whip / contact
; --- M7a: heart pickup — only when damaged (a full-HP Eve leaves it for later) ---
  lda DROP_ST
  beq _cm_hdone
  lda EVE_HP
  cmp MAX_HP          ; M7b: heal cap follows the level (not hardcoded 3)
  bcs _cm_hdone       ; full health — the heart stays on the ground
  lda P_X             ; |(P_X+4) - DROP_X| < 16 ? (same window as the orb)
  clc
  adc #4
  sec
  sbc DROP_X
  bpl _cm_hx1
  eor #$FF
  clc
  adc #1
_cm_hx1:
  cmp #16
  bcs _cm_hdone
  lda P_Y             ; |P_Y - DROP_Y| < 24 ?
  sec
  sbc DROP_Y
  bpl _cm_hy1
  eor #$FF
  clc
  adc #1
_cm_hy1:
  cmp #24
  bcs _cm_hdone
  inc EVE_HP          ; heal 1 (the cmp #3 guard above keeps the cap)
  lda #0
  sta DROP_ST
  jsr SfxLaser        ; bright pickup chime
_cm_hdone:
  lda PAD_STATE       ; facing follows held direction
  and #BTN_R
  beq _ct_l
  lda #0
  sta P_FACE
  jmp _ct_whip
_ct_l:
  lda PAD_STATE
  and #BTN_L
  beq _ct_whip
  lda #1
  sta P_FACE
_ct_whip:
  lda PAD_EDGE        ; B tap cracks the whip ...
  and #BTN_B
  beq _ct_wt
  lda PAD_STATE
  and #BTN_DOWN
  bne _ct_wt          ; ... unless DOWN is held (that's the bomb throw)
  lda #16
  sta WHIP_T
  jsr SfxWhip         ; M4: whip-crack sfx
_ct_wt:
  lda WHIP_T
  beq _ct_bomb
  dec WHIP_T
; ---- M6 ability #2: black-hole bomb (DOWN+B) — arcs, lands, opens a 90f vortex ----
_ct_bomb:
  lda PAD_EDGE
  and #BTN_B
  beq _ct_brun
  lda PAD_STATE
  and #BTN_DOWN
  beq _ct_brun        ; plain B tap already cracked the whip above
  lda BOMB_ST
  bne _ct_brun        ; bomb already flying / vortex open
  jsr SfxBomb
  lda P_FACE
  bne _ct_bombl
  lda P_X
  clc
  adc #8
  sta BOMB_X
  lda #4
  sta BOMB_VX
  jmp _ct_bspawn
_ct_bombl:
  lda P_X
  sec
  sbc #8
  sta BOMB_X
  lda #252            ; -4
  sta BOMB_VX
_ct_bspawn:
  lda P_Y
  clc
  adc #4
  sta BOMB_Y
  lda #$FA            ; VY = -6 (upward arc)
  sta BOMB_VY
  lda #1
  sta BOMB_ST
_ct_brun:
  lda BOMB_ST
  bne _ct_brun_nz
  jmp _ct_laser       ; no bomb in flight (_ct_laser sits past +127 now)
_ct_brun_nz:
  cmp #1
  beq _ct_bfly
  ; --- state 2: the vortex ---
  dec BH_T
  bne _ct_bcont
  jmp _ct_bdespawn    ; expired (_ct_bdespawn sits past +127 now)
_ct_bcont:
  lda BOSS_ST         ; M8: vortex vs boss — 1 damage, vortex consumed
  cmp #1
  bne _ct_bvcrawler
  lda BOMB_X          ; |BOMB_X - BOSS_X - 8| < 24 ? (bomb vs boss centers)
  sec
  sbc BOSS_X
  sec
  sbc #8
  bpl _ct_bv1
  eor #$FF
  clc
  adc #1
_ct_bv1:
  cmp #24
  bcs _ct_laser       ; miss: the vortex persists
  lda #0
  sta BOMB_ST         ; vortex consumed by the boss hit
  jsr _boss_dmg
  jmp _ct_laser
_ct_bvcrawler:
  lda E_ALIVE
  beq _ct_laser       ; nothing to devour
  lda BOMB_X          ; |(BOMB_X+4) - E_X| < 20 ? (bomb center vs crawler)
  clc
  adc #4
  sec
  sbc E_X
  bpl _ct_babs
  eor #$FF
  clc
  adc #1
_ct_babs:
  cmp #20
  bcs _ct_laser
  jmp _ct_kill        ; devoured — shared M4 kill path; the vortex persists
_ct_bfly:
  lda BOMB_VX
  bpl _ct_bright
  lda BOMB_X          ; leftward: despawn at the west edge
  cmp #4
  bcs _ct_blmov
  jmp _ct_bdespawn
_ct_blmov:
  sec
  lda BOMB_X
  sbc #4
  sta BOMB_X
  jmp _ct_bvert
_ct_bright:
  lda BOMB_X          ; rightward: despawn at the east edge
  cmp #249
  bcc _ct_brmov
  jmp _ct_bdespawn
_ct_brmov:
  clc
  lda BOMB_X
  adc #4
  sta BOMB_X
_ct_bvert:
  clc
  lda BOMB_Y
  adc BOMB_VY
  sta BOMB_Y
  clc
  lda BOMB_VY
  adc #1              ; gravity +1
  sta BOMB_VY
  lda BOMB_Y          ; reload — the cmp must test Y, NOT the VY just stored
  cmp #208            ; landed? (bomb bottom meets the ground at OAM Y 208)
  bcs _ct_bland
  jmp _ct_laser       ; still arcing
_ct_bland:
  lda #208
  sta BOMB_Y
  lda #90
  sta BH_T
  lda #2
  sta BOMB_ST
  jmp _ct_laser
_ct_bdespawn:
  lda #0
  sta BOMB_ST
  sta BH_T
  jmp _ct_laser
; ---- M6: red eye laser — SELECT fires, one beam in flight, 20f x 6px = 120px range ----
_ct_laser:
  lda PAD_EDGE
  and #BTN_SELECT
  beq _ct_lrun
  lda LASER_T
  bne _ct_lrun         ; beam already flying
  lda P_FACE
  sta LASER_DIR
  lda P_X
  sta LASER_X
  lda #20
  sta LASER_T
  jsr SfxLaser
_ct_lrun:
  lda LASER_T
  beq _ct_enemy
  dec LASER_T
  lda LASER_DIR
  bne _ct_lleft
  clc
  lda LASER_X
  adc #6
  bcc _ct_lstash       ; carried past $FF -> beam left the screen
  jmp _ct_ldespawn
_ct_lstash:
  sta LASER_X
  jmp _ct_lhit
_ct_lleft:
  sec
  lda LASER_X
  sbc #6
  bcs _ct_lstash2      ; borrowed below 0 -> beam left the screen
  jmp _ct_ldespawn
_ct_lstash2:
  sta LASER_X
_ct_lhit:
  lda BOSS_ST           ; M8: beam vs boss — the crawler is dead during the
  cmp #1                ; fight, so the E_ALIVE check below would skip it
  bne _ct_lcrawler
  lda LASER_X           ; |LASER_X - BOSS_X| < 24 ? (boss 24 wide + beam 8)
  sec
  sbc BOSS_X
  bpl _ct_lb1
  eor #$FF
  clc
  adc #1
_ct_lb1:
  cmp #24
  bcs _ct_enemy         ; miss: the beam keeps flying
  lda #0
  sta LASER_T           ; beam absorbed by the boss
  jsr _boss_dmg
  jmp _ct_enemy
_ct_lcrawler:
  lda E_ALIVE          ; the beam eats the crawler (shares the M4 kill path)
  beq _ct_enemy
  lda LASER_X          ; |LASER_X + 8 - E_X| < 12 ?
  clc
  adc #8
  sec
  sbc E_X
  bpl _ct_labs
  eor #$FF
  clc
  adc #1
_ct_labs:
  cmp #12
  bcs _ct_enemy
  lda #0
  sta LASER_T          ; beam consumed on the kill
  jmp _ct_kill
_ct_ldespawn:
  lda #0
  sta LASER_T
_ct_enemy:
  lda E_ALIVE
  bne _ct_patrol      ; alive -> patrol
  ; --- M4 wave: defeated -> count down to the next respawn ---
  lda RESPAWN_T
  beq _ct_respdone    ; nothing pending -> skip to contact
  dec RESPAWN_T
  bne _ct_respdone    ; still counting down
  lda E_DEFEATS       ; respawn: speed ramps with kills (1 + kills/4, capped 6 -> 1..7)
  lsr A
  lsr A
  cmp #6
  bcc _ct_ramp
  lda #6
_ct_ramp:
  clc
  adc #1
  eor #$FF
  clc
  adc #1              ; negate -> E_VX = -1..-7 (charges left)
  sta E_VX
  lda #200
  sta E_X             ; re-spawn on the right
  lda #1
  sta E_ALIVE
_ct_respdone:
  jmp _ct_contact
_ct_patrol:
  clc
  lda E_X
  adc E_VX            ; patrol
  sta E_X
  cmp #40
  bcs _ct_ur
  lda #40
  sta E_X
  jmp _ct_flip
_ct_ur:
  cmp #240
  bcc _ct_hit
  lda #240
  sta E_X
_ct_flip:
  lda E_VX
  eor #$FF
  clc
  adc #1              ; negate velocity (~A + 1) -> bounce
  sta E_VX
_ct_hit:
  lda WHIP_T
  bne _ct_whip_on     ; whip active: check the hit.  (Inverted tests below:
  jmp _ct_contact     ; _ct_contact sits past +127 bytes after the M7b level
                      ; block grew _ct_kill — the standing branch-range rule.)
_ct_whip_on:
  lda P_FACE
  bne _ct_left
  lda E_X             ; facing right: enemy ahead within reach?
  sec
  sbc P_X
  cmp #44
  bcc _ct_kill        ; in reach -> whip kill
  jmp _ct_contact     ; out of reach (long jump, in-range by construction)
_ct_left:
  lda P_X             ; facing left
  sec
  sbc E_X
  cmp #44
  bcc _ct_kill        ; in reach -> whip kill
  jmp _ct_contact     ; out of reach
_ct_kill:
  lda #0
  sta E_ALIVE         ; enemy defeated
  inc E_DEFEATS       ; M4: count the kill ...
  ; --- M6+ score odometer: +1 per kill, carry ones->tens->hundreds ---
  inc SCORE_ONES
  lda SCORE_ONES
  cmp #10
  bne _ct_scored
  lda #0
  sta SCORE_ONES
  inc SCORE_TENS
  lda SCORE_TENS
  cmp #10
  bne _ct_scored
  lda #0
  sta SCORE_TENS
  inc SCORE_HUND
_ct_scored:
  lda #60
  sta RESPAWN_T       ; ... and schedule the next crawler (60 frames)
  jsr SfxHit          ; M4: crawler-down sfx
; --- M7b: level up — level 2 at 10 kills, level 3 at 25: max HP +1, full
  ; heal, brief invincibility flash (the hearts HUD grows with MAX_HP) ---
  lda E_DEFEATS
  cmp #10
  bne _ct_lvl25
  lda #4
  sta MAX_HP
  sta EVE_HP
  lda #60
  sta INVNC_T
  jsr SfxLaser        ; bright level-up chime
_ct_lvl25:
  lda E_DEFEATS       ; reload: A was clobbered by the level-2 body
  cmp #25
  bne _ct_nolvl
  lda #5
  sta MAX_HP
  sta EVE_HP
  lda #60
  sta INVNC_T
  jsr SfxLaser
_ct_nolvl:
; --- M6 ability #3: every 4th kill drops a Magenta Madness orb ---
  lda E_DEFEATS
  and #3
  bne _ct_hdrop       ; M7a: not an orb kill -> check the heart drop
  lda ORB_ST
  bne _ct_hdrop       ; orb already afloat — no stacking (heart still checked)
  lda #1
  sta ORB_ST
  lda #40
  sta ORB_X
  lda #176
  sta ORB_Y
; --- M7a: heart drop — every 4th kill offset (kills 2, 6, 10...), one at a time ---
_ct_hdrop:
  lda E_DEFEATS
  and #3
  cmp #2
  bne _ct_contact     ; not a heart kill
  lda DROP_ST
  bne _ct_contact     ; heart already on the ground — no stacking
  lda #1
  sta DROP_ST
  lda E_X
  sta DROP_X          ; drops where the crawler fell
  lda #208            ; sits on the ground line (top of row 27)
  sta DROP_Y
; --- M3+: contact damage — the crawler's body hurts grounded Eve ---
_ct_contact:
  lda E_ALIVE
  beq _ct_inv         ; enemy defeated: no contact
  lda P_GR
  beq _ct_inv         ; Eve airborne (jumped over): no contact
  lda INVNC_T
  bne _ct_inv         ; invincibility frames active: no contact
  lda E_X             ; overlapping? |E_X - P_X| < 14
  sec
  sbc P_X
  bpl _ct_abs
  eor #$FF
  clc
  adc #1
_ct_abs:
  cmp #14
  bcs _ct_inv         ; not touching
  lda MADNESS_T       ; M6 ability #3: madness devours the crawler instead
  beq _ct_hurt
  jmp _ct_kill        ; contact-kill (shared defeat path)
_ct_hurt:
  dec EVE_HP          ; Eve takes 1 damage ...
  jsr SfxHurt         ; M4: hurt sfx
  lda #60
  sta INVNC_T         ; ... and gets 60f of invincibility
  lda #12
  sta SHAKE_T         ; M10 polish: hit feedback — screen shake
  lda EVE_HP
  bne _ct_inv         ; still alive
  ; --- game over: HP hit 0 -> redraw TITLE (NMI OFF; draw_title is a long blit) ---
_ct_gameover:
  jsr _boss_hide        ; M8: the boss (if any) leaves with the game over
  lda #$00
  sta PPUCTRL         ; NMI OFF first — no vblank can re-enable rendering mid-swap
  sta PPUMASK         ; rendering off during the blit
  sta SHAKE_T         ; M10 polish: don't carry the hit shake into the title
  jsr draw_title
  jsr _restore_scroll ; rule 9
  lda #%10000000
  sta PPUCTRL         ; re-arm NMI
  sta PPUCTRL_M
  lda #%00011010
  sta PPUMASK         ; rendering back on
  lda #$F0            ; M6: hide the beam on the title redraw
  sta $0240
  sta $0244
  sta $024C           ; M6 ability #3: hide the madness aura + orb
  sta $0250
  sta $0254           ; M6+: hide the score digits on the title redraw
  sta $0258
  sta $025C
  sta $0260           ; M7a: hide the heart drop on the title redraw
  lda #0
  sta GAME_STATE      ; -> TITLE
  sta ORB_ST          ; no orb/madness carries to the title
  sta MADNESS_T
  sta DROP_ST         ; M7a: no heart drop carries to the title
_ct_inv:
  lda INVNC_T         ; invincibility countdown
  beq _ct_rts
  dec INVNC_T
_ct_rts:
  rts

IRQ:
  rti

; ============================================================================
; Data (lives in PRG ROM)
; ============================================================================
.segment "RODATA"

; ---- M4 cloud placement: PPUADDR hi,lo per cloud (NT0 x4, then NT1 x4) ----
CLOUD_ADR:
  .byte $20,$A3, $20,$B3, $21,$2A, $21,$3A   ; NT0 rows 5/9, scattered cols
  .byte $24,$A3, $24,$B3, $25,$2A, $25,$3A   ; NT1 (mirror)

; ---- M12b/c scroll-stage terrain: per-column height (16-col pattern) ----
; surface row = 27 - HILL_PAT[col & 15] for heights 0-2; HILL_PAT 5 = a PIT
; (gap column, no ground -> Eve falls).  Cols 0-5 stay flat so Eve's start
; (level X 40 = col 5) is safe; the first pit sits at cols 13-14.
HILL_PAT:
  .byte 0,0,0,0,0,0,1,2,2,1,0,0,0,5,5,0

; ---- M12c scroll redraw: per-row (25..29) buffer-base lo/hi + NT row lo ----
RR_BLO: .byte $A0,$00,$60,$C0,$20   ; (SCRL_BUF + row*96) lo, rows 25-29
RR_BHI: .byte $69,$6A,$6A,$6A,$6B   ; ... hi
RR_NTL: .byte $20,$40,$60,$80,$A0   ; NT0/NT1 row lo ($2000/$2400 + row*32)

; ---- M6 screen variety: tree columns per overworld screen ----
TREE_COL:     .byte 4, 13, 22        ; screen 1: forest road
GATE_TREE_COL: .byte 24, 26          ; screen 3: gate approach
LAIR_COL:     .byte 3, 7, 12, 17, 21, 27   ; M10 lair screen 2: row-26 objects
LAIR_TILE:    .byte T_ROCK, T_BONE, T_ROCK, T_BONE, T_ROCK, T_SKULL
CAV_STAL_COL: .byte $65, $6C, $73, $7A   ; M10+ cave: row-3 stalactite lo (cols 5/12/19/26)
CAV_DET_COL:  .byte $48, $4C, $50, $54   ; M10+ cave: row-26 detail lo (cols 8/12/16/20)
CAV_DET_TILE: .byte T_BONE, T_CRY, T_SKULL, T_CRY
; --- M10 overworld theme (square2): freq_lo, freq_hi, dur_frames per note ---
MUS_LEN = 17
MUS_DATA:
  .byte 251,1,8, 171,1,8, 82,1,8, 253,0,16, 28,1,8, 82,1,8
  .byte 171,1,16, 124,1,16, 82,1,8, 28,1,8, 253,0,20, 28,1,8
  .byte 82,1,8, 124,1,16, 171,1,20, 196,1,8, 171,1,24
; --- M10 arena/combat theme (square2): faster A-minor ostinato, ~1.7s loop ---
MUS_ALEN = 18
MUS_ARENA:
  .byte 251,1,5, 82,1,5, 251,1,5, 82,1,5, 63,1,5, 82,1,5
  .byte 171,1,5, 82,1,5, 251,1,5, 171,1,5, 124,1,5, 82,1,5
  .byte 63,1,6, 82,1,6, 171,1,6, 124,1,6, 82,1,8, 251,1,8
; --- M10 boss theme (square2): fast intense A-minor with Ab4 tension ---
MUS_BLEN = 16
MUS_BOSS:
  .byte 251,1,4, 171,1,4, 82,1,4, 253,0,4, 12,1,4, 253,0,4
  .byte 82,1,4, 171,1,4, 196,1,4, 124,1,4, 63,1,4, 12,1,4
  .byte 253,0,6, 82,1,6, 171,1,6, 251,1,8

; 16 master-palette INDICES for the border color cycle (rule 2):
; red -> orange -> yellow -> green -> teal -> blue -> purple -> pink.
; Verified against FCEUX's default NTSC palette (palettes.h "pal palette[512]").
PAL_CYCLE: .byte $06,$16,$17,$27,$18,$0A,$1A,$1C,$11,$21,$22,$13,$03,$14,$25,$26

; title text (tile indices; T_ constants resolved by the assembler)
TXT_EVE:   .byte T_E,TILE_BLANK,T_V,TILE_BLANK,T_E                  ; "EVE" (spaced)
TXT_START: .byte T_P,T_R,T_E,T_S,T_S,TILE_BLANK,T_S,T_T,T_A,T_R,T_T ; "PRESS START"
TXT_WIN:   .byte T_S,T_T,T_A,T_G,T_E,TILE_BLANK,T_C,T_L,T_E,T_A,T_R ; "STAGE CLEAR" (11)
MAP_TILES: .byte T_GROUND,T_STONE,T_ROCK,T_WTR_D,T_CAV_C,T_GATE_BODY,T_SKULL ; M11 map cell tiles: plains/road/lair/lake/cave/gate/arena

; ============================================================================
; CHR ROM (8 KiB): 2bpp planar tiles (rule 5).  Tiles 0..1 emitted; the rest
; of the CHR area is zero-filled by the linker (blank/black tiles).
; ============================================================================
.segment "CHRDATA"

; tile 0: blank
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: checkerboard (8+8: bytes 0-7 = plane0 rows AA,55,AA,55,AA,55,AA,55;
;      bytes 8-15 = plane1 rows 55,AA,55,AA,55,AA,55,AA -> colors 1+2)
  .byte $AA,$55, $AA,$55, $AA,$55, $AA,$55
  .byte $55,$AA, $55,$AA, $55,$AA, $55,$AA

; ---- tiles 2-7: EVE idle sprite (16x24 = 6 tiles), generated by tools/eve_art.py ----
; head row (attr0 -> sprite pal0 $3F11-13 = red/skin/white); torso (M6+ attr3
; -> pal3 $3F1D-1F = purple/white NCZ/blue); legs (M6+ attr2 -> pal2
; $3F19-1B = red/white lace/green).  tools/eve_art.py + tools/eve_outfit.py
; tile 2: head row0 col0
  .byte $0F,$1F,$3F,$70,$60,$62,$60,$20
  .byte $00,$00,$00,$07,$0F,$0D,$0F,$03
; tile 3: head row0 col1
  .byte $F0,$F8,$FC,$0E,$06,$46,$06,$04
  .byte $00,$00,$00,$E0,$F0,$B0,$F0,$C0
; tile 4: torso row1 col0 (M6+ attr3 pal3: purple top, white NCZ "NC", blue skirt)
  .byte $0F,$08,$01,$08,$0F,$1F,$3F,$3F
  .byte $00,$17,$1E,$17,$00,$1F,$3F,$3F
; tile 5: torso row1 col1 (attr3 pal3: white NCZ "Z")
  .byte $C0,$80,$D0,$80,$C0,$F0,$F8,$F8
  .byte $00,$70,$20,$70,$00,$F0,$F8,$F8
; tile 6: legs row2 col0 (M6+ attr2 pal2: red band, white lace, red leggings, green boots)
  .byte $3F,$00,$18,$18,$18,$3C,$3C,$00
  .byte $00,$18,$00,$00,$00,$3C,$3C,$00
; tile 7: legs row2 col1 (attr2 pal2)
  .byte $FC,$00,$18,$18,$18,$3C,$3C,$00
  .byte $00,$18,$00,$00,$00,$3C,$3C,$00

; ---- tiles 8-14: font glyphs (7x7 plane0 -> color index 1 = white), platformer verbatim ----
; tile 8: E
  .byte $7F,$40,$40,$7E,$40,$40,$7F,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 9: V
  .byte $41,$41,$41,$41,$22,$14,$08,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 10: P
  .byte $7C,$42,$42,$7C,$40,$40,$40,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 11: R
  .byte $7C,$42,$42,$7C,$48,$44,$42,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 12: S
  .byte $3F,$60,$60,$3E,$03,$03,$7E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 13: T
  .byte $7E,$08,$08,$08,$08,$08,$08,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 14: A
  .byte $3E,$41,$41,$7F,$41,$41,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 15: ground — grass top (cid2 green, rows 0-1) over dirt (cid3, rows 2-7)
  .byte $00,$00,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

; ---- tiles 16-18: EVE whip (3x1 lash, pal0 red = cid1) — tools gen, verified ----
; tile 16: whip base (near Eve)
  .byte $00,$00,$00,$FF,$00,$00,$00,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 17: whip mid
  .byte $00,$00,$3F,$FF,$00,$00,$00,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 18: whip tip (upward curl)
  .byte $00,$00,$FC,$F6,$06,$00,$00,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; ---- tiles 19-22: enemy crawler (2x2, pal1: cid2 purple body / cid3 green eyes / cid1 blue feet) ----
; tile 19: enemy top-left
  .byte $00,$00,$00,$00,$00,$10,$00,$00
  .byte $00,$0F,$1F,$3F,$3F,$3F,$3F,$7F
; tile 20: enemy top-right
  .byte $00,$00,$00,$00,$00,$08,$00,$00
  .byte $00,$F0,$F8,$FC,$FC,$FC,$FC,$FE
; tile 21: enemy bottom-left
  .byte $00,$00,$00,$00,$38,$38,$38,$38
  .byte $7F,$7F,$3F,$39,$01,$00,$00,$00
; tile 22: enemy bottom-right
  .byte $00,$00,$00,$00,$1C,$1C,$1C,$1C
  .byte $FE,$FE,$FC,$9C,$80,$00,$00,$00

; ---- tiles 23-24: HP hearts (pal0 red = cid1) — full + empty outline ----
; tile 23: full heart (solid)
  .byte $00,$66,$FF,$FF,$7E,$3C,$18,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 24: empty heart (outline)
  .byte $00,$66,$81,$81,$42,$24,$18,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; ---- tiles 25-26: M4 sky scenery (BG pal0: c1 white, c2 green) ----
; tile 25: cloud (white c1 = plane0 only) — puffy 8x8
  .byte $18,$3C,$7E,$FF,$7E,$3C,$00,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 26: rolling hill (green c2 = plane1 only) — mound rises from the ground
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $18,$3C,$7E,$FF,$FF,$FF,$FF,$FF

; ---- tiles 27-42: M5 side-view walk frames (right 27-34, left 35-42) ----
; head tiles attr0 (pal0 R/S); torso attr3 (pal3 P/W/B + NCZ); legs attr2
; (pal2 R/W/G). Generated by tools/eve_walk.py + tools/eve_outfit.py.
; right: head 27,28 | torso 29,30 | legsA(stride) 31,32 | legsB(passing) 33,34
; left (mirrored): head 35,36 | torso 37,38 | legsA 39,40 | legsB 41,42
; tile 27 (R head col0, attr0):
  .byte $0F,$1F,$3F,$38,$38,$38,$38,$30,$00,$00,$00,$07,$07,$07,$07,$01
; tile 28 (R head col1, attr0):
  .byte $C0,$F0,$F8,$00,$00,$40,$00,$00,$00,$00,$00,$F8,$FC,$BC,$FC,$F8
; tile 29 (R torso col0, M6+ attr3 pal3 + NCZ):
  .byte $0F,$08,$01,$08,$0F,$1F,$3F,$3F,$00,$17,$1E,$17,$00,$1F,$3F,$3F
; tile 30 (R torso col1, attr3 — "Z"):
  .byte $C0,$80,$D0,$80,$C0,$F0,$F8,$F8,$00,$70,$20,$70,$00,$F0,$F8,$F8
; tile 31 (R legsA col0, M6+ attr2 pal2):
  .byte $3F,$00,$18,$30,$30,$60,$70,$00,$00,$0C,$00,$00,$00,$60,$70,$00
; tile 32 (R legsA col1, attr2):
  .byte $F8,$00,$60,$30,$30,$18,$38,$00,$00,$C0,$00,$00,$00,$18,$38,$00
; tile 33 (R legsB col0, attr2):
  .byte $3F,$00,$0D,$0D,$0D,$0D,$1D,$00,$00,$0F,$00,$00,$00,$0D,$1D,$00
; tile 34 (R legsB col1, attr2):
  .byte $F8,$00,$80,$80,$80,$80,$C0,$00,$00,$00,$00,$00,$00,$80,$C0,$00
; tile 35 (L head col0, attr0):
  .byte $03,$0F,$1F,$00,$00,$02,$00,$00,$00,$00,$00,$1F,$3F,$3D,$3F,$1F
; tile 36 (L head col1, attr0):
  .byte $F0,$F8,$FC,$1C,$1C,$1C,$1C,$0C,$00,$00,$00,$E0,$E0,$E0,$E0,$80
; tile 37 (L torso col0, M6+ := copy of tile 29 — NCZ never mirrors):
  .byte $0F,$08,$01,$08,$0F,$1F,$3F,$3F,$00,$17,$1E,$17,$00,$1F,$3F,$3F
; tile 38 (L torso col1, := copy of tile 30):
  .byte $C0,$80,$D0,$80,$C0,$F0,$F8,$F8,$00,$70,$20,$70,$00,$F0,$F8,$F8
; tile 39 (L legsA col0, M6+ attr2 pal2):
  .byte $1F,$00,$06,$0C,$0C,$18,$1C,$00,$00,$03,$00,$00,$00,$18,$1C,$00
; tile 40 (L legsA col1, attr2):
  .byte $FC,$00,$18,$0C,$0C,$06,$0E,$00,$00,$30,$00,$00,$00,$06,$0E,$00
; tile 41 (L legsB col0, attr2):
  .byte $1F,$00,$01,$01,$01,$01,$03,$00,$00,$00,$00,$00,$00,$01,$03,$00
; tile 42 (L legsB col1, attr2):
  .byte $FC,$00,$B0,$B0,$B0,$B0,$B8,$00,$00,$F0,$00,$00,$00,$B0,$B8,$00
; tile 43 (M6 laser segment, pal0 red glow + white core; tools/eve_laser.py):
  .byte $00,$00,$7E,$FF,$FF,$7E,$00,$00,$00,$00,$00,$7E,$7E,$00,$00,$00
; tile 44 (M6 gate arch top, BG pal0 white+brown; tools/eve_gate.py):
  .byte $3C,$7E,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$7E,$7E,$7E,$7E,$7E,$7E
; tile 45 (M6 gate body, BG pal0 white+brown):
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$7E,$7E,$7E,$7E,$7E,$7E,$7E,$7E
; tile 46 (M6 bomb sphere, pal1 blue+purple; tools/eve_bomb.py):
  .byte $00,$3C,$42,$42,$42,$3C,$00,$00,$00,$00,$3C,$3C,$3C,$00,$00,$00
; tile 47 (M6 vortex frame A, pal1):
  .byte $00,$00,$00,$18,$18,$00,$00,$00,$00,$3C,$42,$81,$81,$42,$3C,$00
; tile 48 (M6 vortex frame B, pal1 — pulse):
  .byte $00,$00,$00,$24,$24,$00,$00,$00,$00,$00,$3C,$42,$42,$3C,$00,$00
; tile 49 (M6 madness aura frame A, pal1 purple; tools/eve_madness.py):
  .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$42,$24,$18,$18,$24,$42,$00
; tile 50 (M6 madness aura frame B, pal1 purple — pulse):
  .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$24,$24,$18,$00,$00
; tile 51 (M6 madness orb, pal1 purple+blue):
  .byte $00,$00,$18,$18,$18,$00,$00,$00,$00,$3C,$66,$66,$66,$3C,$00,$00
; tile 52 (M6 tree canopy, BG pal0 green; tools/eve_scenery.py):
  .byte $00,$00,$00,$00,$00,$00,$00,$00,$18,$3C,$7E,$7E,$3C,$18,$00,$00
; tile 53 (M6 tree trunk, BG pal0 brown):
  .byte $18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18
; tile 54 (M6 road stone, BG pal0 white):
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00
; tiles 55-64 (M6+ score digits 0-9, sprite pal0 white; tools/eve_digits.py):
; tile 55 (digit 0, 19 px):
  .byte $00,$38,$44,$4C,$54,$64,$44,$38,$00,$38,$44,$4C,$54,$64,$44,$38
; tile 56 (digit 1, 10 px):
  .byte $00,$10,$30,$10,$10,$10,$10,$38,$00,$10,$30,$10,$10,$10,$10,$38
; tile 57 (digit 2, 14 px):
  .byte $00,$38,$44,$04,$08,$10,$20,$7C,$00,$38,$44,$04,$08,$10,$20,$7C
; tile 58 (digit 3, 14 px):
  .byte $00,$38,$44,$04,$18,$04,$44,$38,$00,$38,$44,$04,$18,$04,$44,$38
; tile 59 (digit 4, 14 px):
  .byte $00,$08,$18,$28,$48,$7C,$08,$08,$00,$08,$18,$28,$48,$7C,$08,$08
; tile 60 (digit 5, 17 px):
  .byte $00,$7C,$40,$78,$04,$04,$44,$38,$00,$7C,$40,$78,$04,$04,$44,$38
; tile 61 (digit 6, 15 px):
  .byte $00,$18,$20,$40,$78,$44,$44,$38,$00,$18,$20,$40,$78,$44,$44,$38
; tile 62 (digit 7, 11 px):
  .byte $00,$7C,$04,$08,$10,$10,$10,$10,$00,$7C,$04,$08,$10,$10,$10,$10
; tile 63 (digit 8, 17 px):
  .byte $00,$38,$44,$44,$38,$44,$44,$38,$00,$38,$44,$44,$38,$44,$44,$38
; tile 64 (digit 9, 15 px):
  .byte $00,$38,$44,$44,$3C,$04,$08,$30,$00,$38,$44,$44,$3C,$04,$08,$30
; ---- M8 boss: tile 65 = HP-bar segment (solid white, BG pal0) ----
; tile 65: bar segment (64 white px)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; ---- M8 boss: tiles 66-74 (3x3 = 24x24 demon crawler, pal1 B/P/G) ----
; tile 66: boss r0 c0 (left horn + head corner)
  .byte $06,$0F,$08,$10,$20,$20,$27,$27
  .byte $00,$00,$07,$0F,$1F,$1F,$1F,$1F
; tile 67: boss r0 c1 (horn bridge)
  .byte $01,$00,$00,$00,$00,$00,$00,$00
  .byte $00,$00,$FF,$FF,$FF,$FF,$FF,$FF
; tile 68: boss r0 c2 (right horn + head corner)
  .byte $80,$F0,$10,$08,$04,$04,$E4,$E4
  .byte $00,$00,$E0,$F0,$F8,$F8,$F8,$F8
; tile 69: boss r1 c0 (left edge + eye)
  .byte $27,$20,$20,$20,$20,$10,$08,$04
  .byte $1F,$1F,$1F,$1F,$1F,$0F,$07,$03
; tile 70: boss r1 c1 (face center + mouth top)
  .byte $00,$00,$7E,$00,$00,$00,$00,$00
  .byte $FF,$FF,$81,$FF,$FF,$FF,$FF,$FF
; tile 71: boss r1 c2 (right edge + eye)
  .byte $E4,$04,$04,$04,$04,$08,$10,$20
  .byte $F8,$F8,$F8,$F8,$F8,$F0,$E0,$C0
; tile 72: boss r2 c0 (left haunch)
  .byte $02,$01,$03,$03,$07,$07,$00,$00
  .byte $01,$00,$00,$00,$00,$00,$00,$00
; tile 73: boss r2 c1 (mouth + legs top)
  .byte $00,$00,$C3,$C3,$E7,$E7,$00,$00
  .byte $FF,$FF,$00,$00,$00,$00,$00,$00
; tile 74: boss r2 c2 (right haunch)
  .byte $40,$80,$C0,$C0,$E0,$E0,$00,$00
  .byte $80,$00,$00,$00,$00,$00,$00,$00
; ---- M8 glyphs: 75=G (platformer verbatim) 76=C 77=L (blocky E style) ----
; tile 75 (G, 22 px)
  .byte $3E,$41,$40,$5E,$41,$41,$3E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 76 (C, 19 px)
  .byte $7F,$40,$40,$40,$40,$40,$7F,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 77 (L, 13 px)
  .byte $40,$40,$40,$40,$40,$40,$7F,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; ---- M10 lair scenery: 78 rock spire, 79 bone pile, 80 skull ----
; tile 78 (rock spire, 23 brown px — both planes, index 3)
  .byte $10,$18,$18,$38,$38,$7C,$FE,$00
  .byte $10,$18,$18,$38,$38,$7C,$FE,$00
; tile 79 (bone pile, 18 white px — plane0 only, index 1)
  .byte $00,$82,$6C,$38,$38,$6C,$82,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 80 (skull, 27 white + 2 brown px — eyes in plane1)
  .byte $00,$78,$FC,$FC,$FC,$78,$54,$00
  .byte $00,$00,$00,$50,$00,$00,$00,$00
  ; ---- M10+ lake water (BG pal2: c1 deep $12, c2 surface $21, c3 white $30)
  ; tile 81 (T_WTR_A, surface variant A): white ripple line at row 1
  .byte $00,$FF,$00,$00,$00,$00,$00,$00  ; plane0
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF  ; plane1
  ; tile 82 (T_WTR_B, surface variant B): ripple line at row 0 (shimmer pair)
  .byte $FF,$00,$00,$00,$00,$00,$00,$00  ; plane0
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF  ; plane1
  ; tile 83 (T_WTR_D, deep water): solid pal2 c1 (plane0 only)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF  ; plane0
  .byte $00,$00,$00,$00,$00,$00,$00,$00  ; plane1
  ; ---- M10+ cave (BG pal0: c1 white $3F01, c3 brown $3F03) ----
  ; tile 84 (T_CAV_C, rock mass): brown + 3 white mineral speckles
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF  ; plane0
  .byte $FF,$FF,$DF,$FF,$FD,$FF,$EF,$FF  ; plane1
  ; tile 85 (T_CAV_S, stalactite): brown spike narrowing downward
  .byte $FF,$FF,$FF,$FF,$7E,$3C,$18,$00  ; plane0
  .byte $FF,$FF,$FF,$FF,$7E,$3C,$18,$00  ; plane1
  ; tile 86 (T_CRY, glow crystal): white diamond
  .byte $18,$3C,$7E,$FF,$7E,$3C,$18,$00  ; plane0
  .byte $00,$00,$00,$00,$00,$00,$00,$00  ; plane1
; tile 87 (M13 coin: white/silver disc + red core, pal0 sprite attr0)
  .byte $3C,$7E,$FF,$FF,$FF,$FF,$7E,$3C  ; plane0
  .byte $3C,$7E,$FF,$E7,$E7,$FF,$7E,$3C  ; plane1

; ============================================================================
; EXTENDING THIS TEMPLATE
;   * New tile:      append 16 planar bytes to CHRDATA; reference its index
;                    in the nametable code above.
;   * Text:          define 7x7 font tiles (plane0 only -> color index 1) and
;                    write their indices to nametable rows (see title.nes.asm
;                    tiles 4..10 + TEXT_TILES for a working example).
;   * Sprites:       fill $0200-$02FF (y, tile, attributes, x), DMA to $4014.
;                    PPUCTRL bit4=0 puts sprite patterns in the same $0000
;                    CHR base as BG tiles.
;   * Input:         already sampled for you — read PAD_STATE (held) /
;                    PAD_EDGE (just pressed) in the main loop (pattern 13).
;                    $4017 = player 2 (same ReadPad shape).
;   * Sound:         APU registers $4000-$4013.
;   * Scrolling:     write SCROLL_X/SCROLL_Y — the NMI applies them every
;                    frame (pattern 11).  Fill BOTH nametables (rule 10).
;   * Screen modes:  write PPUMASK_M/PPUCTRL_M — the NMI applies them
;                    (pattern 11).  For screen changes, do the nametable
;                    swap with rendering off, then flip PPUMASK_M.
;   * States:        outgrown an if/else?  Copy BombSweeper's table-driven
;                    dispatcher (2-byte handler table + stack trampoline) —
;                    re/RE-NOTES.md "State dispatch" (pattern 15).
; ============================================================================