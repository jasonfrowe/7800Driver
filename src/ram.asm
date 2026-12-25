; RAM. The build prints what's free.

    SEG.U zp
    ORG $40
tp          ds 2    ; pointers, scratch
sp          ds 2
dst         ds 2
t0          ds 1    ; scratch: any routine's, kept over no call
t1          ds 1
t2          ds 1
t3          ds 1
t4          ds 1
t5          ds 1
t6          ds 1
t7          ds 1

; the NMI's
nmi_vec     ds 2
frame       ds 1    ; frames shown
since       ds 1    ; frames since the last new picture
due         ds 1    ; game steps owing
ready       ds 1    ; a picture's waiting to be shown
sky_i       ds 1
ev_cnt      ds 1    ; interrupts to the next colour change
ev_i        ds 1
shown       ds 1    ; the display lists on the screen, 0 or 1
pcnt        ds 2    ; interrupts before each paddle's capacitor was charged

; the road being drawn (road.asm)
p_lo1       ds 2    ; a pointer to each byte of a row's two headers
p_pw1       ds 2
p_hi1       ds 2
p_x1        ds 2
p_lo2       ds 2
p_pw2       ds 2
p_hi2       ds 2
p_x2        ds 2
yo          ds 1    ; the row's place in its page
cur         ds 1    ; the next row, from the bottom
nrow        ds 1
va          ds 2    ; the near end of a stretch: middle, half width x 2, row; 8.8
wa          ds 2
ra          ds 2
vb          ds 2    ; and the far end
wb          ds 2
rb          ds 2
sv          ds 2    ; by the row
sw          ds 2
pre         ds 2
phase       ds 1
XA          ds 3    ; the road's middle, sideways, in half pixels at the screen's edge
SL          ds 3    ; and what it gains a segment
NU          ds 3    ; how far the road is below the eye, in half rows there
zz          ds 2    ; distance, 8.8 segments
vx          ds 1    ; the corner's segment, low byte
kk          ds 1    ; and how many on it is
bufr        ds 1    ; 0 or 64: which set of rows is being built
fark        ds 1    ; the first of the far corners, two segments apart

; a picture (sprite.asm)
img         ds 1
sprx        ds 1
sr0         ds 1    ; its bottom row, may be negative
sclip       ds 1    ; rows below this are behind a hill
slo         ds 1
shi         ds 1
spw         ds 1
swd         ds 1
send        ds 1

joy         ds 1    ; 0 up 1 down 2 left 3 right 4 button 7 reset 6 select
joyold      ds 1
joyhit      ds 1
ink         ds 1
sk_scr      ds 1
ld_src      ds 2    ; n_end copies this from bank nbank, 128 bytes a frame
ld_dst      ds 2
ld_n        ds 1    ; and so many more times
ZP_END = .
    if . > $B0
        echo "zero page overflows by", [. - $B0]d
        err
    endif
; $B0-$BF: the sound's (NMI)
    SEG.U zp2
    ORG $C0
steer       ds 1    ; -64 to 64, + right
speed       ds 2    ; 1/256 segment a step in the high byte
pos         ds 4    ; 1/65536 segment, 1/256, segment (2)
px          ds 3    ; the car's place on the road: 1/256 pixel, pixels (2), + right; the kerb's at 96
pitch       ds 2    ; the camera's, as t_gl
state       ds 1
st_t        ds 2
stage       ds 1    ; 0-4
timer       ds 1    ; seconds
tsub        ds 1
crash       ds 1    ; frames left of a crash
offr        ds 1    ; off the road
autop       ds 1
ZP2_END = .
    if . > $F8
        err
    endif

; --- the cartridge's 16K -------------------------------------------------------
ROWDL   = $4000     ; 64 rows of 40 bytes, six to a page: 11 pages, twice
ROWDL2  = $4B00
FONTRAM = $5600     ; 8 pages
PICS    = $5E00     ; the stage's mountains and pictures: 32 pages, and its tables, as they are in its bank:
T_LUT   = $7E00
T_INFO  = $7F40
T_ROAD  = $7F80
ROWS    = 64

; --- the console's -------------------------------------------------------------
t_cl    = $1800     ; the road ahead, by the low byte of its segment: curve
t_ch    = $1900
t_gl    = $1A00     ; grade
t_gh    = $1B00
t_it    = $1C00     ; what stands there
dll0    = $1D00     ; the two display list lists
dll1    = $1E00
DLLROWS = 12*3      ; where the rows' entries begin in them

KMAX    = 24        ; how far we see
CLEAR   = KMAX+1
GHOST   = 4         ; in fog, what's further is only a shape
HIDE    = 3         ; and cars come out of it this many segments nearer than the road does

    SEG.U vars
    ORG $1F00
rowcur      ds 128  ; where each row's next header goes: 64 for each buffer
pt_xl       ds KMAX+3 ; the corners' places, for the cars between them. (The last may be KMAX+2)
pt_xh       ds KMAX+3
pt_nl       ds KMAX+3
    if . > $2000
        echo "vars overflow"
        err
    endif
    SEG.U vars2
    ORG $2000
