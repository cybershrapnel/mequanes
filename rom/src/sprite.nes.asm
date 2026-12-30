; ============================================================================
; sprite.nes — sprite rendering test (mequanes)
; ----------------------------------------------------------------------------
; Proves the sprite pipeline end-to-end, the way title.nes proved BG tiles:
;   * build OAM in RAM ($0200) + DMA it with $4014
;   * sprite pattern fetch (8+8 planar, same CHR base as BG)
;   * sprite palettes ($3F15/$3F16/$3F17 = sprite palette 0 colors 1-3)
;   * sprite X/Y placement + a non-rectangular tile (triangle)
; Deterministic: no controller input, so frames are reproducible and can be
; checked pixel-for-pixel.  Four sprites sit on a blank (black) backdrop.
;
; Sprite OAM entry (4 bytes each): [Y, tile, attributes, X]
;   attributes bit0-1 = sprite palette (0..3), bit5 = BG priority,
;   bit6 = flip horizontal, bit7 = flip vertical.  8x8 sprites (PPUCTRL bit5=0).
;
; Based on template.nes.asm — every hard-won rule there still applies.
; ============================================================================

PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014

.segment "ZEROPAGE"
FRAME:  .res 1        ; vblank counter

.segment "HEADER"
  .byte $4E, $45, $53, $1A
  .byte 2             ; 2 x 16 KiB PRG
  .byte 1             ; 1 x 8 KiB CHR
  .byte %00000001     ; mapper 0, horizontal mirror
  .byte 0
  .byte 0, 0, 0, 0, 0, 0, 0

.segment "VECTORS"
  .word NMI
  .word RESET
  .word IRQ

.segment "CODE"

RESET:
  sei
  cld
  ldx #$FF
  txs
  jsr WaitVBlank
  jsr WaitVBlank

  lda #$00
  sta $4015           ; APU off
  lda #$80
  sta $4017           ; inhibit frame IRQ

  lda #%10000000      ; NMI on vblank, NT $2000, BG+sprite CHR base $0000
  sta PPUCTRL
  lda #$00
  sta PPUMASK         ; rendering OFF while initializing

  ; ---- clear nametable rows 0..29 ($2000..$23BF) to blank ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_nt_row:
  ldy #32
_nt_col:
  lda #0
  sta PPUDATA
  dey
  bne _nt_col
  inx
  cpx #30
  bne _nt_row

  ; ---- attribute table: exactly 64 zero writes ($23C0..$23FF) ----
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  ldx #64
_attr:
  lda #0
  sta PPUDATA
  dex
  bne _attr

  ; ---- palette ----
  ; $3F00 = universal backdrop = black ($0F)
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F
  sta PPUDATA
  ; Sprite palette: the PPU/FCEUX compute the sprite palette base as
  ; $3F10 + (attr&3)*4 (ppu.cpp:1595), so attr=0 sprites read colors 1-3
  ; from $3F11/$3F12/$3F13 ($3F10 = color0, a backdrop mirror).  NOTE these
  ; mirror BG palette 0 colors 1-3 ($3F01-$3F03) — harmless while the BG is
  ; blank.  Confirmed via probe21 palette dump + FCEUX ppu.cpp:1595.
  lda #$3F
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda SPR_COL
  sta PPUDATA         ; color 1 -> $3F11
  lda SPR_COL+1
  sta PPUDATA         ; color 2 -> $3F12
  lda SPR_COL+2
  sta PPUDATA         ; color 3 -> $3F13

  ; reset scroll + VRAM latch to a known state
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; ---- build OAM in $0200..$02FF ----
  ; zero everything first: tile 0 is blank, so untouched sprites are invisible
  ldx #$00
  lda #$00
_zero:
  sta $0200,x
  inx
  bne _zero
  ; sprite 0: y=40  tile=2 (color-1 block)  attr=$00  x=40
  lda #40
  sta $0200
  lda #2
  sta $0201
  lda #$00
  sta $0202
  lda #40
  sta $0203
  ; sprite 1: y=40  tile=3 (color-2 block)  attr=$00  x=80
  lda #40
  sta $0204
  lda #3
  sta $0205
  lda #$00
  sta $0206
  lda #80
  sta $0207
  ; sprite 2: y=40  tile=4 (color-3 block)  attr=$00  x=120
  lda #40
  sta $0208
  lda #4
  sta $0209
  lda #$00
  sta $020A
  lda #120
  sta $020B
  ; sprite 3: y=100 tile=5 (triangle)       attr=$00  x=80
  lda #100
  sta $020C
  lda #5
  sta $020D
  lda #$00
  sta $020E
  lda #80
  sta $020F
  ; DMA $0200 -> OAM
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA

  ; ---- rendering ON: BG + sprites (bit3 BG, bit4 sprite, bit1 cosmetic) ----
  lda #%00011010
  sta PPUMASK

  cli

MAIN:
  jsr WaitVBlank
  jmp MAIN

WaitVBlank:
  lda PPUSTATUS
  and #$80
  beq WaitVBlank
_wv_end:
  lda PPUSTATUS
  and #$80
  bne _wv_end
  rts

NMI:
  inc FRAME
  rti

IRQ:
  rti

.segment "RODATA"
; sprite palette 0 colors 1-3 (master-palette indices; distinct hues):
;   $16 red, $18 green, $11 blue  (verified against FCEUX pal palette[512])
SPR_COL: .byte $16,$18,$11

.segment "CHRDATA"
; 8+8 planar tiles: bytes 0-7 = plane0 rows 0-7, bytes 8-15 = plane1 rows 0-7.
; bit7 = leftmost pixel.

; tile 0: blank
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: checkerboard (reference; unused here)
  .byte $AA,$55, $AA,$55, $AA,$55, $AA,$55
  .byte $55,$AA, $55,$AA, $55,$AA, $55,$AA

; tile 2: solid color-1 block (plane0=$FF, plane1=$00)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 3: solid color-2 block (plane0=$00, plane1=$FF)
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

; tile 4: solid color-3 block (plane0=$FF, plane1=$FF)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

; tile 5: triangle (plane0 = 80,C0,E0,F0,F8,FC,FE,FF; plane1 = $00)
  .byte $80,$C0,$E0,$F0,$F8,$FC,$FE,$FF
  .byte $00,$00,$00,$00,$00,$00,$00,$00