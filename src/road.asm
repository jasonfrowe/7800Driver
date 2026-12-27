; ===========================================================================
; The road, in perspective, on the math unit. docs/ENGINE.md has the geometry.
;
; The road is straight between corners a segment apart. A corner's place is
; summed from curves and grades, then divided by its distance (one division gives
; 1/z, three multiplications the rest), and the rows between two corners that
; show are stepped along by slopes that are divisions too, begun at the middle of
; their first row, so nothing jitters.
; From the near end to the far one: a row is drawn once, by the nearest road that
; reaches it, and that's what puts a dip behind a hill.
; ===========================================================================

WNEAR = 192                 ; half the road's width x 2 at the screen's bottom edge
    if TWO
HNEAR = 24                  ; rows from there to the horizon
    else
HNEAR = 52
    endif

    MAC MUL_B               ; M_B = {1}, 16 bits
    lda {1}
    sta M_B
    lda {1}+1
    sta M_B+1
    ENDM

    SUBROUTINE
road
    lda #(-21)&31           ; (stretch changes these in fog)
    sta RL_PAL+1
    lda #<rw_mask
    sta RL_MASK+1
    lda #>rw_mask
    sta RL_MASK+2
    ; the rows being built: pointers to the eight bytes of their first
    lda shown
    eor #1
    tax
    lda buf_hi,x
    if TWO
    ldy vbase               ; the top half begins at row 32: the sixth page's third
    beq *+5
    clc
    adc #5
    endif
    tax
    stx RL_1+2
    stx RL_2+2
    stx RL_3+2
    stx RL_4+2
    stx RL_5+2
    stx RL_6+2
    stx RL_7+2
    stx RL_8+2
    lda shown
    eor #1
    lsr
    ror
    lsr
    if TWO
    ora vbase
    sta bufr
    else
    sta bufr                ; 0 or 64
    jsr rows_init
    endif

    lda far_k               ; the wall of fog: 7 is row 38, and CLEAR is past the top
    if TWO
    clc
    adc #12
    else
    asl
    adc #24
    endif
    sta fog_row
    if TWO
    ldx vbase
    beq *+4
    ldx #80
    stx yo
    lda #0
    else
    lda #0
    sta yo
    endif
    sta cur
    sta kk
    lda #255
    sta fark
    lda pos+2
    sta vx
    lsr
    ror
    ror
    and #$C0
    sta phase               ; 64 to the segment
    lda pos+1
    lsr
    lsr
    ora phase
    sta RL_PH+1

    ; the camera goes three quarters of the way with the car: XA = -(px + px/2)
    lda px+2
    cmp #$80
    ror
    sta t2
    lda px+1
    ror
    sta t1
    lda px
    ror
    sta t0
    clc
    adc px
    sta t0
    lda t1
    adc px+1
    sta t1
    lda t2
    adc px+2
    sta t2
    sec
    lda #0
    sbc t0
    sta XA
    lda #0
    sbc t1
    sta XA+1
    lda #0
    sbc t2
    sta XA+2
    lda #0
    sta NU
    sta NU+2
    lda #2*HNEAR
    sta NU+1
    lda XA+1
    sta pt_xl
    lda XA+2
    sta pt_xh
    lda #2*HNEAR
    sta pt_nl
    lda #0
    sta pt_nh
    sta pt_w
    sta pt_it
    sta pt_clip

    ; the near end
    lda XA+2                ; v = 128 + XA / 2
    cmp #$80
    ror
    sta t2
    lda XA+1
    ror
    sta va+1
    lda XA
    ror
    sta va
    lda va+1
    clc
    adc #128
    sta va+1
    lda #0
    sta wa
    sta ra+1
    lda #WNEAR
    sta wa+1
    lda #$80
    sta ra

    ; the first stretch, from the bottom edge to the first corner: g1 = 256 - f
    lda #0
    sec
    sbc pos+1
    sta t0
    lda #0
    adc #0                  ; (1 when f is 0)
    sta t1
    ; the heading: we've turned f/256 of the way through the first corner already
    lda pos+1
    sta M_A
    lda #0
    sta M_A+1
    ldy vx
    iny
    lda t_cl,y
    sta M_B
    lda t_ch,y
    sta M_B+1
    sec
    lda #0
    sbc M_P+1
    sta SL
    lda #0
    sbc M_P+2
    sta SL+1
    lda #0
    sbc M_P+3
    sta SL+2
    ; XA += SL * g1 / 256
    lda t0
    sta M_A
    lda t1
    sta M_A+1
    MUL_B SL
    clc
    lda XA
    adc M_P+1
    sta XA
    lda XA+1
    adc M_P+2
    sta XA+1
    lda XA+2
    adc M_P+3
    sta XA+2
    ; NU += (pitch - grade) * g1 / 256
    ldy vx
    sec
    lda pitch
    sbc t_gl,y
    sta M_B
    lda pitch+1
    sbc t_gh,y
    sta M_B+1
    clc
    lda NU
    adc M_P+1
    sta NU
    lda NU+1
    adc M_P+2
    sta NU+1
    lda NU+2
    adc M_P+3
    sta NU+2
    lda t0                  ; z = 1 + g1
    sta zz
    lda t1
    clc
    adc #1
    sta zz+1
    inc vx
    inc kk

