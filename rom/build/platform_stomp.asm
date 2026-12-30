; ============================================================================
; platform.nes — "MEQUANES PLATFORMER" (mequanes)
; ----------------------------------------------------------------------------
; A single-screen tile platformer built on every verified pattern in the repo:
;   * template v2 architecture: NMI-single-writer PPU (pattern 11), pacing
;     gate (12), NMI-sampled input + edge detect (13)
;   * runner.nes: title/end screens + checker border (_border/_col_page),
;     GAME_STATE machine with LATE $0308 mirror + START lockout (DTICK),
;     odometer digit HUD with leading-zero blanking, APU pulse-1 sfx recipes,
;     PPUMASK-off screen transitions (rule 8), rule-9 T-latch restores
;   * rule 10: BOTH nametables + both attr tables filled (FCEUX wrap safety)
;   * runner's tile-solid collision generalized to arbitrary tile maps via a
;     ROWPTR row-pointer table (ZP) + (LPTR),y indirect reads
;
; THE GAME: walk (LEFT/RIGHT, 2px/frame), jump (A, edge-triggered: VY=-8,
; gravity +1/frame, apex 36px — clears the 32px staircase rises).  Climb the
; five-platform staircase, grab 8 spinning coins (+1 each), stomp the patrol
; enemy (+5, bounce) or lose a life on side contact.  The pit (cols 14-16)
; kills on fall.  3 lives.  Touch the flag on the top platform -> YOU WIN.
; Screens: TITLE (MEQUANES / TO THE TOP / PRESS START) -> PLAY -> OVER/WIN
; -> START -> TITLE.  Identical state machine to runner.nes (proven).
;
; Physics constants (all verified by tools/plat_sim.py on nesemu):
;   jump apex 36px >= 32px rises; airtime ~16 frames * 2px = 32px reach
;   >= 24px pit; VY cap +8 prevents tile tunneling (8px tiles).
;
; Probe-friendly mirrors (written every PLAY frame in _commit):
;   $0300 SCORE lo   $0301 LIVES     $0302 GAME_OVER  $0303 P_Y
;   $0304 P_X        $0305 E_X       $0306 E_AL       $0307 SCORE hi
;   $0308 GAME_STATE (LATE: 0=TITLE 1=PLAY 2=OVER 3=WIN, written at
;                transitions only once the new screen is fully drawn)
;   Debug mirrors (every MAIN iteration): $0309 GAME_STATE  $030A DTICK
;   $030B FRAME.  Extra (every PLAY frame): $030C CMASK  $030D INVULN
;   $030E P_VY (signed)  $030F P_GR (grounded)
;   OAM shadow $0200: slot0 head Y, slot1 body Y, slot2 enemy Y/X ($020B),
;   coins slots 3-10 (Y at $020C+4i), lives 11-13, digits 14-16, flag 17-18.
;
; ZP: needs ~95 bytes -> rom/src/nes_big.cfg (ZEROPAGE $0002 size $00FE).
; Build (from repo root, git-bash):
;   ./toolchain/bin-msvc/ca65.exe rom/src/platform.nes.asm -o rom/build/platform.o && \
;   ./toolchain/bin-msvc/ld65.exe rom/build/platform.o -C rom/src/nes_big.cfg -o rom/build/platform.nes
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

; controller bits as landed by ReadPad (bit0=R bit1=L bit2=D bit3=U bit4=Start)
RIGHT = %00000001
LEFT  = %00000010
START = %00010000
A_BIT = %10000000

; game constants
P_X0  = 56               ; player spawn (feet at 224 = ground top)
P_Y0  = 200
JUMP_VY = $F8           ; -8 signed; apex = 8+7+...+1 = 36px
VY_CAP = 8              ; max fall speed (no 8px tile tunneling)
E_TOP = 216             ; enemy top y (8x8 sprite on ground: OAM Y = 215)
INVULN_FRAMES = 60
LAST_LEVEL = 2          ; index of the final level in LEVELS (flag -> YOU WIN)
DTICK_LOCK = 15         ; START lockout on title/end screens
CLEAR_TICKS = 90        ; "STAGE N" interlude length (frames); START skips
JINGLE_DELAY = 22       ; win jingle note-2 delay (frames)

; CHR tile indices (8+8 planar; cid = plane1<<1 | plane0)
T_BLANK    = 0
T_GROUND   = 1          ; cid1 sand + cid3 speckle
T_PLATFORM = 2          ; cid2 green
T_DIG0     = 3          ; digits '0'-'9' = tiles 3-12 (runner, verbatim)
T_CHECKER  = 13         ; border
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
T_H     = 30            ; new glyph (TO THE TOP)
T_COIN_A = 31           ; coin frames (spin anim alternates A/B every 16f)
T_COIN_B = 32
T_ENEMY  = 33
T_PHEAD  = 34           ; player = 2 stacked 8x8 sprites (head+body):
T_PBODY  = 35           ; NO 8x16 mode — PPUMASK bit5 is global, and a
T_FLAG_C = 36           ; blank half-sprite would draw color-0 garbage
T_FLAG_P = 37           ; (the "sprites have no transparency" trap)
T_SOLID  = 38           ; plain solid square (lives, attr=1 -> blue)

; screen states (GAME_STATE zpage; LATE mirror $0308)
ST_TITLE = 0
ST_PLAY  = 1
ST_OVER  = 2
ST_WIN   = 3
ST_CLEAR = 4           ; "STAGE N" interlude between levels

; OAM shadow slot layout ($0200 + 4*slot: +0=Y +1=tile +2=attr +3=X)
;   0 player head | 1 player body | 2 enemy | 3-10 coins | 11-13 lives
;   14-16 digits (hundreds/tens/ones) | 17 flag cloth | 18 flag pole

.segment "ZEROPAGE"
; --- framework (template v2 patterns 11-13) ---
FRAME:     .res 1       ; NMI body count
GATE:      .res 1       ; pacing gate (pattern 12)
PPUMASK_M: .res 1       ; PPUMASK the NMI applies every frame (pattern 11)
PAD_STATE: .res 1       ; held buttons (pattern 13)
PAD_EDGE:  .res 1       ; just-pressed
SCROLL_X:  .res 1       ; always 0 (static screen) — NMI writes them every
SCROLL_Y:  .res 1       ; frame (pattern 11 + T-latch hygiene)
; --- state machine ---
GAME_STATE:.res 1
DTICK:     .res 1       ; START lockout / jingle-free
JDELAY:    .res 1       ; win-jingle note-2 countdown (22 -> SfxWin2)
; --- scratch ---
TMP:       .res 1
TMP2:      .res 1
; --- player ---
P_X:       .res 1
P_Y:       .res 1
P_VY:      .res 1       ; signed -8..+8
P_GR:      .res 1       ; grounded flag
; --- enemy ---
E_X:       .res 1
E_VX:      .res 1       ; +1 / $FF (-1)
E_AL:      .res 1       ; alive
; --- score / HUD ---
SCORE:     .res 2
D_ONES:    .res 1
D_TENS:    .res 1
D_HUND:    .res 1
LIVES:     .res 1
GAME_OVER: .res 1
INVULN:    .res 1
CMASK:     .res 1       ; collected-coin bitmask (bit i = coin i)
LEVEL_NUM: .res 1       ; current level index (0 = LEVEL_DATA)
FLAG_X:    .res 1       ; current level's flag x (from FLAG_TBL)
FLAG_Y:    .res 1       ; current level's flag y (from FLAG_TBL)
COINXPTR:  .res 2       ; -> current level's coin-x table (COIN_TBL + n*16)
COINYPTR:  .res 2       ; -> current level's coin-y table (COINXPTR + 8)
E_LO:      .res 1       ; enemy patrol bounds (per level, from ENEMY_TBL)
E_HI:      .res 1
; --- collision ---
R0:        .res 1       ; row loop scratch
R1:        .res 1
R1P:       .res 1       ; R1+1 sentinel
LPTR:      .res 2       ; level-row pointer (for (LPTR),y)
ROWPTR:    .res 64      ; 32 rows x 2B: pointers into LEVEL_DATA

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

