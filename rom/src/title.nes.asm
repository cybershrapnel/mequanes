; ============================================================================
; mequanes TITLE SCREEN ROM
; ----------------------------------------------------------------------------
; "MEQUANES" in 7x7 font tiles, centered on screen, with a checkerboard
; border.  Background palette cycles through 16 hues every 32 frames
; (same NMI-driven frame counter as hello.nes).
;
;   PRG: 32 KiB @ $8000 (mapper 0), vectors at $FFFA
;   CHR: 8 KiB, tiles 0..10 defined (0 blank, 1 solid, 2 stripes,
;        3 checker, 4..10 = M E Q U A N S), rest blank
;
; Build: build_title.bat  (ca65 + ld65 + nes.cfg -> title.nes)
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
TILE_CHECKER = $03
TILE_M = $04
TILE_E = $05
TILE_Q = $06
TILE_U = $07
TILE_A = $08
TILE_N = $09
TILE_S = $0A

; ---- zero-page variables ----
.segment "ZEROPAGE"
FRAME:  .res 1        ; incremented once per NMI (vblank)
TMP:    .res 1        ; scratch lo
TMP2:   .res 1        ; scratch hi

; ============================================================================
; iNES header (must be first 16 bytes of the file)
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

  jsr WaitVBlank
  jsr WaitVBlank

  ; APU: silence + inhibit the frame-counter IRQ (level-triggered on real HW)
  lda #$00
  sta $4015
  lda #$80
  sta $4017

  lda #%10000000
  sta PPUCTRL

  lda #$00
  sta PPUMASK

  ; zero $0200-$02FF, then DMA it into OAM (all sprites off-screen)
  ldx #$00
  lda #$00
_zero_oam_src:
  sta $0200,x
  inx
  bne _zero_oam_src
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA

  ; palette: $3F00 entry 0 = universal background (black)
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F
  sta PPUDATA

  ; init all 4 BG palettes so the first frame is not black
  ldy #$00
  jsr SetBGPalettes

  ; ---- nametable @ $2000 ----
  ; pass 1: fill all 30 rows x 32 cols with the blank tile
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_fill_row:
  ldy #32
_fill_col:
  lda #TILE_BLANK
  sta PPUDATA
  dey
  bne _fill_col
  inx
  cpx #30
  bne _fill_row

  ; pass 2: checker border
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

  ; pass 3: the word MEQUANES on row 14 (y=112..119), cols 12..19
  ; row 14 col 0 = $2000 + 14*32 = $21C0; col 12 -> $21CC
  lda #$21
  sta PPUADDR
  lda #$CC
  sta PPUADDR
  ldy #0
_text_loop:
  lda TEXT_TILES,y
  sta PPUDATA
  iny
  cpy #8
  bne _text_loop

  ; reset scroll + VRAM read/write latch to a known state so the nametable
  ; renders unshifted from $2000.  Two $2005 writes = X then Y (both 0).
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; rendering ON.  FCEUX PPUMASK bits (ppu.cpp:50-56): 0=greyscale, 1=BGLeft8,
  ; 2=SpriteLeft8, 3=ScreenON(BG), 4=SpriteON, 5-7=emphasis.  %00001010 keeps
  ; greyscale(bit0)+emphasis(bits5-7) OFF with BG(bit3) on.  $1E added bits 4+2.
  lda #%00001010
  sta PPUMASK

  cli

MAIN:
  jsr WaitVBlank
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

; ---- write PAL_R/G/B[Y] into all four BG palettes ----
; Clobbers X.
SetBGPalettes:
  ldx #$00
_pal_loop:
  lda #$3F
  sta PPUADDR
  lda PAL_BASE,x
  sta PPUADDR
  lda PAL_R,y
  sta PPUDATA
  lda PAL_G,y
  sta PPUDATA
  lda PAL_B,y
  sta PPUDATA
  inx
  cpx #$04
  bne _pal_loop
  rts

NMI:
  inc FRAME
  rti

IRQ:
  rti

; ============================================================================
; Data (lives in PRG ROM)
; ============================================================================
.segment "RODATA"

; 16-step color cycle (same table as hello.nes, verified against the FCEUX
; default NTSC palette): red -> orange -> yellow -> green -> teal -> blue
; -> purple -> pink.
PAL_R: .byte $06,$16,$17,$27,$18,$0A,$1A,$1C,$11,$21,$22,$13,$03,$14,$25,$26
PAL_G: .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAL_B: .byte $00,$00,$00,$00,$00,$00,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
; low bytes of the four BG palettes' COLOR-1 entries.  The 4 BG palettes live
; at $3F00/$3F04/$3F08/$3F0C (color0), so color1 = $3F01/$3F05/$3F09/$3F0D.
; SetBGPalettes writes R,G,B into color 1,2,3 of each.  (The old $11/$15/$19/$1D
; landed in the SPRITE palette region $3F14+ / mirrors; nesemu's buggy lookup
; read $3F10+ back so it looked right there, but FCEUX uses the real layout and
; showed the font grey because $3F01 was never written.)
PAL_BASE: .byte $01,$05,$09,$0D

; tile indices for "MEQUANES" (M E Q U A N E S)
TEXT_TILES: .byte TILE_M, TILE_E, TILE_Q, TILE_U, TILE_A, TILE_N, TILE_E, TILE_S

; ============================================================================
; CHR ROM (8 KiB): 2bpp tiles.  Tiles 0..10 emitted; rest zero-filled.
; Font tiles use plane0 only (plane1 = $00) -> color index 1 (the cycling
; hue), so the word glows in the cycle color against the black backdrop.
; ============================================================================
.segment "CHRDATA"

; tile 0: blank
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: solid (color 3 = both planes set)
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF

; tile 2: horizontal stripes (plane0 rows alternate, plane1 clear -> color 1)
  .byte $FF,$00, $FF,$00, $FF,$00, $FF,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 3: checkerboard (plane0 = %10101010, plane1 = %01010101 -> colors 1+2)
  .byte $AA,$55, $AA,$55, $AA,$55, $AA,$55
  .byte $55,$AA, $55,$AA, $55,$AA, $55,$AA

; Font tiles are 8+8 PLANAR (hardware-accurate; FCEUX pputile.inc reads
; C[0]/C[8]): bytes 0-7 = plane 0 rows 0-7, bytes 8-15 = plane 1 rows 0-7.
; bit7 = leftmost pixel.  plane1 = $00 -> every glyph pixel is color 1.

; tile 4: M
  .byte $41,$63,$55,$49,$41,$41,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 5: E
  .byte $7F,$40,$40,$7E,$40,$40,$7F,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 6: Q
  .byte $3E,$41,$41,$41,$41,$41,$3E,$03
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 7: U
  .byte $41,$41,$41,$41,$41,$41,$3E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 8: A
  .byte $3E,$41,$41,$7F,$41,$41,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 9: N
  .byte $41,$61,$51,$49,$45,$43,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 10: S
  .byte $3F,$60,$60,$3E,$03,$03,$7E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00