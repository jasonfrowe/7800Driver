; ===========================================================================
; Sound: music on two POKEYs, effects on the TIA.
;
;   voice 0  lead          POKEY 1 ($0450) channels 1+2 joined, 16 bits, 1.79 MHz
;   voice 1  second guitar POKEY 1 channels 3+4 joined
;   voice 2  bass          POKEY 2 ($0440) channels 3+4 joined
;   voice 3  drums         POKEY 2 channel 2 (15.7 kHz)
;   voice 4  cymbals       POKEY 2 channel 1 (1.79 MHz)
;   effects                TIA channels 0 and 1
;
; Voices 0-2 are square waves, or the 4-bit polynomial's rasp: 15 steps to a cycle, so it
; has a table of periods of its own.
; Music data (gen/music.asm, from tools/music.py), per voice a stream:
;   $00-$7F       a note
;   $80           a rest
;   $90 + d       they last d sixteenths from here on
;   $A1 + n       call bar n, one of those that come most
;   $81 i         instrument i (envelope, bend, wave, vibrato)
;   $82 lo hi     jump      $83 lo hi   call (one level)   $84 return
;   $85 t         t semitones up from here on
;   $86           end of the voice
; A song: speed (frames a sixteenth), five stream addresses.
; Runs in the NMI (snd_tick), in vblank.
; ===========================================================================

VOICES = 5

musp    = $B0   ; 2
musq    = $B2   ; 2
mtmp    = $B4
mtmp2   = $B5

mus_on    = $2140
mus_speed = $2141
m_guard   = $2142
    MAC VAR                 ; a byte for each voice
{1} = $2143 + {2} * VOICES
    ENDM
    VAR m_ptrlo,0
    VAR m_ptrhi,1
    VAR m_wait,2
    VAR m_note,3
    VAR m_envlo,4
    VAR m_envhi,5
    VAR m_arplo,6
    VAR m_arphi,7
    VAR m_retlo,8
    VAR m_rethi,9
    VAR m_ins,10
    VAR m_vol,11
    VAR m_done,12
    VAR m_age,13            ; frames, for the vibrato
    VAR m_len,14            ; frames a note
    VAR m_up,15
sfx_id    = $2143 + 16 * VOICES ; [2] per TIA channel
sfx_lo    = sfx_id + 2
sfx_hi    = sfx_id + 4      ; to $2198. The stack's above

    SUBROUTINE
snd_init
    lda #0
    sta sfx_id
    sta sfx_id+1
    sta AUDV0
    sta AUDV1
    SUBROUTINE
mus_stop
    lda #0
    sta mus_on
    sta PKA+15
    sta PKB+15
    ldx #7
.s
    sta PKA,x
    sta PKB,x
    dex
    bpl .s
    lda #3
    sta PKA+15
    sta PKB+15
    lda #$78                ; 1+2 and 3+4 joined, both at 1.79 MHz
    sta PKA+8
    lda #$69                ; 3+4 joined and 1 at 1.79 MHz, 2 at 15 kHz
    sta PKB+8
    rts

; mus_play: song A
    SUBROUTINE
mus_play
    pha
    jsr mus_stop            ; (which keeps the NMI out)
    pla
    tax
    lda song_lo,x
    sta musp
    lda song_hi,x
    sta musp+1
    ldy #0
    lda (musp),y
    sta mus_speed
    ldx #0
.v
    iny
    lda (musp),y
    sta m_ptrlo,x
    iny
    lda (musp),y
    sta m_ptrhi,x
    lda #0
    sta m_wait,x
    sta m_note,x
    sta m_done,x
    sta m_up,x
    jsr env_quiet
    inx
    cpx #VOICES
    bne .v
    lda #1
    sta mus_on
    rts

env_quiet                   ; voice X says nothing
    lda #<env_off
    sta m_envlo,x
    sta m_arplo,x
    lda #>env_off
    sta m_envhi,x
    sta m_arphi,x
    rts
env_off .byte 0,$FF

; ---------------------------------------------------------------------------
    SUBROUTINE
snd_tick
    jsr sfx_tick
    lda mus_on
    bne .go
    rts
.go
    ldx #VOICES-1
.voice
    lda m_done,x
    bne .n0
    lda m_wait,x
    beq .read
    dec m_wait,x
    beq .read