; ------------------------------------------------- a corner
.corner
    ldx kk
    lda XA+1
    sta pt_xl,x
    lda XA+2
    sta pt_xh,x
    lda NU+1
    sta pt_nl,x
    lda NU+2
    sta pt_nh,x
    lda #0
    sta pt_w,x
    lda cur
    sta pt_clip,x
    cpx #6                  ; from the sixth on, the next even one is where the far part begins
    bcc .do
    cpx fark
    beq .do
    bcs .far
    lda vx
    lsr
    bcs .do
    stx fark
    asl SL                  ; two segments at a time from here
    rol SL+1
    rol SL+2
    jmp .do
.far
    cpx #12                 ; and far off, only every other one of those shows
    bcc .do
    lda vx
    and #2
    beq .do
    jmp .on
.do
    lda #0                  ; 1/z = 2^23 / z
    sta M_N
    sta M_N+1
    sta M_N+3
    lda #$80
    sta M_N+2
    lda zz
    sta M_D
    lda zz+1
    sta M_D+1
    lda M_Q
    ldy M_Q+1
    sta M_A
    sty M_A+1
    MUL_B NU+1              ; rb = 52.5 - NU / z
    sec
    lda #$80
    sbc M_P+1
    sta rb
    lda #HNEAR
    sbc M_P+2
    sta rb+1
    bpl *+5
    jmp .low
    cmp #ROWS-3
    bcc .rok
    lda #ROWS-3
    sta rb+1
    lda #0
    sta rb
.rok
    lda rb+1
    cmp cur
    bne *+5                ; it adds nothing to see
    jmp .low
    bcs *+5
    jmp .low
    lda cur                 ; or it's behind the fog
    cmp fog_row
    bcc *+5
    jmp .low
    lda #<[2*WNEAR]
    sta M_B
    lda #>[2*WNEAR]
    sta M_B+1
    lda M_P+1
    sta wb
    lda M_P+2
    sta wb+1
    MUL_B XA+1              ; vb = 128 + XA / z, 1 to 254
    lda M_P+1
    sta vb
    lda M_P+2
    clc
    adc #128
    tay
    lda M_P+3
    adc #0
    beq .in
    bmi .left
    ldy #254
    bne .out
.left
    ldy #1
.out
    sty vb+1
    jmp .vis
.in
    cpy #1
    bcs .in1
    iny
.in1
    cpy #255
    bne .in2
    dey
.in2
    sty vb+1
    ldx kk
    tya
    sta pt_v,x
    lda wb+1
    sta pt_w,x
    lda rb+1
    sta pt_r,x
    ldy vx
    lda t_it,y
    sta pt_it,x
.vis
    lda fog_row
    cmp rb+1
    bcs .whole
    sbc cur                 ; (carry clear: one less, so)
    adc #1
    sta nrow
    jsr stretch_s
    lda fog_row
    sta cur
    jmp .drawn
.whole
    lda rb+1
    sec
    sbc cur
    sta nrow
    jsr stretch
.drawn
    lda vb+0
    sta va+0
    lda vb+1
    sta va+1
    lda vb+2
    sta va+2
    lda vb+3
    sta va+3
    lda vb+4
    sta va+4
    lda vb+5
    sta va+5
    ldx kk
    lda cur
    sta pt_clip,x