; ===========================================================================
; RESET / shared init
; ===========================================================================
RESET:
  sei
  cld
  ldx #$FF
  txs
  jsr WaitVBlank
  jsr WaitVBlank

  lda #$01
  sta $4015             ; APU: enable pulse 1 (channels default OFF!)
  lda #$80
  sta $4017             ; inhibit the frame IRQ

  lda #%10000000        ; NMI on vblank, NT base $2000, CHR base $0000
  sta PPUCTRL           ; (never changed again — the NMI need not re-apply it)
  lda #$00
  sta PPUMASK           ; rendering OFF while initializing (rule 8)
  sta PPUMASK_M         ; NMI must keep it OFF until a screen is ready
  lda #ST_TITLE
  sta GAME_STATE        ; boot starts at the title screen
  jmp _do_game_init     ; (level ptrs + ROWPTR built inside, LEVEL_NUM=0)

; TITLE -> PLAY transition entry (skips hw re-init; runner pattern)
_to_play_entry:
  lda #ST_PLAY
  sta GAME_STATE
  lda #$00
  sta PPUMASK
  sta PPUMASK_M
  jmp _do_game_init

_do_game_init:
  ; ---- palettes (BG palettes at $3F00+; NEVER $3F10+ for BG colors) ----
  ; backdrop = sky blue $22; pal0: c1 sand $27 (ground/text), c2 green $1A
  ; (platforms), c3 dark sand $17 (ground speckle).  Sprite pal0: c1 white
  ; $30, c2 red $16, c3 light gray $10.  Sprite pal1: c1 blue $11 (lives),
  ; c2 yellow $28 (coins).  $3F10 left untouched (backdrop mirror).
  lda #$3F
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$22
  sta PPUDATA           ; $3F00 backdrop = sky
  lda #$3F
  sta PPUADDR
  lda #$01
  sta PPUADDR
  lda #$27
  sta PPUDATA           ; $3F01 sand
  lda #$1A
  sta PPUDATA           ; $3F02 green
  lda #$17
  sta PPUDATA           ; $3F03 dark sand
  lda #$3F
  sta PPUADDR
  lda #$11
  sta PPUADDR
  lda #$30
  sta PPUDATA           ; $3F11 white
  lda #$16
  sta PPUDATA           ; $3F12 red
  lda #$10
  sta PPUDATA           ; $3F13 light gray
  lda #$3F
  sta PPUADDR
  lda #$15
  sta PPUADDR
  lda #$11
  sta PPUDATA           ; $3F15 blue (lives)
  lda #$28
  sta PPUDATA           ; $3F16 yellow (coins)

  ; ---- clear BOTH nametables + both attr tables (rule 10 insurance; the
  ; level blit overwrites NT0/NT1 on PLAY entry anyway) ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs

  ; rule 9: PPUADDR -> $2000 BEFORE any bare $2005 pair (T-latch hygiene)
  jsr _restore_scroll

  ; ---- level selection: boot AND every new game start at level 1 ----
  lda #0
  sta LEVEL_NUM
  jsr _load_level_ptrs   ; FLAG_X/Y + COINXPTR/Y for LEVEL_NUM
  jsr _build_rowptr      ; ROWPTR -> LEVELS[LEVEL_NUM]

  ; ---- fresh game state (boot + every PLAY entry) ----
  lda #P_X0
  sta P_X
  lda #P_Y0
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  lda #1               ; E_X set by _load_level_ptrs (per-level spawn)
  sta E_VX              ; first patrol direction: right
  lda #1
  sta E_AL
  lda #0
  sta SCORE
  sta SCORE+1
  sta D_ONES
  sta D_TENS
  sta D_HUND
  sta GAME_OVER
  sta INVULN
  sta CMASK
  sta JDELAY
  lda #3
  sta LIVES

  ; ---- build OAM shadow ($0200..$024B = slots 0-18) ----
  ldx #$00
_ofill:
  lda #$FF              ; Y=$FF = off-screen (sprites have NO transparency)
  sta $0200,x
  inx
  cpx #$4C
  bne _ofill
  ; slot 0: player head (tile attr0 -> white/red/gray via pal0)
  lda #P_Y0-1
  sta $0200
  lda #T_PHEAD
  sta $0201
  lda #0
  sta $0202
  lda #P_X0
  sta $0203
  ; slot 1: player body
  lda #P_Y0+7
  sta $0204
  lda #T_PBODY
  sta $0205
  lda #0
  sta $0206
  lda #P_X0
  sta $0207
  ; slot 2: enemy
  lda #E_TOP-1
  sta $0208
  lda #T_ENEMY
  sta $0209
  lda #0
  sta $020A
  lda E_X              ; per-level spawn (set by _load_level_ptrs)
  sta $020B
  ; slots 3-10: coins (attr=1 -> sprite pal1 -> yellow)
  ldy #$00
