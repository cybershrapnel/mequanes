; bombsweeper.nes — disassembled by tools/disasm.py
; PRG=16384 CHR=8192 mapper=0 mirror=horizontal
; NMI=$D1F3 RESET=$C655 IRQ=$D231

; ---- entry points & called routines ----
;   $8655: reset_entry
;   $91F3: nmi_handler
;   $9231: irq_handler
; ---- most-referenced JSR/JMP targets ----
;   $856B: 4 refs
;   $84B1: 3 refs
;   $8434: 3 refs
;   $83EB: 2 refs
;   $84A7: 2 refs
;   $8655: 1 refs
;   $8A1F: 1 refs
;   $8A46: 1 refs
;   $8356: 1 refs
;   $82F1: 1 refs
;   $836B: 1 refs
;   $8552: 1 refs
;   $8562: 1 refs
;   $8A18: 1 refs
;   $8A65: 1 refs
;   $8140: 1 refs
;   $8690: 1 refs
;   $894A: 1 refs
;   $868A: 1 refs
;   $895B: 1 refs
;   $8A9C: 1 refs
;   $8A8B: 1 refs

; --- data $8000 (320 bytes) ---
;   $8000: 20 44 C9 20 6F C9 A5 02 29 FC 85 02 A9 00 85 00
;   $8010: 85 01 85 0E 85 38 85 37 85 6A A9 01 85 2B A9 32
;   $8020: 85 15 A9 EA A0 DE 20 33 CA A9 D6 A0 DF 20 9C C1
;   $8030: A9 03 85 68 A9 5F 85 67 A9 58 85 66 20 02 C1 A9
;   $8040: 01 85 CB 20 53 C9 E6 05 4C CC C1 A5 15 F0 22 A5
;   $8050: 0D F0 1B A0 32 84 15 29 10 F0 03 4C 94 C0 A5 6B
;   $8060: F0 06 20 D3 C0 4C 6B C0 20 64 C1 20 1D C1 4C 02
;   $8070: C1 20 57 C2 A5 0F E6 0F 29 03 AA BC 1B E3 84 2B
;   $8080: 0A AA BD 3F E0 85 75 BD 40 E0 85 76 A9 01 85 78
;   $8090: 85 38 D0 12 20 57 C2 A4 0E F0 07 88 F0 17 88 F0
;   $80A0: 29 60 A9 00 85 5C A9 32 85 5E A9 B2 85 5A A9 D3
;   $80B0: 85 5B 4C C5 C0 A9 01 85 5C A9 28 85 5E A9 68 85
;   $80C0: 5A A9 D7 85 5B A9 02 85 05 60 A9 01 85 2B A9 0A
;   $80D0: 85 05 60 A5 0D 29 81 F0 13 A5 2B E6 2B C9 63 D0
;   $80E0: 04 A9 01 85 2B A9 21 A0 96 20 43 C8 A5 0D 29 42
;   $80F0: F0 0F C6 2B D0 04 A9 63 85 2B A9 21 A0 96 20 43
;   $8100: C8 60 A5 0E 0A 0A 0A 0A 65 67 8D 00 02 A5 66 8D
;   $8110: 03 02 A9 68 8D 01 02 A9 00 8D 02 02 60 A5 0D 29
;   $8120: 24 D0 07 A5 0D 29 08 D0 0D 60 A4 0E C8 C4 68 D0
;   $8130: 02 A0 00 84 0E 60 A4 0E D0 02 A4 68 88 84 0E 60
sub_8140 = *  ; 1 refs
  8140:LDA              A9 00 #$00           
  8142:STA              85 5A $5A            
  8144:LDA              A9 03 #$03           
  8146:STA              85 5B $5B            
  8148:LDA              A9 63 #$63           
  814A:STA              85 23 $23            
  814C:LDY              A0 00 #$00           
  814E:LDX              A2 00 #$00           
  8150:LDA              BD 34 D2 $9234,X        
  8153:STA              91 5A ($5A),Y        
  8155:INX              E8                
  8156:INY              C8                
  8157:BNE              D0 02 ->$815B        
  8159:INC              E6 5B $5B            
  815B:CPX              E0 0A #$0A           
  815D:BNE              D0 F1 ->$8150        
  815F:DEC              C6 23 $23            
  8161:BNE              D0 EB ->$814E        
  8163:RTS              60                