.low
.on
    ldy vx
    lda kk
    cmp fark
    bcc .one
    jmp .two
.one
    ; to the next corner
    ldx #0
    lda t_ch,y
    bpl .cp1
    dex
.cp1
    clc
    lda SL
    adc t_cl,y
    sta SL
    lda SL+1
    adc t_ch,y
    sta SL+1
    txa
    adc SL+2
    sta SL+2
    clc
    lda XA
    adc SL
    sta XA
    lda XA+1
    adc SL+1
    sta XA+1
    lda XA+2
    adc SL+2
    sta XA+2
    sec
    lda pitch
    sbc t_gl,y
    sta t0
    lda pitch+1
    sbc t_gh,y
    sta t1
    ldx #0
    lda t1
    bpl .gp
    dex
.gp
    clc
    lda NU
    adc t0
    sta NU
    lda NU+1
    adc t1
    sta NU+1
    txa
    adc NU+2
    sta NU+2
    inc zz+1
    inc vx
    inc kk
    jmp .corner

.two                        ; two on: SL is for two segments now, and the bend and the grade are as they are here
    if TWO
    lda kk
    cmp #KMAX               ; that was the road's end
    bcc *+5
    jmp .stop
    endif
    lda t_cl,y
    asl
    sta t0
    lda t_ch,y
    rol
    asl t0
    rol
    sta t1
    ldx #0
    cmp #0
    bpl .cp2
    dex
.cp2
    clc
    lda SL
    adc t0
    sta SL
    lda SL+1
    adc t1
    sta SL+1
    txa
    adc SL+2
    sta SL+2
    if TWO
    lda kk
    cmp #KMAX-2
    bcc *+5
    jmp .last
    endif
    clc
    lda XA
    adc SL
    sta XA
    lda XA+1
    adc SL+1
    sta XA+1
    lda XA+2
    adc SL+2
    sta XA+2
    sec
    lda pitch
    sbc t_gl,y
    sta t0
    lda pitch+1
    sbc t_gh,y
    asl t0
    rol
    sta t1
    ldx #0
    lda t1
    bpl .gp2
    dex
.gp2
    clc
    lda NU
    adc t0
    sta NU
    lda NU+1
    adc t1
    sta NU+1
    txa
    adc NU+2
    sta NU+2
    inc zz+1
    inc zz+1
    inc vx
    inc vx
    ldx kk
    inx
    lda #0
    sta pt_w,x
    inx
    stx kk
    cpx far_k
    bcs .end
    jmp .corner
.end
    lda XA+1                ; (for a car past the last)
    sta pt_xl,x
    lda XA+2
    sta pt_xh,x
    lda NU+1
    sta pt_nl,x
    lda NU+2
    sta pt_nh,x
    rts

    if TWO
; The road ends at a distance of KMAX, on the way to the next corner. If it ended at a corner, its last row, and the mountains
; with it, would go up and down as the corners pass
.last
    sec                     ; how far that is, d of the 512 to the corner: 2 d
    lda #0
    sbc zz
    sta t0
    lda #KMAX
    sbc zz+1
    asl t0
    rol
    sta M_A+1
    lda t0
    sta M_A
    lda SL                  ; XA += SL / 4 * 2 d / 256. (SL can be 18 bits)
    sta t2
    lda SL+1
    sta t3
    lda SL+2
    lsr
    ror t3
    ror t2
    lsr
    ror t3
    ror t2
    MUL_B t2
    clc
    lda XA
    adc M_P+1
    sta XA
    lda XA+1
    adc M_P+2
    sta XA+1
    lda XA+2
    adc M_P+3
    sta XA+2
    sec                     ; NU += (pitch - grade) / 2 * 2 d / 256
    lda pitch
    sbc t_gl,y
    sta t0
    lda pitch+1
    sbc t_gh,y
    cmp #$80
    ror
    sta t1
    ror t0
    MUL_B t0
    clc
    lda NU
    adc M_P+1
    sta NU
    lda NU+1
    adc M_P+2
    sta NU+1
    lda NU+2
    adc M_P+3
    sta NU+2
    lda #0
    sta zz
    lda #KMAX
    sta zz+1
    inc kk
    inc kk
    jmp .do
