#!/usr/bin/env python3
"""The soundtrack and the effects: writes src/gen/music.asm.

The songs are in tools/songs.py, which explains the notation, arranged for the player in src/sound.asm: the lead and the second guitar on
POKEY 1, the bass, the drums and the cymbals on POKEY 2. Bars that come again are stored once, and called.
"""
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from songs import SONGS  # noqa: E402

NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
QUALITIES = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "sus4": (0, 5, 7)}
BASE = 24                                     # note 0 is C1

# name: wave (square, or the 4-bit polynomial's rasp), vibrato, volumes a frame (the last is held), and semitones a frame at the start
MUSIC_VOL = .85                               # the guitars and the bass
DRUM_VOL = .76                                # as much quieter as they are
INSTR = {
    "lead": ("square", 1, [12, 12, 11, 11, 10, 10, 10, 9], [-2, -1]),      # a bend up into the note
    "synth": ("square", 1, [8, 10, 12, 12, 11, 11, 10, 10, 9, 9, 8], [12]),
    "twin": ("square", 1, [8, 9, 9, 8, 8, 7], [-1]),
    "pluck": ("square", 0, [9, 8, 7, 6, 5, 4, 4, 3, 3, 2, 2, 1, 0], []),
    "chug": ("rasp", 0, [7, 7, 5, 4, 3, 2, 1, 0], []),                                   # the strings damped
    "power": ("rasp", 0, [7, 7, 7, 6, 6, 6, 5], []),
    "bass": ("rasp", 0, [10, 9, 9, 8, 8, 7, 7, 6], []),
}
# (AUDC, AUDF) a frame. The drums' channel runs at 15.7 kHz, the cymbals' at 1.79 MHz
DRUMS = [
    ("K", [(0x8C, 3), (0xAC, 26), (0xAC, 50), (0xAB, 78), (0xAA, 108), (0xA8, 140), (0xA6, 172), (0xA3, 200)]),
    ("S", [(0xAC, 18), (0x8B, 2), (0x8A, 3), (0x89, 3), (0x87, 4), (0x86, 4), (0x84, 5), (0x82, 6), (0x81, 6)]),
    ("T", [(0xAB, 32), (0xAA, 38), (0xA9, 45), (0xA7, 52), (0xA6, 58), (0xA3, 64)]),
    ("M", [(0xAB, 46), (0xAA, 55), (0xA9, 64), (0xA7, 73), (0xA6, 82), (0xA3, 90)]),
    ("L", [(0xAB, 66), (0xAA, 78), (0xA9, 90), (0xA7, 102), (0xA6, 114), (0xA3, 126)]),
    ("h", [(0x85, 60), (0x83, 60), (0x81, 60), (0x81, 60)]),
    ("o", [(0x85, 66), (0x84, 66), (0x84, 66), (0x83, 66), (0x83, 66), (0x83, 66), (0x82, 66), (0x81, 66), (0x81, 66)]),
    ("C", [(0x87, 90), (0x86, 90), (0x86, 88)] + [(0x80 + v, 86) for v in (5, 5, 5, 4, 4, 4, 4, 3, 3, 3, 3, 2, 2, 2, 2, 1, 1, 1, 1)]),
    ("r", [(0x88, 130), (0x86, 120), (0x85, 110), (0x84, 104), (0x83, 100), (0x81, 100), (0x81, 100)]),      # a snare's wires
]
DR = {n: i for i, (n, _) in enumerate(DRUMS)}


class Bars:
    """Bars of [(note or None, sixteenths)], each kept once, whatever its key if key is given"""
    def __init__(self):
        self.names, self.lines = {}, []

    def call(self, seq, key=False):
        up = 0
        if key:
            up = min((n for n, _ in seq if n is not None), default=0)
            seq = [(n if n is None else n - up, d) for n, d in seq]
        k = tuple(seq)
        if k not in self.names:
            self.names[k] = f"bar{len(self.names)}"
            self.lines.append(self.names[k])
            b, was = [], None
            for n, d in seq:
                if d != was:
                    b.append(0x90 + d)
                    was = d
                b.append(0x80 if n is None else n)
            b.append(0x84)
            self.lines += ["    .byte " + ",".join(map(str, b[i:i + 24])) for i in range(0, len(b), 24)]
        return (f"    .byte $85,{up}\n" if key else "") + f"    .byte $83,<{self.names[k]},>{self.names[k]}"


bars = Bars()


def chord(name, up):
    name, _, low = name.partition("/")
    root = name[:2] if name[1:2] in ("#", "b") else name[:1]
    r = NAMES[root] + up
    return (NAMES[low] + up if low else r) % 12, [r % 12 + i for i in QUALITIES[name[len(root):]]]


def steps(hits, total=16):
    """[(sixteenth, note)] to [(note, length)], resting until the first"""
    out, at = [], 0
    if not hits or hits[0][0] > 0:
        first = hits[0][0] if hits else total
        out.append((None, first))
    for i, (t, n) in enumerate(hits):
        out.append((n, (hits[i + 1][0] if i + 1 < len(hits) else total) - t))
    return out


