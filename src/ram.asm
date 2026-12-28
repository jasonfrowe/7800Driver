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
    if TWO                  ; whose the paddles are. Player 1's is the second (INPT1, and SWCHA's bit 6): that's how it is on Jason's console
PAD0 = 1
PAD1 = 0
    else
PAD0 = 0
PAD1 = 1
    endif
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
    if TWO                  ; steer to autop are a player's own: swap_me (two.asm) changes them for the other's
crash       ds 1
offr        ds 1
autop       ds 1
OWN_N = . - steer
me          ds 1    ; whose they are now, 0 or 1
vbase       ds 1    ; the bottom row of that one's half of the screen: 32 or 0
    endif
state       ds 1
st_t        ds 2
stage       ds 1    ; 0-4
timer       ds 1    ; seconds
tsub        ds 1
    if TWO == 0
crash       ds 1    ; frames left of a crash
offr        ds 1    ; off the road
autop       ds 1
    endif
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
    if TWO
ROWS    = 32        ; of each half
    else
ROWS    = 64
    endif

; --- the console's -------------------------------------------------------------
t_cl    = $1800     ; the road ahead, by the low byte of its segment: curve
t_ch    = $1900
t_gl    = $1A00     ; grade
t_gh    = $1B00
t_it    = $1C00     ; what stands there
dll0    = $1D00     ; the two display list lists
dll1    = $1E00
    if TWO
DLLROWS = 7*3
    else
DLLROWS = 12*3      ; where the rows' entries begin in them
    endif

    if TWO
KMAX    = 15        ; how far we see: at half the height, what's further adds no rows
CARSEE  = 12        ; and how far cars show
    else
KMAX    = 24        ; how far we see
CARSEE  = KMAX-10   ; (further off it's only a dot or two)
    endif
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
            ds 1    ; (what's on the SaveKey has a byte here that was the wheel's direction: kept so that old scores can be read)
; $2140-$2198: the sound's, below the stack
VARS3_END = .
    if . > $2140
        err
    endif

    SEG.U vars4
    ORG $2200
txt         ds 240  ; six rows of 40
    if TWO == 0
hudtext     ds 80   ; and two
    endif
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
    if TWO == 0
huddl       ds 24
    endif
emptydl     ds 2
pt_v        ds KMAX+2 ; the corners on the screen: middle, half width x 2 (0: not there), row, first row in view
pt_w        ds KMAX+2
pt_r        ds KMAX+2
pt_clip     ds KMAX+2
pt_it       ds KMAX+2
pt_car      ds KMAX+2 ; the first car past it, + 1
VARS4A_END = .

    if TWO
NCAR = 9            ; eight for both, and the other player's
RIVAL = NCAR-1
    else
NCAR = 9
    endif
CRASHED = 190       ; frames a crash takes: 3.2 s
HURT = 24           ; steps without the gas after a bump: 0.8 s
cars        ds 1    ; the last one that's in use: 5 to 8
early       ds 1    ; the next picture's step has been taken already
swap        ds 1    ; how likely a lane change is
    if TWO                  ; where they are on the road: 1/65536 segment, 1/256, segments (the low byte)
ab_f        ds RIVAL
ab_l        ds RIVAL
ab_h        ds RIVAL
    else
car_f       ds NCAR ; how far ahead: 1/65536 segment, 1/256, segments (signed)
    endif               ; (for two, how far ahead of the one whose turn it is: rel)
car_l       ds NCAR
car_h       ds NCAR
car_vl      ds NCAR
car_vh      ds NCAR ; as speed
car_x       ds NCAR ; pixels from the middle at the screen's edge, signed
car_to      ds NCAR ; where it's going
car_kind    ds NCAR ; 0 a car 1 a lorry; 128: the other palette
car_next    ds NCAR
    if TWO == 0
car_past    ds NCAR ; we've passed it
    endif

    if TWO
ev_c        ds 16   ; what the interrupts do down the screen, 8 for each buffer: how many to this one (0: at once, after the last),
ev_col      ds 16   ; the colour,
ev_w        ds 16   ; and lines to wait for it. $80: the paddles aren't looked at. $7F: it's the bottom
ev_p        ds 1
grow2       ds 2    ; rows of ground in each half
rowdl2      ds 4    ; as rowdli: buffer 0's top half and bottom, buffer 1's
own_sv      ds OWN_N ; the other player's
own2_sv     ds OWN2_N
eng2_f      ds 2    ; what the engines and tyres sound like, for the NMI
eng2_v      ds 2
skid2       ds 2
btn         ds 2    ; $10: the button's down
btnhit      ds 2    ; and wasn't at the last step
human       ds 2    ; there's somebody at this wheel
won         ds 1    ; the first one home, 1 or 2
done        ds 2    ; this one's home, and rolls to a stop
race_t      ds 2    ; steps since GO: 30 a second
after       ds 1    ; since the first was home, in fours
ai_cap      ds 1    ; the computer's car: how fast it cares to go
ai_lane     ds 1    ; where it wants to be, 0 to 2
ai_t        ds 1    ; steps until it looks at the road again
hard        ds 1    ; its level: 0 is NORMAL and 1 HARD, and 2 (VERSUS) is player against player. PAUSE on the title
wins        ds 2    ; races, of the match
champ       ds 1    ; who won the match, 1 or 2, while the screen for that is on
beside      ds 2    ; this one was alongside the other at its last step
shove       ds 2    ; and is being pushed, pixels a step
behind      ds 1    ; the picture's a frame ahead of the last step
pos_sv      ds 4
seen_at     ds 4    ; where each was drawn, for the tests
    endif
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
    if TWO                  ; a player's own, too
own2
scroll      ds 2
skid        ds 1
hurt        ds 1
gear        ds 1
eng_f       ds 1
eng_v       ds 1
crside      ds 1
lastseg     ds 1
OWN2_N = . - own2
    else
scroll      ds 2    ; the mountains
    endif
score       ds 2    ; in tens
chain       ds 1    ; passes in a row
chain_t     ds 1
msg_t       ds 1
clears      ds 1
    if TWO == 0
skid        ds 1
hurt        ds 1    ; steps until the gas works again, after a bump
    endif
cstep       ds 1    ; pixels a step when a car changes lanes, right
cstepl      ds 1    ; and left
    if TWO == 0
gear        ds 1
eng_f       ds 1
eng_v       ds 1
    endif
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
    if TWO == 0
crside      ds 1    ; the side we crashed on
lastseg     ds 1
    endif
closep      ds 1
round       ds 1
    if TWO == 0
hard        ds 1    ; 1: HARD, a game that starts in the second round. SELECT on the title
    endif
first       ds 1    ; the stage a game starts at (the tests change it)
span        ds 1    ; the frames the last picture was up
late        ds 2    ; pictures that took more than two frames, for the tests
pics        ds 2    ; and all of them
    if TWO == 0
sv_buf      ds 30
    endif
rowloop     ds 170  ; the code that makes a row (road.asm)
VARS4_END = .
    if . > $2800
        echo "vars4 overflow by", [. - $2800]d
        err
    endif
