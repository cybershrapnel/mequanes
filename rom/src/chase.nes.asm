; ============================================================================
; mequanes CHASE (from template) — minimal, correct, verified NES ROM framework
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
;  12. FRAME-PACING GATE.  NMI sets GATE=$00 when it runs its body; the main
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
TILE_WALL    = $03
TILE_DOT     = $04
DOTRM_FLAG   = $0300   ; v2c: main loop flags a dot; NMI blanks it
DOTRM_LO     = $0301   ; nametable cell lo ($2000 + T_Y*32 + T_X)
DOTRM_HI     = $0302   ; nametable cell hi
; ---- CHASE v3: enemy state (free RAM $0303+; the ZEROPAGE segment is full) ----
E_X       = $0303   ; enemy pixel X
E_Y       = $0304   ; enemy pixel Y
ET_X      = $0305   ; enemy target tile col
ET_Y      = $0306   ; enemy target tile row
E_DIR     = $0307   ; enemy direction (0=stop 1=R 2=L 3=D 4=U)
E_BEST    = $0308   ; AI: best (lowest) distance found so far
E_BESTDIR = $0309   ; AI: direction that gives E_BEST
E_ROW     = $030A   ; AI scratch: candidate tile row
E_COL     = $030B   ; AI scratch: candidate tile col
E_TMPDIR  = $030C   ; AI scratch: direction under test
E_D1      = $030D   ; AI scratch: |dx|
GAME_OVER = $030E   ; v3c: set when the enemy catches the player
E_LAST      = $030F   ; v3d: direction of the enemy's last move (0=none)
E_ALLOW_REV = $0310   ; v3d: 1 = U-turns allowed in this scan (pass 2)
DOTS_LO   = $0311   ; v4: dots remaining (16-bit lo/hi)
DOTS_HI   = $0312
WIN_FLAG  = $0313   ; v4: set when the last dot is eaten
DOTMAP    = $0400   ; v4: 960B map, 1=dot present, 0=wall or eaten
DIG_BASE  = $05      ; v6: digit glyphs = CHR tiles 5..14 (0..9)
SCORE_LO  = $0314    ; v6: score = dots eaten x 10 (16-bit)
SCORE_HI  = $0315
HUDQ      = $0316    ; v6: 4 queued digit tile indices for the NMI
HUD_FLAG  = $031A
HUD_TLO   = $031B    ; v6: conversion scratch (remainder + digit)
HUD_THI   = $031C
HUD_DIG   = $031D
SFX_SEQ   = $031E    ; v7: win-jingle sequencer (1 = note 1 on, note 2 pending)
SFX_T     = $031F    ; v7: frames until note 2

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
; --- CHASE v1: player ---
P_X:       .res 1     ; player sprite X (screen px)
P_Y:       .res 1     ; player sprite Y (screen px)
; --- CHASE v2: maze nametable render cursor (16-bit pointer into NT_DATA) ---
MZPTR:     .res 2     ; lo/hi for the sequential 32x30 render at RESET
; --- CHASE v2b: corridor movement + wall collision ---
T_X:       .res 1     ; target tile col (player walks toward T_X*8, T_Y*8)
T_Y:       .res 1     ; target tile row
P_DIR:     .res 1     ; current direction (0=stop 1=R 2=L 3=D 4=U)
P_WANT:    .res 1     ; direction held this frame (decoded from PAD_STATE)
CL_PTR:    .res 2     ; scratch: NT_ROWS row-pointer (lo/hi)
CL_COL:    .res 1     ; scratch: adjacent tile col
CL_ROW:    .res 1     ; scratch: adjacent tile row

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
  lda #%00011010
  sta PPUMASK_M        ; pattern 11: first NMI after cli turns rendering on (BG + sprites)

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
  ;   color3 = $36 peach (the dots).  Palettes 1..3 would be at +4 bytes each; the
  ;   attribute table below is all-zero so everything uses palette 0.
  lda #$3F
  sta PPUADDR
  lda #$01
  sta PPUADDR
  lda #$16
  sta PPUDATA
  lda #$06
  sta PPUDATA
  lda #$36
  sta PPUDATA
  ; ---- sprite palette 0 color 1 = white ($3F11): the CHASE player ----
  lda #$3F
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda #$30
  sta PPUDATA
  ; ---- CHASE v3: sprite palette 1 color 1 = cyan ($3F15): the CHASE enemy ----
  lda #$3F
  sta PPUADDR
  lda #$15
  sta PPUADDR
  lda #$19
  sta PPUDATA

  ; ---- CHASE v2: render the maze nametable from NT_DATA (rule 4) ----
  ; 960 sequential writes (32x30); the PPU auto-increments through
  ; nametable 0.  NT_DATA[r*32+c] holds the tile index (wall or blank).
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #<NT_DATA
  sta MZPTR
  lda #>NT_DATA
  sta MZPTR+1
  ldx #30                 ; 30 rows
