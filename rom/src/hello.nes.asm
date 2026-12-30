; ============================================================================
; mequanes sample ROM: "Color Cycle" NES demo
; ----------------------------------------------------------------------------
; Fills the nametable with a stripe/checker tile pattern and cycles the
; background palette colors every 32 frames (driven by the NMI frame counter).
;
;   PRG: 32 KiB @ $8000 (mapper 0), vectors at $FFFA
;   CHR: 8 KiB, tiles 0..3 defined, rest blank
;
; Build: see build_rom.bat  (ca65 + ld65 + nes.cfg -> hello.nes)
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

; ---- tile indices used by the nametable pattern ----
TILE_STRIPES = $02
TILE_CHECKER = $03

; ---- zero-page variables ----
.segment "ZEROPAGE"
FRAME:  .res 1        ; incremented once per NMI (vblank)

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
  sei                  ; mask interrupts during init
  cld
  ldx #$FF
  txs                  ; set up stack

  ; wait for reliable vblanks (power-on PPU needs a beat)
  jsr WaitVBlank
  jsr WaitVBlank

  ; ---- APU init: silence + inhibit the frame-counter IRQ ----
  ; The frame IRQ is level-triggered: only reading $4015 or writing
  ; $4017 de-asserts it.  After reset IRQFrameMode=0, so the APU
  ; re-asserts FCEU_IQFCOUNT every frame-counter tick.  A ROM that never
  ; touches $4015/$4017 hangs in an IRQ storm (accurate hardware
  ; behaviour, not an emulator bug).  $4017 bit7=1 clears the pending
  ; request AND sets IRQFrameMode=2 so !(IRQFrameMode&0x3) never
  ; re-asserts it.
  lda #$00
  sta $4015           ; stop all APU channels, clear APU status
  lda #$80            ; bit7=1 -> inhibit frame IRQ
  sta $4017

  ; PPU control: NMI on vblank, $2000 nametable base, byte inc
  lda #%10000000
  sta PPUCTRL

  ; rendering OFF while we initialize
  lda #$00
  sta PPUMASK

  ; zero $0200-$02FF, then DMA it into OAM (all sprites off-screen)
  ldx #$00
  lda #$00
_zero_oam_src:
  sta $0200,x
  inx
  bne _zero_oam_src    ; 256 stores (X wraps $FF -> $00)
  lda #$00
  sta OAMADDR
  lda #$02             ; source page $02
  sta OAMDMA

  ; ---- palette: $3F00 entry 0 = universal background (black) ----
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F             ; black
  sta PPUDATA

  ; ---- init all 4 BG palettes to the base color so the first frame is not
  ;      black.  FCEU zeroes PALRAM at power-on; the old code only wrote
  ;      $3F00 and left the BG palettes at master color $00. ----
  ldy #$00
  jsr SetBGPalettes

  ; ---- nametable @ $2000: 30 rows; even = stripes, odd = checker ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_fill_row:
  ldy #$00
_fill_col:
  txa
  and #$01
  bne _is_odd_row
  lda #TILE_STRIPES
  jmp _put_tile
_is_odd_row:
  lda #TILE_CHECKER
_put_tile:
  sta PPUDATA
  iny
  cpy #32
  bne _fill_col
  inx
  cpx #30
  bne _fill_row

  ; reset scroll + VRAM latch: the $2006 writes above left T's scroll
  ; fields dirty, which corrupts rendering on real-hardware-accurate PPUs
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; ---- rendering ON ----
  ; FCEUX PPUMASK bits (ppu.cpp:50-56): 0=greyscale, 1=BGLeft8, 2=SpriteLeft8,
  ; 3=ScreenON(BG), 4=SpriteON, 5-7=emphasis.  $1E = bits 1-4 on: BG + sprites
  ; displayed, greyscale/emphasis off.  (An old comment here wrongly called
  ; bit1 "background display" — bit3 is ScreenON; bit0 must stay 0.)
  lda #%00011110
  sta PPUMASK

  cli                  ; NMIs may fire now

MAIN:
  jsr WaitVBlank
  lda FRAME
  and #%00011111       ; act once every 32 frames
  bne MAIN
  ; ---- cycle the BACKGROUND palettes (was sprite palette $3F01, invisible
  ;      because no sprites are on screen) ----
  lda FRAME
  lsr
  lsr
  lsr
  lsr
  lsr                  ; FRAME / 32
  and #$0F
  tay                  ; palette row 0..15
  jsr SetBGPalettes
  jmp MAIN

; ---- wait for start of vblank, then for its end ----
WaitVBlank:
  lda PPUSTATUS
  and #$80
  beq WaitVBlank       ; wait until bit 7 set (vblank began)
_wait_end:
  lda PPUSTATUS
  and #$80
  bne _wait_end        ; wait until bit 7 clear (vblank ended)
  rts

; ---- write PAL_R/G/B[Y] into all four BG palettes ----
; Writes land at $3F01/$3F05/$3F09/$3F0D (+1/+2 auto-increment) = colors
; 1/2/3 of BG palettes 0-3 (which live at $3F00/$3F04/$3F08/$3F0C).  The
; attribute table is $00 here, so every 2x2 tile block reads BG palette 0;
; writing all four identically keeps the screen uniform (and cycling) even
; if the attribute bytes were ever non-zero.  Clobbers X.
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
  ; Restore a known good PPU state: PPUADDR -> $2000 FIRST, then zero the
  ; scroll latches.  A bare $2005 pair leaves T in the pattern table
  ; ($3F00 & $8C1F = $0C00) -> all-black screen (see PROGRESS.md).
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL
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

; 16-step color cycle for palette entry 1 ($3F01). Every value verified
; against FCEUX's default NTSC palette (src/palettes/palettes.h):
; red -> orange -> yellow -> green -> teal -> blue -> purple -> pink.
; (The old table started with $0F/$0E/$0D, which are BLACK in that palette,
; so the first half of every cycle was invisible.)
PAL_R: .byte $06,$16,$17,$27,$18,$0A,$1A,$1C,$11,$21,$22,$13,$03,$14,$25,$26
PAL_G: .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAL_B: .byte $00,$00,$00,$00,$00,$00,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
; low bytes of the four BG palettes' COLOR-1 entries: $3F01 / $3F05 /
; $3F09 / $3F0D.  The BG palettes live at $3F00/$3F04/$3F08/$3F0C; the old
; $11/$15/$19/$1D landed in the sprite/mirror region — FCEUX reads BG colors
; from $3F00+attr*4+cid and showed grey because $3F01 was never written.
; Fixed 2026-12-21 (same bug as title.nes; see PROGRESS.md "Palette bug").
PAL_BASE: .byte $01,$05,$09,$0D

; ============================================================================
; CHR ROM (8 KiB): 2bpp tiles. Only tiles 0..3 are emitted; the rest of the
; CHR area is zero-filled by the linker (blank/black tiles).
;   tile 0: blank
;   tile 1: solid
;   tile 2: horizontal stripes (color 1)
;   tile 3: checkerboard (colors 1+2)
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