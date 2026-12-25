"""The stages: their looks and their roads.

A road is sections of (segments, curve, grade, scenery). A segment is about 6 m, and the car does 11 a second flat out.
  curve    right is positive: 1/16 pixel of the road's near edge per segment, squared. 30 is a gentle bend, 90 a hard one
  grade    up is positive: 1/8 row per segment. 20 is a slope, 60 a steep one. The road eases from one section to the next
  scenery  a name in PATTERNS
time is the clock at the start of a game that begins there (the first's, but in the tests), and extra what its gate adds.
The last 28 segments have nothing tall beside them, and the first stretch nothing low: that's when the pictures change.
Colours are the 7800's, $HL: hue and brightness.
"""
R, L, FAR = 0x80, 0x40, 0x20
TALL, LOW, CHEVL, CHEVR, GATE = 2, 3, 4, 5, 6
# what stands at each of 8 places, two segments apart
PATTERNS = dict(
    open=[TALL | R, 0, LOW | L, 0, TALL | L | FAR, 0, LOW | R, 0],
    avenue=[TALL | R | L, 0, 0, LOW | R | L | FAR, TALL | R | L, 0, 0, LOW | R | L | FAR],
    street=[TALL | R | L, 0, LOW | R | FAR, 0, 0, LOW | L | FAR, 0, 0],
    right=[CHEVR | L, TALL | R, CHEVR | L, 0, CHEVR | L, LOW | R, CHEVR | L, 0],
    left=[CHEVL | R, TALL | L, CHEVL | R, 0, CHEVL | R, LOW | L, CHEVL | R, 0],
    tall=[TALL | R, 0, 0, TALL | L, 0, 0, TALL | R | FAR, TALL | L | FAR],
    low=[LOW | R | L, 0, LOW | R, LOW | L | FAR, LOW | R | L, 0, LOW | L, LOW | R | FAR],
    posts=[LOW | R | L, 0] * 4,
    lamps=[TALL | R, LOW | L, 0, LOW | R, TALL | L, LOW | R, 0, LOW | L],
    gate=[GATE | R | L] * 8,
)
NAMES = list(PATTERNS)