_nt_row:
  ldy #$00
_nt_col:
  lda (MZPTR),y           ; NT_DATA (0=open, 3=wall)
  bne _nt_wrtile          ; wall (nonzero) -> write as-is
  lda #TILE_DOT           ; open (zero) -> draw the dot tile
_nt_wrtile:
  sta PPUDATA
  iny
  cpy #32
  bne _nt_col
  clc
  lda MZPTR
  adc #32
  sta MZPTR
  lda MZPTR+1
  adc #0
  sta MZPTR+1
  dex
  bne _nt_row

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

  ; ---- v6: initial HUD - "0000" plaque on the top border, row 0 cols 13-16 ----
  ;      (drawn AFTER the checker border, which overwrites row 0)
  lda #$20
  sta PPUADDR
  lda #$0D
  sta PPUADDR
  lda #DIG_BASE          ; digit 0
  sta PPUDATA            ; auto-increment covers all four cells
  sta PPUDATA
  sta PPUDATA
  sta PPUDATA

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
  ; ---- v4: init DOTMAP (1=dot on open tiles, 0 elsewhere) + count DOTS ----
  lda #<NT_DATA
  sta MZPTR
  lda #>NT_DATA
  sta MZPTR+1
  lda #<DOTMAP
  sta CL_PTR
  lda #>DOTMAP
  sta CL_PTR+1
  lda #0
  sta DOTS_LO
  sta DOTS_HI
  ldx #30                 ; 30 rows
_di_row:
  ldy #$00
_di_col:
  lda (MZPTR),y           ; NT_DATA: 0=open, 3=wall
  bne _di_wall
  inc DOTS_LO             ; open: one more dot
  bne _di_dot
  inc DOTS_HI
_di_dot:
  lda #1
  sta (CL_PTR),y          ; DOTMAP=1: dot present
  jmp _di_next
_di_wall:
  lda #0
  sta (CL_PTR),y          ; DOTMAP=0: wall
_di_next:
  iny
  cpy #32
  bne _di_col
  clc
  lda MZPTR
  adc #32
  sta MZPTR
  lda MZPTR+1
  adc #0
  sta MZPTR+1
  clc
  lda CL_PTR
  adc #32
  sta CL_PTR
  lda CL_PTR+1
  adc #0
  sta CL_PTR+1
  dex
  bne _di_row

  ; ---- CHASE v2: player spawns on the maze start tile (col 2, row 2) ----
  lda #16
  sta P_X
  lda #16
  sta P_Y
  cli                  ; NMIs may fire now — the first one applies PPUMASK_M

  lda #2
  sta T_X               ; target tile = spawn tile (col 2, row 2)
  lda #2
  sta T_Y
  lda #0
  sta P_DIR             ; start at rest
  ; ---- CHASE v3: enemy spawns bottom-right (tile 24,26), opposite the player ----
  lda #192               ; 24*8
  sta E_X
  lda #208               ; 26*8
  sta E_Y
  lda #24
  sta ET_X
  lda #26
  sta ET_Y
  lda #0
  sta E_DIR              ; AI picks the first direction on frame 1
  sta GAME_OVER          ; not caught (yet)
  sta E_LAST             ; no last move yet (REV[0]=0 excludes nothing)
  sta E_ALLOW_REV
  sta WIN_FLAG           ; v5: not won (yet) - RAM is garbage on real HW
  sta DOTRM_FLAG         ; v5: no pending dot removal at boot
  sta SCORE_LO           ; v6: score starts at 0
  sta SCORE_HI
  sta HUD_FLAG           ; v6: nothing queued for the NMI
  sta SFX_SEQ            ; v7: jingle sequencer idle
  sta SFX_T
  lda #$01
  sta $4015              ; v7: enable pulse 1 (RESET-top $4015=0 already muted)
