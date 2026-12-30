; bombsweeper.nes — disassembled by tools/disasm.py
; PRG=16384 CHR=8192 mapper=0 mirror=horizontal
; NMI=$D1F3 RESET=$C655 IRQ=$D231

; ---- entry points & called routines ----
;   $8655: reset_entry
;   $91F3: nmi_handler
;   $9231: irq_handler
; ---- most-referenced JSR/JMP targets ----
;   $82E4: 14 refs
;   $8D55: 10 refs
;   $0F31: 10 refs
;   $8D66: 8 refs
;   $2020: 8 refs
;   $81CC: 6 refs
;   $8A3A: 6 refs
;   $819C: 6 refs
;   $8DAA: 6 refs
;   $8257: 6 refs
;   $8A1F: 5 refs
;   $894A: 5 refs
;   $8953: 5 refs
;   $8843: 5 refs
;   $88A0: 5 refs
;   $856B: 4 refs
;   $910C: 4 refs
;   $879F: 4 refs
;   $8BEE: 4 refs
;   $823B: 4 refs
;   $8E6F: 4 refs
;   $87D1: 4 refs
;   $827D: 4 refs
;   $81F7: 4 refs
;   $84B1: 3 refs


; ==== linear sweep 8000,8164 (manual/code-region inspection) ====
  8000: JSR    20 44 C9         $C944
  8003: JSR    20 6F C9         $C96F
  8006: LDA    A5 02            $02
  8008: AND    29 FC            #$FC
  800A: STA    85 02            $02
  800C: LDA    A9 00            #$00
  800E: STA    85 00            $00
  8010: STA    85 01            $01
  8012: STA    85 0E            $0E
  8014: STA    85 38            $38
  8016: STA    85 37            $37
  8018: STA    85 6A            $6A
  801A: LDA    A9 01            #$01
  801C: STA    85 2B            $2B
  801E: LDA    A9 32            #$32
  8020: STA    85 15            $15
  8022: LDA    A9 EA            #$EA
  8024: LDY    A0 DE            #$DE
  8026: JSR    20 33 CA         $CA33
  8029: LDA    A9 D6            #$D6
  802B: LDY    A0 DF            #$DF
  802D: JSR    20 9C C1         $C19C
  8030: LDA    A9 03            #$03
  8032: STA    85 68            $68
  8034: LDA    A9 5F            #$5F
  8036: STA    85 67            $67
  8038: LDA    A9 58            #$58
  803A: STA    85 66            $66
  803C: JSR    20 02 C1         $C102
  803F: LDA    A9 01            #$01
  8041: STA    85 CB            $CB
  8043: JSR    20 53 C9         $C953
  8046: INC    E6 05            $05
  8048: JMP    4C CC C1         $C1CC
  804B: LDA    A5 15            $15
  804D: BEQ    F0 22            ->$8071
  804F: LDA    A5 0D            $0D
  8051: BEQ    F0 1B            ->$806E
  8053: LDY    A0 32            #$32
  8055: STY    84 15            $15
  8057: AND    29 10            #$10
  8059: BEQ    F0 03            ->$805E
  805B: JMP    4C 94 C0         $C094
  805E: LDA    A5 6B            $6B
  8060: BEQ    F0 06            ->$8068
  8062: JSR    20 D3 C0         $C0D3
  8065: JMP    4C 6B C0         $C06B
  8068: JSR    20 64 C1         $C164
  806B: JSR    20 1D C1         $C11D
  806E: JMP    4C 02 C1         $C102
  8071: JSR    20 57 C2         $C257
  8074: LDA    A5 0F            $0F
  8076: INC    E6 0F            $0F
  8078: AND    29 03            #$03
  807A: TAX    AA               
  807B: LDY    BC 1B E3         $E31B,X
  807E: STY    84 2B            $2B
  8080: ASL    0A               
  8081: TAX    AA               
  8082: LDA    BD 3F E0         $E03F,X
  8085: STA    85 75            $75
  8087: LDA    BD 40 E0         $E040,X
  808A: STA    85 76            $76
  808C: LDA    A9 01            #$01
  808E: STA    85 78            $78
  8090: STA    85 38            $38
  8092: BNE    D0 12            ->$80A6
  8094: JSR    20 57 C2         $C257
  8097: LDY    A4 0E            $0E
  8099: BEQ    F0 07            ->$80A2
  809B: DEY    88               
  809C: BEQ    F0 17            ->$80B5
  809E: DEY    88               
  809F: BEQ    F0 29            ->$80CA
  80A1: RTS    60               
  80A2: LDA    A9 00            #$00
  80A4: STA    85 5C            $5C
  80A6: LDA    A9 32            #$32
  80A8: STA    85 5E            $5E
  80AA: LDA    A9 B2            #$B2
  80AC: STA    85 5A            $5A
  80AE: LDA    A9 D3            #$D3
  80B0: STA    85 5B            $5B
  80B2: JMP    4C C5 C0         $C0C5
  80B5: LDA    A9 01            #$01
  80B7: STA    85 5C            $5C
  80B9: LDA    A9 28            #$28
  80BB: STA    85 5E            $5E
  80BD: LDA    A9 68            #$68
  80BF: STA    85 5A            $5A
  80C1: LDA    A9 D7            #$D7
  80C3: STA    85 5B            $5B
  80C5: LDA    A9 02            #$02
  80C7: STA    85 05            $05
  80C9: RTS    60               
  80CA: LDA    A9 01            #$01
  80CC: STA    85 2B            $2B
  80CE: LDA    A9 0A            #$0A
  80D0: STA    85 05            $05
  80D2: RTS    60               
  80D3: LDA    A5 0D            $0D
  80D5: AND    29 81            #$81
  80D7: BEQ    F0 13            ->$80EC
  80D9: LDA    A5 2B            $2B
  80DB: INC    E6 2B            $2B
  80DD: CMP    C9 63            #$63
  80DF: BNE    D0 04            ->$80E5
  80E1: LDA    A9 01            #$01
  80E3: STA    85 2B            $2B
  80E5: LDA    A9 21            #$21
  80E7: LDY    A0 96            #$96
  80E9: JSR    20 43 C8         $C843
  80EC: LDA    A5 0D            $0D
  80EE: AND    29 42            #$42
  80F0: BEQ    F0 0F            ->$8101
  80F2: DEC    C6 2B            $2B
  80F4: BNE    D0 04            ->$80FA
  80F6: LDA    A9 63            #$63
  80F8: STA    85 2B            $2B
  80FA: LDA    A9 21            #$21
  80FC: LDY    A0 96            #$96
  80FE: JSR    20 43 C8         $C843
  8101: RTS    60               
  8102: LDA    A5 0E            $0E
  8104: ASL    0A               
  8105: ASL    0A               
  8106: ASL    0A               
  8107: ASL    0A               
  8108: ADC    65 67            $67
  810A: STA    8D 00 02         $0200
  810D: LDA    A5 66            $66
  810F: STA    8D 03 02         $0203
  8112: LDA    A9 68            #$68
  8114: STA    8D 01 02         $0201
  8117: LDA    A9 00            #$00
  8119: STA    8D 02 02         $0202
  811C: RTS    60               
  811D: LDA    A5 0D            $0D
  811F: AND    29 24            #$24
  8121: BNE    D0 07            ->$812A
  8123: LDA    A5 0D            $0D
  8125: AND    29 08            #$08
  8127: BNE    D0 0D            ->$8136
  8129: RTS    60               
  812A: LDY    A4 0E            $0E
  812C: INY    C8               
  812D: CPY    C4 68            $68
  812F: BNE    D0 02            ->$8133
  8131: LDY    A0 00            #$00
  8133: STY    84 0E            $0E
  8135: RTS    60               
  8136: LDY    A4 0E            $0E
  8138: BNE    D0 02            ->$813C
  813A: LDY    A4 68            $68
  813C: DEY    88               
  813D: STY    84 0E            $0E
  813F: RTS    60               
  8140: LDA    A9 00            #$00
  8142: STA    85 5A            $5A
  8144: LDA    A9 03            #$03
  8146: STA    85 5B            $5B
  8148: LDA    A9 63            #$63
  814A: STA    85 23            $23
  814C: LDY    A0 00            #$00
  814E: LDX    A2 00            #$00
  8150: LDA    BD 34 D2         $D234,X
  8153: STA    91 5A            ($5A),Y
  8155: INX    E8               
  8156: INY    C8               
  8157: BNE    D0 02            ->$815B
  8159: INC    E6 5B            $5B
  815B: CPX    E0 0A            #$0A
  815D: BNE    D0 F1            ->$8150
  815F: DEC    C6 23            $23
  8161: BNE    D0 EB            ->$814E
  8163: RTS    60               
  8000:JSR              20 44 C9 $8944             ; -> $8944
  8001:.byte            44                
  8002:CMP              C9 20 #$20           
  8003:JSR              20 6F C9 $896F             ; -> $896F
  8004:.byte            6F                
  8005:CMP              C9 A5 #$A5           
  8006:LDA              A5 02 $02            
  8007:.byte            02                
  8008:AND              29 FC #$FC           
  800A:STA              85 02 $02            
  800C:LDA              A9 00 #$00           
  800E:STA              85 00 $00            
  8010:STA              85 01 $01            
  8012:STA              85 0E $0E            
  8014:STA              85 38 $38            
  8016:STA              85 37 $37            
  8017:.byte            37                
  8018:STA              85 6A $6A            
  801A:LDA              A9 01 #$01           
  801C:STA              85 2B $2B            
  801E:LDA              A9 32 #$32           
  8020:STA              85 15 $15            
  8022:LDA              A9 EA #$EA           
  8023:NOP              EA                
  8024:LDY              A0 DE #$DE           
  8026:JSR              20 33 CA $8A33             ; -> $8A33
  8029:LDA              A9 D6 #$D6           
  802B:LDY              A0 DF #$DF           
  802D:JSR              20 9C C1 $819C             ; -> $819C
  8030:LDA              A9 03 #$03           
  8032:STA              85 68 $68            
  8034:LDA              A9 5F #$5F           
  8036:STA              85 67 $67            
  8038:LDA              A9 58 #$58           
  803A:STA              85 66 $66            
  803C:JSR              20 02 C1 $8102             ; -> $8102
  803F:LDA              A9 01 #$01           
  8040:ORA              01 85 ($85,X)        
  8041:STA              85 CB $CB            
  8042:.byte            CB                
  8043:JSR              20 53 C9 $8953             ; -> $8953
  8046:INC              E6 05 $05            
  8048:JMP              4C CC C1 $81CC             ; -> $81CC
; --- data $804B (32 bytes) ---
;   $804B: A5 15 F0 22 A5 0D F0 1B A0 32 84 15 29 10 F0 03
;   $805B: 4C 94 C0 A5 6B F0 06 20 D3 C0 4C 6B C0 20 64 C1
  806B:JSR              20 1D C1 $811D             ; -> $811D
  806E:JMP              4C 02 C1 $8102             ; -> $8102
; --- data $8071 (35 bytes) ---
;   $8071: 20 57 C2 A5 0F E6 0F 29 03 AA BC 1B E3 84 2B 0A
;   $8081: AA BD 3F E0 85 75 BD 40 E0 85 76 A9 01 85 78 85
;   $8091: 38 D0 12
  8094:JSR              20 57 C2 $8257             ; -> $8257
  8097:LDY              A4 0E $0E            
  8099:BEQ              F0 07 ->$80A2        
  809B:DEY              88                
  809C:BEQ              F0 17 ->$80B5        
  809E:DEY              88                
  809F:BEQ              F0 29 ->$80CA        
  80A0:AND              29 60 #$60           
  80A1:RTS              60                
  80A2:LDA              A9 00 #$00           
  80A4:STA              85 5C $5C            
  80A6:LDA              A9 32 #$32           
  80A8:STA              85 5E $5E            
  80AA:LDA              A9 B2 #$B2           
  80AC:STA              85 5A $5A            
  80AE:LDA              A9 D3 #$D3           
  80B0:STA              85 5B $5B            
  80B2:JMP              4C C5 C0 $80C5             ; -> $80C5
  80B5:LDA              A9 01 #$01           
  80B7:STA              85 5C $5C            
  80B9:LDA              A9 28 #$28           
  80BB:STA              85 5E $5E            
  80BD:LDA              A9 68 #$68           
  80BF:STA              85 5A $5A            
  80C1:LDA              A9 D7 #$D7           
  80C3:STA              85 5B $5B            
sub_80C5 = *  ; 1 refs
  80C5:LDA              A9 02 #$02           
  80C7:STA              85 05 $05            
  80C8:ORA              05 60 $60            
  80C9:RTS              60                
  80CA:LDA              A9 01 #$01           
  80CC:STA              85 2B $2B            
  80CE:LDA              A9 0A #$0A           
  80D0:STA              85 05 $05            
  80D2:RTS              60                
  80D3:LDA              A5 0D $0D            
  80D5:AND              29 81 #$81           
  80D6:STA              81 F0 ($F0,X)        
  80D7:BEQ              F0 13 ->$80EC        
  80D8:.byte            13                
  80D9:LDA              A5 2B $2B            
  80DB:INC              E6 2B $2B            
  80DD:CMP              C9 63 #$63           
  80DF:BNE              D0 04 ->$80E5        
  80E1:LDA              A9 01 #$01           
  80E3:STA              85 2B $2B            
  80E5:LDA              A9 21 #$21           
  80E7:LDY              A0 96 #$96           
  80E9:JSR              20 43 C8 $8843             ; -> $8843
  80EC:LDA              A5 0D $0D            
  80EE:AND              29 42 #$42           
  80F0:BEQ              F0 0F ->$8101        
  80F2:DEC              C6 2B $2B            
  80F4:BNE              D0 04 ->$80FA        
  80F6:LDA              A9 63 #$63           
  80F8:STA              85 2B $2B            
  80FA:LDA              A9 21 #$21           
  80FC:LDY              A0 96 #$96           
  80FE:JSR              20 43 C8 $8843             ; -> $8843
  8101:RTS              60                
sub_8102 = *  ; 3 refs
  8102:LDA              A5 0E $0E            
  8104:ASL              0A                
  8105:ASL              0A                
  8106:ASL              0A                
  8107:ASL              0A                
  8108:ADC              65 67 $67            
  810A:STA              8D 00 02 $0200          
  810D:LDA              A5 66 $66            
  810F:STA              8D 03 02 $0203          
  8112:LDA              A9 68 #$68           
  8114:STA              8D 01 02 $0201          
  8117:LDA              A9 00 #$00           
  8119:STA              8D 02 02 $0202          
  811C:RTS              60                
sub_811D = *  ; 1 refs
  811D:LDA              A5 0D $0D            
  811F:AND              29 24 #$24           
  8120:BIT              24 D0 $D0            
  8121:BNE              D0 07 ->$812A        
  8122:.byte            07                
  8123:LDA              A5 0D $0D            
  8125:AND              29 08 #$08           
  8127:BNE              D0 0D ->$8136        
  8129:RTS              60                
  812A:LDY              A4 0E $0E            
  812C:INY              C8                
  812D:CPY              C4 68 $68            
  812F:BNE              D0 02 ->$8133        
  8131:LDY              A0 00 #$00           
  8133:STY              84 0E $0E            
  8135:RTS              60                
  8136:LDY              A4 0E $0E            
  8138:BNE              D0 02 ->$813C        
  813A:LDY              A4 68 $68            
  813C:DEY              88                
  813D:STY              84 0E $0E            
  813F:RTS              60                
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
  8164:LDA              A5 0D $0D            
  8166:BEQ              F0 FB ->$8163        
  8168:LDY              A4 6A $6A            
  816A:LDA              A5 0D $0D            
  816C:AND              39 1F E3 $A31F,Y        
  816F:BNE              D0 05 ->$8176        
  8171:LDA              A9 00 #$00           
  8173:STA              85 6A $6A            
  8175:RTS              60                
  8176:LDA              B9 1F E3 $A31F,Y        
  8179:EOR              49 FF #$FF           
  817B:STA              85 1F $1F            
  817D:LDA              A5 0D $0D            
  817F:AND              25 1F $1F            
  8181:BNE              D0 EE ->$8171        
  8183:INC              E6 6A $6A            
  8185:LDA              A5 6A $6A            
  8187:CMP              C9 08 #$08           
  8189:BEQ              F0 01 ->$818C        
  818B:RTS              60                
  818C:LDA              A9 01 #$01           
  818E:STA              85 6B $6B            
  8190:LDA              A9 03 #$03           
  8192:STA              8D D0 07 $07D0          
  8195:LDA              A9 21 #$21           
  8197:LDY              A0 96 #$96           
  8199:JMP              4C 43 C8 $8843             ; -> $8843
sub_819C = *  ; 6 refs
  819C:STA              85 FE $FE            
  819E:STY              84 FF $FF            
  81A0:LDY              A0 1F #$1F           
  81A2:LDA              B1 FE ($FE),Y        
  81A4:STA              99 60 01 $0160,Y        
  81A7:DEY              88                
  81A8:BPL              10 F8 ->$81A2        
  81AA:RTS              60                
sub_81AB = *  ; 1 refs
  81AB:JSR              20 D1 C2 $82D1             ; -> $82D1
  81AE:LDX              A2 1F #$1F           
  81B0:LDA              BD 60 01 $0160,X        
  81B3:STA              9D 03 01 $0103,X        
  81B5:ORA              01 CA ($CA,X)        
  81B6:DEX              CA                
  81B7:BPL              10 F7 ->$81B0        
  81B9:LDA              A9 01 #$01           
  81BB:STA              85 1E $1E            
  81BD:JMP              4C 4A C9 $894A             ; -> $894A
  81C0:LDX              A2 1F #$1F           
  81C2:LDA              A9 0F #$0F           
  81C4:STA              9D 60 01 $0160,X        
  81C7:DEX              CA                
  81C8:BPL              10 F8 ->$81C2        
  81CA:BMI              30 DF ->$81AB        
sub_81CC = *  ; 6 refs
  81CC:JSR              20 D1 C2 $82D1             ; -> $82D1
  81CF:LDX              A2 1F #$1F           
  81D1:LDA              BD 60 01 $0160,X        
  81D4:AND              29 0F #$0F           
  81D6:STA              9D 03 01 $0103,X        
  81D9:DEX              CA                
  81DA:BPL              10 F5 ->$81D1        
  81DC:JSR              20 E4 C2 $82E4             ; -> $82E4
  81DF:JSR              20 F7 C1 $81F7             ; -> $81F7
  81E2:JSR              20 E4 C2 $82E4             ; -> $82E4
  81E5:JSR              20 F7 C1 $81F7             ; -> $81F7
  81E8:JSR              20 E4 C2 $82E4             ; -> $82E4
  81EB:JSR              20 F7 C1 $81F7             ; -> $81F7
  81EE:JSR              20 E4 C2 $82E4             ; -> $82E4
  81F1:JSR              20 F7 C1 $81F7             ; -> $81F7
  81F4:JMP              4C 4A C9 $894A             ; -> $894A
sub_81F7 = *  ; 4 refs
  81F7:LDX              A2 1F #$1F           
  81F9:LDA              BD 03 01 $0103,X        
  81FC:CMP              DD 60 01 $0160,X        
  81FF:BCS              B0 05 ->$8206        
  8201:ADC              69 10 #$10           
  8203:STA              9D 03 01 $0103,X        
  8204:.byte            03                
  8205:ORA              01 CA ($CA,X)        
  8206:DEX              CA                
  8207:BPL              10 F0 ->$81F9        
  8209:RTS              60                
; --- data $820A (22 bytes) ---
;   $820A: 20 D1 C2 A2 1F BD 60 01 09 30 C9 3F D0 02 A9 30
;   $821A: 9D 03 01 CA 10 EF
  8220:JSR              20 E4 C2 $82E4             ; -> $82E4
  8223:JSR              20 3B C2 $823B             ; -> $823B
  8226:JSR              20 E4 C2 $82E4             ; -> $82E4
  8229:JSR              20 3B C2 $823B             ; -> $823B
  822C:JSR              20 E4 C2 $82E4             ; -> $82E4
  822F:JSR              20 3B C2 $823B             ; -> $823B
  8232:JSR              20 E4 C2 $82E4             ; -> $82E4
  8235:JSR              20 3B C2 $823B             ; -> $823B
  8238:JMP              4C E4 C2 $82E4             ; -> $82E4
sub_823B = *  ; 4 refs
  823B:LDX              A2 1F #$1F           
  823D:LDA              BD 03 01 $0103,X        
  8240:CMP              DD 60 01 $0160,X        
  8243:BEQ              F0 0B ->$8250        
  8245:CMP              C9 00 #$00           
  8247:BNE              D0 04 ->$824D        
  8249:LDA              A9 0F #$0F           
  824B:BNE              D0 03 ->$8250        
  824D:SEC              38                
  824E:SBC              E9 10 #$10           
  8250:STA              9D 03 01 $0103,X        
  8253:DEX              CA                
  8254:BPL              10 E7 ->$823D        
  8256:RTS              60                
sub_8257 = *  ; 6 refs
  8257:JSR              20 D1 C2 $82D1             ; -> $82D1
  825A:LDX              A2 1F #$1F           
  825C:LDA              BD 60 01 $0160,X        
  825F:STA              9D 03 01 $0103,X        
  8262:DEX              CA                
  8263:BPL              10 F7 ->$825C        
  8265:JSR              20 7D C2 $827D             ; -> $827D
  8268:JSR              20 E4 C2 $82E4             ; -> $82E4
  826B:JSR              20 7D C2 $827D             ; -> $827D
  826E:JSR              20 E4 C2 $82E4             ; -> $82E4
  8271:JSR              20 7D C2 $827D             ; -> $827D
  8274:JSR              20 E4 C2 $82E4             ; -> $82E4
  8277:JSR              20 7D C2 $827D             ; -> $827D
  827A:JMP              4C E4 C2 $82E4             ; -> $82E4
sub_827D = *  ; 4 refs
  827D:LDX              A2 1F #$1F           
  827F:LDA              BD 03 01 $0103,X        
  8282:SEC              38                
  8283:SBC              E9 10 #$10           
  8285:BCS              B0 02 ->$8289        
  8287:LDA              A9 0F #$0F           
  8289:STA              9D 03 01 $0103,X        
  828C:DEX              CA                
  828D:BPL              10 F0 ->$827F        
  828F:RTS              60                
; --- data $8290 (37 bytes) ---
;   $8290: 20 D1 C2 A2 1F BD 60 01 C9 0F D0 02 A9 F0 9D 03
;   $82A0: 01 CA 10 F1 20 BC C2 20 E4 C2 20 BC C2 20 E4 C2
;   $82B0: 20 BC C2 20 E4
  82B5:.byte            C2                
  82B6:JSR              20 BC C2 $82BC             ; -> $82BC
  82B9:JMP              4C E4 C2 $82E4             ; -> $82E4
sub_82BC = *  ; 1 refs
  82BC:LDX              A2 1F #$1F           
  82BE:LDA              BD 03 01 $0103,X        
  82C1:CLC              18                
  82C2:ADC              69 10 #$10           
  82C4:CMP              C9 40 #$40           
  82C6:BCC              90 02 ->$82CA        
  82C8:LDA              A9 30 #$30           
  82CA:STA              9D 03 01 $0103,X        
  82CD:DEX              CA                
  82CE:BPL              10 EE ->$82BE        
  82CF:INC              EE 60 A9 $A960          
  82D0:RTS              60                
sub_82D1 = *  ; 3 refs
  82D1:LDA              A9 20 #$20           
  82D2:JSR              20 8D 02 $028D             ; -> $028D
  82D3:STA              8D 02 01 $0102          
  82D5:ORA              01 A9 ($A9,X)        
  82D6:LDA              A9 3F #$3F           
  82D7:.byte            3F                
  82D8:STA              8D 00 01 $0100          
  82DB:LDA              A9 00 #$00           
  82DD:STA              8D 01 01 $0101          
  82E0:STA              8D 23 01 $0123          
  82E3:RTS              60                
sub_82E4 = *  ; 14 refs
  82E4:LDA              A9 01 #$01           
  82E6:STA              85 1E $1E            
  82E8:LDY              A0 04 #$04           
  82EA:JSR              20 4A C9 $894A             ; -> $894A
  82ED:DEY              88                
  82EE:BNE              D0 FA ->$82EA        
  82F0:RTS              60                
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
  83C2:CPY              CC 4C EB $AB4C          
  83C3:JMP              4C EB C3 $83EB             ; -> $83EB
  83C5:.byte            C3                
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
  8400:CPY              C4 A9 $A9            
  8401:LDA              A9 00 #$00           
  8402:BRK              00 9D                
  8403:STA              9D 28 07 $0728,X        
  8404:PLP              28                
  8405:.byte            07                
  8406:INC              FE 0F 07 $070F,X        
  8408:.byte            07                
  8409:LDA              BD 0F 07 $070F,X        
  840B:.byte            07                
  840C:CMP              DD 14 07 $0714,X        
  840F:BEQ              F0 03 ->$8414        
  8410:.byte            03                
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
  8488:.byte            07                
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
  84A9:.byte            07                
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
  84E9:DEC              CE D0 66 $66D0          
  84EA:BNE              D0 66 ->$8552        
  84EC:LDY              BC 74 C5 $8574,X        
  84EF:LSR              46 CC $CC            
  84F1:BCC              90 27 ->$851A        
  84F3:LDA              BD AC 07 $07AC,X        
  84F6:STA              9D BC 07 $07BC,X        
  84F9:STA              99 00 40 $4000,Y        ; APU/IO
  84FC:LDA              BD B0 07 $07B0,X        
  84FE:.byte            07                
  84FF:STA              9D C0 07 $07C0,X        
  8500:CPY              C0 07 #$07           
  8501:.byte            07                
  8502:STA              99 01 40 $4001,Y        ; APU/IO
  8503:ORA              01 40 ($40,X)        
  8504:RTI              40                
  8505:LDA              BD B4 07 $07B4,X        
  8506:LDY              B4 07 $07,X          
  8507:.byte            07                
  8508:STA              9D C4 07 $07C4,X        
  850A:.byte            07                
  850B:STA              99 02 40 $4002,Y        ; APU/IO
  850C:.byte            02                
  850D:RTI              40                
  850E:LDA              BD B8 07 $07B8,X        
  850F:CLV              B8                
  8510:.byte            07                
  8511:STA              9D C8 07 $07C8,X        
  8512:INY              C8                
  8513:.byte            07                
  8514:STA              99 03 40 $4003,Y        ; APU/IO
  8517:JMP              4C 52 C5 $8552             ; -> $8552
  8518:.byte            52                
  8519:CMP              C5 BD $BD            
  851A:LDA              BD AC 07 $07AC,X        
  851B:LDY              AC 07 DD $9D07          
  851D:CMP              DD BC 07 $07BC,X        
  851E:LDY              BC 07 F0 $B007,X        
  8520:BEQ              F0 06 ->$8528        
  8521:ASL              06 9D $9D            
  8522:STA              9D BC 07 $07BC,X        
  8523:LDY              BC 07 99 $9907,X        
  8525:STA              99 00 40 $4000,Y        ; APU/IO
  8526:BRK              00 40                
  8528:LDA              BD B0 07 $07B0,X        
  8529:BCS              B0 07 ->$8532        
  852A:.byte            07                
  852B:CMP              DD C0 07 $07C0,X        
  852C:CPY              C0 07 #$07           
  852E:BEQ              F0 06 ->$8536        
  8530:STA              9D C0 07 $07C0,X        
  8532:.byte            07                
  8533:STA              99 01 40 $4001,Y        ; APU/IO
  8536:LDA              BD B4 07 $07B4,X        
  8537:LDY              B4 07 $07,X          
  8538:.byte            07                
  8539:CMP              DD C4 07 $07C4,X        
  853B:.byte            07                
  853C:BEQ              F0 06 ->$8544        
  853E:STA              9D C4 07 $07C4,X        
  853F:CPY              C4 07 $07            
  8540:.byte            07                
  8541:STA              99 02 40 $4002,Y        ; APU/IO
  8544:LDA              BD B8 07 $07B8,X        
  8547:CMP              DD C8 07 $07C8,X        
  854A:BEQ              F0 06 ->$8552        
  854C:STA              9D C8 07 $07C8,X        
  854F:STA              99 03 40 $4003,Y        ; APU/IO
  8550:.byte            03                
  8551:RTI              40                
sub_8552 = *  ; 1 refs
  8552:INX              E8                
  8553:CPX              E0 02 #$02           
  8554:.byte            02                
  8555:BNE              D0 8E ->$84E5        
  8556:STX              8E 46 CC $8C46          
  8557:LSR              46 CC $CC            
  8558:CPY              CC 60 BD $BD60          
  8559:RTS              60                
  855A:LDA              BD 6B 07 $076B,X        
  855B:.byte            6B                
  855C:.byte            07                
  855D:JSR              20 8B CA $8A8B             ; -> $8A8B
  855E:.byte            8B                
  855F:DEX              CA                
  8560:DEX              CA                
  8561:.byte            44                
sub_8562 = *  ; 1 refs
  8562:LDY              BC 0A 07 $070A,X        
  8563:ASL              0A                
  8564:.byte            07                
  8565:INC              FE 0A 07 $070A,X        
  8568:LDA              B1 C2 ($C2),Y        
  856A:RTS              60                
sub_856B = *  ; 4 refs
  856B:LDY              BC 00 07 $0700,X        
  856E:INC              FE 00 07 $0700,X        
  8571:LDA              B1 C4 ($C4),Y        
  8573:RTS              60                
  8574:BRK              00 04                
  8575:.byte            04                
  8576:PHP              08                
  8577:.byte            0C                
  8578:.byte            80                
  8579:CMP              C5 80 $80            
  857B:BRK              00 04                
; --- data $857D (3 bytes) ---
;   $857D: 62 00 00
  8580:PHP              08                
  8581:ORA              01 00 ($00,X)        
  8583:BRK              00 07                
; --- data $8585 (3 bytes) ---
;   $8585: 07 00 00
  8588:BRK              00 FF                
; --- data $858A (1 bytes) ---
;   $858A: FF
  858B:STA              8D C5 95 $95C5          
  858C:CMP              C5 95 $95            
  858D:STA              95 C5 $C5,X          
  858E:CMP              C5 07 $07            
  858F:.byte            07                
  8590:BRK              00 00                
; --- data $8592 (3 bytes) ---
;   $8592: 00 98 C5
  8595:BRK              00 FE                
; --- data $8597 (1 bytes) ---
;   $8597: 00
  8598:TXS              9A                
  8599:CMP              C5 08 $08            
  859A:PHP              08                
  859B:BRK              00 AE                
  859C:LDX              AE C5 B1 $B1C5          
  859F:CMP              C5 B4 $B4            
  85A1:CMP              C5 B9 $B9            
  85A3:CMP              C5 BC $BC            
  85A5:CMP              C5 D3 $D3            
  85A7:CMP              C5 EA $EA            
  85A9:CMP              C5 F7 $F7            
  85AA:.byte            F7                
  85AB:CMP              C5 22 $22            
  85AD:DEC              C6 04 $04            
  85AE:.byte            04                
  85AF:.byte            42                
  85B0:BRK              00 04                
  85B1:.byte            04                
  85B2:SEI              78                
  85B3:BRK              00 03                
  85B4:.byte            03                
  85B5:ROR              6E 03 4E $4E03          
  85B6:.byte            03                
  85B7:LSR              4E 00 01 $0100          
  85B8:BRK              00 01                
  85B9:ORA              01 33 ($33,X)        
  85BA:.byte            33                
  85BB:BRK              00 03                
  85BC:.byte            03                
  85BD:SEC              38                
  85BE:.byte            03                
  85BF:BRK              00 03                
  85C0:.byte            03                
  85C1:.byte            43                
  85C2:.byte            03                
  85C3:BRK              00 03                
  85C4:.byte            03                
  85C5:BVC              50 03 ->$85CA        
  85C7:BRK              00 03                
  85C8:.byte            03                
  85C9:.byte            5F                
  85CA:.byte            03                
  85CB:BRK              00 03                
  85CC:.byte            03                
  85CD:ADC              71 03 ($03),Y        
  85CE:.byte            03                
  85CF:BRK              00 03                
