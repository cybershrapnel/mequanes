; ============================================================================
; mequanes BREAKOUT (from template) — minimal, correct, verified NES ROM framework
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
TILE_BLOCK   = $04     ; breakout: a brick (solid color-3 square)

; ---- zero-page variables (nes.cfg places ZEROPAGE at $0002; $00/$01 unused) ----
; Budget: nes.cfg ZEROPAGE = $0002 size $001A (26 bytes).  Currently 25 used.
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
PADDLE_X:  .res 1     ; breakout: paddle X (mirrored into OAM shadow $0203)
BALL_X:   .res 1     ; breakout: ball X position
BALL_Y:   .res 1     ; breakout: ball Y position
BALL_DIRX: .res 1    ; breakout: ball X direction (0=right 1=left)
BALL_DIRY: .res 1    ; breakout: ball Y direction (0=down 1=up)
SCORE:     .res 1    ; breakout: bricks broken (HUD display lands in a later step)
REMOVE_PENDING: .res 1 ; breakout: 1 = the NMI must blank a broken brick's cell
RMV_LO:    .res 1    ; breakout: low byte of the cell address to blank (hi is always $20)
LIVES:     .res 1    ; breakout v5: lives remaining (starts at 3)
GAME_OVER: .res 1    ; breakout v5: 1 = out of lives, the MAIN loop freezes all game logic
WIN:       .res 1    ; breakout v6: 1 = all 96 bricks cleared, the MAIN loop freezes (you win)
HUD_DIRTY: .res 1    ; breakout v7: 1 = the NMI must re-draw the score HUD (vblank-safe)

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

  ; APU: silence + inhibit the frame-counter IRQ (level-triggered on real HW)
  lda #$00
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
  lda #%00011110       ; BG + SPRITES on (bit4) + left columns — the paddle needs this
  sta PPUMASK_M        ; pattern 11: first NMI after cli turns rendering on

  ; fill $0200-$02FF with $FF, then DMA it into OAM (every unused sprite Y=255
  ; = off-screen; a $00 fill would leave tile-0 sprites drawing at the top-left)
  ldx #$00
  lda #$FF
_zero_oam_src:
  sta $0200,x
  inx
  bne _zero_oam_src        ; 256 stores (X wraps $FF -> $00)
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA

  ; ---- breakout: the paddle = OAM sprite 0, near the bottom, centered ----
  lda #200                 ; Y (8x8 sprite lands around screen rows 201-208)
  sta $0200
  lda #2                   ; tile 2 = the paddle tile
  sta $0201
  lda #$00                 ; attr: sprite palette 0, no flips
  sta $0202
  lda #120                 ; X: start centered
  sta $0203
  sta PADDLE_X             ; mirror into ZP for the move logic

  ; ---- breakout: the ball = OAM sprite 1, starts upper-center, drifts down-right ----
  lda #60                  ; Y start
  sta $0204                ; OAM y
  sta BALL_Y
  lda #3                   ; tile 3 = the ball
  sta $0205
  lda #$00                 ; attr: sprite palette 0
  sta $0206
  lda #120                 ; X start
  sta $0207                ; OAM x
  sta BALL_X
  lda #$00
  sta BALL_DIRX            ; 0 = right
  sta BALL_DIRY            ; 0 = down

  ; ---- breakout v5: lives + game-over state ----
  lda #3
  sta LIVES                ; 3 lives to start
  lda #$00
  sta GAME_OVER            ; the game is running
  sta WIN                  ; and not yet won
  sta SCORE                ; and no bricks broken yet
  lda #$01
  sta HUD_DIRTY            ; breakout v7: draw the score HUD on the first NMI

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
  ;   color3 = $27 teal (the brick wall).  Palettes 1..3 would be at +4 bytes each; the
  ;   attribute table below is all-zero so everything uses palette 0.
  lda #$3F
  sta PPUADDR
  lda #$01
  sta PPUADDR
  lda #$16
  sta PPUDATA
  lda #$06
  sta PPUDATA
  lda #$27          ; color3 = teal -> the brick wall (stable; the NMI only cycles color1)
  sta PPUDATA

  ; ---- sprite palette 0: color1 = the paddle (white $30) ----
  ; $3F10 = color0 (sprite color0 is transparent), $3F11 = color1 (paddle body)
  lda #$3F
  sta PPUADDR
  lda #$10
  sta PPUADDR
  lda #$0F
  sta PPUDATA        ; color0 = black (unused; sprite color0 never draws)
  lda #$30
  sta PPUDATA        ; color1 = white -> the paddle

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

  ; ---- breakout: the brick wall (rows 3-6, cols 4-27) ----
  ; Draw a brick tile into each wall cell of the nametable, then mark the same
  ; cells alive (1) in the RAM array at $0300 (index = row*32+col; wall indices
  ; 100..219).  The array is the collision source of truth — reading the
  ; nametable mid-frame would fight the T latch (rule 9).
  lda #$20
  sta TMP2
  lda #$64             ; row 3, col 4 -> $2000 + 3*32 + 4 = $2064
  sta TMP
  ldx #4               ; 4 rows (3,4,5,6)
