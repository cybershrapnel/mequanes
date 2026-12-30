; ============================================================================
; game.nes — "CATCH" (mequanes) — a small playable game
; ----------------------------------------------------------------------------
; Steer the player (white) with the D-pad LEFT/RIGHT to catch the falling
; block (red).  Each catch scores a point: it lights one of the 8 green pips
; across the top.  A missed block (falls past the bottom) respawns at a new
; x.  Deterministic + vblank-synced.
;
; Probe-friendly state mirrors:
;   $0300 = SCORE            (written every frame)
;   OAM buffer $0200:  sprite0=player  sprite1=block  sprites2-9=score pips
;     player X = $0203, block Y = $0204, block X = $0207
;   Controller: $4016 (protocol documented in input.nes.asm)
;
; Based on input.nes.asm / template.nes.asm — every hard-won rule applies.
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

LEFT  = %00000010
RIGHT = %00000001
START = %00010000

PLAYER_Y0    = 200       ; player's fixed row (screen is 240 tall)
BLOCK_X0     = 120       ; block start x (aligned with the player start)
PLAYER_X0    = 120
SCORE_RAM    = $0300     ; debug mirror so a Lua probe can read SCORE

; CHR tile indices (8+8 planar; cid = plane1<<1 | plane0)
T_BLANK  = 0
T_PLAYER = 2             ; plane0 -> cid 1 -> colour 1 (white)
T_BLOCK  = 3             ; plane1 -> cid 2 -> colour 2 (red)
T_PIP    = 4             ; plane0+1 -> cid 3 -> colour 3 (green)

.segment "ZEROPAGE"
FRAME:    .res 1
PAD:      .res 1
PLAYER_X: .res 1
BLOCK_X:  .res 1
BLOCK_Y:  .res 1
SCORE:    .res 1
LIVES:    .res 1
GAME_OVER:.res 1
TMP:      .res 1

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

  lda #$01
  sta $4015           ; APU: enable pulse 1 (channels default OFF after reset)
  lda #$80
  sta $4017           ; inhibit frame IRQ

  lda #%10000000      ; NMI on vblank, NT $2000, CHR base $0000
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
  lda #T_BLANK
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

  ; ---- palette: black backdrop; sprite colours 1-3 = white/red/green ----
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F
  sta PPUDATA         ; $3F00 universal backdrop = black
  lda #$3F            ; sprite palette 0 colors 1-3 at $3F11/$3F12/$3F13
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda #$30            ; colour 1 = white  (player)
  sta PPUDATA
  lda #$16            ; colour 2 = red    (block)
  sta PPUDATA
  lda #$18            ; colour 3 = olive  (pips)
  sta PPUDATA
  lda #$3F            ; sprite palette 1 colors 1-3 at $3F15/$3F16/$3F17
  sta PPUADDR
  lda #$15
  sta PPUADDR
  lda #$11            ; colour 1 = blue   (lives)
  sta PPUDATA
  lda #$11
  sta PPUDATA
  lda #$11
  sta PPUDATA

  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; ---- init game state ----
  lda #PLAYER_X0
  sta PLAYER_X
  lda #BLOCK_X0
  sta BLOCK_X
  lda #$00
  sta BLOCK_Y
  sta SCORE
  sta GAME_OVER
  lda #3
  sta LIVES

  ; ---- build OAM in $0200..$02FF ----
  ldx #$00
  lda #$00
_zero:
  sta $0200,x
  inx
  bne _zero
  ; sprite 0 = player: Y=PLAYER_Y0 tile=T_PLAYER attr=0 X=PLAYER_X
  lda #PLAYER_Y0
  sta $0200
  lda #T_PLAYER
  sta $0201
  lda #$00
  sta $0202
  lda PLAYER_X
  sta $0203
  ; sprite 1 = block: Y=BLOCK_Y tile=T_BLOCK attr=0 X=BLOCK_X
  lda BLOCK_Y
  sta $0204
  lda #T_BLOCK
  sta $0205
  lda #$00
  sta $0206
  lda BLOCK_X
  sta $0207
  ; sprites 2-9 = score pips: Y=8 tile=0(blank) attr=0 X=8+16*(i)
  ldy #2
_pip:
  tya
  asl a
  asl a
  tax                 ; X = sprite*4 = OAM offset
  lda #8
  sta $0200,x         ; Y
  lda #0
  sta $0201,x         ; tile = blank (invisible until lit)
  lda #$00
  sta $0202,x         ; attr
  tya
  sec
  sbc #2
  asl a
  asl a
  asl a
  asl a
  clc
  adc #8
  sta $0203,x         ; X = 8 + 16*(sprite-2)
  iny
  cpy #10
  bne _pip
  ; sprites 10-12 = lives (blue blocks bottom-right, attr=1 -> palette 1)
  lda #224
  sta $0228
  lda #2
  sta $0229
  lda #$01
  sta $022A
  lda #200
  sta $022B
  lda #224
  sta $022C
  lda #2
  sta $022D
  lda #$01
  sta $022E
  lda #216
  sta $022F
  lda #224
  sta $0230
  lda #2
  sta $0231
  lda #$01
  sta $0232
  lda #232
  sta $0233
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA          ; DMA $0200 -> OAM

  lda #%00011010      ; rendering ON: BG + sprites
  sta PPUMASK

  cli

