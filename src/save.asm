; ===========================================================================
; What's kept on a SaveKey, or an AtariVox, in the second port: the high scores and
; the wheel's direction. Without one they last until the power goes off.
;
; 29 bytes at SV_ADDR: "D1", the scores, the direction, and a checksum. (Mega Racer
; 7800 has $7A40-$7A7F, Sheepdog $7A00-$7A3F, Cosmic Arc II $7400-$79FF.)
; ===========================================================================

SV_ADDR = $7A80
SV_LEN  = 29
SV_HS   = 26                ; hs_l, hs_h, hs_n, rev, as they are in RAM

    include "i2c7800.inc"   ; Alex Herbert's AtariVox driver, for the 7800 by Mike Saarna

    SUBROUTINE
    I2C_SUBS sk_scr

    SUBROUTINE
save_init
    ldx #SV_HS-1
.h
    lda hs0,x
    sta hs_l,x
    dex
    bpl .h
    jsr sk_addr
    bcs .none
    jsr i2c_stopwrite
    jsr i2c_startread
    bcs .none
    ldx #0
.rd
    jsr i2c_rxbyte          ; (it uses Y)
    sta sv_buf,x
    inx
    cpx #SV_LEN
    bne .rd
    jsr i2c_stopread
    lda sv_buf
    cmp #"D"
    bne .r
    lda sv_buf+1
    cmp #"1"
    bne .r
    jsr sv_sum
    cmp sv_buf+SV_LEN-1
    bne .r
    ldx #SV_HS-1
.s
    lda sv_buf+2,x
    sta hs_l,x
    dex
    bpl .s
.r
    rts
.none
    jmp i2c_stopwrite

hs0
    .byte <3000,<2400,<1800,<1200,<600
    .byte >3000,>2400,>1800,>1200,>600
    .byte "JPNGA"
    .byte "FAIAC"
    .byte "RDTSE"
    .byte 0

    SUBROUTINE
save_store
    lda #"D"
    sta sv_buf
    lda #"1"
    sta sv_buf+1
    ldx #SV_HS-1
.s
    lda hs_l,x
    sta sv_buf+2,x
    dex
    bpl .s
    jsr sv_sum
    sta sv_buf+SV_LEN-1
    jsr sk_addr
    bcs .done
    ldx #0
.wr
    lda sv_buf,x
    jsr i2c_txbyte
    inx
    cpx #SV_LEN
    bne .wr
    jsr i2c_stopwrite
    ldx #0                  ; it doesn't answer until it's written: 5 ms at most
.poll
    jsr i2c_startwrite
    bcc .done
    jsr i2c_stopwrite
    dex
    bne .poll
.done
    jmp i2c_stopwrite

; sk_addr: starts a write at SV_ADDR. Carry set: there's no SaveKey
    SUBROUTINE
sk_addr
    jsr i2c_startwrite
    bcs .r
    lda #>SV_ADDR
    jsr i2c_txbyte
    lda #<SV_ADDR
    jsr i2c_txbyte
    clc
.r
    rts

; sv_sum: A = the sum of all but the last byte, changed so that a blank one is wrong
    SUBROUTINE
sv_sum
    lda #0
    ldx #SV_LEN-2
.l
    clc
    adc sv_buf,x
    dex
    bpl .l
    eor #$A5
    rts
