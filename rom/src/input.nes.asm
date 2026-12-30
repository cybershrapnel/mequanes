; ============================================================================
; input.nes — controller input + movable player sprite (mequanes)
; ----------------------------------------------------------------------------
; First INTERACTIVE rom: reads the D-pad ($4016 strobe/read) and moves a player
; sprite.  Proves the controller pipeline and the game-loop skeleton every
; game needs:  vblank-sync  ->  read input  ->  move  ->  OAM DMA.
;
; Controller protocol (ground truth: NESdev wiki + FCEUX input.cpp ReadGP):
;   write $1 then $0 to $4016 (strobe), then read $4016 eight times.  Each
;   read returns ONE button in bit 0, in order:
;       A, B, Select, Start, Up, Down, Left, Right
;   Reads past the 8th return 1 (official hardware behaviour).  $4017 = P2.
;
; The shift-in loop below lands the buttons as:
;       bit0=Right  bit1=Left  bit2=Down  bit3=Up
;       (bit4=Start bit5=Select bit6=B bit7=A)
;
; Based on sprite.nes.asm / template.nes.asm — every hard-won rule applies.
; ============================================================================

PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014
JOYPAD1   = $4016

; button bits in PAD after the shift-in read loop
RIGHT = %00000001
LEFT  = %00000010
DOWN  = %00000100
UP    = %00001000

.segment "ZEROPAGE"
FRAME:  .res 1        ; vblank counter
PAD:    .res 1        ; controller state (shifted in)
SPRX:   .res 1        ; player sprite X
SPRY:   .res 1        ; player sprite Y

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

  ; ---- palette: backdrop black, player sprite = white ----
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F
  sta PPUDATA         ; $3F00 universal backdrop = black
  ; sprite palette 0 colors 1-3 read from $3F11/$3F12/$3F13 (ppu.cpp:1595)
  lda #$3F
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda #$30
  sta PPUDATA         ; color 1 = white ($3F11)  <- the player
  lda #$30
  sta PPUDATA         ; color 2 (unused)
  lda #$30
  sta PPUDATA         ; color 3 (unused)

  ; reset scroll + VRAM latch to a known state
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; ---- player start position (screen centre-ish) ----
  lda #120
  sta SPRX
  sta SPRY

  ; ---- build OAM in $0200..$02FF: one player sprite ----
  ldx #$00
  lda #$00
_zero:
  sta $0200,x
  inx
  bne _zero
  ; sprite 0: Y=SPRY  tile=2 (solid block)  attr=$00 (palette 0)  X=SPRX
  lda SPRY
  sta $0200
  lda #2
  sta $0201
  lda #$00
  sta $0202
  lda SPRX
  sta $0203
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA          ; DMA $0200 -> OAM

  ; ---- rendering ON: BG + sprites ----
  lda #%00011010
  sta PPUMASK

  cli

; ---------------------------------------------------------------------------
; Main loop: one input+move update per frame (vblank-synced).
; ---------------------------------------------------------------------------
MAIN:
  jsr WaitVBlank
  jsr ReadPad

  lda PAD
  and #RIGHT
  bne _mv_right
  lda PAD
  and #LEFT
  bne _mv_left
  jmp _mv_uy
_mv_right:
  inc SPRX
  jmp _mv_uy
_mv_left:
  dec SPRX
_mv_uy:
  lda PAD
  and #DOWN
  bne _mv_down
  lda PAD
  and #UP
  bne _mv_up
  jmp _commit
_mv_down:
  inc SPRY
  jmp _commit
_mv_up:
  dec SPRY
_commit:
  ; push the new position into OAM sprite 0 and DMA it
  lda SPRY
  sta $0200
  lda SPRX
  sta $0203
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  jmp MAIN

; ---------------------------------------------------------------------------
; ReadPad: strobe $4016, then shift in 8 reads (A,B,Select,Start,Up,Down,
; Left,Right).  Result lands as bit0=Right bit1=Left bit2=Down bit3=Up.
; ---------------------------------------------------------------------------
ReadPad:
  lda #$01
  sta JOYPAD1         ; strobe high (resets the read sequence)
  lda #$00
  sta JOYPAD1         ; strobe low (latch)
  lda #$00
  sta PAD
  ldx #8
_rp:
  asl PAD             ; PAD <<= 1, make room for the new button in bit 0
  lda JOYPAD1         ; next button, bit 0 (advances the read pointer)
  ora PAD
  sta PAD
  dex
  bne _rp
  rts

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

.segment "CHRDATA"
; 8+8 planar tiles: bytes 0-7 = plane0 rows 0-7, bytes 8-15 = plane1 rows 0-7.
; bit7 = leftmost pixel.

; tile 0: blank
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: unused
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 2: player — solid block (plane0=$FF -> colour 1 = white)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tiles 3-5: unused (pad; CHR area is zero-filled to 8 KiB by the linker)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00