_wall_row:
  lda TMP2
  sta PPUADDR
  lda TMP
  sta PPUADDR
  ldy #24              ; 24 columns (4..27)
_wall_col:
  lda #TILE_BLOCK
  sta PPUDATA
  dey
  bne _wall_col
  clc
  lda TMP
  adc #32              ; next row = +32 nametable cells
  sta TMP
  lda TMP2
  adc #0
  sta TMP2
  dex
  bne _wall_row
  ; mark the wall cells alive in the array (independent loop; TMP/TMP2 reused)
  lda #3
  sta TMP              ; row
_wall_arow:
  lda #4
  sta TMP2             ; col
_wall_acol:
  lda TMP
  asl a
  asl a
  asl a
  asl a
  asl a                ; A = row*32
  clc
  adc TMP2             ; A = row*32 + col
  tax
  lda #$01
  sta $0300,x          ; array[index] = alive
  inc TMP2
  lda TMP2
  cmp #28
  bne _wall_acol
  inc TMP
  lda TMP
  cmp #7
  bne _wall_arow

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
  ; === GAME LOGIC HOOK ===
  ; Runs once per frame, after the NMI has sampled input for this frame.
  ;   input:   PAD_STATE = held buttons, PAD_EDGE = just pressed (pattern 13)
  ;   timing:  MTIMER/COLORIDX fan-out (pattern 14); FRAME = NMI body count
  ;   PPU:     write PPUCTRL_M/PPUMASK_M/SCROLL_X/Y and the NMI applies them
  ;            (pattern 11); nametable/OAM-shadow data prep is fine here —
  ;            the NMI DMAs OAM every frame.
  lda GAME_OVER            ; breakout v5: out of lives -> freeze all game logic
  bne _main_frozen
  lda WIN                  ; breakout v6: all bricks cleared -> freeze (you win)
  bne _main_frozen
  jsr UpdatePaddle         ; breakout: move the paddle from PAD_STATE
  jsr MoveBall             ; breakout: move + bounce the ball
  jsr PaddleBounce         ; breakout: the ball bounces off the paddle
  jsr CheckBricks          ; breakout: the ball breaks bricks
_main_frozen:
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

; ---- breakout: move the paddle with the D-pad, clamped to the screen ----
; PAD_STATE bit0=Right bit1=Left (pattern 13).  2px/frame, clamped 0..248.
; The new X is mirrored into the OAM shadow ($0203); the NMI DMAs it.
UpdatePaddle:
  lda PAD_STATE
  and #%00000011
  beq _up_done             ; no horizontal input this frame
  cmp #%00000001           ; bit0 = Right held?
  bne _up_left
  clc
  lda PADDLE_X
  adc #2                   ; move right
  cmp #248
  bcc _up_store
  lda #248                 ; clamp at the right edge
  jmp _up_store