; --- data $8164 (397 bytes) ---
;   $8164: A5 0D F0 FB A4 6A A5 0D 39 1F E3 D0 05 A9 00 85
;   $8174: 6A 60 B9 1F E3 49 FF 85 1F A5 0D 25 1F D0 EE E6
;   $8184: 6A A5 6A C9 08 F0 01 60 A9 01 85 6B A9 03 8D D0
;   $8194: 07 A9 21 A0 96 4C 43 C8 85 FE 84 FF A0 1F B1 FE
;   $81A4: 99 60 01 88 10 F8 60 20 D1 C2 A2 1F BD 60 01 9D
;   $81B4: 03 01 CA 10 F7 A9 01 85 1E 4C 4A C9 A2 1F A9 0F
;   $81C4: 9D 60 01 CA 10 F8 30 DF 20 D1 C2 A2 1F BD 60 01
;   $81D4: 29 0F 9D 03 01 CA 10 F5 20 E4 C2 20 F7 C1 20 E4
;   $81E4: C2 20 F7 C1 20 E4 C2 20 F7 C1 20 E4 C2 20 F7 C1
;   $81F4: 4C 4A C9 A2 1F BD 03 01 DD 60 01 B0 05 69 10 9D
;   $8204: 03 01 CA 10 F0 60 20 D1 C2 A2 1F BD 60 01 09 30
;   $8214: C9 3F D0 02 A9 30 9D 03 01 CA 10 EF 20 E4 C2 20
;   $8224: 3B C2 20 E4 C2 20 3B C2 20 E4 C2 20 3B C2 20 E4
;   $8234: C2 20 3B C2 4C E4 C2 A2 1F BD 03 01 DD 60 01 F0
;   $8244: 0B C9 00 D0 04 A9 0F D0 03 38 E9 10 9D 03 01 CA
;   $8254: 10 E7 60 20 D1 C2 A2 1F BD 60 01 9D 03 01 CA 10
;   $8264: F7 20 7D C2 20 E4 C2 20 7D C2 20 E4 C2 20 7D C2
;   $8274: 20 E4 C2 20 7D C2 4C E4 C2 A2 1F BD 03 01 38 E9
;   $8284: 10 B0 02 A9 0F 9D 03 01 CA 10 F0 60 20 D1 C2 A2
;   $8294: 1F BD 60 01 C9 0F D0 02 A9 F0 9D 03 01 CA 10 F1
;   $82A4: 20 BC C2 20 E4 C2 20 BC C2 20 E4 C2 20 BC C2 20
;   $82B4: E4 C2 20 BC C2 4C E4 C2 A2 1F BD 03 01 18 69 10
;   $82C4: C9 40 90 02 A9 30 9D 03 01 CA 10 EE 60 A9 20 8D
;   $82D4: 02 01 A9 3F 8D 00 01 A9 00 8D 01 01 8D 23 01 60
;   $82E4: A9 01 85 1E A0 04 20 4A C9 88 D0 FA 60
sub_82F1 = *  ; 1 refs
  82F1:ASL              0A                
  82F2:TAX              AA                
  82F3:LDA              BD 8B C5 $858B,X        
  82F6:STA              85 C0 $C0            
  82F8:LDA              BD 8C C5 $858C,X        
  82FB:STA              85 C1 $C1            
  82FD:LDA              A9 00 #$00           
  82FF:TAY              A8                
  8300:STA              99 00 07 $0700,Y        
  8303:INY              C8                
  8304:BNE              D0 FA ->$8300        
  8306:LDY              A0 00 #$00           
  8308:LDX              A2 00 #$00           
  830A:INC              FE 1E 07 $071E,X        
  830D:INC              FE 14 07 $0714,X        
  8310:LDA              B1 C0 ($C0),Y        
  8312:STA              9D 3C 07 $073C,X        
  8315:INY              C8                
  8316:LDA              B1 C0 ($C0),Y        
  8318:STA              9D 41 07 $0741,X        
  831B:INY              C8                
  831C:LDA              B1 C0 ($C0),Y        
  831E:STA              9D 23 07 $0723,X        
  8321:STA              9D 28 07 $0728,X        
  8324:DEC              DE 28 07 $0728,X        
  8327:INY              C8                
  8328:INX              E8                
  8329:CPX              E0 02 #$02           
  832B:BNE              D0 DD ->$830A        
  832D:LDA              B1 C0 ($C0),Y        
  832F:STA              85 C8 $C8            
  8331:INY              C8                
  8332:LDA              B1 C0 ($C0),Y        
  8334:STA              85 C9 $C9            
  8336:LDX              A2 01 #$01           
  8338:LDA              A9 08 #$08           
  833A:STA              9D B0 07 $07B0,X        
  833D:STA              9D B8 07 $07B8,X        
  8340:LDA              A9 F0 #$F0           
  8342:STA              9D A8 07 $07A8,X        
  8345:DEX              CA                
  8346:BPL              10 F0 ->$8338        
  8348:LDA              A9 03 #$03           
  834A:STA              85 CC $CC            
  834C:LDA              A9 03 #$03           
  834E:STA              8D 15 40 $4015          ; APU-STATUS
  8351:LDA              A9 01 #$01           
  8353:STA              85 CA $CA            
  8355:RTS              60                
sub_8356 = *  ; 1 refs
  8356:LDY              A4 CB $CB            
  8358:BEQ              F0 0B ->$8365        
  835A:STY              84 CD $CD            
  835C:LDA              A9 00 #$00           
  835E:STA              85 CB $CB            
  8360:DEY              88                
  8361:TYA              98                
  8362:JMP              4C F1 C2 $82F1             ; -> $82F1
  8365:LDA              A5 CA $CA            
  8367:BEQ              F0 EC ->$8355        
  8369:LDX              A2 01 #$01           
sub_836B = *  ; 1 refs
  836B:LDY              BC D0 07 $07D0,X        
  836E:BEQ              F0 25 ->$8395        
  8370:DEY              88                
  8371:TYA              98                
  8372:ASL              0A                
  8373:TAY              A8                
  8374:LDA              B9 9C C5 $859C,Y        
  8377:STA              9D DA 07 $07DA,X        
  837A:INY              C8                
  837B:LDA              B9 9C C5 $859C,Y        
  837E:STA              9D D5 07 $07D5,X        
  8381:LDA              A9 00 #$00           
  8383:STA              9D D0 07 $07D0,X        
  8386:STA              9D DF 07 $07DF,X        
  8389:LDA              A9 01 #$01           
  838B:STA              9D E4 07 $07E4,X        
  838E:LDA              BD 37 E0 $A037,X        
  8391:ORA              05 CE $CE            
  8393:STA              85 CE $CE            
  8395:LDA              BD 37 E0 $A037,X        
  8398:AND              25 CE $CE            
  839A:BEQ              F0 4F ->$83EB        
  839C:DEC              DE E4 07 $07E4,X        
  839F:BEQ              F0 03 ->$83A4        
  83A1:JMP              4C EB C3 $83EB             ; -> $83EB
  83A4:LDA              BD DA 07 $07DA,X        
  83A7:STA              85 D0 $D0            
  83A9:LDA              BD D5 07 $07D5,X        
  83AC:STA              85 D1 $D1            
  83AE:LDY              BC DF 07 $07DF,X        
  83B1:LDA              B1 D0 ($D0),Y        
  83B3:BNE              D0 11 ->$83C6        
  83B5:LDA              BD 37 E0 $A037,X        
  83B8:EOR              45 CE $CE            
  83BA:STA              85 CE $CE            
  83BC:LDA              BD 37 E0 $A037,X        
  83BF:ORA              05 CC $CC            
  83C1:STA              85 CC $CC            
  83C3:JMP              4C EB C3 $83EB             ; -> $83EB
  83C6:STA              9D E4 07 $07E4,X        
  83C9:INY              C8                
  83CA:TXA              8A                
  83CB:ASL              0A                
  83CC:ASL              0A                
  83CD:TAX              AA                
  83CE:LDA              A9 B8 #$B8           
  83D0:STA              9D 00 40 $4000,X        ; APU/IO
  83D3:LDA              A9 00 #$00           
  83D5:STA              9D 01 40 $4001,X        ; APU/IO
  83D8:LDA              B1 D0 ($D0),Y        
  83DA:STA              9D 02 40 $4002,X        ; APU/IO
  83DD:INY              C8                
  83DE:LDA              A9 08 #$08           
  83E0:STA              9D 03 40 $4003,X        ; APU/IO
  83E3:TXA              8A                
  83E4:LSR              4A                
  83E5:LSR              4A                
  83E6:TAX              AA                
  83E7:TYA              98                
  83E8:STA              9D DF 07 $07DF,X        