; --- data $85D1 (2 bytes) ---
;   $85D1: 86 00
  85D3:.byte            03                
  85D4:STX              86 03 $03            
  85D6:BRK              00 03                
  85D7:.byte            03                
  85D8:ADC              71 03 ($03),Y        
  85DA:BRK              00 03                
  85DB:.byte            03                
  85DC:.byte            5F                
  85DD:.byte            03                
  85DE:BRK              00 03                
  85E0:BVC              50 03 ->$85E5        
  85E2:BRK              00 03                
; --- data $85E4 (1 bytes) ---
;   $85E4: 43
  85E5:.byte            03                
  85E6:BRK              00 03                
  85E7:.byte            03                
  85E8:SEC              38                
  85E9:BRK              00 06                
  85EA:ASL              06 71 $71            
  85EC:ASL              06 97 $97            
  85EE:ASL              06 71 $71            
  85EF:ADC              71 06 ($06),Y        
  85F0:ASL              06 97 $97            
  85F1:.byte            97                
  85F2:ASL              06 71 $71            
  85F4:ASL              06 97 $97            
  85F6:BRK              00 07                
  85F7:.byte            07                
  85F8:CMP              C9 07 #$07           
  85FA:BRK              00 07                
  85FB:.byte            07                
  85FC:CMP              C9 07 #$07           
  85FE:BRK              00 07                
  85FF:.byte            07                
  8600:CMP              C9 07 #$07           
  8602:BRK              00 07                
  8603:.byte            07                
  8604:CMP              C9 02 #$02           
  8606:BRK              00 10                
  8607:BPL              10 B3 ->$85BC        
  8608:.byte            B3                
  8609:BPL              10 7F ->$868A        
  860A:.byte            7F                
  860B:BPL              10 A9 ->$85B6        
  860D:BPL              10 79 ->$8688        
  860F:CLC              18                
  8610:CMP              C9 18 #$18           
  8612:STX              8E 30 00 $0030          
  8615:BPL              10 B3 ->$85CA        
  8617:BPL              10 7F ->$8698        
  8619:BPL              10 A9 ->$85C4        
  861B:BPL              10 79 ->$8696        
  861D:CLC              18                
  861E:CMP              C9 18 #$18           
  8620:STX              8E 00 03 $0300          
  8622:.byte            03                
  8623:ROR              6A                
  8624:.byte            0C                
  8625:.byte            64                
  8626:.byte            03                
  8627:.byte            54                
  8628:.byte            03                
  8629:BRK              00 03                
  862B:.byte            54                
  862C:.byte            03                
  862D:BRK              00 06                
; --- data $862F (33 bytes) ---
;   $862F: 64 06 5F 06 00 07 4B 07 43 03 3F 03 64 03 3F 03
;   $863F: 64 03 3F 03 64 03 3F 03 64 03 3F 03 64 03 3F 03
;   $864F: 64
  8650:.byte            03                
  8651:.byte            3F                
  8652:.byte            03                
  8653:.byte            64                
  8654:BRK              00 D8                
reset_entry:
  8655:CLD              D8                
  8656:LDX              A2 00 #$00           
  8658:STX              8E 00 20 $2000          ; PPUCTRL
  865B:STX              8E 01 20 $2001          ; PPUMASK
  865D:JSR              20 CA 9A $9ACA             ; -> $9ACA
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
  8688:BCC              90 C6 ->$8650        
sub_868A = *  ; 1 refs
  868A:JSR              20 5B C9 $895B             ; -> $895B
  868D:JSR              20 9C CA $8A9C             ; -> $8A9C
sub_8690 = *  ; 1 refs
  8690:JSR              20 4A C9 $894A             ; -> $894A
  8693:JMP              4C 8A C6 $868A             ; -> $868A
sub_8696 = *  ; 2 refs
  8696:STX              86 10 $10            
  8698:STY              84 11 $11            
  869A:ASL              0A                
  869B:TAX              AA                
  869C:LDA              BD 8C DB $9B8C,X        
  869F:STA              85 F8 $F8            
  86A1:LDA              BD 8D DB $9B8D,X        
  86A4:STA              85 F9 $F9            
  86A6:LDY              A0 00 #$00           
  86A8:LDA              B1 F8 ($F8),Y        
  86A9:SED              F8                
  86AA:INY              C8                
  86AB:STA              85 14 $14            
  86AD:LDX              A6 13 $13            
  86AF:LDA              B1 F8 ($F8),Y        
  86B1:INY              C8                
  86B2:CLC              18                
  86B3:ADC              65 11 $11            
  86B5:STA              9D 00 02 $0200,X        
  86B7:.byte            02                
  86B8:LDA              B1 F8 ($F8),Y        
  86B9:SED              F8                
  86BA:INY              C8                
  86BB:STA              9D 01 02 $0201,X        
  86BE:LDA              B1 F8 ($F8),Y        
  86C0:INY              C8                
  86C1:STA              9D 02 02 $0202,X        
  86C4:LDA              B1 F8 ($F8),Y        
  86C5:SED              F8                
  86C6:INY              C8                
  86C7:CLC              18                
  86C8:ADC              65 10 $10            
  86CA:STA              9D 03 02 $0203,X        
  86CB:.byte            03                
  86CC:.byte            02                
  86CD:TXA              8A                
  86CE:CLC              18                
  86CF:ADC              69 3C #$3C           
  86D1:TAX              AA                
  86D2:DEC              C6 14 $14            
  86D4:BNE              D0 D9 ->$86AF        
  86D6:STX              86 13 $13            
  86D7:.byte            13                
  86D8:RTS              60                
sub_86D9 = *  ; 2 refs
  86D9:LDY              A4 2B $2B            
  86DB:LDA              A9 00 #$00           
  86DC:BRK              00 AA                
  86DD:TAX              AA                
  86DE:CLC              18                
  86DF:DEY              88                
  86E0:BEQ              F0 08 ->$86EA        
  86E2:ADC              69 0A #$0A           
  86E4:BCC              90 F9 ->$86DF        
  86E6:INX              E8                
  86E7:CLC              18                
  86E8:BCC              90 F5 ->$86DF        
  86EA:CLC              18                
  86EB:ADC              65 5A $5A            
  86ED:STA              85 26 $26            
  86EF:TXA              8A                
  86F0:ADC              65 5B $5B            
  86F1:.byte            5B                
  86F2:STA              85 27 $27            
  86F4:RTS              60                
  86F5:LDA              A5 2B $2B            
  86F7:LDY              A0 00 #$00           
  86F9:SEC              38                
  86FA:SBC              E9 0A #$0A           
  86FB:ASL              0A                
  86FC:BCC              90 03 ->$8701        
  86FE:INY              C8                
  86FF:BNE              D0 F9 ->$86FA        
  8701:STY              84 65 $65            
  8703:TYA              98                
  8704:ORA              09 40 #$40           
  8706:STA              85 69 $69            
  8708:RTS              60                
sub_8709 = *  ; 2 refs
  8709:LDA              A9 20 #$20           
  870B:STA              85 FB $FB            
  870D:LDA              A9 83 #$83           
  870F:STA              85 FA $FA            
  8711:LDA              A9 11 #$11           
  8713:STA              85 23 $23            
  8715:LDX              A6 2D $2D            
  8717:LDA              A5 FB $FB            
  8719:STA              9D 00 01 $0100,X        
  871C:INX              E8                
  871D:LDA              A5 FA $FA            
  871F:STA              9D 00 01 $0100,X        
  8720:BRK              00 01                
  8722:INX              E8                
  8723:LDA              A9 59 #$59           
  8725:STA              9D 00 01 $0100,X        
  8728:INX              E8                
  8729:LDA              A5 69 $69            
  872B:STA              9D 00 01 $0100,X        
  872E:INX              E8                
  872F:JSR              20 3A CA $8A3A             ; -> $8A3A
  8732:JSR              20 1F CA $8A1F             ; -> $8A1F
  8735:LDA              A5 FA $FA            
  8737:CLC              18                
  8738:ADC              69 20 #$20           
  873A:STA              85 FA $FA            
  873C:BCC              90 02 ->$8740        
  873E:INC              E6 FB $FB            
  8740:DEC              C6 23 $23            
  8742:BNE              D0 D1 ->$8715        
  8744:LDA              A9 00 #$00           
  8746:STA              85 3B $3B            
  8748:STA              85 2A $2A            
  874A:STA              85 28 $28            
  874C:STA              85 51 $51            
  874E:LDA              A9 00 #$00           
  8750:STA              85 50 $50            
  8752:JSR              20 86 C7 $8786             ; -> $8786
  8755:LDY              A4 3B $3B            
  8757:STA              99 80 00 $0080,Y        
  875A:INC              E6 3B $3B            
  875C:LSR              4A                
  875D:PHA              48                
  875E:BCC              90 07 ->$8767        
  8760:LDX              A6 50 $50            
  8762:LDY              A4 51 $51            
  8764:JSR              20 9F C7 $879F             ; -> $879F
  8767:PLA              68                
  8768:LSR              4A                
  8769:BCC              90 07 ->$8772        
  876B:LDX              A6 50 $50            
  876D:LDY              A4 51 $51            
  876F:JSR              20 D1 C7 $87D1             ; -> $87D1
  8772:JSR              20 1F CA $8A1F             ; -> $8A1F
  8775:INC              E6 50 $50            
  8777:LDA              A5 50 $50            
  8779:CMP              C9 07 #$07           
  877B:BNE              D0 D5 ->$8752        
  877D:INC              E6 51 $51            
  877F:LDA              A5 51 $51            
  8781:CMP              C9 05 #$05           
  8783:BNE              D0 C9 ->$874E        
  8785:RTS              60                
sub_8786 = *  ; 1 refs
  8786:DEC              C6 2A $2A            
  8788:BPL              10 0C ->$8796        
  878A:LDA              A9 03 #$03           
  878C:STA              85 2A $2A            
  878E:LDY              A4 28 $28            
  8790:LDA              B1 26 ($26),Y        
  8792:STA              85 29 $29            
  8794:INC              E6 28 $28            
  8796:LDA              A5 29 $29            
  8798:AND              29 03 #$03           
  879A:LSR              46 29 $29            
  879C:LSR              46 29 $29            
  879E:RTS              60                
sub_879F = *  ; 4 refs
  879F:JSR              20 6F CE $8E6F             ; -> $8E6F
  87A2:LDX              A6 2D $2D            
  87A4:LDA              A5 FB $FB            
  87A6:STA              9D 00 01 $0100,X        
  87A9:INX              E8                
  87AA:LDA              A5 FA $FA            
  87AC:STA              9D 00 01 $0100,X        
  87AF:INX              E8                
  87B0:LDA              A9 04 #$04           
  87B2:STA              9D 00 01 $0100,X        
  87B5:INX              E8                
  87B6:LDA              A5 69 $69            
  87B8:STA              9D 00 01 $0100,X        
  87BB:INX              E8                
  87BC:LDA              A9 02 #$02           
  87BE:STA              9D 00 01 $0100,X        
  87C1:INX              E8                
  87C2:LDA              A9 03 #$03           
  87C4:STA              9D 00 01 $0100,X        
  87C6:ORA              01 E8 ($E8,X)        
  87C7:INX              E8                
  87C8:LDA              A9 04 #$04           
  87CA:STA              9D 00 01 $0100,X        
  87CD:INX              E8                
  87CE:JMP              4C 3A CA $8A3A             ; -> $8A3A
sub_87D1 = *  ; 4 refs
  87D1:JSR              20 6F CE $8E6F             ; -> $8E6F
  87D4:LDX              A6 2D $2D            
  87D6:LDA              A5 FB $FB            
  87D8:STA              9D 00 01 $0100,X        
  87DB:INX              E8                
  87DC:LDA              A5 FA $FA            
  87DE:STA              9D 00 01 $0100,X        
  87E1:INX              E8                
  87E2:LDA              A9 84 #$84           
  87E4:STA              9D 00 01 $0100,X        
  87E7:INX              E8                
  87E8:LDA              A5 69 $69            
  87EA:STA              9D 00 01 $0100,X        
  87ED:INX              E8                
  87EE:LDA              A9 05 #$05           
  87F0:STA              9D 00 01 $0100,X        
  87F3:INX              E8                
  87F4:LDA              A9 06 #$06           
  87F6:STA              9D 00 01 $0100,X        
  87F9:INX              E8                
  87FA:LDA              A9 07 #$07           
  87FC:STA              9D 00 01 $0100,X        
  87FF:INX              E8                
  8800:JMP              4C 3A CA $8A3A             ; -> $8A3A
  8801:.byte            3A                
  8802:DEX              CA                
sub_8803 = *  ; 3 refs
  8803:JSR              20 6F CE $8E6F             ; -> $8E6F
  8805:DEC              CE A6 2D $2DA6          
  8806:LDX              A6 2D $2D            
  8807:AND              2D A5 FB $BBA5          
  8808:LDA              A5 FB $FB            
  8809:.byte            FB                
  880A:STA              9D 00 01 $0100,X        
  880B:BRK              00 01                
  880C:ORA              01 E8 ($E8,X)        
  880D:INX              E8                
  880E:LDA              A5 FA $FA            
  8810:STA              9D 00 01 $0100,X        
  8813:INX              E8                
  8814:LDA              A9 44 #$44           
  8816:STA              9D 00 01 $0100,X        
  8817:BRK              00 01                
  8818:ORA              01 E8 ($E8,X)        
  8819:INX              E8                
  881A:LDA              A5 69 $69            
  881C:STA              9D 00 01 $0100,X        
  881F:INX              E8                
  8820:JMP              4C 3A CA $8A3A             ; -> $8A3A
  8821:.byte            3A                
  8822:DEX              CA                
sub_8823 = *  ; 3 refs
  8823:JSR              20 6F CE $8E6F             ; -> $8E6F
  8825:DEC              CE A6 2D $2DA6          
  8826:LDX              A6 2D $2D            
  8828:LDA              A5 FB $FB            
  882A:STA              9D 00 01 $0100,X        
  882D:INX              E8                
  882E:LDA              A5 FA $FA            
  882F:.byte            FA                
  8830:STA              9D 00 01 $0100,X        
  8833:INX              E8                
  8834:LDA              A9 C4 #$C4           
  8836:STA              9D 00 01 $0100,X        
  8839:INX              E8                
  883A:LDA              A5 69 $69            
  883C:STA              9D 00 01 $0100,X        
  883F:INX              E8                
  8840:JMP              4C 3A CA $8A3A             ; -> $8A3A
sub_8843 = *  ; 5 refs
  8843:LDX              A6 2B $2B            
  8845:STX              86 B6 $B6            
  8847:LDX              A2 00 #$00           
  8848:BRK              00 86                
  8849:STX              86 B7 $B7            
  884B:STX              86 B8 $B8            
  884D:LDX              A2 02 #$02           
  884F:JMP              4C A0 C8 $88A0             ; -> $88A0
  8850:LDY              A0 C8 #$C8           
  8851:INY              C8                
sub_8852 = *  ; 2 refs
  8852:LDA              A5 60 $60            
  8854:STA              85 B6 $B6            
  8856:LDA              A9 00 #$00           
  8858:STA              85 B7 $B7            
  885A:STA              85 B8 $B8            
  885C:LDX              A2 01 #$01           
  885E:LDA              A9 23 #$23           
  8860:LDY              A0 57 #$57           
  8861:.byte            57                
  8862:JMP              4C A0 C8 $88A0             ; -> $88A0
sub_8865 = *  ; 2 refs
  8865:LDA              A5 52 $52            
  8867:STA              85 B6 $B6            
  8868:LDX              B6 A5 $A5,Y          
  8869:LDA              A5 53 $53            
  886A:.byte            53                
  886B:STA              85 B7 $B7            
  886D:LDA              A5 54 $54            
  886F:STA              85 B8 $B8            
  8871:LDX              A2 06 #$06           
  8873:LDA              A9 23 #$23           
  8875:LDY              A0 22 #$22           
  8877:JMP              4C A0 C8 $88A0             ; -> $88A0
sub_887A = *  ; 2 refs
  887A:LDA              A5 56 $56            
  887C:STA              85 B6 $B6            
  887E:LDA              A5 57 $57            
  8880:STA              85 B7 $B7            
  8882:LDA              A5 58 $58            
  8884:STA              85 B8 $B8            
  8886:LDX              A2 06 #$06           
  8888:LDA              A9 23 #$23           
  888A:LDY              A0 2C #$2C           
  888C:JMP              4C A0 C8 $88A0             ; -> $88A0
  888D:LDY              A0 C8 #$C8           
sub_888F = *  ; 3 refs
  888F:LDA              A5 5F $5F            
  8891:STA              85 B6 $B6            
  8893:LDA              A9 00 #$00           
  8895:STA              85 B7 $B7            
  8897:LDX              A2 02 #$02           
  8899:LDA              A9 23 #$23           
  889B:LDY              A0 5A #$5A           
  889D:JMP              4C A0 C8 $88A0             ; -> $88A0
sub_88A0 = *  ; 5 refs
  88A0:STX              86 23 $23            
  88A2:LDX              A6 2D $2D            
  88A4:STA              9D 00 01 $0100,X        
  88A7:INX              E8                
  88A8:TYA              98                
  88A9:STA              9D 00 01 $0100,X        
  88AA:BRK              00 01                
  88AC:INX              E8                
  88AD:LDA              A5 23 $23            
  88AF:STA              9D 00 01 $0100,X        
  88B2:INX              E8                
  88B3:LDA              A9 0A #$0A           
  88B5:STA              85 BC $BC            
  88B6:LDY              BC A9 00 $00A9,X        
  88B7:LDA              A9 00 #$00           
  88B9:STA              85 BD $BD            
  88BB:STA              85 BE $BE            
  88BD:LDY              A4 23 $23            
  88BF:CPY              C0 00 #$00           
  88C1:BNE              D0 17 ->$88DA        
  88C2:.byte            17                
  88C3:INY              C8                
  88C4:CPY              C0 07 #$07           
  88C6:BEQ              F0 12 ->$88DA        
  88C7:.byte            12                
  88C8:LDA              A5 B6 $B6            
  88C9:LDX              B6 38 $38,Y          
  88CA:SEC              38                
  88CB:SBC              F9 F3 C8 $88F3,Y        
  88CE:LDA              A5 B7 $B7            
  88D0:SBC              F9 F9 C8 $88F9,Y        
  88D3:LDA              A5 B8 $B8            
  88D5:SBC              F9 FF C8 $88FF,Y        
  88D8:BCS              B0 E9 ->$88C3        
  88DA:STY              84 23 $23            
  88DC:JSR              20 06 C9 $8906             ; -> $8906
  88DE:CMP              C9 A5 #$A5           
  88DF:LDA              A5 B9 $B9            
  88E0:LDA              B9 48 88 $8848,Y        
  88E1:PHA              48                
  88E2:DEY              88                
  88E3:BNE              D0 F7 ->$88DC        
  88E5:PLA              68                
  88E6:ORA              09 D0 #$D0           
  88E8:STA              9D 00 01 $0100,X        
  88EB:INX              E8                
  88EC:INY              C8                
  88ED:CPY              C4 23 $23            
  88EF:BNE              D0 F4 ->$88E5        
  88F1:JMP              4C 3A CA $8A3A             ; -> $8A3A
  88F3:DEX              CA                
  88F4:ASL              0A                
  88F5:.byte            64                
  88F6:INX              E8                
  88F7:BPL              10 A0 ->$8899        
  88F8:LDY              A0 40 #$40           
  88F9:RTI              40                
  88FA:BRK              00 00                
  88FB:BRK              00 03                
; --- data $88FD (2 bytes) ---
;   $88FD: 27 86
  88FF:.byte            42                
  8900:BRK              00 00                
  8901:BRK              00 00                
; --- data $8903 (2 bytes) ---
;   $8903: 00 01
  8905:.byte            0F                
sub_8906 = *  ; 1 refs
  8906:TXA              8A                
  8907:PHA              48                
  8908:TYA              98                
  8909:PHA              48                
  890A:LDY              A0 18 #$18           
  890B:CLC              18                
  890C:LDA              A9 00 #$00           
  890E:STA              85 B9 $B9            
  8910:STA              85 BA $BA            
  8912:STA              85 BB $BB            
  8914:ASL              06 B6 $B6            
  8916:ROL              26 B7 $B7            
  8918:ROL              26 B8 $B8            
  891A:ROL              26 B9 $B9            
  891C:ROL              26 BA $BA            
  891E:ROL              26 BB $BB            
  8920:LDA              A5 B9 $B9            
  8922:SEC              38                
  8923:SBC              E5 BC $BC            
  8925:STA              85 BF $BF            
  8927:LDA              A5 BA $BA            
  8929:SBC              E5 BD $BD            
  892A:LDA              BD AA A5 $A5AA,X        
  892B:TAX              AA                
  892C:LDA              A5 BB $BB            
  892D:.byte            BB                
  892E:SBC              E5 BE $BE            
  8930:BCC              90 0A ->$893C        
  8932:STX              86 BA $BA            
  8934:STA              85 BB $BB            
  8936:LDA              A5 BF $BF            
  8938:STA              85 B9 $B9            
  893A:INC              E6 B6 $B6            
  893C:DEY              88                
  893D:BNE              D0 D5 ->$8914        
  893F:PLA              68                
  8940:TAY              A8                
  8941:PLA              68                
  8942:TAX              AA                
  8943:RTS              60                
sub_8944 = *  ; 2 refs
  8944:LDA              A5 03 $03            
  8946:AND              29 E7 #$E7           
  8948:STA              85 03 $03            
sub_894A = *  ; 5 refs
  894A:LDA              A9 00 #$00           
  894C:STA              85 07 $07            
  894E:LDA              A5 07 $07            
  8950:BEQ              F0 FC ->$894E        
  8951:.byte            FC                
  8952:RTS              60                
sub_8953 = *  ; 5 refs
  8953:LDA              A5 03 $03            
  8955:ORA              09 18 #$18           
  8957:STA              85 03 $03            
  8959:BNE              D0 EF ->$894A        
sub_895B = *  ; 1 refs
  895B:DEC              C6 1D $1D            
  895D:BPL              10 0F ->$896E        
  895F:LDA              A9 05 #$05           
  8961:STA              85 1D $1D            
  8962:ORA              1D A2 07 $07A2,X        
  8963:LDX              A2 07 #$07           
  8964:.byte            07                
  8965:LDA              B5 15 $15,X          
  8967:BEQ              F0 02 ->$896B        
  8969:DEC              D6 15 $15,X          
  896A:ORA              15 CA $CA,X          
  896B:DEX              CA                
  896C:BPL              10 F7 ->$8965        
  896E:RTS              60                
sub_896F = *  ; 2 refs
  896F:LDX              A2 00 #$00           
  8971:JSR              20 8F C9 $898F             ; -> $898F
  8974:LDX              A2 01 #$01           
  8975:ORA              01 20 ($20,X)        
  8976:JSR              20 8F C9 $898F             ; -> $898F
  8977:.byte            8F                
  8978:CMP              C9 A2 #$A2           
  8979:LDX              A2 02 #$02           
  897A:.byte            02                
  897B:JSR              20 8F C9 $898F             ; -> $898F
  897E:JMP              4C 81 C9 $8981             ; -> $8981
sub_8981 = *  ; 3 refs
  8981:LDX              A2 00 #$00           
  8983:LDA              A9 F4 #$F4           
  8985:STA              9D 00 02 $0200,X        
  8988:INX              E8                
  8989:INX              E8                
  898A:INX              E8                
  898B:INX              E8                
  898C:BNE              D0 F7 ->$8985        
  898E:RTS              60                
sub_898F = *  ; 3 refs
  898F:LDA              A5 02 $02            
  8991:AND              29 FB #$FB           
  8993:STA              85 02 $02            
  8995:STA              8D 00 20 $2000          ; PPUCTRL
  8998:TXA              8A                
  8999:ASL              0A                
  899A:ASL              0A                
  899B:ORA              09 20 #$20           
  899D:LDX              AE 02 20 $2002          ; PPUSTATUS
  899E:.byte            02                
  899F:JSR              20 8D 06 $068D             ; -> $068D
  89A0:STA              8D 06 20 $2006          ; PPUADDR
  89A2:JSR              20 A9 00 $00A9             ; -> $00A9
  89A3:LDA              A9 00 #$00           
  89A5:STA              8D 06 20 $2006          ; PPUADDR
  89A8:LDY              A0 C0 #$C0           
  89AA:LDX              A2 04 #$04           
  89AC:LDA              A9 00 #$00           
  89AE:STA              8D 07 20 $2007          ; PPUDATA
  89B1:DEY              88                
  89B2:BNE              D0 FA ->$89AE        
  89B4:DEX              CA                
  89B5:BNE              D0 F7 ->$89AE        
  89B7:LDY              A0 40 #$40           
  89B9:TXA              8A                
  89BA:STA              8D 07 20 $2007          ; PPUDATA
  89BD:DEY              88                
  89BE:BNE              D0 FA ->$89BA        
  89C0:RTS              60                
  89C1:LDX              AE 02 20 $2002          ; PPUSTATUS
  89C4:STA              8D 06 20 $2006          ; PPUADDR
  89C7:PHA              48                
  89C8:INY              C8                
  89C9:LDA              B1 FE ($FE),Y        
  89CB:STA              8D 06 20 $2006          ; PPUADDR
  89CE:INY              C8                
  89CF:LDA              B1 FE ($FE),Y        
  89D0:INC              FE 0A AA $AA0A,X        
  89D1:ASL              0A                
  89D2:TAX              AA                
  89D3:LDA              A5 02 $02            
  89D5:ORA              09 04 #$04           
  89D7:BCS              B0 02 ->$89DB        
  89D9:AND              29 FB #$FB           
  89DA:.byte            FB                
  89DB:STA              85 02 $02            
  89DD:STA              8D 00 20 $2000          ; PPUCTRL
  89DF:JSR              20 8A 0A $0A8A             ; -> $0A8A
  89E0:TXA              8A                
  89E1:ASL              0A                
  89E2:LDA              B1 FE ($FE),Y        
  89E4:AND              29 3F #$3F           
  89E5:.byte            3F                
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
  89F9:JSR              20 CA D0 $90CA             ; -> $90CA
  89FA:DEX              CA                
  89FB:BNE              D0 F7 ->$89F4        
  89FC:.byte            F7                
  89FD:PLA              68                
  89FE:CMP              C9 3F #$3F           
  8A00:BNE              D0 0C ->$8A0E        
  8A01:.byte            0C                
  8A02:STA              8D 06 20 $2006          ; PPUADDR
  8A05:STX              8E 06 20 $2006          ; PPUADDR
  8A07:JSR              20 8E 06 $068E             ; -> $068E
  8A08:STX              8E 06 20 $2006          ; PPUADDR
  8A0A:JSR              20 8E 06 $068E             ; -> $068E
  8A0B:STX              8E 06 20 $2006          ; PPUADDR
  8A0D:JSR              20 98 38 $3898             ; -> $3898
  8A0E:TYA              98                
  8A0F:SEC              38                
  8A10:ADC              65 FE $FE            
  8A12:STA              85 FE $FE            
  8A14:BCC              90 02 ->$8A18        
  8A15:.byte            02                
  8A16:INC              E6 FF $FF            
sub_8A18 = *  ; 2 refs
  8A18:LDY              A0 00 #$00           
  8A1A:LDA              B1 FE ($FE),Y        
  8A1C:BNE              D0 A3 ->$89C1        
  8A1E:RTS              60                
sub_8A1F = *  ; 5 refs
  8A1F:LDY              A4 1E $1E            
  8A20:ASL              1E F0 FB $BBF0,X        
  8A21:BEQ              F0 FB ->$8A1E        
  8A23:DEY              88                
  8A24:STY              84 2D $2D            
  8A26:STY              84 1E $1E            
  8A28:LDA              A9 00 #$00           
  8A2A:STA              85 FE $FE            
  8A2C:LDA              A9 01 #$01           
  8A2E:STA              85 FF $FF            
  8A30:JMP              4C 18 CA $8A18             ; -> $8A18
sub_8A33 = *  ; 3 refs
  8A33:STA              85 FE $FE            
  8A35:STY              84 FF $FF            
  8A37:JMP              4C 18 CA $8A18             ; -> $8A18
sub_8A3A = *  ; 6 refs
  8A3A:STX              86 2D $2D            
  8A3C:LDA              A9 00 #$00           
  8A3E:STA              9D 00 01 $0100,X        
  8A40:ORA              01 A9 ($A9,X)        
  8A41:LDA              A9 01 #$01           
  8A42:ORA              01 85 ($85,X)        
  8A43:STA              85 1E $1E            
  8A44:ASL              1E 60 A5 $A560,X        
  8A45:RTS              60                
sub_8A46 = *  ; 1 refs
  8A46:LDA              A5 0C $0C            
  8A47:.byte            0C                
  8A48:PHA              48                
  8A49:LDY              A0 01 #$01           
  8A4A:ORA              01 8C ($8C,X)        
  8A4B:STY              8C 16 40 $4016          ; CTRL1
  8A4C:ASL              16 40 $40,X          
  8A4E:DEY              88                
  8A4F:STY              8C 16 40 $4016          ; CTRL1
  8A50:ASL              16 40 $40,X          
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
; --- data $8A71 (6 bytes) ---
;   $8A71: C9 80 90 05 49 FF
  8A77:CLC              18                
  8A78:ADC              69 01 #$01           
  8A7A:RTS              60                
; --- data $8A7B (2 bytes) ---
;   $8A7B: A0 00
  8A7D:LSR              4A                
  8A7E:BCS              B0 05 ->$8A85        
  8A80:INY              C8                
  8A81:CPY              C0 08 #$08           
  8A83:BNE              D0 F8 ->$8A7D        
  8A85:RTS              60                
; --- data $8A86 (2 bytes) ---
;   $8A86: 2A 49
  8A88:ORA              01 6A ($6A,X)        
  8A8A:RTS              60                
sub_8A8B = *  ; 2 refs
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
  8AA7:DEX              CA                
  8AA8:CMP              D5 CB $CB,X          
  8AAA:EOR              59 D1 3B $3BD1,Y        
  8AAD:CMP              D1 AD ($AD),Y        
  8AAE:LDA              AD D1 E0 $A0D1          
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
  8AC8:RTS              60                
  8AC9:LDA              A9 00 #$00           
  8ACA:BRK              00 85                
  8ACB:STA              85 52 $52            
  8ACD:STA              85 53 $53            
  8ACF:STA              85 54 $54            
  8AD0:.byte            54                
  8AD1:LDA              A9 03 #$03           
  8AD3:STA              85 05 $05            
  8AD5:RTS              60                
