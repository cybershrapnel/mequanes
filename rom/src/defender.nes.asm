; ============================================================================
; mequanes DEFENDER (from template) — minimal, correct, verified NES ROM framework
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
TILE_SHIP    = $02
TILE_BULLET  = $03
TILE_ENEMY   = $04
TILE_DIG0    = $05    ; digit "0" — score HUD digits 0-9 are tiles $05-$0E
TILE_BOMB    = $0F    ; enemy bomb (tile 15)
TILE_D       = $10    ; --- title-screen letters (tiles 16-24) ---
TILE_E       = $11
TILE_F       = $12
TILE_N       = $13
TILE_R       = $14
TILE_P       = $15
TILE_S       = $16
TILE_T       = $17
TILE_A       = $18
TILE_EXPLO   = $19    ; explosion burst frame A (enemy destroyed)
TILE_EXPLO2  = $1A    ; explosion burst frame B (flicker partner)
TILE_G       = $1B    ; --- game-over letters (tiles 27-30) ---
TILE_M       = $1C
TILE_O       = $1D
TILE_V       = $1E

; ---- enemy target fixed position (screen coords) ----
ENE_X = 120
ENE_Y = 40
E2_X0 = 60     ; enemy 2 start X (left-of-center, distinct from enemy 1)
E2_Y  = 56     ; enemy 2 row (one 8px band below enemy 1 — two rows, no overlap)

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
; --- game: player sprite (APPENDED at END of ZEROPAGE — never insert mid-block) ---
P_X:       .res 1     ; player screen X
P_Y:       .res 1     ; player screen Y
; --- game: bullet + enemy target (APPENDED at END of ZEROPAGE) ---
BUL_X:     .res 1     ; bullet screen X
BUL_Y:     .res 1     ; bullet screen Y
BUL_ON:    .res 1     ; 1 = bullet in flight
ENE_ON:    .res 1     ; 1 = enemy target alive
ETIMER:    .res 1     ; enemy respawn countdown
ENE_Xv:    .res 1     ; enemy current screen X (oscillates)
ENE_DIR:   .res 1     ; enemy direction (0=left 1=right)
SCORE:     .res 1     ; points scored (one per destroyed target)
; --- game: bombs / lives / state (APPENDED at END; defender.cfg gives a $00FE
;     zero page so these fit without shifting any address above) ---
BOMB_X:    .res 1     ; enemy bomb screen X
BOMB_Y:    .res 1     ; enemy bomb screen Y
BOMB_ON:   .res 1     ; 1 = bomb in flight
LIVES:     .res 1     ; player lives remaining
GSTATE:    .res 1     ; 0 = play, 1 = game over, 2 = title screen
BTIMER:    .res 1     ; countdown to the next bomb-drop attempt
BSPEED:    .res 1     ; bomb fall speed px/frame — rises with score
BINT:      .res 1     ; bomb-drop interval frames — shrinks with score
BLINK:     .res 1     ; invincibility-frame countdown after a hit (0 = vulnerable)
; --- game: enemy-death explosion (APPENDED at END of ZEROPAGE) ---
EXP_X:     .res 1     ; explosion screen X
EXP_Y:     .res 1     ; explosion screen Y
EXP_TIMER: .res 1     ; explosion countdown frames (0 = no burst active)
; --- game: wave progression (APPENDED at END of ZEROPAGE) ---
WAVE:      .res 1     ; current wave (starts at 1)
WCTIMER:   .res 1     ; kills remaining until the next wave
RESPAWN:   .res 1     ; respawn delay frames — shrinks each wave (floor 30)
; --- game: second invader (APPENDED at END of ZEROPAGE) ---
E2_Xv:     .res 1     ; enemy 2 current screen X (oscillates)
E2_DIR:    .res 1     ; enemy 2 direction (0=left 1=right)
E2_ON:     .res 1     ; 1 = enemy 2 alive
E2_RT:     .res 1     ; enemy 2 respawn countdown (independent of ETIMER)
E2_EX:     .res 1     ; enemy 2 explosion X
E2_EY:     .res 1     ; enemy 2 explosion Y
E2_ET:     .res 1     ; enemy 2 explosion countdown (0 = no burst)
; --- game: enemy-1 dive attack (APPENDED at END of ZEROPAGE) ---
E1_Yv:     .res 1     ; enemy 1 current screen Y (ENE_Y = patrol row; dives lower)
E1_DST:    .res 1     ; dive state: 0=patrol 1=diving-down 2=returning-up
E1_DTT:    .res 1     ; frames until the next dive triggers (patrol only)