sub_83EB = *  ; 2 refs
  83EB:LDA              BD 41 07 $0741,X        
  83EE:BNE              D0 03 ->$83F3        
  83F0:JMP              4C B1 C4 $84B1             ; -> $84B1
  83F3:INC              FE 28 07 $0728,X        
  83F6:LDA              BD 28 07 $0728,X        
  83F9:CMP              DD 23 07 $0723,X        
  83FC:BEQ              F0 03 ->$8401        
  83FE:JMP              4C B1 C4 $84B1             ; -> $84B1
  8401:LDA              A9 00 #$00           
  8403:STA              9D 28 07 $0728,X        
  8406:INC              FE 0F 07 $070F,X        
  8409:LDA              BD 0F 07 $070F,X        
  840C:CMP              DD 14 07 $0714,X        
  840F:BEQ              F0 03 ->$8414        
  8411:JMP              4C A7 C4 $84A7             ; -> $84A7
  8414:LDA              A9 00 #$00           
  8416:STA              9D 0F 07 $070F,X        
  8419:STA              9D 0A 07 $070A,X        
  841C:DEC              DE 1E 07 $071E,X        
  841F:BEQ              F0 06 ->$8427        
  8421:INC              FE 0A 07 $070A,X        
  8424:JMP              4C A7 C4 $84A7             ; -> $84A7
  8427:STA              9D 2D 07 $072D,X        
  842A:LDA              BD 3C 07 $073C,X        
  842D:STA              85 C4 $C4            
  842F:LDA              BD 41 07 $0741,X        
  8432:STA              85 C5 $C5            
sub_8434 = *  ; 3 refs
  8434:JSR              20 6B C5 $856B             ; -> $856B
  8437:BMI              30 1D ->$8456        
  8439:INC              FE 1E 07 $071E,X        
  843C:ASL              0A                
  843D:TAY              A8                
  843E:LDA              B1 C8 ($C8),Y        
  8440:STA              9D 32 07 $0732,X        
  8443:STA              85 C2 $C2            
  8445:INY              C8                
  8446:LDA              B1 C8 ($C8),Y        
  8448:STA              9D 37 07 $0737,X        
  844B:STA              85 C3 $C3            
  844D:JSR              20 62 C5 $8562             ; -> $8562
  8450:STA              9D 14 07 $0714,X        
  8453:JMP              4C B1 C4 $84B1             ; -> $84B1
  8456:CMP              C9 FB #$FB           
  8458:BEQ              F0 18 ->$8472        
  845A:CMP              C9 FC #$FC           
  845C:BEQ              F0 23 ->$8481        
  845E:CMP              C9 FD #$FD           
  8460:BEQ              F0 2D ->$848F        
  8462:CMP              C9 FE #$FE           
  8464:BEQ              F0 32 ->$8498        
  8466:BCS              B0 38 ->$84A0        
  8468:AND              29 7F #$7F           
  846A:STA              9D 1E 07 $071E,X        
  846D:JSR              20 6B C5 $856B             ; -> $856B
  8470:BPL              10 CA ->$843C        
  8472:JSR              20 6B C5 $856B             ; -> $856B
  8475:STA              9D 4B 07 $074B,X        
  8478:LDA              BD 00 07 $0700,X        
  847B:STA              9D 46 07 $0746,X        
  847E:JMP              4C 34 C4 $8434             ; -> $8434
  8481:DEC              DE 4B 07 $074B,X        
  8484:BEQ              F0 AE ->$8434        
  8486:LDA              BD 46 07 $0746,X        
  8489:STA              9D 00 07 $0700,X        
  848C:JMP              4C 34 C4 $8434             ; -> $8434
  848F:JSR              20 6B C5 $856B             ; -> $856B
  8492:STA              9D 2D 07 $072D,X        
  8495:JMP              4C 34 C4 $8434             ; -> $8434
  8498:INY              C8                
  8499:LDA              B1 C4 ($C4),Y        
  849B:STA              9D 00 07 $0700,X        
  849E:BPL              10 94 ->$8434        
  84A0:LDA              A9 00 #$00           
  84A2:STA              85 CA $CA            
  84A4:STA              85 CD $CD            
  84A6:RTS              60                
sub_84A7 = *  ; 2 refs
  84A7:LDA              BD 32 07 $0732,X        
  84AA:STA              85 C2 $C2            
  84AC:LDA              BD 37 07 $0737,X        
  84AF:STA              85 C3 $C3            
sub_84B1 = *  ; 3 refs
  84B1:DEX              CA                
  84B2:BMI              30 03 ->$84B7        
  84B4:JMP              4C 6B C3 $836B             ; -> $836B
  84B7:LDX              A2 01 #$01           
  84B9:LDA              BD CC 07 $07CC,X        
  84BC:BEQ              F0 0F ->$84CD        
  84BE:DEC              DE CC 07 $07CC,X        
  84C1:BNE              D0 0A ->$84CD        
  84C3:LDA              BD A0 07 $07A0,X        
  84C6:ASL              0A                
  84C7:ASL              0A                
  84C8:AND              29 C0 #$C0           
  84CA:STA              9D CE 07 $07CE,X        
  84CD:LDA              BD 8C 07 $078C,X        
  84D0:ORA              05 30 $30            
  84D2:ORA              1D CE 07 $07CE,X        
  84D5:STA              9D AC 07 $07AC,X        
  84D8:LDA              BD 59 07 $0759,X        
  84DB:ORA              09 08 #$08           
  84DD:STA              9D B8 07 $07B8,X        
  84E0:DEX              CA                
  84E1:BPL              10 D6 ->$84B9        
  84E3:LDX              A2 00 #$00           
  84E5:LDA              BD 37 E0 $A037,X        
  84E8:AND              25 CE $CE            
  84EA:BNE              D0 66 ->$8552        
  84EC:LDY              BC 74 C5 $8574,X        
  84EF:LSR              46 CC $CC            
  84F1:BCC              90 27 ->$851A        
  84F3:LDA              BD AC 07 $07AC,X        
  84F6:STA              9D BC 07 $07BC,X        
  84F9:STA              99 00 40 $4000,Y        ; APU/IO
  84FC:LDA              BD B0 07 $07B0,X        
  84FF:STA              9D C0 07 $07C0,X        
  8502:STA              99 01 40 $4001,Y        ; APU/IO
  8505:LDA              BD B4 07 $07B4,X        
  8508:STA              9D C4 07 $07C4,X        
  850B:STA              99 02 40 $4002,Y        ; APU/IO
  850E:LDA              BD B8 07 $07B8,X        
  8511:STA              9D C8 07 $07C8,X        
  8514:STA              99 03 40 $4003,Y        ; APU/IO
  8517:JMP              4C 52 C5 $8552             ; -> $8552
  851A:LDA              BD AC 07 $07AC,X        
  851D:CMP              DD BC 07 $07BC,X        
  8520:BEQ              F0 06 ->$8528        
  8522:STA              9D BC 07 $07BC,X        
  8525:STA              99 00 40 $4000,Y        ; APU/IO
  8528:LDA              BD B0 07 $07B0,X        
  852B:CMP              DD C0 07 $07C0,X        
  852E:BEQ              F0 06 ->$8536        
  8530:STA              9D C0 07 $07C0,X        
  8533:STA              99 01 40 $4001,Y        ; APU/IO
  8536:LDA              BD B4 07 $07B4,X        
  8539:CMP              DD C4 07 $07C4,X        
  853C:BEQ              F0 06 ->$8544        
  853E:STA              9D C4 07 $07C4,X        
  8541:STA              99 02 40 $4002,Y        ; APU/IO
  8544:LDA              BD B8 07 $07B8,X        
  8547:CMP              DD C8 07 $07C8,X        
  854A:BEQ              F0 06 ->$8552        
  854C:STA              9D C8 07 $07C8,X        
  854F:STA              99 03 40 $4003,Y        ; APU/IO