_up_left:
  sec
  lda PADDLE_X
  sbc #2                   ; move left
  bcs _up_store            ; no borrow -> still >= 2, fine
  lda #$00                 ; borrow -> clamp at the left edge
_up_store:
  sta PADDLE_X
  sta $0203                ; OAM shadow X
_up_done:
  rts

; ---- breakout: move the ball, bounce off the 4 walls (direction flags) ----
; BALL_DIRX: 0=right 1=left.  BALL_DIRY: 0=down 1=up.  1px/frame.
; Bounds keep the 8px ball on screen: X 0..247, Y 0..231.  On a wall hit the
; direction flips (the ball pauses 1 frame at the wall, then reverses).
MoveBall:
  ; --- X axis ---
  lda BALL_DIRX
  bne _mb_xl
_mb_xr:
  lda BALL_X
  cmp #247
  bcc _mb_xrm
  inc BALL_DIRX            ; right wall -> face left
  jmp _mb_y
_mb_xrm:
  inc BALL_X
  jmp _mb_y
_mb_xl:
  lda BALL_X
  beq _mb_xlf
  dec BALL_X
  jmp _mb_y
_mb_xlf:
  dec BALL_DIRX            ; left wall -> face right
_mb_y:
  ; --- Y axis ---
  lda BALL_DIRY
  bne _mb_yu
_mb_yd:
  lda BALL_Y
  cmp #231
  bcc _mb_ydm
  jsr HandleMiss           ; breakout v5: the ball hit the floor -> a MISS (lose a life)
  jmp _mb_cmt
_mb_ydm:
  inc BALL_Y
  jmp _mb_cmt
_mb_yu:
  lda BALL_Y
  beq _mb_yuf
  dec BALL_Y
  jmp _mb_cmt
_mb_yuf:
  dec BALL_DIRY            ; top wall -> face down
_mb_cmt:
  lda BALL_Y
  sta $0204                ; OAM shadow y (the NMI DMAs it)
  lda BALL_X
  sta $0207                ; OAM shadow x
  rts

; ---- breakout: the ball bounces off the paddle (the core Breakout interaction) ----
; Only a DESCENDING ball is caught (BALL_DIRY=0 = down).  Trigger: the ball's
; bottom reaches the paddle's top (BALL_Y >= 192) AND the 8px ball overlaps the
; 8px paddle in X (|BALL_X - PADDLE_X| < 8).  A miss falls through to the bottom
; wall (a safety net until lives land).  The +7 overlap math can't overflow:
; X is clamped 0..248, so +7 stays <= 255.
PaddleBounce:
  lda BALL_DIRY
  bne _pb_done             ; ascending — the paddle only catches descents
  lda BALL_Y
  cmp #192
  bcc _pb_done             ; still above the paddle zone
  clc
  lda BALL_X
  adc #7
  cmp PADDLE_X
  bcc _pb_done             ; ball entirely left of the paddle
  clc
  lda PADDLE_X
  adc #7
  cmp BALL_X
  bcc _pb_done             ; paddle entirely left of the ball
  lda #$01
  sta BALL_DIRY            ; overlap while descending -> face up (bounce)
_pb_done:
  rts

; ---- breakout v5: the ball hit the floor = a MISS (lose a life) ----
; Called from MoveBall when a descending ball reaches the bottom (BALL_Y >= 231).
; Decrement LIVES; if any remain, respawn the ball at the start (upper-center,
; down-right).  At zero lives, set GAME_OVER — the MAIN loop then freezes all
; game logic (the ball stays put).  Only touches ZP, so no PPU/T-latch concern.
HandleMiss:
  dec LIVES
  bne _hm_respawn          ; still has lives -> respawn
  lda #$01
  sta GAME_OVER            ; out of lives -> game over (MAIN freezes)
  rts