; ============================================================================
; iNES header (must be the first 16 bytes of the file)
; ============================================================================
.segment "HEADER"
  .byte $4E, $45, $53, $1A   ; "NES" + $1A EOF marker
  .byte 2                    ; PRG banks: 2 x 16 KiB = 32 KiB
  .byte 1                    ; CHR banks: 1 x 8 KiB
  .byte %00000001            ; mapper 0, horizontal mirroring, no trainer/VS
  .byte 0                    ; PRG-RAM banks: 0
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

  ; APU: enable pulse 1 (channels default OFF) + inhibit the frame-counter IRQ
  lda #$01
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
  lda #%00011010       ; BG on + SPRITES on (bit4) — the player sprite needs this
  sta PPUMASK_M        ; pattern 11: first NMI after cli turns rendering on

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

  ; ---- palette (rules 1 + 2) ----
  ; $3F00 = universal backdrop = black ($0F)
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F
  sta PPUDATA
  ; BG palette 0 colors 1..3 at $3F01-$3F03 (auto-increment after each write):
  ;   color1 = $16 red-orange (cycled by the NMI), color2 = $06 dark red,
  ;   color3 = $00 gray.  Palettes 1..3 would be at +4 bytes each; the
  ;   attribute table below is all-zero so everything uses palette 0.
  lda #$3F
  sta PPUADDR
  lda #$01
  sta PPUADDR
  lda #$16
  sta PPUDATA
  lda #$06
  sta PPUDATA
  lda #$27      ; color3 = bright — score digits use it (NOT NMI-cycled)
  sta PPUDATA
  ; ---- sprite palette 0 ($3F10-$3F13) so the player ship has real colors ----
  lda #$3F
  sta PPUADDR
  lda #$10
  sta PPUADDR
  lda #$0F      ; sprite color0 = black (transparent)
  sta PPUDATA
  lda #$27      ; color1 = white
  sta PPUDATA
  lda #$16      ; color2 = red-orange
  sta PPUDATA
  lda #$27      ; color3 = white (ship body)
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
  lda #120          ; player start position (center-ish)
  sta P_X
  lda #112
  sta P_Y
  lda #$00
  sta BUL_ON        ; bullet starts off
  lda #$01
  sta ENE_ON        ; enemy target starts alive
  lda #120
  sta ENE_Xv        ; enemy starts center-screen
  lda #$01
  sta ENE_DIR       ; drifting right
  lda #ENE_Y
  sta E1_Yv         ; enemy 1 starts at the patrol row
  lda #$00
  sta E1_DST        ; state 0 = patrol
  lda #240
  sta E1_DTT        ; first dive in ~4s
  lda #$00
  sta SCORE         ; no points yet
  lda #$03
  sta LIVES         ; three lives
  lda #$02
  sta GSTATE        ; boot into the title screen
  lda #$00
  sta BOMB_ON       ; no bomb in flight
  lda #60
  sta BTIMER        ; first bomb-drop attempt in ~1s
  lda #2
  sta BSPEED        ; bombs start slow (2px/frame) ...
  lda #100
  sta BINT          ; ... dropping every ~1.7s
  lda #$00
  sta BLINK         ; vulnerable at start
  sta EXP_TIMER     ; no stray explosion at boot
  lda #$01
  sta WAVE          ; wave 1
  lda #$05
  sta WCTIMER       ; 5 kills per wave
  lda #90
  sta RESPAWN       ; respawn delay (shrinks each wave, floor 30)
  lda #E2_X0
  sta E2_Xv         ; enemy 2 starts left-of-center ...
  lda #$00
  sta E2_DIR        ; ... drifting left
  lda #$01
  sta E2_ON         ; enemy 2 alive from the start
  lda #$00
  sta E2_RT         ; no pending respawn
  sta E2_ET         ; no stray explosion at boot
  lda #32
  sta MTIMER
  sta MRELOAD
  jsr RenderTitle      ; draw the title card (the HUD renders when play starts)

  cli                  ; NMIs may fire now — the first one applies PPUMASK_M

MAIN:
  ; --- pattern 12: pacing handshake — let the next NMI run its body ---
  lda #$00
  sta GATE
  jsr WaitVBlank              ; frame pacing: vblank start -> vblank end
  ; === GAME LOGIC HOOK ===
  ; Runs once per frame, after the NMI has sampled input for this frame.
  ;   input:   PAD_STATE = held buttons, PAD_EDGE = just pressed (pattern 13)
  ;   timing:  MTIMER/COLORIDX fan-out (pattern 14); FRAME = NMI body count
  ;   PPU:     write PPUCTRL_M/PPUMASK_M/SCROLL_X/Y and the NMI applies them
  ;            (pattern 11); nametable/OAM-shadow data prep is fine here —
  ;            the NMI DMAs OAM every frame.
  lda GSTATE
  beq _m_play          ; 0 -> play
  cmp #2
  beq _m_title         ; 2 -> title screen
  jmp _m_over          ; 1 -> game over
_m_play:
  jsr PlayerMove
  jsr Weapon
  jsr BombTick
  jmp MAIN
_m_title:
  lda PAD_EDGE
  and #%00010000        ; Start pressed?
  beq _m_wait
  jsr ClearTitle        ; blank the title text ...
  jsr RestartGame       ; ... fresh game + HUD + GSTATE=0
  jmp MAIN
_m_over:
  lda PAD_EDGE
  and #%10000000        ; A pressed?
  beq _m_wait           ; not yet
  jsr ClearGameOver     ; blank the game-over text ...
  jsr RestartGame       ; ... reset and return to play
  jmp MAIN
_m_wait:
  jmp MAIN              ; loop (re-gates on the next frame)

; ---- player: D-pad movement + write OAM sprite 0 (the NMI DMAs it) ----
PlayerMove:
  lda PAD_STATE
  and #%00000001        ; Right?
  beq _pm_left
  lda P_X
  cmp #247              ; clamp: keep the 8px sprite on screen
  bcs _pm_left
  inc P_X
_pm_left:
  lda PAD_STATE
  and #%00000010        ; Left?
  beq _pm_down
  lda P_X
  beq _pm_down
  dec P_X
_pm_down:
  lda PAD_STATE
  and #%00000100        ; Down?
  beq _pm_up
  lda P_Y
  cmp #231              ; clamp (240 - 8 - 1)
  bcs _pm_up
  inc P_Y
_pm_up:
  lda PAD_STATE
  and #%00001000        ; Up?
  beq _pm_oam
  lda P_Y
  beq _pm_oam
  dec P_Y
_pm_oam:
  ; --- invincibility blink: tick the countdown, flash the ship while active ---
  lda BLINK
  beq _pm_draw          ; not blinking -> draw normally
  dec BLINK             ; ticking down
  lda FRAME
  and #%00000010        ; flash: hide on frames where bit1 is set
  bne _pm_hide
  jmp _pm_draw
_pm_hide:
  lda #$FF
  sta $0200        ; hide ship this frame (Y=$FF)
  rts