sub_8552 = *  ; 1 refs
  8552:INX              E8                
  8553:CPX              E0 02 #$02           
  8555:BNE              D0 8E ->$84E5        
  8557:LSR              46 CC $CC            
  8559:RTS              60                
; --- data $855A (8 bytes) ---
;   $855A: BD 6B 07 20 8B CA CA 44
sub_8562 = *  ; 1 refs
  8562:LDY              BC 0A 07 $070A,X        
  8565:INC              FE 0A 07 $070A,X        
  8568:LDA              B1 C2 ($C2),Y        
  856A:RTS              60                
sub_856B = *  ; 4 refs
  856B:LDY              BC 00 07 $0700,X        
  856E:INC              FE 00 07 $0700,X        
  8571:LDA              B1 C4 ($C4),Y        
  8573:RTS              60                
; --- data $8574 (225 bytes) ---
;   $8574: 00 04 08 0C 80 C5 80 00 04 62 00 00 08 01 00 00
;   $8584: 07 07 00 00 00 FF FF 8D C5 95 C5 07 00 00 00 98
;   $8594: C5 00 FE 00 9A C5 08 00 AE C5 B1 C5 B4 C5 B9 C5
;   $85A4: BC C5 D3 C5 EA C5 F7 C5 22 C6 04 42 00 04 78 00
;   $85B4: 03 6E 03 4E 00 01 33 00 03 38 03 00 03 43 03 00
;   $85C4: 03 50 03 00 03 5F 03 00 03 71 03 00 03 86 00 03
;   $85D4: 86 03 00 03 71 03 00 03 5F 03 00 03 50 03 00 03
;   $85E4: 43 03 00 03 38 00 06 71 06 97 06 71 06 97 06 71
;   $85F4: 06 97 00 07 C9 07 00 07 C9 07 00 07 C9 07 00 07
;   $8604: C9 02 00 10 B3 10 7F 10 A9 10 79 18 C9 18 8E 30
;   $8614: 00 10 B3 10 7F 10 A9 10 79 18 C9 18 8E 00 03 6A
;   $8624: 0C 64 03 54 03 00 03 54 03 00 06 64 06 5F 06 00
;   $8634: 07 4B 07 43 03 3F 03 64 03 3F 03 64 03 3F 03 64
;   $8644: 03 3F 03 64 03 3F 03 64 03 3F 03 64 03 3F 03 64
;   $8654: 00
reset_entry:
  8655:CLD              D8                
  8656:LDX              A2 00 #$00           
  8658:STX              8E 00 20 $2000          ; PPUCTRL
  865B:STX              8E 01 20 $2001          ; PPUMASK
  865E:DEX              CA                
  865F:TXS              9A                
  8660:LDA              AD 02 20 $2002          ; PPUSTATUS
  8663:BPL              10 FB ->$8660        
  8665:LDA              AD 02 20 $2002          ; PPUSTATUS
  8668:BPL              10 FB ->$8665        
  866A:LDA              A9 C0 #$C0           
  866C:STA              8D 17 40 $4017          ; CTRL2
  866F:JSR              20 65 CA $8A65             ; -> $8A65
  8672:JSR              20 40 C1 $8140             ; -> $8140
  8675:LDA              A9 06 #$06           
  8677:STA              85 03 $03            
  8679:STA              8D 01 20 $2001          ; PPUMASK
  867C:LDA              A9 88 #$88           
  867E:STA              85 02 $02            
  8680:STA              8D 00 20 $2000          ; PPUCTRL
  8683:LDA              A9 00 #$00           
  8685:STA              85 05 $05            
  8687:JMP              4C 90 C6 $8690             ; -> $8690
sub_868A = *  ; 1 refs
  868A:JSR              20 5B C9 $895B             ; -> $895B
  868D:JSR              20 9C CA $8A9C             ; -> $8A9C
sub_8690 = *  ; 1 refs
  8690:JSR              20 4A C9 $894A             ; -> $894A
  8693:JMP              4C 8A C6 $868A             ; -> $868A
