#!/usr/bin/env python3
"""The wheel is worth as much to the left as to the right, wherever the paddle was when the game started. tests/balance.py OUTDIR

The pot is held at several places by the emulator's settings; then "straight on" is moved, as in drive.lua, by as much each way, at speeds from 12 to 48. (Left was once a tenth as strong over 32.)"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build import symbols  # noqa: E402

EMU = Path(os.environ.get("EMU", Path.home() / "Software/a7800"))
s = symbols()
LUA = """
local mem = manager:machine().devices[":maincpu"].spaces["program"]
local f, gas, from, c = 0, nil, 0, 0
for t, p in pairs(manager:machine():ioport().ports) do
  if t:find("joy1") then for n, x in pairs(p.fields) do if n == "P1 Button 1" then gas = x end end end
end
local A = {%s}
local r = function(n, o) return mem:read_u8(A[n] + (o or 0)) end
local px = function() local v = r("px", 1) + 256 * r("px", 2) if v > 32767 then v = v - 65536 end return v end
local out = "BAL"
emu.register_frame_done(function()
  f = f + 1
  gas:set_value(f >= PRESS and f < PRESS + 8 and 1 or 0)
  if f == PRESS + 60 then c = r("wcentre") out = out .. " " .. r("pval") .. " " .. c end
  if f > PRESS + 210 then
    for i = 0, 5 do mem:write_u8(A.car_h + i, 30) end
    mem:write_u8(A.pos + 2, 2)                      -- on the straight at the start
    local t = f - PRESS - 210
    local k = math.floor(t / 40)
    local turn, v = ({21, -21, 10, -10})[k %% 4 + 1], ({12, 24, 33, 40, 48})[math.floor(k / 4) + 1]
    if not v then print(out) manager:machine():exit() return end
    mem:write_u8(A.speed + 1, v)
    if t %% 40 < 8 then mem:write_u8(A.px + 1, 0) mem:write_u8(A.px + 2, 0) end
    if t %% 40 == 9 then from = px() end
    if t %% 40 == 29 then out = out .. " " .. (px() - from) end
    mem:write_u8(A.wcentre, r("pval") + turn)
  end
end)
"""


def run(out, press, way):
    d = out / f"{way}{press}"
    (d / "cfg").mkdir(parents=True, exist_ok=True)
    (d / "cfg/a7800.cfg").write_text('<?xml version="1.0"?>\n<mameconfig version="10"><system name="a7800"><input><port tag=":joy1:paddle:POTX" type="P1_PADDLE" mask="255" '
                                     f'defvalue="128" keydelta="1"><newseq type="{way}">NOT KEYCODE_A</newseq></port></input></system></mameconfig>')
    names = "px pval wcentre speed car_h pos".split()
    (d / "t.lua").write_text((LUA % ", ".join(f"{n} = {s[n]}" for n in names)).replace("PRESS", str(press)))
    r = subprocess.run([str(EMU / "mame64"), "a7800", "-cart", str(ROOT / "build/7800_Driver.a78"), "-joy1", "paddle", "-video", "none", "-sound", "none", "-nothrottle",
                        "-seconds_to_run", "30", "-cfg_directory", str(d / "cfg"), "-nvram_directory", str(d / "nv"), "-autoboot_script", str(d / "t.lua"),
                        "-skip_gameinfo", "-nomouse"], cwd=EMU, stdin=subprocess.DEVNULL, capture_output=True, text=True)
    got = next(([int(x) for x in w.split()[1:]] for w in r.stdout.splitlines() if w.startswith("BAL")), None)
    if not got or len(got) != 22:
        return False, f"no answer: {got}"
    centre, ways = got[1], [got[i:i + 4] for i in range(2, 22, 4)]
    ok = 49 <= centre <= 136 and all(abs(fr + fl) <= 3 and abs(hr + hl) <= 3 and fr > 10 and hr > 5 for fr, fl, hr, hl in ways)
    return ok, f"centre {centre}: full lock, at five speeds, " + ", ".join(f"{w[0]}/{w[1]}" for w in ways) + " pixels; half " + ", ".join(f"{w[2]}/{w[3]}" for w in ways)


out = Path(sys.argv[1]).resolve()
jobs = [(190, "increment"), (190, "decrement"), (230, "decrement"), (300, "decrement")]
with ThreadPoolExecutor(4) as ex:
    res = list(ex.map(lambda j: run(out, *j), jobs))
for (p, w), (ok, why) in zip(jobs, res):
    print("good" if ok else "BAD ", why)
sys.exit(not all(ok for ok, _ in res))