_pm_draw:
  ; write OAM sprite 0 — this codebase's slot layout (nesemu.py + platform.nes):
  ;   +0=Y  +1=tile  +2=attr  +3=X   (NOT the raw-hardware Y,X,tile,attr order)
  lda P_Y
  sta $0200        ; +0 = Y
  lda #2
  sta $0201        ; +1 = tile (CHR tile 2 = the ship)
  lda #%00000000
  sta $0202        ; +2 = attr (palette 0, no flip, sprite-over-BG priority)
  lda P_X
  sta $0203        ; +3 = X
  rts

; ---- Weapon: fire/move the bullet, run BOTH invaders, check collision ----
; OAM slots: sprite0=ship($0200) sprite1=bullet($0204) sprite2=enemy1($0208)
;            sprite3=bomb($020C) sprite4=enemy2($0210)
; slot layout (nesemu/platform): +0=Y +1=tile +2=attr +3=X
Weapon:
  ; --- enemy: alive -> oscillate ENE_Xv + draw; dead -> respawn timer + hide ---
  lda ENE_ON
  beq _wp_dead
  lda ENE_DIR           ; move 1px/frame, bounce at the screen edges
  bne _wp_eR
  lda ENE_Xv
  cmp #16
  bcs _wp_eL
  inc ENE_DIR           ; hit the left edge -> turn around
  jmp _wp_eshow
_wp_eL:
  dec ENE_Xv
  jmp _wp_eshow
_wp_eR:
  lda ENE_Xv
  cmp #232
  bcs _wp_eF
  inc ENE_Xv
  jmp _wp_eshow
_wp_eF:
  dec ENE_DIR           ; hit the right edge -> turn around
_wp_eshow:
  jsr DiveTick         ; dive state machine -> updates E1_Yv
  lda E1_Yv            ; draw at the enemy's current Y
  sta $0208        ; enemy +0 = Y
  lda #TILE_ENEMY
  sta $0209        ; +1 = tile
  lda #%00000000
  sta $020A        ; +2 = attr
  lda ENE_Xv
  sta $020B        ; +3 = X (live, moving)
  jmp _wp_e2proc   ; enemy 1 done this frame -> process enemy 2
_wp_dead:
  dec ETIMER
  bne _wp_dexp          ; still respawning -> explosion or hide
  inc ENE_ON             ; timer expired -> respawn
  lda #ENE_Y
  sta E1_Yv              ; reset the dive state on respawn
  lda #$00
  sta E1_DST
  lda #240
  sta E1_DTT
  jmp _wp_eshow
_wp_dexp:
  lda EXP_TIMER
  beq _wp_ehide          ; no burst active -> hide
  dec EXP_TIMER
  lda EXP_Y
  sta $0208        ; explosion +0 = Y
  lda EXP_TIMER
  and #%00000010       ; flicker: swap burst frames every 2 ticks
  bne _wp_dexp2
  lda #TILE_EXPLO
  jmp _wp_dexp3
_wp_dexp2:
  lda #TILE_EXPLO2
_wp_dexp3:
  sta $0209        ; +1 = tile
  lda #%00000000
  sta $020A        ; +2 = attr
  lda EXP_X
  sta $020B        ; +3 = X
  jmp _wp_e2proc   ; enemy 1 exploding/hiding -> still process enemy 2
_wp_ehide:
  lda #$FF
  sta $0208        ; hide enemy 1 (Y=$FF, sprites have no transparency)
  ; fall through into the enemy 2 section
; --- enemy 2: alive -> oscillate E2_Xv + draw slot 4 ($0210-$0213);
;     dead -> its own respawn countdown + explosion + hide.  Mirrors the
;     enemy 1 section exactly, but every timer/position is independent. ---
_wp_e2proc:
  lda E2_ON
  beq _wp_e2dead
  lda E2_DIR           ; move 1px/frame, bounce at the screen edges
  bne _wp_e2R
  lda E2_Xv
  cmp #16
  bcs _wp_e2L
  inc E2_DIR           ; hit the left edge -> turn around
  jmp _wp_e2show
_wp_e2L:
  dec E2_Xv
  jmp _wp_e2show
_wp_e2R:
  lda E2_Xv
  cmp #232
  bcs _wp_e2F
  inc E2_Xv
  jmp _wp_e2show
_wp_e2F:
  dec E2_DIR           ; hit the right edge -> turn around
_wp_e2show:
  lda #E2_Y
  sta $0210        ; enemy 2 +0 = Y (sprite slot 4)
  lda #TILE_ENEMY
  sta $0211        ; +1 = tile
  lda #%00000000
  sta $0212        ; +2 = attr
  lda E2_Xv
  sta $0213        ; +3 = X (live, moving)
  jmp _wp_bul
_wp_e2dead:
  dec E2_RT
  bne _wp_e2dexp         ; still respawning -> explosion or hide
  inc E2_ON              ; timer expired -> respawn
  jmp _wp_e2show
_wp_e2dexp:
  lda E2_ET
  beq _wp_e2hide         ; no burst active -> hide
  dec E2_ET
  lda E2_EY
  sta $0210        ; explosion +0 = Y
  lda E2_ET
  and #%00000010       ; flicker: swap burst frames every 2 ticks
  bne _wp_e2dexp2
  lda #TILE_EXPLO
  jmp _wp_e2dexp3
_wp_e2dexp2:
  lda #TILE_EXPLO2
_wp_e2dexp3:
  sta $0211        ; +1 = tile
  lda #%00000000
  sta $0212        ; +2 = attr
  lda E2_EX
  sta $0213        ; +3 = X
  jmp _wp_bul
_wp_e2hide:
  lda #$FF
  sta $0210        ; hide enemy 2 (Y=$FF)
_wp_bul:
  ; --- bullet: fire on A press, otherwise move up ---
  lda BUL_ON
  bne _wp_bmove
  lda PAD_EDGE
  and #%10000000        ; A just pressed?
  bne _wp_bfire
  jmp _wp_bhide         ; no bullet in flight -> make sure it stays hidden
                        ; (absolute: _wp_bhide fell out of near-branch range
                        ;  when the enemy-2 collision block moved it farther)