; --- data $8696 (692 bytes) ---
;   $8696: 86 10 84 11 0A AA BD 8C DB 85 F8 BD 8D DB 85 F9
;   $86A6: A0 00 B1 F8 C8 85 14 A6 13 B1 F8 C8 18 65 11 9D
;   $86B6: 00 02 B1 F8 C8 9D 01 02 B1 F8 C8 9D 02 02 B1 F8
;   $86C6: C8 18 65 10 9D 03 02 8A 18 69 3C AA C6 14 D0 D9
;   $86D6: 86 13 60 A4 2B A9 00 AA 18 88 F0 08 69 0A 90 F9
;   $86E6: E8 18 90 F5 18 65 5A 85 26 8A 65 5B 85 27 60 A5
;   $86F6: 2B A0 00 38 E9 0A 90 03 C8 D0 F9 84 65 98 09 40
;   $8706: 85 69 60 A9 20 85 FB A9 83 85 FA A9 11 85 23 A6
;   $8716: 2D A5 FB 9D 00 01 E8 A5 FA 9D 00 01 E8 A9 59 9D
;   $8726: 00 01 E8 A5 69 9D 00 01 E8 20 3A CA 20 1F CA A5
;   $8736: FA 18 69 20 85 FA 90 02 E6 FB C6 23 D0 D1 A9 00
;   $8746: 85 3B 85 2A 85 28 85 51 A9 00 85 50 20 86 C7 A4
;   $8756: 3B 99 80 00 E6 3B 4A 48 90 07 A6 50 A4 51 20 9F
;   $8766: C7 68 4A 90 07 A6 50 A4 51 20 D1 C7 20 1F CA E6
;   $8776: 50 A5 50 C9 07 D0 D5 E6 51 A5 51 C9 05 D0 C9 60
;   $8786: C6 2A 10 0C A9 03 85 2A A4 28 B1 26 85 29 E6 28
;   $8796: A5 29 29 03 46 29 46 29 60 20 6F CE A6 2D A5 FB
;   $87A6: 9D 00 01 E8 A5 FA 9D 00 01 E8 A9 04 9D 00 01 E8
;   $87B6: A5 69 9D 00 01 E8 A9 02 9D 00 01 E8 A9 03 9D 00
;   $87C6: 01 E8 A9 04 9D 00 01 E8 4C 3A CA 20 6F CE A6 2D
;   $87D6: A5 FB 9D 00 01 E8 A5 FA 9D 00 01 E8 A9 84 9D 00
;   $87E6: 01 E8 A5 69 9D 00 01 E8 A9 05 9D 00 01 E8 A9 06
;   $87F6: 9D 00 01 E8 A9 07 9D 00 01 E8 4C 3A CA 20 6F CE
;   $8806: A6 2D A5 FB 9D 00 01 E8 A5 FA 9D 00 01 E8 A9 44
;   $8816: 9D 00 01 E8 A5 69 9D 00 01 E8 4C 3A CA 20 6F CE
;   $8826: A6 2D A5 FB 9D 00 01 E8 A5 FA 9D 00 01 E8 A9 C4
;   $8836: 9D 00 01 E8 A5 69 9D 00 01 E8 4C 3A CA A6 2B 86
;   $8846: B6 A2 00 86 B7 86 B8 A2 02 4C A0 C8 A5 60 85 B6
;   $8856: A9 00 85 B7 85 B8 A2 01 A9 23 A0 57 4C A0 C8 A5
;   $8866: 52 85 B6 A5 53 85 B7 A5 54 85 B8 A2 06 A9 23 A0
;   $8876: 22 4C A0 C8 A5 56 85 B6 A5 57 85 B7 A5 58 85 B8
;   $8886: A2 06 A9 23 A0 2C 4C A0 C8 A5 5F 85 B6 A9 00 85
;   $8896: B7 A2 02 A9 23 A0 5A 4C A0 C8 86 23 A6 2D 9D 00
;   $88A6: 01 E8 98 9D 00 01 E8 A5 23 9D 00 01 E8 A9 0A 85
;   $88B6: BC A9 00 85 BD 85 BE A4 23 C0 00 D0 17 C8 C0 07
;   $88C6: F0 12 A5 B6 38 F9 F3 C8 A5 B7 F9 F9 C8 A5 B8 F9
;   $88D6: FF C8 B0 E9 84 23 20 06 C9 A5 B9 48 88 D0 F7 68
;   $88E6: 09 D0 9D 00 01 E8 C8 C4 23 D0 F4 4C 3A CA 0A 64
;   $88F6: E8 10 A0 40 00 00 03 27 86 42 00 00 00 00 01 0F
;   $8906: 8A 48 98 48 A0 18 A9 00 85 B9 85 BA 85 BB 06 B6
;   $8916: 26 B7 26 B8 26 B9 26 BA 26 BB A5 B9 38 E5 BC 85
;   $8926: BF A5 BA E5 BD AA A5 BB E5 BE 90 0A 86 BA 85 BB
;   $8936: A5 BF 85 B9 E6 B6 88 D0 D5 68 A8 68 AA 60 A5 03
;   $8946: 29 E7 85 03
sub_894A = *  ; 1 refs
  894A:LDA              A9 00 #$00           
  894C:STA              85 07 $07            
  894E:LDA              A5 07 $07            
  8950:BEQ              F0 FC ->$894E        
  8952:RTS              60                
; --- data $8953 (8 bytes) ---
;   $8953: A5 03 09 18 85 03 D0 EF
sub_895B = *  ; 1 refs
  895B:DEC              C6 1D $1D            
  895D:BPL              10 0F ->$896E        
  895F:LDA              A9 05 #$05           
  8961:STA              85 1D $1D            
  8963:LDX              A2 07 #$07           
  8965:LDA              B5 15 $15,X          
  8967:BEQ              F0 02 ->$896B        
  8969:DEC              D6 15 $15,X          
  896B:DEX              CA                
  896C:BPL              10 F7 ->$8965        
  896E:RTS              60                
; --- data $896F (82 bytes) ---
;   $896F: A2 00 20 8F C9 A2 01 20 8F C9 A2 02 20 8F C9 4C
;   $897F: 81 C9 A2 00 A9 F4 9D 00 02 E8 E8 E8 E8 D0 F7 60
;   $898F: A5 02 29 FB 85 02 8D 00 20 8A 0A 0A 09 20 AE 02
;   $899F: 20 8D 06 20 A9 00 8D 06 20 A0 C0 A2 04 A9 00 8D
;   $89AF: 07 20 88 D0 FA CA D0 F7 A0 40 8A 8D 07 20 88 D0
;   $89BF: FA 60
  89C1:LDX              AE 02 20 $2002          ; PPUSTATUS
  89C4:STA              8D 06 20 $2006          ; PPUADDR
  89C7:PHA              48                
  89C8:INY              C8                
  89C9:LDA              B1 FE ($FE),Y        
  89CB:STA              8D 06 20 $2006          ; PPUADDR
  89CE:INY              C8                
  89CF:LDA              B1 FE ($FE),Y        
  89D1:ASL              0A                
  89D2:TAX              AA                
  89D3:LDA              A5 02 $02            
  89D5:ORA              09 04 #$04           
  89D7:BCS              B0 02 ->$89DB        
  89D9:AND              29 FB #$FB           
  89DB:STA              85 02 $02            
  89DD:STA              8D 00 20 $2000          ; PPUCTRL
  89E0:TXA              8A                
  89E1:ASL              0A                
  89E2:LDA              B1 FE ($FE),Y        
  89E4:AND              29 3F #$3F           
  89E6:TAX              AA                
  89E7:BCC              90 0B ->$89F4        
  89E9:INY              C8                
  89EA:LDA              B1 FE ($FE),Y        
  89EC:STA              8D 07 20 $2007          ; PPUDATA
  89EF:DEX              CA                
  89F0:BNE              D0 FA ->$89EC        
  89F2:BEQ              F0 09 ->$89FD        
  89F4:INY              C8                
  89F5:LDA              B1 FE ($FE),Y        
  89F7:STA              8D 07 20 $2007          ; PPUDATA
  89FA:DEX              CA                
  89FB:BNE              D0 F7 ->$89F4        
  89FD:PLA              68                
  89FE:CMP              C9 3F #$3F           
  8A00:BNE              D0 0C ->$8A0E        
  8A02:STA              8D 06 20 $2006          ; PPUADDR
  8A05:STX              8E 06 20 $2006          ; PPUADDR
  8A08:STX              8E 06 20 $2006          ; PPUADDR
  8A0B:STX              8E 06 20 $2006          ; PPUADDR
  8A0E:TYA              98                
  8A0F:SEC              38                
  8A10:ADC              65 FE $FE            
  8A12:STA              85 FE $FE            
  8A14:BCC              90 02 ->$8A18        
  8A16:INC              E6 FF $FF            