; --- data $8AD6 (35 bytes) ---
;   $8AD6: 20 44 C9 20 6F C9 A5 02 29 FC 85 02 A9 0C 85 6C
;   $8AE6: A9 86 A0 DD 20 33 CA A9 B7 A0 DE 20 33 CA 20 F5
;   $8AF6: C6 A5 65
  8AF9:ASL              0A                
  8AFA:TAX              AA                
  8AFB:LDA              BD 3E D2 $923E,X        
  8AFE:LDY              BC 3F D2 $923F,X        
  8AFF:.byte            3F                
  8B00:.byte            D2                
  8B01:JSR              20 9C C1 $819C             ; -> $819C
  8B04:JSR              20 D9 C6 $86D9             ; -> $86D9
  8B07:JSR              20 09 C7 $8709             ; -> $8709
  8B0A:JSR              20 AA CD $8DAA             ; -> $8DAA
  8B0D:LDA              A5 62 $62            
  8B0F:STA              85 63 $63            
  8B11:LDY              A0 09 #$09           
  8B13:LDA              B1 26 ($26),Y        
  8B15:AND              29 0F #$0F           
  8B17:STA              85 51 $51            
  8B19:LDA              B1 26 ($26),Y        
  8B1B:LSR              4A                
  8B1C:LSR              4A                
  8B1D:LSR              4A                
  8B1E:LSR              4A                
  8B1F:STA              85 50 $50            
  8B20:BVC              50 20 ->$8B42        
  8B21:JSR              20 55 CD $8D55             ; -> $8D55
  8B22:EOR              55 CD $CD,X          
  8B24:LDA              A5 5E $5E            
  8B26:STA              85 5F $5F            
  8B28:LDA              A9 1D #$1D           
  8B2A:STA              85 5D $5D            
  8B2C:LDA              A9 23 #$23           
  8B2E:LDY              A0 36 #$36           
  8B30:JSR              20 43 C8 $8843             ; -> $8843
  8B33:JSR              20 52 C8 $8852             ; -> $8852
  8B36:JSR              20 65 C8 $8865             ; -> $8865
  8B39:JSR              20 7A C8 $887A             ; -> $887A
  8B3C:JSR              20 8F C8 $888F             ; -> $888F
  8B3F:JSR              20 1F CA $8A1F             ; -> $8A1F
  8B42:LDA              A9 04 #$04           
  8B44:LDY              A4 38 $38            
  8B46:BEQ              F0 02 ->$8B4A        
  8B48:LDA              A9 05 #$05           
  8B4A:STA              85 05 $05            
  8B4C:JSR              20 5A CB $8B5A             ; -> $8B5A
  8B4F:JSR              20 53 C9 $8953             ; -> $8953
  8B52:LDA              A9 06 #$06           
  8B54:STA              8D D0 07 $07D0          
  8B57:JMP              4C CC C1 $81CC             ; -> $81CC
sub_8B5A = *  ; 2 refs
  8B5A:JSR              20 81 C9 $8981             ; -> $8981
  8B5D:LDA              A5 12 $12            
  8B5F:STA              85 13 $13            
  8B61:JSR              20 9B CB $8B9B             ; -> $8B9B
  8B64:JSR              20 D3 CB $8BD3             ; -> $8BD3
  8B67:JSR              20 73 CD $8D73             ; -> $8D73
  8B6A:JSR              20 8E CD $8D8E             ; -> $8D8E
  8B6D:LDA              A5 12 $12            
  8B6F:CLC              18                
  8B70:ADC              69 44 #$44           
  8B72:STA              85 12 $12            
  8B74:LDA              A5 0D $0D            
  8B76:AND              29 10 #$10           
  8B78:BEQ              F0 20 ->$8B9A        
  8B7A:LDA              A5 0C $0C            
  8B7C:AND              29 20 #$20           
  8B7E:BEQ              F0 0B ->$8B8B        
  8B80:LDA              A5 37 $37            
  8B82:BEQ              F0 2D ->$8BB1        
  8B84:LDA              A9 0A #$0A           
  8B85:ASL              0A                
  8B86:STA              85 05 $05            
  8B88:JMP              4C 57 C2 $8257             ; -> $8257
  8B8B:LDA              A5 03 $03            
  8B8D:AND              29 EF #$EF           
  8B8F:STA              85 03 $03            
  8B91:LDA              A9 07 #$07           
  8B93:STA              8D D0 07 $07D0          
  8B96:LDA              A9 0E #$0E           
  8B98:STA              85 05 $05            
  8B9A:RTS              60                
sub_8B9B = *  ; 1 refs
  8B9B:DEC              C6 5D $5D            
  8B9D:BPL              10 33 ->$8BD2        
  8B9F:LDA              A9 01 #$01           
  8BA1:STA              8D D0 07 $07D0          
  8BA4:LDA              A9 1D #$1D           
  8BA6:STA              85 5D $5D            
  8BA8:DEC              C6 5F $5F            
  8BAA:JSR              20 8F C8 $888F             ; -> $888F
  8BAD:LDA              A5 5F $5F            
  8BAF:BNE              D0 21 ->$8BD2        
  8BB1:INC              E6 6C $6C            
  8BB3:LDA              A9 92 #$92           
  8BB5:LDY              A0 D3 #$D3           
  8BB7:JSR              20 9C C1 $819C             ; -> $819C
  8BBA:JSR              20 AB C1 $81AB             ; -> $81AB
  8BBD:JSR              20 5A CB $8B5A             ; -> $8B5A
  8BC0:LDA              A9 08 #$08           
  8BC2:STA              8D D0 07 $07D0          
  8BC5:LDA              A9 3C #$3C           
  8BC7:LDX              A2 03 #$03           
  8BC9:DEC              C6 60 $60            
  8BCA:RTS              60                
  8BCB:BPL              10 02 ->$8BCF        
  8BCD:LDX              A2 06 #$06           
  8BCF:JMP              4C 0C D1 $910C             ; -> $910C
  8BD0:.byte            0C                
  8BD1:CMP              D1 60 ($60),Y        
  8BD2:RTS              60                
sub_8BD3 = *  ; 1 refs
  8BD3:LDA              A5 0D $0D            
  8BD5:LSR              4A                
  8BD6:BCC              90 03 ->$8BDB        
  8BD8:JMP              4C 56 CC $8C56             ; -> $8C56
  8BDB:LSR              4A                
  8BDC:BCC              90 03 ->$8BE1        
  8BDE:JMP              4C 0B CC $8C0B             ; -> $8C0B
  8BE1:LSR              4A                
  8BE2:BCC              90 03 ->$8BE7        
  8BE4:JMP              4C FA CC $8CFA             ; -> $8CFA
  8BE7:LSR              4A                
  8BE8:BCC              90 03 ->$8BED        
  8BEA:JMP              4C A8 CC $8CA8             ; -> $8CA8
  8BED:RTS              60                
sub_8BEE = *  ; 4 refs
  8BEE:LDA              A9 05 #$05           
  8BEF:ORA              05 8D $8D            
  8BF0:STA              8D D0 07 $07D0          
  8BF1:BNE              D0 07 ->$8BFA        
  8BF3:LDA              A9 07 #$07           
  8BF5:LDX              A2 0F #$0F           
  8BF7:JMP              4C 0C D1 $910C             ; -> $910C
  8BFA:LDY              A0 03 #$03           
  8BFC:LDA              A5 2B $2B            
  8BFE:INC              E6 2B $2B            
  8C00:CMP              C9 63 #$63           
  8C01:.byte            63                
  8C02:BNE              D0 02 ->$8C06        
  8C04:LDY              A0 08 #$08           
  8C06:STY              84 05 $05            
  8C08:JMP              4C 57 C2 $8257             ; -> $8257
sub_8C0B = *  ; 1 refs
  8C0B:LDA              A9 02 #$02           
  8C0D:STA              85 1F $1F            
  8C0F:LDY              A4 61 $61            
  8C11:LDA              B9 80 00 $0080,Y        
  8C14:CMP              C9 02 #$02           
  8C16:BCC              90 2A ->$8C42        
  8C18:LDX              A6 50 $50            
  8C1A:BNE              D0 01 ->$8C1D        
  8C1C:RTS              60                
  8C1D:TAX              AA                
  8C1E:DEY              88                
  8C1F:LDA              B9 80 00 $0080,Y        
  8C21:BRK              00 C9                
  8C22:CMP              C9 02 #$02           
  8C24:BCC              90 01 ->$8C27        
  8C26:RTS              60                
  8C27:ORA              09 02 #$02           
  8C29:STA              99 80 00 $0080,Y        
  8C2C:INY              C8                
  8C2D:TXA              8A                
  8C2E:AND              29 01 #$01           
  8C30:STA              99 80 00 $0080,Y        
  8C33:LDX              A6 50 $50            
  8C35:LDY              A4 51 $51            
  8C37:JSR              20 23 C8 $8823             ; -> $8823
  8C3A:LDX              A6 50 $50            
  8C3C:DEX              CA                
  8C3D:JSR              20 D1 C7 $87D1             ; -> $87D1
  8C40:INC              E6 1F $1F            
  8C42:LDA              A5 50 $50            
  8C44:BNE              D0 03 ->$8C49        
  8C46:JMP              4C EE CB $8BEE             ; -> $8BEE
  8C49:DEC              C6 50 $50            
  8C4B:JSR              20 55 CD $8D55             ; -> $8D55
  8C4C:EOR              55 CD $CD,X          
  8C4E:LDA              A5 1F $1F            
  8C50:STA              8D D0 07 $07D0          
  8C53:JMP              4C 66 CD $8D66             ; -> $8D66
sub_8C56 = *  ; 1 refs
  8C56:LDA              A9 02 #$02           
  8C58:STA              85 1F $1F            
  8C5A:LDY              A4 61 $61            
  8C5C:INY              C8                
  8C5D:LDA              B9 80 00 $0080,Y        
  8C60:CMP              C9 02 #$02           
  8C62:BCC              90 2E ->$8C92        
  8C64:LDX              A6 50 $50            
  8C66:CPX              E0 05 #$05           
  8C68:BNE              D0 01 ->$8C6B        
  8C6A:RTS              60                
  8C6B:TAX              AA                
  8C6C:INY              C8                
  8C6D:LDA              B9 80 00 $0080,Y        
  8C70:CMP              C9 02 #$02           
  8C72:BCC              90 01 ->$8C75        
  8C74:RTS              60                
  8C75:ORA              09 02 #$02           
  8C77:STA              99 80 00 $0080,Y        
  8C78:.byte            80                
  8C79:BRK              00 88                
  8C7A:DEY              88                
  8C7B:TXA              8A                
  8C7C:AND              29 01 #$01           
  8C7E:STA              99 80 00 $0080,Y        
  8C81:LDX              A6 50 $50            
  8C83:INX              E8                
  8C84:LDY              A4 51 $51            
  8C86:JSR              20 23 C8 $8823             ; -> $8823
  8C89:LDX              A6 50 $50            
  8C8B:INX              E8                
  8C8C:INX              E8                
  8C8D:JSR              20 D1 C7 $87D1             ; -> $87D1
  8C90:INC              E6 1F $1F            
  8C92:LDA              A5 50 $50            
  8C94:CMP              C9 05 #$05           
  8C96:BNE              D0 03 ->$8C9B        
  8C98:JMP              4C EE CB $8BEE             ; -> $8BEE
  8C9B:INC              E6 50 $50            
  8C9D:JSR              20 55 CD $8D55             ; -> $8D55
  8CA0:LDA              A5 1F $1F            
  8CA1:.byte            1F                
  8CA2:STA              8D D0 07 $07D0          
  8CA5:JMP              4C 66 CD $8D66             ; -> $8D66
sub_8CA8 = *  ; 1 refs
  8CA8:LDA              A9 02 #$02           
  8CAA:STA              85 1F $1F            
  8CAC:LDY              A4 61 $61            
  8CAE:LDA              B9 80 00 $0080,Y        
  8CB1:LSR              4A                
  8CB2:BCC              90 32 ->$8CE6        
  8CB4:ROL              2A                
  8CB5:LDX              A6 51 $51            
  8CB7:BNE              D0 01 ->$8CBA        
  8CB9:RTS              60                
  8CBA:TAX              AA                
  8CBB:TYA              98                
  8CBC:SEC              38                
  8CBD:SBC              E9 07 #$07           
  8CBF:TAY              A8                
  8CC0:LDA              B9 80 00 $0080,Y        
  8CC3:LSR              4A                
  8CC4:BCC              90 01 ->$8CC7        
  8CC6:RTS              60                
  8CC7:SEC              38                
  8CC8:ROL              2A                
  8CC9:STA              99 80 00 $0080,Y        
  8CCC:TYA              98                
  8CCD:CLC              18                
  8CCE:ADC              69 07 #$07           
  8CD0:TAY              A8                
  8CD1:TXA              8A                
  8CD2:AND              29 02 #$02           
  8CD4:STA              99 80 00 $0080,Y        
  8CD7:LDX              A6 50 $50            
  8CD9:LDY              A4 51 $51            
  8CDB:JSR              20 03 C8 $8803             ; -> $8803
  8CDE:LDX              A6 50 $50            
  8CE0:DEY              88                
  8CE1:JSR              20 9F C7 $879F             ; -> $879F
  8CE4:INC              E6 1F $1F            
  8CE6:LDA              A5 51 $51            
  8CE8:BNE              D0 03 ->$8CED        
  8CEA:JMP              4C EE CB $8BEE             ; -> $8BEE
  8CED:DEC              C6 51 $51            
  8CEF:JSR              20 55 CD $8D55             ; -> $8D55
  8CF2:LDA              A5 1F $1F            
  8CF4:STA              8D D0 07 $07D0          
  8CF7:JMP              4C 66 CD $8D66             ; -> $8D66
sub_8CFA = *  ; 1 refs
  8CFA:LDA              A9 02 #$02           
  8CFC:STA              85 1F $1F            
  8CFE:LDA              A5 61 $61            
  8D00:CLC              18                
  8D01:ADC              69 07 #$07           
  8D02:.byte            07                
  8D03:TAY              A8                
  8D04:LDA              B9 80 00 $0080,Y        
  8D05:.byte            80                
  8D06:BRK              00 4A                
  8D07:LSR              4A                
  8D08:BCC              90 35 ->$8D3F        
  8D09:AND              35 2A $2A,X          
  8D0A:ROL              2A                
  8D0B:LDX              A6 51 $51            
  8D0C:EOR              51 E0 ($E0),Y        
  8D0D:CPX              E0 03 #$03           
  8D0E:.byte            03                
  8D0F:BNE              D0 01 ->$8D12        
  8D11:RTS              60                
  8D12:TAX              AA                
  8D13:TYA              98                
  8D14:CLC              18                
  8D15:ADC              69 07 #$07           
  8D17:TAY              A8                
  8D18:LDA              B9 80 00 $0080,Y        
  8D1B:LSR              4A                
  8D1C:BCC              90 01 ->$8D1F        
  8D1E:RTS              60                
  8D1F:SEC              38                
  8D20:ROL              2A                
  8D21:STA              99 80 00 $0080,Y        
  8D24:TYA              98                
  8D25:SEC              38                
  8D26:SBC              E9 07 #$07           
  8D28:TAY              A8                
  8D29:TXA              8A                
  8D2A:AND              29 02 #$02           
  8D2C:STA              99 80 00 $0080,Y        
  8D2F:LDX              A6 50 $50            
  8D31:LDY              A4 51 $51            
  8D33:INY              C8                
  8D34:JSR              20 03 C8 $8803             ; -> $8803
  8D37:LDX              A6 50 $50            
  8D39:INY              C8                
  8D3A:JSR              20 9F C7 $879F             ; -> $879F
  8D3D:INC              E6 1F $1F            
  8D3F:LDA              A5 51 $51            
  8D41:CMP              C9 03 #$03           
  8D43:BNE              D0 03 ->$8D48        
  8D45:JMP              4C EE CB $8BEE             ; -> $8BEE
  8D48:INC              E6 51 $51            
  8D4A:JSR              20 55 CD $8D55             ; -> $8D55
  8D4D:LDA              A5 1F $1F            
  8D4F:STA              8D D0 07 $07D0          
  8D52:JMP              4C 66 CD $8D66             ; -> $8D66
sub_8D55 = *  ; 10 refs
  8D55:LDA              A9 00 #$00           
  8D57:LDY              A4 51 $51            
  8D59:CLC              18                
  8D5A:DEY              88                
  8D5B:BMI              30 04 ->$8D61        
  8D5D:ADC              69 07 #$07           
  8D5F:BCC              90 F9 ->$8D5A        
  8D61:ADC              65 50 $50            
  8D63:STA              85 61 $61            
  8D65:RTS              60                
sub_8D66 = *  ; 8 refs
  8D66:INC              E6 64 $64            
  8D67:.byte            64                
  8D68:LDA              A5 64 $64            
  8D6A:CMP              C9 0C #$0C           
  8D6C:BNE              D0 04 ->$8D72        
  8D6E:LDA              A9 00 #$00           
  8D70:STA              85 64 $64            
  8D72:RTS              60                
sub_8D73 = *  ; 2 refs
  8D73:LDA              A5 50 $50            
  8D75:ASL              0A                
  8D76:ASL              0A                
  8D77:ASL              0A                
  8D78:ASL              0A                
  8D79:ASL              0A                
  8D7A:CLC              18                
  8D7B:ADC              69 2C #$2C           
  8D7D:TAX              AA                
  8D7E:LDA              A5 51 $51            
  8D7F:EOR              51 0A ($0A),Y        
  8D80:ASL              0A                
  8D81:ASL              0A                
  8D82:ASL              0A                
  8D83:ASL              0A                
  8D84:ASL              0A                
  8D85:CLC              18                
  8D86:ADC              69 33 #$33           
  8D87:.byte            33                
  8D88:TAY              A8                
  8D89:LDA              A5 64 $64            
  8D8A:.byte            64                
  8D8B:JMP              4C 96 C6 $8696             ; -> $8696
sub_8D8E = *  ; 2 refs
  8D8E:LDA              A5 62 $62            
  8D90:BEQ              F0 17 ->$8DA9        
  8D92:LDA              A9 00 #$00           
  8D94:PHA              48                
  8D95:TAY              A8                
  8D96:LDX              B6 40 $40,Y          
  8D98:LDA              B9 48 00 $0048,Y        
  8D9B:TAY              A8                
  8D9C:LDA              A5 6C $6C            
  8D9E:JSR              20 96 C6 $8696             ; -> $8696
  8DA1:PLA              68                
  8DA2:CLC              18                
  8DA3:ADC              69 01 #$01           
  8DA5:CMP              C5 62 $62            
  8DA7:BNE              D0 EB ->$8D94        
  8DA9:RTS              60                
sub_8DAA = *  ; 6 refs
  8DAA:LDA              A9 00 #$00           
  8DAC:STA              85 62 $62            
  8DAE:PHA              48                
  8DAF:TAY              A8                
  8DB0:LDA              B9 80 00 $0080,Y        
  8DB3:LSR              4A                
  8DB4:BCS              B0 14 ->$8DCA        
  8DB6:TYA              98                
  8DB7:ASL              0A                
  8DB8:ASL              0A                
  8DB9:ASL              0A                
  8DBA:ASL              0A                
  8DBB:ASL              0A                
  8DBC:ADC              69 2C #$2C           
  8DBD:BIT              2C A4 62 $62A4          
  8DBE:LDY              A4 62 $62            
  8DC0:STA              99 40 00 $0040,Y        
  8DC3:LDA              A9 0E #$0E           
  8DC5:STA              99 48 00 $0048,Y        
  8DC8:INC              E6 62 $62            
  8DCA:PLA              68                
  8DCB:CLC              18                
  8DCC:ADC              69 01 #$01           
  8DCE:CMP              C9 06 #$06           
  8DD0:BNE              D0 DC ->$8DAE        
  8DD2:LDA              A9 00 #$00           
  8DD4:PHA              48                
  8DD5:TAY              A8                
  8DD6:LDA              B9 9C 00 $009C,Y        
  8DD9:LSR              4A                
  8DDA:BCS              B0 1A ->$8DF6        
  8DDB:.byte            1A                
  8DDC:LDA              A5 62 $62            
  8DDE:CMP              C9 08 #$08           
  8DE0:BEQ              F0 14 ->$8DF6        
  8DE2:TYA              98                
  8DE3:ASL              0A                
  8DE4:ASL              0A                
  8DE5:ASL              0A                
  8DE6:ASL              0A                
  8DE7:ASL              0A                
  8DE8:ADC              69 2C #$2C           
  8DEA:LDY              A4 62 $62            
  8DEC:STA              99 40 00 $0040,Y        
  8DEF:LDA              A9 B6 #$B6           
  8DF1:STA              99 48 00 $0048,Y        
  8DF4:INC              E6 62 $62            
  8DF6:PLA              68                
  8DF7:CLC              18                
  8DF8:ADC              69 01 #$01           
  8DFA:CMP              C9 06 #$06           
  8DFC:BNE              D0 D6 ->$8DD4        
  8DFE:LDA              A9 00 #$00           
  8DFF:BRK              00 48                
  8E00:PHA              48                
  8E01:TAY              A8                
  8E02:LDA              B9 80 00 $0080,Y        
  8E05:AND              29 02 #$02           
  8E07:BNE              D0 25 ->$8E2E        
  8E09:LDA              A5 62 $62            
  8E0B:CMP              C9 08 #$08           
  8E0D:BEQ              F0 1F ->$8E2E        
  8E0F:TYA              98                
  8E10:LDX              A2 00 #$00           
  8E12:SEC              38                
  8E13:SBC              E9 07 #$07           
  8E15:BMI              30 03 ->$8E1A        
  8E17:INX              E8                
  8E18:BNE              D0 F9 ->$8E13        
  8E1A:TXA              8A                
  8E1B:ASL              0A                
  8E1C:ASL              0A                
  8E1D:ASL              0A                
  8E1E:ASL              0A                
  8E1F:ASL              0A                
  8E20:ADC              69 33 #$33           
  8E22:LDY              A4 62 $62            
  8E23:.byte            62                
  8E24:STA              99 48 00 $0048,Y        
  8E27:LDA              A9 08 #$08           
  8E29:STA              99 40 00 $0040,Y        
  8E2C:INC              E6 62 $62            
  8E2E:PLA              68                
  8E2F:CLC              18                
  8E30:ADC              69 07 #$07           
  8E32:CMP              C9 1C #$1C           
  8E33:.byte            1C                
  8E34:BNE              D0 CA ->$8E00        
  8E36:LDA              A9 00 #$00           
  8E37:BRK              00 48                
  8E38:PHA              48                
  8E39:TAY              A8                
  8E3A:LDA              B9 86 00 $0086,Y        
  8E3D:AND              29 02 #$02           
  8E3F:BNE              D0 25 ->$8E66        
  8E41:LDA              A5 62 $62            
  8E43:CMP              C9 08 #$08           
  8E45:BEQ              F0 1F ->$8E66        
  8E47:TYA              98                
  8E48:LDX              A2 00 #$00           
  8E4A:SEC              38                
  8E4B:SBC              E9 07 #$07           
  8E4D:BMI              30 03 ->$8E52        
  8E4F:INX              E8                
  8E50:BNE              D0 F9 ->$8E4B        
  8E52:TXA              8A                
  8E53:ASL              0A                
  8E54:ASL              0A                
  8E55:ASL              0A                
  8E56:ASL              0A                
  8E57:ASL              0A                
  8E58:ADC              69 33 #$33           
  8E5A:LDY              A4 62 $62            
  8E5C:STA              99 48 00 $0048,Y        
  8E5F:LDA              A9 F0 #$F0           
  8E61:STA              99 40 00 $0040,Y        
  8E64:INC              E6 62 $62            
  8E66:PLA              68                
  8E67:CLC              18                
  8E68:ADC              69 07 #$07           
  8E6A:CMP              C9 1C #$1C           
  8E6C:BNE              D0 CA ->$8E38        
  8E6E:RTS              60                
sub_8E6F = *  ; 4 refs
  8E6F:TYA              98                
  8E70:ORA              09 40 #$40           
  8E72:STA              85 FB $FB            
  8E74:LDA              A9 00 #$00           
  8E76:STA              85 FA $FA            
  8E78:LSR              46 FB $FB            
  8E7A:ROR              66 FA $FA            
  8E7C:TXA              8A                
  8E7D:ASL              0A                
  8E7E:ASL              0A                
  8E7F:ORA              05 FA $FA            
  8E81:CLC              18                
  8E82:ADC              69 83 #$83           
  8E84:STA              85 FA $FA            
  8E86:BCC              90 02 ->$8E8A        
  8E88:INC              E6 FB $FB            
  8E8A:RTS              60                
; --- data $8E8B (22 bytes) ---
;   $8E8B: 20 44 C9 20 6F C9 A9 01 85 37 A5 02 29 FC 85 02
;   $8E9B: A9 00 85 5A A9 03
  8EA1:STA              85 5B $5B            
  8EA3:LDA              A9 6D #$6D           
  8EA5:LDY              A0 DF #$DF           
  8EA7:JSR              20 33 CA $8A33             ; -> $8A33
  8EAA:LDA              A9 D6 #$D6           
  8EAC:LDY              A0 DF #$DF           
  8EAE:JSR              20 9C C1 $819C             ; -> $819C
  8EB1:LDA              A9 04 #$04           
  8EB3:STA              85 68 $68            
  8EB5:LDA              A9 00 #$00           
  8EB7:STA              85 0E $0E            
  8EB9:LDA              A9 3F #$3F           
  8EBB:STA              85 67 $67            
  8EBD:LDA              A9 40 #$40           
  8EBF:STA              85 66 $66            
  8EC1:JSR              20 02 C1 $8102             ; -> $8102
  8EC4:LDA              A9 21 #$21           
  8EC6:LDY              A0 96 #$96           
  8EC8:JSR              20 43 C8 $8843             ; -> $8843
  8ECB:JSR              20 1F CA $8A1F             ; -> $8A1F
  8ECE:JSR              20 53 C9 $8953             ; -> $8953
  8ED1:INC              E6 05 $05            
  8ED3:JMP              4C CC C1 $81CC             ; -> $81CC
; --- data $8ED6 (74 bytes) ---
;   $8ED6: A5 0D 29 10 F0 25 20 57 C2 A4 0E D0 07 A9 32 85
;   $8EE6: 5E 4C C5 CA 88 D0 07 A9 28 85 5E 4C C5 CA 88 D0
;   $8EF6: 05 A9 0C 85 05 60 A9 00 85 05 60 20 D3 C0 20 1D
;   $8F06: C1 4C 02 C1 20 44 C9 20 6F C9 A9 86 A0 DD 20 33
;   $8F16: CA 20 F5 C6 A5 65 0A AA BD 3E
  8F20:.byte            D2                
  8F21:LDY              BC 3F D2 $923F,X        
  8F23:.byte            D2                
  8F24:JSR              20 9C C1 $819C             ; -> $819C
  8F27:JSR              20 D9 C6 $86D9             ; -> $86D9
  8F2A:JSR              20 09 C7 $8709             ; -> $8709
  8F2D:JSR              20 AA CD $8DAA             ; -> $8DAA
  8F30:LDA              A9 0C #$0C           
  8F32:STA              85 6C $6C            
  8F34:LDY              A0 09 #$09           
  8F36:LDA              B1 26 ($26),Y        
  8F38:AND              29 0F #$0F           
  8F3A:STA              85 51 $51            
  8F3C:LDA              B1 26 ($26),Y        
  8F3E:LSR              4A                
  8F3F:LSR              4A                
  8F40:LSR              4A                
  8F41:LSR              4A                
  8F42:STA              85 50 $50            
  8F44:JSR              20 55 CD $8D55             ; -> $8D55
  8F47:INC              E6 05 $05            
  8F49:JSR              20 52 CF $8F52             ; -> $8F52
  8F4C:JSR              20 53 C9 $8953             ; -> $8953
  8F4F:JMP              4C CC C1 $81CC             ; -> $81CC
sub_8F52 = *  ; 1 refs
  8F52:JSR              20 81 C9 $8981             ; -> $8981
  8F55:LDA              A5 12 $12            
  8F57:STA              85 13 $13            
  8F59:JSR              20 6A CF $8F6A             ; -> $8F6A
  8F5C:JSR              20 73 CD $8D73             ; -> $8D73
  8F5F:JSR              20 8E CD $8D8E             ; -> $8D8E
  8F62:LDA              A5 12 $12            
  8F64:CLC              18                
  8F65:ADC              69 44 #$44           
  8F67:STA              85 12 $12            
  8F69:RTS              60                
sub_8F6A = *  ; 1 refs
  8F6A:LDA              A5 0D $0D            
  8F6C:LSR              4A                
  8F6D:BCS              B0 16 ->$8F85        
  8F6F:LSR              4A                
  8F70:BCS              B0 2C ->$8F9E        
  8F72:LSR              4A                
  8F73:BCS              B0 36 ->$8FAB        
  8F75:LSR              4A                
  8F76:BCS              B0 4C ->$8FC4        
  8F78:LSR              4A                
  8F79:BCS              B0 56 ->$8FD1        
  8F7B:LSR              4A                
  8F7C:BCS              B0 5D ->$8FDB        
  8F7E:LSR              4A                
  8F7F:BCS              B0 5B ->$8FDC        
  8F81:LSR              4A                
  8F82:BCS              B0 7D ->$9001        
  8F84:RTS              60                
  8F85:LDA              A5 50 $50            
  8F87:CMP              C9 06 #$06           
  8F89:BEQ              F0 12 ->$8F9D        
  8F8B:CMP              C9 05 #$05           
  8F8D:BNE              D0 06 ->$8F95        
  8F8F:LDA              A5 51 $51            
  8F91:CMP              C9 04 #$04           
  8F93:BEQ              F0 08 ->$8F9D        
  8F95:INC              E6 50 $50            
  8F97:JSR              20 55 CD $8D55             ; -> $8D55
  8F9A:JMP              4C 66 CD $8D66             ; -> $8D66
  8F9D:RTS              60                
  8F9E:LDA              A5 50 $50            
  8FA0:BEQ              F0 08 ->$8FAA        
  8FA2:DEC              C6 50 $50            
  8FA4:JSR              20 55 CD $8D55             ; -> $8D55
  8FA7:JMP              4C 66 CD $8D66             ; -> $8D66
  8FAA:RTS              60                
  8FAB:LDA              A5 51 $51            
  8FAD:CMP              C9 04 #$04           
  8FAF:BEQ              F0 12 ->$8FC3        
  8FB1:CMP              C9 03 #$03           
  8FB3:BNE              D0 06 ->$8FBB        
  8FB5:LDA              A5 50 $50            
  8FB7:CMP              C9 06 #$06           
  8FB9:BEQ              F0 08 ->$8FC3        
  8FBB:INC              E6 51 $51            
  8FBD:JSR              20 55 CD $8D55             ; -> $8D55
  8FC0:JMP              4C 66 CD $8D66             ; -> $8D66
  8FC3:RTS              60                
  8FC4:LDA              A5 51 $51            
  8FC6:BEQ              F0 08 ->$8FD0        
  8FC8:DEC              C6 51 $51            
  8FCA:JSR              20 55 CD $8D55             ; -> $8D55
  8FCD:JMP              4C 66 CD $8D66             ; -> $8D66
  8FCE:ROR              66 CD $CD            
  8FD0:RTS              60                
  8FD1:JSR              20 25 D0 $9025             ; -> $9025
  8FD4:LDA              A9 0A #$0A           
  8FD6:STA              85 05 $05            
  8FD8:JMP              4C 57 C2 $8257             ; -> $8257
  8FDB:RTS              60                
  8FDC:LDA              A5 51 $51            
  8FDE:CMP              C9 04 #$04           
  8FE0:BNE              D0 01 ->$8FE3        
  8FE2:RTS              60                
  8FE3:LDY              A4 61 $61            
  8FE5:LDA              B9 80 00 $0080,Y        
  8FE8:EOR              49 02 #$02           
  8FEA:STA              99 80 00 $0080,Y        
  8FED:LDX              A6 50 $50            
  8FEF:LDY              A4 51 $51            
  8FF1:AND              29 02 #$02           
  8FF3:BEQ              F0 06 ->$8FFB        
  8FF5:JSR              20 D1 C7 $87D1             ; -> $87D1
  8FF8:JMP              4C AA CD $8DAA             ; -> $8DAA
  8FFB:JSR              20 23 C8 $8823             ; -> $8823
  8FFE:JMP              4C AA CD $8DAA             ; -> $8DAA
  9000:CMP              CD A5 50 $50A5          
  9001:LDA              A5 50 $50            
  9002:BVC              50 C9 ->$8FCD        
  9003:CMP              C9 06 #$06           
  9004:ASL              06 D0 $D0            
  9005:BNE              D0 01 ->$9008        
  9006:ORA              01 60 ($60,X)        
  9007:RTS              60                
  9008:LDY              A4 61 $61            
  9009:ADC              61 B9 ($B9,X)        
  900A:LDA              B9 80 00 $0080,Y        
  900B:.byte            80                
  900C:BRK              00 49                
  900D:EOR              49 01 #$01           
  900E:ORA              01 99 ($99,X)        
  900F:STA              99 80 00 $0080,Y        
  9010:.byte            80                
  9011:BRK              00 A6                
  9012:LDX              A6 50 $50            
  9014:LDY              A4 51 $51            
  9015:EOR              51 4A ($4A),Y        
  9016:LSR              4A                
  9017:BCC              90 06 ->$901F        
  9018:ASL              06 20 $20            
  9019:JSR              20 9F C7 $879F             ; -> $879F
  901A:.byte            9F                
  901B:.byte            C7                
  901C:JMP              4C AA CD $8DAA             ; -> $8DAA
  901F:JSR              20 03 C8 $8803             ; -> $8803
  9022:JMP              4C AA CD $8DAA             ; -> $8DAA
  9023:TAX              AA                
  9024:CMP              CD A2 00 $00A2          