def lead_bars(sec, count):
    if not sec.get("lead"):
        return [[(None, 16)]] * count
    out = []
    for b in sec["lead"].split("|"):
        bar = []
        for tok in b.split():
            n, d = tok.split(":")
            bar.append((None if n == "r" else 12 * (int(n[-1]) + 1) + NAMES[n[:-1]] + sec.get("up", 0) - BASE, int(d)))
        assert sum(d for _, d in bar) == 16, b
        out.append(bar)
    assert len(out) == count, sec["lead"]
    return out


def twin(lead, pcs):
    """The lead's bar with the chord's note next below it, a third or more down"""
    return [(n if n is None else max(m for m in range(n - 12, n - 2) if (m + BASE) % 12 in {p % 12 for p in pcs}), d) for n, d in lead]


def echo(prev, bar, late=3):
    """The lead's bar, late: with the end of the one before"""
    flat = [x for b in (prev, bar) for n, d in b for x in [(n, True)] + [(n, False)] * (d - 1)][16 - late:32 - late]
    out = []
    for i, (n, new) in enumerate(flat):
        if new or i == 0:
            out.append([n if new else None, 1])
        else:
            out[-1][1] += 1
    return [tuple(x) for x in out]


def arrange(name, song):
    v = [[] for _ in range(5)]
    for k, sec in enumerate(song["sections"]):
        chords = [c.strip() for c in sec["chords"].split("|")]
        n, up = len(chords), sec.get("up", 0)
        ins = {**song["ins"], **sec.get("ins", {})}
        for q in range(5):
            v[q].append(f"song_{name}_{q}_{k}")
        for q, part in ((0, "lead"), (1, "two")):
            v[q].append(f"    .byte $81,{list(INSTR).index(ins[part])}")
        leads = lead_bars(sec, n)
        for i, c in enumerate(chords):
            nxt = chord(chords[(i + 1) % n], up)[0]
            low, pcs = chord(c, up)

            def pattern(p, floor):
                note = lambda pc: floor + (pc - floor) % 12 - BASE
                root, to = note(low), note(nxt)
                at = {"R": root, "O": root + 12, "5": root + 7, "3": root + pcs[1] - pcs[0], "a": to - 1 if to > note(floor) else to + 2}
                hits = []
                for t, ch in enumerate(p[i % len(p)]):
                    if ch == "." and hits and hits[-1][1] is not None and p is sec["bass"]:
                        hits.append((t, None))              # the bass stops short; the guitars ring
                    elif ch not in "-.":
                        hits.append((t, at[ch]))
                return steps(hits)
            v[0].append(bars.call(leads[i]))
            two = sec["two"]
            v[1].append(bars.call(twin(leads[i], pcs) if two == "twin" else echo(leads[i - 1], leads[i]) if two == "echo" else pattern(two, 40), True))    # E2 up
            v[2].append(bars.call(pattern(sec["bass"], 28), True))        # E1 up
            kit = sec["fill"] if i == n - 1 and "fill" in sec else sec["kit"]
            v[3].append(bars.call(steps([(t, DR[c]) for t, c in enumerate(kit[0]) if c != "."])))
            top = ["C" if t == 0 and i == 0 and k else "r" if kit[0][t] == "S" else kit[1][t] for t in range(16)]
            v[4].append(bars.call(steps([(t, DR[c]) for t, c in enumerate(top) if c != "."])))
    for q in (1, 2):                                # a key that's set already needn't be again (but where the song starts over)
        was, out = None, []
        for x in "\n".join(v[q]).split("\n"):
            if x.startswith("song_"):
                was = None
            if x.startswith("    .byte $85"):
                if x == was:
                    continue
                was = x
            out.append(x)
        v[q] = out
    lines = [f"song_{name} .byte {song['speed']}", "    .word " + ",".join(f"song_{name}_{q}_s" for q in range(5))]
    for q in range(5):
        lines.append(f"song_{name}_{q}_s")
        if q == 2:
            lines.append(f"    .byte $81,{list(INSTR).index('bass')}")
        lines += v[q]
        at = f"song_{name}_{q}_{song['loop']}"
        lines.append("    .byte $86" if name == "Over" else f"    .byte $82,<{at},>{at}")
    return lines


# ---------------------------------------------------------------- effects: (AUDC, AUDF, AUDV) a frame; channel; priority

def sweep(c, f0, f1, v0, v1, n):
    return [(c, round(f0 + (f1 - f0) * i / (n - 1)), round(v0 + (v1 - v0) * i / (n - 1))) for i in range(n)]


def tune(c, fs, each, v):
    return [(c, f, v) for f in fs for _ in range(each)]


