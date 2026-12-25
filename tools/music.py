#!/usr/bin/env python3
"""The soundtrack and the effects: writes src/gen/music.asm.

The songs are in tools/songs.py, which explains the notation, arranged for the player in src/sound.asm (both as in Mega Racer 7800):
the tune and the bass each on a joined pair of POKEY 1's channels, the arpeggio on POKEY 2's, and the kit on its third,
a drum taking the place of a hat. Bars that come again are stored once, and called.
"""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from songs import SONGS  # noqa: E402

NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
QUALITIES = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "sus4": (0, 5, 7)}
BASE = 24                                     # note 0 is C1

# Envelopes, volumes a frame: the last is held
INSTR = {
    "brass": [8, 11, 13, 12, 12, 11, 11, 10, 10, 9], "saw": [13, 12, 11, 11, 10, 10, 9, 9, 8, 8, 8, 7], "horn": [5, 8, 10, 11, 11, 10, 10, 9, 9, 8],
    "reed": [9, 11, 12, 11, 10, 10, 9, 9, 8], "flute": [6, 9, 11, 11, 10, 10, 9, 9, 8, 8], "stab": [14, 12, 10, 8, 7, 6, 5, 5, 4, 4, 3],
    "bell": [14, 12, 11, 10, 9, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 3, 3, 2], "epiano": [12, 11, 10, 9, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 3],
    "bass": [13, 12, 11, 10, 9, 9, 8, 8, 7, 7, 6, 6, 5], "arp": [7, 6, 5, 4, 4, 3, 3, 2, 2, 1, 0],
}
ALIAS = dict(vibes="bell", musicbox="bell")
DRUMS = [
    ("K", [(0xAF, 18), (0xAD, 30), (0xAB, 46), (0xA9, 66), (0xA7, 92), (0xA5, 120), (0xA3, 150), (0xA1, 180)]),
    ("S", [(0x8C, 5), (0x8B, 6), (0x8A, 7), (0x88, 8), (0x86, 8), (0x84, 9), (0x83, 9), (0x82, 10), (0x81, 10)]),
    ("s", [(0x86, 6), (0x84, 7), (0x82, 8), (0x81, 9)]),
    ("h", [(0x85, 0), (0x83, 0), (0x81, 0)]),
    ("o", [(0x86, 0), (0x85, 0), (0x84, 0), (0x83, 0), (0x82, 0), (0x81, 0)]),
    ("T", [(0xAC, 40), (0xAA, 46), (0xA8, 52), (0xA6, 58), (0xA4, 64), (0xA2, 70)]),
    ("M", [(0xAC, 56), (0xAA, 64), (0xA8, 72), (0xA6, 80), (0xA4, 88), (0xA2, 96)]),
    ("L", [(0xAC, 78), (0xAA, 88), (0xA8, 98), (0xA6, 110), (0xA4, 122), (0xA2, 134)]),
    ("C", [(0x8C, 1), (0x8B, 1), (0x8A, 2), (0x89, 2), (0x88, 2), (0x87, 3), (0x86, 3), (0x85, 3), (0x84, 3), (0x83, 3), (0x82, 3), (0x81, 3)]),
]
DR = {n: i for i, (n, _) in enumerate(DRUMS)}
DR["r"] = DR["h"]


class Bars:
    """Bars of [(note or None, sixteenths)], each kept once"""
    def __init__(self):
        self.names, self.lines = {}, []

    def call(self, seq):
        key = tuple(seq)
        if key not in self.names:
            self.names[key] = f"bar{len(self.names)}"
            self.lines.append(self.names[key])
            b = [v for n, d in seq for v in ((0x80 if n is None else n), d)] + [0x84]
            self.lines += ["    .byte " + ",".join(map(str, b[i:i + 24])) for i in range(0, len(b), 24)]
        return f"    .byte $83,<{self.names[key]},>{self.names[key]}"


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


