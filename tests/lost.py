#!/usr/bin/env python3
"""Interrupts that go missing, as they can on the AstroCart, or one too many: tests/lost.py OUTDIR [--two]

With --two, on the two-player cart. The emulator never loses one. So every 37 frames the count of them is made wrong, in four ways, and it must be right again
within 4 frames, with the paddle's reading; 8 with two players, whose pictures stay up for three."""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import drive as d  # noqa: E402
import two  # noqa: E402

TWO = "--two" in sys.argv
MOST = 8 if TWO else 4

UPSET = """
  hits, worst, run, said = hits or 0, worst or 0, run or 0, said or io.open(os.getenv("BOT_OUT") .. ".lost", "w")
  if f >= 500 and f % 37 == 0 then
    local k = math.floor(f / 37) % 4
    hits = hits + 1
    if k == 3 then mem:write_u8(A.ev_cnt, 9) end
    mem:write_u8(A.sky_i, ({0, 3, 254, LAST})[k + 1])
  end
  if f >= 500 then
    run = (r("sky_i") == 1 and math.abs(r("pval") - 113) <= 2) and 0 or run + 1
    worst = math.max(worst, run)
  end
  if f == last then said:write(hits, " ", worst, " ", r("state")) said:close() end
  if snaps[f] then"""

out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
lua = (d.ROOT / ("tests/two.lua" if TWO else "tests/drive.lua")).read_text()
assert lua.count("\n  if snaps[f] then") == 1
(out / "lost.lua").write_text(lua.replace("\n  if snaps[f] then", UPSET.replace("LAST", "5" if TWO else "6")))      # (S_ROWS)
d.NAMES += ["sky_i", "ev_cnt"]
two.NAMES += ["sky_i", "ev_cnt"]


def run(n):
    if TWO:
        two.race(out / str(n), n, 2600, lua=out / "lost.lua")
    else:
        d.drive(out / str(n), n, 2600, lua=out / "lost.lua")
    hits, worst, state = map(int, (out / str(n) / "log.txt.lost").read_text().split())
    print(f"{'good' if worst <= MOST and state == 2 else 'BAD '} stage {n + 1}: upset {hits} times, wrong for {worst} frames at most")
    return worst <= MOST and state == 2


with ThreadPoolExecutor(2) as ex:
    sys.exit(not all(list(ex.map(run, (0, 3)))))
