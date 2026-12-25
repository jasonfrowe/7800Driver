; The 7800's registers and the AstroCart's.

INPTCTRL = $01
VBLANK   = $01      ; the TIA's, once INPTCTRL is locked: bit 7 grounds the paddles' capacitors
INPT0    = $08
INPT1    = $09
INPT4    = $0C
AUDC0    = $15
AUDC1    = $16
AUDF0    = $17
AUDF1    = $18
AUDV0    = $19
AUDV1    = $1A
BACKGRND = $20
P0C1     = $21
WSYNC    = $24
MSTAT    = $28
DPPH     = $2C
DPPL     = $30
CHARBASE = $34
OFFSET   = $38
CTRL     = $3C
SWCHA    = $280
SWACNT   = $281
SWCHB    = $282
CTLSWB   = $283

; --- AstroCart math unit (the cart's docs/MATHUNIT.md) ----------------------
; Every answer is there by the next instruction. CTRL is always 1: signed.
M_A     = $0430
M_B     = $0432
M_P     = $0430     ; read A x B
M_N     = $0434
M_Q     = $0434     ; read N / D
M_D     = $0438
M_R     = $0438
M_CTRL  = $043A
M_CMD   = $043B
M_RND   = $043E

PKA     = $0450
PKB     = $0440

TIMINT  = $0285     ; bit 7: the timer has run out
TIM64T  = $0296

; --- the banks ----------------------------------------------------------------
BANKSW  = $8000
; 0 is the road (tools/gfx.py), and is in whenever there's a picture. 1-5 are the stages, copied from while it's black:
B_PICS  = $8000     ; $2200 bytes for PICS
B_LUT   = $A000     ; the last two of those pages. 320: where the pictures are
B_INFO  = $A140     ; 64: palettes and so on
B_ROAD  = $A180     ; 128: the road's sections
