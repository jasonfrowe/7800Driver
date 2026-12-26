; ===========================================================================
; Pictures in the rows, and what's on the road.
; ===========================================================================

I_CAR    = 0                ; each has eight sizes
I_TRUCK  = 8
I_TALL   = 16
I_LOW    = 24
I_US     = 56
I_BOOM   = 61
I_DUST   = 63
SMALL    = 21               ; half the road's width x 2 where scenery begins

    MAC HEADER              ; a header for each row from X up to send. {1}: room for this many bytes before it, or 0
.row
    ldy rowcur,x
    if {1}
    tya
    cmp row_full,x
    bcs .full
    endif
    lda row_hi,x
    sta tp+1
    lda slo
    sta (tp),y
    iny
    lda spw
    sta (tp),y
    iny
    lda shi
    sta (tp),y
    iny
    lda sprx
    sta (tp),y
    iny
    tya
    sta rowcur,x
    if {1}                  ; (carry's clear)
    else
    clc
    endif
.nx
    lda slo
    adc swd
    sta slo
    bcs .pg
.np
    inx
    cpx send
    bne .row
    rts
.pg
    inc shi
    inc shi
    bne .np
    if {1}
.full
    clc
    bcc .nx
    endif
    ENDM

; sprite: picture img, its left edge at sprx, its bottom row sr0, none of it below row sclip
    SUBROUTINE
sprite
    jsr spr_set
    bcs .r
    HEADER 1
.r
    rts

; sprite_us: the same, that's always drawn: there's a place kept for it
    SUBROUTINE
sprite_us
    jsr spr_set
    bcs .r
    HEADER 0
.r
    rts

    SUBROUTINE
spr_set                     ; X = its first row, send its last + 1; carry set: none
    ldy img
    lda lut_lo,y
    sta slo
    lda lut_hi,y
    sta shi
    lda lut_pw,y
    sta spw
    lda lut_w,y
    sta swd
    lda #0
    sta tp
    lda sr0
    clc
    adc lut_h,y
    beq .none
    bmi .none               ; (off the bottom, or miles up)
    cmp #ROWS
    bcc .e
    lda #ROWS
.e
    sta send
    lda sclip
    bit sr0
    bmi .c
    cmp sr0
    bcs .c
    lda sr0
.c
    cmp send
    bcs .none
    tax
    sec
    sbc sr0
    beq .whole
    sta M_A                 ; so many rows further on
    lda #0
    sta M_A+1
    sta M_B+1
    lda swd
    sta M_B
    lda M_P
    clc
    adc slo
    sta slo
    lda M_P+1
    adc #0
    asl
    adc shi
    sta shi
.whole
    txa
    ora bufr
    tax
    lda send
    clc
    adc bufr
    sta send
    clc
    rts
.none
    sec
    rts

    SUBROUTINE              ; no more headers from here on: five after the road's, and room for ours and the end
row_full
.r SET 0
    REPEAT 128
    .byte [[[.r%64]%6]*40]+28
.r SET .r+1
    REPEND

; ---------------------------------------------------------------------------
; place: a picture's left edge. Its middle is at t0, t1 (v: 48 is the screen's left edge). Carry set: it's not on the screen
    SUBROUTINE
place
    ldy img
    lda lut_w,y
    asl                     ; half its width
    sta t2
    lda t0
    sec
    sbc #48
    tax
    lda t1
    sbc #0
    sta t1
    txa
    sec
    sbc t2
    sta sprx
    lda t1
    sbc #0
    beq .pos
    cmp #$FF
    bne .no
    lda t2                  ; it begins to the left of the screen: does it reach it?
    asl
    clc
    adc sprx
    bcc .no
    beq .no
    clc
    rts
.pos
    lda sprx
    cmp #160
    rts
.no
    sec
    rts

; ---------------------------------------------------------------------------
; things: scenery and cars, the farthest first
    SUBROUTINE
things
    lda far_k
    sta kk
    beq *+5
    jmp .next
.k
    ldx kk
    lda pt_car,x
    beq .nocar
.cars
    sta t7
    tax
    lda car_next-1,x
    pha
    dex
    jsr car_draw
    pla
    bne .cars
    ldx kk
.nocar
    lda pt_w,x
    bne *+5
    jmp .next
    lda pt_it,x
    bne *+5
    jmp .next
    sta t6
    and #7
    asl
    asl
    asl
    sta img
    ldy pt_w,x
    lda sz_of,y
    ora img
    sta img
    lda pt_r,x
    sta sr0
    lda pt_clip,x
    sta sclip
    cmp sr0                 ; its foot is behind a hill, and it's far: leave it
    beq .foot
    cpy #24
    bcc .next