sub_9025 = *  ; 1 refs
  9025:LDX              A2 00 #$00           
  9027:LDY              A0 00 #$00           
  9029:LDA              B5 80 $80,X          
  902B:STA              85 29 $29            
  902D:LDA              B5 81 $81,X          
  902F:ASL              0A                
  9030:ASL              0A                
  9031:ORA              05 29 $29            
  9033:STA              85 29 $29            
  9035:LDA              B5 82 $82,X          
  9037:ASL              0A                
  9038:ASL              0A                
  9039:ASL              0A                
  903A:ASL              0A                
  903B:ORA              05 29 $29            
  903D:STA              85 29 $29            
  903F:LDA              B5 83 $83,X          
  9040:.byte            83                
  9041:ROR              6A                
  9042:ROR              6A                
  9043:ROR              6A                
  9044:AND              29 C0 #$C0           
  9046:ORA              05 29 $29            
  9048:STA              91 26 ($26),Y        
  904A:INY              C8                
  904B:INX              E8                
  904C:INX              E8                
  904D:INX              E8                
  904E:INX              E8                
  904F:CPX              E0 24 #$24           
  9050:BIT              24 D0 $D0            
  9051:BNE              D0 D6 ->$9029        
  9052:DEC              D6 A5 $A5,X          
  9053:LDA              A5 50 $50            
  9054:BVC              50 0A ->$9060        
  9055:ASL              0A                
  9056:ASL              0A                
  9057:ASL              0A                
  9058:ASL              0A                
  9059:ORA              05 51 $51            
  905B:STA              91 26 ($26),Y        
  905D:RTS              60                
; --- data $905E (1 bytes) ---
;   $905E: A5
  905F:PHP              08                
  9060:AND              29 03 #$03           
  9062:BNE              D0 F9 ->$905D        
  9063:SBC              F9 A5 52 $52A5,Y        
  9064:LDA              A5 52 $52            
  9066:SEC              38                
  9067:SBC              E9 DC #$DC           
  9068:.byte            DC                
  9069:LDA              A5 53 $53            
  906B:SBC              E9 41 #$41           
  906D:LDA              A5 54 $54            
  906F:SBC              E9 0F #$0F           
  9071:BCS              B0 5F ->$90D2        
  9073:LDA              A5 52 $52            
  9075:CLC              18                
  9076:ADC              69 64 #$64           
  9078:STA              85 52 $52            
  907A:BCC              90 06 ->$9082        
  907C:INC              E6 53 $53            
  907E:BNE              D0 02 ->$9082        
  9080:INC              E6 54 $54            
  9082:LDA              A9 04 #$04           
  9084:STA              8D D0 07 $07D0          
  9087:JSR              20 65 C8 $8865             ; -> $8865
  9088:ADC              65 C8 $C8            
  908A:LDA              A5 56 $56            
  908C:SEC              38                
  908D:SBC              E5 52 $52            
  908F:LDA              A5 57 $57            
  9091:SBC              E5 53 $53            
  9093:LDA              A5 58 $58            
  9095:SBC              E5 54 $54            
  9097:BCS              B0 0F ->$90A8        
  9099:LDA              A5 52 $52            
  909B:STA              85 56 $56            
  909D:LDA              A5 53 $53            
  909F:STA              85 57 $57            
  90A1:LDA              A5 54 $54            
  90A3:STA              85 58 $58            
  90A5:JSR              20 7A C8 $887A             ; -> $887A
  90A7:INY              C8                
  90A8:LDA              A5 52 $52            
  90AA:CMP              C9 50 #$50           
  90AC:BNE              D0 1B ->$90C9        
  90AE:LDA              A5 53 $53            
  90B0:CMP              C9 C3 #$C3           
  90B2:BNE              D0 15 ->$90C9        
  90B4:LDA              A5 54 $54            
  90B6:BNE              D0 11 ->$90C9        
  90B8:INC              E6 60 $60            
  90BA:JSR              20 52 C8 $8852             ; -> $8852
  90BD:LDA              A9 0A #$0A           
  90BE:ASL              0A                
  90BF:LDX              A2 0F #$0F           
  90C1:JSR              20 0C D1 $910C             ; -> $910C
  90C3:CMP              D1 A9 ($A9),Y        
  90C4:LDA              A9 07 #$07           
  90C5:.byte            07                
  90C6:STA              8D D0 07 $07D0          
  90C8:.byte            07                
  90C9:DEC              C6 5F $5F            
sub_90CA = *  ; 1 refs
  90CA:.byte            5F                
  90CB:JSR              20 8F C8 $888F             ; -> $888F
  90CC:.byte            8F                
  90CD:INY              C8                
  90CE:LDA              A5 5F $5F            
  90D0:BNE              D0 8B ->$905D        
  90D2:JSR              20 4A C9 $894A             ; -> $894A
  90D5:LDA              A9 05 #$05           
  90D7:LDX              A2 10 #$10           
  90D9:LDY              A4 37 $37            
  90DB:BEQ              F0 02 ->$90DF        
  90DC:.byte            02                
  90DD:LDX              A2 0A #$0A           
  90DF:JMP              4C 0C D1 $910C             ; -> $910C
; --- data $90E2 (1 bytes) ---
;   $90E2: A5
  90E3:ORA              0D 29 10 $1029          
  90E6:BEQ              F0 0A ->$90F2        
  90E8:LDA              A5 03 $03            
  90EA:ORA              09 10 #$10           
  90EC:STA              85 03 $03            
  90EE:LDA              A9 04 #$04           
  90F0:STA              85 05 $05            
  90F2:RTS              60                
; --- data $90F3 (6 bytes) ---
;   $90F3: A5 15 D0 14 A5 2C
  90F9:STA              85 05 $05            
  90FA:ORA              05 C9 $C9            
  90FB:CMP              C9 06 #$06           
  90FC:ASL              06 F0 $F0            
  90FD:BEQ              F0 09 ->$9108        
  90FE:ORA              09 C9 #$C9           
  90FF:CMP              C9 03 #$03           
  9100:.byte            03                
  9101:BEQ              F0 05 ->$9108        
  9103:CMP              C9 0A #$0A           
  9105:BEQ              F0 01 ->$9108        
  9107:RTS              60                
  9108:JMP              4C 57 C2 $8257             ; -> $8257
; --- data $910B (1 bytes) ---
;   $910B: 60
sub_910C = *  ; 4 refs
  910C:STA              85 15 $15            
  910E:STX              86 2C $2C            
  9110:LDA              A9 11 #$11           
  9112:STA              85 05 $05            
  9114:RTS              60                
; --- data $9115 (11 bytes) ---
;   $9115: A5 77 C5 0C D0 05 E6 78 F0 01 60
  9120:LDY              A0 00 #$00           
  9122:STA              91 75 ($75),Y        
  9124:INC              E6 75 $75            
  9126:BNE              D0 02 ->$912A        
  9128:INC              E6 76 $76            
  9129:ROR              76 A5 $A5,X          
  912A:LDA              A5 78 $78            
  912B:SEI              78                
  912C:STA              91 75 ($75),Y        
  912E:INC              E6 75 $75            
  9130:BNE              D0 02 ->$9134        
  9132:INC              E6 76 $76            
  9134:LDA              A5 0C $0C            
  9136:STA              85 77 $77            
  9138:INY              C8                
  9139:STY              84 78 $78            
  913B:RTS              60                
; --- data $913C (21 bytes) ---
;   $913C: A5 0D D0 0D C6 78 F0 11 85 0D A5 77 85 0C 4C 5A
;   $914C: CB 20 57 C2 A9
  9151:BRK              00 85                
; --- data $9153 (34 bytes) ---
;   $9153: 05 60 A0 00 B1 75 C9 FF F0 F0 85 77 85 0C 85 0D
;   $9163: E6 75 D0 02 E6 76 B1 75 85 78 E6 75 D0 02 E6 76
;   $9173: 4C 5A
  9175:.byte            CB                
  9176:JSR              20 44 C9 $8944             ; -> $8944
  9178:CMP              C9 20 #$20           
  9179:JSR              20 6F C9 $896F             ; -> $896F
  917A:.byte            6F                
  917B:CMP              C9 A5 #$A5           
  917C:LDA              A5 02 $02            
  917D:.byte            02                
  917E:AND              29 FC #$FC           
  9180:STA              85 02 $02            
sub_9182 = *  ; 1 refs
  9182:LDA              A9 00 #$00           
  9184:STA              85 00 $00            
  9186:STA              85 01 $01            
  9188:LDA              A9 14 #$14           
  918A:STA              85 15 $15            
  918C:LDA              A9 F6 #$F6           
  918E:LDY              A0 DF #$DF           
  9190:JSR              20 33 CA $8A33             ; -> $8A33
  9193:LDA              A9 D6 #$D6           
  9195:LDY              A0 DF #$DF           
  9197:JSR              20 9C C1 $819C             ; -> $819C
  919A:INC              E6 05 $05            
sub_919C = *  ; 1 refs
  919C:JSR              20 53 C9 $8953             ; -> $8953
  919F:JMP              4C CC C1 $81CC             ; -> $81CC
; --- data $91A2 (11 bytes) ---
;   $91A2: A5 15 D0 07 A9 00 85 05 4C 57 C2
  91AD:RTS              60                
; --- data $91AE (34 bytes) ---
;   $91AE: 20 44 C9 20 6F C9 A9 00 85 00 85 01 85 0E A5 02
;   $91BE: 29 FC 85 02 A9 28 85 15 A9 0A A0 E0 20 33 CA A9
;   $91CE: 17 A0
  91D0:CPX              E0 20 #$20           
  91D2:.byte            9C                
  91D3:CMP              C1 E6 ($E6,X)        
  91D5:ORA              05 20 $20            
  91D7:.byte            53                
  91D8:CMP              C9 A9 #$A9           
  91DA:ORA              09 8D #$8D           
  91DC:BNE              D0 07 ->$91E5        
  91DE:JMP              4C CC C1 $81CC             ; -> $81CC
  91E0:CMP              C1 A5 ($A5,X)        
  91E2:ORA              15 D0 $D0,X          
  91E4:ORA              0D A9 00 $00A9          
  91E5:LDA              A9 00 #$00           
  91E7:LDY              A4 37 $37            
  91E9:BEQ              F0 02 ->$91ED        
  91EB:LDA              A9 0A #$0A           
  91ED:STA              85 05 $05            
  91EF:JMP              4C 57 C2 $8257             ; -> $8257
; --- data $91F2 (1 bytes) ---
;   $91F2: 60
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
  9200:PHP              08                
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
  9223:.byte            14                
  9224:RTI              40                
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
  9234:.byte            57                
  9235:LDA              A5 00 $00            
  9237:PLP              28                
  9238:BRK              00 0A                
; --- data $923A (4 bytes) ---
;   $923A: 80 55 05 00
  923E:.byte            52                
  923F:.byte            D2                
  9240:.byte            72                
  9241:.byte            D2                
  9242:.byte            92                
  9243:.byte            D2                
  9244:.byte            B2                
  9245:.byte            D2                
  9246:.byte            D2                
  9247:.byte            D2                
  9248:.byte            F2                
  9249:.byte            D2                
  924A:.byte            12                
  924B:.byte            D3                
  924C:.byte            32                
  924D:.byte            D3                
  924E:.byte            52                
  924F:.byte            D3                
  9250:.byte            72                
  9251:.byte            D3                
  9252:.byte            0F                
  9253:.byte            17                
  9254:.byte            27                
  9255:BMI              30 0F ->$9266        
  9257:ORA              11 02 ($02),Y        
  9259:BPL              10 0F ->$926A        
  925B:BMI              30 24 ->$9281        
  925D:ROL              2A                
  925E:.byte            0F                
  925F:.byte            0F                
  9260:.byte            0F                
  9261:.byte            0F                
  9262:.byte            0F                
  9263:.byte            0F                
  9264:JSR              20 31 0F $0F31             ; -> $0F31
  9266:.byte            0F                
  9267:.byte            0F                
  9268:.byte            0F                
  9269:.byte            0F                
  926A:.byte            0F                
  926B:.byte            0F                
  926C:.byte            0F                
  926D:.byte            0F                
  926E:.byte            0F                
  926F:.byte            0F                
  9270:.byte            0F                
  9271:.byte            0F                
  9272:.byte            0F                
  9273:ORA              11 21 ($21),Y        
  9275:BMI              30 0F ->$9286        
  9277:ORA              15 05 $05,X          
  9279:BPL              10 0F ->$928A        
  927B:BMI              30 24 ->$92A1        
  927D:ROL              2A                
  927E:.byte            0F                
  927F:.byte            0F                
  9280:.byte            0F                
  9281:.byte            0F                
  9282:.byte            0F                
  9283:.byte            0F                
  9284:JSR              20 31 0F $0F31             ; -> $0F31
  9286:.byte            0F                
  9287:.byte            0F                
  9288:.byte            0F                
  9289:.byte            0F                
  928A:.byte            0F                
  928B:.byte            0F                
  928C:.byte            0F                
  928D:.byte            0F                
  928E:.byte            0F                
  928F:.byte            0F                
  9290:.byte            0F                
  9291:.byte            0F                
  9292:.byte            0F                
  9293:CLC              18                
  9294:PLP              28                
  9295:BMI              30 0F ->$92A6        
  9297:.byte            1C                
  9298:.byte            0C                
  9299:BPL              10 0F ->$92AA        
  929B:BMI              30 24 ->$92C1        
  929D:ROL              2A                
  929E:.byte            0F                
  929F:.byte            0F                
  92A0:.byte            0F                
  92A1:.byte            0F                
  92A2:.byte            0F                
  92A3:.byte            0F                
  92A4:JSR              20 31 0F $0F31             ; -> $0F31
  92A6:.byte            0F                
  92A7:.byte            0F                
  92A8:.byte            0F                
  92A9:.byte            0F                
  92AA:.byte            0F                
  92AB:.byte            0F                
  92AC:.byte            0F                
  92AD:.byte            0F                
  92AE:.byte            0F                
  92AF:.byte            0F                
  92B0:.byte            0F                
  92B1:.byte            0F                
  92B2:.byte            0F                
  92B3:ORA              19 29 30 $3029,Y        
  92B6:.byte            0F                
  92B7:.byte            14                
  92B8:.byte            04                
  92B9:BPL              10 0F ->$92CA        
  92BB:BMI              30 24 ->$92E1        
  92BD:ROL              2A                
  92BE:.byte            0F                
  92BF:.byte            0F                
  92C0:.byte            0F                
  92C1:.byte            0F                
  92C2:.byte            0F                
  92C3:.byte            0F                
  92C4:JSR              20 31 0F $0F31             ; -> $0F31
  92C7:.byte            0F                
  92C8:.byte            0F                
  92C9:.byte            0F                
  92CA:.byte            0F                
  92CB:.byte            0F                
  92CC:.byte            0F                
  92CD:.byte            0F                
  92CE:.byte            0F                
  92CF:.byte            0F                
  92D0:.byte            0F                
  92D1:.byte            0F                
  92D2:.byte            0F                
  92D3:BRK              00 10                
; --- data $92D5 (12 bytes) ---
;   $92D5: 30 0F 26 16 10 0F 30 24 2A 0F 0F 0F
  92E1:.byte            0F                
  92E2:.byte            0F                
  92E3:.byte            0F                
  92E4:JSR              20 31 0F $0F31             ; -> $0F31
  92E7:.byte            0F                
  92E8:.byte            0F                
  92E9:.byte            0F                
  92EA:.byte            0F                
  92EB:.byte            0F                
  92EC:.byte            0F                
  92ED:.byte            0F                
  92EE:.byte            0F                
  92EF:.byte            0F                
  92F0:.byte            0F                
  92F1:.byte            0F                
  92F2:.byte            0F                
  92F3:.byte            13                
  92F4:.byte            23                
  92F5:BMI              30 0F ->$9306        
  92F7:ORA              19 09 10 $1009,Y        
  92FA:.byte            0F                
  92FB:BMI              30 24 ->$9321        
  92FD:ROL              2A                
  92FE:.byte            0F                
  92FF:.byte            0F                
  9300:.byte            0F                
  9301:.byte            0F                
  9302:.byte            0F                
  9303:.byte            0F                
  9304:JSR              20 31 0F $0F31             ; -> $0F31
  9306:.byte            0F                
  9307:.byte            0F                
  9308:.byte            0F                
  9309:.byte            0F                
  930A:.byte            0F                
  930B:.byte            0F                
  930C:.byte            0F                
  930D:.byte            0F                
  930E:.byte            0F                
  930F:.byte            0F                
  9310:.byte            0F                
  9311:.byte            0F                
  9312:.byte            0F                
  9313:.byte            14                
  9314:BIT              24 30 $30            
  9316:.byte            0F                
  9317:JSR              20 00 10 $1000             ; -> $1000
  931A:.byte            0F                
  931B:BMI              30 24 ->$9341        
  931D:ROL              2A                
  931E:.byte            0F                
  931F:.byte            0F                
  9320:.byte            0F                
  9321:.byte            0F                
  9322:.byte            0F                
  9323:.byte            0F                
  9324:JSR              20 31 0F $0F31             ; -> $0F31
  9327:.byte            0F                
  9328:.byte            0F                
  9329:.byte            0F                
  932A:.byte            0F                
  932B:.byte            0F                
  932C:.byte            0F                
  932D:.byte            0F                
  932E:.byte            0F                
  932F:.byte            0F                
  9330:.byte            0F                
  9331:.byte            0F                
  9332:.byte            0F                
  9333:.byte            12                
  9334:.byte            22                
  9335:BMI              30 0F ->$9346        
  9337:.byte            27                
  9338:.byte            17                
  9339:BPL              10 0F ->$934A        
  933B:BMI              30 24 ->$9361        
  933D:ROL              2A                
  933E:.byte            0F                
  933F:.byte            0F                
  9340:.byte            0F                
  9341:.byte            0F                
  9342:.byte            0F                
  9343:.byte            0F                
  9344:JSR              20 31 0F $0F31             ; -> $0F31
  9346:.byte            0F                
  9347:.byte            0F                
  9348:.byte            0F                
  9349:.byte            0F                
  934A:.byte            0F                
  934B:.byte            0F                
  934C:.byte            0F                
  934D:.byte            0F                
  934E:.byte            0F                
  934F:.byte            0F                
  9350:.byte            0F                
  9351:.byte            0F                
  9352:.byte            0F                
  9353:ORA              15 25 $25,X          
  9355:BMI              30 0F ->$9366        
  9357:.byte            22                
  9358:.byte            12                
  9359:BPL              10 0F ->$936A        
  935B:BMI              30 24 ->$9381        
  935D:ROL              2A                
  935E:.byte            0F                
  935F:.byte            0F                
sub_9360 = *  ; 1 refs
  9360:.byte            0F                
sub_9361 = *  ; 1 refs
  9361:.byte            0F                
  9362:.byte            0F                
  9363:.byte            0F                
  9364:JSR              20 31 0F $0F31             ; -> $0F31
  9366:.byte            0F                
  9367:.byte            0F                
  9368:.byte            0F                
  9369:.byte            0F                
  936A:.byte            0F                
  936B:.byte            0F                
  936C:.byte            0F                
  936D:.byte            0F                
  936E:.byte            0F                
  936F:.byte            0F                
  9370:.byte            0F                
  9371:.byte            0F                
  9372:.byte            0F                
  9373:.byte            1C                
  9374:BIT              2C 30 0F $0F30          
  9377:.byte            13                
  9378:.byte            03                
  9379:BPL              10 0F ->$938A        
  937B:BMI              30 24 ->$93A1        
  937D:ROL              2A                
sub_937E = *  ; 1 refs
  937E:.byte            0F                
  937F:.byte            0F                
  9380:.byte            0F                
  9381:.byte            0F                
  9382:.byte            0F                
  9383:.byte            0F                
  9384:JSR              20 31 0F $0F31             ; -> $0F31
  9387:.byte            0F                
  9388:.byte            0F                
  9389:.byte            0F                
  938A:.byte            0F                
  938B:.byte            0F                
  938C:.byte            0F                
  938D:.byte            0F                
  938E:.byte            0F                
  938F:.byte            0F                
  9390:.byte            0F                
  9391:.byte            0F                
  9392:.byte            0F                
  9393:ROL              26 16 $16            
  9395:ASL              06 0F $0F            
  9397:ASL              06 26 $26            
  9399:ASL              16 0F $0F,X          
  939B:ASL              06 26 $26            
  939D:ASL              16 0F $0F,X          
  939F:.byte            0F                
  93A0:.byte            0F                
  93A1:.byte            0F                
  93A2:.byte            0F                
  93A3:ROL              36 06 $06,X          
  93A5:ASL              16 0F $0F,X          
  93A7:.byte            0F                
  93A8:.byte            0F                
  93A9:.byte            0F                
  93AA:.byte            0F                
  93AB:.byte            0F                
  93AC:.byte            0F                
  93AD:.byte            0F                
  93AE:.byte            0F                
  93AF:.byte            0F                
  93B0:.byte            0F                
  93B1:.byte            0F                
  93B2:.byte            57                
  93B3:SBC              E5 55 $55            
  93B5:PLA              68                
  93B6:EOR              55 56 $56,X          
  93B8:STA              85 55 $55            
  93BA:ORA              05 00 $00            
  93BC:.byte            77                
  93BD:.byte            A7                
  93BE:DEY              88                
  93BF:SEI              78                
  93C0:.byte            77                
  93C1:TXA              8A                
  93C2:PHP              08                
  93C3:EOR              55 05 $05,X          
  93C5:BRK              00 57                
; --- data $93C7 (133 bytes) ---
;   $93C7: A7 24 7A 1E 2A 96 54 05 53 57 A5 57 AA AC 5A A8
;   $93D7: 55 04 33 57 A5 57 AA 17 AA AC 51 04 23 FF 81 9A
;   $93E7: A9 95 5A 95 55 05 53 77 A7 AE 8A 88 AA AA 55 05
;   $93F7: 53 57 A5 E5 7B 28 D8 B6 55 05 13 57 C5 51 7A 63
;   $9407: 5A 95 55 05 03 57 A9 37 AA 97 2A 89 55 05 03 77
;   $9417: E7 99 A8 D9 3E 23 55 01 00 57 A7 B5 38 73 DA 89
;   $9427: 45 05 53 75 E7 98 69 33 8E 99 55 05 53 5F A5 56
;   $9437: FA 97 4A A3 51 05 00 D7 E5 C9 A9 87 32 A3 55 05
;   $9447: 53 57 85 1E 79
  944C:.byte            4F                
  944D:.byte            1A                
  944E:LDX              B6 55 $55,Y          
  9450:ORA              05 53 $53            
  9452:CMP              D5 A9 $A9,X          
  9454:.byte            3A                
  9455:.byte            5A                
  9456:.byte            9F                
  9457:TSX              BA                
  9458:ROL              36 51 $51,X          
  945A:ORA              05 23 $23            
  945C:EOR              5D CD CB $8BCD,X        
  945F:.byte            6B                
  9460:.byte            37                
  9461:LSR              4A                
  9462:ORA              11 55 ($55),Y        
  9464:ORA              05 41 $41            
  9466:LSR              56 A3 $A3,X          
  9468:.byte            97                
  9469:TAX              AA                
  946A:.byte            9F                
  946B:LDX              A2 17 #$17           
  946D:EOR              41 05 ($05,X)        
  946F:.byte            42                
  9470:INC              F6 EC $EC,X          
  9472:AND              31 FA ($FA),Y        
  9474:DEC              D6 80 $80,X          
  9476:.byte            97                
  9477:EOR              55 01 $01,X          
  9479:AND              21 3F ($3F,X)        
  947B:.byte            AF                
  947C:TAX              AA                
  947D:TAX              AA                
  947E:STA              85 5A $5A            
  9480:STA              85 55 $55            
  9482:ORA              05 00 $00            
  9484:.byte            77                
  9485:STA              8D C8 FA $BAC8          
  9488:.byte            27                
  9489:ROL              2A                
  948A:TAY              A8                
  948B:EOR              55 05 $05,X          
  948D:.byte            03                
  948E:.byte            5F                
  948F:.byte            27                
  9490:.byte            DF                
  9491:LDA              A9 A2 #$A2           
  9493:.byte            5A                
  9494:STA              85 55 $55            
  9496:ORA              05 10 $10            
  9498:.byte            FF                
  9499:.byte            AB                
  949A:.byte            22                
  949B:ROR              6A                
  949C:.byte            37                
  949D:TAX              AA                
  949E:TAX              AA                
  949F:EOR              55 05 $05,X          
  94A1:.byte            03                
  94A2:.byte            F7                
  94A3:LDA              A5 CE $CE            
  94A5:.byte            7A                
  94A6:.byte            A7                
  94A7:TXA              8A                
  94A8:AND              31 55 ($55),Y        
  94AA:ORA              01 20 ($20,X)        
  94AC:.byte            7F                
  94AD:CMP              CD CB E9 $A9CB          
  94B0:AND              3D 6A 8A $8A6A,X        
  94B3:.byte            54                
  94B4:ORA              01 00 ($00,X)        
  94B6:.byte            4F                
  94B7:.byte            AF                
  94B8:.byte            7C                
  94B9:.byte            6B                
  94BA:.byte            3A                
  94BB:.byte            7A                
  94BC:.byte            A3                
  94BD:EOR              55 05 $05,X          
  94BF:BVC              50 77 ->$9538        
  94C1:.byte            A7                
  94C2:ADC              75 6B $6B,X          
  94C4:.byte            32                
  94C5:LDX              B6 81 $81,Y          
  94C7:.byte            54                
  94C8:ORA              05 40 $40            
  94CA:.byte            77                
  94CB:LDA              A1 8C ($8C,X)        
  94CD:CLV              B8                
  94CE:.byte            67                
  94CF:ROR              7E 95 55 $5595,X        
  94D2:ORA              05 03 $03            
  94D4:.byte            DF                
  94D5:.byte            EF                
  94D6:.byte            8B                
  94D7:PLP              28                
  94D8:.byte            9E                
  94D9:ROR              6A                
  94DA:TXA              8A                
  94DB:EOR              55 01 $01,X          
  94DD:BRK              00 77                
; --- data $94DF (33 bytes) ---
;   $94DF: E7 9C FB 7D 18 0C 55 05 20 D7 E5 FC E1 78 8C A9
;   $94EF: 55 05 03 DF A5 C9 F8 D5 7A 03 55 05 03 5E 86 6E
;   $94FF: EA
  9500:STA              9D 36 96 $9636,X        
  9503:EOR              55 05 $05,X          
  9505:.byte            12                
  9506:.byte            3F                
  9507:LDA              A5 97 $97            
  9509:.byte            FA                
  950A:STA              9D 3A A4 $A43A,X        
  950D:.byte            54                
  950E:ORA              01 00 ($00,X)        
  9510:.byte            33                
  9511:.byte            A7                
  9512:.byte            DF                
  9513:CPX              E0 E3 #$E3           
  9515:LSR              4A                
  9516:STA              95 55 $55,X          
  9518:ORA              05 11 $11            
  951A:.byte            37                
  951B:LDA              A9 5F #$5F           
  951D:.byte            3A                
  951E:ROR              6E DE 88 $88DE          
  9521:EOR              55 05 $05,X          
  9523:.byte            03                
  9524:.byte            5F                
  9525:.byte            CF                
  9526:.byte            23                
  9527:ROR              6A                
  9528:.byte            A7                
  9529:LSR              4A                
  952A:STA              8D 55 01 $0155          
  952D:BRK              00 95                
; --- data $952F (9 bytes) ---
;   $952F: EF 1F 2A DF 2A 14 55 05 52
  9538:EOR              55 E7 $E7,X          
  953A:.byte            E7                
  953B:CPX              E0 7D #$7D           
  953D:DEX              CA                
  953E:STA              85 54 $54            
  9540:.byte            04                
  9541:.byte            32                
  9542:.byte            D7                
  9543:STA              85 E3 $E3            
  9545:.byte            F3                
  9546:.byte            A7                
  9547:ROR              6A                
  9548:STA              95 55 $55,X          
  954A:ORA              05 02 $02            
  954C:.byte            77                
  954D:.byte            A7                
  954E:.byte            33                
  954F:.byte            33                
  9550:.byte            33                
  9551:.byte            3A                
  9552:.byte            B3                
  9553:EOR              55 05 $05,X          
  9555:BRK              00 F1                
; --- data $9557 (3 bytes) ---
;   $9557: AD 9D 39
  955A:.byte            9B                
  955B:.byte            3A                
  955C:STA              99 55 05 $0555,Y        
  955F:BVC              50 D7 ->$9538        
  9561:STX              86 7B $7B            
  9563:TAX              AA                
  9564:.byte            FF                
  9565:TXA              8A                
  9566:BRK              00 55                