_wp_bfire:
  lda P_X
  sta BUL_X
  lda P_Y
  sec
  sbc #8
  sta BUL_Y
  inc BUL_ON
  jsr SfxShoot
  jmp _wp_bmove
_wp_bmove:
  sec
  lda BUL_Y
  sbc #2               ; move up 2px/frame
  bcs _wp_bkeep
  dec BUL_ON           ; flew off the top -> done
  jmp _wp_boam
_wp_bkeep:
  sta BUL_Y
_wp_boam:
  lda BUL_ON
  bne _wp_bdraw
  jmp _wp_bhide         ; flew off / gone -> hide (absolute: range)
_wp_bdraw:
  lda BUL_Y
  sta $0204        ; bullet +0 = Y
  lda #TILE_BULLET
  sta $0205        ; +1 = tile
  lda #%00000000
  sta $0206        ; +2 = attr
  lda BUL_X
  sta $0207        ; +3 = X
  ; --- collision: bullet vs enemy 1, else enemy 2 (8x8 boxes, carry-based) ---
  lda ENE_ON
  beq _wp_e2coll
  lda BUL_Y
  sec
  sbc E1_Yv              ; Y overlap: |BUL_Y - E1_Yv| < 8, carry-based (the
  bcc _wp_cyn            ; enemy can dive to a dynamic Y now)
  cmp #8
  bcs _wp_e2coll
  jmp _wp_cyok
_wp_cyn:
  lda E1_Yv
  sec
  sbc BUL_Y
  cmp #8
  bcs _wp_e2coll
_wp_cyok:
  ; X overlap: |BUL_X - ENE_Xv| < 8, carry-based (a moving enemy can put the
  ; true distance past 127, where the naive 8-bit subtract wraps — see EVE's
  ; touch-exploit lesson).  Carry set = BUL_X >= ENE_Xv.
  lda BUL_X
  sec
  sbc ENE_Xv
  bcc _wp_cxn
  cmp #8
  bcc _wp_cxok
  jmp _wp_e2coll
_wp_cxn:
  lda ENE_Xv
  sec
  sbc BUL_X
  cmp #8
  bcs _wp_e2coll
_wp_cxok:
  dec BUL_ON           ; hit: consume the bullet ...
  dec ENE_ON           ; ... destroy the target
  jsr SfxKill          ; ... death blip
  inc SCORE            ; ... and score a point
  jsr RenderScore      ; ... refresh the on-screen HUD
  jsr DifficultyUp     ; ... escalate the bomb threat
  jsr WaveTick         ; wave progression + wave-scaled respawn delay
  lda ENE_Xv           ; explosion at the target's spot ...
  sta EXP_X
  lda E1_Yv
  sta EXP_Y
  lda #14
  sta EXP_TIMER        ; ... burst for ~14 frames
  lda RESPAWN
  sta ETIMER           ; ... and it returns after the (wave-scaled) delay
  jmp _wp_done
; --- collision: bullet vs enemy 2 (independent row E2_Y, same 8x8 boxes) ---
_wp_e2coll:
  lda E2_ON
  beq _wp_done
  lda BUL_Y
  cmp #(E2_Y-7)
  bcc _wp_done
  cmp #(E2_Y+8)
  bcs _wp_done
  lda BUL_X
  sec
  sbc E2_Xv
  bcc _wp_e2xn
  cmp #8
  bcc _wp_e2xok
  jmp _wp_done
_wp_e2xn:
  lda E2_Xv
  sec
  sbc BUL_X
  cmp #8
  bcs _wp_done
_wp_e2xok:
  dec BUL_ON           ; hit enemy 2: same kill pipeline as enemy 1 ...
  dec E2_ON
  jsr SfxKill          ; ... death blip
  inc SCORE
  jsr RenderScore
  jsr DifficultyUp
  jsr WaveTick
  lda E2_Xv
  sta E2_EX            ; ... its own explosion ...
  lda #E2_Y
  sta E2_EY
  lda #14
  sta E2_ET
  lda RESPAWN
  sta E2_RT            ; ... and its own respawn countdown
  jmp _wp_done
_wp_bhide:
  lda #$FF
  sta $0204        ; hide bullet
_wp_done:
  rts

; ---- RenderScore: draw SCORE as 3 digits at nametable $202D-$202F ----
; (row 1, cols 13-15, top-center).  Preserves A/X/Y.  Digit tiles are
; TILE_DIG0+value (BG color index 3 = $3F03, set bright in RESET and never
; NMI-cycled).  The mid-frame $2006 write re-asserts the scroll latch after
; (rule 9).  Called from RESET (initial "000") and on every hit.
RenderScore:
  pha
  txa
  pha
  tya
  pha
  lda SCORE
  sta TMP                ; TMP = running remainder
  ldx #$00               ; X = hundreds (0-2)
_rs_h:
  cpx #$03
  beq _rs_hdone
  lda TMP
  cmp #100
  bcc _rs_hdone
  sec
  sbc #100
  sta TMP
  inx
  jmp _rs_h
_rs_hdone:
  ldy #$00               ; Y = tens (0-9)
_rs_t:
  cpy #$0A
  beq _rs_tdone
  lda TMP
  cmp #10
  bcc _rs_tdone
  sec
  sbc #10
  sta TMP
  iny
  jmp _rs_t
