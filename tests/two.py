#!/usr/bin/env python3
"""The two-player cart (tools/build.py --two): two bots race, headless, on every stage at once.
tests/two.py [--stage N] [--frames N] [--snaps F,F] [--solo [--hard]] [--slow2 V] [--out DIR]"""
import argparse
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build import symbols  # noqa: E402

EMU = Path(os.environ.get("EMU", Path.home() / "Software/a7800"))
NAMES = "state stage first won late pics me steer own_sv own2 own2_sv pos px speed crash hurt pval wcentre ab_h ab_l car_x car_vh t_cl t_ch done race_t t_it gate_at hard".split()


def race(out, stage, frames, snaps=(), solo=False, slow2=99, lua=ROOT / "tests/two.lua"):
    out = Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    for p in (out / "a7800").glob("*.png"):
        p.unlink()
    s = symbols("two")
    env = dict(os.environ, BOT_SYMS=" ".join(f"{n}={s[n]:x}" for n in NAMES), BOT_OUT=str(out / "log.txt"), BOT_FRAMES=str(frames),
               BOT_SNAPS=",".join(map(str, snaps)), BOT_STAGE=str(stage), BOT_SOLO=str(int(solo)), BOT_SLOW2=str(slow2))
    subprocess.run([str(EMU / "mame64"), "a7800", "-cart", str(ROOT / "build/7800_Driver_2P.a78"), "-joy1", "paddle", "-video", "none", "-sound", "none", "-nothrottle",
                    "-seconds_to_run", str(frames // 60 + 5), "-snapshot_directory", str(out), "-cfg_directory", str(out / "cfg"), "-nvram_directory", str(out / "nv"),
                    "-autoboot_script", str(lua), "-skip_gameinfo", "-nomouse"], cwd=EMU, env=env, stdin=subprocess.DEVNULL, capture_output=True)
    return [dict(zip(w[1::2], map(int, w[2::2])), f=int(w[0])) for w in (x.split() for x in (out / "log.txt").read_text().splitlines())]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", type=int)
    ap.add_argument("--frames", type=int, default=5600)
    ap.add_argument("--snaps", default="")
    ap.add_argument("--solo", action="store_true", help="nobody at the second wheel: the computer drives")
    ap.add_argument("--hard", action="store_true", help="and on HARD")
    ap.add_argument("--slow2", type=int, default=99, help="player 2 goes no faster than this (48 is the most)")
    ap.add_argument("--slow1", type=int, default=99, help="and player 1")
    ap.add_argument("--out", default=str(ROOT / "build/two"))
    a = ap.parse_args()
    os.environ["BOT_SLOW1"] = str(a.slow1)
    if a.solo:                                                             # (or it's player against player: 2)
        os.environ["BOT_HARD"] = str(int(a.hard))
    stages = [a.stage - 1] if a.stage else range(6)
    snaps = [int(x) for x in a.snaps.split(",") if x]
    with ThreadPoolExecutor(6) as ex:
        logs = list(ex.map(lambda n: race(Path(a.out) / f"stage{n + 1}", n, a.frames, snaps, a.solo, a.slow2), stages))
    bad = 0
    for n, log in zip(stages, logs):
        go = next((x for x in log if x["state"] == 2), None)
        end = next((x for x in log if go and x["f"] > go["f"] and (x["home1"] or x["home2"] or x["state"] == 3)), None)          # the first one home
        if not go or not end or go["stage"] != n:
            print(f"stage {n + 1}: no result: {log[-1] if log else 'nothing'}")
            bad += 1
            continue
        k, t = end["pics"] - go["pics"], end["f"] - go["f"]
        # (the log may be read while the game changes one player's data for the other's: the two could be crossed in a line. So the winner
        # is checked at the end, when both have stopped, unless it was close: the other may have rolled further)
        a1, a2 = log[-1]["seg1"], log[-1]["seg2"]
        right = log[-1]["f"] - end["f"] < 300 or abs(a1 - a2) < 15 or (a1 > a2) == (end["won"] == 1)
        both = next((x for x in log if x["f"] > go["f"] and x["home1"] and x["home2"]), None)
        # the game's clock, and the frames that went by
        true = all(abs((x["f"] - go["f"]) / 60 - x["time"] / 30) < .15 for x in (end, both) if x)
        bad += end["over"] > 0 or not right or not true or not both or end["gate"] != 6                  # (what stands where the race ends)
        front, back = max(end["seg1"], end["seg2"]), min(end["seg1"], end["seg2"])
        print(f"stage {n + 1}: player {end['won']} home in {t / 60:.1f} s, the other in {'%.1f' % (both['time'] / 30) if both else 'NO TIME'}{'' if true else ', AND THE CLOCK IS WRONG'}{'' if end['gate'] == 6 else ', AND THERE IS NO GATE'}, {front - back} segments ahead{'' if right else ', BUT THE OTHER WAS IN FRONT'}; bumps {end['bumps1']} {end['bumps2']}, crashes {end['crashes1']} {end['crashes2']}; "
              f"{t / k:.2f} frames a picture, {60 * k / t:.1f} a second, {end['late'] - go['late']} of {k} late; busiest line {end['dma']}, {end['over']} too long")
    sys.exit(bad > 0)


if __name__ == "__main__":
    main()