; ---------------------------------------------------------------------------
; Main loop: one game update per frame (vblank-synced).
; ---------------------------------------------------------------------------
MAIN:
  lda GAME_OVER
  beq _game_active      ; short branch; the far freeze label needs an absolute jmp
  jmp _gameover_freeze  ; (Bcc/Jcc only reach +/-128 bytes)
_game_active:
  jsr WaitVBlank
  jsr ReadPad

  ; ---- player horizontal movement, clamped to 0..248 ----
  lda PAD
  and #LEFT
  bne _move_l
  lda PAD
  and #RIGHT
  bne _move_r
  jmp _fall
_move_l:
  lda PLAYER_X
  beq _fall           ; already at 0
  dec PLAYER_X
  jmp _fall
_move_r:
  lda PLAYER_X
  cmp #248
  bcs _fall           ; already at 248
  inc PLAYER_X

_fall:
  inc BLOCK_Y
  ; ---- catch check: block on the player's row + within 8px horizontally ----
  lda BLOCK_Y
  cmp #PLAYER_Y0
  bne _miss
  lda BLOCK_X
  sec
  sbc PLAYER_X
  bcs _absd
  eor #$FF
  clc
  adc #1
_absd:
  cmp #8
  bcs _miss           ; too far apart -> not a catch
  ; ---- CATCH: score + light a pip ----
  inc SCORE
  jsr SfxCatch
  lda SCORE
  cmp #9
  bcs _respawn        ; past 8: all pips already lit
  asl a
  asl a
  clc
  adc #5              ; pip tile-byte offset = 4*SCORE + 5 = 9 + 4*(SCORE-1)
  tax
  lda #T_PIP
  sta $0200,x         ; light this pip
  jmp _respawn

_miss:
  lda BLOCK_Y
  cmp #232
  bcc _commit         ; still falling -> commit
  ; ---- missed: block fell off the bottom -> lose a life ----
  dec LIVES
  jsr SfxMiss
  lda LIVES
  cmp #2
  bne _ml2
  lda #0
  sta $0231           ; hide life sprite 12 (2 left)
  jmp _respawn
_ml2:
  lda LIVES
  cmp #1
  bne _ml1
  lda #0
  sta $022D           ; hide life sprite 11 (1 left)
  jmp _respawn
_ml1:
  lda #0
  sta $0229           ; hide life sprite 10 (0 lives left)
  lda #1
  sta GAME_OVER
  jsr SfxOver
_respawn:
  lda #$00
  sta BLOCK_Y
  lda BLOCK_X
  clc
  adc #48
  and #$F8            ; next x: 8-aligned, wraps within 0..248
  sta BLOCK_X

_commit:
  lda SCORE
  sta SCORE_RAM       ; debug mirrors for probes
  lda LIVES
  sta $0301
  lda GAME_OVER
  sta $0302
  ; push live positions into OAM (pips were lit in-place above)
  lda #PLAYER_Y0
  sta $0200
  lda PLAYER_X
  sta $0203
  lda BLOCK_Y
  sta $0204
  lda BLOCK_X
  sta $0207
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  jmp MAIN

_gameover_freeze:
  jsr WaitVBlank
  jsr ReadPad
  lda PAD
  and #START          ; Start pressed -> restart
  bne _do_restart
  jmp _gameover_freeze
_do_restart:
  jmp RESET           ; full re-init (also re-enables pulse 1 for sound)

; ---------------------------------------------------------------------------
; ReadPad: strobe $4016, shift in 8 reads (A,B,Select,Start,Up,Down,Left,
; Right) -> bit0=Right bit1=Left bit2=Down bit3=Up.
; ---------------------------------------------------------------------------
ReadPad:
  lda #$01
  sta JOYPAD1
  lda #$00
  sta JOYPAD1
  lda #$00
  sta PAD
  ldx #8
_rp:
  asl PAD
  lda JOYPAD1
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

; ---------------------------------------------------------------------------
; APU sound effects (pulse 1). A channel is "playing" (FCEUX sound.get()
; volume>0) when: timer in 8..0x7FF, CheckFreq passes ($4001 bit3 set -> $08),
; and lengthcount>0 (loaded by the $4003 write). $4000=%1001_1111: 50% duty,
; length runs (bit5=0), constant volume (bit4=1), vol=***
; ---------------------------------------------------------------------------
SfxCatch:                 ; happy high blip ~660 Hz, length 20
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A9
  sta $4002
  lda #$10
  sta $4003
  rts

SfxMiss:                  ; low buzz ~200 Hz, length 20
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$2E
  sta $4002
  lda #$12
  sta $4003
  rts

SfxOver:                  ; game-over low tone ~120 Hz, length 40
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A3
  sta $4002
  lda #$23
  sta $4003
  rts

NMI:
  inc FRAME
  rti

IRQ:
  rti

.segment "CHRDATA"
; 8+8 planar tiles: bytes 0-7 = plane0 rows 0-7, bytes 8-15 = plane1 rows 0-7.

; tile 0: blank
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: unused
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 2: player — solid (cid 1 = white)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 3: block — solid (cid 2 = red)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

; tile 4: pip — solid (cid 3 = green)
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

; tiles 5+: unused padding (CHR zero-fills to 8 KiB)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00