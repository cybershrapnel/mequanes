; ============================================================================
; runner.nes — "DODGE" (mequanes) — a side-scrolling runner game
; ----------------------------------------------------------------------------
; The world scrolls left (smooth $2005 BG scroll).  You are the white block on
; the LEFT edge; red obstacles stream in from the right.  Move UP/DOWN to dodge
; them.  Each obstacle that streams past you = +1 score.  Touch one = lose a
; life (brief invulnerability).  3 lives; at 0 -> GAME OVER screen.  Reach
; WIN_SCORE (100) -> YOU WIN screen.  Start on either end screen -> title.
;
; Screens: GAME_STATE 0=TITLE (MEQUANES + checker border, from title.nes.asm)
; -> Start -> 1=PLAY (this game) -> 2=OVER / 3=WIN.  Screen changes redraw
; the nametable with rendering OFF (rule-8 safe; the main loop runs after
; vblank).  The digit HUD stays visible on end screens = final score display.
;
; Probe-friendly state mirrors (written every frame in _commit):
;   $0300 = SCORE        $0301 = LIVES      $0302 = GAME_OVER
;   $0303 = PLAYER_Y     $0304 = OBS0_X     $0305 = OBS0_Y
;   $0306 = SPEED        (obstacle px/frame; ramps 2->5, +1 per 5 dodges)
;   $0307 = SCORE+1      (score high byte; SCORE $0300 is the low byte)
;   $0308 = GAME_STATE   (0=TITLE 1=PLAY 2=OVER 3=WIN; written at transitions,
;                         LATE — only once the new screen is fully drawn)
;   Debug mirrors (written every frame in MAIN, kept for probes):
;   $0309 = GAME_STATE (dispatcher's view)   $030A = DTICK
;   $030B = FRAME (NMI counter — climbs once per rendered frame)
;
; Reuses the proven framework: template rules 1-9, Catch's ReadPad / game loop /
; lives / game-over / restart / APU sfx, scroll.nes's two-$2005 scroll.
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

; controller bits as landed by ReadPad (bit0=Right bit1=Left bit2=Down bit3=Up)
UP    = %00001000
DOWN  = %00000100
START = %00010000

PLAYER_X0 = 24          ; player is pinned to the left edge
PLAYER_Y0 = 120         ; start centered
INVULN_FRAMES = 60      ; ~1s of grace after a hit

; CHR tile indices (8+8 planar; cid = plane1<<1 | plane0)
T_BLANK  = 0
T_SOLID1 = 1            ; plane0 -> cid 1
T_SOLID2 = 2            ; plane1 -> cid 2
T_DIG0   = 3            ; score digit tiles '0'-'9' = $03-$0C (see CHRDATA)

; screen states (GAME_STATE zpage; mirror $0308)
ST_TITLE = 0
ST_PLAY  = 1
ST_OVER  = 2
ST_WIN   = 3
WIN_SCORE = 100         ; reach this score -> YOU WIN screen

; glyph tiles (7x7 font, plane0 -> color 1; see CHRDATA).  M..S copied
; verbatim from title.nes.asm (verified); G,O,V,R,Y,W,I,P,T are new.
T_CHECKER = 13          ; checkerboard border tile (title.nes.asm tile 3)
T_M = 14
T_E = 15
T_Q = 16
T_U = 17
T_A = 18
T_N = 19
T_S = 20
T_G = 21
T_O = 22
T_V = 23
T_R = 24
T_Y = 25
T_W = 26
T_I = 27
T_P = 28
T_T = 29

.segment "ZEROPAGE"
FRAME:     .res 1
PAD:       .res 1
TMP:       .res 1
PLAYER_Y:  .res 1
SCROLL_X:  .res 1
SCORE:     .res 2       ; 16-bit dodge counter (lo at SCORE, hi at SCORE+1)
D_ONES:    .res 1       ; HUD odometer digits (0-9 each; sprites 7-9)
D_TENS:    .res 1
D_HUND:    .res 1
LIVES:     .res 1
GAME_OVER: .res 1
RNG:       .res 1
INVULN:    .res 1
SPEED:     .res 1       ; obstacle px/frame (difficulty ramp 2->5)
DTICK:     .res 1       ; dodges counted toward the next SPEED bump
OBSX:      .res 3       ; obstacle X (screen px), index 0..2
OBSY:      .res 3       ; obstacle Y
VY:        .res 3       ; obstacle vertical drift (+1/-1 px/frame; moving lanes)
GAME_STATE:.res 1       ; ST_TITLE/ST_PLAY/ST_OVER/ST_WIN (mirror $0308);
                       ; doubles as the _do_game_init entry flag (ZP is full)

.segment "HEADER"
  .byte $4E, $45, $53, $1A
  .byte 2               ; 2 x 16 KiB PRG
  .byte 1               ; 1 x 8 KiB CHR
  .byte %00000001       ; mapper 0, horizontal mirror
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
  sta $4015             ; APU: enable pulse 1 (channels default OFF)
  lda #$80
  sta $4017             ; inhibit frame IRQ

  lda #%10000000        ; NMI on vblank, NT $2000, CHR base $0000
  sta PPUCTRL
  lda #$00
  sta PPUMASK           ; rendering OFF while initializing
  lda #ST_TITLE
  sta GAME_STATE        ; boot starts at the title screen
  jmp _do_game_init     ; shared init: boot (->title) and TITLE->PLAY both use it
_to_play_entry:
  lda #ST_PLAY          ; TITLE -> PLAY transition entry (skips hw re-init)
  sta GAME_STATE
  lda #$00
  sta PPUMASK           ; rendering OFF: init redraws nametables (rule 8)
_do_game_init:

  ; ---- fill nametables rows 0..29 with vertical stripes (scrolls) ----
  ; BOTH $2000 AND $2400 (NT0 + NT1): the BG fetcher wraps past nametable
  ; column 31 (ht carry -> h bit -> $2400+ fetch).  FCEUX's NROM::Power maps
  ; $2400 to SEPARATE storage (vnapage[1] = NTARAM+$400, ignoring the header's
  ; horizontal-mirror bit), so a single-NAM fill leaves the wrap reading blank
  ; -> black wedge on the right growing as 256-(scroll mod 256) px.  On real HW
  ; (horizontal mirror) $2400 IS $2000's RAM, so the second fill is harmless.
  ; Fill both + both attribute tables.  See PROGRESS.md "Wrap wedge".
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _fill_stripes
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _fill_stripes
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs

  ; ---- palette ----
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$0F
  sta PPUDATA           ; $3F00 universal backdrop = black
  ; BG palette 0 colors 1-2 at $3F01-$3F02 (stripe colors)
  lda #$3F
  sta PPUADDR
  lda #$01
  sta PPUADDR
  lda #$18
  sta PPUDATA           ; color1 = olive  (stripe A)
  lda #$0F
  sta PPUDATA           ; color2 = black  (stripe B)
  ; sprite palette 0 colors 1-2 at $3F11-$3F12 (player white, obstacle red)
  lda #$3F
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda #$30
  sta PPUDATA           ; color1 = white (player)
  lda #$16
  sta PPUDATA           ; color2 = red   (obstacle)
  ; sprite palette 1 color 1 at $3F15 (lives blue)
  lda #$3F
  sta PPUADDR
  lda #$15
  sta PPUADDR
  lda #$11
  sta PPUDATA           ; color1 = blue (lives)

  ; reset scroll + VRAM read/write latch to a known state (rule 9):
  ; PPUADDR -> $2000 FIRST — the palette writes above leave T in $3Fxx
  ; territory, and the first bare $2005 pair would compose V from that stale
  ; T (banded BG on FCEUX: right-anchored stripe strip, left columns black;
  ; nesemu does not model T and cannot catch this). THEN two $2005 writes.
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL

  ; ---- init game state ----
  lda #PLAYER_Y0
  sta PLAYER_Y
  lda #$00
  sta SCROLL_X
  sta SCORE
  sta SCORE+1
  sta GAME_OVER
  sta INVULN
  sta D_ONES
  sta D_TENS
  sta D_HUND
  lda #2
  sta SPEED
  sta DTICK
  lda #3
  sta LIVES
  lda #$5A
  sta RNG
  ; obstacles: staggered X (arrive at different times), varied Y lanes
  lda #248
  sta OBSX+0
  lda #168
  sta OBSX+1
  lda #88
  sta OBSX+2
  lda #40
  sta OBSY+0
  lda #120
  sta OBSY+1
  lda #200
  sta OBSY+2
  lda #1                 ; starting drift: +1 / -1 / +1 (respawns randomize)
  sta VY+0
  lda #255
  sta VY+1
  lda #1
  sta VY+2

  ; ---- build OAM shadow in $0200..$02FF ----
  ldx #$00
  lda #$FF               ; Y=$FF -> off-screen.  A tile-0 sprite is NOT
_zero:                   ; transparent: it still draws undefined color-0
  sta $0200,x            ; pixels ($3F10/$3F14 are never written).  Filling
                         ; with $FF parks all unused sprites at Y=255.
  inx
  bne _zero
  ; sprite 0 = player: Y=PLAYER_Y tile=T_SOLID1(attr0->white) X=PLAYER_X0
  lda PLAYER_Y
  sta $0200
  lda #T_SOLID1
  sta $0201
  lda #$00
  sta $0202
  lda #PLAYER_X0
  sta $0203
  ; sprite 1 = obstacle 0: tile=T_SOLID2(attr0->red)
  lda OBSY+0
  sta $0204
  lda #T_SOLID2
  sta $0205
  lda #$00
  sta $0206
  lda OBSX+0
  sta $0207
  ; sprite 2 = obstacle 1
  lda OBSY+1
  sta $0208
  lda #T_SOLID2
  sta $0209
  lda #$00
  sta $020A
  lda OBSX+1
  sta $020B
  ; sprite 3 = obstacle 2
  lda OBSY+2
  sta $020C
  lda #T_SOLID2
  sta $020D
  lda #$00
  sta $020E
  lda OBSX+2
  sta $020F
  ; sprites 4-6 = lives (blue, attr=1 -> sprite palette 1), bottom-right
  lda #224
  sta $0210
  lda #T_SOLID1
  sta $0211
  lda #$01
  sta $0212
  lda #200
  sta $0213
  lda #224
  sta $0214
  lda #T_SOLID1
  sta $0215
  lda #$01
  sta $0216
  lda #216
  sta $0217
  lda #224
  sta $0218
  lda #T_SOLID1
  sta $0219
  lda #$01
  sta $021A
  lda #232
  sta $021B
  ; sprites 7-9 = score digits (white; _commit sets tiles + leading-zero blanking)
  lda #8
  sta $021C
  lda #T_DIG0
  sta $021D
  lda #$00
  sta $021E
  lda #216
  sta $021F
  lda #8
  sta $0220
  lda #T_DIG0
  sta $0221
  lda #$00
  sta $0222
  lda #224
  sta $0223
  lda #8
  sta $0224
  lda #T_DIG0
  sta $0225
  lda #$00
  sta $0226
  lda #232
  sta $0227
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA            ; DMA $0200 -> OAM

  ; ---- screen decision: GAME_STATE says which screen to enter ----
  lda GAME_STATE
  cmp #ST_PLAY
  bne _init_title
  ; ---- PLAY (TITLE -> PLAY transition) ----
  sta $0308
  lda #%00011010        ; rendering ON: BG + sprites
  sta PPUMASK
  cli
  jmp MAIN
  ; ---- TITLE (boot) ----
_init_title:
  ldx #$00              ; clear state mirrors (probes read sane values on title)
  lda #$00
_clr_mir:
  sta $0300,x
  inx
  cpx #$09
  bne _clr_mir
  jsr _hide_all_sprites ; boot: hide the sprites the OAM build above created
  jsr draw_title        ; title screen over the fresh field (rendering off)
  jsr _restore_scroll   ; rule 9
  lda #ST_TITLE
  sta GAME_STATE
  sta $0308
  lda #15
  sta DTICK             ; START lockout (~250ms) on the title screen
  lda #%00011010        ; rendering ON: BG + sprites
  sta PPUMASK
  cli

; ---------------------------------------------------------------------------
; Main loop: state dispatcher, one update per frame (vblank-synced).
; ---------------------------------------------------------------------------
MAIN:
  jsr WaitVBlank
  jsr ReadPad
  lda DTICK
  sta $030A            ; DEBUG: lockout counter
  lda FRAME
  sta $030B            ; DEBUG: NMI frame counter (should climb every frame)
  lda GAME_STATE
  sta $0309            ; DEBUG: dispatcher's view of GAME_STATE
  cmp #ST_TITLE
  beq _title_tick
  cmp #ST_PLAY
  beq _play_tick
  jmp _end_tick
_title_tick:
  lda DTICK
  beq _tt_go
  dec DTICK               ; START lockout: a held button must not
  jmp MAIN                ; skip through to the next screen
_tt_go:
  lda PAD
  and #START
  beq MAIN
  jsr SfxDodge            ; confirmation blip: TITLE -> PLAY
  jmp _to_play_entry      ; START on title -> full game init -> PLAY
_end_tick:
  ; ---- victory jingle: note 2 fires 22 frames after note 1 (WIN only) ----
  lda GAME_STATE
  cmp #ST_WIN
  bne _et_nojingle
  lda SCORE+1
  beq _et_nojingle        ; not armed / already played
  dec SCORE+1
  bne _et_nojingle
  jsr SfxWin2             ; counter hit 0 -> note 2, exactly once
_et_nojingle:
  lda DTICK
  beq _et_go
  dec DTICK               ; START lockout (same reason)
  jmp MAIN
_et_go:
  lda PAD
  and #START
  beq MAIN
  jmp RESET               ; START on end screen -> back to title
_play_tick:

  ; ---- invulnerability countdown ----
  lda INVULN
  beq _no_inv
  dec INVULN
_no_inv:

  ; ---- player vertical movement, clamped 0..232 ----
  lda PAD
  and #UP
  bne _move_up
  lda PAD
  and #DOWN
  bne _move_down
  jmp _obstacles
_move_up:
  lda PLAYER_Y
  beq _obstacles          ; already at top
  dec PLAYER_Y
  jmp _obstacles
_move_down:
  lda PLAYER_Y
  cmp #232
  bcs _obstacles          ; already at bottom
  inc PLAYER_Y

; ---------------------------------------------------------------------------
; Obstacles: move each 2px/frame left.  Off the left edge -> respawn right at
; a pseudo-random lane + score (a dodge).  Overlap the player -> lose a life.
; ---------------------------------------------------------------------------
_obstacles:
  ldx #0
_obs_loop:
  lda OBSX,x
  cmp SPEED
  bcs _obs_canmove
  ; exited left: dodge! respawn right at a random lane, +1 score
  jsr _respawn
  inc SCORE
  bne _sc_nocarry
  inc SCORE+1
_sc_nocarry:
  inc D_ONES             ; HUD odometer (digits are the display, SCORE the count)
  lda D_ONES
  cmp #10
  bne _od_done
  lda #0
  sta D_ONES
  inc D_TENS
  lda D_TENS
  cmp #10
  bne _od_done
  lda #0
  sta D_TENS
  inc D_HUND
  lda D_HUND
  cmp #10
  bne _od_done
  lda #0
  sta D_HUND             ; odometer rolls 999 -> 000
_od_done:
  inc DTICK              ; difficulty ramp: every 5 dodges SPEED += 1 (cap 5)
  lda DTICK
  cmp #5
  bne _no_speedup
  lda #0
  sta DTICK
  lda SPEED
  cmp #5
  bcs _no_speedup
  inc SPEED
_no_speedup:
  jsr SfxDodge
  jmp _obs_collide
_obs_canmove:
  sec
  sbc SPEED
  sta OBSX,x
  ; vertical drift: Y += VY (+/-1), bounce at 0/248 via pre-add bounds
  ; checks (unsigned-safe).  Moving lanes: every Y gets swept over time,
  ; so no camping spot survives — the 8px grid is spawn-time only now.
  lda OBSY,x
  beq _y_force_up
  cmp #248
  bcs _y_force_dn
  clc
  adc VY,x
  sta OBSY,x
  jmp _y_done
_y_force_up:
  lda #1
  sta VY,x
  sta OBSY,x             ; 0 -> 1, drift up
  jmp _y_done
_y_force_dn:
  lda #255
  sta VY,x
  dec OBSY,x             ; 248 -> 247, drift down
_y_done:
_obs_collide:
  lda INVULN
  bne _obs_next           ; grace period: no collision
  lda OBSX,x
  sec
  sbc #PLAYER_X0
  bcs _dx_pos
  eor #$FF
  clc
  adc #1
_dx_pos:
  cmp #8
  bcs _obs_next           ; horizontally clear
  lda OBSY,x
  sec
  sbc PLAYER_Y
  bcs _dy_pos
  eor #$FF
  clc
  adc #1
_dy_pos:
  cmp #8
  bcs _obs_next           ; vertically clear
  ; ---- HIT: lose a life, brief invulnerability, respawn this obstacle ----
  dec LIVES
  jsr SfxHit
  lda #INVULN_FRAMES
  sta INVULN
  jsr _respawn
  jsr _update_lives
  lda LIVES
  bne _obs_next
  lda #1
  sta GAME_OVER           ; no lives left
  jsr SfxOver
_obs_next:
  inx
  cpx #3
  beq _obs_break         ; backward bne went out of range when the odometer
  jmp _obs_loop          ; grew the loop body — absolute jmp for the far edge
_obs_break:
  jmp _commit

; ---- write state mirrors + live OAM, DMA, loop ----
_commit:
  lda SCORE
  sta $0300
  lda LIVES
  sta $0301
  lda GAME_OVER
  sta $0302
  lda PLAYER_Y
  sta $0303
  lda OBSX+0
  sta $0304
  lda OBSY+0
  sta $0305
  lda SPEED
  sta $0306
  lda SCORE+1
  sta $0307               ; score high byte
  ; ---- score digit HUD (sprites 7-9 = hundreds/tens/ones, top-right) ----
  lda #8
  sta $0224               ; ones digit: always shown
  lda #T_DIG0
  clc
  adc D_ONES
  sta $0225
  lda D_TENS
  ora D_HUND
  bne _hud_tens
  lda #$FF
  sta $0220               ; tens hidden while score < 10
  jmp _hud_hund
_hud_tens:
  lda #8
  sta $0220
  lda #T_DIG0
  clc
  adc D_TENS
  sta $0221
_hud_hund:
  lda D_HUND
  bne _hud_hund_show
  lda #$FF
  sta $021C               ; hide hundreds while score < 100 (RESET inits it
  jmp _hud_done           ;  visible — the skip path must hide it explicitly)
_hud_hund_show:
  lda #8
  sta $021C
  lda #T_DIG0
  clc
  adc D_HUND
  sta $021D
_hud_done:
  lda PLAYER_Y
  sta $0200               ; player Y (X/tile/attr fixed)
  lda OBSY+0
  sta $0204
  lda OBSX+0
  sta $0207
  lda OBSY+1
  sta $0208
  lda OBSX+1
  sta $020B
  lda OBSY+2
  sta $020C
  lda OBSX+2
  sta $020F
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  ; ---- end-of-frame checks (only PLAY reaches here) ----
  lda GAME_OVER
  beq _chk_win
  jsr to_over             ; lives exhausted -> GAME OVER screen
  jmp MAIN
_chk_win:
  lda SCORE+1
  bne _do_win             ; score > 255 -> definitely >= WIN_SCORE
  lda SCORE
  cmp #WIN_SCORE
  bcc _no_win
_do_win:
  jsr to_win              ; score threshold reached -> YOU WIN screen
_no_win:
  jmp MAIN

; ---------------------------------------------------------------------------
; _respawn: put obstacle X (index in X) back at the right edge at a random
; lane Y.  Clobbers A only (X preserved for the caller's loop).
; ---------------------------------------------------------------------------
_respawn:
  lda #248
  sta OBSX,x
  jsr _next_rand
  and #%000011111         ; 0..31
  asl a
  asl a
  asl a                   ; *8 -> lanes 0,8,...,248.  8px granularity: every
  sta OBSY,x              ;   Y is within 7 of a lane, so no invincible
                           ;   camping spot (the old 32px lanes left Y=232
                           ;   safe from all).  Lanes 240/248 sit just
                           ;   off-screen: free dodges, never hit (dy>=8).
  jsr _next_rand         ; fresh byte -> drift direction (bit 5)
  and #%00100000
  bne _rp_vy_dn
  lda #1
  sta VY,x
  rts
_rp_vy_dn:
  lda #255               ; -1
  sta VY,x
  rts

; _next_rand: R = R*5+1 (mod 256) LCG; returns the FOLDED new byte in A
; (out = R ^ (R>>3)).  No X use.
; TWO fixes, both load-bearing:
;  1. clc before adc #1 — without it the *5 carry leaks into the +1 and the
;     map becomes R=5R+1+C1(R): from seed $5A that falls into a 3-STATE
;     CYCLE (measured in-game: lanes locked 96/72/184 forever).
;  2. the output fold — the raw LCG's low bits (lane source, bits 0-4) form
;     a closed subsystem (period 16-32); folding mixes the high bits in, so
;     the output inherits the full 256-state period: 32/32 lanes, uniform.
_next_rand:
  lda RNG
  asl a
  asl a                   ; *4
  clc
  adc RNG                 ; *5
  clc                     ; the *5 carry must NOT leak into the +1
  adc #1                  ; +1  (clean 5R+1 mod 256)
  sta RNG
  lsr a                   ; folded output R ^ (R>>3):
  lsr a                   ;  low bits (lane source) now mix in the high
  lsr a                   ;  bits -> no short-period subsystem
  eor RNG
  rts

; _update_lives: hide the life sprite matching the current LIVES count.
_update_lives:
  lda LIVES
  cmp #2
  bne _ul_1
  lda #$FF
  sta $0218               ; hide life sprite 6 (2 left) via Y=255 off-screen
  rts                     ; (a tile-0 sprite still draws undefined color-0 px)
_ul_1:
  lda LIVES
  cmp #1
  bne _ul_0
  lda #$FF
  sta $0214               ; hide life sprite 5 (1 left)
  rts
_ul_0:
  lda #$FF
  sta $0210               ; hide life sprite 4 (0 left)
  rts

; ---------------------------------------------------------------------------
; ReadPad: strobe $4016, shift in 8 reads (A,B,Select,Start,Up,Down,Left,
; Right) -> bit0=Right bit1=Left bit2=Down bit3=Up bit4=Start.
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
; APU sound effects (pulse 1).  "Playing" = timer 8..0x7FF + CheckFreq + length
; count>0.  $4000=%1001_1111: 50% duty, length runs, constant volume, vol=***
; ---------------------------------------------------------------------------
SfxDodge:                  ; happy high blip ~660 Hz, length 20
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A9
  sta $4002
  lda #$10
  sta $4003
  rts

SfxHit:                    ; low buzz ~200 Hz, length 20
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$2E
  sta $4002
  lda #$12
  sta $4003
  rts

SfxOver:                   ; game-over low tone ~120 Hz, length 40
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A3
  sta $4002
  lda #$23
  sta $4003
  rts

SfxWin1:                   ; victory jingle note 1: ~881 Hz, short (len idx 2)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$7E                 ; curfreq=$7E -> 111860/127 ~= 881 Hz
  sta $4002
  lda #$10                 ; length idx 2, freq-hi 0
  sta $4003
  rts

SfxWin2:                   ; victory jingle note 2: ~1316 Hz, long (len idx 4)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$54                 ; curfreq=$54 -> 111860/85 ~= 1316 Hz
  sta $4002
  lda #$20                 ; length idx 4, freq-hi 0
  sta $4003
  rts

; ---------------------------------------------------------------------------
; _fill_stripes: fill 30 rows x 32 cols at the CURRENT PPUADDR with alternating
; (T_SOLID1, T_SOLID2) vertical stripes.  Clobbers A/X/Y.
; _clear_attrs: 64 zero writes at the CURRENT PPUADDR (rule 6).  Clobbers A/X.
; ---------------------------------------------------------------------------
_fill_stripes:
  ldx #$00
_fs_row:
  ldy #16               ; 16 pairs of (stripeA, stripeB) = 32 tiles/row
_fs_pair:
  lda #T_SOLID1
  sta PPUDATA
  lda #T_SOLID2
  sta PPUDATA
  dey
  bne _fs_pair
  inx
  cpx #30
  bne _fs_row
  rts

_clear_attrs:
  ldx #64
_ca:
  lda #0
  sta PPUDATA
  dex
  bne _ca
  rts

; ---------------------------------------------------------------------------
; NMI: smooth horizontal scroll (two $2005 writes), frozen once game over.
; ---------------------------------------------------------------------------
NMI:
  inc FRAME
  lda GAME_STATE
  cmp #ST_PLAY
  bne _nmi_done          ; title/end screens are static (no scroll)
  inc SCROLL_X
  lda SCROLL_X
  sta PPUSCROLL          ; X scroll = pixel counter
  lda #$00
  sta PPUSCROLL          ; Y scroll = 0
_nmi_done:
  rti

IRQ:
  rti


; ---------------------------------------------------------------------------
; Screen drawing + state-transition helpers (title merge).
; Screen changes happen with rendering OFF (rule 8: the main loop runs after
; vblank, so nametable work here must not race the renderer).
; ---------------------------------------------------------------------------

; Rule 9: restore scroll + VRAM read/write latch to a known good state.
_restore_scroll:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL
  rts

; Hide sprites 0-9 (Y=255 = off-screen; sprites have no transparency).
_hide_all_sprites:
  ldx #$00
_has_loop:
  lda #$FF
  sta $0200,x
  inx
  cpx #$28
  bne _has_loop
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  rts

; Hide field sprites 0-6 only (player/obstacles/lives).  The digit HUD
; (sprites 7-9) keeps the final score visible on end screens.
_hide_field:
  ldx #$00
_hf_loop:
  lda #$FF
  sta $0200,x
  inx
  cpx #$1C
  bne _hf_loop
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  rts

; Clear nametable 0 (30x32 blank) + attribute table $23C0 (rule 6).
_clear_nt0:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #$00
_cn_row:
  ldy #32
_cn_col:
  lda #T_BLANK
  sta PPUDATA
  dey
  bne _cn_col
  inx
  cpx #30
  bne _cn_row
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  ldx #64
_cn_attr:
  lda #$00
  sta PPUDATA
  dex
  bne _cn_attr
  rts

; Checkerboard border (title.nes.asm style): top/bottom rows + left/right cols.
; Columns need a PPUADDR write per tile (auto-increment only steps +1, not
; the +32 a column needs).  _col_page draws X tiles at nametable hi=Y with
; the lo counter in TMP (+32 per tile, wrapping exactly at page boundaries:
; 7,8,8,5 tiles per page).  No 16-bit scratch needed (ZP is full).
_col_page:                 ; in: Y=hi, X=count, TMP=lo
_cp_loop:
  tya
  sta PPUADDR
  lda TMP
  sta PPUADDR
  lda #T_CHECKER
  sta PPUDATA
  clc
  lda TMP
  adc #32
  sta TMP
  dex
  bne _cp_loop
  rts

_border:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #32
_bt_loop:
  lda #T_CHECKER
  sta PPUDATA
  dex
  bne _bt_loop
  lda #$23
  sta PPUADDR
  lda #$A0
  sta PPUADDR
  ldx #32
_bb_loop:
  lda #T_CHECKER
  sta PPUDATA
  dex
  bne _bb_loop
  ; left column, rows 1-28 (pages $20-$23: 7,8,8,5 tiles)
  lda #$20
  sta TMP
  ldy #$20
  ldx #7
  jsr _col_page
  ldy #$21
  ldx #8
  jsr _col_page
  ldy #$22
  ldx #8
  jsr _col_page
  ldy #$23
  ldx #5
  jsr _col_page
  ; right column, rows 1-28 (pages $20-$23: 7,8,8,5 tiles)
  lda #$3F
  sta TMP
  ldy #$20
  ldx #7
  jsr _col_page
  ldy #$21
  ldx #8
  jsr _col_page
  ldy #$22
  ldx #8
  jsr _col_page
  ldy #$23
  ldx #5
  jsr _col_page
  rts

; Title screen: MEQUANES + WIN AT 100 + PRESS START + checker border.
draw_title:
  jsr _clear_nt0
  jsr _border
  lda #$21
  sta PPUADDR
  lda #$CC
  sta PPUADDR
  ldy #$00
_dt_title:
  lda TXT_TITLE,y
  sta PPUDATA
  iny
  cpy #8
  bne _dt_title
  lda #$22
  sta PPUADDR
  lda #$2B
  sta PPUADDR
  ldy #$00
_dt_goal:
  lda TXT_GOAL,y
  sta PPUDATA
  iny
  cpy #9
  bne _dt_goal
  lda #$22
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_dt_start_t:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt_start_t
  rts

; GAME OVER screen (final score stays on the digit HUD).
draw_over:
  jsr _clear_nt0
  lda #$21
  sta PPUADDR
  lda #$AB
  sta PPUADDR
  ldy #$00
_dt_over:
  lda TXT_OVER,y
  sta PPUDATA
  iny
  cpy #9
  bne _dt_over
  lda #$22
  sta PPUADDR
  lda #$4A
  sta PPUADDR
  ldy #$00
_dt_start_o:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt_start_o
  rts

; YOU WIN screen (final score stays on the digit HUD).
draw_win:
  jsr _clear_nt0
  lda #$21
  sta PPUADDR
  lda #$AC
  sta PPUADDR
  ldy #$00
_dt_win:
  lda TXT_WIN,y
  sta PPUDATA
  iny
  cpy #7
  bne _dt_win
  lda #$22
  sta PPUADDR
  lda #$4A
  sta PPUADDR
  ldy #$00
_dt_start_w:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt_start_w
  rts

; PLAY -> GAME OVER transition (called after _commit).
to_over:
  lda #$00
  sta PPUMASK
  lda #ST_OVER
  sta GAME_STATE        ; BEFORE the redraw: the NMI must stop scrolling,
                        ; its $2005 writes would clobber the T latch mid-draw
  jsr _hide_field
  jsr draw_over
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK
  lda #ST_OVER
  sta $0308             ; LATE: probes see the state only once drawn
  lda #15
  sta DTICK             ; START lockout (~250ms): hold-through protection
  rts

; PLAY -> YOU WIN transition (called after _commit).
to_win:
  lda #$00
  sta PPUMASK
  lda #ST_WIN
  sta GAME_STATE        ; BEFORE the redraw (NMI T-latch race, see to_over)
  jsr _hide_field
  jsr draw_win
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK
  lda #ST_WIN
  sta $0308             ; LATE: probes see the state only once drawn
  lda #15
  sta DTICK             ; START lockout (~250ms): hold-through protection
  jsr SfxWin1           ; victory note 1 now; note 2 scheduled below
  lda #22
  sta SCORE+1           ; jingle delay.  SCORE+1 is free on end screens
                        ; (WIN fires at score<=WIN_SCORE<256 -> hi byte 0;
                        ; _do_game_init re-zeros it; ZP is full, this is the
                        ; only spare byte).  _end_tick counts it down.
  rts

.segment "RODATA"
TXT_TITLE: .byte T_M,T_E,T_Q,T_U,T_A,T_N,T_E,T_S                   ; MEQUANES (8)
TXT_GOAL:  .byte T_W,T_I,T_N,T_BLANK,T_A,T_T,T_DIG0+1,T_DIG0,T_DIG0 ; WIN AT 100 (9)
TXT_START: .byte T_P,T_R,T_E,T_S,T_S,T_BLANK,T_S,T_T,T_A,T_R,T_T    ; PRESS START (11)
TXT_OVER:  .byte T_G,T_A,T_M,T_E,T_BLANK,T_O,T_V,T_E,T_R            ; GAME OVER (9)
TXT_WIN:   .byte T_Y,T_O,T_U,T_BLANK,T_W,T_I,T_N                    ; YOU WIN (7)

.segment "CHRDATA"
; 8+8 planar tiles: bytes 0-7 = plane0 rows 0-7, bytes 8-15 = plane1 rows 0-7.

; tile 0: blank
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: solid cid=1 (plane0) — player (white) / life (blue) / stripe A
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 2: solid cid=2 (plane1) — obstacle (red) / stripe B
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

; tiles 3-12: score digits '0'-'9' — 5x7 glyphs in plane0 (bits 7-3 = cols 0-4,
; bit 7 = leftmost pixel), plane1 = 0 -> cid 1 -> sprite palette 0 color 1 = white.
; Row 7 blank.  Bitmaps verified by pixel-count in probe_runner_hud.lua.
; glyph px totals: 0=19 1=10 2=14 3=14 4=14 5=17 6=15 7=11 8=17 9=15
; tile 3 '0'
  .byte $70,$88,$98,$A8,$C8,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 4 '1'
  .byte $20,$60,$20,$20,$20,$20,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 5 '2'
  .byte $70,$88,$08,$10,$20,$40,$F8,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 6 '3'
  .byte $F8,$10,$20,$10,$08,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 7 '4'
  .byte $10,$30,$50,$90,$F8,$10,$10,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 8 '5'
  .byte $F8,$80,$F0,$08,$08,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 9 '6'
  .byte $30,$40,$80,$F0,$88,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 10 '7'
  .byte $F8,$08,$10,$20,$40,$40,$40,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 11 '8'
  .byte $70,$88,$88,$70,$88,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 12 '9'
  .byte $70,$88,$88,$78,$08,$10,$60,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; ---- glyph tiles 13-29 (title merge) ----
; tile 13: checkerboard (title.nes.asm tile 3) - border
  .byte $AA,$55,$AA,$55,$AA,$55,$AA,$55
  .byte $55,$AA,$55,$AA,$55,$AA,$55,$AA
; tile 14 'M' (title.nes.asm, verbatim)
  .byte $41,$63,$55,$49,$41,$41,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 15 'E' (title.nes.asm, verbatim)
  .byte $7F,$40,$40,$7E,$40,$40,$7F,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 16 'Q' (title.nes.asm, verbatim)
  .byte $3E,$41,$41,$41,$41,$41,$3E,$03
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 17 'U' (title.nes.asm, verbatim)
  .byte $41,$41,$41,$41,$41,$41,$3E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 18 'A' (title.nes.asm, verbatim)
  .byte $3E,$41,$41,$7F,$41,$41,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 19 'N' (title.nes.asm, verbatim)
  .byte $41,$61,$51,$49,$45,$43,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 20 'S' (title.nes.asm, verbatim)
  .byte $3F,$60,$60,$3E,$03,$03,$7E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 21 'G' (new 7x7, bits 6-0, bit6=leftmost)
  .byte $3E,$41,$40,$5E,$41,$41,$3E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 22 'O'
  .byte $3E,$41,$41,$41,$41,$41,$3E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 23 'V'
  .byte $41,$41,$41,$41,$22,$14,$08,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 24 'R'
  .byte $7C,$42,$42,$7C,$48,$44,$42,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 25 'Y'
  .byte $41,$41,$22,$14,$08,$08,$08,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 26 'W'
  .byte $41,$41,$55,$55,$55,$2A,$14,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 27 'I'
  .byte $3E,$08,$08,$08,$08,$08,$3E,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 28 'P'
  .byte $7C,$42,$42,$7C,$40,$40,$40,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
; tile 29 'T'
  .byte $7E,$08,$08,$08,$08,$08,$08,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
