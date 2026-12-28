; ===========================================================================
; A stage: loading it, and making its road ahead of us, a segment at a time.
; ===========================================================================

    SUBROUTINE
stage_load                  ; stage, 0-4. Only on a black screen
    lda stage
    clc
    adc #1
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
    lda #0                  ; the strings are there
    sta BANKSW
    ldx #0
.l
    lda T_LUT,x
    sta lut_lo,x
    dex
    bne .l
    ldx #63
.l2
    lda T_LUT+256,x
    sta lut_h,x
    dex
    bpl .l2
    jsr info_get
    ldx #127
.s
    lda T_ROAD,x
    sta sections,x
    dex
    bpl .s
    lda i_len
    sta gate_at
    lda i_len+1
    sta gate_at+1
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
    sta g_c
    sta g_g
    sta gate_was
    sta ph
    sta ld_n
    sta crash
    sta offr
    sta skid
    sta hurt
    sta lastseg
    sta chain
    ldx i_far
    if TWO
    cpx #CLEAR
    bcc *+4
    ldx #CLEAR
    endif
    stx far_k
    cpx #CLEAR
    bcs .hills
    lda #8                  ; no mountains in fog
.hills
    sta hill_dn
    lda #4                  ; past the gate into it
    sta g_i
    lda #KMAX+4
    sta t7
.g
    jsr seg_make
    dec t7
    bne .g
    if TWO == 0
    ldx #NCAR-1
.car
    jsr car_new
    txa                     ; spread out, 2 apart. (Those not in use yet stay as they are)
    sta car_h,x
    asl
    adc #6
    sta car_h,x
    dex
    bpl .car
    endif
    rts

; info_get: the stage's palettes and so on, from its tables
    SUBROUTINE
info_get
    ldx #63
.l
    lda T_INFO,x
    sta info,x
    dex
    bpl .l
    if TWO                  ; four of the six colours: the last does for the first row of the road, too
    lda i_sky+5
    sta sky_col+5
    sta sky_col+4
    lda i_sky+4
    sta sky_col+3
    lda i_sky+2
    sta sky_col+2
    lda i_sky
    sta sky_col+1
    rts
    endif
    ldx #5
.c
    lda i_sky,x
    sta sky_col+1,x
    dex
    bpl .c
    rts

    if TWO == 0
; ---------------------------------------------------------------------------
; load_step: the next stage comes in while we drive. n_end does the copying; this says what, once a picture. What's replaced
; must be out of sight then, so each job waits for a distance to the gate. (tools/stages.py keeps scenery away from it, tools/gfx.py gives
; the parts pages of their own.)
; 0, 1 its tables, its road   2, 3 tall scenery   4 the mountains sink, and change   5 THE GATE: colours, time, music   6 they rise   7 low scenery
    SUBROUTINE
load_step
    lda state
    cmp #ST_RACE
    bne .r
    lda ld_n
    beq .job
.r
    rts
.job
    sec                     ; how far to the gate: 0 to 254
    lda gate_at
    sbc pos+2
    tay
    lda gate_at+1
    sbc pos+3
    beq .near
    ldy #0
    bcc .near
    ldy #254
.near
    tya
    ldx ph
    cmp job_at,x
    bcs .r
    lda job_hi,x
    pha
    lda job_lo,x
    pha
    rts
job_at .byte 53,255,28,255,16,1,255,255
job_lo .byte <[j_road-1],<[j_road2-1],<[j_tall-1],<[j_tall2-1],<[j_sink-1],<[j_gate-1],<[j_rise-1],<[j_low2-1]
job_hi .byte >[j_road-1],>[j_road2-1],>[j_tall-1],>[j_tall2-1],>[j_sink-1],>[j_gate-1],>[j_rise-1],>[j_low2-1]

j_road                      ; the last stretch before the gate has been begun, so its list has been read
    ldx stage
    inx
    cpx #NSTAGE
    bne .n
    ldx #0
.n
    inx
    stx nbank
    lda #>B_LUT
    ldy #2*2
    jsr .copy
    jmp .next
j_road2
    ldx #127
.s
    lda T_ROAD,x
    sta sections,x
    dex
    bpl .s
    inx
    stx g_i
    beq .next
j_tall
    ldx #I_TALL
    lda #>B_PICS+TALL_AT
    ldy #TALL_N*2
    jsr .hide
    jmp .next
j_tall2
    ldx #I_TALL
    jsr .shapes
.next
    inc ph
    rts
