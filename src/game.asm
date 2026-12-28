; ===========================================================================
; The game. A step is two frames: 30 a second. Counts of time are in frames, so they go by twos;
; speeds are per frame.
; ===========================================================================

ST_TITLE = 0
ST_COUNT = 1
ST_RACE  = 2
ST_OVER  = 3
ST_ENTRY = 4
GRIP     = 256              ; the most the tyres hold in a bend, 1/256 pixel a step
VMAX     = 48               ; the top speed, 1/256 segment a step
KERB     = 96
NSTAGE   = 6
LOCK   = 21                 ; and this many lines from the middle is full lock
TURNED = 6                  ; a paddle that has moved this far is being turned
    if TWO == 0

    SUBROUTINE
game_step
    inc st_t
    inc st_t
    bne .t
    inc st_t+1
.t
    jsr inputs
    lda joyhit
    bpl .noreset
    jsr title_enter
    rts
.noreset
    ldx state
    lda st_hi,x
    pha
    lda st_lo,x
    pha
    rts
st_lo .byte <[s_title-1],<[s_count-1],<[s_race-1],<[s_over-1],<[s_entry-1]
st_hi .byte >[s_title-1],>[s_count-1],>[s_race-1],>[s_over-1],>[s_entry-1]

set_state                   ; A
    sta state
    lda #0
    sta st_t
    sta st_t+1
    rts

; ---------------------------------------------------------------------------
; inputs: joy, joyhit, steer. The wheel is a paddle in the first port, or a joystick
; that turns one for you.
    SUBROUTINE
inputs
    lda joy
    sta joyold
    lda SWCHA
    eor #$FF
    lsr
    lsr
    lsr
    lsr
    sta t0
    lda SWCHB
    eor #$FF
    lsr                     ; reset
    bcc .nr
    pha
    lda t0
    ora #$80
    sta t0
    pla
.nr
    lsr                     ; select
    bcc .ns
    lda t0
    ora #$40
    sta t0
.ns
    lda haspad
    bne .pad
    lda INPT4
    bmi .got
    lda t0
    ora #$10
    sta t0
    bne .got
.pad                        ; the paddles' buttons are a joystick's right and left. Either is the gas
    lda t0
    and #$0C
    beq .ng
    lda #$10
.ng
    sta t1
    lda t0
    and #$C0
    ora t1
    sta t0
    ; and the wheel is the one that was last turned: whichever is in your hands
    ldx #1
.turn
    sec
    lda pval,x
    sbc wref,x
    bcs .up
    eor #$FF
    adc #1
.up
    cmp #TURNED
    bcc .still
    lda pval,x
    sta wref,x
    stx wheel
    lda #1
    sta turned
.still
    dex
    bpl .turn
.got
    lda t0
    sta joy
    lda joyold
    eor #$FF
    and joy
    sta joyhit
    and #$40                ; SELECT: on the title, NORMAL or HARD. Then it turns the wheel's direction round
    beq .nosel
    lda state
    bne .rev
    lda hard
    eor #1
    sta hard
    lda #SFX_BEEP
    jsr sfx
    jsr title_text
    jmp .nosel
.rev
    lda rev
    eor #1
    sta rev
    lda #SFX_BEEP
    jsr sfx
    lda #ROW_REV
    jsr say
.nosel
    lda haspad
    beq .joy
    ; the paddle: clockwise charges faster. 21 lines either way is full lock
    ldx wheel
    lda wcentre,x
    sec
    sbc pval,x
    ldx rev
    beq .r1
    jsr neg
.r1
    sta wpos
    cmp #0                  ; (the flags were rev's)
    bmi .neg
    cmp #LOCK+1
    bcc .x3
    lda #64
    bne .set
.neg
    cmp #256-LOCK
    bcs .x3
    lda #256-64
    bne .set
.x3
    asl
    clc
    adc wpos
.set
    sta steer
    rts
.joy
    ldx #0
    lda joy
    and #$04
    beq .nl
    ldx #256-54
.nl
    lda joy
    and #$08
    beq .nri
    ldx #54
