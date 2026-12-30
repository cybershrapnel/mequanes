; test_solid.nes - minimal solid-color ROM to verify FCEUX renders COLOR.
; Sets universal background ($3F00) and BG palette 0 entry 0 ($3F10) to NES
; color $16 (light pink/salmon), fills the nametable with blank tiles, turns
; on background rendering with PPUMASK bit0 (greyscale) CLEAR.
; Expected result: the ENTIRE screen is light pink (255,190,178).
; If FCEUX shows pink -> emulator+palette+pipeline all work.
; If FCEUX shows grey -> the emulator/build itself is broken.
PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014

.segment "HEADER"
  .byte $4E, $45, $53, $1A
  .byte 2          ; 2 x 16 KiB PRG = 32 KiB
  .byte 1          ; 1 x 8 KiB CHR
  .byte %00000001  ; mapper 0, horizontal mirroring, no trainer
  .byte 0          ; no PRG-RAM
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
  sta $4015        ; APU silence
  lda #$80
  sta $4017        ; inhibit frame-counter IRQ
  lda #%10000000   ; NMI on vblank, nametable base $2000, byte increment
  sta PPUCTRL
  lda #$00
  sta PPUMASK      ; rendering OFF during init

  ; clear OAM so no stray sprites appear
  ldx #$00
  lda #$00
_zoam:
  sta $0200,x
  inx
  bne _zoam
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA

  ; palette: $3F00 = $16 (universal background)
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$16
  sta PPUDATA
  ; palette: $3F10 = $16 (BG palette 0, color index 0 - the blank-tile color)
  lda #$3F
  sta PPUADDR
  lda #$10
  sta PPUADDR
  lda #$16
  sta PPUDATA
  ; ALSO set entry 0 of BG palettes 1/2/3 ($3F14/$3F18/$3F1C) to $16: if
  ; power-on attribute bytes are non-zero, tiles may read those palettes.
  lda #$3F
  sta PPUADDR
  lda #$14
  sta PPUADDR
  lda #$16
  sta PPUDATA
  lda #$3F
  sta PPUADDR
  lda #$18
  sta PPUADDR
  lda #$16
  sta PPUDATA
  lda #$3F
  sta PPUADDR
  lda #$1C
  sta PPUADDR
  lda #$16
  sta PPUDATA

  ; nametable: 30 rows x 32 cols, all tile $00 (blank -> color index 0)
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_trow:
  ldy #$00
_tcol:
  lda #$00
  sta PPUDATA
  iny
  cpy #32
  bne _tcol
  inx
  cpx #30
  bne _trow

  ; rendering ON: background enable (bit3) + leftmost-8px BG (bit1).
  ; bit0 (greyscale) MUST be 0.  %00001010
  lda #%00001010
  sta PPUMASK

_forever:
  jmp _forever

WaitVBlank:
  lda PPUSTATUS
  and #$80
  beq WaitVBlank
_wv2:
  lda PPUSTATUS
  and #$80
  bne _wv2
  rts

NMI:
  rti
IRQ:
  rti

.segment "CHRDATA"
; tile 0: blank.  Remaining 8 KiB CHR is zero-filled by the linker.
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00
; tile 1: solid (both pattern planes set -> color index 3)
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF