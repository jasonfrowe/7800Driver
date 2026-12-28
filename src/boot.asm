; ===========================================================================
; What's needed once, when the power comes on, and (two players) the text for a new screen: it makes the lists of display lists, and copies the font and the row loop to RAM. It's in
; bank 6, after the title's letters, to leave room at $C000: START switches the bank in, with the display off. Nothing here can be used while there's a picture,
; by the program or by MARIA.
; ===========================================================================

    SUBROUTINE
display_init
    ; the font, and the title
    lda #<font_rom
    sta tp
    lda #>font_rom
    sta tp+1
    lda #>FONTRAM
    sta sp+1
    sta CHARBASE
    lda #0
    sta sp
    ldx #8
    jsr copy_pages
    ; the lists of lists
    if TWO == 0
    ldx #DLLROWS-1
.t
    lda dll_top,x
    sta dll0,x
    sta dll1,x
    dex
    bpl .t
    ldx #0
    ldy #63
.rows
    lda #$01                ; two lines
    pha
    tya
    lsr
    pla
    bcc .even
    ora #$80
.even
    sta dll0+DLLROWS,x
    eor #$80
    sta dll1+DLLROWS,x
    lda row_hi,y
    sta dll0+DLLROWS+1,x
    lda row_hi+64,y
    sta dll1+DLLROWS+1,x
    lda row_full,y
    sec
    sbc #28
    sta dll0+DLLROWS+2,x
    sta dll1+DLLROWS+2,x
    inx
    inx
    inx
    dey
    bpl .rows
    lda #$81                ; both have one on the top row, for the last of the sky
    sta dll1+DLLROWS
    ldx #5
.b
    lda dll_bottom,x
    sta dll0+DLLROWS+192,x
    sta dll1+DLLROWS+192,x
    dex
    bpl .b
    else
    jsr dll_two
    lda #VERSUS             ; player against player, until PAUSE says something else
    sta hard
    endif
    ldx #ROWLOOP_LEN-1
.rl
    lda rowloop_rom,x
    sta rowloop,x
    dex
    cpx #$FF
    bne .rl
    lda #$FF
    sta rowdli
    sta rowdli+1
    ; the text's
    ldx #71
.d
    lda text_dl,x
    sta textdl,x
    dex
    bpl .d
    if TWO == 0
    ldx #23
.h
    lda hud_dl,x
    sta huddl,x
    dex
    bpl .h
    endif
    rts

    if TWO == 0
dll_top
    .byte $09,>emptydl,<emptydl
    .byte $07,>huddl,<huddl
    .byte $07,>[huddl+12],<[huddl+12]
    .byte $01,>emptydl,<emptydl
    .byte $87,>textdl,<textdl
    .byte $07,>[textdl+12],<[textdl+12]
    .byte $87,>[textdl+24],<[textdl+24]
    .byte $07,>[textdl+36],<[textdl+36]
    .byte $87,>[textdl+48],<[textdl+48]
    .byte $07,>[textdl+60],<[textdl+60]
    .byte $8F,>emptydl,<emptydl
    .byte $8B,>emptydl,<emptydl
dll_bottom
    .byte $8A,>emptydl,<emptydl
    .byte $0F,>emptydl,<emptydl
    endif

    MAC TEXTROW             ; 40 characters, palette 7. {2}: $60, or 0 for none
    .byte <[{1}],{2},>[{1}],$E0|12,0
    .byte <[{1}+20],$60,>[{1}+20],$E0|12,80
    .byte 0,0
    ENDM
text_dl
    if TWO
    TEXTROW txt,$60
    TEXTROW txt+40,$60
    TEXTROW txt+80,$60
    TEXTROW txt+120,$60
    TEXTROW txt+160,$60
    TEXTROW txt+200,0
    else
    TEXTROW txt,0
    TEXTROW txt+40,0
    TEXTROW txt+80,0
    TEXTROW txt+120,0
    TEXTROW txt+160,0
    TEXTROW txt+200,0
hud_dl
    TEXTROW hudtext,$60
    TEXTROW hudtext+40,$60
    endif

    if TWO
; dll_two: the two lists of lists
    SUBROUTINE
dll_two
    ldx #0
    stx t1                  ; the buffer