.nri
    txa
    ldy steer
    ldx #6
    cmp #0
    bne .e
    ldx #12
.e
    jsr ease
    sta steer
    rts

    endif
; ---------------------------------------------------------------------------
; drive: a step of our car. autop: it drives itself
    SUBROUTINE
drive
    lda crash
    beq .go
    dec crash
    dec crash
    lda speed+1             ; sliding to a stop
    lsr
    lsr
    lsr
    sta t0
    lda speed
    sec
    sbc #180
    sta speed
    lda speed+1
    sbc t0
    bcs .cs
    lda #0
    sta speed
.cs
    sta speed+1
    lda crash
    bne .cr
    lda #0                  ; back on the road, from a standstill
    sta px
    sta px+2
    sta speed
    sta speed+1
    lda #50
    bit crside
    bpl .cside
    lda #$FF
    sta px+2
    lda #256-50
.cside
    sta px+1
.cr
    jmp .move
.go
    lda hurt                ; bumped: the gas does nothing for a while. The wheel still does
    beq .well
    dec hurt
    bpl .sp
.well
    ; the gas: the pull is less the faster we go
    if TWO
    lda state
    cmp #ST_OVER
    bcs .coast
    endif
    lda autop
    if TWO                  ; the computer takes it easy
    beq .hand
    lda speed+1
    cmp ai_cap
    bcc .gas
    bcs .coast
.hand
    else
    bne .gas
    endif
    lda state
    cmp #ST_OVER
    bcs .coast
    lda joy
    and #$02
    bne .brake
    lda joy
    and #$10
    beq .coast
.gas
    lda #VMAX
    sec
    sbc speed+1
    clc
    adc #10
    asl
    clc
    adc speed
    sta speed
    bcc .top
    inc speed+1
.top
    lda speed+1
    cmp #VMAX
    bcc .sp
    lda #VMAX
    sta speed+1
    lda #0
    sta speed
    jmp .sp
.brake
    lda #170
    bne .slow
.coast
    lda #88
.slow
    jsr slower