MAIN:
  ; --- pattern 12: pacing handshake — let the next NMI run its body ---
  lda #$00
  sta GATE
  jsr WaitVBlank              ; frame pacing: vblank start -> vblank end
  ; --- v7: win-jingle sequencer (runs even while WIN-frozen) ---
  lda SFX_SEQ
  beq _sfx_tick
  dec SFX_T
  bne _sfx_tick
  jsr SfxWin2
  lda #0
  sta SFX_SEQ
_sfx_tick:
  ; === GAME LOGIC HOOK ===
  ; Runs once per frame, after the NMI has sampled input for this frame.
  ;   input:   PAD_STATE = held buttons, PAD_EDGE = just pressed (pattern 13)
  ;   timing:  MTIMER/COLORIDX fan-out (pattern 14); FRAME = NMI body count
  ;   PPU:     write PPUCTRL_M/PPUMASK_M/SCROLL_X/Y and the NMI applies them
  ;            (pattern 11); nametable/OAM-shadow data prep is fine here —
  ;            the NMI DMAs OAM every frame.
  ;
  ; --- CHASE v2b: corridor movement + wall collision.  _move_player (below)
  ;     walks the player tile-to-tile, turning only where the held direction
  ;     is open; it also updates OAM sprite 0. ---
  lda GAME_OVER
  bne _frozen_chk
  lda WIN_FLAG
  beq _main_live
_frozen_chk:
  ; --- v5: Start while frozen -> full restart (RESET rebuilds everything) ---
  lda PAD_EDGE
  and #%00010000         ; Start bit (ReadPad order: bit4=Start)
  beq _frozen_blink
  jmp RESET              ; dots, spawns, flags, nametable - all rebuilt
_frozen_blink:
  lda GAME_OVER
  bne _caught_blink
  ; --- v4: all dots eaten - freeze the world, blink the PLAYER ---
  lda FRAME
  and #%00000100         ; blink: shown every other 4-frame window
  bne _win_hide
  lda P_Y                 ; redraw the player at its frozen spot
  sta $0200
  lda #2
  sta $0201
  lda #0
  sta $0202
  lda P_X
  sta $0203
  jmp MAIN
_win_hide:
  lda #$F0
  sta $0200               ; y off-screen -> hidden
  jmp MAIN
_caught_blink:
  lda FRAME               ; caught: blink the enemy instead
  and #%00000100
  bne _caught_hide
  jsr _me_oam             ; redraw the enemy at its frozen spot
  jmp MAIN
_caught_hide:
  lda #$F0
  sta $0204               ; y off-screen -> hidden
  jmp MAIN
_main_live:
  jsr _move_player
  jsr _move_enemy         ; CHASE v3: the enemy hunts the player
  jmp MAIN


; ============================================================================
; CHASE v2b subroutines: corridor movement + wall collision.
;   P_X/P_Y = sprite pixel position; (T_X,T_Y) = the tile the player walks toward.
;   On reaching a tile, _mp_decide picks the next direction: turn if the held
;   direction is open, else keep going if that is open, else stop.  DirOpen tests
;   the neighbouring tile through the NT_ROWS row-pointers (wall = TILE_WALL).
;   Direction codes: 1=Right 2=Left 3=Down 4=Up.
; ============================================================================
_move_player:
  lda T_X
  asl A                   ; T_X*8 = target pixel X
  asl A
  asl A
  cmp P_X
  bne _mp_move            ; not aligned on X yet -> keep moving
  lda T_Y
  asl A                   ; T_Y*8 = target pixel Y
  asl A
  asl A
  cmp P_Y
  bne _mp_move            ; not aligned on Y yet -> keep moving
  jsr _mp_eat             ; eat the dot under this tile (NMI blanks it)
  jsr _mp_decide          ; standing on a tile: choose the next direction