_hm_respawn:
  lda #60
  sta BALL_Y               ; respawn upper-center
  lda #120
  sta BALL_X
  lda #$00
  sta BALL_DIRX            ; down-right again
  sta BALL_DIRY
  rts

; ---- breakout: the ball breaks bricks (the goal of the game) ----
; Look up the nametable cell the ball's center is in.  If it is a wall cell
; (rows 3-6, cols 4-27) whose brick is still alive (array=1), kill it, queue the
; blank for the NMI, bounce the ball (flip vertical direction), and score.  The
; RAM array at $0300 — not the nametable — is the source of truth, so there are
; no mid-frame $2006/$2007 reads here.
CheckBricks:
  lda BALL_X               ; col = (BALL_X+4) >> 3
  clc
  adc #4
  lsr a
  lsr a
  lsr a
  tay                      ; Y = col
  lda BALL_Y               ; row = (BALL_Y+5) >> 3  (+1 sprite offset, +4 to center)
  clc
  adc #5
  lsr a
  lsr a
  lsr a
  tax                      ; X = row
  cpx #3
  bcc _cb_done             ; row < 3  -> above the wall
  cpx #7
  bcs _cb_done             ; row >= 7 -> below the wall
  cpy #4
  bcc _cb_done             ; col < 4
  cpy #28
  bcs _cb_done             ; col >= 28
  txa                      ; index = row*32 + col
  asl a
  asl a
  asl a
  asl a
  asl a
  sta TMP
  tya
  clc
  adc TMP                  ; A = index
  tax
  lda $0300,x              ; is this brick alive?
  beq _cb_done             ; already broken -> nothing to do
  lda #$00
  sta $0300,x              ; kill it
  txa
  sta RMV_LO               ; queue the blank (the NMI writes $20:RMV_LO)
  lda #$01
  sta REMOVE_PENDING
  lda BALL_DIRY
  eor #$01
  sta BALL_DIRY            ; bounce: flip the vertical direction
  inc SCORE
  lda #$01
  sta HUD_DIRTY            ; breakout v7: the score display must be re-drawn
  lda SCORE                ; breakout v6: all 96 bricks cleared?
  cmp #96
  bcc _cb_done             ; not yet -> keep playing
  lda #$01
  sta WIN                  ; yes -> you win (MAIN freezes next frame)
_cb_done:
  rts

; ---- breakout v7: RenderScore ----
; Draw SCORE as two digits (tens, ones) into nametable row 1, columns 15-16
; ($202F / $2030).  SCORE is 0..96 so it always fits in two digits.  Called from
; the NMI only (vblank), so the $2006/$2007 writes are T-latch safe.  A digit's
; CHR tile is 5 + its value (tiles 5..14 are '0'..'9').  Clobbers A/TMP/TMP2.
RenderScore:
  lda #$00
  sta TMP                  ; TMP = tens (how many times 10 fits into SCORE)
  lda SCORE
_rs_tens:
  cmp #10
  bcc _rs_ones             ; SCORE < 10 -> the remainder is just the ones digit
  sbc #10                  ; peel off one ten
  inc TMP
  jmp _rs_tens
_rs_ones:
  sta TMP2                 ; TMP2 = ones digit
  lda #$20
  sta PPUADDR              ; point at nametable $20..
  lda #$2F
  sta PPUADDR              ; row 1, col 15 = $202F
  lda TMP
  clc
  adc #5                   ; tile = 5 + tens
  sta PPUDATA              ; draw tens (addr auto-increments to $2030)
  lda TMP2
  clc
  adc #5                   ; tile = 5 + ones
  sta PPUDATA              ; draw ones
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
  ; --- breakout: blank a broken brick's nametable cell (queued by CheckBricks).
  ;     Done here (vblank) so the mid-frame main loop never touches $2006/$2007
  ;     (rule 9).  Only one brick is queued per frame — the ball moves 1px/frame. ---
  lda REMOVE_PENDING
  beq _nmi_nobrick
  lda #$20
  sta PPUADDR
  lda RMV_LO
  sta PPUADDR
  lda #TILE_BLANK
  sta PPUDATA
  lda #$00
  sta REMOVE_PENDING
