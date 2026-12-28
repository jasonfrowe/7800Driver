; ===========================================================================
; Text. The font is 3 x 7 in cells of 4 x 8, ASCII 32-95; a code's top bits are its
; ink: 0, 64, 128 for the palette's colours 1-3. 64 more cells, 192-255, are the clock's
; big numbers, or the title.
; Text goes to (dst), which moves along. The strings are in tools/gfx.py, and beside the road in bank 0.
; ===========================================================================

INK1 = 0
INK2 = 64
INK3 = 128

    MAC AT                  ; {1} an address
    lda #<[{1}]
    sta dst
    lda #>[{1}]
    sta dst+1
    ENDM
    MAC ROW                 ; row, column of the text
    AT txt+[{1}]*40+[{2}]
    ENDM
    MAC INK
    lda #{1}
    sta ink
    ENDM
    MAC TXT                 ; a string's label
    lda #<{1}
    ldy #>{1}
    jsr print
    ENDM

    SUBROUTINE
print                       ; the string at A, Y, ended by a 0
    sta sp
    sty sp+1
    ldy #0
.c
    lda (sp),y
    beq .end
    sec
    sbc #32
    ora ink
    sta (dst),y
    iny
    bne .c
.end
    tya
adv
    clc
    adc dst
    sta dst
    bcc .r
    inc dst+1
.r
    rts

putc                        ; the character A
    sec
    sbc #32
putraw
    ora ink
    ldy #0
    sta (dst),y
    lda #1
    bne adv

; digit: A, 0-9
    SUBROUTINE
digit
    clc
    adc #16
    jmp putraw

; num2: A, 0-99, in two digits
    SUBROUTINE
num2
    ldy #0
.t
    cmp #10
    bcc .u
    sbc #10
    iny
    bne .t
.u
    pha
    tya
    jsr digit
    pla
    jmp digit

; num3: t0, t1 to 999, spaces for leading noughts
    SUBROUTINE
num3
    ldx #100
    jsr div16
    lda t0
    beq .s
    jsr digit
    jmp .r
.s
    lda #32
    jsr putc
    lda t2
    cmp #10
    bcs .r
    lda #32
    jsr putc
    lda t2
    jmp digit
.r
    lda t2
    jmp num2

; div16: t0, t1 / X: the answer in t0, t1, what's left in t2
    SUBROUTINE
div16
    lda t0
    sta M_N
    lda t1
    sta M_N+1
    lda #0
    sta M_N+2
    sta M_N+3
    sta M_D+1
    stx M_D
    lda M_Q
    sta t0
    lda M_Q+1
    sta t1
    lda M_R
    sta t2
    rts

    if TWO == 0
; tens: t0, t1 and a 0 after it, six wide
    SUBROUTINE
tens
    ldx #4
.d
    stx t7
    ldx #10
    jsr div16
    ldx t7
    lda t2
    sta digits,x
    dex
    bpl .d
    ldx #0
    ldy #0                  ; nothing yet but noughts
.p
    lda digits,x
    bne .some
    cpy #0
    bne .some
    lda #32-32
    beq .put
.some
    ldy #1
    clc
    adc #16
.put
    sty t6
    stx t7
    jsr putraw
    ldx t7
    ldy t6
    inx
    cpx #5
    bne .p
    lda #16
    jmp putraw


; ---------------------------------------------------------------------------
; The six rows of text in the sky. One that's empty isn't there at all, as it would cost MARIA time.

    SUBROUTINE
text_clear                  ; all of them
    ldx #0
    txa
.c
    sta txt,x
    inx
    cpx #240
    bne .c
    ldx #5
.r
    jsr row_off
    dex
    bpl .r
    lda #0
    sta msg_t
    rts

    SUBROUTINE
row_off                     ; X
    ldy row_at,x
    lda #0
    sta textdl+1,y
    rts
row_on
    ldy row_at,x
    lda #$60
    sta textdl+1,y
    rts
row_at .byte 0,12,24,36,48,60

    SUBROUTINE
msg_clear                   ; row 2
    ldx #39
    lda #0
.c
    sta txt+80,x
    dex
    bpl .c
    rts

