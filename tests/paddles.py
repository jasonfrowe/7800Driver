#!/usr/bin/env python3
"""Whichever paddle is turned steers, and either button is the gas: every pairing, headless. tests/paddles.py OUTDIR

A paddle is turned by an emulator setting under which "not a key" turns it, always, to its end."""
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
local f, gas = 0, nil
for t, p in pairs(manager:machine():ioport().ports) do
  if t:find("joy1") then for n, x in pairs(p.fields) do if n == "%s" then gas = x end end end
end
emu.register_frame_done(function()
  f = f + 1
  gas:set_value(f >= 230 and 1 or 0)
  if f == 480 then                                        -- just off: at full lock it soon leaves the road
    local r = function(a) return mem:read_u8(a) end
    print("PADS", r(%d), r(%d), r(%d), r(%d), r(%d))
    manager:machine():exit()
  end
end)
"""


def run(out, turn, button):
    d = out / f"{turn}{button}"
    (d / "cfg").mkdir(parents=True, exist_ok=True)
    port = ""
    if turn:
        port = (f'<port tag=":joy1:paddle:POT{"XY"[turn - 1]}" type="P{turn}_PADDLE" mask="255" defvalue="128" keydelta="1" reverse="yes">'
                '<newseq type="increment">NOT KEYCODE_A</newseq></port>')
    (d / "cfg/a7800.cfg").write_text(f'<?xml version="1.0"?>\n<mameconfig version="10"><system name="a7800"><input>{port}</input></system></mameconfig>')
    (d / "t.lua").write_text(LUA % (f"P{button} Button 1", s["state"], s["wheel"], s["steer"], s["speed"] + 1, s["haspad"]))
    r = subprocess.run([str(EMU / "mame64"), "a7800", "-cart", str(ROOT / "build/7800_Driver.a78"), "-joy1", "paddle", "-video", "none", "-sound", "none", "-nothrottle",
                        "-seconds_to_run", "15", "-cfg_directory", str(d / "cfg"), "-nvram_directory", str(d / "nv"), "-autoboot_script", str(d / "t.lua"),
                        "-skip_gameinfo", "-nomouse"], cwd=EMU, stdin=subprocess.DEVNULL, capture_output=True, text=True)
    got = next(([int(x) for x in w.split()[1:]] for w in r.stdout.splitlines() if w.startswith("PADS")), None)
    if not got:
        return False, "no answer"
    state, wheel, steer, speed, pad = got
    steer = steer - 256 if steer > 127 else steer
    # turned clockwise, it steers right; and the car moves
    ok = state == 2 and pad == 1 and speed > 3 and wheel == (turn or button) - 1 and (steer > 20 if turn else abs(steer) < 6)
    return ok, f"wheel {wheel + 1} steers {steer}, speed {speed}, state {state}"


out = Path(sys.argv[1]).resolve()
jobs = [(t, b) for t in (0, 1, 2) for b in (1, 2)]
with ThreadPoolExecutor(6) as ex:
    res = list(ex.map(lambda j: run(out, *j), jobs))
for (t, b), (ok, why) in zip(jobs, res):
    print(f"{'good' if ok else 'BAD '} turn {t or 'neither'}, button {b}: {why}")
sys.exit(not all(ok for ok, _ in res))