j_sink
    inc hill_dn
    lda hill_dn
    cmp #8                  ; (they may be down already)
    bcs *+5
    jmp .r
    lda #>B_PICS
    ldy #8*2
    jsr .copy
    jmp .next
j_rise
    lda i_far
    cmp #CLEAR
    bcc .down
    dec hill_dn
    beq .down
    jmp .r
.down
    ldx #I_LOW
    lda #>B_PICS+LOW_AT
    ldy #LOW_N*2
    jsr .hide
    jmp .next
j_low2
    ldx #I_LOW
    jsr .shapes
    lda #0
    sta ph
    rts
.hide                       ; pictures X to X + 7 have no rows
    pha
    lda #0
.h
    sta lut_h,x
    inx
    pha
    txa
    and #7
    beq .hidden
    pla
    jmp .h
.hidden
    pla
    pla
.copy                       ; Y times 128 bytes from page A on
    sta ld_src+1
    sec
    sbc #>[B_PICS-PICS]
    sta ld_dst+1
    lda #0
    sta ld_src
    sta ld_dst
    sty ld_n                ; (last: it's what n_end looks at)
    rts
.shapes                     ; and now they have the new ones'
.sh
    lda T_LUT,x
    sta lut_lo,x
    lda T_LUT+64,x
    sta lut_hi,x
    lda T_LUT+128,x
    sta lut_pw,x
    lda T_LUT+192,x
    sta lut_w,x
    lda T_LUT+256,x
    sta lut_h,x
    inx
    txa
    and #7
    bne .sh
    rts

j_gate                      ; through it
    jsr info_get
    jsr pal_set
    lda #6
    sta ph
    ldx stage
    inx
    cpx #NSTAGE
    bne .st
    ldx round
    cpx #6
    bcs .m
    inc round
.m
    ldx #0
.st
    stx stage
    ; the next gate. (Segments are counted from the page this one's in)
    lda pos+3
    sec
    sbc gate_at+1
    sta pos+3
    lda gate_at
    sta gate_was
    clc
    adc #2
    sta gate_at
    lda #0
    rol
    sta gate_at+1
    clc
    lda gate_at
    adc i_len
    sta gate_at
    lda gate_at+1
    adc i_len+1
    sta gate_at+1
    ; 100 points for each second left, and more time: the first round all of it, then half the level (from 0), less 2, not given:
    ; 1 1 2 2 3 3 seconds, 4 4 5 5 6 6 in the third round, and so on
    lda timer
    sta bonus
    ldx #10
.b10
    lda bonus
    jsr add
    dex
    bne .b10
    lda round
    beq .all
    asl
    adc round
    asl
    adc stage
    sbc #3                  ; (carry clear: 4. And then it's set)
    lsr
.all
    sta t0
    lda i_extra
    clc                     ; one too many off, and the carry that's always left puts it back
    sbc t0
    adc timer
    cmp #100
    bcc .t
    lda #99
.t
    sta timer
    jsr hud_stage
    lda #ROW_EXTRA
    jsr say
    lda #1
    ldx #<i_name
    ldy #>i_name
    jsr row_name
    lda #SFX_GOAL
    jsr sfx
    lda i_song
    jmp mus_play

    endif
; seg_make: the next segment
    SUBROUTINE
seg_make
    lda g_left
    bne .in
    ldy g_i
    lda sections,y
    bne .sec
    if TWO                  ; past the end: the list again, which begins with the gate
    tay
    lda sections
    else
    lda #255                ; past the end: straight on
    sta g_left
    bne .in
    endif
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
    ldx #14
    jsr ease
    sta g_c
    lda g_tg
    ldy g_g
    ldx #12
    jsr ease
    sta g_g
    ldy gen
    lda #64                 ; both x 64
    sta M_B
    lda #0
    sta M_B+1
    lda g_c
    jsr .mul
    lda M_P
    sta t_cl,y
    lda M_P+1
    sta t_ch,y
    if TWO                  ; hills are half as high, too
    lda #32
    sta M_B
    endif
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
    if TWO
    lda M_RND
    and #7                  ; just out of sight: 15 to 23
    adc #15
    adc pos+2
    sta t0
    sec
    sbc own_sv+[pos-steer]+2 ; and out of the other's, or not now
    cmp #CARSEE+2
    bcs .new
    rts
.new
    lda t0
    sta ab_h,x
    lda M_RND
    sta ab_l,x
    else
    lda M_RND
    sta car_l,x
    and #7                  ; just out of sight: 15 to 23
    adc #15
    sta car_h,x
    lda #0
    sta car_f,x
    sta car_past,x
    endif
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
