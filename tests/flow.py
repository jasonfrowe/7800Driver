#!/usr/bin/env python3
"""The other screens, headless, with pictures: tests/flow.py OUTDIR

Four runs at once: a game that's lost, with a crash, a high score and its name, dialled in, kept on a SaveKey and there again after
a restart; the same with a joystick; and through all six gates, cut short, into the second round;
and HARD, which starts there."""
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build import symbols  # noqa: E402

TITLE, COUNT, RACE, OVER, ENTRY = range(5)
s = symbols()
BTN = "P1 Button 1"
A = ord("A")


class Script:
    def __init__(self, f=200):
        self.f, self.out, self.want = f, [], []

    def do(self, wait, *cmds):
        self.f += wait
        self.out += [f"{self.f} {c}" for c in cmds]
        return self

    def tap(self, name=BTN):
        return self.do(20, f"press {name}").do(8, f"release {name}")

    def poke(self, wait, name, *v, at=0):
        return self.do(wait, f"poke {s[name] + at:x} " + " ".join(f"{x:02x}" for x in v))

    def expect(self, name, *v, wait=1, at=0):
        self.want.append((name, v))
        return self.do(wait, f"peek {s[name] + at:x} {len(v)}")

    def run(self, out, env=None):
        out.mkdir(parents=True, exist_ok=True)
        self.do(5, "exit")
        (out / "script.txt").write_text("\n".join(self.out) + "\n")
        r = subprocess.run([str(ROOT / "tests/run.sh"), str(out / "script.txt"), str(out), str(self.f // 60 + 5)], env={**os.environ, **(env or {})}, capture_output=True, text=True)
        got = [tuple(int(x, 16) for x in l.split()[2:]) for l in (out / "log.txt").read_text().splitlines()] if (out / "log.txt").exists() else r.stdout
        bad = [f"{n}: {g}, not {v}" for (n, v), g in zip(self.want, got) if g != v and not (callable(v[0]) and v[0](g[0]))]
        if len(got) != len(self.want):
            bad.append(f"{len(got)} answers of {len(self.want)}")
        return bad


def kept(v):                                    # 5000, and the few points of the last seconds
    return 0x88 <= v < 0xC0


def lost(out, joy, pad):
    q = Script()
    q.do(0, "snap").expect("state", TITLE).expect("haspad", pad).tap().expect("state", COUNT, wait=20)
    q.do(1, "snap").do(200).expect("state", RACE).do(1, f"press {BTN}").do(240, "snap")
    # into the scenery on the right, at speed: a crash, and back on the road after it
    q.poke(1, "crash", 190).do(30, "snap").do(110, "snap").do(80, "snap").expect("crash", 0)
    q.poke(1, "score", 0x88, 0x13).poke(1, "timer", 2).do(150).expect("state", OVER).do(1, "snap", f"release {BTN}")
    q.do(300).expect("state", ENTRY).do(20, "snap")
    q.do(30).expect("initials", A)
    if pad:                                     # the pot stays at 113 lines, and the middle moves
        lean = lambda n: q.poke(1, "wcentre", 113 + n, 113 + n)
        lean(8).do(90).expect("initials", A)    # not far enough to count
        lean(-8).do(90).expect("initials", A)
        lean(14).do(90).expect("initials", lambda v: A + 4 <= v <= A + 6)
        lean(8).do(90).expect("initials", lambda v: A + 4 <= v <= A + 6).do(1, "snap").tap()
        lean(-30).do(240).expect("initials", lambda v: A + 5 < v <= A + 25, at=1)     # back past A, to Z and on
        lean(0).do(30).tap()
    else:
        for n in (1, 2, 3):                     # a push, a letter
            q.do(10, "press P1 Right").do(6, "release P1 Right").do(10).expect("initials", A + n)
        q.do(10, "press P1 Left").do(6, "release P1 Left").do(10).expect("initials", A + 2).tap()
        q.do(30).tap()
    q.do(30).tap()
    q.do(60, "snap").expect("state", TITLE).expect("hs_l", kept).expect("hs_h", 0x13).do(300, "snap")
    env = dict(JOY1=joy, NVRAM=str(out / "key"))
    shutil.rmtree(out / "key", ignore_errors=True)  # or the last run's scores may be better
    bad = q.run(out, env)
    again = Script().expect("hs_l", kept).expect("hs_h", 0x13)
    return bad + ["after a restart: " + b for b in again.run(out / "again", env)]


def through(out):
    q = Script().tap("Select").do(5).expect("hard", 1).tap("Select").do(5).expect("hard", 0).expect("rev", 0).tap()
    q.do(230).expect("state", RACE).expect("stage", 0).expect("round", 0)
    q.tap("Select").do(5, "snap").expect("rev", 1).tap("Select").do(5).expect("rev", 0).expect("hard", 0).do(1, f"press {BTN}").do(200)
    for n in range(1, 8):                       # from 60 segments before each gate, on into the next stage
        q.poke(1, "px", 0, 0, 0).poke(1, "gate_at", 90, 1).poke(0, "pos", 0, 0, 30, 1).poke(0, "timer", 20).poke(0, "speed", 0, 40)
        for _ in range(32):                     # held in the middle, so that no bend throws it off
            q.do(20).poke(1, "px", 0, 0, 0).poke(0, "car_h", *[22] * 9)      # and nothing in the way
        q.expect("state", RACE).expect("stage", n % 6).expect("round", n // 6).expect("ph", 0).expect("timer", lambda t: 40 < t < 90).do(1, "snap")
    return q.run(out)


def hard(out):
    """HARD: the second round from the start, until it's turned off; and Palm Coast has seven cars, the next stage nine"""
    q = Script().tap("Select").do(20, "snap").expect("hard", 1).do(330, "snap").tap().do(230).expect("state", RACE).expect("stage", 0).expect("round", 1)
    q.expect("timer", lambda t: t > 77).expect("cars", 6).expect("cstep", 4).do(1, "snap", f"press {BTN}").do(200)
    q.poke(1, "gate_at", 90, 1).poke(0, "pos", 0, 0, 30, 1).poke(0, "timer", 20).poke(0, "speed", 0, 40)
    for _ in range(32):
        q.do(20).poke(1, "px", 0, 0, 0).poke(0, "car_h", *[22] * 9)
    q.expect("stage", 1).expect("round", 1).expect("cars", 8).do(1, f"release {BTN}")
    q.tap("Reset").do(60).expect("state", TITLE).expect("hard", 1).tap("Select").do(10).expect("hard", 0).do(60).tap().do(230).expect("state", RACE).expect("round", 0).expect("cars", 5)
    return q.run(out)


def main():
    out = Path(sys.argv[1]).resolve()
    jobs = [("paddle", lambda: lost(out / "paddle", "paddle", 1)), ("joystick", lambda: lost(out / "joystick", "proline_joystick", 0)), ("stages", lambda: through(out / "stages")),
            ("hard", lambda: hard(out / "hard"))]
    with ThreadPoolExecutor(4) as ex:
        res = list(ex.map(lambda j: j[1](), jobs))
    for (n, _), bad in zip(jobs, res):
        print(f"{n}: " + ("good" if not bad else "; ".join(bad)))
    sys.exit(any(res))


if __name__ == "__main__":
    main()