sub_8A18 = *  ; 1 refs
  8A18:LDY              A0 00 #$00           
  8A1A:LDA              B1 FE ($FE),Y        
  8A1C:BNE              D0 A3 ->$89C1        
  8A1E:RTS              60                
sub_8A1F = *  ; 1 refs
  8A1F:LDY              A4 1E $1E            
  8A21:BEQ              F0 FB ->$8A1E        
  8A23:DEY              88                
  8A24:STY              84 2D $2D            
  8A26:STY              84 1E $1E            
  8A28:LDA              A9 00 #$00           
  8A2A:STA              85 FE $FE            
  8A2C:LDA              A9 01 #$01           
  8A2E:STA              85 FF $FF            
  8A30:JMP              4C 18 CA $8A18             ; -> $8A18
; --- data $8A33 (19 bytes) ---
;   $8A33: 85 FE 84 FF 4C 18 CA 86 2D A9 00 9D 00 01 A9 01
;   $8A43: 85 1E 60
sub_8A46 = *  ; 1 refs
  8A46:LDA              A5 0C $0C            
  8A48:PHA              48                
  8A49:LDY              A0 01 #$01           
  8A4B:STY              8C 16 40 $4016          ; CTRL1
  8A4E:DEY              88                
  8A4F:STY              8C 16 40 $4016          ; CTRL1
  8A52:LDY              A0 08 #$08           
  8A54:LDA              AD 16 40 $4016          ; CTRL1
  8A57:LSR              4A                
  8A58:ROL              26 0C $0C            
  8A5A:DEY              88                
  8A5B:BNE              D0 F7 ->$8A54        
  8A5D:PLA              68                
  8A5E:EOR              45 0C $0C            
  8A60:AND              25 0C $0C            
  8A62:STA              85 0D $0D            
  8A64:RTS              60                
sub_8A65 = *  ; 1 refs
  8A65:LDA              A9 00 #$00           
  8A67:TAX              AA                
  8A68:STA              95 00 $00,X          
  8A6A:STA              9D 00 07 $0700,X        
  8A6D:INX              E8                
  8A6E:BNE              D0 F8 ->$8A68        
  8A70:RTS              60                
; --- data $8A71 (26 bytes) ---
;   $8A71: C9 80 90 05 49 FF 18 69 01 60 A0 00 4A B0 05 C8
;   $8A81: C0 08 D0 F8 60 2A 49 01 6A 60
sub_8A8B = *  ; 1 refs
  8A8B:ASL              0A                
  8A8C:TAY              A8                
  8A8D:INY              C8                
  8A8E:PLA              68                
  8A8F:STA              85 FC $FC            
  8A91:PLA              68                
  8A92:STA              85 FD $FD            
  8A94:LDA              B1 FC ($FC),Y        
  8A96:PHA              48                
  8A97:INY              C8                
  8A98:LDA              B1 FC ($FC),Y        
  8A9A:PHA              48                
  8A9B:RTS              60                
sub_8A9C = *  ; 1 refs
  8A9C:LDA              A5 05 $05            
  8A9E:JSR              20 8B CA $8A8B             ; -> $8A8B
  8AA1:.byte            BF                
  8AA2:.byte            FF                
  8AA3:CPY              C0 4A #$4A           
  8AA5:DEX              CA                
  8AA6:CPY              C4 CA $CA            
  8AA8:CMP              D5 CB $CB,X          
  8AAA:EOR              59 D1 3B $3BD1,Y        
  8AAD:CMP              D1 AD ($AD),Y        
  8AAF:CMP              D1 E0 ($E0),Y        
  8AB1:CMP              D1 75 ($75),Y        
  8AB3:CMP              D1 A1 ($A1),Y        
  8AB5:DEC              CE 8A CE $8E8A          
  8AB7:DEC              CE D5 CF $8FD5          
  8AB8:CMP              D5 CF $CF,X          
  8ABA:ORA              09 CF #$CF           
  8ABC:EOR              51 D0 ($D0),Y        
  8ABE:SBC              E1 D0 ($D0,X)        
  8AC0:EOR              5D CB F9 $B9CB,X        
  8AC3:BNE              D0 F2 ->$8AB7        
  8AC5:LDA              A9 02 #$02           
  8AC7:STA              85 60 $60            
  8AC9:LDA              A9 00 #$00           
  8ACB:STA              85 52 $52            
  8ACD:STA              85 53 $53            
  8ACF:STA              85 54 $54            
  8AD1:LDA              A9 03 #$03           
  8AD3:STA              85 05 $05            
  8AD5:RTS              60                
