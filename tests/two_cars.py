#!/usr/bin/env python3
"""The two-player cart's traffic, which both share: no car may come or go where either can see it, each must have some ahead, and none may drive
through anybody from behind. Two bots on all six roads: tests/two_cars.py OUTDIR [--apart] [--solo] (--apart: player 2 is slow)"""
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import two  # noqa: E402

END = "\n  if f >= last then"
LOG = """
  if st == 2 and r("me") == 0 and r("done") + r("done", 1) == 0 then
    said = said or io.open(os.getenv("BOT_OUT") .. ".cars", "w")
    said:write(f)
    for p = 0, 1 do said:write(" ", own(p, "pos", 1) + 256 * own(p, "pos", 2) + 65536 * own(p, "pos", 3), " ", s16(own(p, "px", 1), own(p, "px", 2)), " ", own(p, "speed", 1), " ", own(p, "crash")) end
    for i = 0, 7 do said:write(" ", r("ab_l", i) + 256 * r("ab_h", i), " ", s8(r("car_x", i))) end
    said:write("\\n")
  end"""
SIGHT, WIDE = 12 * 256, 34


def rel(a, b):
    return (a - b + 32768) % 65536 - 32768


def run(n):
    d = out / str(n)
    d.mkdir(parents=True, exist_ok=True)
    (d / "bot.lua").write_text((two.ROOT / "tests/two.lua").read_text().replace(END, LOG + END))
    two.race(d, n, 5600, lua=d / "bot.lua", solo="--solo" in sys.argv, slow2=30 if "--apart" in sys.argv else 99)
    rows = [list(map(int, x.split())) for x in (d / "log.txt.cars").read_text().splitlines()]
    pops, through, ahead, near, was, seen = [], [], [Counter(), Counter()], 0, None, 0
    for x in rows:
        who = [x[1:5], x[5:9]]
        cars = [(x[9 + 2 * i], x[10 + 2 * i]) for i in range(8)]
        near += abs(who[0][0] - who[1][0]) < SIGHT
        seen += sum(0 <= rel(c, who[p][0]) < SIGHT for c, _ in cars for p in (0, 1))
        for p in (0, 1):
            ahead[p][min(5, sum(0 <= rel(c, who[p][0]) < 24 * 256 for c, _ in cars))] += 1
        if was and any(not -8 <= rel(who[p][0], was[1][p][0]) < 110 * (x[0] - was[0]) for p in (0, 1)):
            continue                                                    # (read while the game changes one for the other)
        if was and x[0] - was[0] < 12:
            for i, ((c, cx), (o, ox)) in enumerate(zip(cars, was[2])):
                for p in (0, 1):
                    a, b = rel(o, was[1][p][0]), rel(c, who[p][0])
                    if abs(rel(c, o)) > 512 and (-100 < a < SIGHT or -100 < b < SIGHT):
                        pops.append((x[0], p + 1, i, a, b))
                    if a < 0 <= b and abs(rel(c, o)) < 512 and abs(cx - who[p][1]) < WIDE and who[p][3] == 0:
                        through.append((x[0], p + 1, i, "at", who[p][2]))
        was = (x[0], who, cars)
    few = [100 * sum(v for k, v in c.items() if k < 3) / len(rows) for c in ahead]
    ok = not pops and not through and max(few) < 10
    return ok, (f"stage {n + 1}: near each other {100 * near // len(rows)}% of the race; cars that came or went in sight {len(pops)} {pops[:3]}, through somebody from behind {len(through)} {through[:3]}; "
                f"in sight of each {seen / 2 / len(rows):.1f}, fewer than 3 ahead {few[0]:.0f}% and {few[1]:.0f}% of the time")


if __name__ == "__main__":
    out = Path(sys.argv[1]).resolve()
    with ThreadPoolExecutor(6) as ex:
        res = list(ex.map(run, range(6)))
    for ok, t in res:
        print("good" if ok else "BAD ", t)
    sys.exit(not all(r[0] for r in res))