.n0
    jmp .next
.read
    lda #16
    sta m_guard
    lda m_ptrlo,x
    sta musp
    lda m_ptrhi,x
    sta musp+1
.cmd
    dec m_guard
    beq .store
    ldy #0
    lda (musp),y
    bmi .ctl
    clc                     ; a note
    adc m_up,x
    sta m_note,x
    jsr newnote
    jmp .one
.ctl
    cmp #$81
    bcs .c1
    jsr env_quiet           ; a rest
.one
    lda m_len,x
    sta m_wait,x
    lda #1
    jsr .adv
.store
    lda musp
    sta m_ptrlo,x
    lda musp+1
    sta m_ptrhi,x
    jmp .next
.c1
    cmp #$90
    bcc .c1a
    cmp #$A1
    bcs .bar
    sbc #$8F                ; how long: x speed
    sta mtmp
    lda #0
    ldy mus_speed
.sw
    clc
    adc mtmp
    dey
    bne .sw
    sta m_len,x
    lda #1
    jsr .adv
    jmp .cmd
.c1a
    cmp #$81
    bne .c2
    iny                     ; an instrument
    lda (musp),y
    sta m_ins,x
    lda #2
    jsr .adv
    jmp .cmd
.c2
    cmp #$83
    beq .call
    cmp #$84
    bcc .jump
    bne .c5
    lda m_retlo,x
    sta musp
    lda m_rethi,x
    sta musp+1
    jmp .cmd
.c5
    cmp #$85
    bne .end
    iny
    lda (musp),y
    sta m_up,x
    lda #2
    jsr .adv
    jmp .cmd
.bar
    sbc #$A1
    pha
    lda #1
    jsr .ret
    pla
    tay
    lda bar_lo,y
    sta musp
    lda bar_hi,y
    sta musp+1
    jmp .cmd
.ret                        ; come back to A bytes on
    clc
    adc musp
    sta m_retlo,x
    lda musp+1
    adc #0
    sta m_rethi,x
    rts
.call
    lda #3
    jsr .ret
.jump
    iny
    lda (musp),y
    pha
    iny
    lda (musp),y
    sta musp+1
    pla
    sta musp
    jmp .cmd
.end
    inc m_done,x
    jsr env_quiet
.next
    dex
    bmi *+5
    jmp .voice
    jmp mus_output

.adv
    clc
    adc musp
    sta musp
    bcc .a1
    inc musp+1
.a1
    rts

; start voice X's instrument, or its drum
    SUBROUTINE
newnote
    lda #0
    sta m_age,x
    cpx #3
    bcs .drum
    ldy m_ins,x
    lda ins_env_lo,y
    sta m_envlo,x
    lda ins_env_hi,y
    sta m_envhi,x
    lda ins_arp_lo,y
    sta m_arplo,x
    lda ins_arp_hi,y
    sta m_arphi,x
    rts
.drum
    ldy m_note,x
    lda drum_lo,y
    sta m_envlo,x
    lda drum_hi,y
    sta m_envhi,x
    rts

; ---------------------------------------------------------------------------
    SUBROUTINE
mus_output
    ldx #2
.v
    ; volume: the envelope's next (the last is held)
    lda m_envlo,x
    sta musq
    lda m_envhi,x
    sta musq+1
    ldy #0
    lda (musq),y
    sta m_vol,x
    iny
    lda (musq),y
    cmp #$FF
    beq .hold
    inc m_envlo,x
    bne .hold
    inc m_envhi,x
.hold
    ; the bend, until $80
    lda m_arplo,x
    sta musq
    lda m_arphi,x
    sta musq+1
    ldy #0
    lda (musq),y
    cmp #$80
    beq .flat
    inc m_arplo,x
    bne .bent
    inc m_arphi,x
.bent
    clc
    adc m_note,x
    jmp .pitch
.flat
    lda m_note,x
.pitch
    tay
    lda m_ins,x
    stx mtmp
    tax
    lda ins_flag,x
    bmi .rasp
    ldx mtmp
    lda f16lo,y
    sta musq
    lda f16hi,y
    sta musq+1
    bpl .square             ; (always)
