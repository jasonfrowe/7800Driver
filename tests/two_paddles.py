#!/usr/bin/env python3
"""The two-player cart: each paddle turned slowly from the middle to an end by the emulator, while the other's still. What the game reads must follow
it evenly, all the way through the middle of the screen, where the one half ends and the other begins; and the other must not move. tests/two_paddles.py OUTDIR"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build import symbols  # noqa: E402

EMU = Path(os.environ.get("EMU", Path.home() / "Software/a7800"))
s = symbols("two")
LUA = """
local mem = manager:machine().devices[":maincpu"].spaces["program"]
local f, port = 0, nil
for t, p in pairs(manager:machine():ioport().ports) do if t:find("POT%s") then port = p end end
emu.register_frame_done(function()
  f = f + 1
  if f > 150 and f %% 2 == 0 then print("POT", f, port:read(), mem:read_u8(%d), mem:read_u8(%d)) end
  if f == 900 then manager:machine():exit() end
end)
"""


def run(out, pad, way):
    d = out / f"{pad}{way}"
    (d / "cfg").mkdir(parents=True, exist_ok=True)
    port = (f'<port tag=":joy1:paddle:POT{"XY"[pad]}" type="P{pad + 1}_PADDLE" mask="255" defvalue="128" keydelta="1" centerdelta="0" sensitivity="20">'
            f'<newseq type="{way}">NOT KEYCODE_A</newseq></port>')
    (d / "cfg/a7800.cfg").write_text(f'<?xml version="1.0"?>\n<mameconfig version="10"><system name="a7800"><input>{port}</input></system></mameconfig>')
    (d / "t.lua").write_text(LUA % ("XY"[pad], s["pval"] + 1 - pad, s["pval"] + pad))
    r = subprocess.run([str(EMU / "mame64"), "a7800", "-cart", str(ROOT / "build/7800_Driver_2P.a78"), "-joy1", "paddle", "-video", "none", "-sound", "none", "-nothrottle",
                        "-seconds_to_run", "17", "-cfg_directory", str(d / "cfg"), "-nvram_directory", str(d / "nv"), "-autoboot_script", str(d / "t.lua"),
                        "-skip_gameinfo", "-nomouse"], cwd=EMU, stdin=subprocess.DEVNULL, capture_output=True, text=True)
    got = [tuple(map(int, w.split()[1:])) for w in r.stdout.splitlines() if w.startswith("POT")]
    got = got[10:]
    v = [g[2] for g in got]
    step = [b - a for a, b in zip(v, v[1:])]
    sign = 1 if v[-1] > v[0] else -1
    back = max([-x * sign for x in step])
    still = {g[3] for g in got}
    ok = max(v) - min(v) > 25 and back <= 2 and max(abs(x) for x in step) <= 6 and max(still) - min(still) <= 2
    return ok, f"player {2 - pad}, paddle {"XY"[pad]}, {way}: the pot went {got[0][1]} to {got[-1][1]}, read {v[0]} to {v[-1]}; its biggest step {max(abs(x) for x in step)}, back by {back}; the other {min(still)} to {max(still)}", got


if __name__ == "__main__":
    out = Path(sys.argv[1]).resolve()
    with ThreadPoolExecutor(4) as ex:
        res = list(ex.map(lambda j: run(out, *j), [(p, w) for p in (0, 1) for w in ("increment", "decrement")]))
    for ok, t, _ in res:
        print("good" if ok else "BAD ", t)
    sys.exit(not all(r[0] for r in res))