.stop
    ldx kk                  ; nothing stands there
    lda #0
    sta pt_w,x
    sta pt_w-1,x
    rts
    endif

buf_hi .byte >ROWDL,>ROWDL2

; ---------------------------------------------------------------------------
; stretch: the nrow rows from cur, on the line from (va, wa) at ra to (vb, wb) at rb
    SUBROUTINE
stretch
    lda nrow
    cmp #1
    bne .slopes
    lda vb                  ; only one: the far end will do
    sta va
    lda vb+1
    sta va+1
    lda wb
    sta wa
    lda wb+1
    sta wa+1
    lda #0
    sta sv
    sta sv+1
    sta sw
    sta sw+1
    jmp .rows
stretch_s                   ; (not all of it)
.slopes
    sec
    lda rb
    sbc ra
    sta M_D
    lda rb+1
    sbc ra+1
    sta M_D+1
    ldx #0
    stx M_N
    sec
    lda vb
    sbc va
    sta M_N+1
    lda vb+1
    sbc va+1
    sta M_N+2
    bcs .s1
    dex
.s1
    stx M_N+3
    lda M_Q
    sta sv
    lda M_Q+1
    sta sv+1
    sec
    lda wb
    sbc wa
    sta M_N+1
    lda wb+1
    sbc wa+1
    sta M_N+2
    ldx #0
    bcs .s2
    dex
.s2
    stx M_N+3
    lda M_Q
    sta sw
    lda M_Q+1
    sta sw+1
    ; to the middle of the first row
    sec
    lda #0
    sbc ra
    sta M_A
    lda cur
    adc #0                  ; cur + 1, less the borrow
    sec
    sbc ra+1
    sta M_A+1
    MUL_B sv
    clc
    lda va
    adc M_P+1
    sta va
    lda va+1
    adc M_P+2
    sta va+1
    MUL_B sw
    clc
    lda wa
    adc M_P+1
    sta wa
    lda wa+1
    adc M_P+2
    sta wa+1
.rows
    ldy far_k
    cpy #CLEAR
    bcs .pal
    ldy kk                  ; in fog the far part has the mountains' palette, and no stripes: the widths there are
    cpy #GHOST+1            ; 18 to 47, and the table's first 30 are noughts
    bcc .pal
    lda #$40|[(-21)&31]
    sta RL_PAL+1
    lda #<[rw_mask-18]
    sta RL_MASK+1
    lda #>[rw_mask-18]
    sta RL_MASK+2
.pal
    lda sv                  ; what doesn't change in a stretch goes into the loop itself
    sta RL_SV+1
    lda sv+1
    sta RL_SVH+1
    lda sw
    sta RL_SW+1
    lda sw+1
    sta RL_SWH+1
    ldy yo
    jsr rowloop
    lda rb+1
    sta cur
    rts

; The loop, for nrow rows from Y on. It's in RAM, where its operands can be changed: the stores' pages, by
; pages_set and its own end, and the slopes. RL(x) is where x is there.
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

; ---------------------------------------------------------------------------
; rows_init: every row's next header goes after the road's two
    SUBROUTINE
rows_init
    lda bufr
    beq *+5
    jmp .b
.o SET 0
    REPEAT 6
    lda #[.o*40]+8
.r SET .o
    REPEAT 11
    if .r < 64
    sta rowcur+.r
    endif
.r SET .r+6
    REPEND
.o SET .o+1
    REPEND
    rts
.b
.o SET 0
    REPEAT 6
    lda #[.o*40]+8
.r SET .o
    REPEAT 11
    if .r < 64
    sta rowcur+64+.r
    endif
.r SET .r+6
    REPEND
.o SET .o+1
    REPEND
    rts

; ---------------------------------------------------------------------------
; hills: the mountains on the 8 rows above the ground, and nothing above them
    SUBROUTINE
hills
    lda RL_1+2
    ldx #14
    ldy #7
.p
    sta p_lo1+1,x
    sty p_lo1,x
    dex
    dex
    dey
    bpl .p
    lda scroll+1            ; as the road's rows: from byte s / 4 on, up to 3 pixels to the left
    and #3
    eor #$FF
    clc
    adc #1
    sta t0
    clc
    adc #84
    sta t1
    lda scroll+1
    lsr
    lsr
    sta t2
    ldy yo
    ldx hill_dn             ; as far as they've sunk
    cpx #8
    lda cur
    bcs .bare