.foot
    sty M_A                 ; how far out: 1.4 roads, or 2.4
    lda #0
    sta M_A+1
    sta M_B+1
    lda #179
    sta M_B
    lda t6
    and #$20
    beq .near
    lda #1
    sta M_B+1
    lda #51
    sta M_B
.near
    lda M_P+1
    sta t5
    bit t6
    bpl .noright
    clc
    adc pt_v,x
    sta t0
    lda #0
    adc #0
    sta t1
    jsr place
    bcs .noright
    jsr sprite
.noright
    bit t6
    bvc .next
    ldx kk
    ldy img                 ; (sprite kept it)
    lda pt_v,x
    sec
    sbc t5
    sta t0
    lda #0
    sbc #0
    sta t1
    jsr place
    bcs .next
    jsr sprite
.next
    dec kk
    bmi *+5
    jmp .k
    rts

; bucket: the cars to the corners they've passed
    SUBROUTINE
bucket
    ldx #KMAX
    lda #0
.c
    sta pt_car,x
    dex
    bpl .c
    if TWO
    ldx carhi
    else
    ldx cars
    endif
.car
    lda car_h,x
    bpl .ahead
    cmp #$FF                ; just behind the screen's edge, and still in sight
    bne .no
    lda car_l,x
    cmp #$90
    bcc .no
    ldy #0
    beq .put
.ahead
    lda car_l,x
    clc
    adc pos+1
    lda car_h,x
    adc #0
    cmp #CARSEE
    bcs .no
    adc #HIDE               ; (carry's clear)
    cmp far_k
    bcs .no
    sbc #HIDE-1
    tay
.put
    lda pt_car,y
    sta car_next,x
    txa
    clc
    adc #1
    sta pt_car,y
.no
    dex
    if TWO
    bmi .r
    cpx carlo
    bcs .car
.r
    else
    bpl .car
    endif
    rts

; car_draw: car X, past corner kk
    SUBROUTINE
car_draw
    stx t7
    lda #0
    sta M_A+1
    lda car_l,x             ; how far from that corner to the next
    clc
    adc pos+1
    sta t6
    ldy kk
    sty t4
    iny
    sty t5
    cpy fark
    beq .near1
    bcc .near1
    dey                     ; the far ones are two apart
    tya
    sec
    sbc fark
    lsr
    bcc .even
    dec t4
