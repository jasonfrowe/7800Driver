; ===========================================================================
; A stage: loading it, and making its road ahead of us, a segment at a time.
; ===========================================================================

    SUBROUTINE
stage_load                  ; stage, 0-4. Only on a black screen
    lda stage
    clc
    adc #1
    tay
    
    tya
    sta BANKSW
    lda #<B_PICS
    sta tp
    sta sp
    lda #>B_PICS
    sta tp+1
    lda #>PICS
    sta sp+1
    ldx #$22
    jsr copy_pages
    ldx #0
.l
    lda B_LUT,x
    sta lut_lo,x
    dex
    bne .l
    ldx #63
.l2
    lda B_LUT+256,x
    sta lut_h,x
    lda B_INFO,x
    sta info,x
    dex
    bpl .l2
    ldx #127
.s
    lda B_ROAD,x
    sta sections,x
    dex
    bpl .s
    ldx #5
.c
    lda i_sky,x
    sta sky_col+1,x
    dex
    bpl .c
    lda #0
    sta sky_col
    ; at its start
    ldx #3
.p
    sta pos,x
    dex
    bpl .p
    sta px
    sta px+1
    sta px+2
    sta speed
    sta speed+1
    sta pitch
    sta pitch+1
    sta gen
    sta gen+1
    sta g_left
    sta g_i
    sta g_c
    sta g_g
    sta crash
    sta offr
    sta skid
    sta lastseg
    sta chain
    lda #KMAX+4
    sta t7
.g
    jsr seg_make
    dec t7
    bne .g
    ldx #NCAR-1
.car
    jsr car_new
    txa                     ; spread out
    asl
    asl
    adc #7
    sta car_h,x
    dex
    bpl .car
    rts

; seg_make: the next segment
    SUBROUTINE
seg_make
    lda g_left
    bne .in
    ldy g_i
    lda sections,y
    bne .sec
    lda #255                ; past the end: straight on
    sta g_left
    bne .in
.sec
    sta g_left
    lda sections+1,y
    sta g_tc
    lda sections+2,y
    sta g_tg
    lda sections+3,y
    sta g_pat
    tya
    clc
    adc #4
    sta g_i
.in
    dec g_left
    lda g_tc                ; ease into it
    ldy g_c
    ldx #4
    jsr ease
    sta g_c
    lda g_tg
    ldy g_g
    ldx #12
    jsr ease
    sta g_g
    ldy gen
    lda #32                 ; x 32
    sta M_B
    lda #0
    sta M_B+1
    lda g_c
    jsr .mul
    lda M_P
    sta t_cl,y
    lda M_P+1
    sta t_ch,y
    lda #64                 ; and x 64
    sta M_B
    lda g_g
    jsr .mul
    lda M_P
    sta t_gl,y
    lda M_P+1
    sta t_gh,y
    lda gen
    lsr
    bcs .odd
    and #7
    ora g_pat
    tax
    lda patterns,x
    jmp .it
.odd
    lda #0
.it
    sta t_it,y
    inc gen
    bne .r
    inc gen+1
.r
    rts
.mul
    sta M_A
    ldx #0
    cmp #0
    bpl .m
    dex
.m
    stx M_A+1
    rts

; ease: Y towards A by at most X, signed: in A
    SUBROUTINE
ease
    sta t0
    sty t1
    stx t2
    sec
    sbc t1
    beq .there
    bvc .v
    eor #$80
.v
    bmi .down
    lda t1                  ; up. (what's to go may be up to 255)
    clc
    adc t2
    bvs .there
    sta t1
    sec
    sbc t0
    bvc .v2
    eor #$80
.v2
    bpl .there
    lda t1
    rts
.down
    lda t1
    sec
    sbc t2
    bvs .there
    sta t1
    lda t0
    sec
    sbc t1
    bvc .v3
    eor #$80
.v3
    bpl .there
    lda t1
    rts
.there
    lda t0
    rts

; car_new: car X, somewhere ahead
    SUBROUTINE
car_new
    lda M_RND
    sta car_l,x
    and #7
    adc #28
    sta car_h,x
    lda #0
    sta car_f,x
    sta car_past,x
.r
    lda M_RND
    and #3
    beq .r
    tay
    lda lanes-1,y
    sta car_x,x
    sta car_to,x
    lda lane_v-1,y
    clc
    adc round
    adc stage
    sta car_vh,x
    lda M_RND
    sta car_vl,x
    lda M_RND
    and #$81
    cmp #$81                ; lorries: a quarter are the other colour's
    sta car_kind,x
    lda M_RND
    bmi .c
    lda car_kind,x
    and #$80
    sta car_kind,x
.c
    rts
lanes  .byte -62,0,62
lane_v .byte 27,23,19