; say: message A, in the middle of row 2. (Not on the title: that's the logo)
    SUBROUTINE
say
    tax
    lda msg_lo,x
    sta sp
    lda msg_hi,x
    sta sp+1
    lda #INK2
    sta ink
    jsr msg_clear
    lda #70
    sta msg_t
    ldx #2
    jsr row_on
    lda #<[txt+80]
    sta dst
    lda #>[txt+80]
    sta dst+1
; middle: the string at sp, in the middle of the row at dst
middle
    ldy #0
.n
    lda (sp),y
    beq .len
    iny
    bne .n
.len
    sty t0
    lda #40
    sec
    sbc t0
    lsr
    clc
    adc dst
    sta dst
    bcc .o
    inc dst+1
.o
    lda sp
    ldy sp+1
    jmp print

    SUBROUTINE
say_pass
    jsr msg_clear
    lda #70
    sta msg_t
    ldx #2
    jsr row_on
    ROW 2,12
    INK INK1
    lda closep
    cmp #20
    bne .far
    INK INK3
    TXT s_close
    jmp .num
.far
    TXT s_pass
.num
    INK INK2
    lda closep
    sta M_A
    lda chain
    sta M_B
    lda #0
    sta M_A+1
    sta M_B+1
    lda M_P
    sta t0
    lda M_P+1
    sta t1
    jmp tens

; row_name: the string of 20 at X, Y, in the middle of row A
    SUBROUTINE
row_name
    stx sp
    sty sp+1
    tax
    jsr row_on
    ldy #0
.m
    cpx #0
    beq .z
    tya
    clc
    adc #40
    tay
    dex
    jmp .m
.z
    tya
    clc
    adc #<[txt+10]
    sta dst
    lda #>[txt+10]
    sta dst+1
    ldy #19
.c
    lda (sp),y
    sec
    sbc #32
    ora #INK1
    sta (dst),y
    dey
    bpl .c
    rts

ROW_3     = 0
ROW_GO    = 3
ROW_OVER  = 4
ROW_EXTRA = 5
ROW_REV   = 6
ROW_NAME  = 7
msg_lo .byte <m0,<m1,<m2,<m3,<m4,<m5,<m6,<m7
msg_hi .byte >m0,>m1,>m2,>m3,>m4,>m5,>m6,>m7

; ---------------------------------------------------------------------------
    SUBROUTINE
title_text
    ldx #119                ; rows 3-5
    lda #0
.c
    sta txt+120,x
    dex
    bpl .c
    ldx #31                 ; the title, in rows 1 and 2
.l
    txa
    ora #192
    sta txt+40+4,x
    ora #32
    sta txt+80+4,x
    dex
    bpl .l
    ldx #5
.on
    jsr row_on
    dex
    bne .on
    lda st_t+1
    lsr
    bcs .scores
    AT txt+120              ; the level, and how to change it
    ldx #0
    jsr .level
    jsr middle
    INK INK1
    ldx haspad
    beq .stick
    AT txt+160
    lda #<s_turn
    sta sp
    lda #>s_turn
    bne .t1
.stick
    AT txt+160
    lda #<s_joy
    sta sp
    lda #>s_joy
.t1
    sta sp+1
    jsr middle
    INK INK2
    AT txt+200
    lda #<s_press
    sta sp
    lda #>s_press
    sta sp+1
    jmp middle
.scores
    AT txt+200+22           ; the level, where a sixth score would be
    ldx #2
    jsr .level
    ldy sp+1
    jsr print
    lda #0
    sta t5
.s
    ldx t5
    lda sc_at,x
    clc
    adc #<txt
    sta dst
    lda #>txt
    sta dst+1
    INK INK2
    lda t5
    clc
    adc #1
    jsr digit
    INK INK1
    lda #" "
    jsr putc
    ldx t5
    lda hs_n,x
    jsr putc
    ldx t5
    lda hs_n+5,x
    jsr putc
    ldx t5
    lda hs_n+10,x
    jsr putc
    ldx t5
    lda hs_l,x
    sta t0
    lda hs_h,x
    sta t1
    jsr tens
    inc t5
    lda t5
    cmp #5
    bne .s
    rts
.level                      ; sp = A = the string for the level: X 0 the long one, 2 the short. (Yellow: the third ink, red, can't be read on this sky)
    INK INK2
    lda hard
    beq .normal
    inx
.normal
    lda .lv_hi,x
    sta sp+1
    lda .lv_lo,x
    sta sp
    rts
.lv_lo  .byte <s_normal,<s_hard,<s_normal2,<s_hard2
.lv_hi  .byte >s_normal,>s_hard,>s_normal2,>s_hard2
sc_at   .byte 120+6,160+6,200+6,120+22,160+22

entry_text
    ROW 4,18
    INK INK2
    ldx #0
.e
    stx t5
    lda #" "
    ldy ent
    cpx ent
    beq .show
    bcs .blank
.show
    lda initials,x
.blank
    jsr putc
    ldx t5
    inx
    cpx #3
    bne .e
    ldx #4
    jmp row_on

; ---------------------------------------------------------------------------
; The HUD
    SUBROUTINE
hud_start
    jsr hud_clear
    INK INK1
    AT hudtext+1
    TXT s_score
    AT hudtext+15
    TXT s_time
    AT hudtext+41
    TXT s_stage
    AT hudtext+73
    TXT s_kmh
hud_stage
    INK INK2
    AT hudtext+47
    lda round               ; x 6
    asl
    adc round
    asl
    adc stage
    adc #1
    jmp num2
hud_clear
    ldx #79
    lda #0
.c
    sta hudtext,x
    dex
    bpl .c
    rts

; hud_step: once a picture; a part each time
    SUBROUTINE
hud_step
    lda state
    beq .r
    lda msg_t
    beq .nomsg
    dec msg_t
    bne .nomsg
    ldx #2
    jsr row_off
    ldx #1                  ; and the stage's name with it
    jsr row_off
.nomsg
    inc turn
    lda turn
    and #3
    beq .score
    cmp #1
    beq .speed
    cmp #2
    bne *+5
    jmp .time
    ; how far we've come: 12 pieces
    sec
    lda pos+2
    sbc gate_was
    sta M_N
    lda pos+3
    sbc #0
    sta M_N+1
    lda #0
    sta M_N+2
    sta M_N+3
    lda i_len               ; / 12
    sta M_A
    lda i_len+1
    sta M_A+1
    lda #<[65536/12]
    sta M_B
    lda #>[65536/12]
    sta M_B+1
    lda M_P+2
    sta M_D
    lda #0
    sta M_D+1
    lda M_Q
    sta t0
    ldx #0
.b
    lda #3+INK2
    cpx t0
    bcc .f
    lda #3
.f
    sta hudtext+27,x
    inx
    cpx #12
    bne .b
.r
    rts
.score
    INK INK2
    AT hudtext+7
    lda score
    sta t0
    lda score+1
    sta t1
    jmp tens
.speed                      ; x 5
    INK INK2
    AT hudtext+69
    lda speed
    sta M_A
    lda speed+1
    sta M_A+1
    lda #5
    sta M_B
    lda #0
    sta M_B+1
    lda M_P+1
    sta t0
    lda M_P+2
    sta t1
    jmp num3
.time                       ; big
    lda timer
    ldx #0
.tn
    cmp #10
    bcc .td
    sbc #10
    inx
    bne .tn
.td
    ldy #22
    jsr .big
    txa
    ldy #20
.big
    asl
    ora #192
    sta hudtext,y
    ora #32
    sta hudtext+40,y
    and #$DF
    ora #1
    sta hudtext+1,y
    ora #32
    sta hudtext+41,y
    rts

; ---------------------------------------------------------------------------
; the font's last 64 cells, from bank A at Y, X: the title's are 64 bytes a line, the numbers' a page. On a black screen
    SUBROUTINE
cells_load
    pha
    lda #64
    bne .go
digits_load
    pha
    lda #0
.go
    sta t0
    pla
    sta BANKSW
    sty tp
    stx tp+1
    lda #192
    sta sp
    lda #>FONTRAM
    sta sp+1
    ldx #8
.p
    ldy #63
.b
    lda (tp),y
    sta (sp),y
    dey
    bpl .b
    inc sp+1
    lda t0
    bne .by
    inc tp+1
    bne .n
.by
    clc
    adc tp
    sta tp
    bcc .n
    inc tp+1
.n
    dex
    bne .p
    rts
    endif
