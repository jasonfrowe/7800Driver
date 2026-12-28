#!/usr/bin/env python3
"""Draws everything: the road, the cars, the scenery, the font. Writes src/gen/*.bin and src/gen/gfx.asm.

  .venv/bin/python tools/gfx.py [--sheet FILE.png]

All of it is 160A (4 pixels a byte, a pixel about twice as wide as it's tall) and all of it but the text is for zones of
two lines: a picture's upper line is one page above its lower line, and its rows go from the bottom up.

  bank 0       the road: 64 widths, two to a pair of pages, each 104 bytes (docs/ENGINE.md). What's left of each page,
               48 bytes, takes small pictures.
  banks 1-6    a stage: what goes to the cartridge's RAM at $5E00 (pictures, mountains), and where it all is
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TWO = "--two" in sys.argv               # the two-player cart: a split screen, so everything's half as high, or a little more
GEN = ROOT / ("src/gen2" if TWO else "src/gen")
sys.path.insert(0, str(ROOT / "tools"))
from stages import PATTERNS, STAGES, data  # noqa: E402

FONT = "/System/Library/Fonts/Supplemental/Impact.ttf"
S = 6                                   # samples a line


def pack(a):
    """Pixels 0-3, (lines, width), to bytes"""
    a = np.asarray(a, int)
    return (a[:, 0::4] << 6 | a[:, 1::4] << 4 | a[:, 2::4] << 2 | a[:, 3::4]).astype(np.uint8)


# ---------------------------------------------------------------- the road
# A row is 416 pixels: the road's middle is at pixel 256. v (0-255) is where that middle goes, 128 for the screen's middle.
# The row starts at byte 63 - v/4, and is shown from pixel (v & 3) - 4: so pixel 256 lands on 256 - 4 (63 - v/4) + (v&3) - 4 = v.
# The screen's middle, 80, is therefore pixel 256 - 48.
MID = 256 - 48
WIDTHS = list(range(1, 35)) + list(range(36, 96, 2))        # half a road, in pixels


def road_line(w):
    x = np.arange(416) - MID + 0.5
    r = np.abs(x)
    a = np.ones(416, int)               # 1 the verge, 2 the kerb, 3 the lines, 0 the tarmac
    kerb = max(1.0, w * 0.12)
    a[r < w + kerb] = 2
    a[r < w] = 0
    if w >= 10:
        half = max(0.5, w * 0.022)
        for lane in (-1, 1):
            a[np.abs(x - lane * w / 3) < half] = 3
    return pack(a[None])[0]


def road_bank():
    b = np.zeros(0x4000, np.uint8)
    assert len(WIDTHS) == 64, len(WIDTHS)
    for i, w in enumerate(WIDTHS):
        page, lo = i // 2 * 2, i % 2 * 104
        step = 0.9 if w > 2 else 0
        b[(page + 1) * 256 + lo:][:104] = road_line(w - step / 2)
        b[page * 256 + lo:][:104] = road_line(w + step / 2)
    return b


# ---------------------------------------------------------------- pictures

class Pic:
    """A drawing in units of a line, any size, that's sampled down to each size it's needed in. Colours 0-3"""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("P", (int(w * S), int(h * S)))
        self.d = ImageDraw.Draw(self.im)

    def disc(self, x, y, r, c, ry=None):
        ry = r if ry is None else ry
        self.d.ellipse([(x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S], fill=c)
        return self

    def poly(self, pts, c):
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=c)
        return self

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=c)
        return self

    def line(self, pts, w, c):
        self.d.line([(x * S, y * S) for x, y in pts], fill=c, width=int(w * S), joint="curve")
        return self

    def sample(self, px, lines, solid=0.42):
        a = np.asarray(self.im)
        ys = np.arange(lines * 8) * a.shape[0] // (lines * 8)
        xs = np.arange(px * 8) * a.shape[1] // (px * 8)
        a = a[ys][:, xs]
        n = np.stack([(a == k).reshape(lines, 8, px, 8).mean((1, 3)) for k in range(4)], -1)
        return np.where(n[..., 1:].sum(-1) >= solid, n[..., 1:].argmax(-1) + 1, 0)

    def flip(self):
        p = Pic(self.w, self.h)
        p.im = self.im.transpose(Image.FLIP_LEFT_RIGHT)
        p.d = ImageDraw.Draw(p.im)
        return p


BODY, WHITE, BLACK = 1, 2, 3


def player(turn):
    """Our car from behind, 80 x 30: an open two-seater. turn -3 to 3: how far its nose is round"""
    p = Pic(80, 30)
    t = turn * 4
    p.rect(3, 26, 77, 30, BLACK)                                                     # shadow
    p.poly([(16 + t * 1.6, 8), (64 + t * 1.6, 8), (72 + t * .5, 15), (8 + t * .5, 15)], BODY)       # bonnet, beyond
    p.poly([(18 + t * 1.5, 7), (62 + t * 1.5, 7), (59 + t * 1.7, 1), (21 + t * 1.7, 1)], WHITE)     # windscreen
    p.poly([(21 + t * 1.5, 7), (59 + t * 1.5, 7), (56 + t * 1.7, 2.6), (24 + t * 1.7, 2.6)], BLACK)
    for x, c in ((30, WHITE), (50, BODY)):                                           # two heads
        p.disc(x + t, 6.5, 4.4, c, 4).rect(x + t - 5, 9.5, x + t + 5, 13, BLACK)
    p.poly([(6, 13), (74, 13), (78, 18), (78, 24), (2, 24), (2, 18)], BODY)
    p.rect(8, 13, 72, 14.4, WHITE)
    for x in (4, 62):                                                                # tyres
        p.rect(x, 22, x + 14, 30, BLACK)
    p.rect(7, 17, 24, 21, BLACK).rect(56, 17, 73, 21, BLACK)
    p.rect(9, 18, 16, 20.4, WHITE).rect(64, 18, 71, 20.4, WHITE)
    p.rect(31, 17.4, 49, 22, WHITE).rect(34, 19, 46, 20.6, BLACK)
    p.rect(20, 24, 60, 26, BLACK)
    return p


def car():
    p = Pic(80, 30)
    p.rect(4, 26, 76, 30, BLACK)
    p.poly([(20, 1), (60, 1), (68, 12), (12, 12)], BODY)
    p.poly([(23, 3), (57, 3), (62, 11), (18, 11)], BLACK)
    p.poly([(26, 4), (34, 4), (28, 10), (22, 10)], WHITE)
    p.poly([(8, 11), (72, 11), (77, 16), (77, 25), (3, 25), (3, 16)], BODY)
    p.rect(6, 23, 18, 30, BLACK).rect(62, 23, 74, 30, BLACK)
    p.rect(6, 15, 19, 19, WHITE).rect(61, 15, 74, 19, WHITE)
    p.rect(30, 17, 50, 21, WHITE)
    p.rect(18, 24, 62, 26.4, BLACK)
    return p


def truck():
    p = Pic(88, 56)
    p.rect(4, 51, 84, 56, BLACK)
    p.rect(3, 1, 85, 46, BODY).rect(6, 4, 82, 42, WHITE)
    p.rect(43, 4, 45, 42, BLACK).rect(3, 43, 85, 46, BLACK)
    p.rect(12, 14, 38, 24, BODY).rect(50, 14, 76, 24, BODY)
    p.rect(8, 44, 80, 50, BLACK).rect(6, 46, 24, 56, BLACK).rect(64, 46, 82, 56, BLACK)
    p.rect(28, 46, 36, 49, BODY).rect(52, 46, 60, 49, BODY)
    return p


def chevron():
    """To the right. Palette 7: 1 white, 2 yellow, 3 red"""
    p = Pic(64, 36)
    p.rect(10, 24, 14, 36, 1).rect(50, 24, 54, 36, 1)
    p.rect(0, 0, 64, 25, 1).rect(2, 2, 62, 23, 3)
    for x in (8, 26, 44):
        p.poly([(x, 4), (x + 6, 4), (x + 15, 12.5), (x + 6, 21), (x, 21), (x + 8, 12.5)], 1)
    return p


def gate():
    p = Pic(48, 80)
    p.rect(20, 22, 27, 80, 1)
    for y in range(4):
        for x in range(6):
            p.rect(x * 8, y * 6, x * 8 + 8, y * 6 + 6, 1 if (x + y) % 2 else 3)
    return p.rect(0, 23, 48, 25, 2)


# scenery, palette 6. Stages say what 1-3 are: mostly leaf, wood and dark
def palm():
    p = Pic(80, 96)
    p.line([(36, 96), (37, 74), (41, 50), (46, 28)], 6, 2)
    for y in range(34, 94, 8):
        p.line([(36 + (94 - y) * .13, y), (42 + (94 - y) * .13, y)], 1.6, 3)
    import math
    for a in (-168, -140, -110, -74, -42, -14, 18, 198):
        r, c = math.radians(a), 1 if a % 4 else 3
        pts = [(46, 26)]
        for k in range(1, 9):
            u = k / 8
            pts.append((46 + 36 * u * math.cos(r), 26 + 24 * u * math.sin(r) + 20 * u * u))
        p.line(pts, 6.4, c)
        p.line(pts[:7], 3, 1)
    return p.disc(45, 28, 3.6, 2).disc(50, 30, 3, 2)


def bush():
    p = Pic(64, 30)
    for x, y, r in ((14, 20, 12), (32, 14, 14), (50, 20, 12), (24, 22, 9), (42, 22, 9)):
        p.disc(x, y, r, 1, r * .95)
    for x, y, r in ((12, 24, 7), (34, 23, 8), (54, 25, 6)):
        p.disc(x, y, r, 3, r * .7)
    for x, y in ((18, 12), (36, 8), (48, 14), (28, 18)):
        p.disc(x, y, 2.6, 2)
    return p


def cactus():
    p = Pic(56, 80)
    for pts in ([(28, 80), (28, 6)], [(28, 52), (10, 52), (10, 30)], [(28, 42), (46, 42), (46, 18)]):
        p.line(pts, 11, 1)
        for x, y in pts[1:]:
            p.disc(x, y, 5.5, 1)
    for pts in ([(31, 78), (31, 8)], [(12.6, 50), (12.6, 32)], [(48.6, 40), (48.6, 20)]):
        p.line(pts, 3, 3)
    return p


def rock():
    p = Pic(72, 34)
    p.poly([(2, 34), (8, 18), (20, 12), (28, 2), (44, 4), (52, 14), (64, 18), (70, 34)], 2)
    p.poly([(44, 4), (52, 14), (64, 18), (70, 34), (46, 34), (40, 18)], 3)
    p.poly([(8, 34), (14, 24), (24, 26), (26, 34)], 3)
    return p


def pine():
    p = Pic(64, 100)
    p.rect(28, 84, 36, 100, 3)
    for y0, y1, w in ((52, 88, 30), (28, 64, 23), (2, 40, 16)):
        p.poly([(32, y0), (32 + w, y1), (32 - w, y1)], 1)
        p.poly([(32, y0), (32 + w, y1), (36, y1 - 4)], 3)
        p.poly([(32, y0), (32 - w * .62, y0 + (y1 - y0) * .62), (30, y0 + (y1 - y0) * .5)], 2)
    return p


def lamp():
    p = Pic(48, 100)
    p.rect(34, 8, 38, 100, 3).rect(10, 6, 38, 10, 3)
    return p.disc(12, 12, 9, 2, 5).disc(12, 12, 5, 1, 3)


def post():
    p = Pic(16, 30)
    return p.rect(4, 0, 12, 30, 2).rect(4, 5, 12, 13, 1).rect(4, 22, 12, 30, 3)


def tower():
    p = Pic(80, 100)
    p.rect(4, 6, 76, 100, 3).rect(4, 6, 76, 9, 2)
    for y in range(14, 96, 9):
        for x in range(9, 70, 11):
            if (x * 7 + y * 5) % 4:
                p.rect(x, y, x + 6.5, y + 4.5, 1 if (x + y) % 3 else 2)
    return p


SCENERY = dict(palm=palm, bush=bush, cactus=cactus, rock=rock, pine=pine, lamp=lamp, post=post, tower=tower, lantern=lamp)

# A picture's biggest width in pixels, and 8 sizes, for half a road of so many pixels
SIZES = [80, 62, 47, 35, 26, 18, 12, 7]
# (picture, its width and height in pixels and lines where half the road is 74 pixels)
CAR, TRUCK, TALL, LOW, CHEVL, CHEVR, GATE, SPARE = range(8)
WIDE = dict(car=(40, 30), truck=(42, 54), palm=(42, 88), bush=(40, 34), cactus=(28, 70), rock=(40, 34), pine=(36, 92), lamp=(28, 96),
            post=(8, 30), lantern=(20, 56), tower=(40, 96), chevron=(36, 40), gate=(24, 80))

if TWO:
    WIDE = dict(car=(34, 18), truck=(38, 30), palm=(38, 48), bush=(36, 18), cactus=(26, 40), rock=(36, 18), pine=(32, 50), lamp=(24, 52),
                post=(8, 16), lantern=(18, 32), tower=(38, 54), chevron=(34, 22), gate=(24, 44))


def rows(a):
    """(rows of two lines from the bottom up) of (lower line's bytes, upper line's)"""
    b = pack(a)
    if len(b) % 2:
        b = np.vstack([np.zeros((1, b.shape[1]), np.uint8), b])
    return [(b[i + 1], b[i]) for i in range(len(b) - 2, -1, -2)]


def sizes(name, pic):
    w, h = WIDE[name]
    out = []
    for s in SIZES:
        k = (s if name == "car" else min(s, 60)) / 78     # (what's nearest is no bigger than this: there's no room)
        px = max(4, int(round(w * k / 4 + .1)) * 4)
        n = max(2, int(round(h * k / 2)) * 2)
        out.append(rows(pic.sample(px, n, .2 if name in ("lamp", "lantern", "gate", "palm", "cactus") else .42)))
    return out


class Space:
    """Pairs of pages: (its first page, where it's free, up to)"""
    def __init__(self, mem, base, pages):
        self.mem, self.base = mem, base
        self.at = [[p, 0, 256] for p in range(0, pages, 2)]

    def store(self, page, lo, pic):
        for low, high in pic:
            if lo == 256:
                page, lo = page + 2, 0
            assert not self.mem[page * 256 + lo:][:len(low)].any()
            self.mem[page * 256 + lo:][:len(low)] = low
            self.mem[(page + 1) * 256 + lo:][:len(low)] = high
            lo += len(low)

    def put(self, pic):
        """In one pair, or over the end of one where a row ends just there"""
        w, n = len(pic[0][0]), w_n(pic)
        fits = [s for s in self.at if s[2] - s[1] >= n]
        if fits:
            s = min(fits, key=lambda s: s[2] - s[1])
            lo = s[1]
            s[1] += n
            self.store(s[0], lo, pic)
            return self.base + s[0] * 256 + lo
        return None


def fill(mem, start, pics):
    """All of {key: picture} end to end into mem, from byte start of a line on: (their places, the end). A row must not run over the
    end of a page. Of many orders, the one that ends first"""
    def lay(order):
        at, x = {}, start
        for k in order:
            w, n, lo = len(pics[k][0][0]), w_n(pics[k]), x % 256
            if n > 256 - lo:
                over = (256 - lo) % w               # and what goes on in the next pair must fit in it
                x += over if n - (256 - lo - over) <= 256 // w * w else 256 - lo + 256 % w * (n > 256)
            at[k] = x
            x += n
        return at, x
    rng = np.random.default_rng(1)
    keys = sorted(pics, key=lambda k: -w_n(pics[k]))
    at, end = min((lay(keys if t == 0 else [keys[i] for i in rng.permutation(len(keys))]) for t in range(3000)), key=lambda r: r[1])
    sp = Space(mem, 0, 34)
    for k, x in at.items():
        sp.store(x // 256 * 2, x % 256, pics[k])
    return {k: 0x5E00 + x // 256 * 512 + x % 256 for k, x in at.items()}, end


def w_n(pic):
    return len(pic) * len(pic[0][0])


def mountains(kind, seed):
    """256 x 16, going round. 1 the mass, 2 its lit side, 3 what's in front"""
    rng = np.random.default_rng(seed)
    a = np.zeros((16, 256), int)
    x = np.arange(256)
    ring = lambda c, w: np.maximum(0, 1 - np.abs((x - c + 128) % 256 - 128) / w)
    if kind == "peaks":
        for c in range(0, 256, 23):
            c += rng.integers(-6, 7)
            h, w = rng.integers(8, 17), rng.integers(14, 24)
            top = h * ring(c, w)
            for y in range(16):
                on = top > 15.5 - y
                a[y][on] = np.where((((x - c + 128) % 256 - 128) < (y % 3) - 1), 2, 1)[on]
    elif kind == "mesa":
        for c in range(0, 256, 37):
            c += rng.integers(-8, 9)
            h, w = rng.integers(7, 15), rng.integers(9, 18)
            top = np.minimum(h, (h + 8) * ring(c, w) * 1.6)
            for y in range(16):
                on = top > 15.5 - y
                a[y][on] = 2 if y in (16 - h, 19 - h) else 1
                a[y][on & (((x - c + 128) % 256 - 128) > w * .3)] = 3
    elif kind == "hills":
        top = 6 + 2.5 * np.sin(x * 2 * np.pi / 128) + 2 * np.sin(x * 2 * np.pi * 5 / 256 + 1)
        front = 3 + 1.6 * np.sin(x * 2 * np.pi * 3 / 256 + 2)
        for y in range(16):
            a[y][top > 15.5 - y] = 1
            a[y][(top > 15.5 - y) & (top <= 16.5 - y)] = 2
            a[y][front > 15.5 - y] = 3
    else:                               # a town
        c = 0
        while c < 256:
            w, h = int(rng.integers(5, 13)), int(rng.integers(4, 15))
            a[16 - h:, c:c + w] = 1
            for y in range(17 - h, 15, 2):
                for i in range(c + 1, min(c + w - 1, 256), 2):
                    if rng.random() < .4:
                        a[y, i] = 2 if rng.random() < .8 else 3
            c += w + int(rng.integers(0, 3))
    b = pack(np.hstack([a, a[:, :160]]))        # 104 bytes a line, as the road's: any 41 from the first 64 on
    return [(b[15 - 2 * i], b[14 - 2 * i]) for i in range(8)]


def boom(k):
    import math
    p = Pic(80, 40)
    for r, c in (((20, 3), (14, 2), (7, 1)), ((19, 3), (15, 2), (11, 0)))[k]:
        p.poly([(40 + (r if i % 2 else r * .62) * 1.9 * math.cos(i * math.pi / 9), 20 + (r if i % 2 else r * .62) * math.sin(i * math.pi / 9)) for i in range(18)], c)
    return rows(p.sample(32, 18 if TWO else 32))


def dust(k):
    p = Pic(24, 10)
    for x, y, r in (((7, 6, 4), (16, 5, 4)), ((5, 4, 3), (18, 3, 3), (12, 7, 2.6)))[k]:
        p.disc(x, y, r, WHITE)
    return rows(p.sample(12, 6 if TWO else 10))


# ---------------------------------------------------------------- the font: 64 signs, in three inks, then 64 cells for big numbers or the title

# 3 x 7 letters (Mega Racer 7800's): seven rows of three bits, as octal. # a full piece of the progress bar, @ an empty one
LETTERS = {
    "0": "7555557", "1": "2622227", "2": "7117447", "3": "7113117", "4": "5557111", "5": "7447117", "6": "7447557", "7": "7111222",
    "8": "7557557", "9": "7557117", "A": "2557555", "B": "6556556", "C": "3444443", "D": "6555556", "E": "7446447", "F": "7446444",
    "G": "3445553", "H": "5557555", "I": "7222227", "J": "1111152", "K": "5566655", "L": "4444447", "M": "5777555", "N": "6555555",
    "O": "2555552", "P": "6556444", "Q": "2555573", "R": "6556555", "S": "3443116", "T": "7222222", "U": "5555557", "V": "5555552",
    "W": "5557775", "X": "5522255", "Y": "5552222", "Z": "7112447", "!": "2222202", "?": "7113202", ".": "0000002", ",": "0000024",
    ":": "0020020", "-": "0007000", "/": "1112444", "'": "2200000", "+": "0027200", "(": "1222221", ")": "4222224", "*": "0525250",
    ">": "4212400", "<": "1246421", "=": "0070700", "&": "5577275", "#": "0777770", "@": "0070000",
}


def font():
    f = np.zeros((8, 256), np.uint8)
    for c in range(64):
        for y, r in enumerate(LETTERS.get(chr(c + 32), "0000000")):
            for ink in (1, 2, 3):
                f[7 - y, c + 64 * (ink - 1)] = sum(((int(r) >> (2 - x)) & 1) * ink << (6 - 2 * x) for x in range(3))
    f[:, 3] = [0, 0, 0xFF & 0x55, 0x55, 0x55, 0x55, 0, 0]
    f[:, 3 + 64] = [0, 0, 0xAA, 0xAA, 0xAA, 0xAA, 0, 0]
    return f


def cells(im):
    """64 cells of 4 x 8, 32 to a row: (16 lines, 128 pixels)"""
    b = pack(im)
    f = np.zeros((8, 64), np.uint8)
    for r in range(2):
        for y in range(8):
            f[7 - y, r * 32:r * 32 + 32] = b[r * 8 + y]
    return f


def big_digits():
    im = np.zeros((16, 128), int)
    seg = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
    at = dict(a=(0, 0, 7, 2), b=(5, 0, 7, 8), c=(5, 7, 7, 15), d=(0, 13, 7, 15), e=(0, 7, 2, 15), f=(0, 0, 2, 8), g=(0, 6, 7, 8))
    for d, ss in seg.items():
        for s in ss:
            x0, y0, x1, y1 = at[s]
            im[y0:y1, int(d) * 8 + x0:int(d) * 8 + x1] = 1
    return cells(im)


def logo(text="7800 DRIVER"):
    f = ImageFont.truetype(FONT, 150)
    im = Image.new("L", (1600, 200))
    d = ImageDraw.Draw(im)
    d.text((10, 0), text, font=f, fill=255)
    x0, y0, x1, y1 = im.getbbox()
    a = np.asarray(im.crop((x0, y0, x1, y1)).resize((122 * 8, 14 * 8))) > 127
    m = a.reshape(14, 8, 122, 8).mean((1, 3)) > .5
    g = np.zeros((16, 128), int)
    split = 122 * 4 // 11 + 3
    for y in range(14):                 # leaning forward
        sh = 4 - y // 4
        g[y + 1, 1 + sh:1 + sh + 122][m[y]] = 1
    out = np.where(g > 0, 2, 0)
    out[9:, :][g[9:] > 0] = 1
    return cells(out)


TEXT = {'s_pass': '    PASS',
        's_close': '  CLOSE!',
        'm0': '3',
        'm1': '2',
        'm2': '1',
        'm3': 'GO!',
        'm4': "TIME'S UP - GAME OVER",
        'm5': 'EXTRA TIME!',
        'm6': 'A HIGH SCORE! TURN AND PRESS',
        's_turn': 'CENTRE THE PADDLE',
        's_joy': 'PLUG IN A PADDLE, OR USE THE JOYSTICK',
        's_press': 'PRESS THE BUTTON TO START',
        's_normal': 'LEVEL: NORMAL    SELECT TO CHANGE',
        's_hard': 'LEVEL: HARD    SELECT TO CHANGE',
        's_normal2': 'LEVEL: NORMAL',
        's_hard2': 'LEVEL: HARD',
        's_score': 'SCORE',
        's_time': 'TIME',
        's_stage': 'STAGE',
        's_kmh': 'KM/H'}


if TWO:
    TEXT = {'m0': '3', 'm1': '2', 'm2': '1', 'm3': 'GO!',
            'm4': 'YOU WIN!  RACES 0-0',             # (two.asm puts the numbers in)
            'm5': 'YOU LOSE  RACES 0-0',
            'm6': 'YOU WIN THE MATCH!  0-0',
            'm7': 'YOU LOSE THE MATCH  0-0',
            'm8': 'PLAYER VS CPU (NORMAL)   PAUSE: CHANGE',     # (these three are as long as each other: they're written over each other)
            'm9': 'PLAYER VS CPU (HARD)     PAUSE: CHANGE',
            'm10': 'PLAYER VS PLAYER         PAUSE: CHANGE',
            's_first': '1ST', 's_second': '2ND',
            's_cpu': 'COMPUTER'}                     # (the rest is in boot.asm)


# ----------------------------------------------------------------

def main():
    GEN.mkdir(exist_ok=True)
    road = road_bank()
    gaps = Space(road, 0x8000, 64)
    gaps.at = [[p, 208, 256] for p in range(0, 64, 2)]
    def keep(pic):
        a = gaps.put(pic) if w_n(pic) <= 48 else None
        return (a, pic)
    cars = [keep(p) for p in sizes("car", car())]
    trucks = [keep(p) for p in sizes("truck", truck())]
    chev = chevron()
    cr, cl = [keep(p) for p in sizes("chevron", chev)], [keep(p) for p in sizes("chevron", chev.flip())]
    gates = [keep(p) for p in sizes("gate", gate())]
    players = [(None, rows(player(t).sample(*((32, 18) if TWO else (40, 30))))) for t in (-3, -1, 0, 1, 3)]
    fx = [keep(boom(0)), keep(boom(1)), keep(dust(0))]
    scen = {nm: [keep(p) for p in sizes(nm, SCENERY[nm]())] for st in STAGES for nm in (st["tall"], st["low"])}
    # The next stage comes in while this one's still on the screen, so what they share has the same place in all of them:
    # mountains (8 pages), tall scenery, what's shared, low scenery. Each part is copied by whole pages.
    shared = cars + trucks + cl + cr + gates + players + fx
    def place(start, pairs):                    # pictures, places and the end of those that aren't beside the road
        mem, same = np.zeros(0x2200, np.uint8), {}
        for a, q in pairs:
            if a is None:
                same[b"".join(bytes(l) + bytes(h) for l, h in q) + bytes([len(q)])] = q
        at, end = fill(mem, start, same)
        return mem, [a or at[b"".join(bytes(l) + bytes(h) for l, h in q) + bytes([len(q)])] for a, q in pairs], end
    talls = {st["tall"]: place(4 * 256, scen[st["tall"]]) for st in STAGES}
    t_end = max(e for _, _, e in talls.values())
    s_mem, s_at, s_end = place(t_end, shared)
    lows = {st["low"]: place(s_end, scen[st["low"]]) for st in STAGES}
    l_end = max(e for _, _, e in lows.values())
    if l_end > 16 * 256:                        # (the last two pages take the tables, just as they are in the bank)
        sys.exit(f"no room: {l_end - 16 * 256} bytes a line too many")
    for n, st in enumerate(STAGES, 1):
        (t_mem, t_at, _), (l_mem, l_at, _) = talls[st["tall"]], lows[st["low"]]
        ram = np.zeros(0x2200, np.uint8)
        for i, r in enumerate(mountains(st["mountains"], n)):
            Space(ram, 0x5E00, 34).store(i // 2 * 2, i % 2 * 104, [r])
        for m in (t_mem, s_mem, l_mem):
            assert not (ram.astype(bool) & m.astype(bool)).any()
            ram |= m
        every = cars + trucks + scen[st["tall"]] + scen[st["low"]] + cl + cr + gates + players + fx
        at = s_at[:16] + t_at + l_at + s_at[16:]
        pals = [4] * 8 + [5] * 8 + [6] * 16 + [7] * 24 + [3] * 5 + [7, 7, 3]
        assert len(at) == 64
        lut = bytes(a & 255 for a in at) + bytes(a >> 8 for a in at)
        lut += bytes(pals[i] << 5 | (-len(every[i][1][0][0]) & 31) for i in range(64))
        lut += bytes(len(p[0][0]) for _, p in every) + bytes(len(p) for _, p in every)
        (GEN / f"stage{n}.bin").write_bytes(ram.tobytes()[:0x2000] + lut + data(st))
    solid = gaps.put([([255] * 20, [255] * 20)]) if TWO else 0          # the black lines between the halves
    # the text the program shows, in what's left there: any byte of those tails, on either line's page
    holes = [[0x8000 + (s[0] + k) * 256 + s[1], s[2] - s[1]] for s in gaps.at for k in (0, 1)]
    strings = []
    for nm, t in sorted(TEXT.items(), key=lambda t: -len(t[1])):
        h = min((h for h in holes if h[1] > len(t)), key=lambda h: h[1])
        a = h[0] - 0x8000
        assert not road[a:a + len(t) + 1].any()
        road[a:a + len(t)] = list(t.encode())
        strings.append(f"{nm:8}= ${h[0]:04X}   ; {t}")
        h[0], h[1] = h[0] + len(t) + 1, h[1] - len(t) - 1
    (GEN / "road.bin").write_bytes(road.tobytes())
    f = font()
    f[:, 192:] = big_digits()
    (GEN / "font.bin").write_bytes(f.tobytes())
    (GEN / "logo.bin").write_bytes(logo().tobytes())
    if TWO:
        (GEN / "wins.bin").write_bytes(b"".join(logo(t).tobytes() for t in ("PLAYER 1 WINS!", "PLAYER 2 WINS!", "COMPUTER WINS!")))

    # tables by 2 x half a road's width in pixels, 0-199
    lo, hi, z, mask, size = [], [], [], [], []
    for w2 in range(200):
        i = min(range(64), key=lambda i: abs(WIDTHS[i] - w2 / 2))
        lo.append(i % 2 * 104)
        hi.append(0x80 + i // 2 * 2)
        z.append(int(64 * 192 / max(w2, 1)) & 255)
        mask.append(0x20 if w2 >= 30 else 0)
        size.append(min(range(8), key=lambda s: abs(np.log(SIZES[s] / max(w2 / 2, .5)))))
    out = ["; Generated by tools/gfx.py. Do not edit.", ""]
    for nm, t in (("rw_lo", lo), ("rw_hi", hi), ("rw_z", z), ("rw_mask", mask), ("sz_of", size)):
        out.append(nm)
        out += ["    .byte " + ",".join(map(str, t[i:i + 20])) for i in range(0, len(t), 20)]
    out.append("patterns")
    out += ["    .byte " + ",".join(map(str, p)) + f"      ; {n}" for n, p in PATTERNS.items()]
    out += ["; text, each ending with a 0"] + strings
    if TWO:
        out.append(f"SOLID   = ${solid:04X}   ; 20 bytes, in two pages")
    out += ["; what's copied for the next stage: its pages in PICS, in pairs", f"TALL_AT = {4 * 2}", f"TALL_N  = {(t_end + 255) // 256 * 2 - 8}",
            f"LOW_AT  = {s_end // 256 * 2}", f"LOW_N   = {(l_end + 255) // 256 * 2 - s_end // 256 * 2}"]
    (GEN / "gfx.asm").write_text("\n".join(out) + "\n")
    print(f"pictures: free {16 * 256 - l_end} bytes a line in the stages, {sum(s[2] - s[1] for s in gaps.at)} beside the road")
    if "--sheet" in sys.argv:
        sheet(sys.argv[sys.argv.index("--sheet") + 1], cars, trucks, scen, cr, gates, players, fx)


def sheet(path, *groups):
    im = np.zeros((900, 420), int)
    y = 4
    pics = []
    for g in groups:
        pics += [g] if isinstance(g, list) else list(g.values())
    col, y, tall = 4, 4, 0
    for g in pics:
        for _, p in g:
            a = np.vstack([[np.unpackbits(np.frombuffer(bytes(r), np.uint8)).reshape(-1, 2) @ [2, 1] for r in (hi_, lo_)] for lo_, hi_ in p[::-1]])
            if col + a.shape[1] > 410:
                col, y, tall = 4, y + tall + 4, 0
            im[y:y + a.shape[0], col:col + a.shape[1]] = a
            col += a.shape[1] + 4
            tall = max(tall, a.shape[0])
        col, y, tall = 4, y + tall + 4, 0
    im = im[:y]
    rgb = np.array([[90, 130, 170], [200, 50, 50], [255, 255, 255], [0, 0, 0]], np.uint8)[im]
    Image.fromarray(rgb).resize((420 * 4, y * 2), Image.NEAREST).save(path)


if __name__ == "__main__":
    main()