; --- data $9568 (2 bytes) ---
;   $9568: 05 21
  956A:.byte            53                
  956B:.byte            A7                
  956C:.byte            3A                
  956D:.byte            72                
  956E:.byte            9F                
  956F:ROR              6A                
  9570:STY              8C 55 05 $0555          
  9573:.byte            22                
  9574:.byte            3F                
  9575:.byte            AF                
  9576:TAX              AA                
  9577:TAX              AA                
  9578:STA              85 5A $5A            
  957A:STA              85 55 $55            
  957C:ORA              05 00 $00            
  957E:.byte            77                
  957F:STA              8D C8 FA $BAC8          
  9582:.byte            27                
  9583:ROL              2A                
  9584:TAY              A8                
  9585:EOR              55 05 $05,X          
  9587:.byte            03                
  9588:.byte            5F                
  9589:.byte            27                
  958A:.byte            DF                
  958B:LDA              A9 A2 #$A2           
  958D:.byte            5A                
  958E:STA              85 55 $55            
  9590:ORA              05 10 $10            
  9592:.byte            FF                
  9593:.byte            AB                
  9594:.byte            22                
  9595:ROR              6A                
  9596:.byte            37                
  9597:TAX              AA                
  9598:TAX              AA                
  9599:EOR              55 05 $05,X          
  959B:.byte            03                
  959C:.byte            F7                
  959D:LDA              A5 CE $CE            
  959F:.byte            7A                
  95A0:.byte            A7                
  95A1:TXA              8A                
  95A2:AND              31 55 ($55),Y        
  95A4:ORA              01 20 ($20,X)        
  95A6:.byte            7F                
  95A7:CMP              CD CB E9 $A9CB          
  95A9:SBC              E9 3D #$3D           
  95AA:AND              3D 6A 8A $8A6A,X        
  95AB:ROR              6A                
  95AC:TXA              8A                
  95AD:.byte            54                
  95AE:ORA              01 00 ($00,X)        
  95B0:.byte            4F                
  95B1:.byte            AF                
  95B2:.byte            7C                
  95B3:.byte            6B                
  95B4:.byte            3A                
  95B5:.byte            7A                
  95B6:.byte            A3                
  95B7:EOR              55 05 $05,X          
  95B9:BVC              50 77 ->$9632        
  95BB:.byte            A7                
  95BC:ADC              75 6B $6B,X          
  95BE:.byte            32                
  95BF:LDX              B6 81 $81,Y          
  95C1:.byte            54                
  95C2:ORA              05 40 $40            
  95C4:.byte            77                
  95C5:LDA              A1 8C ($8C,X)        
  95C7:CLV              B8                
  95C8:.byte            67                
  95C9:ROR              7E 95 55 $5595,X        
  95CA:STA              95 55 $55,X          
  95CC:ORA              05 03 $03            
  95CE:.byte            DF                
  95CF:.byte            EF                
  95D0:.byte            8B                
  95D1:PLP              28                
  95D2:.byte            9E                
  95D3:ROR              6A                
  95D4:TXA              8A                
  95D5:EOR              55 01 $01,X          
  95D7:BRK              00 77                
; --- data $95D9 (31 bytes) ---
;   $95D9: E7 9C FB 7D 18 0C 55 05 20 D7 E5 FC E1 78 8C A9
;   $95E9: 55 05 03 DF A5 C9 F8 D5 7A 03 55 05 03 5E 86
  95F8:ROR              6E EA 9D $9DEA          
  95FB:ROL              36 96 $96,X          
  95FD:EOR              55 05 $05,X          
  95FF:.byte            12                
  9600:.byte            3F                
  9601:LDA              A5 97 $97            
  9602:.byte            97                
  9603:.byte            FA                
  9604:STA              9D 3A A4 $A43A,X        
  9607:.byte            54                
  9608:ORA              01 00 ($00,X)        
  960A:.byte            33                
  960B:.byte            A7                
  960C:.byte            DF                
  960D:CPX              E0 E3 #$E3           
  960F:LSR              4A                
  9610:STA              95 55 $55,X          
  9612:ORA              05 11 $11            
  9614:.byte            37                
  9615:LDA              A9 5F #$5F           
  9617:.byte            3A                
  9618:ROR              6E DE 88 $88DE          
  961B:EOR              55 05 $05,X          
  961D:.byte            03                
  961E:.byte            5F                
  961F:.byte            CF                
  9620:.byte            23                
  9621:ROR              6A                
  9622:.byte            A7                
  9623:LSR              4A                
  9624:STA              8D 55 01 $0155          
  9627:BRK              00 95                
; --- data $9629 (1 bytes) ---
;   $9629: EF
  962A:.byte            1F                
  962B:ROL              2A                
  962C:.byte            DF                
  962D:ROL              2A                
  962E:.byte            14                
  962F:EOR              55 05 $05,X          
  9631:.byte            52                
  9632:EOR              55 E7 $E7,X          
  9634:.byte            E7                
  9635:CPX              E0 7D #$7D           
  9636:ADC              7D CA 85 $85CA,X        
  9637:DEX              CA                
  9638:STA              85 54 $54            
  9639:.byte            54                
  963A:.byte            04                
  963B:.byte            32                
  963C:.byte            D7                
  963D:STA              85 E3 $E3            
  963F:.byte            F3                
  9640:.byte            A7                
  9641:ROR              6A                
  9642:STA              95 55 $55,X          
  9644:ORA              05 02 $02            
  9646:.byte            77                
  9647:.byte            A7                
  9648:.byte            33                
  9649:.byte            33                
  964A:.byte            33                
  964B:.byte            3A                
  964C:.byte            B3                
  964D:EOR              55 05 $05,X          
  964F:BRK              00 F1                
; --- data $9651 (79 bytes) ---
;   $9651: AD 9D 39 9B 3A 99 55 05 50 D7 86 7B AA FF 8A 00
;   $9661: 55 05 21 53 A7 3A 72 9F 6A 8C 55 05 22 3F AF AA
;   $9671: AA 85 5A 85 55 05 00 77 8D C8 FA 27 2A A8 55 05
;   $9681: 03 5F 27 DF A9 A2 5A 85 55 05 10 FF AB 22 6A 37
;   $9691: AA AA 55 05 03 F7 A5 CE 7A A7 8A 31 55 01 20
  96A0:.byte            7F                
  96A1:CMP              CD CB E9 $A9CB          
  96A4:AND              3D 6A 8A $8A6A,X        
  96A7:.byte            54                
  96A8:ORA              01 00 ($00,X)        
  96A9:BRK              00 4F                
  96AA:.byte            4F                
  96AB:.byte            AF                
  96AC:.byte            7C                
  96AD:.byte            6B                
  96AE:.byte            3A                
  96AF:.byte            7A                
  96B0:.byte            A3                
  96B1:EOR              55 05 $05,X          
  96B3:BVC              50 77 ->$972C        
  96B5:.byte            A7                
  96B6:ADC              75 6B $6B,X          
  96B8:.byte            32                
  96B9:LDX              B6 81 $81,Y          
  96BB:.byte            54                
  96BC:ORA              05 40 $40            
  96BE:.byte            77                
  96BF:LDA              A1 8C ($8C,X)        
  96C1:CLV              B8                
  96C2:.byte            67                
  96C3:ROR              7E 95 55 $5595,X        
  96C6:ORA              05 03 $03            
  96C8:.byte            DF                
  96C9:.byte            EF                
  96CA:.byte            8B                
  96CB:PLP              28                
  96CC:.byte            9E                
  96CD:ROR              6A                
  96CE:TXA              8A                
  96CF:EOR              55 01 $01,X          
  96D0:ORA              01 00 ($00,X)        
  96D1:BRK              00 77                
  96D2:.byte            77                
  96D3:.byte            E7                
  96D4:.byte            9C                
  96D5:.byte            FB                
  96D6:ADC              7D 18 0C $0C18,X        
  96D9:EOR              55 05 $05,X          
  96DB:JSR              20 D7 E5 $A5D7             ; -> $A5D7
  96DE:.byte            FC                
  96DF:SBC              E1 78 ($78,X)        
  96E1:STY              8C A9 55 $55A9          
  96E4:ORA              05 03 $03            
  96E6:.byte            DF                
  96E7:LDA              A5 C9 $C9            
  96E9:SED              F8                
  96EA:CMP              D5 7A $7A,X          
  96EC:.byte            03                
  96ED:EOR              55 05 $05,X          
  96EF:.byte            03                
  96F0:LSR              5E 86 6E $6E86,X        
  96F3:NOP              EA                
  96F4:STA              9D 36 96 $9636,X        
  96F7:EOR              55 05 $05,X          
  96F9:.byte            12                
  96FA:.byte            3F                
  96FB:LDA              A5 97 $97            
  96FD:.byte            FA                
  96FE:STA              9D 3A A4 $A43A,X        
  9700:LDY              A4 54 $54            
  9701:.byte            54                
  9702:ORA              01 00 ($00,X)        
  9704:.byte            33                
  9705:.byte            A7                
  9706:.byte            DF                
  9707:CPX              E0 E3 #$E3           
  9709:LSR              4A                
  970A:STA              95 55 $55,X          
  970C:ORA              05 11 $11            
  970E:.byte            37                
  970F:LDA              A9 5F #$5F           
  9711:.byte            3A                
  9712:ROR              6E DE 88 $88DE          
  9715:EOR              55 05 $05,X          
  9717:.byte            03                
  9718:.byte            5F                
  9719:.byte            CF                
  971A:.byte            23                
  971B:ROR              6A                
  971C:.byte            A7                
  971D:LSR              4A                
  971E:STA              8D 55 01 $0155          
  9720:ORA              01 00 ($00,X)        
  9721:BRK              00 95                
  9722:STA              95 EF $EF,X          
  9723:.byte            EF                
  9724:.byte            1F                
  9725:ROL              2A                
  9726:.byte            DF                
  9727:ROL              2A                
  9728:.byte            14                
  9729:EOR              55 05 $05,X          
  972B:.byte            52                
  972C:EOR              55 E7 $E7,X          
  972E:.byte            E7                
  972F:CPX              E0 7D #$7D           
  9731:DEX              CA                
  9732:STA              85 54 $54            
  9734:.byte            04                
  9735:.byte            32                
  9736:.byte            D7                
  9737:STA              85 E3 $E3            
  9739:.byte            F3                
  973A:.byte            A7                
  973B:ROR              6A                
  973C:STA              95 55 $55,X          
  973E:ORA              05 02 $02            
  9740:.byte            77                
  9741:.byte            A7                
  9742:.byte            33                
  9743:.byte            33                
  9744:.byte            33                
  9745:.byte            3A                
  9746:.byte            B3                
  9747:EOR              55 05 $05,X          
  9749:BRK              00 F1                
; --- data $974B (5 bytes) ---
;   $974B: AD 9D 39 9B 3A
  9750:STA              99 55 05 $0555,Y        
  9753:BVC              50 D7 ->$972C        
  9755:STX              86 7B $7B            
  9757:TAX              AA                
  9758:.byte            FF                
  9759:TXA              8A                
  975A:BRK              00 55                
; --- data $975C (36 bytes) ---
;   $975C: 05 21 53 A7 3A 72 9F 6A 8C 55 05 22 DF C9 72 6B
;   $976C: 23 8E 9D 55 05 01 77 E7 36 4A 72 66 A3 55 05 52
;   $977C: 77 87 8D B0
  9780:.byte            DC                
  9781:.byte            7A                
  9782:LDX              A2 55 #$55           
  9784:ORA              05 13 $13            
  9786:.byte            DF                
  9787:SBC              ED 77 0B $0B77          
  978A:.byte            22                
  978B:ROR              7E B7 55 $55B7,X        
  978E:ORA              05 51 $51            
  9790:.byte            DF                
  9791:CMP              C9 33 #$33           
  9793:TAX              AA                
  9794:CMP              D9 9E 89 $899E,Y        
  9797:EOR              55 05 $05,X          
  9799:ORA              01 DD ($DD,X)        
  979B:ADC              6D 22 6B $6B22          
  979E:.byte            37                
  979F:STX              8E 98 55 $5598          
  97A2:ORA              05 51 $51            
  97A3:EOR              51 3F ($3F),Y        
  97A4:.byte            3F                
  97A5:.byte            AF                
  97A6:TAX              AA                
  97A7:TAX              AA                
  97A8:STA              85 5A $5A            
  97A9:.byte            5A                
  97AA:STA              85 55 $55            
  97AC:ORA              05 00 $00            
  97AE:.byte            77                
  97AF:STA              8D C8 FA $BAC8          
  97B2:.byte            27                
  97B3:ROL              2A                
  97B4:TAY              A8                
  97B5:EOR              55 05 $05,X          
  97B7:.byte            03                
  97B8:.byte            5F                
  97B9:.byte            27                
  97BA:.byte            DF                
  97BB:LDA              A9 A2 #$A2           
  97BD:.byte            5A                
  97BE:STA              85 55 $55            
  97C0:ORA              05 10 $10            
  97C2:.byte            FF                
  97C3:.byte            AB                
  97C4:.byte            22                
  97C5:ROR              6A                
  97C6:.byte            37                
  97C7:TAX              AA                
  97C8:TAX              AA                
  97C9:EOR              55 05 $05,X          
  97CB:.byte            03                
  97CC:.byte            F7                
  97CD:LDA              A5 CE $CE            
  97CF:.byte            7A                
  97D0:.byte            A7                
  97D1:TXA              8A                
  97D2:AND              31 55 ($55),Y        
  97D4:ORA              01 20 ($20,X)        
  97D6:.byte            7F                
  97D7:CMP              CD CB E9 $A9CB          
  97DA:AND              3D 6A 8A $8A6A,X        
  97DD:.byte            54                
  97DE:ORA              01 00 ($00,X)        
  97E0:.byte            4F                
  97E1:.byte            AF                
  97E2:.byte            7C                
  97E3:.byte            6B                
  97E4:.byte            3A                
  97E5:.byte            7A                
  97E6:.byte            A3                
  97E7:EOR              55 05 $05,X          
  97E9:BVC              50 77 ->$9862        
  97EB:.byte            A7                
  97EC:ADC              75 6B $6B,X          
  97EE:.byte            32                
  97EF:LDX              B6 81 $81,Y          
  97F1:.byte            54                
  97F2:ORA              05 40 $40            
  97F4:.byte            77                
  97F5:LDA              A1 8C ($8C,X)        
  97F7:CLV              B8                
  97F8:.byte            67                
  97F9:ROR              7E 95 55 $5595,X        
  97FA:STA              95 55 $55,X          
  97FC:ORA              05 03 $03            
  97FE:.byte            DF                
  97FF:.byte            EF                
  9800:.byte            8B                
  9801:PLP              28                
  9802:.byte            9E                
  9803:ROR              6A                
  9804:TXA              8A                
  9805:EOR              55 01 $01,X          
  9807:BRK              00 77                
; --- data $9809 (11 bytes) ---
;   $9809: E7 9C FB 7D 18 0C 55 05 20 D7 E5
  9814:.byte            FC                
  9815:SBC              E1 78 ($78,X)        
  9817:STY              8C A9 55 $55A9          
  981A:ORA              05 03 $03            
  981C:.byte            DF                
  981D:LDA              A5 C9 $C9            
  981F:SED              F8                
  9820:CMP              D5 7A $7A,X          
  9822:.byte            03                
  9823:EOR              55 05 $05,X          
  9825:.byte            03                
  9826:LSR              5E 86 6E $6E86,X        
  9828:ROR              6E EA 9D $9DEA          
  9829:NOP              EA                
  982A:STA              9D 36 96 $9636,X        
  982B:ROL              36 96 $96,X          
  982D:EOR              55 05 $05,X          
  982F:.byte            12                
  9830:.byte            3F                
  9831:LDA              A5 97 $97            
  9833:.byte            FA                
  9834:STA              9D 3A A4 $A43A,X        
  9837:.byte            54                
  9838:ORA              01 00 ($00,X)        
  983A:.byte            33                
  983B:.byte            A7                
  983C:.byte            DF                
  983D:CPX              E0 E3 #$E3           
  983F:LSR              4A                
  9840:STA              95 55 $55,X          
  9842:ORA              05 11 $11            
  9844:.byte            37                
  9845:LDA              A9 5F #$5F           
  9847:.byte            3A                
  9848:ROR              6E DE 88 $88DE          
  984B:EOR              55 05 $05,X          
  984D:.byte            03                
  984E:.byte            5F                
  984F:.byte            CF                
  9850:.byte            23                
  9851:ROR              6A                
  9852:.byte            A7                
  9853:LSR              4A                
  9854:STA              8D 55 01 $0155          
  9857:BRK              00 95                
; --- data $9859 (7 bytes) ---
;   $9859: EF 1F 2A DF 2A 14 55
  9860:ORA              05 52 $52            
  9862:EOR              55 E7 $E7,X          
  9864:.byte            E7                
  9865:CPX              E0 7D #$7D           
  9867:DEX              CA                
  9868:STA              85 54 $54            
  986A:.byte            04                
  986B:.byte            32                
  986C:.byte            D7                
  986D:STA              85 E3 $E3            
  986F:.byte            F3                
  9870:.byte            A7                
  9871:ROR              6A                
  9872:STA              95 55 $55,X          
  9874:ORA              05 02 $02            
  9876:.byte            77                
  9877:.byte            A7                
  9878:.byte            33                
  9879:.byte            33                
  987A:.byte            33                
  987B:.byte            3A                
  987C:.byte            B3                
  987D:EOR              55 05 $05,X          
  987F:BRK              00 F1                
; --- data $9881 (13 bytes) ---
;   $9881: AD 9D 39 9B 3A 99 55 05 50 D7 86 7B AA
  988E:.byte            FF                
  988F:TXA              8A                
  9890:BRK              00 55                
; --- data $9892 (24 bytes) ---
;   $9892: 05 21 53 A7 3A 72 9F 6A 8C 55 05 22 3F AF AA AA
;   $98A2: 85 5A 85 55 05 00 77 8D
  98AA:INY              C8                
  98AB:.byte            FA                
  98AC:.byte            27                
  98AD:ROL              2A                
  98AE:TAY              A8                
  98AF:EOR              55 05 $05,X          
  98B1:.byte            03                
  98B2:.byte            5F                
  98B3:.byte            27                
  98B4:.byte            DF                
  98B5:LDA              A9 A2 #$A2           
  98B7:.byte            5A                
  98B8:STA              85 55 $55            
  98BA:ORA              05 10 $10            
  98BC:.byte            FF                
  98BD:.byte            AB                
  98BE:.byte            22                
  98BF:ROR              6A                
  98C0:.byte            37                
  98C1:TAX              AA                
  98C2:TAX              AA                
  98C3:EOR              55 05 $05,X          
  98C5:.byte            03                
  98C6:.byte            F7                
  98C7:LDA              A5 CE $CE            
  98C9:.byte            7A                
  98CA:.byte            A7                
  98CB:TXA              8A                
  98CC:AND              31 55 ($55),Y        
  98CE:ORA              01 20 ($20,X)        
  98D0:.byte            7F                
  98D1:CMP              CD CB E9 $A9CB          
  98D4:AND              3D 6A 8A $8A6A,X        
  98D7:.byte            54                
  98D8:ORA              01 00 ($00,X)        
  98DA:.byte            4F                
  98DB:.byte            AF                
  98DC:.byte            7C                
  98DD:.byte            6B                
  98DE:.byte            3A                
  98DF:.byte            7A                
  98E0:.byte            A3                
  98E1:EOR              55 05 $05,X          
  98E3:BVC              50 77 ->$995C        
  98E5:.byte            A7                
  98E6:ADC              75 6B $6B,X          
  98E7:.byte            6B                
  98E8:.byte            32                
  98E9:LDX              B6 81 $81,Y          
  98EB:.byte            54                
  98EC:ORA              05 40 $40            
  98EE:.byte            77                
  98EF:LDA              A1 8C ($8C,X)        
  98F1:CLV              B8                
  98F2:.byte            67                
  98F3:ROR              7E 95 55 $5595,X        
  98F6:ORA              05 03 $03            
  98F8:.byte            DF                
  98F9:.byte            EF                
  98FA:.byte            8B                
  98FB:PLP              28                
  98FC:.byte            9E                
  98FD:ROR              6A                
  98FE:TXA              8A                
  98FF:EOR              55 01 $01,X          
  9901:BRK              00 77                
  9902:.byte            77                
  9903:.byte            E7                
  9904:.byte            9C                
  9905:.byte            FB                
  9906:ADC              7D 18 0C $0C18,X        
  9907:CLC              18                
  9908:.byte            0C                
  9909:EOR              55 05 $05,X          
  990B:JSR              20 D7 E5 $A5D7             ; -> $A5D7
  990E:.byte            FC                
  990F:SBC              E1 78 ($78,X)        
  9911:STY              8C A9 55 $55A9          
  9914:ORA              05 03 $03            
  9916:.byte            DF                
  9917:LDA              A5 C9 $C9            
  9919:SED              F8                
  991A:CMP              D5 7A $7A,X          
  991C:.byte            03                
  991D:EOR              55 05 $05,X          
  991F:.byte            03                
  9920:LSR              5E 86 6E $6E86,X        
  9923:NOP              EA                
  9924:STA              9D 36 96 $9636,X        
  9927:EOR              55 05 $05,X          
  9929:.byte            12                
  992A:.byte            3F                
  992B:LDA              A5 97 $97            
  992D:.byte            FA                
  992E:STA              9D 3A A4 $A43A,X        
  9931:.byte            54                
  9932:ORA              01 00 ($00,X)        
  9934:.byte            33                
  9935:.byte            A7                
  9936:.byte            DF                
  9937:CPX              E0 E3 #$E3           
  9939:LSR              4A                
  993A:STA              95 55 $55,X          
  993B:EOR              55 05 $05,X          
  993C:ORA              05 11 $11            
  993D:ORA              11 37 ($37),Y        
  993E:.byte            37                
  993F:LDA              A9 5F #$5F           
  9941:.byte            3A                
  9942:ROR              6E DE 88 $88DE          
  9945:EOR              55 05 $05,X          
  9947:.byte            03                
  9948:.byte            5F                
  9949:.byte            CF                
  994A:.byte            23                
  994B:ROR              6A                
  994C:.byte            A7                
  994D:LSR              4A                
  994E:STA              8D 55 01 $0155          
  9951:BRK              00 95                
; --- data $9953 (9 bytes) ---
;   $9953: EF 1F 2A DF 2A 14 55 05 52
  995C:EOR              55 E7 $E7,X          
  995E:.byte            E7                
  995F:CPX              E0 7D #$7D           
  9961:DEX              CA                
  9962:STA              85 54 $54            
  9964:.byte            04                
  9965:.byte            32                
  9966:.byte            D7                
  9967:STA              85 E3 $E3            
  9969:.byte            F3                
  996A:.byte            A7                
  996B:ROR              6A                
  996C:STA              95 55 $55,X          
  996E:ORA              05 02 $02            
  9970:.byte            77                
  9971:.byte            A7                
  9972:.byte            33                
  9973:.byte            33                
  9974:.byte            33                
  9975:.byte            3A                
  9976:.byte            B3                
  9977:EOR              55 05 $05,X          
  9979:BRK              00 F1                
; --- data $997B (19 bytes) ---
;   $997B: AD 9D 39 9B 3A 99 55 05 50 D7 86 7B AA FF 8A 00
;   $998B: 55 05 21
  998E:.byte            53                
  998F:.byte            A7                
  9990:.byte            3A                
  9991:.byte            72                
  9992:.byte            9F                
  9993:ROR              6A                
  9994:STY              8C 55 05 $0555          
  9997:.byte            22                
  9998:.byte            3F                
  9999:.byte            AF                
  999A:TAX              AA                
  999B:TAX              AA                
  999C:STA              85 5A $5A            
  999E:STA              85 55 $55            
  99A0:ORA              05 00 $00            
  99A2:.byte            77                
  99A3:STA              8D C8 FA $BAC8          
  99A6:.byte            27                
  99A7:ROL              2A                
  99A8:TAY              A8                
  99A9:EOR              55 05 $05,X          
  99AA:ORA              05 03 $03            
  99AB:.byte            03                
  99AC:.byte            5F                
  99AD:.byte            27                
  99AE:.byte            DF                
  99AF:LDA              A9 A2 #$A2           
  99B1:.byte            5A                
  99B2:STA              85 55 $55            
  99B4:ORA              05 10 $10            
  99B6:.byte            FF                
  99B7:.byte            AB                
  99B8:.byte            22                
  99B9:ROR              6A                
  99BA:.byte            37                
  99BB:TAX              AA                
  99BC:TAX              AA                
  99BD:EOR              55 05 $05,X          
  99BF:.byte            03                
  99C0:.byte            F7                
  99C1:LDA              A5 CE $CE            
  99C3:.byte            7A                
  99C4:.byte            A7                
  99C5:TXA              8A                
  99C6:AND              31 55 ($55),Y        
  99C8:ORA              01 20 ($20,X)        
  99CA:.byte            7F                
  99CB:CMP              CD CB E9 $A9CB          
  99CE:AND              3D 6A 8A $8A6A,X        
  99D0:TXA              8A                
  99D1:.byte            54                
  99D2:ORA              01 00 ($00,X)        
  99D4:.byte            4F                
  99D5:.byte            AF                
  99D6:.byte            7C                
  99D7:.byte            6B                
  99D8:.byte            3A                
  99D9:.byte            7A                
  99DA:.byte            A3                
  99DB:EOR              55 05 $05,X          
  99DD:BVC              50 77 ->$9A56        
  99DF:.byte            A7                
  99E0:ADC              75 6B $6B,X          
  99E2:.byte            32                
  99E3:LDX              B6 81 $81,Y          
  99E5:.byte            54                
  99E6:ORA              05 40 $40            
  99E7:RTI              40                
  99E8:.byte            77                
  99E9:LDA              A1 8C ($8C,X)        
  99EB:CLV              B8                
  99EC:.byte            67                
  99ED:ROR              7E 95 55 $5595,X        
  99F0:ORA              05 03 $03            
  99F2:.byte            DF                
  99F3:.byte            EF                
  99F4:.byte            8B                
  99F5:PLP              28                
  99F6:.byte            9E                
  99F7:ROR              6A                
  99F8:TXA              8A                
  99F9:EOR              55 01 $01,X          
  99FB:BRK              00 77                
; --- data $99FD (1 bytes) ---
;   $99FD: E7
  99FE:.byte            9C                
  99FF:.byte            FB                
  9A00:ADC              7D 18 0C $0C18,X        
  9A03:EOR              55 05 $05,X          
  9A05:JSR              20 D7 E5 $A5D7             ; -> $A5D7
  9A08:.byte            FC                
  9A09:SBC              E1 78 ($78,X)        
  9A0B:STY              8C A9 55 $55A9          
  9A0E:ORA              05 03 $03            
  9A10:.byte            DF                
  9A11:LDA              A5 C9 $C9            
  9A13:SED              F8                
  9A14:CMP              D5 7A $7A,X          
  9A16:.byte            03                
  9A17:EOR              55 05 $05,X          
  9A19:.byte            03                
  9A1A:LSR              5E 86 6E $6E86,X        
  9A1D:NOP              EA                
  9A1E:STA              9D 36 96 $9636,X        
  9A21:EOR              55 05 $05,X          
  9A23:.byte            12                
  9A24:.byte            3F                
  9A25:LDA              A5 97 $97            
  9A27:.byte            FA                
  9A28:STA              9D 3A A4 $A43A,X        
  9A2B:.byte            54                
  9A2C:ORA              01 00 ($00,X)        
  9A2E:.byte            33                
  9A2F:.byte            A7                
  9A30:.byte            DF                
  9A31:CPX              E0 E3 #$E3           
  9A33:LSR              4A                
  9A34:STA              95 55 $55,X          
  9A36:ORA              05 11 $11            
  9A38:.byte            37                
  9A39:LDA              A9 5F #$5F           
  9A3B:.byte            3A                
  9A3C:ROR              6E DE 88 $88DE          
  9A3F:EOR              55 05 $05,X          
  9A41:.byte            03                
  9A42:.byte            5F                
  9A43:.byte            CF                
  9A44:.byte            23                
  9A45:ROR              6A                
  9A46:.byte            A7                
  9A47:LSR              4A                
  9A48:STA              8D 55 01 $0155          
  9A4B:BRK              00 95                
; --- data $9A4D (9 bytes) ---
;   $9A4D: EF 1F 2A DF 2A 14 55 05 52
  9A56:EOR              55 E7 $E7,X          
  9A58:.byte            E7                
  9A59:CPX              E0 7D #$7D           
  9A5B:DEX              CA                
  9A5C:STA              85 54 $54            
  9A5E:.byte            04                
  9A5F:.byte            32                
  9A60:.byte            D7                
  9A61:STA              85 E3 $E3            
  9A63:.byte            F3                
  9A64:.byte            A7                
  9A65:ROR              6A                
  9A66:STA              95 55 $55,X          
  9A68:ORA              05 02 $02            
  9A6A:.byte            77                
  9A6B:.byte            A7                
  9A6C:.byte            33                
  9A6D:.byte            33                
  9A6E:.byte            33                
  9A6F:.byte            3A                
  9A70:.byte            B3                
  9A71:EOR              55 05 $05,X          
  9A73:BRK              00 F1                
; --- data $9A75 (12 bytes) ---
;   $9A75: AD 9D 39 9B 3A 99 55 05 50 D7 86 7B
  9A81:TAX              AA                
  9A82:.byte            FF                
  9A83:TXA              8A                
  9A84:BRK              00 55                
; --- data $9A86 (68 bytes) ---
;   $9A86: 05 21 53 A7 3A 72 9F 6A 8C 55 05 22 3F AF AA AA
;   $9A96: 85 5A 85 55 05 00 77 8D C8 FA 27 2A A8 55 05 03
;   $9AA6: 5F 27 DF A9 A2 5A 85 55 05 10 FF AB 22 6A 37 AA
;   $9AB6: AA 55 05 03 F7 A5 CE 7A A7 8A 31 55 01 20 7F CD
;   $9AC6: CB E9 3D 6A
sub_9ACA = *  ; 1 refs
  9ACA:TXA              8A                
  9ACB:.byte            54                
  9ACC:ORA              01 00 ($00,X)        
  9ACE:.byte            4F                
  9ACF:.byte            AF                
  9AD0:.byte            7C                
  9AD1:.byte            6B                
  9AD2:.byte            3A                
  9AD3:.byte            7A                
  9AD4:.byte            A3                
  9AD5:EOR              55 05 $05,X          
  9AD7:BVC              50 77 ->$9B50        
  9AD9:.byte            A7                
  9ADA:ADC              75 6B $6B,X          
  9ADC:.byte            32                
  9ADD:LDX              B6 81 $81,Y          
  9ADF:.byte            54                
  9AE0:ORA              05 40 $40            
  9AE2:.byte            77                
  9AE3:LDA              A1 8C ($8C,X)        
  9AE5:CLV              B8                
  9AE6:.byte            67                
  9AE7:ROR              7E 95 55 $5595,X        
  9AEA:ORA              05 03 $03            
  9AEB:.byte            03                
  9AEC:.byte            DF                
  9AED:.byte            EF                
  9AEE:.byte            8B                
  9AEF:PLP              28                
  9AF0:.byte            9E                
  9AF1:ROR              6A                
  9AF2:TXA              8A                
  9AF3:EOR              55 01 $01,X          
  9AF5:BRK              00 77                
; --- data $9AF7 (9 bytes) ---
;   $9AF7: E7 9C FB 7D 18 0C 55 05 20
  9B00:.byte            D7                
  9B01:SBC              E5 FC $FC            
  9B03:SBC              E1 78 ($78,X)        
  9B05:STY              8C A9 55 $55A9          
  9B08:ORA              05 03 $03            
  9B0A:.byte            DF                
  9B0B:LDA              A5 C9 $C9            
  9B0D:SED              F8                
  9B0E:CMP              D5 7A $7A,X          
  9B10:.byte            03                
  9B11:EOR              55 05 $05,X          
  9B13:.byte            03                
  9B14:LSR              5E 86 6E $6E86,X        
  9B17:NOP              EA                
  9B18:STA              9D 36 96 $9636,X        
  9B1B:EOR              55 05 $05,X          
  9B1D:.byte            12                
  9B1E:.byte            3F                
  9B1F:LDA              A5 97 $97            
  9B20:.byte            97                
  9B21:.byte            FA                
  9B22:STA              9D 3A A4 $A43A,X        
  9B25:.byte            54                
  9B26:ORA              01 00 ($00,X)        
  9B28:.byte            33                
  9B29:.byte            A7                
  9B2A:.byte            DF                
  9B2B:CPX              E0 E3 #$E3           
  9B2D:LSR              4A                
  9B2E:STA              95 55 $55,X          
  9B30:ORA              05 11 $11            
  9B32:.byte            37                
  9B33:LDA              A9 5F #$5F           
  9B35:.byte            3A                
  9B36:ROR              6E DE 88 $88DE          
  9B39:EOR              55 05 $05,X          
  9B3B:.byte            03                
  9B3C:.byte            5F                
  9B3D:.byte            CF                
  9B3E:.byte            23                
  9B3F:ROR              6A                
  9B40:.byte            A7                
  9B41:LSR              4A                
  9B42:STA              8D 55 01 $0155          
  9B45:BRK              00 95                