.buf
    ldy #0
.top
    lda two_top,y
    jsr .put
    iny
    cpy #7*3
    bne .top
    ldy #63
    jsr .rows               ; 63 to 32
    tya
    pha
    ldy #0
    lda t1
    bne .m1
    jsr .black
    lda #$01
    jsr .blank
.m0
    lda #$83
    jsr .blank
    iny
    cpy #7
    bne .m0
    beq .mid
.m1
    jsr .black
.m2
    lda #$83
    jsr .blank
    iny
    cpy #7
    bne .m2
    lda #$81
    jsr .blank
.mid
    pla
    tay
    jsr .rows               ; 31 to 0
    ldy #0
.bot
    lda two_bottom,y
    jsr .put
    iny
    cpy #4*3
    bne .bot
    ldx #0
    inc t1
    lda t1
    cmp #2
    bne .buf
    lda #$81                ; both have one on the top row, for the last of the sky
    sta dll1+DLLROWS
    lda #$FF
    ldx #3
.f
    sta rowdl2,x
    dex
    bpl .f
    rts

.rows
    tya                     ; an interrupt on odd rows, and in the other buffer on even ones
    eor t1
    lsr
    lda #$01
    bcc .even
    ora #$80
.even
    jsr .put
    tya
    ldx t1
    beq .r0
    ora #64
.r0
    sta t2
    ldx t3
    tya
    pha
    ldy t2
    lda row_hi,y
    jsr .put
    lda row_full,y
    sec
    sbc #28
    jsr .put
    pla
    tay
    dey
    cpy #255
    beq .rx
    cpy #31
    bne .rows
.rx
    rts

.black                      ; the two lines between the halves
    lda #$81
    jsr .put
    lda #>blackdl
    jsr .put
    lda #<blackdl
    jmp .put
.blank                      ; a zone with nothing in it: A
    jsr .put
    lda #>emptydl
    jsr .put
    lda #<emptydl
.put                        ; A at X in the list, and X on
    stx t3
    pha
    lda t1
    beq .p0
    pla
    sta dll1,x
    inx
    stx t3
    rts
.p0
    pla
    sta dll0,x
    inx
    stx t3
    rts

; 243 lines: 10 blank, 8 + 8 of text, 30 of sky, 64 of road; 2 black and 30 of sky, 64 of road, 8 + 8 of text, 11 blank
two_top
    .byte $09,>emptydl,<emptydl
    .byte $07,>textdl,<textdl
    .byte $07,>[textdl+12],<[textdl+12]
    .byte $87,>emptydl,<emptydl
    .byte $87,>emptydl,<emptydl
    .byte $87,>emptydl,<emptydl
    .byte $85,>emptydl,<emptydl
two_bottom
    .byte $87,>[textdl+24],<[textdl+24]
    .byte $07,>[textdl+36],<[textdl+36]
    .byte $0A,>emptydl,<emptydl
    .byte $0F,>emptydl,<emptydl

; huds6: the four rows of text, on a black screen: a race's, the title's, or for who's won the match
    SUBROUTINE
huds6
    ldx #0
    txa
.z
    sta txt,x
    inx
    cpx #240
    bne .z
    sta msg_t
    ldx state
    beq .title
    INK INK1
    ldx #0
.p
    lda .rows,x             ; PLAYER 1, KM/H, and the same below
    jsr text_at
    lda .what,x
    ldy .what_h,x
    jsr print
    inx
    cpx #4
    bne .p
    INK INK2
    lda #<[txt+T_HUD+8]
    jsr text_at
    lda #1
    jsr digit
    lda #<[txt+T_HUD2+8]
    jsr text_at
    lda #2
    jsr digit
    jmp stars
.rows   .byte <[txt+T_HUD+1],<[txt+T_HUD2+1],<[txt+T_HUD+35],<[txt+T_HUD2+35]
.what   .byte <s_p,<s_p,<s_kmh,<s_kmh
.what_h .byte >s_p,>s_p,>s_kmh,>s_kmh

.title                      ; big letters, two rows of 32 of the font's last 64 cells
    ldx #31