.r
    lda t2
    clc
    adc hill_lo,x
    sta (p_lo1),y
    adc #21
    sta (p_lo2),y
    lda #$40|[(-21)&31]     ; palette 2
    sta (p_pw1),y
    eor #7
    sta (p_pw2),y
    lda hill_hi,x
    sta (p_hi1),y
    sta (p_hi2),y
    lda t0
    sta (p_x1),y
    lda t1
    sta (p_x2),y
    tya
    clc
    adc #40
    cmp #240
    bne .n
    inc p_lo1+1
    inc p_pw1+1
    inc p_hi1+1
    inc p_x1+1
    inc p_lo2+1
    inc p_pw2+1
    inc p_hi2+1
    inc p_x2+1
    lda #0
.n
    tay
    inc cur
    lda cur
    cmp #ROWS
    bcs .end
    inx
    if TWO                  ; half as high
    inx
    endif
    cpx #8
    bne .r
.bare
    ora bufr                ; rows with nothing of ours
    tax
.c
    lda rowcur,x
    sec
    sbc #8
    sta rowcur,x
    inx
    txa
    and #ROWS-1
    bne .c
.end
    rts
hill_lo .byte 0,104,0,104,0,104,0,104
hill_hi .byte >PICS,>PICS,>PICS+2,>PICS+2,>PICS+4,>PICS+4,>PICS+6,>PICS+6

; ---------------------------------------------------------------------------
; rows_end: ends every row's list
    SUBROUTINE
rows_end
    ldy #0
    sty tp
    lda shown
    eor #1
    tax
    lda buf_hi,x
    sta tp+1
    ldx bufr
    lda #10
    sta t0
.p
    lda #0
.i SET 0
    REPEAT 6
    ldy rowcur+.i,x
    iny
    sta (tp),y
.i SET .i+1
    REPEND
    inc tp+1
    txa
    clc
    adc #6
    tax
    dec t0
    bne .p
    lda #0                  ; the last page has four
.i SET 0
    REPEAT 4
    ldy rowcur+.i,x
    iny
    sta (tp),y
.i SET .i+1
    REPEND
    rts

    SUBROUTINE              ; a row's page, for each buffer
row_hi
.r SET 0
    REPEAT 64
    .byte >ROWDL+[.r/6]
.r SET .r+1
    REPEND
.r SET 0
    REPEAT 64
    .byte >ROWDL2+[.r/6]
.r SET .r+1
    REPEND

    if TWO == 0
; ---------------------------------------------------------------------------
; picture_done: when the colours change in this one, and it's ready to show
;   grows = the rows of ground
    SUBROUTINE
picture_done
    lda bufr
    asl
    asl
    rol
    tay                     ; the buffer
    lda grows
    sta gtop,y
    sec
    sbc #1
    sta t0                  ; the ground's top row
    ; it needs an interrupt of its own, if it's not the paddle's turn: take the last one's away
    ldx rowdli,y
    bmi .none
    lda #$01
    jsr .setdl
.none
    lda t0
    eor #1                  ; buffer 0 has them on odd rows, 1 on even
    sty t1
    eor t1
    and #1
    sta ev_skip,y
    beq .own
    ldx t0
    txa
    sta rowdli,y
    lda #$81
    jsr .setdl
    jmp .cnt
.own
    lda #$FF
    sta rowdli,y
.cnt
    tya                     ; how many from the first to it: (64 - g) / 2, or (63 - g) / 2
    eor #$FF
    sec
    adc #64
    sec
    sbc t0
    lsr
    clc
    adc t1                  ; and buffer 1's extra one
    sta ev_n,y
    lda t0                  ; and from it to the bottom's
    clc
    adc t1
    lsr
    clc
    adc #1
    sta ev_n+2,y
    lda #1
    sta ready
    rts
.setdl                      ; A into the entry of row X, in the list of lists Y
    sta t2
    txa
    eor #63
    sta t3
    asl
    adc t3
    adc #DLLROWS
    tax
    lda t2
    cpy #0
    bne .d1
    sta dll0,x
    rts
.d1
    sta dll1,x
    rts
    endif