SFX_VOL = 1                                   # to be heard over the music
SFX = [
    ("BUMP", 1, 5, [(12, 20, 15), (8, 12, 15), (8, 16, 13), (8, 20, 9), (8, 24, 5)]),
    ("PASS", 1, 3, sweep(8, 2, 9, 9, 1, 14)),
    ("CLOSE", 1, 4, sweep(8, 2, 9, 11, 3, 8) + tune(4, [11, 7], 4, 11)),
    ("BEEP", 1, 6, [(4, 15, 8)] * 6),
    ("GO", 1, 7, [(4, 7, 9)] * 24),
    ("GOAL", 1, 8, tune(4, [14, 11, 9, 7, 9, 7], 6, 12)),
    ("CRASH", 0, 9, sweep(8, 4, 31, 15, 1, 50)),
]


def f16(n):
    return max(0, min(65535, round(1789773 / (2 * 440.0 * 2 ** ((n + BASE - 69) / 12)) - 7)))


def f15(n):
    """For the rasp: 15 of the polynomial's steps a cycle. Only some periods give the whole of it, always the same"""
    want = 1789773 / (15 * 440.0 * 2 ** ((n + BASE - 69) / 12))
    return min((p for p in range(int(want) - 20, int(want) + 20) if p % 15 in (1, 2, 4, 8)), key=lambda p: abs(p - want)) - 7


def main():
    ids = [("Title", "TITLE"), ("Coast", "COAST"), ("Mesa", "MESA"), ("Night", "NIGHT"), ("Over", "OVER"), ("City", "CITY")]     # stages.py has them by number
    out = ["; Generated by tools/music.py. Do not edit.", ""] + [f"MUS_{c} = {i}" for i, (_, c) in enumerate(ids)]
    table = lambda name, vals: out.append(f"{name} .byte " + ",".join(vals))
    table("song_lo", [f"<song_{n}" for n, _ in ids])
    table("song_hi", [f">song_{n}" for n, _ in ids])
    for n, _ in ids:
        out += arrange(n, SONGS[n])
    # the bars called most have a byte each to call them by
    calls = Counter(m for l in out for m in re.findall(r"\$83,<(bar\d+),", l))
    short = [n for n, k in calls.most_common(94) if k > 1]
    out = [re.sub(r"\$83,<(bar\d+),>bar\d+", lambda m: f"${0xA1 + short.index(m[1]):02X}" if m[1] in short else m[0], l) for l in out]
    table = lambda name, vals: out.append(f"{name} .byte " + ",".join(vals))
    for part, c in (("lo", "<"), ("hi", ">")):
        out.append(f"bar_{part}")
        out += ["    .byte " + ",".join(c + n for n in short[i:i + 16]) for i in range(0, len(short), 16)]
    out += bars.lines
    for i, (wave, vib, env, bend) in enumerate(INSTR.values()):
        table(f"ins_env_{i}", [str(min(15, round(x * MUSIC_VOL))) for x in env] + ["$FF"])
        table(f"ins_arp_{i}", [str(x & 255) for x in bend] + ["$80"])
    n = range(len(INSTR))
    for t in ("env", "arp"):
        table(f"ins_{t}_lo", [f"<ins_{t}_{i}" for i in n])
        table(f"ins_{t}_hi", [f">ins_{t}_{i}" for i in n])
    table("ins_flag", [str((128 if w == "rasp" else 0) + (64 if x else 0)) for w, x, _, _ in INSTR.values()])
    for i, (_, mac) in enumerate(DRUMS):
        table(f"drum_{i}", [f"${c:02X},{f}" for c, f in ((c & 0xF0 | max(1, round((c & 15) * DRUM_VOL)), f) for c, f in mac)] + ["0"])
    table("drum_lo", [f"<drum_{i}" for i in range(len(DRUMS))])
    table("drum_hi", [f">drum_{i}" for i in range(len(DRUMS))])
    for nm, fr in (("f16", [f16(k) for k in range(80)]), ("f15", [f15(k) for k in range(48)])):
        for part, sh in (("lo", 0), ("hi", 8)):
            out.append(nm + part)
            out += ["    .byte " + ",".join(str(x >> sh & 255) for x in fr[i:i + 16]) for i in range(0, len(fr), 16)]
    for i, (nm, _, _, data) in enumerate(SFX):
        out.append(f"SFX_{nm} = {i + 1}")
        out.append(f"sfxd_{i + 1}")
        b = [v for c, f, vol in data for v in (c, f, round(vol * SFX_VOL))] + [255]
        out += ["    .byte " + ",".join(map(str, b[k:k + 24])) for k in range(0, len(b), 24)]
    m = range(1, len(SFX) + 1)
    table("sfx_chan", ["0"] + [str(s[1]) for s in SFX])
    table("sfx_pri", ["0"] + [str(s[2]) for s in SFX])
    table("sfx_dlo", ["0"] + [f"<sfxd_{i}" for i in m])
    table("sfx_dhi", ["0"] + [f">sfxd_{i}" for i in m])
    (ROOT / "src/gen/music.asm").write_text("\n".join(out) + "\n")
    size = sum(len(l.split(".byte")[1].split(",")) for l in out if ".byte" in l)
    print(f"music: {size} bytes with the effects")


if __name__ == "__main__":
    main()