.even
    ror t6                  ; (carry: it's in the second half)
    lda t4
    clc
    adc #2
    sta t5
.near1
    lda t6
    sta M_A
    ldy t5
    lda pt_xl,y
    sta t0
    lda pt_xh,y
    sta t1
    lda pt_nl,y
    sta t2
    lda pt_nh,y
    sta t3
    ldy t4
    sec
    lda t0
    sbc pt_xl,y
    sta M_B
    lda t1
    sbc pt_xh,y
    sta M_B+1
    lda M_P+1
    clc
    adc pt_xl,y
    sta t0
    lda M_P+2
    adc pt_xh,y
    sta t1
    sec
    lda t2
    sbc pt_nl,y
    sta M_B
    lda t3
    sbc pt_nh,y
    sta M_B+1
    lda M_P+1
    clc
    adc pt_nl,y
    sta t2
    lda M_P+2
    adc pt_nh,y
    sta t3
    lda pt_clip,y
    sta sclip
    ; and its place across the road: + 2 x
    ldy #0
    lda car_x,x
    bpl .xp
    dey
.xp
    asl
    sta t4
    tya
    rol
    sta t5
    lda t4
    clc
    adc t0
    sta t0
    lda t5
    adc t1
    sta t1
    ; 1/z
    lda #0
    sta t6                  ; rows lower
    sta M_N
    sta M_N+1
    sta M_N+3
    lda #$80
    sta M_N+2
    lda car_h,x
    bmi .near
    clc
    adc #1
    sta M_D+1
    ldy car_l,x
    bne .z
    iny
.z
    sty M_D
    jmp .inv
.near                       ; it's off the bottom edge: the biggest there is, sliding down
    lda car_l,x
    eor #$FF
    lsr
    lsr
    if TWO
    lsr
    endif
    sta t6
    lda #1
    sta M_D
    sta M_D+1
.inv
    lda M_Q
    ldy M_Q+1
    sta M_A
    sty M_A+1
    lda t2
    sta M_B
    lda t3
    sta M_B+1
    sec                     ; its row
    lda #$80
    sbc M_P+1
    lda #HNEAR
    sbc M_P+2
    sec
    sbc t6
    sta sr0
    lda #<[2*WNEAR]
    sta M_B
    lda #>[2*WNEAR]
    sta M_B+1
    ldy M_P+2
    lda sz_of,y
    ldy car_kind,x
    sty t5
    pha
    tya
    and #1
    beq .car
    pla
    ora #I_TRUCK
    bne .img
.car
    pla
.img
    sta img
    lda t0
    sta M_B
    lda t1
    sta M_B+1
    lda M_P+2
    clc
    adc #128
    sta t0
    lda M_P+3
    adc #0
    sta t1
    jsr place
    bcs .r
    lda sclip               ; the row it's on may be a little lower than the hill's top
    cmp sr0
    beq .d
    bcc .d
    sbc sr0
    cmp #3
    bcs .d
    lda sr0
    bmi .d
    sta sclip
.d
    ldy img
    lda lut_pw,y
    pha
    ldx far_k
    cpx #CLEAR
    bcs .clear
    ldx kk
    cpx #GHOST+2-HIDE       ; (the farthest that shows)
    bcc .clear
    and #$1F                ; a shape in the fog
    ora #$40
    bne .draw
.clear
    if TWO                  ; the traffic's yellow. The other player is red, or blue
    and #$1F
    ora #$A0
    cpy #I_TRUCK
    bcs .draw
    ldx t7
    cpx carhi
    bne .draw
    and #$1F
    ldx me
    ora other_pal,x
    else
    bit t5
    bpl .draw
    eor #$20                ; the other colour
    endif
.draw
    sta lut_pw,y
    jsr sprite
    ldy img
    pla
    sta lut_pw,y
.r
    rts

; us: our car, its dust, a crash
    SUBROUTINE
us
    lda #0
    sta sclip
    ; where the camera isn't: px / 4, at 1.3 segments off
    lda px+2
    cmp #$80
    ror
    lda px+1
    ror
    sta t0
    cmp #$80
    ror
    sta t1
    cmp #$80
    ror
    cmp #$80
    ror
    sta t2
    lda t1
    sec
    sbc t2
    clc
    if TWO
    adc #80-16
    else
    adc #80-20
    endif
    sta sprx
    if TWO
    lda #2
    else
    lda #6
    endif
    sta sr0
    lda speed+1             ; it shakes: off the road, and a little flat out
    beq .still
    lda offr
    beq .still
    lda frame
    and #2
    lsr
    if TWO
    adc #1
    else
    adc #5
    endif
    sta sr0
.still
    ldx #I_US+2
    lda crash
    beq .steer
    ldy speed+1             ; it spins until it stops
    bne .spins
    lda #8
.spins
    lsr
    lsr
    and #3
    tax
    lda spin,x
    tax
    jmp .pic
.steer
    lda hurt                ; bumped, it wags its tail
    beq .fine
    dex
    and #4
    beq .pic
    ldx #I_US+3
    bne .pic
.fine
    lda skid                ; sliding, its nose is right round into the bend
    beq .grips
    ldy lastseg
    iny
    ldx #I_US+4
    lda t_ch,y
    bpl .pic
    ldx #I_US
    bne .pic
.grips
    lda steer
    bmi .l
    cmp #14
    bcc .pic
    inx
    cmp #38
    bcc .pic
    inx
    bne .pic
.l
    cmp #256-13
    bcs .pic
    dex
    cmp #256-37
    bcs .pic
    dex
.pic
    stx img
    if TWO
    ldy me
    lda lut_pw,x
    and #$1F
    ora our_pal,y
    sta lut_pw,x
    endif
    jsr sprite_us
    lda crash
    beq .nocrash
    cmp #CRASHED-40
    bcc .smoke
    ldx #I_BOOM
    cmp #CRASHED-24
    bcs .b1
    inx
.b1
    stx img
    if TWO == 0
    inc sr0
    inc sr0
    endif
    jmp sprite
.nocrash
    lda offr
    ora skid
    ora hurt
    beq .r
    lda speed+1
    cmp #6
    bcc .r
.smoke
    lda #I_DUST
    sta img
    if TWO
    lda #1
    else
    lda #4
    endif
    sta sr0
    lda frame
    and #4
    beq .o
    if TWO
    lda #20
    else
    lda #26
    endif
.o
    clc
    adc sprx
    sta sprx
    jmp sprite
.r
    rts
spin .byte I_US,I_US+1,I_US+4,I_US+3
    if TWO
our_pal   .byte $60,$80
other_pal .byte $80,$60
    endif
