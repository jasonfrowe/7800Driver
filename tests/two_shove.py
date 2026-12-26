#!/usr/bin/env python3
"""The two-player cart: the cars side by side, and who shoves whom; into the back of the other; and a match. tests/two_shove.py OUTDIR

Both have the gas on all the way, on Palm Coast's first straight, without traffic, and turn their wheels as told."""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import two  # noqa: E402

two.NAMES += ["shove", "beside", "wins", "gate_at", "autop"]

# Player 1 starts on the left. Each wheel's turn (right is +), from when they're at speed
SHOVE = """
  if r("state") == 2 then
    t = (t or 0) + 1
    for i = 0, 11 do if i % 6 ~= 5 then mem:write_u8(A.car_h + i, 60) end end
    for p = 0, 1 do
      gas[p]:set_value(1)
      mem:write_u8(A.wcentre + p, (r("pval", p) + ((t > 100 and t < 160) and ({TURN})[p + 1] or 0)) % 256)
    end
    if BEHIND > 0 then                                                 -- player 1 drops back, pulls in behind player 2, and then has the gas on.
      -- (By driving: what's written to their places may come while the game changes one's for the other's)
      local x, gap = s16(own(0, "px", 1), own(0, "px", 2)), own(1, "pos", 1) + 256 * own(1, "pos", 2) - own(0, "pos", 1) - 256 * own(0, "pos", 2)
      if gap > 200 then there = true end
      gas[0]:set_value((t < 40 or t > 130) and 1 or 0)
      gas[1]:set_value((t < 80 or own(1, "speed", 1) < 14) and 1 or 0)
      mem:write_u8(A.wcentre, (r("pval") + ((there and x < 33) and 20 or 0)) % 256)
    end
    said = said or io.open(os.getenv("BOT_OUT") .. ".px", "w")
    said:write(t, " ", s16(own(0, "px", 1), own(0, "px", 2)), " ", s16(own(1, "px", 1), own(1, "px", 2)), " ", own(0, "hurt"), " ", own(1, "hurt"), " ", own(0, "speed", 1), " ", own(1, "speed", 1), " ", s8(r("shove")), " ", s8(r("shove", 1)), " ", own(0, "pos", 1) + 256 * own(0, "pos", 2), " ", own(1, "pos", 1) + 256 * own(1, "pos", 2), "\\n")
    if t == (BEHIND > 0 and 500 or 200) then said:close() manager:machine():exit() end
  end
  if snaps[f] then"""
# The race is a short one, and the button's pressed after it
MATCH = """
  if r("state") == 2 then mem:write_u8(A.gate_at, 30) mem:write_u8(A.gate_at + 1, 0) end
  if r("state") == 3 then gas[0]:set_value(f % 40 < 6 and 1 or 0) end
  said = said or io.open(os.getenv("BOT_OUT") .. ".wins", "w")
  local now = r("state") .. " " .. r("wins") .. " " .. r("wins", 1) .. " " .. r("stage")
  if now ~= before then said:write(f, " ", now, "\\n") said:flush() before = now end
  if snaps[f] then"""

out = Path(sys.argv[1]).resolve()
lua = (two.ROOT / "tests/two.lua").read_text()
assert lua.count("\n  if snaps[f] then") == 1
# (snaps are taken before the bots move: what's put in has to come last)
END = "\n  if f >= last then"
assert lua.count(END) == 1


def run(name, add, frames, **kw):
    d = out / name
    d.mkdir(parents=True, exist_ok=True)
    (d / "bot.lua").write_text(lua.replace(END, add.replace("\n  if snaps[f] then", "") + END))
    two.race(d, kw.pop("stage", 0), frames, lua=d / "bot.lua", **kw)
    return d


def shoves(name, turn, behind=0, **kw):
    d = run(name, SHOVE.replace("TURN", turn).replace("BEHIND", str(behind)), 2000, **kw)
    return [tuple(map(int, x.split())) for x in (d / "log.txt.px").read_text().splitlines()]


def nearest_of(a):
    """(A line may be read while the game changes one player's data for the other's, and be crossed. So the middle one of five)"""
    d = [x[2] - x[1] for x in a[100:]]
    return min(sorted(d[i:i + 5])[2] for i in range(len(d) - 4))


def straight(name, **kw):
    a = shoves(name, "0, 0", **kw)
    return all(not x[7] and not x[8] for x in a), f"nobody steers: {a[99][1:3]} to {a[-1][1:3]}, no shoves"


def one(name, turn, **kw):
    a = shoves(name, turn, **kw)
    b, e = a[99], a[-1]
    hits = sum(any(y[i] and not x[i] for i in (7, 8)) for x, y in zip(a, a[1:]))
    nearest = nearest_of(a)
    way = (e[2] - b[2]) if turn[0] != "0" else (b[1] - e[1])
    if kw.get("solo"):                                                    # (the computer goes back to its lane)
        far = sorted(x[2] for x in a[100:])
        way = far[-4] - b[2]
    ok = hits > 0 and way > (8 if kw.get("solo") else 20) and nearest > 12 and not any(x[3] or x[4] for x in a)
    return ok, f"{b[1:3]} to {e[1:3]}: {hits} shoves, the shoved one goes {way}; never nearer than {nearest}"


def both(name, **kw):
    a = shoves(name, "20, -20", **kw)
    b, e = a[99], a[-1]
    mid = abs((e[1] + e[2]) - (b[1] + b[2])) / 2
    nearest = nearest_of(a)
    return mid < 20 and nearest > 12, f"both steer in: {b[1:3]} to {e[1:3]}; never nearer than {nearest}"


def back(name, **kw):
    a = shoves(name, "0, 0", behind=1, **kw)
    ok = any(x[3] for x in a[60:]) and not any(x[4] for x in a[60:]) and not any(x[7] or x[8] for x in a)
    return ok, f"into the back: player 1 bumped {any(x[3] for x in a[60:])}, player 2 {any(x[4] for x in a[60:])}, no shoves {not any(x[7] or x[8] for x in a)}"


def match(name, **kw):
    d = run(name, MATCH, 3000, slow2=20, snaps=(int(x) for x in sys.argv[2:]))     # (and pictures of these frames)
    a = [tuple(map(int, x.split()))[1:] for x in (d / "log.txt.wins").read_text().splitlines()]
    won = [x for x in a if x[0] == 3]
    a = a[next(i for i, x in enumerate(a) if x[0] == 3):]
    ok = [x[1:3] for x in won[:3]] == [(1, 0), (2, 0), (1, 0)] and [x[3] for x in won[:3]] == [0, 1, 2]
    return ok, f"races won, and road, at each finish: {[x[1:] for x in won]}"


if __name__ == "__main__":
    jobs = [("nobody", straight, {}), ("right", lambda n: one(n, "20, 0"), {}), ("left", lambda n: one(n, "0, -20"), {}), ("both", both, {}), ("back", back, {}),
            ("computer", lambda n: one(n, "20, 0", solo=True), {}), ("match", match, {})]
    with ThreadPoolExecutor(7) as ex:
        res = list(ex.map(lambda j: j[1](j[0], **j[2]), jobs))
    for j, (ok, t) in zip(jobs, res):
        print("good" if ok else "BAD ", f"{j[0]}: {t}")
    sys.exit(not all(r[0] for r in res))