_rs_tdone:               ; X = hundreds, Y = tens, TMP = ones
  lda #$20
  sta PPUADDR
  lda #$2D
  sta PPUADDR            ; -> $202D (nametable row 1, col 13)
  txa
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; hundreds -> $202D
  tya
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; tens -> $202E (auto-increment)
  lda TMP
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; ones -> $202F (auto-increment)
  lda SCROLL_X           ; rule 9: re-assert the scroll latch
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---- BombTick: the invader drops a bomb; it falls; hitting the ship costs
;      one life.  Carry-based 8x8 collision (wrap-safe, same pattern as the
;      bullet).  Lives 0 -> game over (hide ship/enemy/bomb, freeze). ----
BombTick:
  lda BTIMER
  bne _bt_nodrop         ; drop timer still running
  ; timer hit 0: attempt a bomb drop
  lda BOMB_ON
  bne _bt_rearm          ; bomb already in flight — wait
  lda ENE_ON
  beq _bt_rearm          ; invader dead — no drop
  lda ENE_Xv
  sta BOMB_X             ; bomb starts directly beneath the invader
  lda E1_Yv
  clc
  adc #8
  sta BOMB_Y
  inc BOMB_ON
_bt_rearm:
  lda BINT               ; drop interval shrinks as score climbs
  sta BTIMER
  jmp _bt_move
_bt_nodrop:
  dec BTIMER
_bt_move:
  lda BOMB_ON
  bne _bt_moving        ; bomb in flight -> move it (near branch)
  jmp _bt_done          ; no bomb -> nothing to do (absolute jump)
_bt_moving:
  clc
  lda BOMB_Y
  adc BSPEED             ; fall BSPEED px/frame (rises with score)
  sta BOMB_Y
  cmp #240
  bcc _bt_oam
  dec BOMB_ON            ; fell off the bottom -> gone
_bt_oam:
  lda BOMB_ON
  beq _bt_hide
  lda BOMB_Y
  sta $020C        ; bomb +0 = Y (sprite 3)
  lda #TILE_BOMB
  sta $020D        ; +1 = tile
  lda #%00000000
  sta $020E        ; +2 = attr
  lda BOMB_X
  sta $020F        ; +3 = X
  ; --- invincible (just hit, blinking)?  the bomb passes through ---
  lda BLINK
  beq _bt_coll          ; vulnerable -> check the collision (near branch)
  jmp _bt_done          ; invincible -> skip it (absolute jump, any distance)
_bt_coll:
  ; --- bomb vs ship: |dx|<8 AND |dy|<8, carry-based (far exits = jmp) ---
  lda BOMB_X
  sec
  sbc P_X
  bcc _bc_xneg
  cmp #8
  bcc _bc_xok
  jmp _bt_done
_bc_xneg:
  lda P_X
  sec
  sbc BOMB_X
  cmp #8
  bcc _bc_xok
  jmp _bt_done
_bc_xok:
  lda BOMB_Y
  sec
  sbc P_Y
  bcc _bc_yneg
  cmp #8
  bcc _bc_yok
  jmp _bt_done
_bc_yneg:
  lda P_Y
  sec
  sbc BOMB_Y
  cmp #8
  bcc _bc_yok
  jmp _bt_done
_bc_yok:
  dec BOMB_ON            ; hit: consume the bomb ...
  dec LIVES              ; ... lose a life
  jsr SfxHit             ; ... damage buzz
  lda #90
  sta BLINK              ; ... grant invincibility frames
  jsr RenderLives        ; ... refresh the lives digit
  lda LIVES
  bne _bt_done
  ; lives == 0 -> game over: hide EVERY sprite, draw the game-over card, freeze
  lda #1
  sta GSTATE
  jsr SfxOver         ; game-over tone
  lda #$FF
  sta $0200        ; hide ship
  sta $0208        ; hide invader 1
  sta $020C        ; hide bomb
  sta $0210        ; hide invader 2
  jsr RenderGameOver
  jmp _bt_done
_bt_hide:
  lda #$FF
  sta $020C        ; hide bomb
_bt_done:
  rts

; ---- DifficultyUp: called after every point scored.  The invader escalates:
;      the bomb-drop interval shrinks (floor 40) and, every 4th point, bombs
;      fall 1px/frame faster (cap 5).  Pressure rises with the player's skill. ----
DifficultyUp:
  lda BINT
  sec
  sbc #5               ; BINT -= 5
  bcs _du_nb
  lda #40              ; safety (BINT>=40 so this never borrows)
_du_nb:
  cmp #40
  bcs _du_bint
  lda #40              ; floor — never drops faster than this
_du_bint:
  sta BINT
  lda SCORE
  and #3               ; every 4th point?  (SCORE a multiple of 4)
  bne _du_done
  lda BSPEED
  cmp #5
  bcs _du_done         ; already at max fall speed
  inc BSPEED
_du_done:
  rts

; ---- WaveTick: called on every kill (either invader).  Counts kills toward
;      the next wave; on wave-up it raises WAVE, shortens the respawn delay
;      (floor 30 frames) and refreshes the wave HUD.  The per-enemy respawn
;      timer (ETIMER / E2_RT) is set by the collision handlers, NOT here —
;      otherwise killing one invader would clobber the other's countdown. ----
WaveTick:
  dec WCTIMER
  bne _wt_done
  inc WAVE             ; every 5 kills -> next wave
  lda #5
  sta WCTIMER
  lda RESPAWN
  sec
  sbc #10              ; respawn 10 frames sooner ...
  bcs _wt_cmp
  lda #30              ; (defensive underflow clamp)
  jmp _wt_store
_wt_cmp:
  cmp #30
  bcs _wt_store        ; >= 30: keep the new value
  lda #30              ; < 30: clamp to the floor
_wt_store:
  sta RESPAWN
  jsr RenderWave
_wt_done:
  rts

