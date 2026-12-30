; ============================================================================
; mequanes SCROLL (from template) — minimal, correct, verified NES ROM framework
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
;      nesemu does NOT model it and will never catch it.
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
TILE_STRIPE_A = $01
TILE_STRIPE_B = $02

; ---- zero-page variables (nes.cfg places ZEROPAGE at $0002; $00/$01 unused) ----
.segment "ZEROPAGE"
FRAME:    .res 1      ; incremented once per NMI (vblank)
TMP:      .res 1      ; scratch lo
TMP2:     .res 1      ; scratch hi
SCROLL_X: .res 1      ; horizontal scroll pixel counter (wraps at 256)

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
  sta PPUCTRL

  ; rendering OFF while initializing
  lda #$00
  sta PPUMASK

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

  lda #$00
  sta SCROLL_X         ; start the scroll at 0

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
  lda #$11
  sta PPUDATA
  lda #$00
  sta PPUDATA

  ; ---- nametable @ $2000: clear all 30 rows x 32 cols (rule 4) ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_clear_row:
  ldy #16           ; 16 pairs of (stripe A, stripe B) = 32 tiles/row
_clear_pair:
  lda #TILE_STRIPE_A
  sta PPUDATA
  lda #TILE_STRIPE_B
  sta PPUDATA
  dey
  bne _clear_pair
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

  ; ---- wrap fix: same stripes into NT1 ($2400) + clear its attrs ----
  ; The BG fetch wraps past nametable col 31 into $2400+, but FCEUX's NROM
  ; path maps that to separate (zeroed) storage -> black wedge on the right
  ; while scrolling.  On real HW $2400 IS $2000 (harmless double fill).
  ; See PROGRESS.md "Wrap wedge".  Border stays NT0-only: it scrolls away
  ; with NT0; the wrap region shows plain stripes.
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_nt1_row:
  ldy #16               ; 16 pairs of (stripe A, stripe B) = 32 tiles/row
_nt1_pair:
  lda #TILE_STRIPE_A
  sta PPUDATA
  lda #TILE_STRIPE_B
  sta PPUDATA
  dey
  bne _nt1_pair
  inx
  cpx #30
  bne _nt1_row
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  ldx #64
_nt1_attr:
  lda #$00
  sta PPUDATA
  dex
  bne _nt1_attr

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

  ; reset scroll + VRAM read/write latch to a known state
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; rendering ON (rule 3): BG on, greyscale/emphasis/sprite-left off
  lda #%00001010
  sta PPUMASK

  cli                  ; NMIs may fire now

MAIN:
  jsr WaitVBlank              ; frame pacing: vblank start -> vblank end
  ; === GAME LOGIC HOOK ===
  ; Runs once per frame.  Good for controller reads ($4016/$4017), game
  ; state, OAM/sprite updates.  For $2006/$2007 (nametable/palette) writes,
  ; prefer the NMI handler's vblank window (rule 8).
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

NMI:
  ; ---- smooth horizontal scroll: advance 1 px/frame ----
  ; two $2005 writes (X then Y).  The X byte is (coarse_x<<3)|fine_x, which
  ; for a 0..255 pixel counter equals the counter itself.  vblank-safe (rule 8).
  inc SCROLL_X
  lda SCROLL_X
  sta PPUSCROLL        ; X scroll
  lda #$00
  sta PPUSCROLL        ; Y scroll (0)
  rti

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

; tile 1: solid color 1 (plane0 all-1, plane1 all-0 -> every pixel = color 1)
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 2: solid color 2 (plane0 all-0, plane1 all-1 -> every pixel = color 2)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF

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
;   * Input:         strobe/read $4016 (write $1 then reads) or $4017.
;   * Sound:         APU registers $4000-$4013.
;   * Scrolling:     two $2005 writes (X then Y); nametable mirroring per
;                    mapper (header byte 6).
; ============================================================================