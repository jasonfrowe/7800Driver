#!/usr/bin/env python3
"""The two-player cart: the cars side by side, and who shoves whom; into the back of the other; a match; and how long the second one
has to get home. tests/two_shove.py OUTDIR

Both have the gas on all the way, on Palm Coast's first straight, without traffic, and turn their wheels as told."""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import two  # noqa: E402

two.NAMES += ["shove", "beside", "wins", "autop", "champ"]

# Player 1 starts on the left. Each wheel's turn (right is +), from when they're at speed
SHOVE = """
  if r("state") == 2 then
    t = (t or 0) + 1
    for i = 0, 7 do mem:write_u8(A.ab_h + i, (own(0, "pos", 2) + 60) % 256) end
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
    bot = lua
    if "hard" in kw:
        kw["edit"] = [('os.getenv("BOT_HARD")', f'"{kw.pop("hard")}"')]
    for a, b in kw.pop("edit", ()):
        assert a in bot
        bot = bot.replace(a, b)
    (d / "bot.lua").write_text(bot.replace(END, add.replace("\n  if snaps[f] then", "") + END))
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
    hit = [sum(x[i] > 0 for x in a[60:]) > 3 for i in (3, 4)]             # (a bump lasts 48 frames. A line or two may be crossed)
    shoved = any(x[7] or x[8] for x in a)
    return hit == [True, False] and not shoved, f"into the back: player 1 bumped {hit[0]}, player 2 {hit[1]}, no shoves {not shoved}"


def after(name, add, frames, ok, **kw):
    """After the first is home: each change of the state, the races won, the road and who's home"""
    d = run(name, MATCH.replace('if r("state") == 3 then gas[0]:set_value(f % 40 < 6 and 1 or 0) end', add).replace('r("stage")\n', 'r("stage") .. " " .. r("done") .. " " .. r("done", 1)\n'), frames, **kw)
    a = [tuple(map(int, x.split())) for x in (d / "log.txt.wins").read_text().splitlines()]
    a = a[next(i for i, x in enumerate(a) if x[1] == 2):]
    return ok(a), f"frame, state, races, road, home: {a[1:4]}"


def patience(name):
    return after(name, "", 3300, lambda a: a[1][1:] == (2, 1, 0, 0, 1, 0) and a[2][1:] == (3, 1, 0, 0, 1, 0) and 1780 < a[2][0] - a[1][0] < 1810, slow2=1)


PARK = """if r("done", 1) == 1 and own(1, "speed", 1) == 0 and own(1, "speed") == 0 then
    at = at or io.open(os.getenv("BOT_OUT") .. ".at", "w")
    n = (n or 0) + 1
    if n <= 200 then at:write(own(1, "px") + 256 * own(1, "px", 1), "\\n") at:flush() end
  end"""


def parked(name, **kw):
    """The computer comes second, and then its car must stand still. (It was drawn to the middle of the road, and the picture trembled).
    The gate comes to it late: on HARD it paces itself by where the gate is"""
    d = run(name, MATCH.replace('if r("state") == 3 then gas[0]:set_value(f % 40 < 6 and 1 or 0) end', PARK).replace('A.gate_at, 30', 'A.gate_at, 90').replace('if r("state") == 2 then', 'if r("state") == 2 and own(1, "pos", 2) > 74 then'), 1600, solo=True, **kw)
    a = (d / "log.txt.at").read_text().split()
    same = max(map(a.count, set(a)))
    return len(a) == 200 and same > 160, f"the computer's car, home second, is in one place in {same} of {len(a)} frames"      # (the rest are crossed)


MODES = """
  if not pause then for _, port in pairs(manager:machine():ioport().ports) do for n, field in pairs(port.fields) do if n == "Pause" then pause = field end end end end
  pause:set_value((f >= 100 and f % 100 < 6) and 1 or 0)
  said = said or io.open(os.getenv("BOT_OUT") .. ".mode", "w")
  if f % 100 == 50 then said:write(r("state"), " ", r("hard"), "\\n") said:flush() end"""


def modes(name):
    """PAUSE on the title: player against player, the computer on NORMAL, on HARD, and round again. In a race it does nothing"""
    d = run(name, MODES, 1300, solo=True, edit=[("f >= 150", "f >= 710"), ("mem:write_u8(A.hard", "tostring(A.hard"), ], snaps=(90, 190, 290, 390))
    a = [tuple(map(int, x.split())) for x in (d / "log.txt.mode").read_text().splitlines()]
    a = a[1:]                                                             # (the power's just on)
    return [x[1] for x in a[:6]] == [2, 0, 1, 2, 0, 1] and all(x[0] == 0 for x in a[:6]) and a[-1][0] == 2 and {x[1] for x in a[6:]} == {2}, f"PAUSE, state and mode: {a}"


WHO = """
  if r("state") == 2 then
    t = (t or 0) + 1
    if t <= 60 then
      said = said or io.open(os.getenv("BOT_OUT") .. ".who", "w")
      said:write(own(0, "autop"), " ", own(1, "autop"), "\\n") said:flush()
    end
  end"""