.c
    txa
    ora #192
    sta txt+T_HUD+4,x
    ora #32
    sta txt+T_MSG+4,x
    dex
    bpl .c
    INK INK2
    ldy #0                  ; 7800 DRIVER
    ldx champ
    beq .big
    dex
    ldy #3                  ; COMPUTER WINS!
    lda human,x
    beq .big
    ldy champ               ; PLAYER 1, or 2
.big
    lda .big_l,y
    sta tp
    lda .big_h,y
    sta tp+1
    lda #192
    sta sp
    lda #>FONTRAM
    sta sp+1
    ldx #8
.l
    ldy #63
.b
    lda (tp),y
    sta (sp),y
    dey
    bpl .b
    inc sp+1
    lda tp
    clc
    adc #64
    sta tp
    bcc .n
    inc tp+1
.n
    dex
    bne .l
    ldx champ
    bne .won
    AT txt+T_MSG2+2
    TXT s_go
    rts
.won
    AT txt+T_HUD2+9
    TXT s_best
    ldx champ
    lda wins-1,x
    jsr digit
    lda #45                 ; -
    jsr putc
    lda champ
    eor #3
    tax
    lda wins-1,x
    jsr digit
    AT txt+T_MSG2+9
    TXT s_new
    rts
.big_l  .byte <logo_rom,<wins_rom,<[wins_rom+512],<[wins_rom+1024]
.big_h  .byte >logo_rom,>wins_rom,>[wins_rom+512],>[wins_rom+1024]
s_p     .byte "PLAYER",0
s_kmh   .byte "KM/H",0
s_go    .byte "PRESS TO RACE   SELECT: ANOTHER ROAD",0
s_best  .byte "THE BEST OF SEVEN: ",0
s_new   .byte "PRESS FOR A NEW MATCH",0
wins_rom
    incbin "wins.bin"       ; PLAYER 1 WINS!  PLAYER 2 WINS!  COMPUTER WINS!

    endif

; The loop that makes the road's rows (stretch_s, src/road.asm), for nrow rows from Y on. It's in RAM, where its operands can be changed: the
; stores' pages, by pages_set and its own end, and the slopes. RL(x) is where x is there.
rowloop_rom
    MAC RLAB
{1} = . - rowloop_rom + rowloop
    ENDM
    ldx wa+1
    lda rw_z,x              ; light or dark: by the distance, and ours
    clc
    RLAB RL_PH
    adc #0
    RLAB RL_MASK
    and rw_mask,x
    RLAB RL_PAL
    ora #(-21)&31
    RLAB RL_1
    sta ROWDL+1,y
    eor #7                  ; 20 bytes
    RLAB RL_2
    sta ROWDL+5,y
    lda rw_hi,x
    RLAB RL_3
    sta ROWDL+2,y
    RLAB RL_4
    sta ROWDL+6,y
    lda va+1
    and #3
    ora #$FC
    RLAB RL_5
    sta ROWDL+3,y
    eor #$AC                ; + 84
    RLAB RL_6
    sta ROWDL+7,y
    lda va+1
    lsr
    lsr
    eor #$3F
    clc
    adc rw_lo,x
    RLAB RL_7
    sta ROWDL+0,y
    adc #21
    RLAB RL_8
    sta ROWDL+4,y
    lda va
    RLAB RL_SV
    adc #0
    sta va
    lda va+1
    RLAB RL_SVH
    adc #0
    sta va+1
    clc
    lda wa
    RLAB RL_SW
    adc #0
    sta wa
    lda wa+1
    RLAB RL_SWH
    adc #0
    sta wa+1
    tya
    clc
    adc #40
    cmp #240
    beq .page
    tay
    dec nrow
    beq .done
    jmp rowloop
.page
    ldy #0
    ldx RL_1+2
    inx
    stx RL_1+2
    stx RL_2+2
    stx RL_3+2
    stx RL_4+2
    stx RL_5+2
    stx RL_6+2
    stx RL_7+2
    stx RL_8+2
    dec nrow
    beq .done
    jmp rowloop
.done
    sty yo
    rts
ROWLOOP_LEN = . - rowloop_rom
    if ROWLOOP_LEN > 170
    echo "the row loop is too long for its copy"
    err
    endif

BOOT_END = .
    if . > $C000
        echo "bank 6 overflows by", [. - $C000]d
        err
    endif
