; ===========================================================================
; 7800 DRIVER
;
; A drive in perspective for the Atari 7800, with a paddle for its wheel, and the
; AstroCart: its math unit ($0420-$043F), two POKEYs ($0450, $0440) and 16K of
; RAM. docs/ENGINE.md explains it.
;
; A 128K cart. This file makes the last 16K, which are always there; tools/build.py
; puts the other banks in front:
;   $4000-$7FFF  the cartridge's RAM: the rows' display lists, font, pictures (ram.asm)
;   $8000-$BFFF  the road's pictures, whenever there's a picture
;   $C000-$FFFF  this
; What's only needed when the power comes on is in bank 6, after the font (boot.asm)
; ===========================================================================

    processor 6502
    include "hardware.asm"
    include "ram.asm"

    SEG ROM
    ORG BOOT
    include "boot.asm"
    ORG $C000,0
    include "road.asm"
    include "sprite.asm"
    include "track.asm"
    include "game.asm"
    include "hud.asm"
    if TWO
    include "two.asm"
    else
    include "save.asm"
    endif
    include "sound.asm"
    include "gfx.asm"
    include "gen/music.asm"

; ---------------------------------------------------------------------------
START
    sei
    cld
    lda #$07
    sta INPTCTRL            ; lock into 7800 mode
    lda #$7F
    sta CTRL                ; DMA off
    lda #0
    sta OFFSET
    sta BACKGRND
    ldx #$FF
    txs
    ldx #$40                ; clear the zero page, and the RAM: not the stack's page
    lda #0
.zp
    sta $00,x
    inx
    bne .zp
.sm
    sta $2100,x             ; (up to the stack: $2100-$21BF)
    inx
    cpx #$C0
    bne .sm
    ldx #$18
.pg
    stx tp+1
    cpx #$20
    beq .skip
    cpx #$21
    beq .skip
    ldy #0
    tya
.by
    sta (tp),y
    iny
    bne .by
.skip
    inx
    cpx #$28
    bne .pg
    lda #0
    sta CTLSWB
    sta SWCHB
    lda #$86                ; the paddles' capacitors grounded
    sta VBLANK
    lda #1                  ; math unit: signed
    sta M_CTRL
    jsr snd_init
    if TWO == 0
    jsr save_init
    endif
    if TWO
    jsr bank6
    else
    lda #6                  ; display_init is in there (boot.asm)
    sta BANKSW
    ldx #0                  ; the AstroCart takes 243 us to bring a bank in: this is 700, before anything runs from it
.bank
    dex
    bne .bank
    endif
    jsr display_init
    if TWO
    jsr wait_enter
    else
    jsr title_enter
    endif

; ---------------------------------------------------------------------------
; The main loop. A picture is two frames' work, and so is a step of the game. When the last
; picture is on the screen, the game takes a step for every two frames gone by, so it's as fast
; whatever happens, and then the next picture is built in the lists that aren't showing.
; If a picture's done early, the next one's step is taken before it's shown.
    SUBROUTINE
main_loop
.w
    lda ready
    beq .shown
    lda early               ; while the last one waits to be shown, there's time for the next step already. In a race: other
    bne .w                  ; states may load things on a black screen
    lda state
    cmp #ST_RACE
    bne .w
    lda due
    beq .w
    inc early
    dec due                 ; (-1 till the next frame, perhaps)
    dec due
    jsr game_step
    jmp .w
.shown
    lda early
    bne .go
    lda due
    cmp #2
    bcc .w
.go
    ldx pics                ; for the tests
    inx
    stx pics
    bne .l0
    inc pics+1
.l0
    ldx span
    if TWO                  ; three frames a picture
    cpx #4
    else
    cpx #3
    endif
    bcc .l1
    inc late
    bne .l1
    inc late+1
.l1
    lda early
    beq .n
    lda #0
    sta early
    jsr load_step
    jmp .more
.n
    lda due
    cmp #7
    bcc .s
    lda #2                  ; hopeless: let it go
    sta due
.s
    jsr load_step
    dec due
    dec due
    jsr game_step
.more
    lda due
    bmi .draw
    cmp #2
    bcs .s
.draw
    jsr hud_step
    jsr picture
    jmp main_loop

    if TWO == 0
picture
    lda far_k               ; the fog comes in, or lifts
    cmp i_far
    beq .seen
    bcc .lifts
    dec far_k
    bne .seen
.lifts
    inc far_k
.seen
    jsr bucket
    jsr road
    lda cur
    sta grows
    jsr hills
    jsr things
    jsr us
    jsr rows_end
    jmp picture_done
    endif

; ---------------------------------------------------------------------------
; NMI, from the display list interrupts, by where on the screen it is:
;   n_sky   the top zones: each its own colour. The seventh is the first row of the road's part
;   n_row   every second row (4 lines): is the paddle's capacitor charged? And the ground's colour
;   n_end   the bottom edge: the next picture, the inputs, the sound
; None of it may touch the math unit.
;   n_sync  the count's wrong: waits for the first of a frame
;
; They're told apart by counting, so one that's lost (the AstroCart may stop the 6502) or one too many would put everything after it
; wrong for good. But the first of a frame comes 58 lines after n_end, and no other more than 28 after the one before: a timer
; of 43 lines knows it. n_end starts it, and if it hasn't run out by the next interrupt, that n_end was in the wrong place.
SYNC_T = 76                 ; x 64 cycles
NMI
    jmp (nmi_vec)

    SUBROUTINE