.sp
    ; off the road
    lda #0
    sta offr
    jsr px_abs
    cmp #KERB+8
    bcc .onroad
    inc offr
    lda skid                ; (sliding, nothing slows it: it goes on into what's there)
    bne .onroad
    lda speed+1
    cmp #18
    bcc .onroad
    lda #230
    jsr slower
.onroad
    lda autop
    beq .steer
    if TWO
    lda state
    cmp #ST_RACE
    bne .pull
    jmp .move               ; (ai has steered)
.pull
    endif
    ; it finds the middle by itself, and shows its wheel turned
    lda #0
    sta skid
    ldy lastseg
    iny
    lda t_ch,y
    asl
    asl
    sta steer
    sec                     ; px -= px / 64
    lda px+1
    asl
    lda px+2
    rol
    sta t1
    lda px+1
    asl
    sta t0
    lda px
    sbc t0
    sta px
    lda px+1
    sbc t1
    sta px+1
    lda px+2
    ldx t1
    bpl .ap
    sbc #$FF
    jmp .ap1
.ap
    sbc #0
.ap1
    sta px+2
    jmp .move
.steer
    ; px += steer x speed / 4 (8.8)
    ldx #0
    lda steer
    sta M_A
    bpl .st1
    dex
.st1
    stx M_A+1
    lda speed+1
    ldy #0
    asl                     ; x 64 / 256
    asl
    asl
    sta M_B
    bcc .st2
    iny                     ; (not INC M_B+1: what's read there is the product)
.st2
    sty M_B+1
    lda M_P+2               ; steer x speed x 8, / 16
    cmp #$80
    ror
    sta t1
    lda M_P+1
    ror
    sta t2
    lda M_P
    ror
    sta t3
    ldy #3
.sh
    lda t1
    cmp #$80
    ror t1
    ror t2
    ror t3
    dey
    bne .sh
    clc
    lda px
    adc t3
    sta px
    lda px+1
    adc t2
    sta px+1
    lda px+2
    adc t1
    sta px+2
    ; and the bend pushes out: px -= curve x speed^2 (docs/ENGINE.md)
    lda speed+1
    sta M_A
    ldy #0
    sty M_A+1
    lda M_P+1               ; speed x (speed x 8, there still) / 256, x 3 / 8
    lsr
    lsr
    sta t4
    lsr
    clc
    adc t4
    sta M_B
    sty M_B+1
    ldy lastseg
    iny
    lda t_cl,y
    sta M_A
    lda t_ch,y
    sta M_A+1
    lda M_P+3
    sta t2                  ; its sign
    bpl .pos
    sec
    lda #0
    sbc M_P+1
    sta t0
    lda #0
    sbc M_P+2
    jmp .size
.pos
    lda M_P+1
    sta t0
    lda M_P+2
.size
    sta t1
    ; more than the tyres can hold, and they slide: nine times as far for what's over
    ldx #0
    sec
    lda t0
    sbc #<GRIP
    sta t3
    lda t1
    sbc #>GRIP
    bcc .grip
    sta t4
    inx
    asl t3                  ; x 8
    rol t4
    asl t3
    rol t4
    asl t3
    rol t4
    clc
    lda t0
    adc t3
    sta t0
    lda t1
    adc t4
    sta t1
.grip
    stx skid                ; smoke, and a squeal
    bit t2
    bmi .outr
    sec
    lda px
    sbc t0
    sta px
    lda px+1
    sbc t1
    sta px+1
    lda px+2
    sbc #0
    jmp .slid
.outr
    clc
    lda px
    adc t0
    sta px
    lda px+1
    adc t1
    sta px+1
    lda px+2
    adc #0
.slid
    sta px+2
.move
    ; the shoulder's end
    jsr px_abs
    cmp #165
    bcc .in
    lda px+2
    bmi .lf
    lda #165
    sta px+1
    bne .in
.lf
    lda #256-165
    sta px+1
.in
    ; along the road
    lda speed
    asl
    sta t0
    lda speed+1
    rol
    sta t1
    clc
    lda pos
    adc t0
    sta pos
    lda pos+1
    adc t1
    sta pos+1
    bcc .same
    inc pos+2
    bne .p3
    inc pos+3
.p3
    if TWO                  ; only for whoever's in front
    sec
    lda gen
    sbc pos+2
    tay
    lda gen+1
    sbc pos+3
    bne .made
    cpy #KMAX+4
    bcs .made
    endif
    jsr seg_make
.made
    jsr new_seg
.same
    ; the camera leans with the hill
    ldy pos+2
    iny
    iny
    sec
    lda t_gl,y
    sbc pitch
    sta t0
    lda t_gh,y
    sbc pitch+1
    ldx #4
.ps
    cmp #$80
    ror
    ror t0
    dex
    bne .ps
    tay
    clc
    lda t0
    adc pitch
    sta pitch
    tya
    adc pitch+1
    sta pitch+1
    ; the mountains go round with the bends
    lda speed+1
    sta M_A
    lda #0
    sta M_A+1
    ldy lastseg
    iny
    lda t_cl,y
    sta M_B
    lda t_ch,y
    sta M_B+1
    lda M_P+2               ; / 32
    lsr
    lda M_P+1
    ror
    sta t0
    lda M_P+2
    cmp #$80
    ror
    sta t1
    ldx #2
.ms
    lda t1
    cmp #$80
    ror t1
    ror t0
    dex
    bne .ms
    clc
    lda scroll
    adc t0
    sta scroll
    lda scroll+1
    adc t1
    sta scroll+1
    ; the engine: four gears
    ldx #0
    lda speed+1
.gr
    cmp gear_top,x
    bcc .gin
    inx
    cpx #3
    bne .gr
.gin
    stx gear
    lda gear_top,x
    sec
    sbc speed+1
    clc
    adc #7
    sta eng_f
    lda #0
    ldy autop
    bne .ev
    lda #3
    ldy speed+1             ; not so loud on a long run
    cpy #40
    bcc .ev
    lda #2
.ev
    sta eng_v
    rts
gear_top .byte 12,24,37,49

; px_abs: how far we are from the middle, in A
    SUBROUTINE
px_abs
    lda px+1
    bit px+2
    bpl .r
neg
    eor #$FF
    clc
    adc #1
.r
    rts

; slower: by A / 256 a frame
    SUBROUTINE
slower
    sta t0
    jsr .once
.once
    lda speed
    sec
    sbc t0
    sta speed
    bcs .r
    lda speed+1
    beq .stop
    dec speed+1
    rts
.stop
    sta speed
.r
    rts

; new_seg: we've come to a corner. Is there something we'd hit?
    SUBROUTINE
new_seg
    lda pos+2
    sta lastseg
    lda autop
    bne .r
    if TWO == 0
    lda #2
    jsr add
    endif
    ldy lastseg
    lda t_it,y
    beq .r
    sta t0
    and #FAR_
    bne .r
    jsr px_abs
    cmp #112
    bcc .r
    lda t0
    bit px+2
    bmi .left
    asl                     ; (right is bit 7, left bit 6)
    bcc .r
    bcs .hit
.left
    asl
    bpl .r
.hit
    lda t0
    and #7
    cmp #3
    bne crash_now
    lda speed+1             ; something low: it only slows us
    lsr
    jmp bumped
.r
    rts
FAR_ = $20

crash_now
    lda crash
    bne .r
    lda #CRASHED
    sta crash
    lda #0
    sta skid
    lda px+2
    sta crside
    lda #0
    sta chain
    lda #SFX_CRASH
    jmp sfx

    if TWO == 0
; add: A tens to the score
    SUBROUTINE
add
    clc
    adc score
    sta score
    bcc .r
    inc score+1
    bne .r
    lda #$FF                ; that's all there's room for: 655350
    sta score
    sta score+1
.r
    rts

    endif
; ---------------------------------------------------------------------------
    SUBROUTINE
traffic
    if TWO == 0
    lda chain_t
    beq .nc
    dec chain_t
    dec chain_t
    bne .nc
    lda #0
    sta chain
.nc
    endif
    lda round               ; lane changes: the further we get, the more. 24 in 256 steps, and 12 more a stage
    beq .r0
    lda #NSTAGE
.r0
    clc
    adc stage
    asl
    asl
    sta swap
    asl
    adc swap
    adc #24
    sta swap
    ldx #NCAR-1             ; 6 cars, 8 by the last stage, and then 9
    lda round
    bne .all
    lda stage
    lsr
    adc #5
    tax
.all
    txa                     ; and the quicker they are about it: 2 to 4 pixels a step
    lsr
    sta cstep
    jsr neg
    sta cstepl
    if TWO
    ldx carhi               ; (that one's the other player)
    dex
    else
    lda round               ; Palm Coast is the slowest to draw, and with nine a third of its pictures were late: so seven there
    beq .many
    lda stage
    bne .many
    ldx #NCAR-3
.many
    cpx cars                ; one too many goes when it's out of sight, not before our eyes at the gate
    bcs .cars
    ldx cars
    lda car_h,x
    cmp #CARSEE
    bcc .cars
    cmp #24
    bcs .cars
    dex
.cars
    stx cars
    endif
.car
    ; its speed, less ours
    sec
    lda car_vl,x
    sbc speed
    sta t0
    lda car_vh,x
    sbc speed+1
    ldy #0
    bcs .fast
    dey
.fast
    asl t0
    rol
    sta t1
    clc
    lda car_f,x
    adc t0
    sta car_f,x
    lda car_l,x
    adc t1
    sta car_l,x
    tya
    adc car_h,x
    sta car_h,x
    bmi .behind
    cmp #24                 ; it's leaving us behind: it waits, out of sight
    bcc .see
    lda #23
    sta car_h,x
.see
    ; it changes lanes now and then
    lda car_to,x            ; (the lanes are 58 apart: there's no overflow)
    sec
    sbc car_x,x
    beq .steady
    bmi .lt
    cmp cstep
    bcc .mv
    lda cstep
    bcs .mv
.lt
    cmp cstepl
    bcs .mv
    lda cstepl
.mv
    clc
    adc car_x,x
    sta car_x,x
    jmp .near
.steady
    lda car_h,x             ; in sight
    cmp #2
    bcc .near
    cmp #14                 ; (further off it's too small to notice)
    bcs .near
    lda M_RND
    cmp swap
    bcs .near
    jsr change
.near
    lda car_h,x
    bne .next
    lda car_l,x
    cmp #$50
    bcs .next
    jsr touch
    jmp .next
.behind
    lda car_past,x
    bne .was
    inc car_past,x
    lda autop
    bne .was
    jsr passed
.was
    lda car_h,x             ; out of sight: it's somewhere ahead now. (If it stayed there it would come past
    cmp #$FF                ; when we've hit something, and look like another of the one we hit)
    bne .gone
    lda car_l,x
    cmp #$90
    bcs .next
.gone
    jsr car_new
.next
    if TWO
    cpx carlo
    beq .r
    dex
    else
    dex
    bmi .r
    endif
    jmp .car
.r
    rts

; change: car X goes to the next lane, if there's room. From the middle one, it's likely to be ours
    SUBROUTINE
change
    jsr gap                 ; it's in our way: half of them get out of it
    cmp #30
    bcs .go
    lda M_RND
    bmi .stay
.go
    ldy #1
    lda car_x,x
    bne .to
    lda stage
    beq .any
    jsr px_abs
    cmp #30
    bcc .any
    lda px+2
    jmp .side
.any
    lda M_RND
.side
    asl                     ; left 0, right 2
    lda #1
    rol
    eor #1
    asl
    and #2
    tay
.to
    sty t3
    lda lanes,y
    sta t4
    lda car_h,x             ; near us, it doesn't come into our way: that wouldn't be fair
    cmp #4
    bcs .fair
    lda t4
    jsr gap_a
    cmp #50
    bcc .stay
.fair
    stx t5
    if TWO
    ldy carhi
    else
    ldy cars
    endif
.o
    cpy t5
    beq .n
    lda car_to,y
    cmp t4
    bne .n
    lda car_h,y
    sec
    sbc car_h,x
    clc
    adc #2
    cmp #5
    bcc .r                  ; there's one there
.n
    dey
    if TWO
    bmi .free
    cpy carlo
    bcs .o
.free
    else
    bpl .o
    endif
    lda t4
    sta car_to,x
    ldy t3
    lda lane_v,y
    clc
    adc round
    adc stage
    sta car_vh,x
.r
.stay
    rts

; gap: how far to the side of us car X is, in A
    SUBROUTINE
gap
    lda car_x,x
gap_a                       ; (or a car at A)
    ldy #0
    cmp #$80
    bcc .p
    dey
.p
    sec
    sbc px+1
    sta t0
    tya
    sbc px+2
    bpl .r
    lda t0
    jmp neg
.r
    lda t0
    rts

    SUBROUTINE
touch                       ; car X is right in front of us
    if TWO                  ; (the computer isn't let off, but on the title)
    lda state
    cmp #ST_RACE
    bne .r
    lda crash
    else
    lda autop
    ora crash
    endif
    bne .r
    jsr gap
    if TWO
    cmp #34
    else
    cmp #40                 ; (they're 48 wide: a scrape is let off)
    endif
    bcs .r
    lda car_vh,x
    cmp speed+1
    bcs .r
    lsr                     ; into the back of it: we drop to half its speed, and it's pushed on
    tay
    lda #$58
    sta car_l,x
    tya
bumped                      ; (into something low, too. A: the speed that's left)
    sta speed+1
    lda #HURT
    sta hurt
    if TWO == 0
    lda #0
    sta chain
    endif
    txa
    pha
    lda #SFX_BUMP
    if TWO
    jsr sfx
    pla
    tax
    else
    bne sfx_x
    endif
.r
    rts

    if TWO
passed
    rts
    else
    SUBROUTINE
passed                      ; car X: 100 points, times the passes in a row; twice that if it was close
    lda crash
    bne .r
    lda speed+1
    cmp #10
    bcc .r
    lda chain
    cmp #8
    bcs .full
    inc chain
.full
    lda #150
    sta chain_t
    jsr gap
    ldy #10
    cmp #60
    bcs .far
    ldy #20
.far
    sty closep
    sty M_A
    lda #0
    sta M_A+1
    sta M_B+1
    lda chain
    sta M_B
    lda M_P
    jsr add
    txa
    pha
    jsr say_pass
    lda #SFX_PASS
    ldy closep
    cpy #20
    bne .s
    lda #SFX_CLOSE
.s
sfx_x
    jsr sfx
    pla
    tax
.r
    rts

; ---------------------------------------------------------------------------
; The states
    SUBROUTINE
title_enter
    lda #ST_TITLE
    jsr set_state
    jsr black
    lda #6                  ; the title's letters, in place of the big numbers
    ldx #>logo_rom
    ldy #<logo_rom
    jsr cells_load
    lda #0
    sta stage
    sta round
    sta haspad
    sta pgood
    sta score
    sta score+1
    sta eng_v
    lda #1
    sta autop
    jsr stage_load
    lda #20
    sta speed+1
    jsr hud_clear           ; its big numbers are the title's letters now
    jsr text_clear
    jsr title_text
    lda #MUS_TITLE
    jsr mus_play
    jmp light

    SUBROUTINE
s_title
    lda pgood               ; is there a paddle? It charges, frame after frame
    cmp #24
    bcs .there
    ldx pval                ; they're not steady yet
    stx wref
    ldx pval+1
    stx wref+1
    ldx #0
    stx wheel
    stx turned
.there
    lda #0
    rol
    cmp haspad
    sta haspad
    bne .new
    lda st_t
    bne .same
.new
    jsr title_text          ; now and then: the high scores, or how to play
.same
    lda st_t+1              ; (not at once: the button may be down still)
    bne .ok
    lda st_t
    cmp #40
    bcc .go
.ok
    lda haspad
    beq .stick
    lda SWCHA
    eor #$FF
    lsr
    lsr
    lsr
    lsr
    and #$0C                ; either button
    beq .go
    ldx turned              ; no wheel turned yet: the one that button's on
    bne .known
    ldx #0
    and #$08
    bne .first
    inx
.first
    stx wheel
.known
    ldx #1                  ; and where the wheels are now is straight on
.cen
    lda pval,x
    cmp #28+LOCK            ; (it's 28 to 157, and there must be room to turn both ways)
    bcs .c1
    lda #28+LOCK
.c1
    cmp #157-LOCK
    bcc .c2
    lda #157-LOCK
.c2
    sta wcentre,x
    dex
    bpl .cen
    bne .start
.stick
    lda joyhit
    and #$10
    beq .go
.start
    lda #0
    sta score
    sta score+1
    sta late
    sta late+1
    lda hard                ; HARD starts in the second round
    sta round
    lda first
    sta stage
    jmp stage_enter
.go
    jsr drive
    jmp traffic

; stage_enter: the stage's start
    SUBROUTINE
stage_enter
    jsr black
    lda #6
    ldx #>[font_rom+192]
    ldy #<[font_rom+192]
    jsr digits_load
    lda #0
    sta autop
    jsr stage_load
    lda i_time
    sta timer
    lda #60
    sta tsub
    lda #ST_COUNT
    jsr set_state
    jsr text_clear
    jsr hud_start
    lda #1
    ldx #<i_name
    ldy #>i_name
    jsr row_name
    jsr mus_stop            ; only the engine, until GO
    jmp light

    SUBROUTINE
s_count
    lda st_t
    ldx #0
    cmp #2
    beq .n
    inx
    cmp #62
    beq .n
    inx
    cmp #122
    beq .n
    cmp #182
    bne .r
    lda #ROW_GO
    jsr say
    lda #SFX_GO
    jsr sfx
    lda i_song
    jsr mus_play
    lda #ST_RACE
    jmp set_state
.n
    txa
    clc
    adc #ROW_3
    jsr say
    lda #SFX_BEEP
    jsr sfx
.r
    lda #2                  ; ticking over
    sta eng_v
    ldx #18
    lda joy
    and #$10
    beq .i
    ldx #9
.i
    stx eng_f
    rts

    SUBROUTINE
s_race
    jsr drive
    jsr traffic
    dec tsub
    dec tsub
    bne .t
    lda #60
    sta tsub
    dec timer
    beq .over
    lda timer
    cmp #11
    bcs .t
    lda #SFX_BEEP
    jsr sfx
.t
    rts                     ; (the gate's in load_step)
.over
    lda #ROW_OVER
    jsr say
    lda #MUS_OVER
    jsr mus_play
    lda #ST_OVER
    jmp set_state

    SUBROUTINE
s_over
    jsr drive
    jsr traffic
    lda #0
    sta eng_v
    lda st_t+1
    beq .r
    ldx #0                  ; a high score?
.h
    lda score
    cmp hs_l,x
    lda score+1
    sbc hs_h,x
    bcs .yes
    inx
    cpx #5
    bne .h
    jmp title_enter
.yes
    stx hs_place
    ldy #4                  ; the ones below move down
.d
    cpy hs_place
    beq .in
    lda hs_l-1,y
    sta hs_l,y
    lda hs_h-1,y
    sta hs_h,y
    lda hs_n-1,y
    sta hs_n,y
    lda hs_n+4,y
    sta hs_n+5,y
    lda hs_n+9,y
    sta hs_n+10,y
    dey
    bpl .d
.in
    lda score
    sta hs_l,y
    lda score+1
    sta hs_h,y
    lda #"A"
    sta initials
    lda #0
    sta ent
    lda #ENT_SLOW
    sta ent_t
    lda #ST_ENTRY
    jsr set_state
    jsr text_clear
    lda #ROW_NAME
    jsr say
    lda #MUS_TITLE
    jmp mus_play
.r
    rts

; three letters: held to a side, the wheel steps through them, and stops anywhere near the middle. The button takes one
ENT_DEAD = 9*3              ; 9 lines either way, of the 21 to full lock, are the middle
ENT_SLOW = 10               ; steps to a letter: three a second
ENT_FAST = 5                ; and at full lock
    SUBROUTINE
s_entry
    lda ent_t               ; (it counts in the middle too, so a wheel that trembles at its edge goes no faster)
    beq .now
    dec ent_t
.now
    lda haspad
    beq .stick
    lda steer
    jmp .lean
.stick
    lda joy
    and #$0F
    bne .held
    sta ent_t               ; each push counts
    beq .lean
.held
    and #$0A                ; right or down
    beq .back
    lda #54
    bne .lean
.back
    lda #256-54
.lean
    ldx #1                  ; which way, and how far
    cmp #$80
    bcc .far
    ldx #256-1
    eor #$FF
    adc #0                  ; (carry's set)
.far
    cmp #ENT_DEAD
    bcc .drive
    ldy ent_t
    bne .drive
    ldy #ENT_SLOW
    cmp #60
    bcc .slow
    ldy #ENT_FAST
.slow
    sty ent_t
    txa
    ldx ent
    clc
    adc initials,x
    cmp #"Z"+1
    bcc .n3
    lda #"A"
.n3
    cmp #"A"
    bcs .n4
    lda #"Z"
.n4
    sta initials,x
.drive
    jsr drive
    lda #0
    sta eng_v
.btn
    jsr entry_text
    lda st_t+1
    bne .may
    lda st_t
    cmp #30
    bcc .r
.may
    lda joyhit
    and #$10
    beq .r
    lda #SFX_PASS
    jsr sfx
    ldx ent
    inx
    stx ent
    cpx #3
    beq .done
    lda initials-1,x
    sta initials,x
.r
    rts
.done
    ldx hs_place
    lda initials
    sta hs_n,x
    lda initials+1
    sta hs_n+5,x
    lda initials+2
    sta hs_n+10,x
    jsr save_store
    jmp title_enter
    endif