_mp_move:
  lda P_DIR
  beq _mp_oam             ; at rest -> no movement this frame
  tax
  lda P_X
  clc
  adc DIR_DX2,X           ; P_X += dx*2
  sta P_X
  lda P_Y
  clc
  adc DIR_DY2,X           ; P_Y += dy*2
  sta P_Y
_mp_oam:
  lda P_Y                 ; OAM sprite 0 = player (y, tile 2, attr 0, x)
  sta $0200
  lda #2
  sta $0201
  lda #$00
  sta $0202
  lda P_X
  sta $0203
  rts

; ---- _mp_eat: eat the dot under the player (v4: counted) ----
;   Runs when the player stands on a tile.  DOTMAP[cell] says if a dot is
;   still there: mark it eaten, decrement DOTS (16-bit), queue the nametable
;   blank via the NMI (rule 9), and raise WIN_FLAG when the count hits zero.
_mp_eat:
  lda T_Y
  lsr A
  lsr A
  lsr A                   ; T_Y>>3
  clc
  adc #$04
  sta CL_PTR+1            ; DOTMAP row hi = $04 + (T_Y>>3)
  lda T_Y
  and #$07
  asl A
  asl A
  asl A
  asl A
  asl A                   ; (T_Y&7)*32
  sta CL_PTR              ; DOTMAP row lo (base $0400)
  ldy T_X
  lda (CL_PTR),y          ; DOTMAP[cell]: 1=dot here, 0=wall/eaten
  beq _mpe_done           ; nothing to eat
  lda #0
  sta (CL_PTR),y          ; mark eaten (revisits never double-count)
  clc
  lda SCORE_LO
  adc #10                ; v6: +10 points per dot
  sta SCORE_LO
  lda SCORE_HI
  adc #0
  sta SCORE_HI
  jsr SfxEat             ; v7: waka blip - BEFORE the win check so the
                         ;   winning bite's SfxWin1 overwrite is inaudible;
                         ;   normal bites just blip (length counter ends it)
  sec
  lda DOTS_LO
  sbc #1
  sta DOTS_LO
  bcs _mpe_chk            ; no borrow
  dec DOTS_HI             ; borrow out of the low byte
_mpe_chk:
  lda DOTS_LO
  ora DOTS_HI
  bne _mpe_queue          ; dots remain
  lda #1
  sta WIN_FLAG            ; last dot eaten - you win!
  jsr SfxWin1             ; v7: jingle note 1; the MAIN tick queues note 2
  lda #12
  sta SFX_T
  lda #1
  sta SFX_SEQ
_mpe_queue:
  lda T_Y
  and #$07
  asl A
  asl A
  asl A
  asl A
  asl A                   ; (T_Y&7)*32
  clc
  adc T_X
  sta DOTRM_LO            ; nametable cell $2000+T_Y*32+T_X
  lda T_Y
  lsr A
  lsr A
  lsr A
  clc
  adc #$20
  sta DOTRM_HI
  lda #1
  sta DOTRM_FLAG          ; NMI blanks the cell in vblank
  jsr _hud_update        ; v6: recompute the 4-digit score display
_mpe_done:
  rts

; ---- _mp_decide: at tile (T_X,T_Y); choose the next direction ----
; Priority: held input (if its neighbour is open) > keep current dir (if open)
; > stop.  Commits P_DIR + the new target tile, or P_DIR=0 to halt.
_mp_decide:
  lda PAD_STATE
  and #%00001000          ; Up held?
  bne _mpd_want4
  lda PAD_STATE
  and #%00000100          ; Down held?
  bne _mpd_want3
  lda PAD_STATE
  and #%00000010          ; Left held?
  bne _mpd_want2
  lda PAD_STATE
  and #%00000001          ; Right held?
  bne _mpd_want1
  lda #0
  sta P_WANT
  jmp _mpd_trywant
_mpd_want4:
  lda #4
  sta P_WANT
  jmp _mpd_trywant
_mpd_want3:
  lda #3
  sta P_WANT
  jmp _mpd_trywant
_mpd_want2:
  lda #2
  sta P_WANT
  jmp _mpd_trywant