; --- data $9B47 (9 bytes) ---
;   $9B47: EF 1F 2A DF 2A 14 55 05 52
  9B50:EOR              55 E7 $E7,X          
  9B52:.byte            E7                
  9B53:CPX              E0 7D #$7D           
  9B55:DEX              CA                
  9B56:STA              85 54 $54            
  9B58:.byte            04                
  9B59:.byte            32                
  9B5A:.byte            D7                
  9B5B:STA              85 E3 $E3            
  9B5D:.byte            F3                
  9B5E:.byte            A7                
  9B5F:ROR              6A                
  9B60:STA              95 55 $55,X          
  9B62:ORA              05 02 $02            
  9B64:.byte            77                
  9B65:.byte            A7                
  9B66:.byte            33                
  9B67:.byte            33                
  9B68:.byte            33                
  9B69:.byte            3A                
  9B6A:.byte            B3                
  9B6B:EOR              55 05 $05,X          
  9B6D:BRK              00 F1                
; --- data $9B6F (11 bytes) ---
;   $9B6F: AD 9D 39 9B 3A 99 55 05 50 D7 86
  9B7A:.byte            7B                
  9B7B:TAX              AA                
  9B7C:.byte            FF                
  9B7D:TXA              8A                
  9B7E:BRK              00 55                
; --- data $9B80 (12 bytes) ---
;   $9B80: 05 21 53 A7 3A 72 9F 6A 8C 55 05 22
  9B8C:TAY              A8                
  9B8D:.byte            DB                
  9B8E:CMP              CD DB F2 $B2DB          
  9B91:.byte            DB                
  9B92:.byte            17                
  9B93:.byte            DC                
  9B94:.byte            3C                
  9B95:.byte            DC                
  9B96:ADC              61 DC ($DC,X)        
  9B98:STX              86 DC $DC            
  9B9A:.byte            AB                
  9B9B:.byte            DC                
  9B9C:BNE              D0 DC ->$9B7A        
  9B9E:SBC              F5 DC $DC,X          
  9BA0:.byte            1A                
  9BA1:CMP              DD 3F DD $9D3F,X        
  9BA4:.byte            64                
  9BA5:CMP              DD 75 DD $9D75,X        
  9BA8:ORA              09 F4 #$F4           
  9BAA:BRK              00 00                
; --- data $9BAC (33 bytes) ---
;   $9BAC: F4 F4 01 00 FC F4 02 00 04 FC 10 00 F4 FC 11 00
;   $9BBC: FC FC 12 00 04 04 20 00 F4 04 21 00 FC 04 22 00
;   $9BCC: 04
  9BCD:ORA              09 F4 #$F4           
  9BCF:.byte            03                
  9BD0:BRK              00 F4                
; --- data $9BD2 (30 bytes) ---
;   $9BD2: F4 04 00 FC F4 05 00 04 FC 13 00 F4 FC 14 00 FC
;   $9BE2: FC 15 00 04 04 23 00 F4 04 24 00 FC 04 25
  9BF0:BRK              00 04                
  9BF2:ORA              09 F4 #$F4           
  9BF4:ASL              06 00 $00            
  9BF6:.byte            F4                
  9BF7:.byte            F4                
  9BF8:.byte            07                
  9BF9:BRK              00 FC                
; --- data $9BFB (21 bytes) ---
;   $9BFB: F4 08 00 04 FC 16 00 F4 FC 17 00 FC FC 18 00 04
;   $9C0B: 04 26 00 F4 04
  9C10:.byte            27                
  9C11:BRK              00 FC                
; --- data $9C13 (4 bytes) ---
;   $9C13: 04 28 00 04
  9C17:ORA              09 F4 #$F4           
  9C19:ORA              09 00 #$00           
  9C1B:.byte            F4                
  9C1C:.byte            F4                
  9C1D:ASL              0A                
  9C1E:BRK              00 FC                
  9C20:.byte            F4                
  9C21:.byte            0B                
  9C22:BRK              00 04                
; --- data $9C24 (24 bytes) ---
;   $9C24: FC 19 00 F4 FC 1A 00 FC FC 1B 00 04 04 29 00 F4
;   $9C34: 04 2A 00 FC 04 2B 00 04
  9C3C:ORA              09 F4 #$F4           
  9C3E:.byte            0C                
  9C3F:BRK              00 F4                
; --- data $9C41 (32 bytes) ---
;   $9C41: F4 0D 00 FC F4 0E 00 04 FC 1C 00 F4 FC 1D 00 FC
;   $9C51: FC 1E 00 04 04 2C 00 F4 04 2D 00 FC 04 2E 00 04
  9C61:ORA              09 F4 #$F4           
  9C63:BMI              30 00 ->$9C65        
  9C65:.byte            F4                
  9C66:.byte            F4                
  9C67:AND              31 00 ($00),Y        
  9C69:.byte            FC                
  9C6A:.byte            F4                
  9C6B:.byte            32                
  9C6C:BRK              00 04                
; --- data $9C6E (24 bytes) ---
;   $9C6E: FC 40 00 F4 FC 41 00 FC FC 42 00 04 04 50 00 F4
;   $9C7E: 04 51 00 FC 04 52 00 04
  9C86:ORA              09 F4 #$F4           
  9C88:.byte            33                
  9C89:BRK              00 F4                
; --- data $9C8B (32 bytes) ---
;   $9C8B: F4 34 00 FC F4 35 00 04 FC 43 00 F4 FC 44 00 FC
;   $9C9B: FC 45 00 04 04 53 00 F4 04 54 00 FC 04 55 00 04
  9CAB:ORA              09 F4 #$F4           
  9CAD:ROL              36 00 $00,X          
  9CAF:.byte            F4                
  9CB0:.byte            F4                
  9CB1:.byte            37                
  9CB2:BRK              00 FC                
; --- data $9CB4 (5 bytes) ---
;   $9CB4: F4 38 00 04 FC
  9CB9:LSR              46 00 $00            
  9CBB:.byte            F4                
  9CBC:.byte            FC                
  9CBD:.byte            47                
  9CBE:BRK              00 FC                
; --- data $9CC0 (16 bytes) ---
;   $9CC0: FC 48 00 04 04 56 00 F4 04 57 00 FC 04 58 00 04
  9CD0:ORA              09 F4 #$F4           
  9CD2:AND              39 00 F4 $B400,Y        
  9CD5:.byte            F4                
  9CD6:.byte            3A                
  9CD7:BRK              00 FC                
; --- data $9CD9 (14 bytes) ---
;   $9CD9: F4 3B 00 04 FC 49 00 F4 FC 4A 00 FC FC 4B
  9CE7:BRK              00 04                
  9CE9:.byte            04                
  9CEA:EOR              59 00 F4 $B400,Y        
  9CED:.byte            04                
  9CEE:.byte            5A                
  9CEF:BRK              00 FC                
; --- data $9CF1 (4 bytes) ---
;   $9CF1: 04 5B 00 04
  9CF5:ORA              09 F4 #$F4           
  9CF7:.byte            3C                
  9CF8:BRK              00 F4                
; --- data $9CFA (6 bytes) ---
;   $9CFA: F4 3D 00 FC F4 3E
  9D00:BRK              00 04                
  9D01:.byte            04                
  9D02:.byte            FC                
  9D03:JMP              4C 00 F4 $B400             ; -> $B400
  9D04:BRK              00 F4                
  9D05:.byte            F4                
  9D06:.byte            FC                
  9D07:EOR              4D 00 FC $BC00          
  9D08:BRK              00 FC                
  9D0A:.byte            FC                
  9D0B:LSR              4E 00 04 $0400          
  9D0E:.byte            04                
  9D0F:.byte            5C                
  9D10:BRK              00 F4                
  9D11:.byte            F4                
  9D12:.byte            04                
  9D13:EOR              5D 00 FC $BC00,X        
  9D16:.byte            04                
  9D17:LSR              5E 00 04 $0400,X        
  9D1A:ORA              09 F4 #$F4           
  9D1C:RTS              60                
; --- data $9D1D (6 bytes) ---
;   $9D1D: 00 F4 F4 61 00 FC
  9D23:.byte            F4                
  9D24:.byte            62                
  9D25:BRK              00 04                
; --- data $9D27 (6 bytes) ---
;   $9D27: FC 70 00 F4 FC 71
  9D2D:BRK              00 FC                
; --- data $9D2F (1 bytes) ---
;   $9D2F: FC
  9D30:.byte            72                
  9D31:BRK              00 04                
; --- data $9D33 (12 bytes) ---
;   $9D33: 04 80 00 F4 04 81 00 FC 04 82 00 04
  9D3F:ORA              09 F4 #$F4           
  9D41:.byte            63                
  9D42:BRK              00 F4                
  9D44:.byte            F4                
  9D45:.byte            64                
  9D46:BRK              00 FC                
; --- data $9D48 (17 bytes) ---
;   $9D48: F4 65 00 04 FC 73 00 F4 FC 74 00 FC FC 75 00 04
;   $9D58: 04
  9D59:.byte            83                
  9D5A:BRK              00 F4                
; --- data $9D5C (8 bytes) ---
;   $9D5C: 04 84 00 FC 04 85 00 04
  9D64:.byte            04                
  9D65:SED              F8                
  9D66:ROR              66 00 $00            
  9D68:SED              F8                
  9D69:SED              F8                
  9D6A:.byte            67                
  9D6B:BRK              00 00                
; --- data $9D6D (8 bytes) ---
;   $9D6D: 00 76 00 F8 00 77 00 00
  9D75:.byte            04                
  9D76:SED              F8                
  9D77:ADC              6D 00 F8 $B800          
  9D7A:SED              F8                
  9D7B:ROR              6E 00 00 $0000          
  9D7E:BRK              00 7D                
  9D7F:ADC              7D 00 F8 $B800,X        
  9D82:BRK              00 7E                
  9D84:BRK              00 00                
; --- data $9D86 (8 bytes) ---
;   $9D86: 20 20 1F 20 21 08 09 08
  9D8E:ORA              09 08 #$08           
  9D90:ORA              09 08 #$08           
  9D92:ORA              09 08 #$08           
  9D94:ORA              09 08 #$08           
  9D96:ORA              09 08 #$08           
  9D98:ORA              09 08 #$08           
  9D9A:ORA              09 08 #$08           
  9D9C:ORA              09 08 #$08           
  9D9E:ORA              09 08 #$08           
  9DA0:ORA              09 08 #$08           
  9DA2:ORA              09 08 #$08           
  9DA4:ORA              09 08 #$08           
  9DA6:.byte            22                
  9DA7:.byte            23                
  9DA8:JSR              20 40 1F $1F40             ; -> $1F40
  9DAB:BMI              30 31 ->$9DDE        
  9DAD:CLC              18                
  9DAE:ORA              19 18 19 $1918,Y        
  9DB1:CLC              18                
  9DB2:ORA              19 18 19 $1918,Y        
  9DB5:CLC              18                
  9DB6:ORA              19 18 19 $1918,Y        
  9DB8:ORA              19 18 19 $1918,Y        
  9DB9:CLC              18                
  9DBA:ORA              19 18 19 $1918,Y        
  9DBB:CLC              18                
  9DBC:ORA              19 18 19 $1918,Y        
  9DBD:CLC              18                
  9DBE:ORA              19 18 19 $1918,Y        
  9DBF:CLC              18                
  9DC0:ORA              19 18 19 $1918,Y        
  9DC1:CLC              18                
  9DC2:ORA              19 18 19 $1918,Y        
  9DC3:CLC              18                
  9DC4:ORA              19 18 19 $1918,Y        
  9DC5:CLC              18                
  9DC6:ORA              19 18 32 $3218,Y        
  9DC7:CLC              18                
  9DC8:.byte            32                
  9DC9:.byte            33                
  9DCA:.byte            23                
  9DCB:CPY              C0 48 #$48           
  9DCD:EOR              55 22 $22,X          
  9DCF:CPY              C0 1F #$1F           
  9DD0:.byte            1F                
  9DD1:BIT              24 25 $25            
  9DD3:ASL              0A                
  9DD4:.byte            0B                
  9DD5:ASL              0A                
  9DD6:.byte            0B                
  9DD7:ASL              0A                
  9DD8:.byte            0B                
  9DD9:ASL              0A                
  9DDA:.byte            0B                
  9DDB:ASL              0A                
  9DDC:.byte            0B                
  9DDD:ASL              0A                
  9DDE:.byte            0B                
  9DDF:ASL              0A                
  9DE0:.byte            0B                
  9DE1:ASL              0A                
  9DE2:.byte            0B                
  9DE3:ASL              0A                
  9DE4:.byte            0B                
  9DE5:ASL              0A                
  9DE6:.byte            0B                
  9DE7:ASL              0A                
  9DE8:.byte            0B                
  9DE9:ASL              0A                
  9DEA:.byte            0B                
  9DEB:ASL              0A                
  9DEC:.byte            0B                
  9DED:ASL              0A                
  9DEE:ROL              26 27 $27            
  9DF0:.byte            22                
  9DF1:CPX              E0 1F #$1F           
  9DF3:.byte            34                
  9DF4:AND              35 1A $1A,X          
  9DF6:.byte            1B                
  9DF7:.byte            1A                
  9DF8:.byte            1B                
  9DF9:.byte            1A                
  9DFA:.byte            1B                
  9DFB:.byte            1A                
  9DFC:.byte            1B                
  9DFD:.byte            1A                
  9DFE:.byte            1B                
  9DFF:.byte            1A                
  9E00:.byte            1B                
  9E01:.byte            1A                
  9E02:.byte            1B                
  9E03:.byte            1A                
  9E04:.byte            1B                
  9E05:.byte            1A                
  9E06:.byte            1B                
  9E07:.byte            1A                
  9E08:.byte            1B                
  9E09:.byte            1A                
  9E0A:.byte            1B                
  9E0B:.byte            1A                
  9E0C:.byte            1B                
  9E0D:.byte            1A                
  9E0E:.byte            1B                
  9E0F:.byte            1A                
  9E10:ROL              36 37 $37,X          
  9E12:.byte            23                
  9E13:INX              E8                
  9E14:ORA              01 51 ($51,X)        
  9E16:.byte            23                
  9E17:SBC              E9 46 #$46           
  9E19:BVC              50 23 ->$9E3E        
  9E1B:.byte            EF                
  9E1C:ORA              01 55 ($55,X)        
  9E1E:JSR              20 60 93 $9360             ; -> $9360
  9E21:.byte            0C                
  9E22:.byte            1C                
  9E23:.byte            0C                
  9E24:.byte            1C                
  9E25:.byte            0C                
  9E26:.byte            1C                
  9E27:.byte            0C                
  9E28:.byte            1C                
  9E29:.byte            0C                
  9E2A:.byte            1C                
  9E2B:.byte            0C                
  9E2C:.byte            1C                
  9E2D:.byte            0C                
  9E2E:.byte            1C                
  9E2F:.byte            0C                
  9E30:.byte            1C                
  9E31:.byte            0C                
  9E32:.byte            1C                
  9E33:.byte            0C                
  9E34:JSR              20 61 93 $9361             ; -> $9361
  9E37:ORA              0D 1D 0D $0D1D          
  9E3A:ORA              1D 0D 1D $1D0D,X        
  9E3D:ORA              0D 1D 0D $0D1D          
  9E3E:ORA              1D 0D 1D $1D0D,X        
  9E40:ORA              1D 0D 1D $1D0D,X        
  9E41:ORA              0D 1D 0D $0D1D          
  9E43:ORA              0D 1D 0D $0D1D          
  9E44:ORA              1D 0D 1D $1D0D,X        
  9E46:ORA              1D 0D 1D $1D0D,X        
  9E47:ORA              0D 1D 0D $0D1D          
  9E49:ORA              0D 23 C8 $8823          
  9E4A:.byte            23                
  9E4B:INY              C8                
  9E4C:ORA              01 11 ($11,X)        
  9E4E:.byte            23                
  9E4F:BNE              D0 01 ->$9E52        
  9E51:ORA              11 23 ($23),Y        
  9E52:.byte            23                
  9E53:CLD              D8                
  9E54:ORA              01 11 ($11,X)        
  9E56:.byte            23                
  9E57:CPX              E0 01 #$01           
  9E59:ORA              11 20 ($20),Y        
  9E5B:ADC              7D 93 0E $0E93,X        
  9E5E:ASL              1E 0E 1E $1E0E,X        
  9E61:ASL              0E 1E 0E $0E1E          
  9E64:ASL              1E 0E 1E $1E0E,X        
  9E67:ASL              0E 1E 0E $0E1E          
  9E6A:ASL              1E 0E 1E $1E0E,X        
  9E6D:ASL              0E 1E 0E $0E1E          
  9E6E:ASL              1E 0E 20 $200E,X        
  9E70:JSR              20 7E 93 $937E             ; -> $937E
  9E71:ROR              7E 93 0F $0F93,X        
  9E73:.byte            0F                
  9E74:.byte            1F                
  9E75:.byte            0F                
  9E76:.byte            1F                
  9E77:.byte            0F                
  9E78:.byte            1F                
  9E79:.byte            0F                
  9E7A:.byte            1F                
  9E7B:.byte            0F                
  9E7C:.byte            1F                
  9E7D:.byte            0F                
  9E7E:.byte            1F                
  9E7F:.byte            0F                
  9E80:.byte            1F                
  9E81:.byte            0F                
  9E82:.byte            1F                
  9E83:.byte            0F                
  9E84:.byte            1F                
  9E85:.byte            0F                
  9E86:.byte            23                
  9E87:.byte            CF                
  9E88:ORA              01 55 ($55,X)        
  9E8A:.byte            23                
  9E8B:.byte            D7                
  9E8C:ORA              01 55 ($55,X)        
  9E8E:.byte            23                
  9E8F:.byte            DF                
  9E90:ORA              01 55 ($55,X)        
  9E92:.byte            23                
  9E93:.byte            E7                
  9E94:ORA              01 55 ($55,X)        
  9E96:JSR              20 62 01 $0162             ; -> $0162
  9E99:.byte            14                
  9E9A:JSR              20 63 59 $5963             ; -> $5963
  9E9D:.byte            12                
  9E9E:JSR              20 7C 01 $017C             ; -> $017C
  9EA0:ORA              01 15 ($15,X)        
  9EA1:ORA              15 22 $22,X          
  9EA2:.byte            22                
  9EA3:LDX              A2 01 #$01           
  9EA5:ORA              11 22 ($22),Y        
  9EA6:.byte            22                
  9EA7:.byte            A3                
  9EA8:EOR              59 12 22 $2212,Y        
  9EAB:LDY              BC 01 13 $1301,X        
  9EAE:JSR              20 82 D1 $9182             ; -> $9182
  9EB1:ASL              16 20 $20,X          
  9EB2:JSR              20 9C D1 $919C             ; -> $919C
  9EB3:.byte            9C                
  9EB4:CMP              D1 16 ($16),Y        
  9EB5:ASL              16 00 $00,X          
  9EB6:BRK              00 23                
  9EB7:.byte            23                
  9EB8:AND              21 01 ($01,X)        
  9EBA:LDA              A1 23 ($23,X)        
  9EBC:AND              29 03 #$03           
  9EBE:LDX              A2 A3 #$A3           
  9EC0:LDY              A4 23 $23            
  9EC2:.byte            33                
  9EC3:ASL              06 A5 $A5            
  9EC4:LDA              A5 E5 $E5            
  9EC5:SBC              E5 FE $FE            
  9EC6:INC              FE D0 D0 $90D0,X        
  9EC7:BNE              D0 D0 ->$9E99        
  9EC9:LDX              A6 23 $23            
  9ECB:AND              39 06 A5 $A506,Y        
  9ECE:SBC              ED E2 E6 $A6E2          
  9ED1:DEC              DE A6 23 $23A6,X        
  9ED4:.byte            53                
  9ED5:ASL              06 A7 $A7            
  9ED7:.byte            E3                
  9ED8:INC              FE 00 D0 $9000,X        
  9ED9:BRK              00 D0                
  9EDB:TAY              A8                
  9EDC:.byte            23                
  9EDD:EOR              59 06 A7 $A706,Y        
  9EE0:BNE              D0 D0 ->$9EB2        
  9EE2:BNE              D0 D0 ->$9EB4        
  9EE4:TAY              A8                
  9EE5:.byte            23                
  9EE6:BEQ              F0 50 ->$9F38        
  9EE8:TAX              AA                
  9EE9:BRK              00 20                
  9EEB:SBC              E5 17 $17            
  9EED:BCS              B0 B1 ->$9EA0        
  9EEF:LDX              BE BF B2 $B2BF,Y        
  9EF2:.byte            B3                
  9EF3:BCS              B0 B1 ->$9EA6        
  9EF5:BRK              00 B4                
; --- data $9EF7 (12 bytes) ---
;   $9EF7: B5 B6 B7 B8 B9 B8 B9 BA BB B8 B9 BC
  9F03:LDA              BD 21 05 $0521,X        
  9F06:.byte            17                
  9F07:CPY              C0 C1 #$C1           
  9F09:DEC              CE CF C2 $82CF          
  9F0C:.byte            C3                
  9F0D:CPY              C0 C1 #$C1           
  9F0F:BRK              00 C4                
; --- data $9F11 (2 bytes) ---
;   $9F11: C5 C6
  9F13:.byte            C7                
  9F14:INY              C8                
  9F15:CMP              C9 C8 #$C8           
  9F17:CMP              C9 CA #$CA           
  9F19:.byte            CB                
  9F1A:INY              C8                
  9F1B:CMP              C9 CC #$CC           
  9F1D:CMP              CD 23 C0 $8023          
  9F20:CLI              58                
  9F21:EOR              55 21 $21,X          
  9F22:AND              21 8D ($8D,X)        
  9F23:STA              8D 06 E0 $A006          
  9F24:ASL              06 E0 $E0            
  9F26:.byte            DA                
  9F27:INC              E6 DE $DE            
  9F29:BRK              00 DA                
  9F2A:.byte            DA                
  9F2B:AND              21 CD ($CD,X)        
  9F2D:ASL              06 E0 $E0            
  9F2F:.byte            DA                
  9F30:INC              E6 DE $DE            
  9F32:BRK              00 DB                
; --- data $9F34 (4 bytes) ---
;   $9F34: 22 0D 06 DD
  9F38:DEC              DE EC E2 $A2EC,X        
  9F3B:CPX              E0 E7 #$E7           
  9F3D:.byte            23                
  9F3E:CLD              D8                
  9F3F:BVC              50 AA ->$9EEB        
  9F41:.byte            22                
  9F42:STA              85 17 $17            
  9F44:.byte            FC                
  9F45:BRK              00 D2                
; --- data $9F47 (10 bytes) ---
;   $9F47: D0 D0 D2 00 EC E7 E8 F0 DB EB
  9F51:INX              E8                
  9F52:BRK              00 EC                
; --- data $9F54 (6 bytes) ---
;   $9F54: E8 DF ED F0 DA EB
  9F5A:DEC              DE 22 C9 $8922,X        
  9F5D:ASL              0E E6 DA $9AE6          
  9F60:CMP              DD DE 00 $00DE,X        
  9F63:.byte            E2                
  9F64:.byte            E7                
  9F65:BRK              00 E7                
; --- data $9F67 (11 bytes) ---
;   $9F67: E8 EB F0 DA F2 00 20 6A 0C E5 DE
  9F72:.byte            EF                
  9F73:DEC              DE E5 00 $00E5,X        
  9F76:CMP              DD DE EC $ACDE,X        
  9F79:.byte            E2                
  9F7A:CPX              E0 E7 #$E7           
  9F7C:JSR              20 C6 01 $01C6             ; -> $01C6
  9F7F:.byte            14                
  9F80:JSR              20 C7 52 $52C7             ; -> $52C7
  9F83:.byte            12                
  9F84:JSR              20 D9 01 $01D9             ; -> $01D9
  9F87:ORA              15 20 $20,X          
  9F89:INC              E6 C9 $C9            
  9F8B:ASL              16 20 $20,X          
  9F8D:SBC              F9 C9 16 $16C9,Y        
  9F90:.byte            22                
  9F91:ASL              06 01 $01            
  9F93:ORA              11 22 ($22),Y        
  9F95:.byte            07                
  9F96:.byte            52                
  9F97:.byte            12                
  9F98:.byte            22                
  9F99:ORA              19 01 13 $1301,Y        
  9F9C:AND              21 0A ($0A,X)        
  9F9E:.byte            0B                
  9F9F:SBC              E9 E5 #$E5           
  9FA0:SBC              E5 DA $DA            
  9FA1:.byte            DA                
  9FA2:.byte            F2                
  9FA3:BRK              00 E6                
; --- data $9FA5 (2 bytes) ---
;   $9FA5: E8 DD
  9FA7:DEC              DE 00 DA $9A00,X        
  9FAA:AND              21 4A ($4A,X)        
  9FAC:.byte            0B                
  9FAD:SBC              E9 E5 #$E5           
  9FAF:.byte            DA                
  9FB0:.byte            F2                
  9FB1:BRK              00 E6                
; --- data $9FB3 (35 bytes) ---
;   $9FB3: E8 DD DE 00 DB 21 8A 0B DE DD E2 ED 00 00 E5 DE
;   $9FC3: EF DE E5 21 CA 04 DE F1 E2 ED 23 D2 44 FF 23 DD
;   $9FD3: 01 08 00
  9FD6:.byte            0F                
  9FD7:JSR              20 0F 0F $0F0F             ; -> $0F0F
  9FDA:.byte            0F                
  9FDB:ROL              2A                
  9FDC:ORA              11 20 ($20),Y        
  9FDE:.byte            0F                
  9FDF:ORA              15 0F $0F,X          
  9FE1:.byte            0F                
  9FE2:.byte            0F                
  9FE3:PLP              28                
  9FE4:.byte            0F                
  9FE5:.byte            0F                
  9FE6:.byte            0F                
  9FE7:BIT              2C 0F 0F $0F0F          
  9FE8:.byte            0F                
  9FE9:.byte            0F                
  9FEA:.byte            0F                
  9FEB:.byte            0F                
  9FEC:.byte            0F                
  9FED:.byte            0F                
  9FEE:.byte            0F                
  9FEF:.byte            0F                
  9FF0:.byte            0F                
  9FF1:.byte            0F                
  9FF2:.byte            0F                
  9FF3:.byte            0F                
  9FF4:.byte            0F                
  9FF5:.byte            0F                
  9FF6:AND              21 C8 ($C8,X)        
  9FF8:BPL              10 DC ->$9FD6        
  9FFA:INX              E8                
  9FFB:.byte            E7                
  9FFC:CPX              E0 EB #$EB           
  9FFE:.byte            DA                
  9FFF:SBC              ED EE E5 $A5EE          
  A000:INC              EE E5 DA $9AE5          
  A002:.byte            DA                
  A003:SBC              ED E2 E8 $A8E2          
  A006:.byte            E7                
  A007:CPX              EC F5 00 $00F5          
  A009:BRK              00 21                
  A00A:AND              21 CC ($CC,X)        
  A00C:ORA              09 E0 #$E0           
  A00E:.byte            DA                
  A00F:INC              E6 DE $DE            
  A010:DEC              DE 00 E8 $A800,X        
  A011:BRK              00 E8                
  A013:.byte            EF                
  A014:DEC              DE EB 00 $00EB,X        
  A017:.byte            0F                
  A018:JSR              20 20 20 $2020             ; -> $2020
  A01B:.byte            0F                
  A01C:JSR              20 20 20 $2020             ; -> $2020
  A01E:JSR              20 0F 20 $200F             ; -> $200F
  A01F:.byte            0F                
  A020:JSR              20 20 20 $2020             ; -> $2020
  A021:JSR              20 20 0F $0F20             ; -> $0F20
  A022:JSR              20 0F 20 $200F             ; -> $200F
  A023:.byte            0F                
  A024:JSR              20 20 20 $2020             ; -> $2020
  A025:JSR              20 20 0F $0F20             ; -> $0F20
  A027:.byte            0F                
  A028:JSR              20 20 20 $2020             ; -> $2020
  A02B:.byte            0F                
  A02C:JSR              20 20 20 $2020             ; -> $2020
  A02F:.byte            0F                
  A030:JSR              20 20 20 $2020             ; -> $2020
  A033:.byte            0F                
  A034:JSR              20 20 20 $2020             ; -> $2020
  A037:ORA              01 02 ($02,X)        
  A039:.byte            04                
  A03A:PHP              08                
  A03B:BPL              10 20 ->$A05D        
  A03D:RTI              40                
; --- data $A03E (1 bytes) ---
;   $A03E: 80
  A03F:.byte            47                
  A040:CPX              E0 FA #$FA           
  A042:CPX              E0 C5 #$C5           
  A044:SBC              E1 64 ($64,X)        
  A046:.byte            E2                
  A047:BRK              00 11                
  A048:ORA              11 01 ($01),Y        
  A04A:ORA              05 00 $00            
  A04C:.byte            0B                
  A04D:ORA              01 05 ($05,X)        
  A04F:BRK              00 0A                
  A050:ASL              0A                
  A051:ORA              01 05 ($05,X)        
  A053:BRK              00 06                
; --- data $A055 (6 bytes) ---
;   $A055: 01 05 00 08 01 04
  A05B:BRK              00 0A                
  A05D:.byte            04                
  A05E:ORA              05 00 $00            
  A060:.byte            0F                
  A061:.byte            02                
  A062:ORA              05 00 $00            
  A063:BRK              00 03                
  A064:.byte            03                
  A065:.byte            02                
  A066:ASL              06 00 $00            
  A068:ORA              05 02 $02            
  A06A:.byte            04                
  A06B:BRK              00 07                
  A06C:.byte            07                
  A06D:.byte            02                
  A06E:.byte            04                
  A06F:BRK              00 11                
; --- data $A071 (21 bytes) ---
;   $A071: 02 04 00 09 04 04 00 0C 01 04 00 07 01 04 00 08
;   $A081: 01 04 00 0B 01
  A086:ORA              05 00 $00            
  A088:ORA              05 01 $01            
  A08A:ORA              05 00 $00            
  A08C:ORA              0D 04 04 $0404          
  A08F:BRK              00 0D                
; --- data $A091 (1 bytes) ---
;   $A091: 02
  A092:.byte            04                
  A093:BRK              00 09                
; --- data $A095 (11 bytes) ---
;   $A095: 02 04 00 07 02 04 00 07 02 05 00
  A0A0:PHP              08                
  A0A1:.byte            02                
  A0A2:ORA              05 00 $00            
  A0A4:BPL              10 02 ->$A0A8        
  A0A6:ORA              01 00 ($00,X)        
  A0A8:.byte            17                
  A0A9:.byte            04                
  A0AA:ORA              05 00 $00            
  A0AC:.byte            0C                
  A0AD:ORA              01 04 ($04,X)        
  A0AF:BRK              00 07                
; --- data $A0B1 (6 bytes) ---
;   $A0B1: 01 04 00 12 04 05
  A0B7:BRK              00 10                