# Palettes 0 and 1 are the road's light and dark stretches: verge, kerb, lines (palette 1's lines are the tarmac's colour).
# sky: the title's rows, from the top, then the glow behind the mountains.  2 mountains  6 scenery
STAGES = [
    dict(name="PALM COAST", tall="palm", low="bush", mountains="hills", song=1, time=70, extra=56,
         road=0x05, verge=(0xD9, 0xD7), kerb=(0x43, 0x0E), line=0x0F, sky=[0x84, 0x86, 0x88, 0x9A, 0x9C, 0x9E], far=(0xA7, 0xA9, 0xC5), wood=(0xC6, 0x26, 0xC3),
         script=[(40, 0, 0, "tall"), (45, 40, 0, "open"), (30, 0, 26, "open"), (30, 0, -26, "low"), (45, -55, 0, "left"), (25, 0, 0, "avenue"),
                 (50, 70, 12, "right"), (30, 0, -20, "open"), (40, -35, 18, "low"), (45, 45, -14, "avenue"), (40, -75, 0, "left"), (30, 0, 34, "open"),
                 (30, 0, -34, "avenue"), (40, 30, 0, "low")]),
    dict(name="RED MESA", tall="cactus", low="rock", mountains="mesa", song=2, time=68, extra=58,
         road=0x04, verge=(0x28, 0x26), kerb=(0x34, 0x0C), line=0x0E, sky=[0x52, 0x54, 0x46, 0x38, 0x2A, 0x1C], far=(0x34, 0x38, 0x32), wood=(0xC5, 0x24, 0xC2),
         script=[(30, 0, 0, "tall"), (30, 0, 40, "low"), (30, 30, -40, "open"), (55, 80, 0, "right"), (30, 0, 30, "open"), (30, -30, -30, "low"),
                 (60, -85, 0, "left"), (30, 0, 48, "open"), (30, 0, -48, "open"), (45, 60, 20, "right"), (45, -60, -20, "left"), (40, 0, 0, "low"),
                 (45, 90, 0, "right"), (30, 0, 0, "low")]),
    dict(name="PINE PASS", tall="pine", low="rock", mountains="peaks", song=1, time=68, extra=56,
         road=0x06, verge=(0x0D, 0x0B), kerb=(0x86, 0x0F), line=0x1C, sky=[0x82, 0x84, 0x86, 0x88, 0x98, 0x9A], far=(0x83, 0x0F, 0x81), wood=(0xC4, 0x0E, 0x02),
         script=[(25, 0, 0, "tall"), (40, 50, 40, "right"), (40, -70, 30, "left"), (35, 0, -56, "open"), (45, 85, 0, "right"), (30, -40, 50, "avenue"),
                 (30, 40, -50, "open"), (50, -90, 20, "left"), (30, 0, 60, "low"), (30, 0, -60, "avenue"), (55, 75, -20, "right"), (40, -75, 30, "left"),
                 (30, 0, -40, "open"), (30, 0, 0, "low")]),
    dict(name="NIGHT DRIVE", tall="lamp", low="post", mountains="town", song=3, time=68, extra=59,
         road=0x01, verge=(0x00, 0x00), kerb=(0x04, 0x02), line=0x0F, sky=[0x00, 0x00, 0x00, 0x70, 0x71, 0x72], far=(0x01, 0x18, 0x46), wood=(0x1E, 0x0E, 0x03),
         script=[(30, 0, 0, "tall"), (45, 45, 0, "posts"), (45, -60, 0, "posts"), (30, 0, 30, "lamps"), (30, 0, -30, "lamps"), (55, 80, 0, "posts"),
                 (55, -90, 0, "posts"), (30, 0, 20, "posts"), (60, 60, -20, "posts"), (40, -60, 30, "posts"), (40, 90, -30, "posts"), (50, -80, 0, "posts"),
                 (30, 0, 0, "posts")]),
    dict(name="NEON CITY", tall="tower", low="lantern", mountains="town", song=5, time=68, extra=58,
         road=0x03, verge=(0x62, 0x60), kerb=(0x58, 0x9A), line=0x0F, sky=[0x50, 0x52, 0x54, 0x56, 0x48, 0x3A], far=(0x50, 0x1A, 0x9A), wood=(0x1C, 0x9C, 0x72),
         script=[(30, 0, 0, "tall"), (40, 75, 0, "right"), (35, -75, 0, "left"), (30, 0, 50, "street"), (35, 60, -50, "open"), (50, -95, 0, "left"),
                 (30, 0, 0, "street"), (50, 95, 20, "right"), (30, -50, -20, "street"), (30, 50, 40, "street"), (30, -50, -40, "street"), (55, 90, 0, "right"),
                 (45, -90, 0, "left"), (40, 0, 0, "low")]),
]


def song_of(n):
    return STAGES[n]["song"]


def data(st):
    """What the program needs of a stage, but its pictures: 64 bytes, and the script. (It ends with a 0: straight on)"""
    pal = []
    for i in (0, 1):
        pal += [st["verge"][i], st["kerb"][i], st["line"] if i == 0 else st["road"]]
    pal += list(st["far"])
    night = st["road"] < 2
    pal += [0x43, 0x0F, 0x00]                   # ours
    pal += [0x86, 0x0F, 0x00] if not night else [0x82, 0x36, 0x00]
    pal += [0x1A, 0x0F, 0x00] if not night else [0x22, 0x36, 0x00]
    pal += list(st["wood"]) + [0x0F, 0x1C, 0x46]
    length = sum(s[0] for s in st["script"])
    h = pal + st["sky"] + [st["road"], st["time"], length & 255, length >> 8, st["song"]]
    h += list(st["name"].center(20).encode())
    h += [st["extra"]]
    h += [0] * (64 - len(h))
    assert st["script"][-1][0] >= 28 and st["script"][-1][3] in ("low", "posts")     # (track.asm: the next stage comes in then)
    s = [2, 0, 0, NAMES.index("gate") * 8]      # the gate into it. A game that starts here leaves that out
    for n, c, g, p in st["script"]:
        s += [n, c & 255, g & 255, NAMES.index(p) * 8]
    assert len(h) == 64 and len(s) < 128
    return bytes(h + s + [0] * (128 - len(s)))