_mpd_want1:
  lda #1
  sta P_WANT
_mpd_trywant:
  lda P_WANT
  beq _mpd_trycont        ; no input -> try to keep going
  ldx P_WANT
  jsr DirOpen
  bcc _mpd_trycont        ; neighbour is a wall -> try to keep going
  ldx P_WANT              ; (DirOpen clobbered X) turn here
  jmp _mpd_godir
_mpd_trycont:
  lda P_DIR
  beq _mpd_stop           ; nothing held and not moving -> halt
  ldx P_DIR
  jsr DirOpen
  bcc _mpd_stop           ; wall ahead -> halt
  ldx P_DIR
_mpd_godir:
  stx P_DIR               ; commit the direction
  lda T_Y
  clc
  adc DIR_DY,X            ; target row += dy
  sta T_Y
  lda T_X
  clc
  adc DIR_DX,X            ; target col += dx
  sta T_X
  rts
_mpd_stop:
  lda #0
  sta P_DIR
  rts

; ---- DirOpen: is the tile next to (T_X,T_Y) in direction X open? ----
;   in:  X = direction (1=R 2=L 3=D 4=U);  base tile (T_X,T_Y)
;   out: C=1 open, C=0 wall or off-grid.  Clobbers A, X, CL_PTR/CL_COL/CL_ROW.
DirOpen:
  lda T_Y
  clc
  adc DIR_DY,X
  sta CL_ROW
  lda T_X
  clc
  adc DIR_DX,X
  sta CL_COL
  lda CL_COL
  cmp #32
  bcs _do_wall            ; col off-grid (a wrapped negative is >= 32) -> wall
  lda CL_ROW
  cmp #30
  bcs _do_wall            ; row off-grid -> wall
  lda CL_ROW
  asl A                   ; row*2 -> index into the .word NT_ROWS table
  tax
  lda NT_ROWS,x
  sta CL_PTR
  lda NT_ROWS+1,x
  sta CL_PTR+1
  ldy CL_COL              ; (zp),y is the only indirect-indexed mode on a 6502
  lda (CL_PTR),y          ; tile id at (col,row)
  cmp #TILE_WALL
  bne _do_open
_do_wall:
  clc
  rts
_do_open:
  sec
  rts

; ============================================================================
; CHASE v3: the enemy.  Same corridor movement as the player, but the next
; direction comes from AI instead of the d-pad: standing on a tile it picks
; the open neighbour that minimises Manhattan distance to the player (greedy
; chase).  Renders as OAM sprite 1, sprite palette 1 (cyan).
; ============================================================================
_move_enemy:
  lda ET_X
  asl A                   ; ET_X*8 = target pixel X
  asl A
  asl A
  cmp E_X
  bne _me_move
  lda ET_Y
  asl A                   ; ET_Y*8 = target pixel Y
  asl A
  asl A
  cmp E_Y
  bne _me_move
  jsr _me_decide          ; on a tile: AI chooses the next direction
_me_move:
  lda E_DIR
  beq _me_oam             ; stopped: no movement this frame
  tax
  lda E_X
  clc
  adc DIR_DX2,X
  sta E_X
  lda E_Y
  clc
  adc DIR_DY2,X
  sta E_Y
_me_oam:
  lda E_Y                 ; OAM sprite 1 = y, tile, attr, x
  sta $0204
  lda #2
  sta $0205
  lda #1                  ; attr palette bits = sprite palette 1 (cyan)
  sta $0206
  lda E_X
  sta $0207
  ; --- v3c: catch check - |E_X-P_X|<=6 and |E_Y-P_Y|<=6 -> GAME_OVER ---
  lda E_X
  sec
  sbc P_X
  bpl _cg_x
  eor #$FF
  clc
  adc #1
_cg_x:
  cmp #7
  bcs _me_done           ; too far apart on X
  lda E_Y
  sec
  sbc P_Y
  bpl _cg_y
  eor #$FF
  clc
  adc #1
_cg_y:
  cmp #7
  bcs _me_done
  lda GAME_OVER
  bne _me_done           ; v7: already caught - don't re-fire the sting
  lda #1
  sta GAME_OVER          ; caught!
  jsr SfxOver            ; v7: low sting (length counter ends it)