def arrange(name, song):
    v = [[], [], [], []]
    ins = song["ins"]
    marks = []
    for k, sec in enumerate(song["sections"]):
        chords = [c.split() for c in sec["chords"].split("|")]
        n, up = len(chords), sec.get("up", 0)
        for q in range(4):
            v[q].append(f"song_{name}_{q}_{k}")
        lead = {**ins, **sec.get("ins", {})}["lead"]
        v[0].append(f"    .byte $81,{list(INSTR).index(ALIAS.get(lead, lead))}")
        for b in lead_bars(sec, n):
            v[0].append(bars.call(b))
        bass, arp, kits = sec["bass"], sec["arp"], sec["kit"]
        for i, cs in enumerate(chords):
            nxt = chord(chords[(i + 1) % n][0], up)[0]
            def bass_note(pc):
                return 33 + (pc - 33) % 12 - BASE      # A1 up
            hits, ahits = [], []
            for t in range(16):
                low, pcs = chord(cs[t * len(cs) // 16], up)
                root = bass_note(low)
                c = bass[i % len(bass)][t]
                if c not in "-.":
                    hits.append((t, {"R": root, "O": root + 12, "5": root + pcs[2] - pcs[0], "3": root + pcs[1] - pcs[0], "a": bass_note(nxt) - 1 if bass_note(nxt) > 9 else bass_note(nxt) + 2}[c]))
                c = arp[i % len(arp)][t]
                if c != ".":
                    m = int(c)
                    low4 = 57 + (pcs[0] - 57) % 12 - BASE
                    ahits.append((t, low4 + pcs[m % len(pcs)] - pcs[0] + 12 * (m // len(pcs))))
            v[1].append(bars.call(steps(hits)))
            v[2].append(bars.call(steps(ahits)))
            kit = sec["fill"] if i == n - 1 and "fill" in sec else kits
            drums = [(t, DR[kit[0][t] if kit[0][t] != "." else kit[1][t]]) for t in range(16) if kit[0][t] != "." or kit[1][t] != "."]
            v[3].append(bars.call(steps(drums)))
    lines = []
    speed = song["speed"] if isinstance(song["speed"], int) else math.floor(sum(song["speed"]) / 2)
    lines.append(f"song_{name} .byte {speed},15")
    lines.append("    .word " + ",".join(f"song_{name}_{q}_s" for q in range(4)))
    for q in range(4):
        lines.append(f"song_{name}_{q}_s")
        lines.append(f"    .byte $81,{list(INSTR).index({1: 'bass', 2: 'arp'}.get(q, 'saw'))}")
        lines += v[q]
        if name == "Over":
            lines.append("    .byte $86")
        else:
            at = f"song_{name}_{q}_{song['loop']}"
            lines.append(f"    .byte $82,<{at},>{at}")
    return lines


# ---------------------------------------------------------------- effects: (AUDC, AUDF, AUDV) a frame; channel; priority

def sweep(c, f0, f1, v0, v1, n):
    return [(c, round(f0 + (f1 - f0) * i / (n - 1)), round(v0 + (v1 - v0) * i / (n - 1))) for i in range(n)]


def tune(c, fs, each, v):
    return [(c, f, v) for f in fs for _ in range(each)]


SFX = [
    ("BUMP", 1, 5, [(12, 20, 13), (8, 12, 12), (8, 16, 9), (8, 20, 6), (8, 24, 3)]),
    ("PASS", 1, 3, sweep(8, 2, 9, 9, 1, 14)),
    ("CLOSE", 1, 4, sweep(8, 2, 9, 11, 3, 8) + tune(4, [11, 7], 4, 11)),
    ("BEEP", 1, 6, [(4, 15, 10)] * 6),
    ("GO", 1, 7, [(4, 7, 13)] * 24),
    ("GOAL", 1, 8, tune(4, [14, 11, 9, 7, 9, 7], 6, 12)),
    ("CRASH", 0, 9, sweep(8, 4, 31, 15, 1, 50)),
]


def f16(n):
    return max(0, min(65535, round(1789773 / (2 * 440.0 * 2 ** ((n + BASE - 69) / 12)) - 7)))


def main():
    ids = [("Title", "TITLE"), ("Coast", "COAST"), ("Mesa", "MESA"), ("Night", "NIGHT"), ("Over", "OVER")]     # stages.py has them by number
    out = ["; Generated by tools/music.py. Do not edit.", ""] + [f"MUS_{c} = {i}" for i, (_, c) in enumerate(ids)]
    table = lambda name, vals: out.append(f"{name} .byte " + ",".join(vals))
    table("song_lo", [f"<song_{n}" for n, _ in ids])
    table("song_hi", [f">song_{n}" for n, _ in ids])
    for n, _ in ids:
        out += arrange(n, SONGS[n])
    out += bars.lines
    for i, env in enumerate(INSTR.values()):
        table(f"ins_env_{i}", [str(v) for v in env] + ["$FF"])
    n = range(len(INSTR))
    table("ins_env_lo", [f"<ins_env_{i}" for i in n])
    table("ins_env_hi", [f">ins_env_{i}" for i in n])
    table("ins_arp_lo", ["0" for i in n])
    table("ins_arp_hi", ["0" for i in n])
    for i, (_, mac) in enumerate(DRUMS):
        table(f"drum_{i}", [f"${c:02X},{f}" for c, f in mac] + ["0"])
    table("drum_lo", [f"<drum_{i}" for i in range(len(DRUMS))])
    table("drum_hi", [f">drum_{i}" for i in range(len(DRUMS))])
    fr = [f16(k) for k in range(88)]
    out.append("f16lo")
    out += ["    .byte " + ",".join(str(v & 255) for v in fr[i:i + 16]) for i in range(0, 88, 16)]
    out.append("f16hi")
    out += ["    .byte " + ",".join(str(v >> 8) for v in fr[i:i + 16]) for i in range(0, 88, 16)]
    for i, (nm, _, _, data) in enumerate(SFX):
        out.append(f"SFX_{nm} = {i + 1}")
        out.append(f"sfxd_{i + 1}")
        b = [v for f in data for v in f] + [255]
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