pt_nh       ds KMAX+3
VARS2_END = .
    if . > $2040
        err
    endif

    SEG.U vars3
    ORG $2100
hs_l        ds 5    ; high scores
hs_h        ds 5
hs_n        ds 15
rev         ds 1    ; the wheel's direction
; $2140-$2198: the sound's, below the stack
VARS3_END = .
    if . > $2140
        err
    endif

    SEG.U vars4
    ORG $2200
txt         ds 240  ; six rows of 40
hudtext     ds 80   ; and two
lut_lo      ds 64   ; the pictures: place, palette and width, width, rows
lut_hi      ds 64
lut_pw      ds 64
lut_w       ds 64
lut_h       ds 64
info        ds 64   ; the stage's, as tools/stages.py's data():
i_pal       = info
i_sky       = info+24
i_road      = info+30
i_time      = info+31
i_len       = info+32
i_song      = info+34
i_name      = info+35
i_extra     = info+55
i_far       = info+56 ; how far we see: CLEAR, or less in fog
sections    ds 128  ; its road
textdl      ds 72   ; the text rows' display lists
huddl       ds 24
emptydl     ds 2
pt_v        ds KMAX+2 ; the corners on the screen: middle, half width x 2 (0: not there), row, first row in view
pt_w        ds KMAX+2
pt_r        ds KMAX+2
pt_clip     ds KMAX+2
pt_it       ds KMAX+2
pt_car      ds KMAX+2 ; the first car past it, + 1
VARS4A_END = .

NCAR = 9
CRASHED = 190       ; frames a crash takes: 3.2 s
HURT = 24           ; steps without the gas after a bump: 0.8 s
cars        ds 1    ; the last one that's in use: 5 to 8
early       ds 1    ; the next picture's step has been taken already
swap        ds 1    ; how likely a lane change is
car_f       ds NCAR ; how far ahead: 1/65536 segment, 1/256, segments (signed)
car_l       ds NCAR
car_h       ds NCAR
car_vl      ds NCAR
car_vh      ds NCAR ; as speed
car_x       ds NCAR ; pixels from the middle at the screen's edge, signed
car_to      ds NCAR ; where it's going
car_kind    ds NCAR ; 0 a car 1 a lorry; 128: the other palette
car_next    ds NCAR
car_past    ds NCAR ; we've passed it

ev_n        ds 4    ; the two buffers' interrupts to the ground, and to the bottom
ev_skip     ds 2    ; the ground's isn't one of the paddle's
gtop        ds 2    ; rows of ground
rowdli      ds 2    ; the row with an extra interrupt, or $FF
grows       ds 1    ; and of the one being built
sky_col     ds 7
pal_dirty   ds 1
pval        ds 2    ; the two paddles: lines to charge them, over two frames
pt_a        ds 2
pt_b        ds 2
wref        ds 2    ; where each was when it last counted as turned
wpos        ds 1    ; lines from the middle, + right
wheel       ds 1    ; the paddle that steers, 0 or 1: the last one turned
turned      ds 1    ; one has been, since the title came up
pgood       ds 1    ; frames it has charged in
wcentre     ds 2    ; straight on, for each
haspad      ds 1
inp_b       ds 1
gen         ds 2    ; the next segment to make
g_left      ds 1
g_i         ds 1
g_c         ds 1
g_g         ds 1
g_tc        ds 1
g_tg        ds 1
g_pat       ds 1
scroll      ds 2    ; the mountains
score       ds 2    ; in tens
chain       ds 1    ; passes in a row
chain_t     ds 1
msg_t       ds 1
clears      ds 1
skid        ds 1
hurt        ds 1    ; steps until the gas works again, after a bump
cstep       ds 1    ; pixels a step when a car changes lanes, right
cstepl      ds 1    ; and left
gear        ds 1
eng_f       ds 1
eng_v       ds 1
turn        ds 1    ; the HUD's
digits      ds 5
hs_place    ds 1
ent         ds 1
ent_t       ds 1    ; steps to the next letter
initials    ds 3
bonus       ds 1    ; seconds left at the last gate
ph          ds 1    ; the next stage coming in: load_step's jobs
nbank       ds 1    ; its bank
hill_dn     ds 1    ; rows the mountains have sunk
far_k       ds 1    ; the first corner that isn't there
fog_row     ds 1    ; the road goes no higher than this
gate_at     ds 2    ; the next gate's segment
gate_was    ds 1    ; and the last one's
crside      ds 1    ; the side we crashed on
lastseg     ds 1
closep      ds 1
round       ds 1
first       ds 1    ; the stage a game starts at (the tests change it)
span        ds 1    ; the frames the last picture was up
late        ds 2    ; pictures that took more than two frames, for the tests
pics        ds 2    ; and all of them
sv_buf      ds 30
rowloop     ds 170  ; the code that makes a row (road.asm)
VARS4_END = .
    if . > $2800
        echo "vars4 overflow by", [. - $2800]d
        err
    endif