def who(name, want, **kw):
    """Whose cars the computer drives"""
    d = run(name, WHO, 700, **kw)
    a = (d / "log.txt.who").read_text().splitlines()
    most = max(set(a), key=a.count)                                       # (some are crossed)
    return most in want, f"driven by the computer, 1 and 2: {most}"


AGAIN = """
  if r("state") == 3 then t = t or 0 end
  if t then
    t = t + 1
    local on = t < 400 or t > 430 and t < 700 or t > 730 and t < 760
    gas[0]:set_value(on and 1 or 0) gas[1]:set_value(0)
    if t == 390 or t == 420 or t == 690 or t == 720 or t == 760 then
      said = said or io.open(os.getenv("BOT_OUT") .. ".again", "w")
      said:write(r("state"), " ") said:flush()
    end
  end"""


def again(name):
    """After a race: a button that's still down does nothing, a press goes to the title and no further, and another starts the race"""
    d = run(name, MATCH.split("\n  if r(\"state\") == 3")[0] + AGAIN, 1700)
    a = (d / "log.txt.again").read_text().split()
    return a == ["3", "3", "0", "0", "1"], f"held from the race, let go, held again, let go, pressed: states {' '.join(a)}"


CHAMP = """
  local st = r("state")
  if st == 1 then mem:write_u8(A.wins, 3) mem:write_u8(A.wins + 1, 3) end
  if st == 2 then
    mem:write_u8(A.gate_at, 30) mem:write_u8(A.gate_at + 1, 0)
    if own(1 - WINNER, "pos", 2) > 20 and own(WINNER, "pos", 2) < 31 then gas[1 - WINNER]:set_value(0) end
    raced = true
  end
  if raced and st ~= 2 then
    gas[0]:set_value(0) gas[1]:set_value(0)
    t = (t or 0) + 1
    if r("champ") > 0 then c = (c or 0) + 1 end
    if c and (c == 100 or c >= 310 and c < 316) then gas[0]:set_value(1) end      -- (the first is too soon)
    if c and (c == 200) then manager:machine().screens[":screen"]:snapshot() end
    said = said or io.open(os.getenv("BOT_OUT") .. ".champ", "w")
    local now = st .. " " .. r("champ") .. " " .. r("wins") .. " " .. r("wins", 1) .. " " .. r("stage")
    if now ~= before then said:write(t, " ", now, "\\n") said:flush() before = now end
  end"""


def champ(name, winner, **kw):
    """3-3, and then one wins the match: a screen says so by itself after 8 seconds, and a press goes on to the next road and a new match"""
    d = run(name, CHAMP.replace("WINNER", str(winner)), 2600, **kw)
    a = [tuple(map(int, x.split())) for x in (d / "log.txt.champ").read_text().splitlines()]
    w = (4, 3) if winner == 0 else (3, 4)
    shown = [x for x in a if x[2]]
    end = a[-1]
    ok = bool(shown) and all(x[1:] == (0, winner + 1, *w, 0) for x in shown[-1:]) and end[1:] == (0, 0, 0, 0, 1) and 290 < end[0] - shown[0][0] < 350
    return ok, f"frame, state, champion, races, road: {a}"


def match(name, **kw):
    d = run(name, MATCH, 6800, slow2=20, snaps=(int(x) for x in sys.argv[2:]))     # (and pictures of these frames)
    a = [tuple(map(int, x.split()))[1:] for x in (d / "log.txt.wins").read_text().splitlines()]
    won = [x for x in a if x[0] == 3]
    a = a[next(i for i, x in enumerate(a) if x[0] == 3):]
    ok = [x[1:3] for x in won[:5]] == [(1, 0), (2, 0), (3, 0), (4, 0), (1, 0)] and [x[3] for x in won[:5]] == [0, 1, 2, 3, 4]
    return ok, f"races won, and road, at each finish: {[x[1:] for x in won]}"


if __name__ == "__main__":
    jobs = [("nobody", straight, {}), ("right", lambda n: one(n, "20, 0"), {}), ("left", lambda n: one(n, "0, -20"), {}), ("both", both, {}), ("back", back, {}),
            ("computer", lambda n: one(n, "20, 0", solo=True), {}), ("match", match, {}), ("patience", patience, {}), ("parked", parked, {}), ("parked hard", parked, {"hard": 1}), ("modes", modes, {}),
            ("alone", lambda n: who(n, ("0 0",), solo=True, hard=2), {}), ("two against the computer", lambda n: who(n, ("0 1", "1 0"), hard=0), {}), ("again", again, {}),
            ("champion 1", lambda n: champ(n, 0), {}), ("champion 2", lambda n: champ(n, 1), {}), ("champion computer", lambda n: champ(n, 1, solo=True, hard=1), {})]
    with ThreadPoolExecutor(7) as ex:
        res = list(ex.map(lambda j: j[1](j[0], **j[2]), jobs))
    for j, (ok, t) in zip(jobs, res):
        print("good" if ok else "BAD ", f"{j[0]}: {t}")
    sys.exit(not all(r[0] for r in res))