.rasp
    ldx mtmp
    lda f15lo,y
    sta musq
    lda f15hi,y
    sta musq+1
    lda m_vol,x
    ora #$C0
    bne .put
.square
    jsr vibrato
    lda m_vol,x
    ora #$A0
.put
    ldy regs,x
    sta PKB+3,y
    lda musq
    sta PKB,y
    lda musq+1
    sta PKB+2,y
    dex
    bmi *+5
    jmp .v

    ldx #3                  ; the drums, then the cymbals: AUDC, AUDF, AUDC 0 at the end
.d
    lda m_envlo,x
    sta musq
    lda m_envhi,x
    sta musq+1
    ldy #0
    lda (musq),y
    pha
    beq .dd
    iny
    lda (musq),y
    ldy regs,x
    sta PKB,y
    clc
    lda musq
    adc #2
    sta m_envlo,x
    bcc .dd
    inc m_envhi,x
.dd
    ldy regs,x
    pla
    sta PKB+1,y
    inx
    cpx #VOICES
    bne .d
    rts
regs    .byte $10,$14,$04,2,0 ; from PKB: PKA is 16 on

; vibrato: voice X's period at musq, up and down by 1 in 128 once the note has settled
    SUBROUTINE
vibrato
    inc m_age,x
    bne .a
    lda #24
    sta m_age,x
.a
    ldy m_ins,x
    lda ins_flag,y
    beq .r
    lda m_age,x
    cmp #14
    bcc .r
    and #3
    beq .r
    lda musq
    asl
    lda musq+1
    rol
    sta mtmp2
    lda m_age,x
    and #4
    bne .down
    clc
    lda musq
    adc mtmp2
    sta musq
    bcc .r
    inc musq+1
.r
    rts
.down
    sec
    lda musq
    sbc mtmp2
    sta musq
    bcs .r
    dec musq+1
    rts

; ---------------------------------------------------------------------------
; Effects on the TIA: sfx A. Each effect: AUDC, AUDF, AUDV a frame, AUDC $FF ends.
; Channel and priority from sfx_chan / sfx_pri.
    SUBROUTINE
sfx
    tay
    lda state               ; the title's drive is silent
    bne .on
    rts
.on
    if TWO                  ; a channel each
    ldx me
    else
    ldx sfx_chan,y
    endif
    lda sfx_id,x
    beq .take
    tax
    lda sfx_pri,x
    if TWO
    ldx me
    else
    ldx sfx_chan,y
    endif
    cmp sfx_pri,y
    beq .take
    bcs .r
.take
    lda #0
    sta sfx_id,x            ; (the NMI leaves the channel alone meanwhile)
    lda sfx_dlo,y
    sta sfx_lo,x
    lda sfx_dhi,y
    sta sfx_hi,x
    tya
    sta sfx_id,x
.r
    rts

    SUBROUTINE
sfx_tick
    ldx #1
.c
    lda sfx_id,x
    beq .off
    lda sfx_lo,x
    sta musq
    lda sfx_hi,x
    sta musq+1
    ldy #0
    lda (musq),y
    cmp #$FF
    beq .end
    sta AUDC0,x
    iny
    lda (musq),y
    sta AUDF0,x
    iny
    lda (musq),y
    sta AUDV0,x
    clc
    lda sfx_lo,x
    adc #3
    sta sfx_lo,x
    bcc .n
    inc sfx_hi,x
    jmp .n
.end
    lda #0
    sta sfx_id,x
.off
    if TWO
    lda skid2,x
    beq .engine
    lda #4
    sta AUDC0,x
    lda frame
    and #3
    adc #6
    sta AUDF0,x
    lda #3
    bne .v
.engine
    lda #3
    sta AUDC0,x
    lda eng2_f,x
    sta AUDF0,x
    lda eng2_v,x
.v
    sta AUDV0,x
    else
    lda skid                ; channel 1 has the tyres
    beq .quiet
    lda #4
    sta AUDC1
    lda frame
    and #3
    adc #6
    sta AUDF1
    lda #3
.quiet
    cpx #0                  ; channel 0 has the engine, when there's nothing louder
    bne .v
    lda #3
    sta AUDC0
    lda eng_f
    sta AUDF0
    lda eng_v
.v
    sta AUDV0,x
    endif
.n
    dex
    bpl .c
    rts