; ---- RenderLives: draw LIVES as one digit at nametable $203C (row 1,
;      col 28, top-right).  Same discipline as RenderScore: digit tile,
;      scroll-latch restore (rule 9), preserves A/X/Y. ----
RenderLives:
  pha
  txa
  pha
  tya
  pha
  lda #$20
  sta PPUADDR
  lda #$3C
  sta PPUADDR            ; -> $203C
  lda LIVES
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; lives digit
  lda SCROLL_X           ; rule 9: re-assert the scroll latch
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---- RenderWave: draw WAVE as 3 digits at nametable $2022-$2024 (row 1,
;      cols 2-4, top-left).  Same discipline as RenderScore: digit tiles,
;      scroll-latch restore (rule 9), preserves A/X/Y. ----
RenderWave:
  pha
  txa
  pha
  tya
  pha
  lda WAVE
  sta TMP                ; TMP = running remainder
  ldx #$00               ; X = hundreds
_wv_h:
  cpx #$03
  beq _wv_hdone
  lda TMP
  cmp #100
  bcc _wv_hdone
  sec
  sbc #100
  sta TMP
  inx
  jmp _wv_h
_wv_hdone:
  ldy #$00               ; Y = tens
_wv_t:
  cpy #$0A
  beq _wv_tdone
  lda TMP
  cmp #10
  bcc _wv_tdone
  sec
  sbc #10
  sta TMP
  iny
  jmp _wv_t
_wv_tdone:               ; X = hundreds, Y = tens, TMP = ones
  lda #$20
  sta PPUADDR
  lda #$22
  sta PPUADDR            ; -> $2022 (row 1, col 2, top-left)
  txa
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; hundreds
  tya
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; tens (auto-increment)
  lda TMP
  clc
  adc #TILE_DIG0
  sta PPUDATA            ; ones (auto-increment)
  lda SCROLL_X           ; rule 9: re-assert the scroll latch
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---- RestartGame: A pressed on the game-over screen -> reset to play ----
RestartGame:
  lda #$00
  sta SCORE
  sta BUL_ON
  sta BOMB_ON
  lda #$03
  sta LIVES
  lda #$00
  sta GSTATE
  lda #$01
  sta ENE_ON
  lda #120
  sta ENE_Xv
  lda #$01
  sta ENE_DIR
  lda #ENE_Y
  sta E1_Yv
  lda #$00
  sta E1_DST
  lda #240
  sta E1_DTT
  lda #60
  sta BTIMER
  lda #2
  sta BSPEED        ; difficulty resets with the game
  lda #100
  sta BINT
  lda #$00
  sta BLINK
  sta EXP_TIMER     ; no stray explosion on restart
  lda #$01
  sta WAVE          ; wave 1
  lda #$05
  sta WCTIMER       ; 5 kills per wave
  lda #90
  sta RESPAWN       ; respawn delay resets with the game
  lda #E2_X0
  sta E2_Xv
  lda #$00
  sta E2_DIR
  lda #$01
  sta E2_ON
  lda #$00
  sta E2_RT
  sta E2_ET         ; no stray explosion on restart
  jsr RenderScore
  jsr RenderLives
  jsr RenderWave
  rts

; ---- RenderTitle: draw the title card — "DEFENDER" (row 12, cols 12-19) +
;      "PRESS START" (row 15, cols 10-20).  Letter tiles 16-24, BG color index 3
;      (stable bright).  Preserves A/X/Y; re-asserts the scroll latch (rule 9). ----
RenderTitle:
  pha
  txa
  pha
  tya
  pha
  lda #$21
  sta PPUADDR
  lda #$8C
  sta PPUADDR            ; -> $218C (row 12, col 12)
  ldx #$00
_rt1:
  lda TITLE_DEFENDER,x
  sta PPUDATA
  inx
  cpx #$08
  bne _rt1
  lda #$21
  sta PPUADDR
  lda #$EA
  sta PPUADDR            ; -> $21EA (row 15, col 10)
  ldx #$00
_rt2:
  lda TITLE_PRESS,x
  sta PPUDATA
  inx
  cpx #$0B
  bne _rt2
  lda SCROLL_X           ; rule 9: re-assert the scroll latch
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---- ClearTitle: blank the title-card cells (called on title -> play so the
;      text does not linger over the gameplay).  Same discipline as RenderTitle. ----
ClearTitle:
  pha
  txa
  pha
  tya
  pha
  lda #$21
  sta PPUADDR
  lda #$8C
  sta PPUADDR
  ldx #$08
_ct1:
  lda #TILE_BLANK
  sta PPUDATA
  dex
  bne _ct1
  lda #$21
  sta PPUADDR
  lda #$EA
  sta PPUADDR
  ldx #$0B
_ct2:
  lda #TILE_BLANK
  sta PPUDATA
  dex
  bne _ct2
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---- RenderGameOver: draw the game-over card — "GAME OVER" (row 12, cols
;      11-19) + "PRESS A" (row 15, cols 12-18).  Mirrors RenderTitle;
;      preserves A/X/Y; re-asserts the scroll latch (rule 9). ----
RenderGameOver:
  pha
  txa
  pha
  tya
  pha
  lda #$21
  sta PPUADDR
  lda #$8B
  sta PPUADDR            ; -> $218B (row 12, col 11)
  ldx #$00
_rgo1:
  lda TITLE_GOVER,x
  sta PPUDATA
  inx
  cpx #$09
  bne _rgo1
  lda #$21
  sta PPUADDR
  lda #$EC
  sta PPUADDR            ; -> $21EC (row 15, col 12)
  ldx #$00
_rgo2:
  lda TITLE_PRESSA,x
  sta PPUDATA
  inx
  cpx #$07
  bne _rgo2
  lda SCROLL_X           ; rule 9: re-assert the scroll latch
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---- ClearGameOver: blank the game-over card cells (called on restart so the
;      text does not linger over gameplay).  Same discipline as ClearTitle. ----
ClearGameOver:
  pha
  txa
  pha
  tya
  pha
  lda #$21
  sta PPUADDR
  lda #$8B
  sta PPUADDR
  ldx #$09
_cgo1:
  lda #TILE_BLANK
  sta PPUDATA
  dex
  bne _cgo1
  lda #$21
  sta PPUADDR
  lda #$EC
  sta PPUADDR
  ldx #$07