; --- data $A0B9 (24 bytes) ---
;   $A0B9: 01 04 00 08 01 07 00 0D 04 04 00 0E 01 04 00 0C
;   $A0C9: 01 01 00 13 02 05 00 06
  A0D1:.byte            02                
  A0D2:ORA              05 00 $00            
  A0D4:ORA              11 08 ($08),Y        
  A0D6:ORA              05 00 $00            
  A0D8:.byte            0C                
  A0D9:PHP              08                
  A0DA:ASL              06 00 $00            
  A0DC:ORA              09 02 #$02           
  A0DE:ORA              05 00 $00            
  A0DF:BRK              00 0E                
  A0E0:ASL              0E 04 05 $0504          
  A0E2:ORA              05 00 $00            
  A0E3:BRK              00 07                
  A0E4:.byte            07                
  A0E5:.byte            04                
  A0E6:.byte            04                
  A0E7:BRK              00 10                
  A0E8:BPL              10 02 ->$A0EC        
  A0EA:ORA              05 00 $00            
  A0EC:.byte            0B                
  A0ED:PHP              08                
  A0EE:.byte            04                
  A0EF:BRK              00 0B                
; --- data $A0F1 (5 bytes) ---
;   $A0F1: 02 05 00 0F 04
  A0F6:ASL              06 00 $00            
  A0F7:BRK              00 0B                
  A0F8:.byte            0B                
  A0F9:.byte            FF                
  A0FA:BRK              00 23                
; --- data $A0FC (3 bytes) ---
;   $A0FC: 02 05 00
  A0FF:.byte            0C                
  A100:.byte            02                
  A101:.byte            04                
  A102:BRK              00 0B                
; --- data $A104 (115 bytes) ---
;   $A104: 02 03 00 08 02 05 00 11 02 07 00 13 08 06 00 0B
;   $A114: 01 06 00 11 08 05 00 07 01 05 00 0E 08 04 00 0B
;   $A124: 01 05 00 0A 01 06 00 09 01 05 00 13 08 01 00 13
;   $A134: 08 04 00 08 08 07 00 0C 08 05 00 0A 02 05 00 0B
;   $A144: 04 04 00 06 04 06 00 0B 02 04 00 09 08 04 00 07
;   $A154: 08 05 00 0C 02 05 00 0C 04 05 00 08 04 05 00 0D
;   $A164: 02 06 00 16 08 04 00 07 08 05 00 0C 02 05 00 0D
;   $A174: 04 03 00
  A177:ORA              05 04 $04            
  A179:ASL              06 00 $00            
  A17B:ORA              11 02 ($02),Y        
  A17D:ORA              01 00 ($00,X)        
  A17F:JSR              20 02 03 $0302             ; -> $0302
  A182:BRK              00 0B                
; --- data $A184 (65 bytes) ---
;   $A184: 08 05 00 0B 01 05 00 05 01 05 00 0B 08 04 00 0E
;   $A194: 02 03 00 07 02 04 00 1F 08 04 00 0A 01 05 00 06
;   $A1A4: 01 06 00 07 01 06 00 0F 04 04 00 07 04 05 00 07
;   $A1B4: 04 06 00 10 01 06 00 0E 08 05 00 0C 01 07 00 12
;   $A1C4: FF
  A1C5:BRK              00 21                
; --- data $A1C7 (9 bytes) ---
;   $A1C7: 02 04 00 3E 08 04 00 28 08
  A1D0:ORA              05 00 $00            
  A1D2:ASL              0A                
  A1D3:ORA              01 05 ($05,X)        
  A1D5:BRK              00 0D                
; --- data $A1D7 (37 bytes) ---
;   $A1D7: 08 05 00 0E 02 06 00 19 02 03 00 08 04 04 00 19
;   $A1E7: 02 04 00 07 02 06 00 0B 04 06 00 09 02 04 00 0B
;   $A1F7: 04 05 00 0C 01
  A1FC:ORA              05 00 $00            
  A1FE:ASL              0A                
  A1FF:ORA              01 05 ($05,X)        
  A200:ORA              05 00 $00            
  A201:BRK              00 0A                
  A202:ASL              0A                
  A203:.byte            04                
  A204:ORA              01 00 ($00,X)        
  A205:BRK              00 27                
  A206:.byte            27                
  A207:.byte            02                
  A208:ORA              05 00 $00            
  A20A:ASL              06 08 $08            
  A20C:ORA              05 00 $00            
  A20E:ORA              0D 02 04 $0402          
  A211:BRK              00 0B                
; --- data $A213 (10 bytes) ---
;   $A213: 08 04 00 10 02 04 00 08 02 03
  A21D:BRK              00 11                
; --- data $A21F (3 bytes) ---
;   $A21F: 08 04 00
  A222:.byte            0B                
  A223:.byte            02                
  A224:.byte            07                
  A225:BRK              00 07                
; --- data $A227 (21 bytes) ---
;   $A227: 02 01 00 20 04 06 00 09 01 05 00 0F 08 05 00 0B
;   $A237: 01 04 00 06 01
  A23C:ORA              05 00 $00            
  A23E:ORA              0D 01 05 $0501          
  A241:BRK              00 05                
; --- data $A243 (33 bytes) ---
;   $A243: 01 06 00 11 04 06 00 0B 04 06 00 16 02 04 00 08
;   $A253: 04 07 00 0B 02 04 00 0E 02 05 00 07 02 04 00 14
;   $A263: FF
  A264:BRK              00 53                
; --- data $A266 (20 bytes) ---
;   $A266: 02 06 00 1F 08 08 00 10 02 06 00 0C 04 06 00 16
;   $A276: 02 07 00 42
  A27A:PHP              08                
  A27B:ORA              05 00 $00            
  A27D:ORA              19 02 06 $0602,Y        
  A280:BRK              00 0D                
; --- data $A282 (22 bytes) ---
;   $A282: 08 05 00 0D 01 04 00 07 01 04 00 06 01 05 00 10
;   $A292: 08 05 00 09 01 05
  A298:BRK              00 07                
; --- data $A29A (5 bytes) ---
;   $A29A: 01 01 00 60 08
  A29F:ASL              06 00 $00            
  A2A1:ASL              0A                
  A2A2:ORA              01 06 ($06,X)        
  A2A4:BRK              00 0D                
; --- data $A2A6 (3 bytes) ---
;   $A2A6: 04 04 00
  A2A9:.byte            0F                
  A2AA:ORA              01 03 ($03,X)        
  A2AC:BRK              00 06                
; --- data $A2AE (8 bytes) ---
;   $A2AE: 01 06 00 0F 08 05 00 0A
  A2B6:PHP              08                
  A2B7:.byte            02                
  A2B8:BRK              00 62                
; --- data $A2BA (6 bytes) ---
;   $A2BA: 02 06 00 0C 08 05
  A2C0:BRK              00 0A                
  A2C2:.byte            02                
  A2C3:ORA              05 00 $00            
  A2C5:.byte            2F                
  A2C6:.byte            02                
  A2C7:.byte            04                
  A2C8:BRK              00 10                
  A2C9:BPL              10 02 ->$A2CD        
  A2CB:.byte            04                
  A2CC:BRK              00 08                
  A2CD:PHP              08                
  A2CE:.byte            02                
  A2CF:.byte            04                
  A2D0:BRK              00 20                
; --- data $A2D2 (4 bytes) ---
;   $A2D2: 04 05 00 07
  A2D6:.byte            04                
  A2D7:ORA              05 00 $00            
  A2D9:ASL              0E 02 01 $0102          
  A2DC:BRK              00 5F                
  A2DD:.byte            5F                
  A2DE:.byte            04                
  A2DF:.byte            04                
  A2E0:BRK              00 0A                
; --- data $A2E2 (10 bytes) ---
;   $A2E2: 02 05 00 09 08 05 00 09 02 04
  A2EC:BRK              00 09                
  A2ED:ORA              09 08 #$08           
  A2EF:.byte            04                
  A2F0:BRK              00 0C                
  A2F1:.byte            0C                
  A2F2:.byte            02                
  A2F3:ORA              05 00 $00            
  A2F5:.byte            07                
  A2F6:.byte            02                
  A2F7:ORA              05 00 $00            
  A2F9:.byte            12                
  A2FA:.byte            04                
  A2FB:.byte            04                
  A2FC:BRK              00 07                
; --- data $A2FE (29 bytes) ---
;   $A2FE: 04 05 00 0F 01 04 00 09 04 07 00 0A 01 04 00 06
;   $A30E: 01 04 00 05 01 05 00 06 01 06 00 0B FF
  A31B:ORA              01 06 ($06,X)        
  A31D:.byte            0C                
  A31E:BPL              10 02 ->$A322        
  A31F:.byte            02                
  A320:.byte            02                
  A321:ORA              01 01 ($01,X)        
  A322:ORA              01 80 ($80,X)        
  A323:.byte            80                
  A324:RTI              40                
; --- data $A325 (13 bytes) ---
;   $A325: 80 40 00 00 00 00 00 00 00 00 00 00 00
  A332:BRK              00 00                
; --- data $A334 (22 bytes) ---
;   $A334: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A344: 00 00 00 00 00 00
  A34A:BRK              00 00                
; --- data $A34C (10 bytes) ---
;   $A34C: 00 00 00 00 00 00 00 00 00 00
  A356:BRK              00 00                
; --- data $A358 (14 bytes) ---
;   $A358: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A366:BRK              00 00                
; --- data $A368 (18 bytes) ---
;   $A368: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A378: 00 00
  A37A:BRK              00 00                
; --- data $A37C (9 bytes) ---
;   $A37C: 00 00 00 00 00 00 00 00 00
  A385:BRK              00 00                
; --- data $A387 (27 bytes) ---
;   $A387: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A397: 00 00 00 00 00 00 00 00 00 00 00
  A3A2:BRK              00 00                
; --- data $A3A4 (3 bytes) ---
;   $A3A4: 00 00 00
  A3A7:BRK              00 00                
; --- data $A3A9 (55 bytes) ---
;   $A3A9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A3B9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A3C9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A3D9: 00 00 00 00 00 00 00
  A3E0:BRK              00 00                
; --- data $A3E2 (30 bytes) ---
;   $A3E2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A3F2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A400:BRK              00 00                
  A402:BRK              00 00                
  A404:BRK              00 00                
; --- data $A406 (10 bytes) ---
;   $A406: 00 00 00 00 00 00 00 00 00 00
  A410:BRK              00 00                
; --- data $A412 (13 bytes) ---
;   $A412: 00 00 00 00 00 00 00 00 00 00 00 00 00
  A41F:BRK              00 00                
  A420:BRK              00 00                
; --- data $A422 (8 bytes) ---
;   $A422: 00 00 00 00 00 00 00 00
  A42A:BRK              00 00                
  A42C:BRK              00 00                
; --- data $A42E (5 bytes) ---
;   $A42E: 00 00 00 00 00
  A433:BRK              00 00                
; --- data $A435 (5 bytes) ---
;   $A435: 00 00 00 00 00
  A43A:BRK              00 00                
; --- data $A43C (16 bytes) ---
;   $A43C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A44C:BRK              00 00                
; --- data $A44E (2 bytes) ---
;   $A44E: 00 00
  A450:BRK              00 00                
; --- data $A452 (14 bytes) ---
;   $A452: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A460:BRK              00 00                
; --- data $A462 (65 bytes) ---
;   $A462: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A472: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A482: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A492: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A4A2: 00
  A4A3:BRK              00 00                
; --- data $A4A5 (25 bytes) ---
;   $A4A5: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A4B5: 00 00 00 00 00 00 00 00 00
  A4BE:BRK              00 00                
; --- data $A4C0 (2 bytes) ---
;   $A4C0: 00 00
  A4C2:BRK              00 00                
; --- data $A4C4 (3 bytes) ---
;   $A4C4: 00 00 00
  A4C7:BRK              00 00                
; --- data $A4C9 (31 bytes) ---
;   $A4C9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A4D9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A4E8:BRK              00 00                
; --- data $A4EA (17 bytes) ---
;   $A4EA: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A4FA: 00
  A4FB:BRK              00 00                
; --- data $A4FD (3 bytes) ---
;   $A4FD: 00 00 00
  A500:BRK              00 00                
  A502:BRK              00 00                
  A503:BRK              00 00                
; --- data $A505 (1 bytes) ---
;   $A505: 00
  A506:BRK              00 00                
  A507:BRK              00 00                
; --- data $A509 (1 bytes) ---
;   $A509: 00
  A50A:BRK              00 00                
  A50B:BRK              00 00                
  A50C:BRK              00 00                
  A50D:BRK              00 00                
  A50E:BRK              00 00                
  A50F:BRK              00 00                
; --- data $A511 (1 bytes) ---
;   $A511: 00
  A512:BRK              00 00                
  A513:BRK              00 00                
  A514:BRK              00 00                
  A515:BRK              00 00                
; --- data $A517 (3 bytes) ---
;   $A517: 00 00 00
  A51A:BRK              00 00                
  A51B:BRK              00 00                
; --- data $A51D (2 bytes) ---
;   $A51D: 00 00
  A51F:BRK              00 00                
  A520:BRK              00 00                
  A522:BRK              00 00                
; --- data $A524 (1 bytes) ---
;   $A524: 00
  A525:BRK              00 00                
; --- data $A527 (1 bytes) ---
;   $A527: 00
  A528:BRK              00 00                
; --- data $A52A (3 bytes) ---
;   $A52A: 00 00 00
  A52D:BRK              00 00                
; --- data $A52F (8 bytes) ---
;   $A52F: 00 00 00 00 00 00 00 00
  A537:BRK              00 00                
  A538:BRK              00 00                
; --- data $A53A (5 bytes) ---
;   $A53A: 00 00 00 00 00
  A53F:BRK              00 00                
  A541:BRK              00 00                
; --- data $A543 (13 bytes) ---
;   $A543: 00 00 00 00 00 00 00 00 00 00 00 00 00
  A550:BRK              00 00                
  A551:BRK              00 00                
  A552:BRK              00 00                
  A553:BRK              00 00                
; --- data $A555 (1 bytes) ---
;   $A555: 00
  A556:BRK              00 00                
  A557:BRK              00 00                
  A558:BRK              00 00                
; --- data $A55A (5 bytes) ---
;   $A55A: 00 00 00 00 00
  A55F:BRK              00 00                
  A560:BRK              00 00                
; --- data $A562 (2 bytes) ---
;   $A562: 00 00
  A564:BRK              00 00                
; --- data $A566 (4 bytes) ---
;   $A566: 00 00 00 00
  A56A:BRK              00 00                
; --- data $A56C (10 bytes) ---
;   $A56C: 00 00 00 00 00 00 00 00 00 00
  A576:BRK              00 00                
; --- data $A578 (45 bytes) ---
;   $A578: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A588: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A598: 00 00 00 00 00 00 00 00 00 00 00 00 00
  A5A5:BRK              00 00                
; --- data $A5A7 (1 bytes) ---
;   $A5A7: 00
  A5A8:BRK              00 00                
  A5AA:BRK              00 00                
; --- data $A5AC (10 bytes) ---
;   $A5AC: 00 00 00 00 00 00 00 00 00 00
  A5B6:BRK              00 00                
  A5B7:BRK              00 00                
; --- data $A5B9 (1 bytes) ---
;   $A5B9: 00
  A5BA:BRK              00 00                
  A5BB:BRK              00 00                
; --- data $A5BD (2 bytes) ---
;   $A5BD: 00 00
  A5BF:BRK              00 00                
  A5C0:BRK              00 00                
  A5C1:BRK              00 00                
  A5C2:BRK              00 00                
; --- data $A5C4 (2 bytes) ---
;   $A5C4: 00 00
  A5C6:BRK              00 00                
  A5C8:BRK              00 00                
  A5C9:BRK              00 00                
  A5CA:BRK              00 00                
; --- data $A5CC (1 bytes) ---
;   $A5CC: 00
  A5CD:BRK              00 00                
; --- data $A5CF (2 bytes) ---
;   $A5CF: 00 00
  A5D1:BRK              00 00                
; --- data $A5D3 (3 bytes) ---
;   $A5D3: 00 00 00
  A5D6:BRK              00 00                
sub_A5D7 = *  ; 3 refs
  A5D7:BRK              00 00                
; --- data $A5D9 (3 bytes) ---
;   $A5D9: 00 00 00
  A5DC:BRK              00 00                
  A5DE:BRK              00 00                
  A5DF:BRK              00 00                
; --- data $A5E1 (7 bytes) ---
;   $A5E1: 00 00 00 00 00 00 00
  A5E8:BRK              00 00                
  A5E9:BRK              00 00                
; --- data $A5EB (3 bytes) ---
;   $A5EB: 00 00 00
  A5EE:BRK              00 00                
; --- data $A5F0 (7 bytes) ---
;   $A5F0: 00 00 00 00 00 00 00
  A5F7:BRK              00 00                
  A5F9:BRK              00 00                
; --- data $A5FB (5 bytes) ---
;   $A5FB: 00 00 00 00 00
  A600:BRK              00 00                
  A602:BRK              00 00                
; --- data $A604 (1 bytes) ---
;   $A604: 00
  A605:BRK              00 00                
  A606:BRK              00 00                
  A607:BRK              00 00                
  A608:BRK              00 00                
; --- data $A60A (3 bytes) ---
;   $A60A: 00 00 00
  A60D:BRK              00 00                
  A60E:BRK              00 00                
  A60F:BRK              00 00                
  A611:BRK              00 00                
; --- data $A613 (1 bytes) ---
;   $A613: 00
  A614:BRK              00 00                
; --- data $A616 (10 bytes) ---
;   $A616: 00 00 00 00 00 00 00 00 00 00
  A620:BRK              00 00                
  A621:BRK              00 00                
  A623:BRK              00 00                
; --- data $A625 (4 bytes) ---
;   $A625: 00 00 00 00
  A629:BRK              00 00                
  A62A:BRK              00 00                
  A62B:BRK              00 00                
; --- data $A62D (1 bytes) ---
;   $A62D: 00
  A62E:BRK              00 00                
; --- data $A630 (48 bytes) ---
;   $A630: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A640: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A650: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A660:BRK              00 00                
; --- data $A662 (19 bytes) ---
;   $A662: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A672: 00 00 00
  A675:BRK              00 00                
; --- data $A677 (1 bytes) ---
;   $A677: 00
  A678:BRK              00 00                
; --- data $A67A (63 bytes) ---
;   $A67A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A68A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A69A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A6AA: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A6B9:BRK              00 00                
; --- data $A6BB (6 bytes) ---
;   $A6BB: 00 00 00 00 00 00
  A6C1:BRK              00 00                
; --- data $A6C3 (4 bytes) ---
;   $A6C3: 00 00 00 00
  A6C7:BRK              00 00                
  A6C8:BRK              00 00                
  A6C9:BRK              00 00                
  A6CA:BRK              00 00                
  A6CB:BRK              00 00                
  A6CD:BRK              00 00                
  A6CE:BRK              00 00                
  A6D0:BRK              00 00                
; --- data $A6D2 (3 bytes) ---
;   $A6D2: 00 00 00
  A6D5:BRK              00 00                
; --- data $A6D7 (3 bytes) ---
;   $A6D7: 00 00 00
  A6DA:BRK              00 00                
; --- data $A6DC (2 bytes) ---
;   $A6DC: 00 00
  A6DE:BRK              00 00                
; --- data $A6E0 (2 bytes) ---
;   $A6E0: 00 00
  A6E2:BRK              00 00                
; --- data $A6E4 (10 bytes) ---
;   $A6E4: 00 00 00 00 00 00 00 00 00 00
  A6EE:BRK              00 00                
; --- data $A6F0 (16 bytes) ---
;   $A6F0: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A700:BRK              00 00                
; --- data $A702 (4 bytes) ---
;   $A702: 00 00 00 00
  A706:BRK              00 00                
; --- data $A708 (8 bytes) ---
;   $A708: 00 00 00 00 00 00 00 00
  A710:BRK              00 00                
; --- data $A712 (17 bytes) ---
;   $A712: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A722: 00
  A723:BRK              00 00                
; --- data $A725 (4 bytes) ---
;   $A725: 00 00 00 00
  A729:BRK              00 00                
; --- data $A72B (8 bytes) ---
;   $A72B: 00 00 00 00 00 00 00 00
  A733:BRK              00 00                
; --- data $A735 (30 bytes) ---
;   $A735: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A745: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A753:BRK              00 00                
  A755:BRK              00 00                
  A757:BRK              00 00                
; --- data $A759 (17 bytes) ---
;   $A759: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A769: 00
  A76A:BRK              00 00                
; --- data $A76C (9 bytes) ---
;   $A76C: 00 00 00 00 00 00 00 00 00
  A775:BRK              00 00                
  A777:BRK              00 00                
; --- data $A779 (1 bytes) ---
;   $A779: 00
  A77A:BRK              00 00                
; --- data $A77C (100 bytes) ---
;   $A77C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A78C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A79C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A7AC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A7BC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A7CC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A7DC: 00 00 00 00
  A7E0:BRK              00 00                
  A7E2:BRK              00 00                
; --- data $A7E4 (3 bytes) ---
;   $A7E4: 00 00 00
  A7E7:BRK              00 00                
  A7E8:BRK              00 00                
; --- data $A7EA (2 bytes) ---
;   $A7EA: 00 00
  A7EC:BRK              00 00                
; --- data $A7EE (5 bytes) ---
;   $A7EE: 00 00 00 00 00
  A7F3:BRK              00 00                
; --- data $A7F5 (11 bytes) ---
;   $A7F5: 00 00 00 00 00 00 00 00 00 00 00
  A800:BRK              00 00                
  A801:BRK              00 00                
  A802:BRK              00 00                
  A803:BRK              00 00                
; --- data $A805 (2 bytes) ---
;   $A805: 00 00
  A807:BRK              00 00                
; --- data $A809 (25 bytes) ---
;   $A809: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A819: 00 00 00 00 00 00 00 00 00
  A822:BRK              00 00                
  A823:BRK              00 00                
; --- data $A825 (5 bytes) ---
;   $A825: 00 00 00 00 00
  A82A:BRK              00 00                
; --- data $A82C (7 bytes) ---
;   $A82C: 00 00 00 00 00 00 00
  A833:BRK              00 00                
; --- data $A835 (11 bytes) ---
;   $A835: 00 00 00 00 00 00 00 00 00 00 00
  A840:BRK              00 00                
; --- data $A842 (6 bytes) ---
;   $A842: 00 00 00 00 00 00
  A848:BRK              00 00                
; --- data $A84A (2 bytes) ---
;   $A84A: 00 00
  A84C:BRK              00 00                
; --- data $A84E (2 bytes) ---
;   $A84E: 00 00
  A850:BRK              00 00                
; --- data $A852 (8 bytes) ---
;   $A852: 00 00 00 00 00 00 00 00
  A85A:BRK              00 00                
; --- data $A85C (8 bytes) ---
;   $A85C: 00 00 00 00 00 00 00 00
  A864:BRK              00 00                
; --- data $A866 (2 bytes) ---
;   $A866: 00 00
  A868:BRK              00 00                
; --- data $A86A (47 bytes) ---
;   $A86A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A87A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A88A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A899:BRK              00 00                
; --- data $A89B (45 bytes) ---
;   $A89B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A8AB: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A8BB: 00 00 00 00 00 00 00 00 00 00 00 00 00
  A8C8:BRK              00 00                
; --- data $A8CA (6 bytes) ---
;   $A8CA: 00 00 00 00 00 00
  A8D0:BRK              00 00                
; --- data $A8D2 (10 bytes) ---
;   $A8D2: 00 00 00 00 00 00 00 00 00 00
  A8DC:BRK              00 00                
; --- data $A8DE (4 bytes) ---
;   $A8DE: 00 00 00 00
  A8E2:BRK              00 00                
; --- data $A8E4 (2 bytes) ---
;   $A8E4: 00 00
  A8E6:BRK              00 00                
  A8E7:BRK              00 00                
  A8E8:BRK              00 00                
; --- data $A8EA (1 bytes) ---
;   $A8EA: 00
  A8EB:BRK              00 00                
  A8EC:BRK              00 00                
; --- data $A8EE (11 bytes) ---
;   $A8EE: 00 00 00 00 00 00 00 00 00 00 00
  A8F9:BRK              00 00                
; --- data $A8FB (5 bytes) ---
;   $A8FB: 00 00 00 00 00
  A900:BRK              00 00                
  A901:BRK              00 00                
  A902:BRK              00 00                
  A903:BRK              00 00                
  A904:BRK              00 00                
  A905:BRK              00 00                
  A906:BRK              00 00                
  A907:BRK              00 00                
; --- data $A909 (2 bytes) ---
;   $A909: 00 00
  A90B:BRK              00 00                
  A90C:BRK              00 00                
  A90D:BRK              00 00                
  A90E:BRK              00 00                
  A90F:BRK              00 00                
  A910:BRK              00 00                
; --- data $A912 (3 bytes) ---
;   $A912: 00 00 00
  A915:BRK              00 00                
  A917:BRK              00 00                
  A918:BRK              00 00                
; --- data $A91A (4 bytes) ---
;   $A91A: 00 00 00 00
  A91E:BRK              00 00                
  A91F:BRK              00 00                
  A920:BRK              00 00                
; --- data $A922 (1 bytes) ---
;   $A922: 00
  A923:BRK              00 00                
; --- data $A925 (6 bytes) ---
;   $A925: 00 00 00 00 00 00
  A92B:BRK              00 00                
  A92C:BRK              00 00                
  A92D:BRK              00 00                
; --- data $A92F (4 bytes) ---
;   $A92F: 00 00 00 00
  A933:BRK              00 00                
; --- data $A935 (2 bytes) ---
;   $A935: 00 00
  A937:BRK              00 00                
  A938:BRK              00 00                
; --- data $A93A (6 bytes) ---
;   $A93A: 00 00 00 00 00 00
  A940:BRK              00 00                
; --- data $A942 (15 bytes) ---
;   $A942: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  A951:BRK              00 00                
  A953:BRK              00 00                
  A954:BRK              00 00                
; --- data $A956 (1 bytes) ---
;   $A956: 00
  A957:BRK              00 00                
; --- data $A959 (1 bytes) ---
;   $A959: 00
  A95A:BRK              00 00                
  A95B:BRK              00 00                
  A95C:BRK              00 00                
  A95D:BRK              00 00                
  A95E:BRK              00 00                
  A95F:BRK              00 00                
  A960:BRK              00 00                
; --- data $A962 (5 bytes) ---
;   $A962: 00 00 00 00 00
  A967:BRK              00 00                
  A968:BRK              00 00                
  A96A:BRK              00 00                
  A96B:BRK              00 00                
  A96C:BRK              00 00                
; --- data $A96E (8 bytes) ---
;   $A96E: 00 00 00 00 00 00 00 00
  A976:BRK              00 00                
; --- data $A978 (20 bytes) ---
;   $A978: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A988: 00 00 00 00
  A98C:BRK              00 00                
; --- data $A98E (6 bytes) ---
;   $A98E: 00 00 00 00 00 00
  A994:BRK              00 00                
; --- data $A996 (4 bytes) ---
;   $A996: 00 00 00 00
  A99A:BRK              00 00                
; --- data $A99C (20 bytes) ---
;   $A99C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $A9AC: 00 00 00 00
  A9B0:BRK              00 00                
; --- data $A9B2 (4 bytes) ---
;   $A9B2: 00 00 00 00
  A9B6:BRK              00 00                
; --- data $A9B8 (4 bytes) ---
;   $A9B8: 00 00 00 00
  A9BC:BRK              00 00                
; --- data $A9BE (2 bytes) ---
;   $A9BE: 00 00
  A9C0:BRK              00 00                
  A9C1:BRK              00 00                
  A9C2:BRK              00 00                
  A9C4:BRK              00 00                
; --- data $A9C6 (2 bytes) ---
;   $A9C6: 00 00
  A9C8:BRK              00 00                
  A9C9:BRK              00 00                
  A9CA:BRK              00 00                
  A9CB:BRK              00 00                
  A9CC:BRK              00 00                
  A9CD:BRK              00 00                
; --- data $A9CF (1 bytes) ---
;   $A9CF: 00
  A9D0:BRK              00 00                
  A9D1:BRK              00 00                
; --- data $A9D3 (2 bytes) ---
;   $A9D3: 00 00
  A9D5:BRK              00 00                
  A9D6:BRK              00 00                
; --- data $A9D8 (4 bytes) ---
;   $A9D8: 00 00 00 00
  A9DC:BRK              00 00                
; --- data $A9DE (1 bytes) ---
;   $A9DE: 00
  A9DF:BRK              00 00                
; --- data $A9E1 (7 bytes) ---
;   $A9E1: 00 00 00 00 00 00 00
  A9E8:BRK              00 00                
; --- data $A9EA (6 bytes) ---
;   $A9EA: 00 00 00 00 00 00
  A9F0:BRK              00 00                
  A9F2:BRK              00 00                
; --- data $A9F4 (3 bytes) ---
;   $A9F4: 00 00 00
  A9F7:BRK              00 00                
; --- data $A9F9 (1 bytes) ---
;   $A9F9: 00
  A9FA:BRK              00 00                
  A9FB:BRK              00 00                
; --- data $A9FD (1 bytes) ---
;   $A9FD: 00
  A9FE:BRK              00 00                
  AA00:BRK              00 00                
; --- data $AA02 (1 bytes) ---
;   $AA02: 00
  AA03:BRK              00 00                
; --- data $AA05 (5 bytes) ---
;   $AA05: 00 00 00 00 00
  AA0A:BRK              00 00                
; --- data $AA0C (11 bytes) ---
;   $AA0C: 00 00 00 00 00 00 00 00 00 00 00
  AA17:BRK              00 00                
; --- data $AA19 (7 bytes) ---
;   $AA19: 00 00 00 00 00 00 00
  AA20:BRK              00 00                
; --- data $AA22 (10 bytes) ---
;   $AA22: 00 00 00 00 00 00 00 00 00 00
  AA2C:BRK              00 00                
; --- data $AA2E (5 bytes) ---
;   $AA2E: 00 00 00 00 00
  AA33:BRK              00 00                
; --- data $AA35 (2 bytes) ---
;   $AA35: 00 00
  AA37:BRK              00 00                
; --- data $AA39 (3 bytes) ---
;   $AA39: 00 00 00
  AA3C:BRK              00 00                
; --- data $AA3E (1 bytes) ---
;   $AA3E: 00
  AA3F:BRK              00 00                
; --- data $AA41 (11 bytes) ---
;   $AA41: 00 00 00 00 00 00 00 00 00 00 00
  AA4C:BRK              00 00                
; --- data $AA4E (2 bytes) ---
;   $AA4E: 00 00
  AA50:BRK              00 00                
; --- data $AA52 (5 bytes) ---
;   $AA52: 00 00 00 00 00
  AA57:BRK              00 00                
; --- data $AA59 (7 bytes) ---
;   $AA59: 00 00 00 00 00 00 00
  AA60:BRK              00 00                
; --- data $AA62 (6 bytes) ---
;   $AA62: 00 00 00 00 00 00
  AA68:BRK              00 00                
; --- data $AA6A (4 bytes) ---
;   $AA6A: 00 00 00 00
  AA6E:BRK              00 00                
; --- data $AA70 (11 bytes) ---
;   $AA70: 00 00 00 00 00 00 00 00 00 00 00
  AA7B:BRK              00 00                
; --- data $AA7D (11 bytes) ---
;   $AA7D: 00 00 00 00 00 00 00 00 00 00 00
  AA88:BRK              00 00                
; --- data $AA8A (13 bytes) ---
;   $AA8A: 00 00 00 00 00 00 00 00 00 00 00 00 00
  AA97:BRK              00 00                
; --- data $AA99 (16 bytes) ---
;   $AA99: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  AAA9:BRK              00 00                
  AAAA:BRK              00 00                
; --- data $AAAC (3 bytes) ---
;   $AAAC: 00 00 00
  AAAF:BRK              00 00                
; --- data $AAB1 (12 bytes) ---
;   $AAB1: 00 00 00 00 00 00 00 00 00 00 00 00
  AABD:BRK              00 00                
; --- data $AABF (6 bytes) ---
;   $AABF: 00 00 00 00 00 00
  AAC5:BRK              00 00                