_me_done:
  rts


; ---- _me_decide: chase with a no-U-turn rule.  Pass 1 scans for the open
;      neighbour closest to the player EXCLUDING the reversal of the last
;      move; only a dead end (nothing legal open) falls through to pass 2,
;      which allows the U-turn. ----
REV:        .byte $00,$02,$01,$04,$03   ; reverse of dir 0/1(R)/2(L)/3(D)/4(U)
_me_decide:
  lda #0
  sta E_ALLOW_REV         ; pass 1: no U-turns
  jsr _me_scan
  lda E_BESTDIR
  bne _me_commit
  lda #1
  sta E_ALLOW_REV         ; pass 2: dead end -> U-turn allowed
  lda #$FF
  sta E_BEST
  lda #0
  sta E_BESTDIR
  jsr _me_scan
_me_commit:
  lda E_BESTDIR
  beq _me_stuck           ; nowhere to go at all (can't happen in a maze)
  sta E_DIR
  sta E_LAST              ; remember it: the next scan must not reverse this
  ldx E_DIR               ; step the target tile one over in E_DIR
  lda ET_Y
  clc
  adc DIR_DY,X
  sta ET_Y
  lda ET_X
  clc
  adc DIR_DX,X
  sta ET_X
  rts
_me_stuck:
  lda #0
  sta E_DIR               ; dead end: hold position this frame
  rts
_me_scan:
  ldx #1
  jsr EN_TRY
  ldx #2
  jsr EN_TRY
  ldx #3
  jsr EN_TRY
  ldx #4
  jsr EN_TRY
  rts

; ---- EN_TRY: X = direction.  If the neighbouring tile (from ET_X,ET_Y) is
;      open, measure its Manhattan distance to the player tile (T_X,T_Y) and
;      keep the direction if it beats E_BEST.  Uses CL_PTR (free during the
;      enemy's turn) for the row-pointer read. ----
EN_TRY:
  stx E_TMPDIR            ; remember the direction (X is reused below)
  lda E_ALLOW_REV
  bne EN_try_go
  ldx E_LAST
  lda REV,x
  cmp E_TMPDIR
  beq EN_try_ret          ; would reverse the last move -> skip in pass 1
  ldx E_TMPDIR            ; restore the direction in X
EN_try_go:
  lda ET_Y
  clc
  adc DIR_DY,X
  sta E_ROW
  lda ET_X
  clc
  adc DIR_DX,X
  sta E_COL
  lda E_COL
  cmp #32
  bcs EN_try_ret          ; off-grid
  lda E_ROW
  cmp #30
  bcs EN_try_ret
  lda E_ROW
  asl A                   ; row*2 -> index into the .word NT_ROWS table
  tax
  lda NT_ROWS,x
  sta CL_PTR
  lda NT_ROWS+1,x
  sta CL_PTR+1
  ldy E_COL
  lda (CL_PTR),y          ; tile id at (col,row)
  cmp #TILE_WALL
  beq EN_try_ret          ; wall -> not a candidate
  sec                     ; |E_COL - T_X|
  lda E_COL
  sbc T_X
  bpl EN_dx_ok
  eor #$FF
  clc
  adc #1
EN_dx_ok:
  sta E_D1
  sec                     ; |E_ROW - T_Y|
  lda E_ROW
  sbc T_Y
  bpl EN_dy_ok
  eor #$FF
  clc
  adc #1
EN_dy_ok:
  clc
  adc E_D1                ; distance = |dx| + |dy|
  cmp E_BEST
  bcs EN_try_ret          ; not better than the best so far
  sta E_BEST
  lda E_TMPDIR
  sta E_BESTDIR
EN_try_ret:
  rts
; ---- _hud_update: SCORE -> four digit tiles in HUDQ, flag the NMI (v6) ----
;   Repeated subtraction: 1000s (max 3), 100s (max 9), 10s (max 9),
;   ones = the remainder.  DIG_BASE is added when storing each digit.
_hud_update:
  lda SCORE_LO
  sta HUD_TLO
  lda SCORE_HI
  sta HUD_THI
  lda #0
  sta HUD_DIG
_hu_k:
  sec
  lda HUD_TLO
  sbc #$E8               ; -1000
  tax
  lda HUD_THI
  sbc #$03
  bcc _hu_k_done         ; borrow: below this threshold
  sta HUD_THI
  txa
  sta HUD_TLO
  inc HUD_DIG
  jmp _hu_k
_hu_k_done:
  lda HUD_DIG
  clc
  adc #DIG_BASE
  sta HUDQ+0
  lda #0
  sta HUD_DIG
_hu_c:
  sec
  lda HUD_TLO
  sbc #$64               ; -100
  tax
  lda HUD_THI
  sbc #$00
  bcc _hu_c_done
  sta HUD_THI
  txa
  sta HUD_TLO
  inc HUD_DIG
  jmp _hu_c
_hu_c_done:
  lda HUD_DIG
  clc
  adc #DIG_BASE
  sta HUDQ+1
  lda #0
  sta HUD_DIG
_hu_d:
  sec
  lda HUD_TLO
  sbc #$0A               ; -10
  tax
  lda HUD_THI
  sbc #$00
  bcc _hu_d_done
  sta HUD_THI
  txa
  sta HUD_TLO
  inc HUD_DIG
  jmp _hu_d
_hu_d_done:
  lda HUD_DIG
  clc
  adc #DIG_BASE
  sta HUDQ+2
  lda HUD_TLO            ; ones = the remainder (0-9)
  clc
  adc #DIG_BASE
  sta HUDQ+3
  lda #1
  sta HUD_FLAG           ; NMI pushes the four tiles in vblank
  rts

; ---------------------------------------------------------------------------
; APU sound effects (pulse 1) - v7.  $4000=%1001_1111: 50% duty, length runs,
; constant volume, vol=$0F  $4001=$08: sweep off.  $4002=freq-lo,
; $4003=(len-idx<<3)|freq-hi;  freq = 111860.795/(curfreq+1).  Recipes copied
; from defender.nes (FCEUX sound.get()-verified).  The hardware length counter
; ends each note - no mute timer needed; retriggering $4003 mid-note (eating)
; restarts it, so the eat blip sounds continuous while you chew dots.
; nesemu ignores $4000-$4017: code-safe there, real audio on FCEUX.
; ---------------------------------------------------------------------------
SfxEat:                       ; dot eaten: mid blip ~658 Hz (defender SfxKill)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A9                 ; curfreq=$A9 -> ~658 Hz
  sta $4002
  lda #$10                 ; length idx 2 (short), freq-hi 0
  sta $4003
  rts

SfxOver:                      ; caught: low tone ~120 Hz (defender SfxOver)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A3                 ; curfreq=$3A3 -> ~120 Hz
  sta $4002
  lda #$23                 ; length idx 4 (longer), freq-hi 3
  sta $4003
  rts

SfxWin1:                      ; win jingle note 1: ~881 Hz (defender SfxShoot)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$7E                 ; curfreq=$7E -> ~881 Hz
  sta $4002
  lda #$20                 ; length idx 4, freq-hi 0
  sta $4003
  rts

SfxWin2:                      ; win jingle note 2: ~1316 Hz
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$54                 ; curfreq=$54 -> ~1316 Hz
  sta $4002
  lda #$20                 ; length idx 4, freq-hi 0
  sta $4003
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
  beq _nmi_body         ; GATE==0 -> run the body
  jmp _nmi_done         ; already ran -> skip (far jump, any range)
_nmi_body:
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
  ; --- CHASE v2c: blank a dot the main loop flagged (rule 9) ---
  lda DOTRM_FLAG
  beq _nmi_nodot
  lda DOTRM_HI
  sta PPUADDR
  lda DOTRM_LO
  sta PPUADDR
  lda #TILE_BLANK
  sta PPUDATA
  lda #0
  sta DOTRM_FLAG
  ; re-assert scroll so the $2006/$2007 write can't offset rendering
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
_nmi_nodot:
  ; --- v6: push the queued 4-digit score to the HUD plaque (rule 9) ---
  lda HUD_FLAG
  beq _nmi_nohud
  lda #$20
  sta PPUADDR
  lda #$0D               ; row 0, col 13
  sta PPUADDR
  lda HUDQ+0
  sta PPUDATA
  lda HUDQ+1
  sta PPUDATA
  lda HUDQ+2
  sta PPUDATA
  lda HUDQ+3
  sta PPUDATA
  lda #0
  sta HUD_FLAG
  ; re-assert scroll so the $2006/$2007 write can't offset rendering
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
_nmi_nohud:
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
; CHASE v2: the maze walls use BG color 1 ($3F01), which the NMI rewrites each
; frame from this table (the template's border cycle, "pattern 14").  A maze
; needs STABLE walls, so every entry is $16 (red-orange): $3F01 stays $16 at
; any COLORIDX.  (Cycle neutralized at the data level; the machinery stays.)
PAL_CYCLE: .byte $16,$16,$16,$16,$16,$16,$16,$16,$16,$16,$16,$16,$16,$16,$16,$16

; ---- CHASE v2: maze tile grid (NT_DATA) + row pointers (NT_ROWS), generated
;      by tools/gen_maze.py.  Included here so the labels land in RODATA. ----
.include "chase_maze.asm"

; ---- CHASE v2b: direction-delta tables (index = dir: 0=none 1=R 2=L 3=D 4=U) ----
; DIR_DX/DY = one-tile step (target-tile math); DIR_DX2/DY2 = the 2px step (motion).
DIR_DX:  .byte $00, $01, $FF, $00, $00
DIR_DY:  .byte $00, $00, $00, $01, $FF
DIR_DX2: .byte $00, $02, $FE, $00, $00
DIR_DY2: .byte $00, $00, $00, $02, $FE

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

; tile 2: CHASE player — solid 8x8, color 1 (white via sprite palette 0).
;      plane0=$FF (all px set), plane1=$00 -> color index 1.
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 3: CHASE maze wall — solid 8x8, BG color 1 ($16 red-orange).  Same
;      planar pattern as the player tile, but referenced from the NAMETABLE
;      so it draws with the BG palette (red), not the sprite palette (white).
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 4: CHASE dot - 2x2 centered square, BG color 3 (peach $36).
  .byte $00,$00, $00,$18, $18,$00, $00,$00
  .byte $00,$00, $00,$18, $18,$00, $00,$00

; tiles 5..14: digits 0..9 - 7x7 glyphs (bits 6..0, row 7 clear), both
;      planes set -> BG color 3 (peach $36), the same accent as the dots.
; tile 5: 0
  .byte $3E,$63,$63,$63,$63,$63,$3E,$00
  .byte $3E,$63,$63,$63,$63,$63,$3E,$00
; tile 6: 1
  .byte $10,$30,$10,$10,$10,$10,$38,$00
  .byte $10,$30,$10,$10,$10,$10,$38,$00
; tile 7: 2
  .byte $3E,$63,$03,$0C,$18,$30,$3E,$00
  .byte $3E,$63,$03,$0C,$18,$30,$3E,$00
; tile 8: 3
  .byte $3E,$63,$03,$1E,$03,$63,$3E,$00
  .byte $3E,$63,$03,$1E,$03,$63,$3E,$00
; tile 9: 4
  .byte $0C,$14,$24,$44,$7F,$04,$04,$00
  .byte $0C,$14,$24,$44,$7F,$04,$04,$00
; tile 10: 5
  .byte $3E,$30,$30,$3C,$03,$63,$3E,$00
  .byte $3E,$30,$30,$3C,$03,$63,$3E,$00
; tile 11: 6
  .byte $1E,$30,$30,$3C,$63,$63,$3C,$00
  .byte $1E,$30,$30,$3C,$63,$63,$3C,$00
; tile 12: 7
  .byte $3E,$03,$06,$0C,$18,$18,$18,$00
  .byte $3E,$03,$06,$0C,$18,$18,$18,$00
; tile 13: 8
  .byte $3E,$63,$63,$3E,$63,$63,$3E,$00
  .byte $3E,$63,$63,$3E,$63,$63,$3E,$00
; tile 14: 9
  .byte $1E,$63,$63,$1E,$06,$06,$3C,$00
  .byte $1E,$63,$63,$1E,$06,$06,$3C,$00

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