; --- data $8AD6 (1821 bytes) ---
;   $8AD6: 20 44 C9 20 6F C9 A5 02 29 FC 85 02 A9 0C 85 6C
;   $8AE6: A9 86 A0 DD 20 33 CA A9 B7 A0 DE 20 33 CA 20 F5
;   $8AF6: C6 A5 65 0A AA BD 3E D2 BC 3F D2 20 9C C1 20 D9
;   $8B06: C6 20 09 C7 20 AA CD A5 62 85 63 A0 09 B1 26 29
;   $8B16: 0F 85 51 B1 26 4A 4A 4A 4A 85 50 20 55 CD A5 5E
;   $8B26: 85 5F A9 1D 85 5D A9 23 A0 36 20 43 C8 20 52 C8
;   $8B36: 20 65 C8 20 7A C8 20 8F C8 20 1F CA A9 04 A4 38
;   $8B46: F0 02 A9 05 85 05 20 5A CB 20 53 C9 A9 06 8D D0
;   $8B56: 07 4C CC C1 20 81 C9 A5 12 85 13 20 9B CB 20 D3
;   $8B66: CB 20 73 CD 20 8E CD A5 12 18 69 44 85 12 A5 0D
;   $8B76: 29 10 F0 20 A5 0C 29 20 F0 0B A5 37 F0 2D A9 0A
;   $8B86: 85 05 4C 57 C2 A5 03 29 EF 85 03 A9 07 8D D0 07
;   $8B96: A9 0E 85 05 60 C6 5D 10 33 A9 01 8D D0 07 A9 1D
;   $8BA6: 85 5D C6 5F 20 8F C8 A5 5F D0 21 E6 6C A9 92 A0
;   $8BB6: D3 20 9C C1 20 AB C1 20 5A CB A9 08 8D D0 07 A9
;   $8BC6: 3C A2 03 C6 60 10 02 A2 06 4C 0C D1 60 A5 0D 4A
;   $8BD6: 90 03 4C 56 CC 4A 90 03 4C 0B CC 4A 90 03 4C FA
;   $8BE6: CC 4A 90 03 4C A8 CC 60 A9 05 8D D0 07 A9 07 A2
;   $8BF6: 0F 4C 0C D1 A0 03 A5 2B E6 2B C9 63 D0 02 A0 08
;   $8C06: 84 05 4C 57 C2 A9 02 85 1F A4 61 B9 80 00 C9 02
;   $8C16: 90 2A A6 50 D0 01 60 AA 88 B9 80 00 C9 02 90 01
;   $8C26: 60 09 02 99 80 00 C8 8A 29 01 99 80 00 A6 50 A4
;   $8C36: 51 20 23 C8 A6 50 CA 20 D1 C7 E6 1F A5 50 D0 03
;   $8C46: 4C EE CB C6 50 20 55 CD A5 1F 8D D0 07 4C 66 CD
;   $8C56: A9 02 85 1F A4 61 C8 B9 80 00 C9 02 90 2E A6 50
;   $8C66: E0 05 D0 01 60 AA C8 B9 80 00 C9 02 90 01 60 09
;   $8C76: 02 99 80 00 88 8A 29 01 99 80 00 A6 50 E8 A4 51
;   $8C86: 20 23 C8 A6 50 E8 E8 20 D1 C7 E6 1F A5 50 C9 05
;   $8C96: D0 03 4C EE CB E6 50 20 55 CD A5 1F 8D D0 07 4C
;   $8CA6: 66 CD A9 02 85 1F A4 61 B9 80 00 4A 90 32 2A A6
;   $8CB6: 51 D0 01 60 AA 98 38 E9 07 A8 B9 80 00 4A 90 01
;   $8CC6: 60 38 2A 99 80 00 98 18 69 07 A8 8A 29 02 99 80
;   $8CD6: 00 A6 50 A4 51 20 03 C8 A6 50 88 20 9F C7 E6 1F
;   $8CE6: A5 51 D0 03 4C EE CB C6 51 20 55 CD A5 1F 8D D0
;   $8CF6: 07 4C 66 CD A9 02 85 1F A5 61 18 69 07 A8 B9 80
;   $8D06: 00 4A 90 35 2A A6 51 E0 03 D0 01 60 AA 98 18 69
;   $8D16: 07 A8 B9 80 00 4A 90 01 60 38 2A 99 80 00 98 38
;   $8D26: E9 07 A8 8A 29 02 99 80 00 A6 50 A4 51 C8 20 03
;   $8D36: C8 A6 50 C8 20 9F C7 E6 1F A5 51 C9 03 D0 03 4C
;   $8D46: EE CB E6 51 20 55 CD A5 1F 8D D0 07 4C 66 CD A9
;   $8D56: 00 A4 51 18 88 30 04 69 07 90 F9 65 50 85 61 60
;   $8D66: E6 64 A5 64 C9 0C D0 04 A9 00 85 64 60 A5 50 0A
;   $8D76: 0A 0A 0A 0A 18 69 2C AA A5 51 0A 0A 0A 0A 0A 18
;   $8D86: 69 33 A8 A5 64 4C 96 C6 A5 62 F0 17 A9 00 48 A8
;   $8D96: B6 40 B9 48 00 A8 A5 6C 20 96 C6 68 18 69 01 C5
;   $8DA6: 62 D0 EB 60 A9 00 85 62 48 A8 B9 80 00 4A B0 14
;   $8DB6: 98 0A 0A 0A 0A 0A 69 2C A4 62 99 40 00 A9 0E 99
;   $8DC6: 48 00 E6 62 68 18 69 01 C9 06 D0 DC A9 00 48 A8
;   $8DD6: B9 9C 00 4A B0 1A A5 62 C9 08 F0 14 98 0A 0A 0A
;   $8DE6: 0A 0A 69 2C A4 62 99 40 00 A9 B6 99 48 00 E6 62
;   $8DF6: 68 18 69 01 C9 06 D0 D6 A9 00 48 A8 B9 80 00 29
;   $8E06: 02 D0 25 A5 62 C9 08 F0 1F 98 A2 00 38 E9 07 30
;   $8E16: 03 E8 D0 F9 8A 0A 0A 0A 0A 0A 69 33 A4 62 99 48
;   $8E26: 00 A9 08 99 40 00 E6 62 68 18 69 07 C9 1C D0 CA
;   $8E36: A9 00 48 A8 B9 86 00 29 02 D0 25 A5 62 C9 08 F0
;   $8E46: 1F 98 A2 00 38 E9 07 30 03 E8 D0 F9 8A 0A 0A 0A
;   $8E56: 0A 0A 69 33 A4 62 99 48 00 A9 F0 99 40 00 E6 62
;   $8E66: 68 18 69 07 C9 1C D0 CA 60 98 09 40 85 FB A9 00
;   $8E76: 85 FA 46 FB 66 FA 8A 0A 0A 05 FA 18 69 83 85 FA
;   $8E86: 90 02 E6 FB 60 20 44 C9 20 6F C9 A9 01 85 37 A5
;   $8E96: 02 29 FC 85 02 A9 00 85 5A A9 03 85 5B A9 6D A0
;   $8EA6: DF 20 33 CA A9 D6 A0 DF 20 9C C1 A9 04 85 68 A9
;   $8EB6: 00 85 0E A9 3F 85 67 A9 40 85 66 20 02 C1 A9 21
;   $8EC6: A0 96 20 43 C8 20 1F CA 20 53 C9 E6 05 4C CC C1
;   $8ED6: A5 0D 29 10 F0 25 20 57 C2 A4 0E D0 07 A9 32 85
;   $8EE6: 5E 4C C5 CA 88 D0 07 A9 28 85 5E 4C C5 CA 88 D0
;   $8EF6: 05 A9 0C 85 05 60 A9 00 85 05 60 20 D3 C0 20 1D
;   $8F06: C1 4C 02 C1 20 44 C9 20 6F C9 A9 86 A0 DD 20 33
;   $8F16: CA 20 F5 C6 A5 65 0A AA BD 3E D2 BC 3F D2 20 9C
;   $8F26: C1 20 D9 C6 20 09 C7 20 AA CD A9 0C 85 6C A0 09
;   $8F36: B1 26 29 0F 85 51 B1 26 4A 4A 4A 4A 85 50 20 55
;   $8F46: CD E6 05 20 52 CF 20 53 C9 4C CC C1 20 81 C9 A5
;   $8F56: 12 85 13 20 6A CF 20 73 CD 20 8E CD A5 12 18 69
;   $8F66: 44 85 12 60 A5 0D 4A B0 16 4A B0 2C 4A B0 36 4A
;   $8F76: B0 4C 4A B0 56 4A B0 5D 4A B0 5B 4A B0 7D 60 A5
;   $8F86: 50 C9 06 F0 12 C9 05 D0 06 A5 51 C9 04 F0 08 E6
;   $8F96: 50 20 55 CD 4C 66 CD 60 A5 50 F0 08 C6 50 20 55
;   $8FA6: CD 4C 66 CD 60 A5 51 C9 04 F0 12 C9 03 D0 06 A5
;   $8FB6: 50 C9 06 F0 08 E6 51 20 55 CD 4C 66 CD 60 A5 51
;   $8FC6: F0 08 C6 51 20 55 CD 4C 66 CD 60 20 25 D0 A9 0A
;   $8FD6: 85 05 4C 57 C2 60 A5 51 C9 04 D0 01 60 A4 61 B9
;   $8FE6: 80 00 49 02 99 80 00 A6 50 A4 51 29 02 F0 06 20
;   $8FF6: D1 C7 4C AA CD 20 23 C8 4C AA CD A5 50 C9 06 D0
;   $9006: 01 60 A4 61 B9 80 00 49 01 99 80 00 A6 50 A4 51
;   $9016: 4A 90 06 20 9F C7 4C AA CD 20 03 C8 4C AA CD A2
;   $9026: 00 A0 00 B5 80 85 29 B5 81 0A 0A 05 29 85 29 B5
;   $9036: 82 0A 0A 0A 0A 05 29 85 29 B5 83 6A 6A 6A 29 C0
;   $9046: 05 29 91 26 C8 E8 E8 E8 E8 E0 24 D0 D6 A5 50 0A
;   $9056: 0A 0A 0A 05 51 91 26 60 A5 08 29 03 D0 F9 A5 52
;   $9066: 38 E9 DC A5 53 E9 41 A5 54 E9 0F B0 5F A5 52 18
;   $9076: 69 64 85 52 90 06 E6 53 D0 02 E6 54 A9 04 8D D0
;   $9086: 07 20 65 C8 A5 56 38 E5 52 A5 57 E5 53 A5 58 E5
;   $9096: 54 B0 0F A5 52 85 56 A5 53 85 57 A5 54 85 58 20
;   $90A6: 7A C8 A5 52 C9 50 D0 1B A5 53 C9 C3 D0 15 A5 54
;   $90B6: D0 11 E6 60 20 52 C8 A9 0A A2 0F 20 0C D1 A9 07
;   $90C6: 8D D0 07 C6 5F 20 8F C8 A5 5F D0 8B 20 4A C9 A9
;   $90D6: 05 A2 10 A4 37 F0 02 A2 0A 4C 0C D1 A5 0D 29 10
;   $90E6: F0 0A A5 03 09 10 85 03 A9 04 85 05 60 A5 15 D0
;   $90F6: 14 A5 2C 85 05 C9 06 F0 09 C9 03 F0 05 C9 0A F0
;   $9106: 01 60 4C 57 C2 60 85 15 86 2C A9 11 85 05 60 A5
;   $9116: 77 C5 0C D0 05 E6 78 F0 01 60 A0 00 91 75 E6 75
;   $9126: D0 02 E6 76 A5 78 91 75 E6 75 D0 02 E6 76 A5 0C
;   $9136: 85 77 C8 84 78 60 A5 0D D0 0D C6 78 F0 11 85 0D
;   $9146: A5 77 85 0C 4C 5A CB 20 57 C2 A9 00 85 05 60 A0
;   $9156: 00 B1 75 C9 FF F0 F0 85 77 85 0C 85 0D E6 75 D0
;   $9166: 02 E6 76 B1 75 85 78 E6 75 D0 02 E6 76 4C 5A CB
;   $9176: 20 44 C9 20 6F C9 A5 02 29 FC 85 02 A9 00 85 00
;   $9186: 85 01 A9 14 85 15 A9 F6 A0 DF 20 33 CA A9 D6 A0
;   $9196: DF 20 9C C1 E6 05 20 53 C9 4C CC C1 A5 15 D0 07
;   $91A6: A9 00 85 05 4C 57 C2 60 20 44 C9 20 6F C9 A9 00
;   $91B6: 85 00 85 01 85 0E A5 02 29 FC 85 02 A9 28 85 15
;   $91C6: A9 0A A0 E0 20 33 CA A9 17 A0 E0 20 9C C1 E6 05
;   $91D6: 20 53 C9 A9 09 8D D0 07 4C CC C1 A5 15 D0 0D A9
;   $91E6: 00 A4 37 F0 02 A9 0A 85 05 4C 57 C2 60
nmi_handler:
  91F3:PHA              48                
  91F4:TXA              8A                
  91F5:PHA              48                
  91F6:TYA              98                
  91F7:PHA              48                
  91F8:LDY              A4 07 $07            
  91FA:BNE              D0 2F ->$922B        
  91FC:INY              C8                
  91FD:STY              84 07 $07            
  91FF:INC              E6 08 $08            
  9201:JSR              20 1F CA $8A1F             ; -> $8A1F
  9204:LDA              A5 02 $02            
  9206:STA              8D 00 20 $2000          ; PPUCTRL
  9209:LDA              A5 03 $03            
  920B:STA              8D 01 20 $2001          ; PPUMASK
  920E:LDA              AD 02 20 $2002          ; PPUSTATUS
  9211:LDA              A5 00 $00            
  9213:STA              8D 05 20 $2005          ; PPUSCROLL
  9216:LDA              A5 01 $01            
  9218:STA              8D 05 20 $2005          ; PPUSCROLL
  921B:LDA              A9 00 #$00           
  921D:STA              8D 03 20 $2003          ; OAMADDR
  9220:LDA              A9 02 #$02           
  9222:STA              8D 14 40 $4014          ; OAMDMA
  9225:JSR              20 46 CA $8A46             ; -> $8A46
  9228:JSR              20 56 C3 $8356             ; -> $8356
  922B:PLA              68                
  922C:TAY              A8                
  922D:PLA              68                
  922E:TAX              AA                
  922F:PLA              68                
  9230:RTI              40                
irq_handler:
  9231:JMP              4C 55 C6 $8655             ; -> $8655 (reset_entry)