; --- data $AAC7 (89 bytes) ---
;   $AAC7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AAD7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AAE7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AAF7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB07: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB17: 00 00 00 00 00 00 00 00 00
  AB20:BRK              00 00                
; --- data $AB22 (174 bytes) ---
;   $AB22: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB32: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB42: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB52: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB62: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB72: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB82: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AB92: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ABA2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ABB2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ABC2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  ABD0:BRK              00 00                
; --- data $ABD2 (8 bytes) ---
;   $ABD2: 00 00 00 00 00 00 00 00
  ABDA:BRK              00 00                
  ABDB:BRK              00 00                
  ABDC:BRK              00 00                
  ABDE:BRK              00 00                
  ABE0:BRK              00 00                
; --- data $ABE2 (6 bytes) ---
;   $ABE2: 00 00 00 00 00 00
  ABE8:BRK              00 00                
; --- data $ABEA (21 bytes) ---
;   $ABEA: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ABFA: 00 00 00 00 00
  ABFF:BRK              00 00                
  AC00:BRK              00 00                
; --- data $AC02 (168 bytes) ---
;   $AC02: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC12: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC22: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC32: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC42: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC52: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC62: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC72: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC82: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AC92: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ACA2: 00 00 00 00 00 00 00 00
  ACAA:BRK              00 00                
; --- data $ACAC (50 bytes) ---
;   $ACAC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ACBC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ACCC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ACDC: 00 00
  ACDE:BRK              00 00                
; --- data $ACE0 (7 bytes) ---
;   $ACE0: 00 00 00 00 00 00 00
  ACE7:BRK              00 00                
; --- data $ACE9 (13 bytes) ---
;   $ACE9: 00 00 00 00 00 00 00 00 00 00 00 00 00
  ACF6:BRK              00 00                
; --- data $ACF8 (16 bytes) ---
;   $ACF8: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  AD08:BRK              00 00                
; --- data $AD0A (22 bytes) ---
;   $AD0A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD1A: 00 00 00 00 00 00
  AD20:BRK              00 00                
; --- data $AD22 (131 bytes) ---
;   $AD22: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD32: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD42: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD52: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD62: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD72: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD82: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AD92: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ADA2: 00 00 00
  ADA5:BRK              00 00                
; --- data $ADA7 (51 bytes) ---
;   $ADA7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ADB7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ADC7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $ADD7: 00 00 00
  ADDA:BRK              00 00                
; --- data $ADDC (3 bytes) ---
;   $ADDC: 00 00 00
  ADDF:BRK              00 00                
; --- data $ADE1 (1 bytes) ---
;   $ADE1: 00
  ADE2:BRK              00 00                
; --- data $ADE4 (13 bytes) ---
;   $ADE4: 00 00 00 00 00 00 00 00 00 00 00 00 00
  ADF1:BRK              00 00                
; --- data $ADF3 (8 bytes) ---
;   $ADF3: 00 00 00 00 00 00 00 00
  ADFB:BRK              00 00                
; --- data $ADFD (3 bytes) ---
;   $ADFD: 00 00 00
  AE00:BRK              00 00                
; --- data $AE02 (14 bytes) ---
;   $AE02: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  AE10:BRK              00 00                
; --- data $AE12 (14 bytes) ---
;   $AE12: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  AE20:BRK              00 00                
; --- data $AE22 (42 bytes) ---
;   $AE22: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AE32: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AE42: 00 00 00 00 00 00 00 00 00 00
  AE4C:BRK              00 00                
; --- data $AE4E (18 bytes) ---
;   $AE4E: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AE5E: 00 00
  AE60:BRK              00 00                
; --- data $AE62 (69 bytes) ---
;   $AE62: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AE72: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AE82: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AE92: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AEA2: 00 00 00 00 00
  AEA7:BRK              00 00                
; --- data $AEA9 (39 bytes) ---
;   $AEA9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AEB9: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AEC9: 00 00 00 00 00 00 00
  AED0:BRK              00 00                
; --- data $AED2 (27 bytes) ---
;   $AED2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AEE2: 00 00 00 00 00 00 00 00 00 00 00
  AEED:BRK              00 00                
; --- data $AEEF (33 bytes) ---
;   $AEEF: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AEFF: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF0F: 00
  AF10:BRK              00 00                
; --- data $AF12 (17 bytes) ---
;   $AF12: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF22: 00
  AF23:BRK              00 00                
; --- data $AF25 (4 bytes) ---
;   $AF25: 00 00 00 00
  AF29:BRK              00 00                
; --- data $AF2B (20 bytes) ---
;   $AF2B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF3B: 00 00 00 00
  AF3F:BRK              00 00                
; --- data $AF41 (14 bytes) ---
;   $AF41: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  AF4F:BRK              00 00                
; --- data $AF51 (68 bytes) ---
;   $AF51: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF61: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF71: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF81: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AF91: 00 00 00 00
  AF95:BRK              00 00                
; --- data $AF97 (57 bytes) ---
;   $AF97: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AFA7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AFB7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AFC7: 00 00 00 00 00 00 00 00 00
  AFD0:BRK              00 00                
; --- data $AFD2 (12 bytes) ---
;   $AFD2: 00 00 00 00 00 00 00 00 00 00 00 00
  AFDE:BRK              00 00                
  AFDF:BRK              00 00                
; --- data $AFE1 (7 bytes) ---
;   $AFE1: 00 00 00 00 00 00 00
  AFE8:BRK              00 00                
; --- data $AFEA (23 bytes) ---
;   $AFEA: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $AFFA: 00 00 00 00 00 00 00
  B001:BRK              00 00                
  B002:BRK              00 00                
  B003:BRK              00 00                
  B004:BRK              00 00                
  B006:BRK              00 00                
  B007:BRK              00 00                
  B008:BRK              00 00                
  B00A:BRK              00 00                
; --- data $B00C (1 bytes) ---
;   $B00C: 00
  B00D:BRK              00 00                
  B00E:BRK              00 00                
  B00F:BRK              00 00                
  B010:BRK              00 00                
; --- data $B012 (3 bytes) ---
;   $B012: 00 00 00
  B015:BRK              00 00                
  B017:BRK              00 00                
; --- data $B019 (5 bytes) ---
;   $B019: 00 00 00 00 00
  B01E:BRK              00 00                
  B020:BRK              00 00                
; --- data $B022 (1 bytes) ---
;   $B022: 00
  B023:BRK              00 00                
; --- data $B025 (13 bytes) ---
;   $B025: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B032:BRK              00 00                
; --- data $B034 (3 bytes) ---
;   $B034: 00 00 00
  B037:BRK              00 00                
  B038:BRK              00 00                
; --- data $B03A (8 bytes) ---
;   $B03A: 00 00 00 00 00 00 00 00
  B042:BRK              00 00                
; --- data $B044 (6 bytes) ---
;   $B044: 00 00 00 00 00 00
  B04A:BRK              00 00                
; --- data $B04C (4 bytes) ---
;   $B04C: 00 00 00 00
  B050:BRK              00 00                
  B051:BRK              00 00                
; --- data $B053 (1 bytes) ---
;   $B053: 00
  B054:BRK              00 00                
; --- data $B056 (12 bytes) ---
;   $B056: 00 00 00 00 00 00 00 00 00 00 00 00
  B062:BRK              00 00                
; --- data $B064 (7 bytes) ---
;   $B064: 00 00 00 00 00 00 00
  B06B:BRK              00 00                
; --- data $B06D (11 bytes) ---
;   $B06D: 00 00 00 00 00 00 00 00 00 00 00
  B078:BRK              00 00                
; --- data $B07A (7 bytes) ---
;   $B07A: 00 00 00 00 00 00 00
  B081:BRK              00 00                
; --- data $B083 (5 bytes) ---
;   $B083: 00 00 00 00 00
  B088:BRK              00 00                
; --- data $B08A (3 bytes) ---
;   $B08A: 00 00 00
  B08D:BRK              00 00                
; --- data $B08F (26 bytes) ---
;   $B08F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B09F: 00 00 00 00 00 00 00 00 00 00
  B0A9:BRK              00 00                
; --- data $B0AB (8 bytes) ---
;   $B0AB: 00 00 00 00 00 00 00 00
  B0B3:BRK              00 00                
; --- data $B0B5 (19 bytes) ---
;   $B0B5: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B0C5: 00 00 00
  B0C8:BRK              00 00                
  B0CA:BRK              00 00                
  B0CB:BRK              00 00                
; --- data $B0CD (1 bytes) ---
;   $B0CD: 00
  B0CE:BRK              00 00                
; --- data $B0D0 (24 bytes) ---
;   $B0D0: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B0E0: 00 00 00 00 00 00 00 00
  B0E8:BRK              00 00                
; --- data $B0EA (1 bytes) ---
;   $B0EA: 00
  B0EB:BRK              00 00                
  B0ED:BRK              00 00                
; --- data $B0EF (1 bytes) ---
;   $B0EF: 00
  B0F0:BRK              00 00                
; --- data $B0F2 (8 bytes) ---
;   $B0F2: 00 00 00 00 00 00 00 00
  B0FA:BRK              00 00                
  B0FB:BRK              00 00                
  B0FC:BRK              00 00                
  B0FD:BRK              00 00                
  B0FE:BRK              00 00                
  B0FF:BRK              00 00                
  B100:BRK              00 00                
  B102:BRK              00 00                
; --- data $B104 (3 bytes) ---
;   $B104: 00 00 00
  B107:BRK              00 00                
  B109:BRK              00 00                
; --- data $B10B (5 bytes) ---
;   $B10B: 00 00 00 00 00
  B110:BRK              00 00                
; --- data $B112 (1 bytes) ---
;   $B112: 00
  B113:BRK              00 00                
; --- data $B115 (10 bytes) ---
;   $B115: 00 00 00 00 00 00 00 00 00 00
  B11F:BRK              00 00                
; --- data $B121 (7 bytes) ---
;   $B121: 00 00 00 00 00 00 00
  B128:BRK              00 00                
; --- data $B12A (22 bytes) ---
;   $B12A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B13A: 00 00 00 00 00 00
  B140:BRK              00 00                
; --- data $B142 (15 bytes) ---
;   $B142: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B151:BRK              00 00                
; --- data $B153 (35 bytes) ---
;   $B153: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B163: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B173: 00 00 00
  B176:BRK              00 00                
; --- data $B178 (56 bytes) ---
;   $B178: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B188: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B198: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B1A8: 00 00 00 00 00 00 00 00
  B1B0:BRK              00 00                
; --- data $B1B2 (19 bytes) ---
;   $B1B2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B1C2: 00 00 00
  B1C5:BRK              00 00                
; --- data $B1C7 (22 bytes) ---
;   $B1C7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B1D7: 00 00 00 00 00 00
  B1DD:BRK              00 00                
  B1DE:BRK              00 00                
; --- data $B1E0 (29 bytes) ---
;   $B1E0: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B1F0: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B1FD:BRK              00 00                
; --- data $B1FF (170 bytes) ---
;   $B1FF: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B20F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B21F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B22F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B23F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B24F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B25F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B26F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B27F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B28F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B29F: 00 00 00 00 00 00 00 00 00 00
  B2A9:BRK              00 00                
; --- data $B2AB (20 bytes) ---
;   $B2AB: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B2BB: 00 00 00 00
  B2BF:BRK              00 00                
; --- data $B2C1 (17 bytes) ---
;   $B2C1: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B2D1: 00
  B2D2:BRK              00 00                
; --- data $B2D4 (6 bytes) ---
;   $B2D4: 00 00 00 00 00 00
  B2DA:BRK              00 00                
  B2DB:BRK              00 00                
; --- data $B2DD (35 bytes) ---
;   $B2DD: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B2ED: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B2FD: 00 00 00
  B300:BRK              00 00                
; --- data $B302 (14 bytes) ---
;   $B302: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B310:BRK              00 00                
; --- data $B312 (40 bytes) ---
;   $B312: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B322: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B332: 00 00 00 00 00 00 00 00
  B33A:BRK              00 00                
; --- data $B33C (118 bytes) ---
;   $B33C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B34C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B35C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B36C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B37C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B38C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B39C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B3AC: 00 00 00 00 00 00
  B3B2:BRK              00 00                
; --- data $B3B4 (47 bytes) ---
;   $B3B4: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B3C4: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B3D4: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B3E3:BRK              00 00                
; --- data $B3E5 (20 bytes) ---
;   $B3E5: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B3F5: 00 00 00 00
  B3F9:BRK              00 00                
; --- data $B3FB (5 bytes) ---
;   $B3FB: 00 00 00 00 00
sub_B400 = *  ; 1 refs
  B400:BRK              00 00                
; --- data $B402 (7 bytes) ---
;   $B402: 00 00 00 00 00 00 00
  B409:BRK              00 00                
; --- data $B40B (158 bytes) ---
;   $B40B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B41B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B42B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B43B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B44B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B45B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B46B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B47B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B48B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B49B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B4A9:BRK              00 00                
; --- data $B4AB (26 bytes) ---
;   $B4AB: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B4BB: 00 00 00 00 00 00 00 00 00 00
  B4C5:BRK              00 00                
; --- data $B4C7 (9 bytes) ---
;   $B4C7: 00 00 00 00 00 00 00 00 00
  B4D0:BRK              00 00                
; --- data $B4D2 (34 bytes) ---
;   $B4D2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B4E2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B4F2: 00 00
  B4F4:BRK              00 00                
; --- data $B4F6 (6 bytes) ---
;   $B4F6: 00 00 00 00 00 00
  B4FC:BRK              00 00                
; --- data $B4FE (2 bytes) ---
;   $B4FE: 00 00
  B500:BRK              00 00                
; --- data $B502 (5 bytes) ---
;   $B502: 00 00 00 00 00
  B507:BRK              00 00                
; --- data $B509 (7 bytes) ---
;   $B509: 00 00 00 00 00 00 00
  B510:BRK              00 00                
; --- data $B512 (14 bytes) ---
;   $B512: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B520:BRK              00 00                
; --- data $B522 (7 bytes) ---
;   $B522: 00 00 00 00 00 00 00
  B529:BRK              00 00                
; --- data $B52B (101 bytes) ---
;   $B52B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B53B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B54B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B55B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B56B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B57B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B58B: 00 00 00 00 00
  B590:BRK              00 00                
; --- data $B592 (21 bytes) ---
;   $B592: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B5A2: 00 00 00 00 00
  B5A7:BRK              00 00                
; --- data $B5A9 (11 bytes) ---
;   $B5A9: 00 00 00 00 00 00 00 00 00 00 00
  B5B4:BRK              00 00                
; --- data $B5B6 (38 bytes) ---
;   $B5B6: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B5C6: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B5D6: 00 00 00 00 00 00
  B5DC:BRK              00 00                
; --- data $B5DE (14 bytes) ---
;   $B5DE: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B5EC:BRK              00 00                
; --- data $B5EE (24 bytes) ---
;   $B5EE: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B5FE: 00 00 00 00 00 00 00 00
  B606:BRK              00 00                
; --- data $B608 (18 bytes) ---
;   $B608: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B618: 00 00
  B61A:BRK              00 00                
; --- data $B61C (22 bytes) ---
;   $B61C: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B62C: 00 00 00 00 00 00
  B632:BRK              00 00                
; --- data $B634 (14 bytes) ---
;   $B634: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B642:BRK              00 00                
; --- data $B644 (65 bytes) ---
;   $B644: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B654: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B664: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B674: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B684: 00
  B685:BRK              00 00                
  B686:BRK              00 00                
; --- data $B688 (29 bytes) ---
;   $B688: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B698: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B6A5:BRK              00 00                
; --- data $B6A7 (1 bytes) ---
;   $B6A7: 00
  B6A8:BRK              00 00                
  B6A9:BRK              00 00                
; --- data $B6AB (10 bytes) ---
;   $B6AB: 00 00 00 00 00 00 00 00 00 00
  B6B5:BRK              00 00                
; --- data $B6B7 (33 bytes) ---
;   $B6B7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B6C7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B6D7: 00
  B6D8:BRK              00 00                
; --- data $B6DA (12 bytes) ---
;   $B6DA: 00 00 00 00 00 00 00 00 00 00 00 00
  B6E6:BRK              00 00                
; --- data $B6E8 (27 bytes) ---
;   $B6E8: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B6F8: 00 00 00 00 00 00 00 00 00 00 00
  B703:BRK              00 00                
; --- data $B705 (11 bytes) ---
;   $B705: 00 00 00 00 00 00 00 00 00 00 00
  B710:BRK              00 00                
; --- data $B712 (14 bytes) ---
;   $B712: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B720:BRK              00 00                
; --- data $B722 (4 bytes) ---
;   $B722: 00 00 00 00
  B726:BRK              00 00                
; --- data $B728 (86 bytes) ---
;   $B728: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B738: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B748: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B758: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B768: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B778: 00 00 00 00 00 00
  B77E:BRK              00 00                
; --- data $B780 (5 bytes) ---
;   $B780: 00 00 00 00 00
  B785:BRK              00 00                
  B786:BRK              00 00                
; --- data $B788 (29 bytes) ---
;   $B788: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B798: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B7A5:BRK              00 00                
; --- data $B7A7 (2 bytes) ---
;   $B7A7: 00 00
  B7A9:BRK              00 00                
; --- data $B7AB (11 bytes) ---
;   $B7AB: 00 00 00 00 00 00 00 00 00 00 00
  B7B6:BRK              00 00                
; --- data $B7B8 (13 bytes) ---
;   $B7B8: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B7C5:BRK              00 00                
; --- data $B7C7 (9 bytes) ---
;   $B7C7: 00 00 00 00 00 00 00 00 00
  B7D0:BRK              00 00                
; --- data $B7D2 (46 bytes) ---
;   $B7D2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B7E2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B7F2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B800:BRK              00 00                
; --- data $B802 (2 bytes) ---
;   $B802: 00 00
  B804:BRK              00 00                
; --- data $B806 (10 bytes) ---
;   $B806: 00 00 00 00 00 00 00 00 00 00
  B810:BRK              00 00                
; --- data $B812 (20 bytes) ---
;   $B812: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B822: 00 00 00 00
  B826:BRK              00 00                
; --- data $B828 (93 bytes) ---
;   $B828: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B838: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B848: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B858: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B868: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B878: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B885:BRK              00 00                
  B886:BRK              00 00                
; --- data $B888 (4 bytes) ---
;   $B888: 00 00 00 00
  B88C:BRK              00 00                
; --- data $B88E (23 bytes) ---
;   $B88E: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B89E: 00 00 00 00 00 00 00
  B8A5:BRK              00 00                
; --- data $B8A7 (10 bytes) ---
;   $B8A7: 00 00 00 00 00 00 00 00 00 00
  B8B1:BRK              00 00                
; --- data $B8B3 (4 bytes) ---
;   $B8B3: 00 00 00 00
  B8B7:BRK              00 00                
  B8B9:BRK              00 00                
  B8BB:BRK              00 00                
; --- data $B8BD (12 bytes) ---
;   $B8BD: 00 00 00 00 00 00 00 00 00 00 00 00
  B8C9:BRK              00 00                
; --- data $B8CB (5 bytes) ---
;   $B8CB: 00 00 00 00 00
  B8D0:BRK              00 00                
; --- data $B8D2 (38 bytes) ---
;   $B8D2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B8E2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B8F2: 00 00 00 00 00 00
  B8F8:BRK              00 00                
; --- data $B8FA (38 bytes) ---
;   $B8FA: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B90A: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B91A: 00 00 00 00 00 00
  B920:BRK              00 00                
; --- data $B922 (4 bytes) ---
;   $B922: 00 00 00 00
  B926:BRK              00 00                
; --- data $B928 (16 bytes) ---
;   $B928: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B938:BRK              00 00                
; --- data $B93A (6 bytes) ---
;   $B93A: 00 00 00 00 00 00
  B940:BRK              00 00                
; --- data $B942 (30 bytes) ---
;   $B942: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B952: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  B960:BRK              00 00                
  B961:BRK              00 00                
; --- data $B963 (34 bytes) ---
;   $B963: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B973: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B983: 00 00
  B985:BRK              00 00                
; --- data $B987 (1 bytes) ---
;   $B987: 00
  B988:BRK              00 00                
; --- data $B98A (6 bytes) ---
;   $B98A: 00 00 00 00 00 00
  B990:BRK              00 00                
; --- data $B992 (19 bytes) ---
;   $B992: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B9A2: 00 00 00
  B9A5:BRK              00 00                
; --- data $B9A7 (1 bytes) ---
;   $B9A7: 00
  B9A8:BRK              00 00                
; --- data $B9AA (13 bytes) ---
;   $B9AA: 00 00 00 00 00 00 00 00 00 00 00 00 00
  B9B7:BRK              00 00                
  B9B8:BRK              00 00                
; --- data $B9BA (11 bytes) ---
;   $B9BA: 00 00 00 00 00 00 00 00 00 00 00
  B9C5:BRK              00 00                
; --- data $B9C7 (1 bytes) ---
;   $B9C7: 00
  B9C8:BRK              00 00                
; --- data $B9CA (1 bytes) ---
;   $B9CA: 00
  B9CB:BRK              00 00                
; --- data $B9CD (3 bytes) ---
;   $B9CD: 00 00 00
  B9D0:BRK              00 00                
; --- data $B9D2 (39 bytes) ---
;   $B9D2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B9E2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $B9F2: 00 00 00 00 00 00 00
  B9F9:BRK              00 00                
; --- data $B9FB (10 bytes) ---
;   $B9FB: 00 00 00 00 00 00 00 00 00 00
  BA05:BRK              00 00                
; --- data $BA07 (31 bytes) ---
;   $BA07: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BA17: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BA26:BRK              00 00                
; --- data $BA28 (9 bytes) ---
;   $BA28: 00 00 00 00 00 00 00 00 00
  BA31:BRK              00 00                
; --- data $BA33 (25 bytes) ---
;   $BA33: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BA43: 00 00 00 00 00 00 00 00 00
  BA4C:BRK              00 00                
; --- data $BA4E (8 bytes) ---
;   $BA4E: 00 00 00 00 00 00 00 00
  BA56:BRK              00 00                
; --- data $BA58 (14 bytes) ---
;   $BA58: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BA66:BRK              00 00                
; --- data $BA68 (29 bytes) ---
;   $BA68: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BA78: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BA85:BRK              00 00                
  BA86:BRK              00 00                
; --- data $BA88 (15 bytes) ---
;   $BA88: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BA97:BRK              00 00                
; --- data $BA99 (6 bytes) ---
;   $BA99: 00 00 00 00 00 00
  BA9F:BRK              00 00                
; --- data $BAA1 (4 bytes) ---
;   $BAA1: 00 00 00 00
  BAA5:BRK              00 00                
; --- data $BAA7 (18 bytes) ---
;   $BAA7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BAB7: 00 00
  BAB9:BRK              00 00                
; --- data $BABB (13 bytes) ---
;   $BABB: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BAC8:BRK              00 00                
; --- data $BACA (6 bytes) ---
;   $BACA: 00 00 00 00 00 00
  BAD0:BRK              00 00                
; --- data $BAD2 (14 bytes) ---
;   $BAD2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BAE0:BRK              00 00                
; --- data $BAE2 (68 bytes) ---
;   $BAE2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BAF2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB02: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB12: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB22: 00 00 00 00
  BB26:BRK              00 00                
; --- data $BB28 (1 bytes) ---
;   $BB28: 00
  BB29:BRK              00 00                
; --- data $BB2B (27 bytes) ---
;   $BB2B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB3B: 00 00 00 00 00 00 00 00 00 00 00
  BB46:BRK              00 00                
; --- data $BB48 (61 bytes) ---
;   $BB48: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB58: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB68: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB78: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BB85:BRK              00 00                
; --- data $BB87 (21 bytes) ---
;   $BB87: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BB97: 00 00 00 00 00
  BB9C:BRK              00 00                
; --- data $BB9E (7 bytes) ---
;   $BB9E: 00 00 00 00 00 00 00
  BBA5:BRK              00 00                
; --- data $BBA7 (19 bytes) ---
;   $BBA7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BBB7: 00 00 00
  BBBA:BRK              00 00                
; --- data $BBBC (42 bytes) ---
;   $BBBC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BBCC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BBDC: 00 00 00 00 00 00 00 00 00 00
  BBE6:BRK              00 00                
; --- data $BBE8 (8 bytes) ---
;   $BBE8: 00 00 00 00 00 00 00 00
  BBF0:BRK              00 00                
; --- data $BBF2 (14 bytes) ---
;   $BBF2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BC00:BRK              00 00                
  BC01:BRK              00 00                
; --- data $BC03 (1 bytes) ---
;   $BC03: 00
  BC04:BRK              00 00                
; --- data $BC06 (17 bytes) ---
;   $BC06: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BC16: 00
  BC17:BRK              00 00                
; --- data $BC19 (7 bytes) ---
;   $BC19: 00 00 00 00 00 00 00
  BC20:BRK              00 00                
  BC22:BRK              00 00                
; --- data $BC24 (5 bytes) ---
;   $BC24: 00 00 00 00 00
  BC29:BRK              00 00                
; --- data $BC2B (25 bytes) ---
;   $BC2B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BC3B: 00 00 00 00 00 00 00 00 00
  BC44:BRK              00 00                
; --- data $BC46 (32 bytes) ---
;   $BC46: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BC56: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BC66:BRK              00 00                
; --- data $BC68 (29 bytes) ---
;   $BC68: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BC78: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BC85:BRK              00 00                
; --- data $BC87 (35 bytes) ---
;   $BC87: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BC97: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BCA7: 00 00 00
  BCAA:BRK              00 00                
; --- data $BCAC (13 bytes) ---
;   $BCAC: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BCB9:BRK              00 00                
; --- data $BCBB (10 bytes) ---
;   $BCBB: 00 00 00 00 00 00 00 00 00 00
  BCC5:BRK              00 00                
; --- data $BCC7 (10 bytes) ---
;   $BCC7: 00 00 00 00 00 00 00 00 00 00
  BCD1:BRK              00 00                
  BCD2:BRK              00 00                
; --- data $BCD4 (17 bytes) ---
;   $BCD4: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BCE4: 00
  BCE5:BRK              00 00                
; --- data $BCE7 (13 bytes) ---
;   $BCE7: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BCF4:BRK              00 00                
; --- data $BCF6 (6 bytes) ---
;   $BCF6: 00 00 00 00 00 00
  BCFC:BRK              00 00                
; --- data $BCFE (2 bytes) ---
;   $BCFE: 00 00
  BD00:BRK              00 00                
  BD01:BRK              00 00                
; --- data $BD03 (4 bytes) ---
;   $BD03: 00 00 00 00
  BD07:BRK              00 00                
; --- data $BD09 (1 bytes) ---
;   $BD09: 00
  BD0A:BRK              00 00                
; --- data $BD0C (5 bytes) ---
;   $BD0C: 00 00 00 00 00
  BD11:BRK              00 00                
; --- data $BD13 (12 bytes) ---
;   $BD13: 00 00 00 00 00 00 00 00 00 00 00 00
  BD1F:BRK              00 00                
; --- data $BD21 (6 bytes) ---
;   $BD21: 00 00 00 00 00 00
  BD27:BRK              00 00                
; --- data $BD29 (23 bytes) ---
;   $BD29: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BD39: 00 00 00 00 00 00 00
  BD40:BRK              00 00                
; --- data $BD42 (51 bytes) ---
;   $BD42: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BD52: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BD62: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BD72: 00 00 00
  BD75:BRK              00 00                
; --- data $BD77 (14 bytes) ---
;   $BD77: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BD85:BRK              00 00                
; --- data $BD87 (35 bytes) ---
;   $BD87: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BD97: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BDA7: 00 00 00
  BDAA:BRK              00 00                
; --- data $BDAC (2 bytes) ---
;   $BDAC: 00 00
  BDAE:BRK              00 00                
; --- data $BDB0 (12 bytes) ---
;   $BDB0: 00 00 00 00 00 00 00 00 00 00 00 00
  BDBC:BRK              00 00                
; --- data $BDBE (2 bytes) ---
;   $BDBE: 00 00
  BDC0:BRK              00 00                
  BDC2:BRK              00 00                
  BDC3:BRK              00 00                
  BDC4:BRK              00 00                
  BDC5:BRK              00 00                
; --- data $BDC7 (7 bytes) ---
;   $BDC7: 00 00 00 00 00 00 00
  BDCE:BRK              00 00                
  BDD0:BRK              00 00                
; --- data $BDD2 (19 bytes) ---
;   $BDD2: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BDE2: 00 00 00
  BDE5:BRK              00 00                
; --- data $BDE7 (17 bytes) ---
;   $BDE7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BDF7: 00
  BDF8:BRK              00 00                
; --- data $BDFA (6 bytes) ---
;   $BDFA: 00 00 00 00 00 00
  BE00:BRK              00 00                
; --- data $BE02 (4 bytes) ---
;   $BE02: 00 00 00 00
  BE06:BRK              00 00                
  BE07:BRK              00 00                
; --- data $BE09 (20 bytes) ---
;   $BE09: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE19: 00 00 00 00
  BE1D:BRK              00 00                
; --- data $BE1F (102 bytes) ---
;   $BE1F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE2F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE3F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE4F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE5F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE6F: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE7F: 00 00 00 00 00 00
  BE85:BRK              00 00                
; --- data $BE87 (42 bytes) ---
;   $BE87: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BE97: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BEA7: 00 00 00 00 00 00 00 00 00 00
  BEB1:BRK              00 00                
; --- data $BEB3 (17 bytes) ---
;   $BEB3: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BEC3: 00
  BEC4:BRK              00 00                
; --- data $BEC6 (29 bytes) ---
;   $BEC6: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BED6: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BEE3:BRK              00 00                
  BEE5:BRK              00 00                
; --- data $BEE7 (25 bytes) ---
;   $BEE7: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BEF7: 00 00 00 00 00 00 00 00 00
  BF00:BRK              00 00                
; --- data $BF02 (9 bytes) ---
;   $BF02: 00 00 00 00 00 00 00 00 00
  BF0B:BRK              00 00                
; --- data $BF0D (3 bytes) ---
;   $BF0D: 00 00 00
  BF10:BRK              00 00                
  BF12:BRK              00 00                
  BF14:BRK              00 00                
; --- data $BF16 (13 bytes) ---
;   $BF16: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BF23:BRK              00 00                
; --- data $BF25 (31 bytes) ---
;   $BF25: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BF35: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BF44:BRK              00 00                
; --- data $BF46 (3 bytes) ---
;   $BF46: 00 00 00
  BF49:BRK              00 00                
; --- data $BF4B (57 bytes) ---
;   $BF4B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BF5B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BF6B: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BF7B: 00 00 00 00 00 00 00 00 00
  BF84:BRK              00 00                
  BF85:BRK              00 00                
; --- data $BF87 (30 bytes) ---
;   $BF87: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BF97: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
  BFA5:BRK              00 00                
; --- data $BFA7 (3 bytes) ---
;   $BFA7: 00 00 00
  BFAA:BRK              00 00                
; --- data $BFAC (18 bytes) ---
;   $BFAC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BFBC: 00 00
  BFBE:BRK              00 00                
; --- data $BFC0 (9 bytes) ---
;   $BFC0: 00 00 00 00 00 00 00 00 00
  BFC9:BRK              00 00                
  BFCA:BRK              00 00                
; --- data $BFCC (45 bytes) ---
;   $BFCC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BFDC: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
;   $BFEC: 00 00 00 00 00 00 00 00 00 00 00 00 00
  BFF9:BRK              00 F3                
; --- data $BFFB (4 bytes) ---
;   $BFFB: D1 55 C6 31
  BFFF:.byte            D2                