_nmi_nobrick:
  ; --- breakout v7: re-draw the score HUD if it changed (queued by CheckBricks) ---
  ;     vblank-safe: these $2006/$2007 writes don't fight the T latch.  RenderScore
  ;     only runs on a frame where the score actually changed.
  lda HUD_DIRTY
  beq _nmi_nohud
  jsr RenderScore
  lda #$00
  sta HUD_DIRTY
_nmi_nohud:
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

; tile 2: the paddle (solid color-1 bar: plane0 all on, plane1 all off)
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 3: the ball (color-1 disc: plane0 = the rounded rows, plane1 off)
  .byte $3C,$7E, $FF,$FF, $FF,$FF, $7E,$3C
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 4: the brick — a 6x6 color-3 block with a 1px TRANSPARENT border, so
;   adjacent bricks read as individual blocks (a 2px black gap between them)
;   instead of fusing into a solid bar.  plane0 = plane1 = the 6x6 pattern, so
;   the block is color index 3 and the border is color 0 (shows the black BG).
;   $7E = 01111110 -> bits 6..1 set = a 6px-wide run; rows 0 and 7 stay $00.
  .byte $00,$7E, $7E,$7E, $7E,$7E, $7E,$00
  .byte $00,$7E, $7E,$7E, $7E,$7E, $7E,$00

; tiles 5-14: the digits 0-9 (a 5x7 font, color index 3) for the score HUD.
;   plane0 = plane1 = the glyph row (shifted left 2) -> color index 3 (teal);
;   the blank padding is color 0.  Row 7 is always blank.  A digit's tile index
;   is 5 + its value (so '7' is tile 12).
; tile 5: digit '0'
  .byte $38,$38,$44,$44
  .byte $44,$44,$44,$44
  .byte $44,$44,$44,$44
  .byte $38,$38,$00,$00
; tile 6: digit '1'
  .byte $10,$10,$30,$30
  .byte $10,$10,$10,$10
  .byte $10,$10,$10,$10
  .byte $38,$38,$00,$00
; tile 7: digit '2'
  .byte $38,$38,$44,$44
  .byte $04,$04,$08,$08
  .byte $10,$10,$20,$20
  .byte $7C,$7C,$00,$00
; tile 8: digit '3'
  .byte $38,$38,$44,$44
  .byte $04,$04,$18,$18
  .byte $04,$04,$44,$44
  .byte $38,$38,$00,$00
; tile 9: digit '4'
  .byte $08,$08,$18,$18
  .byte $28,$28,$48,$48
  .byte $7C,$7C,$08,$08
  .byte $08,$08,$00,$00
; tile 10: digit '5'
  .byte $7C,$7C,$40,$40
  .byte $78,$78,$04,$04
  .byte $04,$04,$44,$44
  .byte $38,$38,$00,$00
; tile 11: digit '6'
  .byte $38,$38,$44,$44
  .byte $40,$40,$78,$78
  .byte $44,$44,$44,$44
  .byte $38,$38,$00,$00
; tile 12: digit '7'
  .byte $7C,$7C,$04,$04
  .byte $08,$08,$10,$10
  .byte $10,$10,$10,$10
  .byte $10,$10,$00,$00
; tile 13: digit '8'
  .byte $38,$38,$44,$44
  .byte $44,$44,$38,$38
  .byte $44,$44,$44,$44
  .byte $38,$38,$00,$00
; tile 14: digit '9'
  .byte $38,$38,$44,$44
  .byte $44,$44,$3C,$3C
  .byte $04,$04,$44,$44
  .byte $38,$38,$00,$00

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