_cgo2:
  lda #TILE_BLANK
  sta PPUDATA
  dex
  bne _cgo2
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  pla
  tay
  pla
  tax
  pla
  rts

; ---------------------------------------------------------------------------
; APU sound effects (pulse 1).  $4000=%1001_1111: 50% duty, length runs,
; constant volume, vol=***  $4001=$08: sweep off.  $4002=freq-lo,
; $4003=(len-idx<<3)|freq-hi;  freq = 111860.795/(curfreq+1).  Recipes copied
; from runner.nes (FCEUX sound.get()-verified).  nesemu ignores $4000-$4017,
; so these are code-safety-verified on nesemu + actual audio on FCEUX.
; ---------------------------------------------------------------------------
SfxShoot:                   ; fire: high blip ~880 Hz, short
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$7E                 ; curfreq=$7E -> ~881 Hz
  sta $4002
  lda #$10                 ; length idx 2, freq-hi 0
  sta $4003
  rts

SfxKill:                    ; enemy death: mid blip ~660 Hz
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A9                 ; curfreq=$A9 -> ~658 Hz
  sta $4002
  lda #$10
  sta $4003
  rts

SfxHit:                     ; player hit: low buzz ~200 Hz
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$2E                 ; curfreq=$22E -> ~200 Hz
  sta $4002
  lda #$12
  sta $4003
  rts

SfxOver:                    ; game over: low tone ~120 Hz, longer
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A3                 ; curfreq=$3A3 -> ~120 Hz
  sta $4002
  lda #$23
  sta $4003
  rts

; ---- DiveTick: enemy-1 dive state machine.  0=patrol (count down E1_DTT),
;      1=diving-down (E1_Yv rises to the dive depth), 2=returning (E1_Yv back
;      to ENE_Y).  Called every frame the enemy is alive; only Y changes, the X
;      oscillation is untouched.  Shallow enough (depth 88) that it never
;      overlaps the ship at Y=112 — the threat is the lower bomb drops. ----
DiveTick:
  lda E1_DST
  bne _dt_active
  dec E1_DTT             ; patrol: count down to the next dive
  bne _dt_done
  inc E1_DST             ; timer hit 0 -> start diving
  rts
_dt_active:
  cmp #$01
  bne _dt_return         ; state 2 -> returning
  inc E1_Yv              ; state 1: descend 1px/frame
  lda E1_Yv
  cmp #88                ; dive depth (stays above the ship at Y=112)
  bcs _dt_turn           ; reached it -> turn around
  rts
_dt_turn:
  inc E1_DST             ; 1 -> 2 (returning)
  rts
_dt_return:
  dec E1_Yv              ; state 2: climb 1px/frame
  lda E1_Yv              ; cmp needs E1_Yv in A — dec decrements memory only
  cmp #ENE_Y
  bcs _dt_done           ; still above the patrol row -> keep climbing
  lda #ENE_Y
  sta E1_Yv              ; clamp to the patrol row
  lda #$00
  sta E1_DST             ; back to patrol
  lda #240
  sta E1_DTT             ; reload the dive interval
  rts
_dt_done:
  rts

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
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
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
  inc COLORIDX           ; fan-out output: advance the palette cycle
  lda COLORIDX
  and #$0F
  tay
  jsr SetPalCycle        ; border color demo driven by the timer, not FRAME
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

IRQ:
  rti

; ============================================================================
; Data (lives in PRG ROM)
; ============================================================================
.segment "RODATA"

; 16 master-palette INDICES for the border color cycle (rule 2):
; red -> orange -> yellow -> green -> teal -> blue -> purple -> pink.
; Verified against FCEUX's default NTSC palette (palettes.h "pal palette[512]").
PAL_CYCLE: .byte $06,$16,$17,$27,$18,$0A,$1A,$1C,$11,$21,$22,$13,$03,$14,$25,$26

; title-screen text: "DEFENDER" (row 12) + "PRESS START" (row 15, blank = space)
TITLE_DEFENDER: .byte TILE_D,TILE_E,TILE_F,TILE_E,TILE_N,TILE_D,TILE_E,TILE_R
TITLE_PRESS:    .byte TILE_P,TILE_R,TILE_E,TILE_S,TILE_S,TILE_BLANK,TILE_S,TILE_T,TILE_A,TILE_R,TILE_T
; game-over card text: "GAME OVER" (row 12) + "PRESS A" (row 15)
TITLE_GOVER:    .byte TILE_G,TILE_A,TILE_M,TILE_E,TILE_BLANK,TILE_O,TILE_V,TILE_E,TILE_R
TITLE_PRESSA:   .byte TILE_P,TILE_R,TILE_E,TILE_S,TILE_S,TILE_BLANK,TILE_A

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

; tile 2: player ship — color 3 (BOTH planes = the shape -> bright sprite-palette
;      color3).  Rows top->bottom:
;        ...##...  ..####..  .######.  ########  ########  .######.  ..#..#..  ........
  .byte $18,$3C, $7E,$FF, $FF,$7E, $24,$00   ; plane0
  .byte $18,$3C, $7E,$FF, $FF,$7E, $24,$00   ; plane1

; tile 3: bullet — small bright shot (color 3), center 2px on rows 2-5
  .byte $00,$00, $18,$18, $18,$18, $00,$00   ; plane0
  .byte $00,$00, $18,$18, $18,$18, $00,$00   ; plane1

; tile 4: enemy target — classic space-invader shape (color 3)
  .byte $24,$24, $7E,$DB, $FF,$99, $DB,$24   ; plane0
  .byte $24,$24, $7E,$DB, $FF,$99, $DB,$24   ; plane1

; tiles 5-14: score digits 0-9 (5x7 font, plane0=plane1 -> BG color index 3,
;      which RESET sets to $27 and the NMI never cycles, so the score is stable)
; digit 0
  .byte $70,$88, $98,$A8, $C8,$88, $70,$00   ; plane0
  .byte $70,$88, $98,$A8, $C8,$88, $70,$00   ; plane1
