; ===========================================================================
; Two players, one above the other: a race to the gate. Only in the two-player cart (tools/build.py --two).
; docs/TWO_PLAYER.md
;
; drive, traffic, road and the rest know of one player: steer to autop, and own2, are whoever's turn it is, and swap_me
; changes them for the other's. The cars are two sets in the same tables, and the last of each set is the other player.
; ===========================================================================

ROW_WIN  = 4
ROW_LOSE = 5
ROW_MWIN = 6
ROW_MLOSE = 7
ROW_SEL  = 8                ; who plays: this and `hard`, 0 to 2. (It's ORed)
VERSUS   = 2                ; `hard`, when it's player against player
T_HUD    = 0                ; the rows of text: the top player's two, and the bottom one's
T_MSG    = 40
T_HUD2   = 80
T_MSG2   = 120
T_CLOCK  = 33               ; the clock's place in the messages' rows, which only go that far
AHEAD    = 4                ; how many cars each has ahead: the same ones, when they're near each other
DIVWAIT  = 23               ; x 5 cycles
DIVIDER  = $40              ; in ev_w
MATCH    = 4                ; races won, and it's over: the best of seven
PATIENCE = 225              ; how long the other has to get home too, in fours of steps: 30 seconds
LEAD     = 200              ; segments, and the race is won: 17 seconds at full speed

; ---------------------------------------------------------------------------
    SUBROUTINE
swap_me                     ; (five times a picture, so it has no loop)
.i SET 0
    REPEAT OWN_N
    ldx steer+.i
    lda own_sv+.i
    stx own_sv+.i
    sta steer+.i
.i SET .i+1
    REPEND
.i SET 0
    REPEAT OWN2_N
    ldx own2+.i
    lda own2_sv+.i
    stx own2_sv+.i
    sta own2+.i
.i SET .i+1
    REPEND
    lda me
    eor #1
who                         ; A's the one whose turn it is
    sta me
    tax
    lda who_row,x
    sta vbase
    rts
who_row .byte 32,0

; rel: how far each car is from the one whose turn it is
    SUBROUTINE
rel
    ldx #RIVAL-1
.c
    sec
    lda ab_l,x
    sbc pos+1
    sta car_l,x
    lda ab_h,x
    sbc pos+2
    sta car_h,x
    dex
    bpl .c
; rival: and the other player's car, as the last of them
rival
    ldx #RIVAL
POS = pos - steer
PXX = px - steer
    sec
    lda own_sv+POS+1
    sbc pos+1
    sta car_l,x
    lda own_sv+POS+2
    sbc pos+2
    sta car_h,x
    lda own_sv+POS+3
    sbc pos+3
    beq .ahead              ; not more than 127 either way
    cmp #$FF
    bne .far
    lda car_h,x
    bpl .far
    bmi .there
.ahead
    lda car_h,x
    bpl .there
.far
    lda #$80
    sta car_h,x
.there
    lda own_sv+PXX+1        ; (on the grass it can be too far out for a byte)
    ldy own_sv+PXX+2
    bmi .left
    cmp #126
    bcc .x
    lda #126
    bne .x
.left
    cmp #130
    bcs .x
    lda #130
.x
    sta car_x,x
    sta car_to,x
    lda own_sv+1
    sta car_vl,x
    lda own_sv+2
    sta car_vh,x
    lda #0
    sta car_kind,x
    rts

; traffic: eight cars for both. They move once a step, and then each player sees how far they are, and meets them. One that neither can use, being
; behind them or far off, goes where neither sees it come, ahead of whoever has too few
    SUBROUTINE
traffic
    lda stage               ; lane changes: 24 in 256 steps, and 12 more a stage
    asl
    asl
    sta swap
    asl
    adc swap
    adc #24
    sta swap
    lda me
    bne .moved
    ldx #RIVAL-1
.car
    lda car_vl,x
    asl
    sta t0
    lda car_vh,x
    rol
    sta t1
    clc
    lda ab_f,x
    adc t0
    sta ab_f,x
    lda ab_l,x
    adc t1
    sta ab_l,x
    bcc .same
    inc ab_h,x
.same
    lda car_to,x            ; on its way to another lane? (They're 62 apart: there's no overflow)
    sec
    sbc car_x,x
    beq .steady
    bmi .lt
    cmp #3                  ; 3 pixels a step
    bcc .mv
    lda #3
    bcs .mv
.lt
    cmp #256-3
    bcs .mv
    lda #256-3
.mv
    clc
    adc car_x,x
    sta car_x,x
.steady
    dex
    bpl .car
.moved
    jsr rel
    lda #0
    sta t6                  ; how many are ahead of us,
    lda #$FF
    sta t7                  ; and one that's to spare
    ldx #RIVAL-1
.c
    lda car_h,x
    clc
    adc #1
    cmp #25
    bcs .far
    inc t6
    cmp #15                 ; it changes lanes now and then, in sight and not just in front of either
    bcs .next
    cmp #3
    bcc .near
    lda car_to,x
    cmp car_x,x
    bne .next
    lda ab_h,x
    sec
    sbc own_sv+POS+2
    cmp #4
    bcc .next
    lda M_RND
    cmp swap
    bcs .next
    jsr change
    jmp .next
.near
    lda car_l,x
    ldy car_h,x
    beq .front
    bpl .next
    cmp #$50                ; coming up behind us, and we're slow: it stays there, out of sight, until its way is clear
    bcc .next
    jsr gap
    cmp #34
    bcs .next
    lda pos+1
    sbc #$AF                ; (carry clear)
    sta ab_l,x
    lda pos+2
    sbc #0
    sta ab_h,x
    jmp .next
.front
    cmp #$50
    bcs .next
    jsr touch
    jmp .next
.far
    lda ab_h,x              ; does the other need it?
    sec
    sbc own_sv+POS+2
    clc
    adc #1
    cmp #25
    bcc .next
    stx t7
.next
    dex
    bpl .c
    ldx t7
    bmi .r
    lda t6
    cmp #AHEAD
    bcs .r
    jmp car_new
.r
    rts

; ---------------------------------------------------------------------------
; picture: both halves
    SUBROUTINE
picture
    lda due                 ; pictures take three frames and steps two, so every other one is drawn from half a step further on: or the road
    cmp #1                  ; would go by in jerks
    beq *+4
    lda #0
    sta behind
    jsr .buf
    jsr rows_init
    jsr .half
    jsr .half
    jsr .buf
    jsr rows_end
    jmp picture_two
.buf
    lda shown
    eor #1
    lsr
    ror
    lsr
    sta bufr
    rts
.half
    jsr rel                 ; (as far from us as at the step)
    ldx #3
.keep
    lda pos,x
    sta pos_sv,x
    dex
    bpl .keep
    lda behind
    beq .on
    clc
    lda pos
    adc speed
    sta pos
    lda pos+1
    adc speed+1
    sta pos+1
    bcc .on
    inc pos+2
    bne .on
    inc pos+3
.on
    lda me
    asl
    tax
    lda pos+1
    sta seen_at,x
    lda pos+2
    sta seen_at+1,x
    jsr bucket
    jsr road
    ldx me
    lda cur
    sta grow2,x
    jsr hills
    jsr things
    jsr us
    ldx #3
.back
    lda pos_sv,x
    sta pos,x
    dex
    bpl .back
    jsr hud_show
    jmp swap_me

; picture_two: what the interrupts do down the screen, in the buffer that's done. In units of two lines from the top row of the upper half:
; that half's 32, 16 of black and sky, and the lower half's 32. Buffer 0 has an interrupt at every even one, and 1 at every odd one, and those look
; at the paddles, so they're timed evenly through the middle. Buffer 1 has one more at 0, 32 and 80. The ground's top row has one of its own where it needs one.
    SUBROUTINE
picture_two
    ldy #0
    lda bufr
    beq *+3
    iny
    sty t1                  ; the buffer
    tya
    asl
    asl
    asl
    sta t4                  ; its eight
    lda grow2
    ldx #0
    jsr .ground             ; A = its interrupts from the half's first to the ground, t5 those that are paddles'
    ldx t4
    sta ev_c,x
    lda t6
    sta ev_w,x
    lda #16                 ; then to the end of the half
    sec
    sbc t5
    clc
    adc t1
    sta ev_c+1,x
    lda grow2+1
    ldx #1
    jsr .ground
    ldx t4
    clc
    adc #2                  ; (from 44 or 45 to 48, and on)
    sta ev_c+5,x
    lda t1
    beq .b0
    dec ev_c+5,x
.b0
    lda t6
    sta ev_w+5,x
    lda #16
    sec
    sbc t5
    clc
    adc t1
    sta ev_c+6,x
    lda i_road
    sta ev_col,x
    sta ev_col+5,x
    lda sky_col+2
    sta ev_col+2,x
    lda sky_col+3
    sta ev_col+3,x
    lda sky_col+4
    sta ev_col+4,x
    ldy t1
    lda mid_w1,y
    sta ev_w+1,x
    lda mid_c2,y
    sta ev_c+2,x
    lda mid_w2,y            ; the sky's at 37, 41 and 45. Buffer 0's interrupts are at 36, 40 and 44, so they wait two lines more
    sta ev_w+2,x
    sta ev_w+3,x
    sta ev_w+4,x
    lda mid_end,y
    sta ev_w+6,x
    lda #2
    sta ev_c+3,x
    sta ev_c+4,x
    lda #1
    sta ready
    rts
mid_w1  .byte DIVIDER,$80|DIVIDER   ; at 32: the sky
mid_c2  .byte 2,3
mid_w2  .byte 3,1
mid_end .byte $7F,$FF

.ground                     ; A rows of ground, half X (0 the upper)
    sta t0
    stx t2
    lda t1
    asl
    adc t2
    tay                     ; which rowdl2
    ldx rowdl2,y            ; the last one's interrupt goes
    bmi .none
    lda #$01
    jsr .setdl
.none
    lda #32
    sec
    sbc t0
    sta t3                  ; the unit of its top row, from the half's first
    lda #0
    sta t6
    lda t3
    clc
    adc t1
    lsr                     ; carry: it isn't a paddle's
    sta t5
    lda #$FF
    sta rowdl2,y
    bcc .own
    lda t3                  ; (never the very first)
    clc
    ldx t2
    adc half_at,x
    sta rowdl2,y
    tax
    lda #$81
    jsr .setdl
    lda #$80
    sta t6
    lda t5
    sec
    adc #0
    rts
.own
    lda t5
    rts
half_at .byte 7,7+32+9      ; the halves' first entries in the list of lists

.setdl                      ; A into entry X of buffer t1's list
    pha
    txa
    sta t7
    asl
    adc t7
    tax
    pla
    ldy t1
    bne .d1
    sta dll0,x
    jmp .dx
.d1
    sta dll1,x
.dx
    lda t1                  ; Y as it was
    asl
    adc t2
    tay
    rts

; (dll_two, which makes the two lists of lists, is in boot.asm. MARIA reads this one for every picture, so it stays)
blackdl                     ; both halves of a line, in palette 3's third colour
    .byte <SOLID,$6C,>SOLID,0
    .byte <SOLID,$6C,>SOLID,80
    .byte 0,0

; ---------------------------------------------------------------------------
; The game: ST_TITLE waits for the players, and drives itself; ST_COUNT, ST_RACE; ST_OVER when somebody's home
    SUBROUTINE
load_step                   ; (one stage a race)
    rts

    SUBROUTINE
game_step
    inc st_t
    inc st_t
    bne .t
    inc st_t+1
.t
    lda SWCHB
    eor #$FF
    and #$0B                ; reset, select, pause
    tax
    eor joyold
    stx joyold
    and joyold
    sta joyhit
    lsr
    bcc .noreset
    jmp wait_enter
.noreset
    lsr
    bcc .nosel
    lda state
    bne .nosel              ; (only while choosing a road)
next_road
    lda champ               ; after a match, a new one
    beq .same
    jsr new_match
.same
    ldx stage
    inx
    cpx #NSTAGE
    bne .st
    ldx #0
.st
    stx stage
    jmp wait_stage
.nosel
    tax                     ; (pause, or the state)
    beq .nolev
    lda state
    ora champ
    bne .nolev
    ldx hard                ; who plays: two players, or one and the computer on NORMAL, or on HARD
    inx
    cpx #VERSUS+1
    bne .lev
    ldx #0
.lev
    stx hard
    jsr say_level
.nolev
    lda SWCHA               ; the paddles' buttons: a joystick's right is INPT0's, left INPT1's. 0 is down
    sta t0
    ldx #1
    if PAD0 != 1
    err
    endif
.u
    lda #0
    asl t0
    bcs .up
    lda #$10
.up
    pha
    eor btn,x
    sta btnhit,x
    pla
    sta btn,x
    and btnhit,x
    sta btnhit,x            ; (it's down, and wasn't a step ago)
    dex
    bpl .u
    ldx state
    lda st_hi,x
    pha
    lda st_lo,x
    pha
    rts
st_lo .byte <[s_wait-1],<[s_ready-1],<[s_race-1],<[s_home-1]
st_hi .byte >[s_wait-1],>[s_ready-1],>[s_race-1],>[s_home-1]

set_state                   ; A
    sta state
    lda #0
    sta st_t
    sta st_t+1
    rts

; both: a step for each
    SUBROUTINE
both
    jsr .one
.one
    jsr wheel_in
    lda state
    cmp #ST_COUNT
    beq .still
    jsr ai                  ; (and drive)
    jsr traffic
    jsr meet
    jsr home
.still
    ldx me                  ; what the NMI plays
    lda #0
    ldy state
    beq .q
    ldy autop               ; (the computer's is silent)
    bne .q
    lda eng_v
.q
    sta eng2_v,x
    lda eng_f
    sta eng2_f,x
    lda skid
    ldy state
    bne .s
    lda #0
.s
    sta skid2,x
    jmp swap_me

; ai: the computer's car, when there's only one player. By the players' rules: it slows down for bends, bumps into what it doesn't see in time, and
; can be shoved. How fast it goes is for a close race: slower when it's ahead, and a little faster when it's behind
    SUBROUTINE
ai
    lda autop
    beq .r
    lda state
    beq .r
    cmp #ST_RACE
    bne .home
    ldx me
    lda done,x
    beq .go
.home                       ; it rolls to a stop as straight as it can
    lda #0
    sta steer
    sta skid
.r
    jmp drive
.go
    jsr rel                 ; what's near it
    lda hard
    beq .easy
    ldx #AI_AHEAD           ; HARD: only the bends slow it, and it lifts off for the sharpest one near
    ldy lastseg
    lda #0
    sta t0
.m
    iny
    lda t_ch,y
    bpl .m1
    jsr neg
.m1
    cmp t0
    bcc .m2
    sta t0
.m2
    dex
    bne .m
    lda #AI_BEND
    sec
    sbc t0
    sta ai_cap
    lda race_t              ; and it isn't in a hurry: the road's length x race_t / 2048 is where it means to be, for a race of 68 s
    sta M_A
    lda race_t+1
    sta M_A+1
    lda gate_at
    sta M_B
    lda gate_at+1
    sta M_B+1
    lda M_P+2
    sta t1
    lda M_P+1
    lsr t1
    ror
    lsr t1
    ror
    lsr t1
    ror
    sta t1
    lda pos+2
    sec
    sbc t1
    bmi .look
    sta t1                  ; ahead of that: the further, the slower
    lda #AI_TOP
    sbc t1                  ; (carry's set)
    cmp ai_cap
    bcs .look
    sta ai_cap
    bcc .look               ; (always)
.easy
    sec
    lda pos+2
    sbc own_sv+POS+2
    tay
    lda pos+3
    sbc own_sv+POS+3
    bmi .behind
    bne .most
    tya
    lsr
    cmp #AI_EASE
    bcc .e
.most
    lda #AI_EASE
.e
    sta t0
    lda #AI_PACE
    sec
    sbc t0
    bne .pace
.behind
    tya
    jsr neg
    lsr
    lsr
    cmp #AI_PUSH
    bcc .b
    lda #AI_PUSH
.b
    clc
    adc #AI_PACE
.pace
    sta ai_cap
    ldy lastseg             ; the bend that's coming: 48 less 5/8 of it
    iny
    iny
    iny
    lda t_ch,y
    bpl .c
    jsr neg
.c
    lsr
    sta t0
    lsr
    lsr
    clc
    adc t0
    sta t0
    lda #VMAX
    sec
    sbc t0
    cmp ai_cap
    bcs .look
    sta ai_cap
.look
    ldx hard
    lda ai_sees,x
    sta t1
    dex
    bne .now
    ldy #2                  ; HARD: how far is each lane clear?
.h
    jsr .clear
    sta t3,y
    dey
    bpl .h
    ldy ai_lane
    lda t3,y
    sta t6                  ; the best so far
    cmp #AI_FAR
    bcs .open               ; traffic: it goes into a bend slower, to have some wheel left to dodge with
    lda ai_cap
    sbc #AI_CARE-1          ; (carry clear)
    sta ai_cap
.open
    ldx #2
.h1
    lda t6
    cmp t3,x
    bcs .h3
    cpx #1
    beq .h2
    cpy #1
    beq .h2
    lda t4                  ; to the other side it's through the middle
    cmp #AI_CROSS
    bcc .h3
.h2
    lda t3,x
    sta t6
    stx ai_lane
.h3
    dex
    bpl .h1
    lda t6
    cmp #AI_LIFT            ; nowhere to go: it lifts off
    bcs .on
    lda #AI_STUCK
    cmp ai_cap
    bcs .on
    sta ai_cap
    bcc .on                 ; (always)
.now
    dec ai_t                ; something in the way? It looks now and then only
    bne .on
    lda M_RND
    and #15
    adc #AI_LOOK
    sta ai_t
    ldy ai_lane
    jsr .clear
    bcs .on
    cpy #1
    beq .mid
    ldy #1                  ; from a side, to the middle
    bne .try
.mid
    lda M_RND               ; from the middle, to either
    and #2
    tay
    jsr .clear
    bcs .to
    tya
    eor #2
    tay
.try
    jsr .clear
    bcc .on                 ; (nowhere to go: it's a bump)
.to
    sty ai_lane
.on
    ldx hard                ; that way, 2 pixels a step at most. Or on HARD by its wheel, which is turned by 4 for each it's off, to 40
    lda ai_most,x
    sta t1
    jsr neg
    sta t2
    ldy ai_lane
    ldx #0
    lda lanes,y
    bpl .l
    dex
.l
    sec
    sbc px+1
    tay
    txa
    sbc px+2
    bmi .left
    bne .r2
    cpy t1
    bcc .by
.r2
    ldy t1
    bne .by
.left
    cmp #$FF
    bne .l2
    cpy t2
    bcs .by
.l2
    ldy t2
.by
    ldx hard
    bne .wheel
    tya
    bpl .p
    dex
.p
    stx t0
    clc
    adc px+1
    sta px+1
    lda px+2
    adc t0
    sta px+2
    tya                     ; and its wheel shows it
    asl
    asl
    asl
    ldy lastseg
    iny
    clc
    adc t_ch,y
    sta steer
    lda #0
    sta skid
    jmp drive
.wheel
    tya
    asl
    asl
    ldy lastseg             ; and as much as the bend needs
    iny
    clc
    adc t_ch,y
    bmi .neg                ; no further than full lock
    cmp #64
    bcc .low
    lda #64
    bne .low
.neg
    cmp #256-64
    bcs .low
    lda #256-64
.low
    sta steer
    ldx #0                  ; the gas
    lda speed+1
    cmp ai_cap
    bcs .lift
    ldx #$10
.lift
    stx joy
    dec autop               ; and then it's driven as anybody's
    jsr drive
    inc autop
    rts
.clear                      ; A: how far lane Y is clear, up to t1, and then there's carry
    lda lanes,y
    sta t2
    lda t1
    sta t7
    ldx #RIVAL
.o
    lda car_h,x
    cmp t7
    bcs .n
    lda car_x,x
    sec
    sbc t2
    bvs .n
    bpl .d
    jsr neg
.d
    cmp #40
    bcs .n
    lda car_h,x
    sta t7
.n
    dex
    bpl .o
.yes
    lda t7
    cmp t1
    rts
AI_PACE = 41                ; level with the other
AI_EASE = 9                 ; how much slower at most, when it's ahead: by 1 for 2 segments
AI_PUSH = 5                 ; and faster, behind: by 1 for 4
AI_LOOK = 14                ; NORMAL: steps between looks at the traffic, and up to 16 more
AI_BEND = 60                ; HARD: how fast into a bend, less how sharp it is. Up to 48 less 5/8 there's hardly a slide
AI_CARE = 7                 ; and so much slower with traffic nearer than AI_FAR
AI_FAR = 8
AI_CROSS = 3                ; segments clear in the middle, to cross it
AI_LIFT = 2                 ; and fewer than this in the best lane: it lifts off
AI_STUCK = 24               ; as fast as the traffic
AI_TOP  = 48                ; its speed when it's just where it means to be, and 1 less for each segment ahead of that. The average's 34
AI_AHEAD = 7                ; segments it looks ahead for bends
                            ; NORMAL and HARD:
ai_sees .byte 3,8           ; segments of traffic
ai_most .byte 2,16          ; pixels to the side

; meet: the other player's car. From behind it's a bump, as touch. Side by side they shove each other across the road, and who's steering
; into the other shoves harder. What tells them apart is whether we were beside it already when we touched
    SUBROUTINE
meet
    ldy me
    lda state
    cmp #ST_RACE
    bne .apart
    lda crash               ; (a wreck can be driven through)
    ora own_sv+[crash-steer]
    ora won                 ; (nor does it matter once somebody's home)
    bne .apart
    ldx #0                  ; pushed: it goes on for some steps, less and less
    lda shove,y
    beq .still
    bpl .right
    dex
.right
    stx t0
    clc
    adc px+1
    sta px+1
    lda px+2
    adc t0
    sta px+2
    ldx shove,y
    bmi .up
    dex
    dex
.up
    inx
    txa
    sta shove,y
.still
    ldx #RIVAL
    lda car_h,x
    beq .ahead
    cmp #$FF
    bne .away
    lda car_l,x
    cmp #256-ALONG+1
    bcs .along
.away
    lda #0
    sta beside,y
.r
    rts
.apart
    lda #0
    sta shove,y
    sta beside,y
    rts
.ahead
    lda car_l,x
    cmp #ALONG
    bcs .away
.along
    jsr gap
    ldy me
    cmp #32
    bcc .touch
    lda #1
    sta beside,y
    rts
.touch
    lda beside,y
    bne .side
    lda car_h,x             ; it ran into us: that's for its own step
    bne .r
    lda hurt
    bne .r
    lda car_vh,x
    cmp #10                 ; nearly standing: through it, or whoever's behind it could never get away
    bcc .r
    cmp speed+1
    beq .same
    bcs .r
    lsr                     ; we lose half of its speed, and it gets a push
    pha
    lda own_sv+2
    clc
    adc #6
    cmp #VMAX
    bcs .p
    sta own_sv+2
.p
    pla
    jmp bumped
.same                       ; no faster than it to speak of: nose to tail
    lda speed
    cmp own_sv+1
    bcc .r
    dec speed+1
    rts
.side
    lda shove,y             ; (one shove at a time)
    bne .r
    lda car_x,x             ; on our right, or our left?
    sec
    sbc px+1
    sta t1
    lda steer
    jsr .toward
    jsr .kick
    jsr .toward
    pha
    lda own_sv
    jsr neg
    jsr .toward
    jsr .kick
    jsr neg
    jsr .toward
    ldy me
    sta shove,y
    tya
    eor #1
    tay
    pla
    sta shove,y
    lda #SFX_BUMP
    jmp sfx
.toward                     ; right is towards it, or left
    bit t1
    bpl .t
    jmp neg
.kick                       ; how hard, for a wheel turned that far: 3 to 10
    cmp #$80
    bcc .k
    lda #0
.k
    lsr
    lsr
    lsr
    lsr
    clc
    adc #3
.t
    rts
ALONG = $50                 ; 1/256 segments: how near is alongside

; wheel_in: steer and joy, for the one whose turn it is
    SUBROUTINE
wheel_in
    ldx me
    lda btn,x
    sta joy
    lda wcentre,x
    sec
    sbc pval,x
    sta wpos                ; (the flags are still the SBC's)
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

; centre: where wheel X is, is straight on, and there's somebody at it
    SUBROUTINE
centre
    lda pval,x
    cmp #30+LOCK
    bcs .c1
    lda #30+LOCK
.c1
    cmp #160-LOCK
    bcc .c2
    lda #160-LOCK
.c2
    sta wcentre,x
    lda #1
    sta human,x
    rts

; ---------------------------------------------------------------------------
    SUBROUTINE
wait_enter
    lda first
    sta stage
    jsr new_match
wait_stage                  ; the title. Or, with champ, who's won the match: that's the same but for the text and the tune
    lda #ST_TITLE
    jsr set_state
    jsr black
    jsr mus_stop
    jsr race_load
    ldx #1
    stx autop
    stx own_sv+[autop-steer]
    jsr huds                ; (it wants to know if the champion was human)
    lda #0
    sta human
    sta human+1
    ldx #MUS_TITLE
    lda champ
    bne .m
    jsr say_level
    ldx i_song              ; the road's tune
.m
    txa
    jsr mus_play
    jmp light

new_match
    lda #0
    sta champ
    sta wins
    sta wins+1
    rts

; race_load: the stage, and both at its start
    SUBROUTINE
race_load
    lda #0
    jsr who
    lda #0
    sta round
    sta won
    sta done
    sta done+1
    sta race_t
    sta race_t+1
    sta beside
    sta beside+1
    sta shove
    sta shove+1
    lda #37                 ; (on the title)
    sta ai_cap
    jsr stage_load
    ldx #OWN_N-1            ; the same for the other
.a
    lda steer,x
    sta own_sv,x
    dex
    bpl .a
    ldx #OWN2_N-1
    lda #0
.b
    sta own2,x
    sta own2_sv,x
    dex
    bpl .b
    lda #256-36             ; side by side
    sta px+1
    lda #$FF
    sta px+2
    lda #36
    sta own_sv+PXX+1
    ldx #RIVAL-1
.car
    jsr car_new
    txa
    sta t0                  ; the first five are spread out, 3 apart. The others are to spare
    asl
    adc t0
    adc #7
    cpx #AHEAD
    bcc .c
    lda #100
.c
    sta ab_h,x
    dex
    bpl .car
    rts

s_wait
    lda champ
    beq .title
    jsr pressed
    beq .both
    jmp next_road
.title
    ldx #1
.w
    lda btnhit,x            ; (a new press: the one that ended the last race doesn't start this one)
    beq .n
    jsr centre
    jmp race_enter
.n
    dex
    bpl .w
.both
    jmp both

    SUBROUTINE
race_enter
    jsr black
    jsr mus_stop            ; (until GO)
    jsr race_load
    lda #0
    sta autop
    sta own_sv+[autop-steer]
    lda #ST_COUNT
    jsr set_state
    jsr huds
    jmp light

; s_ready: 3, 2, 1. Player against player, the second has until GO to press a button, and to have the wheel in the middle.
; Against the computer, the second button does nothing
    SUBROUTINE
s_ready
    lda hard
    cmp #VERSUS
    bne .cpu
    ldx #1
.w
    lda human,x
    bne .n
    lda st_t
    cmp #182                ; GO: ready or not
    beq .in
    lda btn,x
    beq .n
.in
    jsr centre
.n
    dex
    bpl .w
.cpu
    lda st_t
    ldx #0
    cmp #2
    beq .say
    inx
    cmp #62
    beq .say
    inx
    cmp #122
    beq .say
    cmp #182
    bne .tick
    ldx #3
    jsr say2
    lda human
    eor #1
    sta autop
    lda human+1
    eor #1
    sta own_sv+[autop-steer]
    lda human               ; the computer keeps to the side it starts on
    asl
    sta ai_lane
    lda #30
    sta ai_t
    lda human               ; and it says who that is
    bne .p2
    lda #<[txt+T_HUD+1]
    jsr say_cpu
.p2
    lda human+1
    bne .p1
    lda #<[txt+T_HUD2+1]
    jsr say_cpu
.p1
    lda i_song
    jsr mus_play
    lda #SFX_GO
    jsr sfx
    lda #ST_RACE
    jmp set_state
.say
    jsr say2
    lda #SFX_BEEP
    jsr sfx
.tick
    lda #2                  ; ticking over
    sta eng_v
    sta own2_sv+[eng_v-own2]
    lda #18
    sta eng_f
    sta own2_sv+[eng_f-own2]
    jmp both

; s_race: until both are home, or the second one's time is up
    SUBROUTINE
s_race
    inc race_t
    bne .t
    inc race_t+1
.t
    lda won
    beq .on
    lda race_t
    and #3
    bne .on
    inc after
    lda after
    cmp #PATIENCE
    bcc .on
    jsr no_time
    lda #ST_OVER
    jsr set_state
.on
    jmp both

; home: is this one through the gate? The first wins, and the other drives on, for a time of their own.
; (The first to be asked has half a chance more: they'd have to come at the same step)
    SUBROUTINE
home
    lda state
    cmp #ST_RACE
    beq .on
.no
    rts
.on
    ldx me
    lda done,x
    bne .no
    lda won
    bne .gate
    sec                     ; or so far ahead that the road behind is gone? There are 256 segments of it, 19 of them ahead of us
    lda pos+2
    sbc own_sv+POS+2
    tay
    lda pos+3
    sbc own_sv+POS+3
    bne .gate               ; (behind: $FF. It can't be more than 255 ahead)
    cpy #LEAD
    lda #ST_OVER            ; (no times, then)
    bcs .won
.gate
    lda pos+2
    cmp gate_at
    lda pos+3
    sbc gate_at+1
    bcc .no
    ldx me
    inc done,x
    lda won
    beq .first
    lda #SFX_GOAL
    jsr sfx
    lda #ST_OVER
    jsr set_state
    jmp clock
.first
    lda #ST_RACE
.won
    pha                     ; the state from here on
    ldx me
    inc wins,x
    inx
    stx won
    lda #SFX_GOAL
    jsr sfx
    jsr stars
    ldx me
    lda wins,x
    ldx #ROW_WIN
    ldy #ROW_LOSE
    cmp #MATCH
    bcc .race
    ldx #ROW_MWIN
    ldy #ROW_MLOSE
.race
    tya
    pha
    lda me
    jsr .tell
    pla
    tax
    lda me
    eor #1
    jsr .tell
    lda #0                  ; that stays
    sta msg_t
    sta after
    pla
    cmp #ST_RACE
    bne .over
    jmp clock
.over
    jsr set_state
; no_time: the clock goes, for whoever isn't home
no_time
    ldx #5
.z
    lda done
    bne .z1
    sta txt+T_MSG+T_CLOCK,x
.z1
    lda done+1
    bne .z2
    sta txt+T_MSG2+T_CLOCK,x
.z2
    dex
    bpl .z
    rts
.tell                       ; message X to player A, and the races each has won in place of its 0-0
    pha
    tay
    lda .at,y
    jsr msg
    sec
    lda dst
    sbc #3
    sta dst
    bcs .d
    dec dst+1
.d
    pla
    pha
    tay
    lda wins,y
    jsr digit
    lda #45                 ; -
    jsr putc
    pla
    eor #1
    tay
    lda wins,y
    jmp digit
.at .byte T_MSG,T_MSG2

; clock: the race's time so far, beside the messages of the one whose turn it is: 1:08.3
    SUBROUTINE
clock
    lda #>txt
    sta dst+1
    ldx me
    lda .at,x
    sta dst
    INK INK1
    lda race_t
    sta t0
    lda race_t+1
    sta t1
    ldx #30
    jsr div16
    ldx #0
    lda t0
.m
    cmp #60
    bcc .s
    sbc #60
    inx
    bne .m
.s
    pha
    txa
    jsr digit
    lda #":"
    jsr putc
    pla
    jsr num2
    lda #"."
    jsr putc
    lda t2                  ; / 3: tenths
    ldx #0
.d
    cmp #3
    bcc .r
    sbc #3
    inx
    bne .d
.r
    txa
    jmp digit
.at .byte <[txt+T_MSG+T_CLOCK],<[txt+T_MSG2+T_CLOCK]
    if >txt != >[txt+T_MSG2+T_CLOCK]
    err
    endif

    SUBROUTINE
s_home
    ldx #1
.m
    lda wins,x
    cmp #MATCH
    bcs .champ
    dex
    bpl .m
    jsr pressed
    beq .on
    jmp next_road
.champ                      ; the match is won: a screen for that, after a press or 8 seconds
    lda st_t+1
    cmp #2
    bcs .go
    jsr pressed
    beq .on
.go
    inx
    stx champ
    jmp wait_stage
.on
    jmp both

pressed                     ; has anybody pressed, 4 seconds or more into this state? (A new press: the second one home has the gas on)
    lda st_t+1
    beq .r
    lda btnhit
    ora btnhit+1
.r
    rts

; ---------------------------------------------------------------------------
; The text
    SUBROUTINE
say_level
    lda hard
    ora #ROW_SEL
    tax
    lda #T_HUD2
    bne msg
say2                        ; message X to both
    txa
    pha
    lda #60
    sta msg_t
    lda #T_MSG
    jsr msg
    pla
    tax
    lda #T_MSG2
msg                         ; message X in the middle of the row at txt + A
    sta t7
    clc
    adc #<txt
    sta dst
    lda #>txt
    adc #0
    sta dst+1
    lda msg_lo,x
    sta sp
    lda msg_hi,x
    sta sp+1
    lda #INK2
    sta ink
    ldy #T_CLOCK-1
    lda #0
.c
    sta (dst),y
    dey
    bpl .c
    iny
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
msg_lo .byte <m0,<m1,<m2,<m3,<m4,<m5,<m6,<m7,<m8,<m9,<m10
msg_hi .byte >m0,>m1,>m2,>m3,>m4,>m5,>m6,>m7,>m8,>m9,>m10

huds                        ; what stays in the rows of text: huds6 is in bank 6 (boot.asm). Only on a black screen
    jsr bank6
    jsr huds6
    lda #0                  ; the road, and the strings
    sta BANKSW
    rts
bank6                       ; to run code there, once the cart has copied it
    lda #6
    sta BANKSW
    ldx #0                  ; the AstroCart takes 243 us to bring a bank in: this is 700, before anything runs from it
.bank
    dex
    bne .bank
    rts
stars                       ; one for each race won
    ldx #MATCH
.st
    lda #0
    cpx wins
    beq .s1
    bcs .s2
.s1
    lda #STAR
.s2
    sta txt+T_HUD+13,x
    lda #0
    cpx wins+1
    beq .s3
    bcs .s4
.s3
    lda #STAR
.s4
    sta txt+T_HUD2+13,x
    dex
    bne .st
    rts
STAR = INK2+10              ; *

say_cpu
    jsr text_at
    INK INK1
    lda #<s_cpu
    ldy #>s_cpu
    jmp print
text_at                     ; the next text goes to A, in txt's page
    sta dst
    lda #>txt
    sta dst+1
    rts
    if >txt != >[txt+T_MSG2+39]
    err
    endif

; hud_step: once a picture; a part each time
    SUBROUTINE
hud_step
    lda msg_t
    beq .nomsg
    dec msg_t
    bne .nomsg
    ldx #T_CLOCK-1
    lda #0
.c
    sta txt+T_MSG,x
    sta txt+T_MSG2,x
    dex
    bpl .c
.nomsg
    inc turn
    rts
    SUBROUTINE
hud_show                    ; for the one whose half is being drawn: they take turns
    lda state
    bne .on
    rts                     ; (the title has other things there)
.on
    lda turn
    eor me
    lsr
    bcc *+3
    rts
    lda state               ; the clock runs until this one's home
    cmp #ST_RACE
    bne .still
    ldx me
    lda done,x
    bne .still
    jsr clock
.still
    ldx me
    lda .row,x
    sta t4                  ; where its row is
    lda turn
    and #2
    beq .speed
    jmp .bar
.speed
    INK INK2
    lda t4
    clc
    adc #<[txt+31]
    jsr text_at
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
    jsr num3
    ; first or second
    lda t4
    clc
    adc #<[txt+10]
    jsr text_at
    ldy won                 ; when it's over the second may roll further than the first
    beq .racing
    dey
    cpy me
    beq .first
    bne .behind
.racing
    lda pos+1
    cmp own_sv+POS+1
    lda pos+2
    sbc own_sv+POS+2
    lda pos+3
    sbc own_sv+POS+3
    bcs .first
.behind
    INK INK1
    TXT s_second
    rts
.first
    INK INK3
    TXT s_first
    rts
.bar                        ; how far we've come: 12 pieces
    lda pos+2
    sta M_N
    lda pos+3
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
    ldy t4
    ldx #0
.b
    lda #3+INK2
    cpx t0
    bcc .f
    lda #3
.f
    sta txt+18,y
    iny
    inx
    cpx #12
    bne .b
    rts
.row .byte T_HUD,T_HUD2