n_row
    pha
    dec ev_cnt
    beq .ev
.poll
    lda INPT0
    bmi .p1
    inc pcnt+PAD0
.p1
    lda INPT1
    bmi .r
    inc pcnt+PAD1
.r
    pla
    rti
.ev
    if TWO
    txa
    pha
    ldx ev_p
    lda ev_w,x
    bmi .nopoll
    lda INPT0
    bmi .e1
    inc pcnt+PAD0
.e1
    lda INPT1
    bmi .nopoll
    inc pcnt+PAD1
.polled
    lda ev_w,x
    and #$7F
    cmp #$7F
    beq .bottom
    pha
    lda ev_c+1,x            ; (first: the next one may come while this one waits)
    sta ev_cnt
    inc ev_p
    pla
    beq .now                ; the ground's top
    cmp #DIVIDER
    beq .divide
    ; Between rows with nothing in them the interrupt comes early in the line, and by here that's nearly over: sometimes just, and sometimes
    ; not. So go well into the next, always
    pha
    pla
    pha
    pla
    pha
    pla
    pha
    pla
    nop
.line
    sec
    sbc #1
    beq .last
    sta WSYNC
    bne .line
.last
    lda ev_col,x            ; (ready first, or the line's left end is still the old colour)
    sta WSYNC
    sta BACKGRND
    jmp .out
.now                        ; under the mountains, it needn't be exact. In fog there are none, and it has to be a line's start. We're in the middle of
    lda ev_col,x            ; the line before, 45 to 60 cycles of its 113 (measured), so there's room for the console to differ
    ldx i_far
    cpx #CLEAR
    bcs .hidden
    sta WSYNC
.hidden
    sta BACKGRND
.out
    pla
    tax
    pla
    rti
.divide                     ; the two black lines between the halves are drawn (blackdl), so anywhere behind them will do for the sky's
    ldx #DIVWAIT            ; colour: this is the middle of what works. It must not hang on a line: the console's not the emulator
.d1
    dex
    bne .d1
    lda sky_col+1
    sta BACKGRND
    jmp .out
.nopoll                     ; as long as looking at the paddles takes
    pha
    pla
    nop
    nop
    nop
    jmp .polled
.bottom
    pla
    tax
    jmp n_end
    else
    lda ev_i
    beq *+5
    jmp n_end
    lda i_far               ; under the mountains, it needn't be exact. In fog there are none, and it has to be a line's start. We're in the middle
    cmp #CLEAR              ; of the line before, 60 to 70 cycles of its 113 (measured), so there's room for the console to differ
    lda i_road
    bcs .hidden
    sta WSYNC
.hidden
    sta BACKGRND
    inc ev_i
    txa
    pha
    ldx shown
    lda ev_n+2,x
    sta ev_cnt
    lda ev_skip,x
    beq .own
    pla
    tax
    pla
    rti
.own
    pla
    tax
    jmp .poll
    endif

    SUBROUTINE
n_sync
    bit TIMINT
    bmi .first
    pha
    lda #SYNC_T
    sta TIM64T
    pla
    rti
.first
    pha
    lda #<n_sky
    sta nmi_vec
    lda #>n_sky
    sta nmi_vec+1
    lda #1
    sta sky_i
    pla                     ; and on into n_sky

n_sky
    pha
    txa
    pha
    ldx #SKYWAIT            ; not so near the line's end that it's sometimes this one and sometimes the next
.wait
    dex
    bne .wait
    ldx sky_i
    lda sky_col,x
    sta WSYNC
    sta BACKGRND
    inc sky_i
    cpx #1
    bne .n1
    bit TIMINT
    bmi .n1
    lda #<n_sync
    sta nmi_vec
    lda #>n_sync
    sta nmi_vec+1
    lda #SYNC_T
    sta TIM64T
.n1
    cpx #S_FREE
    bne .r1
    lda #$06                ; let the capacitors charge
    sta VBLANK
    lda #0
    sta pcnt
    sta pcnt+1
.r1
    cpx #S_ROWS
    bne .r
    lda #<n_row
    sta nmi_vec
    lda #>n_row
    sta nmi_vec+1
    lda #0
    sta ev_i
    ldx shown
    if TWO
    beq *+4
    ldx #8
    stx ev_p
    lda ev_c,x
    else
    lda ev_n,x
    endif
    sta ev_cnt
    lda INPT0
    bmi .p1
    inc pcnt+PAD0
.p1
    lda INPT1
    bmi .r
    inc pcnt+PAD1
.r
    pla
    tax
    pla
    rti

    ; the last row's done (A is on the stack)
n_end
    txa
    pha
    tya
    pha
    cld
    lda #0
    if TWO == 0
    sta WSYNC
    endif
    sta BACKGRND
    lda #SYNC_T
    sta TIM64T
    lda #1                  ; (0's black, which it is)
    sta sky_i
    lda #<n_sky
    sta nmi_vec
    lda #>n_sky
    sta nmi_vec+1

    ; the paddles: the lines each took, from this frame and the one before last, as the two
    ; buffers' interrupts are two lines apart
    ldy #0                  ; is there one?
    ldx #1
.pot
    lda pcnt,x
    asl
    if TWO
    adc #15
    else
    adc #14
    endif
    sec
    sbc shown               ; in 2 lines: 14 + 2 n, or with buffer 1's one more at the top, 13 + 2 n
    if TWO                  ; the last from each buffer, however many frames they're up
    pha
    lda shown
    bne .b1
    pla
    sta pt_a,x
    jmp .sum
.b1
    pla
    sta pt_b,x
.sum
    clc
    lda pt_a,x
    adc pt_b,x
    sta pval,x
    else
    pha
    clc
    adc pt_b,x
    sta pval,x
    lda pt_a,x
    sta pt_b,x
    pla
    sta pt_a,x
    endif
    lda INPT0,x
    bpl .low
    lda pcnt,x
    beq .low                ; high all along: it's not a paddle
    iny
.low
    dex
    bpl .pot
    lda pgood
    cpy #0
    beq .nopad
    cmp #255
    beq .pd
    inc pgood
    bne .pd
.nopad
    cmp #0
    beq .pd
    dec pgood
.pd
    lda #$86
    sta VBLANK

    inc frame
    inc due
    inc since
    lda ready
    beq .same
    lda since
    cmp #2
    bcc .same
    lda shown
    eor #1
    sta shown
    tax
    lda #<dll0
    sta DPPL
    lda dll_pages,x
    sta DPPH
    lda since
    sta span
    lda #0
    sta since
    sta ready
.same
    lda pal_dirty
    beq .nopal
    lda #0
    sta pal_dirty
    jsr pal_set
.nopal
    ; The next stage, 128 bytes at a time (load_step). Here, and nowhere else: a bank switch takes the AstroCart 243 us, four
    ; lines, in which MARIA can't read the bank, and the 6502 may be stopped, and lose an interrupt. There's none for 58 lines now
    lda ld_n
    beq .noload
    lda nbank
    sta BANKSW
    ldy #127
.ld
    lda (ld_src),y
    sta (ld_dst),y
    dey
    bpl .ld
    iny
    sty BANKSW              ; the road
    dec ld_n
    lda ld_src
    eor #$80
    sta ld_src
    sta ld_dst
    bne .noload
    inc ld_src+1
    inc ld_dst+1
.noload
    jsr snd_tick
    pla
    tay
    pla
    tax
    pla
IRQ
    rti

dll_pages .byte >dll0,>dll1

    SUBROUTINE
pal_set
    ldx #0
    ldy #0
.p
    lda i_pal,y
    sta P0C1,x
    lda i_pal+1,y
    sta P0C1+1,x
    lda i_pal+2,y
    sta P0C1+2,x
    iny
    iny
    iny
    inx
    inx
    inx
    inx
    cpx #32
    bne .p
    rts

; ---------------------------------------------------------------------------
; The screen, 243 lines: 10 blank, the HUD (8, 8), 2, six rows of text (8 each), 28 of sky, the 64 rows (128), 11 blank
SKYWAIT = 4
    if TWO
S_FREE = 1
S_ROWS = 5
    else
S_FREE = 4                  ; the sky's colour changes: this one's 28 lines before the rows
S_ROWS = 6
    endif

; copy_pages: X pages from (tp) to (sp)
    SUBROUTINE
copy_pages
    ldy #0
.c
    lda (tp),y
    sta (sp),y
    iny
    bne .c
    inc tp+1
    inc sp+1
    dex
    bne .c
    rts

; black: the display off, for loading. light: on again, in vblank
    SUBROUTINE
black
.w
    bit MSTAT
    bpl .w
    lda #$7F
    sta CTRL
    lda #0
    sta BACKGRND
    rts

    SUBROUTINE
light
    lda #0
    sta BANKSW              ; the road
    sta due
    sta since
    sta ready
    lda #1
    sta sky_i
    sta pal_dirty
    lda #<n_sky
    sta nmi_vec
    lda #>n_sky
    sta nmi_vec+1
    jsr picture             ; something to show
    lda shown
    eor #1
    sta shown
    tax
    lda #0
    sta ready
.w1
    bit MSTAT
    bmi .w1
.w2
    bit MSTAT
    bpl .w2
    lda #<dll0
    sta DPPL
    lda dll_pages,x
    sta DPPH
    lda #$40
    sta CTRL
    rts

font_rom = $A200           ; (after the sixth stage)
logo_rom = $AA00
BOOT     = $AC00           ; (tools/build.py has this too)

END_C000 = .
    if . > $FF7A
        echo "code overflows by", [. - $FF7A]d
    endif

    ORG $FF7A
    .byte 0,0,0,0,0,0
    ORG $FFF8
    .byte $FF                   ; all regions
    .byte $F7                   ; hash from $F000
    .word NMI
    .word START
    .word IRQ