; digit 1
  .byte $20,$60, $20,$20, $20,$20, $70,$00   ; plane0
  .byte $20,$60, $20,$20, $20,$20, $70,$00   ; plane1
; digit 2
  .byte $70,$88, $08,$30, $40,$80, $F8,$00   ; plane0
  .byte $70,$88, $08,$30, $40,$80, $F8,$00   ; plane1
; digit 3
  .byte $F8,$10, $20,$10, $08,$88, $70,$00   ; plane0
  .byte $F8,$10, $20,$10, $08,$88, $70,$00   ; plane1
; digit 4
  .byte $10,$30, $50,$90, $F8,$10, $10,$00   ; plane0
  .byte $10,$30, $50,$90, $F8,$10, $10,$00   ; plane1
; digit 5
  .byte $F8,$80, $F0,$08, $08,$88, $70,$00   ; plane0
  .byte $F8,$80, $F0,$08, $08,$88, $70,$00   ; plane1
; digit 6
  .byte $30,$40, $80,$F0, $88,$88, $70,$00   ; plane0
  .byte $30,$40, $80,$F0, $88,$88, $70,$00   ; plane1
; digit 7
  .byte $F8,$08, $10,$20, $40,$40, $40,$00   ; plane0
  .byte $F8,$08, $10,$20, $40,$40, $40,$00   ; plane1
; digit 8
  .byte $70,$88, $88,$70, $88,$88, $70,$00   ; plane0
  .byte $70,$88, $88,$70, $88,$88, $70,$00   ; plane1
; digit 9
  .byte $70,$88, $88,$78, $08,$10, $60,$00   ; plane0
  .byte $70,$88, $88,$78, $08,$10, $60,$00   ; plane1

; tile 15: enemy bomb — small blob (color 3), drops from the invader
  .byte $00,$3C, $7E,$7E, $7E,$3C, $00,$00   ; plane0
  .byte $00,$3C, $7E,$7E, $7E,$3C, $00,$00   ; plane1

; tiles 16-24: title-screen letters D E F N R P S T A (7x7 font, plane0=plane1
;      -> BG color index 3, the same stable bright as the score digits)
; letter D
  .byte $7C,$42,$41,$41,$41,$42,$7C,$00   ; plane0
  .byte $7C,$42,$41,$41,$41,$42,$7C,$00   ; plane1
; letter E
  .byte $7F,$40,$40,$7E,$40,$40,$7F,$00   ; plane0
  .byte $7F,$40,$40,$7E,$40,$40,$7F,$00   ; plane1
; letter F
  .byte $7F,$40,$40,$7E,$40,$40,$40,$00   ; plane0
  .byte $7F,$40,$40,$7E,$40,$40,$40,$00   ; plane1
; letter N
  .byte $41,$61,$51,$49,$45,$43,$41,$00   ; plane0
  .byte $41,$61,$51,$49,$45,$43,$41,$00   ; plane1
; letter R
  .byte $7C,$42,$42,$7C,$48,$44,$42,$00   ; plane0
  .byte $7C,$42,$42,$7C,$48,$44,$42,$00   ; plane1
; letter P
  .byte $7C,$42,$42,$7C,$40,$40,$40,$00   ; plane0
  .byte $7C,$42,$42,$7C,$40,$40,$40,$00   ; plane1
; letter S
  .byte $3F,$60,$60,$3E,$03,$03,$7E,$00   ; plane0
  .byte $3F,$60,$60,$3E,$03,$03,$7E,$00   ; plane1
; letter T
  .byte $7F,$08,$08,$08,$08,$08,$08,$00   ; plane0
  .byte $7F,$08,$08,$08,$08,$08,$08,$00   ; plane1
; letter A
  .byte $3E,$41,$41,$7F,$41,$41,$41,$00   ; plane0
  .byte $3E,$41,$41,$7F,$41,$41,$41,$00   ; plane1

; tiles 25-26: enemy-death explosion — two bursts alternating for a flicker.
;      plane0=plane1 -> color 3 = white sprite flash (sprite palette 0 color3).
; tile 25 (TILE_EXPLO): big starburst
;   X..XX..X  .X.XX.X.  ..XXXX..  ########  ########  ..XXXX..  .X.XX.X.  X..XX..X
  .byte $99,$66, $3C,$FF, $FF,$3C, $66,$99   ; plane0
  .byte $99,$66, $3C,$FF, $FF,$3C, $66,$99   ; plane1
; tile 26 (TILE_EXPLO2): small burst
;   ........  ..X..X..  .X.XX.X.  ..XXXX..  ..XXXX..  .X.XX.X.  ..X..X..  ........
  .byte $00,$24, $66,$3C, $3C,$66, $24,$00   ; plane0
  .byte $00,$24, $66,$3C, $3C,$66, $24,$00   ; plane1

; tiles 27-30: game-over letters G M O V (7x7 font, plane0=plane1 -> BG color
;      index 3, the same stable bright as the title letters)
; letter G
  .byte $3E,$41, $40,$4F, $41,$41, $3E,$00   ; plane0
  .byte $3E,$41, $40,$4F, $41,$41, $3E,$00   ; plane1
; letter M
  .byte $41,$63, $55,$49, $41,$41, $41,$00   ; plane0
  .byte $41,$63, $55,$49, $41,$41, $41,$00   ; plane1
; letter O
  .byte $3E,$41, $41,$41, $41,$41, $3E,$00   ; plane0
  .byte $3E,$41, $41,$41, $41,$41, $3E,$00   ; plane1
; letter V
  .byte $41,$41, $41,$22, $22,$14, $08,$00   ; plane0
  .byte $41,$41, $41,$22, $22,$14, $08,$00   ; plane1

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