_oc_loop:
  tya
  asl a
  asl a
  tax
  lda (COINYPTR),y
  sec
  sbc #1                ; OAM Y = top-1
  sta $020C,x
  lda #T_COIN_A
  sta $020D,x
  lda #1
  sta $020E,x
  lda (COINXPTR),y
  sta $020F,x
  iny
  cpy #8
  bne _oc_loop
  ; slots 11-13: lives (attr=1 -> blue), bottom-right
  lda #224
  sta $022C
  lda #T_SOLID
  sta $022D
  lda #1
  sta $022E
  lda #200
  sta $022F
  lda #224
  sta $0230
  lda #T_SOLID
  sta $0231
  lda #1
  sta $0232
  lda #216
  sta $0233
  lda #224
  sta $0234
  lda #T_SOLID
  sta $0235
  lda #1
  sta $0236
  lda #232
  sta $0237
  ; slots 14-16: score digits (tiles patched by _commit; leading-zero blank)
  lda #8
  sta $0238
  lda #T_DIG0
  sta $0239
  lda #0
  sta $023A
  lda #216
  sta $023B
  lda #8
  sta $023C
  lda #T_DIG0
  sta $023D
  lda #0
  sta $023E
  lda #224
  sta $023F
  lda #8
  sta $0240
  lda #T_DIG0
  sta $0241
  lda #0
  sta $0242
  lda #232
  sta $0243
  ; slots 17-18: flag (cloth on top of pole, stands on the level's top platform)
  lda FLAG_Y
  sec
  sbc #1
  sta $0244
  lda #T_FLAG_C
  sta $0245
  lda #0
  sta $0246
  lda FLAG_X
  sta $0247
  lda FLAG_Y
  clc
  adc #7
  sta $0248
  lda #T_FLAG_P
  sta $0249
  lda #0
  sta $024A
  lda FLAG_X
  sta $024B
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA

  ; ---- screen decision ----
  lda GAME_STATE
  cmp #ST_PLAY
  bne _init_title
; ---- PLAY entry (TITLE -> PLAY) ----
_enter_play:
  jsr _draw_level       ; level over the cleared field (rendering still OFF)
  lda #%00011010        ; rendering ON: BG + sprites
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_PLAY
  sta $0308             ; LATE mirror: probes see PLAY only once drawn
  cli
  jmp MAIN
; ---- TITLE (boot) ----
_init_title:
  ldx #$00
  lda #$00
_clr_mir:
  sta $0300,x           ; mirrors read sane on the title screen
  inx
  cpx #$10
  bne _clr_mir
  jsr _hide_all_sprites ; the OAM build above made game sprites; hide them
  jsr draw_title        ; title screen over the cleared field (rendering off)
  jsr _restore_scroll   ; rule 9
  lda #ST_TITLE
  sta GAME_STATE
  sta $0308
  lda #DTICK_LOCK
  sta DTICK             ; START lockout (~250ms)
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  cli

; ===========================================================================
; Main loop: vblank-synced state dispatcher (one update per frame)
; ===========================================================================
MAIN:
  lda #$00
  sta GATE              ; pattern 12: let the next NMI run its body
  jsr WaitVBlank
  lda GAME_STATE
  sta $0309
  lda DTICK
  sta $030A
  lda FRAME
  sta $030B
  lda GAME_STATE        ; RELOAD: the mirror writes clobbered A (FRAME) —
  cmp #ST_TITLE         ; dispatching on FRAME sent everything to _end_tick
  beq _title_tick
  cmp #ST_PLAY
  beq _play_tick
  cmp #ST_CLEAR
  beq _clear_tick
  jmp _end_tick

_title_tick:
  lda DTICK
  beq _tt_go
  dec DTICK             ; lockout: a held button must not skip screens
  jmp MAIN
_tt_go:
  lda PAD_STATE
  and #START
  beq MAIN
  jsr SfxBlip           ; confirmation blip: TITLE -> PLAY
  jmp _to_play_entry

_end_tick:
  lda JDELAY            ; win jingle: note 2 fires JINGLE_DELAY frames
  beq _et_noj           ; after note 1 (event-based, pacing-proof)
  dec JDELAY
  bne _et_noj
  jsr SfxWin2
_et_noj:
  lda DTICK
  beq _et_go
  dec DTICK
  jmp MAIN
_et_go:
  lda PAD_STATE
  and #START
  beq MAIN
  jmp RESET             ; end screen -> title (full re-init)

; ---- STAGE N interlude: countdown (CLEAR_TICKS) or START to skip, then
;      _load_level into the next level.  Entered from _pf_win via to_clear. ----
_clear_tick:
  lda PAD_STATE
  and #START
  bne _ct_adv           ; START held: skip the interlude
  lda DTICK
  beq _ct_adv           ; countdown finished: advance
  dec DTICK
  jmp MAIN
_ct_adv:
  jsr _load_level
  lda #ST_PLAY
  sta GAME_STATE
  sta $0308             ; LATE mirror: probes see PLAY only once loaded
  jmp MAIN

; ===========================================================================
; PLAY tick: physics -> entities -> pickups -> goal -> commit
; ===========================================================================
_play_tick:
  lda INVULN
  beq _pt_noinv
  dec INVULN
_pt_noinv:
  ; ---- horizontal: 2px/frame, screen-bounded, tile collision per axis ----
  lda PAD_STATE
  and #(RIGHT|LEFT)
  beq _pt_vert
  and #RIGHT
  bne _pt_right
  lda P_X
  sec
  sbc #2
  bcs _pt_lset          ; borrow = at the left wall: no move
  jmp _pt_vert
_pt_lset:
  sta P_X
  jsr _colx_left
  jmp _pt_vert
_pt_right:
  lda P_X
  clc
  adc #2
  cmp #249
  bcc _pt_rset
  lda #248              ; right wall
_pt_rset:
  sta P_X
  jsr _colx_right
  ; ---- jump: A edge + grounded ----
_pt_vert:
  lda PAD_EDGE
  and #A_BIT
  beq _pt_nj
  lda P_GR
  beq _pt_nj
  lda #JUMP_VY
  sta P_VY
  lda #0
  sta P_GR
  jsr SfxJump
_pt_nj:
  ; ---- move Y, then gravity (move-first keeps the apex at exactly 36px) ----
  clc
  lda P_Y
  adc P_VY
  sta P_Y
  cmp #240
  bcs _pt_death         ; fell off the bottom: pit death
  jsr _coly
  clc
  lda P_VY
  adc #1
  bmi _pt_g1            ; VY is SIGNED: still rising — never clamp it
  cmp #(VY_CAP+1)       ; (unsigned cmp turned rising VY into +VY_CAP)
  bcc _pt_g1
  lda #VY_CAP
_pt_g1:
  sta P_VY
  jsr _enemy
  jsr _coins
  ; ---- flag goal: dx overlap -> dy overlap; more levels? -> next level,
  ;      final level -> WIN; any miss -> commit ----
  lda P_X
  sec
  sbc FLAG_X
  cmp #8
  bcc _pf1
  cmp #$F9
  bcs _pf1
  jmp _pf_miss
_pf1:
  lda P_Y
  sec
  sbc FLAG_Y
  cmp #16
  bcc _pf_win       ; dy in [0,15]   -> overlap
  cmp #$F1
  bcs _pf_win       ; dy in [241,255] -> overlap
  jmp _pf_miss      ; else: not at flag height
_pf_win:
  lda LEVEL_NUM     ; levels remain? -> "STAGE N" interlude, then next level
  cmp #LAST_LEVEL
  bcs _pf_last
  inc LEVEL_NUM
  jsr to_clear
  jmp MAIN
_pf_last:
  jsr to_win
  jmp MAIN
_pf_miss:
  jsr _commit
  lda GAME_OVER
  beq _pt_done
  jsr to_over
_pt_done:
  jmp MAIN

_pt_death:
  dec LIVES
  jsr SfxHit
  lda #INVULN_FRAMES
  sta INVULN
  jsr _update_lives
  jsr _respawn_player
  lda LIVES
  bne _pt_death_go
  lda #1
  sta GAME_OVER
  jsr SfxOver
_pt_death_go:
  jsr _commit
  lda GAME_OVER
  bne _pt_do2
  jmp MAIN
_pt_do2:
  jsr to_over
  jmp MAIN

; ---------------------------------------------------------------------------
; _coly: vertical collision.  VY<0 -> ceiling bonk; VY>=0 -> land or unground.
; Clobbers A/X/Y/TMP.  X=row scratch, Y=col for _solid.
; ---------------------------------------------------------------------------
_coly:
  lda P_VY
  bmi _coly_ceil
  lda P_Y               ; feet row = (P_Y+15)>>3
  clc
  adc #15
  lsr a
  lsr a
  lsr a
  tax
  lda P_X
  lsr a
  lsr a
  lsr a
  tay                   ; Y = col0
  jsr _solid
  beq _coly_c1          ; air under col0 -> try col1
_coly_land:
  txa                   ; P_Y = row*8 - 16
  asl a
  asl a
  asl a
  sec
  sbc #16
  sta P_Y
  lda #0
  sta P_VY
  lda #1                ; LANDED = grounded (was storing 0 — jumps died)
  sta P_GR
  rts
_coly_c1:
  lda P_X
  clc
  adc #7
  lsr a
  lsr a
  lsr a
  tay
  jsr _solid
  beq _coly_nognd    ; Z=1 = air under col1 -> no ground (bne was inverted:
  jmp _coly_land     ; solid must land, air must not)
_coly_nognd:
  lda #0                ; walked off an edge
  sta P_GR
  rts
_coly_ceil:
  lda P_Y               ; head row = P_Y>>3
  lsr a
  lsr a
  lsr a
  tax
  lda P_X
  lsr a
  lsr a
  lsr a
  tay
  jsr _solid
  beq _coly_c2
_coly_bonk:
  txa                   ; P_Y = (row+1)*8  (no INC A — clc/adc #1)
  clc
  adc #1
  asl a
  asl a
  asl a
  sta P_Y
  lda #0
  sta P_VY
  rts
_coly_c2:
  lda P_X
  clc
  adc #7
  lsr a
  lsr a
  lsr a
  tay
  jsr _solid
  beq _coly_done     ; Z=1 = air -> no bonk (was inverted)
  jmp _coly_bonk
_coly_done:
  rts

; ---------------------------------------------------------------------------
; _colx_right / _colx_left: horizontal tile collision after a 2px move.
; Checks the leading column over rows (P_Y>>3)..((P_Y+15)>>3).  Single-column
; resolution is sufficient for this level (all walls are 1-tile-thick sides;
; platforms are horizontal runs).
; ---------------------------------------------------------------------------
_colx_right:
  lda P_X
  clc
  adc #7
  lsr a
  lsr a
  lsr a
  tay                   ; Y = leading col
  lda P_Y
  lsr a
  lsr a
  lsr a
  sta R0
  lda P_Y
  clc
  adc #15
  lsr a
  lsr a
  lsr a
  sta R1
  clc
  adc #1
  sta R1P               ; sentinel = R1+1 (inclusive row loop)
  ldx R0
_cxr_loop:
  jsr _solid
  bne _cxr_solid     ; Z=0 = solid -> snap back (beq was inverted: it
_cxr_next:           ; snapped on air and never on walls)
  inx
  cpx R1P
  bcc _cxr_loop
  rts
_cxr_solid:
  tya                   ; P_X = col*8 - 8
  asl a
  asl a
  asl a
  sec
  sbc #8
  sta P_X
  rts

_colx_left:
  lda P_X
  lsr a
  lsr a
  lsr a
  tay                   ; Y = leading col
  lda P_Y
  lsr a
  lsr a
  lsr a
  sta R0
  lda P_Y
  clc
  adc #15
  lsr a
  lsr a
  lsr a
  sta R1
  clc
  adc #1
  sta R1P
  ldx R0
_cxl_loop:
  jsr _solid
  bne _cxl_solid     ; Z=0 = solid -> snap (was inverted, like _cxr)
_cxl_next:
  inx
  cpx R1P
  bcc _cxl_loop
  rts
_cxl_solid:
  tya
  cmp #31
  beq _cxl_wall         ; safety: col 31 would wrap (col+1)*8 to 0
  clc
  adc #1
  asl a
  asl a
  asl a
  sta P_X               ; P_X = (col+1)*8
  rts
_cxl_wall:
  lda #248
  sta P_X
  rts

; ---------------------------------------------------------------------------
; _solid: X = row (0..31), Y = col (0..31) -> Z flag set (=1) when the tile
; is air (0).  ROWPTR[r] gives the row's base; (LPTR),y reads the tile.
; Clobbers A only.
; ---------------------------------------------------------------------------
_solid:
  stx TMP2          ; caller's X (row) must survive: _cxr_loop counts X,
  txa               ; _coly_land/_coly_bonk re-read it after the call
  asl a             ; ROWPTR is 2 bytes per row — callers pass X = row
  tax
  lda ROWPTR,x
  sta LPTR
  lda ROWPTR+1,x
  sta LPTR+1
  lda (LPTR),y
  ldx TMP2          ; restore X FIRST — LDX SETS Z/N (real 6502 + nesemu),
  cmp #0             ; so the cmp must come AFTER the restore or the caller's
  rts                ; beq/bne would test the row value instead of the tile!

; ---------------------------------------------------------------------------
; _enemy: patrol [32,104] at 1px/frame; stomp (airborne + falling + feet in
; the top 8px) or side hit (lose a life).  The overlap window d = P_Y-216 is
; [-15,7]; the stomp sub-window d in [-15,-7] requires P_GR=0 AND P_VY>0 —
; a grounded player always has the gravity jitter VY=1, so P_GR is the only
; reliable "actually falling" signal.
; ---------------------------------------------------------------------------
_enemy:
  lda E_AL
  bne _en_mvt
  rts                   ; dead: skip entirely
_en_mvt:
  clc
  lda E_X
  adc E_VX
  sta E_X
  lda E_X
  cmp E_LO
  bcs _en_hi
  lda E_LO
  sta E_X
  lda #1
  sta E_VX
_en_hi:
  lda E_X
  cmp E_HI
  bcc _en_col
  lda E_HI
  sta E_X
  lda #255
  sta E_VX
_en_col:
  lda INVULN
  bne _en_done          ; grace period
  lda E_X
  sec
  sbc P_X
  cmp #8
  bcc _en_dx
  cmp #$F9
  bcs _en_dx
  rts                   ; dx clear
_en_dx:
  lda P_Y
  sec
  sbc #E_TOP
  cmp #8
  bcc _en_dy
  cmp #$F1
  bcs _en_dy
  rts                   ; dy clear
_en_dy:
  lda P_VY
  beq _en_hit
  bmi _en_hit           ; rising or still: side hit
  lda P_GR
  bne _en_hit           ; grounded: side hit
  lda P_Y
  sec
  sbc #E_TOP
  cmp #$F1
  bcc _en_hit           ; d in [0,7]: too deep
  cmp #$FA
  bcs _en_hit           ; d in [-6,-1]: too deep
  ; ---- STOMP ----
  lda #0
  sta E_AL
  lda #$FF
  sta $0208             ; hide enemy sprite (slot 2 Y)
  lda #$FB
  sta P_VY              ; bounce -5
  lda #0
  sta P_GR
  lda #5
  jsr SC_ADD
  jsr SfxStomp
  rts
_en_hit:
  dec LIVES
  jsr SfxHit
  lda #INVULN_FRAMES
  sta INVULN
  jsr _update_lives
  jsr _respawn_player
  lda LIVES
  bne _en_done
  lda #1
  sta GAME_OVER
  jsr SfxOver
_en_done:
  rts

; ---------------------------------------------------------------------------
; _coins: 8 fixed coins; overlap -> bitmask + score + hide sprite + blip.
; Y = coin index; X = 4*i scratch for the OAM offset.
; ---------------------------------------------------------------------------
_coins:
  ldy #$00
_co_loop:
  lda CMASK
  and COIN_BIT,y
  bne _co_next          ; already collected
  lda (COINXPTR),y
  sta TMP
  lda P_X
  sec
  sbc TMP
  cmp #8
  bcc _co_dx
  cmp #$F9
  bcs _co_dx
  jmp _co_next
_co_dx:
  lda (COINYPTR),y
  sta TMP
  lda P_Y
  sec
  sbc TMP
  cmp #8
  bcc _co_dy
  cmp #$F1
  bcs _co_dy
  jmp _co_next
_co_dy:
  lda CMASK
  ora COIN_BIT,y
  sta CMASK
  lda #1
  jsr SC_ADD
  tya
  asl a
  asl a
  tax
  lda #$FF
  sta $020C,x           ; hide this coin's sprite
  jsr SfxCoin
_co_next:
  iny
  cpy #8
  bne _co_loop
  rts

; ---------------------------------------------------------------------------
; SC_ADD: A = delta (1..9).  SCORE += delta (16-bit) + odometer carry chain.
; Clobbers A/TMP only.  (No per-frame division anywhere — runner lesson.)
; ---------------------------------------------------------------------------
SC_ADD:
  sta TMP
  clc
  lda SCORE
  adc TMP
  sta SCORE
  bne _sa_odom
  inc SCORE+1
_sa_odom:
  clc
  lda D_ONES
  adc TMP
  sta D_ONES
  cmp #10
  bcc _sa_done
  sec
  sbc #10
  sta D_ONES
  inc D_TENS
  lda D_TENS
  cmp #10
  bcc _sa_done
  sec
  sbc #10
  sta D_TENS
  inc D_HUND
_sa_done:
  rts

; ---------------------------------------------------------------------------
; _commit: state mirrors + live OAM + odometer HUD + DMA + (caller) end checks
; ---------------------------------------------------------------------------
_commit:
  lda SCORE
  sta $0300
  lda SCORE+1
  sta $0307
  lda LIVES
  sta $0301
  lda GAME_OVER
  sta $0302
  lda P_Y
  sta $0303
  lda P_X
  sta $0304
  lda E_X
  sta $0305
  lda E_AL
  sta $0306
  lda CMASK
  sta $030C
  lda INVULN
  sta $030D
  lda P_VY
  sta $030E
  lda P_GR
  sta $030F
  lda LEVEL_NUM
  sta $0310             ; level mirror for probes / speedrun
  ; player Y (head/body) + X
  lda P_Y
  sec
  sbc #1
  sta $0200
  clc
  adc #8
  sta $0204
  lda P_X
  sta $0203
  sta $0207
  lda E_X
  sta $020B
  ; coin spin animation: FRAME bit 4 picks tile A/B
  lda FRAME
  and #$10
  bne _ca_b
  lda #T_COIN_A
  jmp _ca_s
_ca_b:
  lda #T_COIN_B
_ca_s:
  sta TMP
  ldy #$00
_ca_loop:
  tya
  asl a
  asl a
  tax
  lda TMP
  sta $020D,x
  iny
  cpy #8
  bne _ca_loop
  ; odometer digit HUD (runner-verbatim logic, slot offsets 14-16)
  lda #8
  sta $0240             ; ones: always shown
  lda #T_DIG0
  clc
  adc D_ONES
  sta $0241
  lda D_TENS
  ora D_HUND
  bne _hud_tens
  lda #$FF
  sta $023C             ; tens hidden while score < 10
  jmp _hud_hund
_hud_tens:
  lda #8
  sta $023C
  lda #T_DIG0
  clc
  adc D_TENS
  sta $023D
_hud_hund:
  lda D_HUND
  bne _hud_hund_show
  lda #$FF
  sta $0238             ; hundreds hidden while score < 100
  jmp _hud_done
_hud_hund_show:
  lda #8
  sta $0238
  lda #T_DIG0
  clc
  adc D_HUND
  sta $0239
_hud_done:
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  rts

; ---------------------------------------------------------------------------
; _respawn_player / _update_lives / _build_rowptr / _draw_level / _blit_level
; ---------------------------------------------------------------------------
_respawn_player:
  lda #P_X0
  sta P_X
  lda #P_Y0
  sta P_Y
  lda #0
  sta P_VY
  lda #1
  sta P_GR
  rts

_update_lives:
  lda LIVES
  cmp #2
  bne _ul_1
  lda #$FF
  sta $0234             ; hide 3rd life (slot 13 Y) via off-screen
  rts
_ul_1:
  lda LIVES
  cmp #1
  bne _ul_0
  lda #$FF
  sta $0230             ; hide 2nd life (slot 12)
  rts
_ul_0:
  lda #$FF
  sta $022C             ; hide 1st life (slot 11)
  rts

; _load_level_ptrs: FLAG_X/Y + COINXPTR/Y from LEVEL_NUM.  FLAG_TBL is 2B per
; level (x,y); COIN_TBL is 16B per level ([x0..x7][y0..y7], contiguous — so
; the y pointer is just the x pointer + 8).
_load_level_ptrs:
  lda LEVEL_NUM
  asl a
  tax
  lda FLAG_TBL,x
  sta FLAG_X
  lda FLAG_TBL+1,x
  sta FLAG_Y
  lda LEVEL_NUM
  asl a
  asl a
  tax                 ; LEVEL_NUM * 4
  lda ENEMY_TBL,x
  sta E_LO
  lda ENEMY_TBL+1,x
  sta E_HI
  lda ENEMY_TBL+2,x
  sta E_X             ; enemy spawn (per level)
  lda LEVEL_NUM
  asl a
  asl a
  asl a                ; LEVEL_NUM * 16
  clc
  adc #<COIN_TBL
  sta COINXPTR
  lda #>COIN_TBL
  adc #0
  sta COINXPTR+1
  lda COINXPTR
  clc
  adc #8
  sta COINYPTR
  lda COINXPTR+1
  adc #0
  sta COINYPTR+1
  rts

; _load_level: flag reached and levels remain (LEVEL_NUM already incremented).
; Redraw + entity reset, SCORE/LIVES carry over.  Rendering OFF during the
; redraw (rule 8); _commit repositions the player/enemy sprites next frame, so
; only the coin (3-10) and flag (17-18) OAM slots need refreshing here.
_load_level:
  lda #$00
  sta PPUMASK
  sta PPUMASK_M        ; NMI keeps it OFF until the field is ready
  jsr _load_level_ptrs
  jsr _build_rowptr
  jsr _draw_level
  jsr _respawn_player
  lda #1               ; E_X set by _load_level_ptrs (per-level spawn)
  sta E_VX
  lda #1
  sta E_AL
  lda #0
  sta CMASK            ; coins respawn on the new level
  sta INVULN
  ldy #$00             ; coin OAM slots 3-10: unhide + reposition
_ll_co:
  tya
  asl a
  asl a
  tax
  lda (COINYPTR),y
  sec
  sbc #1
  sta $020C,x
  lda #T_COIN_A
  sta $020D,x
  lda #1
  sta $020E,x
  lda (COINXPTR),y
  sta $020F,x
  iny
  cpy #8
  bne _ll_co
  lda FLAG_Y           ; flag OAM slots 17-18
  sec
  sbc #1
  sta $0244
  lda #T_FLAG_C
  sta $0245
  lda FLAG_X
  sta $0247
  lda FLAG_Y
  clc
  adc #7
  sta $0248
  lda #T_FLAG_P
  sta $0249
  lda FLAG_X
  sta $024B
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  lda #%00011010       ; rendering ON: BG + sprites
  sta PPUMASK_M
  sta PPUMASK
  rts

; _build_rowptr: ROWPTR[r] = <LEVEL_DATA + r*32 (32 rows; guard rows 30-31
; exist so collision row math can never read past the table).
_build_rowptr:
  lda LEVEL_NUM
  asl a
  tax
  lda LEVELS,x
  sta LPTR
  lda LEVELS+1,x
  sta LPTR+1
  ldx #$00
_brp:
  lda LPTR
  sta ROWPTR,x
  lda LPTR+1
  sta ROWPTR+1,x
  clc
  lda LPTR
  adc #32
  sta LPTR
  lda LPTR+1
  adc #0
  sta LPTR+1
  inx
  inx
  cpx #64
  bne _brp
  rts

; _draw_level: blit LEVEL_DATA (30 rows) into NT0 AND NT1 + clear both attr
; tables (rule 10).  960 sequential $2007 writes from one PPUADDR fill rows
; linearly (nametable space is linear — same trick as runner's _fill_stripes).
_draw_level:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _blit_level
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _blit_level
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  rts

_blit_level:
  lda LEVEL_NUM
  asl a
  tax
  lda LEVELS,x
  sta LPTR
  lda LEVELS+1,x
  sta LPTR+1
  ldx #30
_bl_row:
  ldy #$00
_bl_col:
  lda (LPTR),y
  sta PPUDATA
  iny
  cpy #32
  bne _bl_col
  clc
  lda LPTR
  adc #32
  sta LPTR
  lda LPTR+1
  adc #0
  sta LPTR+1
  dex
  bne _bl_row
  rts

; ===========================================================================
; NMI: the single writer of presentation state (pattern 11).  Applies
; PPUMASK_M + scroll (always 0) from ZP, DMAs the OAM shadow, samples the
; pad with edge detect (pattern 13).  PPUCTRL is never rewritten (set once
; in RESET, nothing changes it).
; ===========================================================================
NMI:
  pha
  txa
  pha
  tya
  pha
  lda GATE
  bne _nmi_done
  inc GATE
  inc FRAME
  lda PPUMASK_M
  sta PPUMASK
  lda PPUSTATUS         ; read: clears VBlank + resets the T latch
  lda SCROLL_X
  sta PPUSCROLL
  lda SCROLL_Y
  sta PPUSCROLL
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  jsr ReadPad
_nmi_done:
  pla
  tay
  pla
  tax
  pla
  rti

; ---- pattern 13: strobe $4016, shift 8 reads into PAD_STATE (bit0=R
; bit1=L bit2=D bit3=U bit4=Start bit7=A), PAD_EDGE = (old EOR new) AND new.
ReadPad:
  lda PAD_STATE
  pha
  ldy #$01
  sty JOYPAD1
  dey
  sty JOYPAD1
  ldy #$08
_rdp_loop:
  lda JOYPAD1
  lsr a
  rol PAD_STATE
  dey
  bne _rdp_loop
  pla
  eor PAD_STATE
  and PAD_STATE
  sta PAD_EDGE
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

IRQ:
  rti

; ===========================================================================
; Screen drawing + transitions (runner patterns, verbatim where proven)
; ===========================================================================
_restore_scroll:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  lda #$00
  sta PPUSCROLL
  sta PPUSCROLL
  rts

; Hide ALL game sprites (slots 0-18).  Sprites have no transparency: Y=$FF
; is the only safe hide (a tile-0 sprite draws undefined color-0 pixels).
_hide_all_sprites:
  ldx #$00
_has_loop:
  lda #$FF
  sta $0200,x
  inx
  cpx #$4C
  bne _has_loop
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  rts

; Hide field sprites (slots 0-13 + flag 17-18); the digit HUD (14-16) stays
; visible on end screens = final score display.
_hide_field:
  ldx #$00
_hf_loop:
  lda #$FF
  sta $0200,x
  inx
  cpx #$38
  bne _hf_loop
  lda #$FF
  sta $0244
  sta $0245
  sta $0246
  sta $0247
  sta $0248
  sta $0249
  sta $024A
  sta $024B
  lda #$00
  sta OAMADDR
  lda #$02
  sta OAMDMA
  rts

; Clear nametable 0 (30x32 blank, rows counted from $00 — rule 4) + attrs.
_clear_nt:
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
  jsr _clear_attrs
  rts

_clear_attrs:
  ldx #64
_ca_attr:
  lda #$00
  sta PPUDATA
  dex
  bne _ca_attr
  rts

; Checkerboard border (title.nes style).  Columns need a PPUADDR write per
; tile (auto-increment steps +1, not +32): _col_page draws X tiles at nametable
; hi=Y with the lo counter in TMP (+32/tile; pages of 7,8,8,5 wrap exactly).
_col_page:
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

; NT1 mirror of _border (rule 10: BOTH nametables — FCEUX shows NT1, and a
; single-screen game must look identical whichever table is displayed).
_border_nt1:
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  ldx #32
_bt1_loop:
  lda #T_CHECKER
  sta PPUDATA
  dex
  bne _bt1_loop
  lda #$27
  sta PPUADDR
  lda #$A0
  sta PPUADDR
  ldx #32
_bb1_loop:
  lda #T_CHECKER
  sta PPUDATA
  dex
  bne _bb1_loop
  lda #$20
  sta TMP
  ldy #$24
  ldx #7
  jsr _col_page
  ldy #$25
  ldx #8
  jsr _col_page
  ldy #$26
  ldx #8
  jsr _col_page
  ldy #$27
  ldx #5
  jsr _col_page
  lda #$3F
  sta TMP
  ldy #$24
  ldx #7
  jsr _col_page
  ldy #$25
  ldx #8
  jsr _col_page
  ldy #$26
  ldx #8
  jsr _col_page
  ldy #$27
  ldx #5
  jsr _col_page
  rts

; TITLE: MEQUANES / TO THE TOP / PRESS START + checker border (same layout
; addresses as runner's verified title: r14c12 / r17c11 / r20c10).
draw_title:
  ; ---- NT0 (+attrs): clear, border, glyphs ----
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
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
  cpy #10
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
  ; ---- NT1 (+attrs): rule 10 — identical copy (FCEUX shows NT1) ----
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  jsr _border_nt1
  lda #$25
  sta PPUADDR
  lda #$CC
  sta PPUADDR
  ldy #$00
_dt1_title:
  lda TXT_TITLE,y
  sta PPUDATA
  iny
  cpy #8
  bne _dt1_title
  lda #$26
  sta PPUADDR
  lda #$2B
  sta PPUADDR
  ldy #$00
_dt1_goal:
  lda TXT_GOAL,y
  sta PPUDATA
  iny
  cpy #10
  bne _dt1_goal
  lda #$26
  sta PPUADDR
  lda #$8A
  sta PPUADDR
  ldy #$00
_dt1_start_t:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt1_start_t
  rts

; GAME OVER (final score stays on the digit HUD).
draw_over:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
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
  ; NT1 copy (rule 10)
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$25
  sta PPUADDR
  lda #$AB
  sta PPUADDR
  ldy #$00
_dt1_over:
  lda TXT_OVER,y
  sta PPUDATA
  iny
  cpy #9
  bne _dt1_over
  lda #$26
  sta PPUADDR
  lda #$4A
  sta PPUADDR
  ldy #$00
_dt1_start_o:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt1_start_o
  rts

; YOU WIN (final score stays on the digit HUD).
draw_win:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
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
  ; NT1 copy (rule 10)
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$25
  sta PPUADDR
  lda #$AC
  sta PPUADDR
  ldy #$00
_dt1_win:
  lda TXT_WIN,y
  sta PPUDATA
  iny
  cpy #7
  bne _dt1_win
  lda #$26
  sta PPUADDR
  lda #$4A
  sta PPUADDR
  ldy #$00
_dt1_start_w:
  lda TXT_START,y
  sta PPUDATA
  iny
  cpy #11
  bne _dt1_start_w
  rts

; PLAY -> GAME OVER (called after _commit; rendering OFF during the redraw,
; GAME_STATE set BEFORE the redraw — the NMI's $2005 writes would otherwise
; clobber the T latch mid-draw; $0308 written LATE).
to_over:
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_OVER
  sta GAME_STATE
  jsr _hide_field
  jsr draw_over
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_OVER
  sta $0308
  lda #DTICK_LOCK
  sta DTICK
  rts

; PLAY -> YOU WIN (flag touched).  Note 1 now, note 2 via JDELAY countdown.
to_win:
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_WIN
  sta GAME_STATE
  jsr _hide_field
  jsr draw_win
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_WIN
  sta $0308
  lda #DTICK_LOCK
  sta DTICK
  jsr SfxWin1
  lda #JINGLE_DELAY
  sta JDELAY
  rts

; PLAY -> STAGE N interlude (flag touched, levels remain; LEVEL_NUM already
; incremented).  Shows the "STAGE N+1" card; _clear_tick counts down
; CLEAR_TICKS (START skips) then calls _load_level into the new level.
to_clear:
  lda #$00
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_CLEAR
  sta GAME_STATE
  jsr _hide_field
  jsr draw_stage
  jsr _restore_scroll
  lda #%00011010
  sta PPUMASK_M
  sta PPUMASK
  lda #ST_CLEAR
  sta $0308
  lda #CLEAR_TICKS
  sta DTICK
  jsr SfxBlip
  rts

; draw_stage: "STAGE N" card into BOTH nametables (rule 10).  N = LEVEL_NUM+1
; as digit tile T_DIG0+LEVEL_NUM+1, written right after the 6 TXT_STAGE glyphs.
draw_stage:
  lda #$20
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$23
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$21
  sta PPUADDR
  lda #$AC
  sta PPUADDR
  ldy #$00
_ds_nt0:
  lda TXT_STAGE,y
  sta PPUDATA
  iny
  cpy #6
  bne _ds_nt0
  lda #T_DIG0
  clc
  adc LEVEL_NUM
  adc #1
  sta PPUDATA
  ; NT1 copy (rule 10)
  lda #$24
  sta PPUADDR
  lda #$00
  sta PPUADDR
  jsr _clear_nt
  lda #$27
  sta PPUADDR
  lda #$C0
  sta PPUADDR
  jsr _clear_attrs
  lda #$25
  sta PPUADDR
  lda #$AC
  sta PPUADDR
  ldy #$00
_ds_nt1:
  lda TXT_STAGE,y
  sta PPUDATA
  iny
  cpy #6
  bne _ds_nt1
  lda #T_DIG0
  clc
  adc LEVEL_NUM
  adc #1
  sta PPUDATA
  rts

; ===========================================================================
; APU sound effects (pulse 1).  Recipe verified on runner: $4000=%1001_1111
; (50% duty, length runs, constant volume, vol=*** $4001=$08 (sweep off);
; freq = 111860/(curfreq+1), curfreq = ($4003 bits0-2 << 8) | $4002.
; ===========================================================================
SfxBlip:                  ; title confirmation ~660 Hz (runner SfxDodge)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A9
  sta $4002
  lda #$10
  sta $4003
  rts

SfxJump:                  ; ~525 Hz (curfreq $D4 = 212)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$D4
  sta $4002
  lda #$10
  sta $4003
  rts

SfxCoin:                  ; ~990 Hz (curfreq $70 = 112)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$70
  sta $4002
  lda #$10
  sta $4003
  rts

SfxStomp:                 ; ~330 Hz (curfreq $152 = 338: lo $52, hi 1)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$52
  sta $4002
  lda #$11
  sta $4003
  rts

SfxHit:                   ; ~200 Hz (runner-verbatim)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$2E
  sta $4002
  lda #$12
  sta $4003
  rts

SfxOver:                  ; ~120 Hz (runner-verbatim)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$A3
  sta $4002
  lda #$23
  sta $4003
  rts

SfxWin1:                  ; jingle note 1 ~881 Hz (runner-verbatim)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$7E
  sta $4002
  lda #$10
  sta $4003
  rts

SfxWin2:                  ; jingle note 2 ~1316 Hz (runner-verbatim)
  lda #$9F
  sta $4000
  lda #$08
  sta $4001
  lda #$54
  sta $4002
  lda #$20
  sta $4003
  rts

; ===========================================================================
; Data
; ===========================================================================
.segment "RODATA"

TXT_TITLE: .byte T_M,T_E,T_Q,T_U,T_A,T_N,T_E,T_S                   ; MEQUANES (8)
TXT_GOAL:  .byte T_T,T_O,T_BLANK,T_T,T_H,T_E,T_BLANK,T_T,T_O,T_P   ; TO THE TOP (10)
TXT_START: .byte T_P,T_R,T_E,T_S,T_S,T_BLANK,T_S,T_T,T_A,T_R,T_T   ; PRESS START (11)
TXT_OVER:  .byte T_G,T_A,T_M,T_E,T_BLANK,T_O,T_V,T_E,T_R           ; GAME OVER (9)
TXT_WIN:   .byte T_Y,T_O,T_U,T_BLANK,T_W,T_I,T_N                   ; YOU WIN (7)
TXT_STAGE: .byte T_S,T_T,T_A,T_G,T_E,T_BLANK                       ; STAGE_ (6 + digit tile)

; LEVEL_DATA — generated by tools/gen_plat_level.py (32 rows x 32 cols)
; rows 0-29 = visible screen; rows 30-31 = guard (collision row math)
; 0=sky 1=ground 2=platform (any nonzero = solid)
; LEVEL_DATA
LEVEL_DATA:
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  0
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  1
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  2
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  3
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  4
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  5
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  6
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  7
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00    ; row  8 P row8 cols 26-30
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  9
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 10
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 11
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00    ; row 12 P row12 cols 21-25
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 13
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 14
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 15
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 16 P row16 cols 16-20
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 17
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 18
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 19
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 20 P row20 cols 11-15
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 21
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 22
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 23
  .byte $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 24 P row24 cols 6-10
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 25
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 26
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 27
  .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01    ; row 28 ground (pit 14-16)
  .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01    ; row 29 ground
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 30
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 31

; LEVEL2_DATA — generated by tools/gen_plat_level.py (32 rows x 32 cols)
; rows 0-29 = visible screen; rows 30-31 = guard (collision row math)
; 0=sky 1=ground 2=platform (any nonzero = solid)
; LEVEL2_DATA
LEVEL2_DATA:
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  0
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  1
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  2
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  3
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  4
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  5
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  6
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  7
  .byte $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  8 P row8 cols 1-5
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  9
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 10
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 11
  .byte $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 12 P row12 cols 6-10
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 13
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 14
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 15
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 16 P row16 cols 11-15
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 17
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 18
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 19
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 20 P row20 cols 16-20
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 21
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 22
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 23
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00    ; row 24 P row24 cols 21-25
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 25
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 26
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 27
  .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01    ; row 28 ground (pit 14-16)
  .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01    ; row 29 ground
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 30
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 31

; LEVEL3_DATA — generated by tools/gen_plat_level.py (32 rows x 32 cols)
; rows 0-29 = visible screen; rows 30-31 = guard (collision row math)
; 0=sky 1=ground 2=platform (any nonzero = solid)
; LEVEL3_DATA
LEVEL3_DATA:
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  0
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  1
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  2
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  3
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  4
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  5
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  6
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  7
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00    ; row  8 P row8 cols 26-30
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row  9
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 10
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 11
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00    ; row 12 P row12 cols 20-24
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 13
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 14
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 15
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 16 P row16 cols 14-18
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 17
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 18
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 19
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 20 P row20 cols 8-12
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 21
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 22
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 23
  .byte $00, $00, $02, $02, $02, $02, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 24 P row24 cols 2-6
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 25
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 26
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 27
  .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01    ; row 28 ground (pit 14-16)
  .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01    ; row 29 ground
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 30
  .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00    ; row 31

; FLAG_TBL: flag (x, y) per level — rect [x,x+7] x [y,y+15]
FLAG_TBL:
  .byte 224, 48       ; level flag (x, y)
  .byte 16, 48       ; level flag (x, y)
  .byte 224, 48       ; level flag (x, y)

; COIN_TBL: 16 bytes per level: [x0..x7][y0..y7] (sprite top-left px)
COIN_TBL:
  .byte 32, 64, 96, 120, 144, 184, 216, 232    ; level coin x
  .byte 216, 184, 152, 176, 120, 88, 56, 216   ; level coin y
  .byte 216, 184, 152, 128, 104, 64, 32, 16    ; level coin x
  .byte 216, 184, 152, 176, 120, 88, 56, 216   ; level coin y
  .byte 32, 80, 128, 176, 232, 16, 96, 240    ; level coin x
  .byte 184, 152, 120, 88, 56, 216, 216, 216   ; level coin y
COIN_BIT: .byte 1, 2, 4, 8, 16, 32, 64, 128

; ENEMY_TBL: patrol lo, hi, spawn (px) + pad per level — _enemy
; clamps E_X to [E_LO, E_HI]; spawn loaded into E_X by
; _load_level_ptrs.  ENTRIES ARE 4 BYTES (the ROM indexes them
; LEVEL_NUM*4 — a 3-byte entry would misalign every level after 0)
ENEMY_TBL:
  .byte 32, 104, 56, 0    ; level enemy (lo, hi, spawn, pad)
  .byte 176, 248, 184, 0    ; level enemy (lo, hi, spawn, pad)
  .byte 176, 248, 184, 0    ; level enemy (lo, hi, spawn, pad)

; LEVELS: per-level tile-table pointers (LEVEL_NUM indexes these)
LEVELS:     .word LEVEL_DATA, LEVEL2_DATA, LEVEL3_DATA
.segment "CHRDATA"
; 8+8 planar: bytes 0-7 = plane0 rows 0-7, bytes 8-15 = plane1 rows 0-7.
; cid = (plane1 bit << 1) | plane0 bit.  BG: attr all-zero -> palette 0
; (c1 sand / c2 green / c3 dark sand).  Sprites: attr0 -> $3F11-13,
; attr1 -> $3F15-16.

; tile 0: blank (sky — backdrop shows through cid 0)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$00, $00,$00, $00,$00, $00,$00

; tile 1: ground — sand (cid1) with dark-speckle rows (cid3)
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $00,$AA, $00,$55, $00,$AA, $00,$55

; tile 2: platform — solid green (cid2)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF

; tiles 3-12: digits '0'-'9' — runner.nes verbatim (5x7 plane0, white)
  .byte $70,$88,$98,$A8,$C8,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $20,$60,$20,$20,$20,$20,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $70,$88,$08,$10,$20,$40,$F8,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $F8,$10,$20,$10,$08,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $10,$30,$50,$90,$F8,$10,$10,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $F8,$80,$F0,$08,$08,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $30,$40,$80,$F0,$88,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $F8,$08,$10,$20,$40,$40,$40,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $70,$88,$88,$70,$88,$88,$70,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $70,$88,$88,$78,$08,$10,$60,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 13: checkerboard border (runner/title verbatim)
  .byte $AA,$55,$AA,$55,$AA,$55,$AA,$55
  .byte $55,$AA,$55,$AA,$55,$AA,$55,$AA

; tiles 14-29: font glyphs M E Q U A N S G O V R Y W I P T (runner verbatim)
  .byte $41,$63,$55,$49,$41,$41,$41,$00    ; M
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $7F,$40,$40,$7E,$40,$40,$7F,$00    ; E
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $3E,$41,$41,$41,$41,$41,$3E,$03    ; Q
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $41,$41,$41,$41,$41,$41,$3E,$00    ; U
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $3E,$41,$41,$7F,$41,$41,$41,$00    ; A
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $41,$61,$51,$49,$45,$43,$41,$00    ; N
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $3F,$60,$60,$3E,$03,$03,$7E,$00    ; S
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $3E,$41,$40,$5E,$41,$41,$3E,$00    ; G
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $3E,$41,$41,$41,$41,$41,$3E,$00    ; O
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $41,$41,$41,$41,$22,$14,$08,$00    ; V
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $7C,$42,$42,$7C,$48,$44,$42,$00    ; R
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $41,$41,$22,$14,$08,$08,$08,$00    ; Y
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $41,$41,$55,$55,$55,$2A,$14,$00    ; W
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $3E,$08,$08,$08,$08,$08,$3E,$00    ; I
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $7C,$42,$42,$7C,$40,$40,$40,$00    ; P
  .byte $00,$00,$00,$00,$00,$00,$00,$00
  .byte $7E,$08,$08,$08,$08,$08,$08,$00    ; T
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 30: 'H' (new 7x7, bits 6-0, bit6=leftmost — matches the E style)
  .byte $41,$41,$41,$7F,$41,$41,$41,$00
  .byte $00,$00,$00,$00,$00,$00,$00,$00

; tile 31: coin A (wide ring, cid2 -> yellow via attr=1)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$3C, $66,$66, $66,$3C, $00,$00

; tile 32: coin B (thin spin frame)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $00,$18, $18,$18, $18,$18, $00,$00

; tile 33: enemy (red blob cid2 + gray eyes cid3)
  .byte $00,$00, $00,$24, $24,$00, $00,$00
  .byte $00,$3C, $7E,$7E, $7E,$3C, $00,$00

; tile 34: player head (red hat cid2, white face cid1, gray eyes cid3)
  .byte $00,$00, $7E,$7E, $7E,$7E, $3C,$18
  .byte $3C,$7E, $00,$24, $00,$00, $00,$00

; tile 35: player body (white arms/legs/feet cid1, red torso cid2)
  .byte $C3,$C3, $C3,$00, $66,$66, $66,$E7
  .byte $3C,$3C, $3C,$3C, $00,$00, $00,$00

; tile 36: flag cloth (solid red cid2)
  .byte $00,$00, $00,$00, $00,$00, $00,$00
  .byte $7E,$7E, $7E,$7E, $7E,$7E, $7E,$7E

; tile 37: flag pole (gray cid3 = both planes, cols 3-4)
  .byte $18,$18, $18,$18, $18,$18, $18,$18
  .byte $18,$18, $18,$18, $18,$18, $18,$18

; tile 38: solid square (lives: attr=1 -> blue via $3F15)
  .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
  .byte $00,$00, $00,$00, $00,$00, $00,$00