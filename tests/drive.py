#!/usr/bin/env python3
"""A bot drives, headless: tests/drive.py [--stage N] [--frames N] [--snaps 600,900] [--out DIR]

By default it drives the five stages, each from its own start, at once, and says how long each took and how many pictures
were late (more than two frames)."""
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
NAMES = "state stage timer score late pics speed pos px crash pval haspad car_h car_x wcentre t_cl t_ch first offr car_to".split()


def drive(out, stage=0, frames=4600, snaps=(), start=150, joy="paddle", cfg=None, how="", hands=""):
    out = Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    for p in (out / "a7800").glob("*.png"):
        p.unlink()
    s = symbols()
    env = dict(os.environ, BOT_SYMS=" ".join(f"{n}={s[n]:x}" for n in NAMES), BOT_OUT=str(out / "log.txt"), BOT_FRAMES=str(frames),
               BOT_SNAPS=",".join(map(str, snaps)), BOT_STAGE=str(stage), BOT_START=str(start), BOT_HOW=how, BOT_HANDS=hands)
    subprocess.run([str(EMU / "mame64"), "a7800", "-cart", str(ROOT / "build/7800_Driver.a78"), "-joy1", joy, "-video", "none", "-sound", "none", "-nothrottle",
                    "-seconds_to_run", str(frames // 60 + 5), "-snapshot_directory", str(out), "-cfg_directory", str(cfg or out / "cfg"), "-nvram_directory", str(out / "nv"),
                    "-autoboot_script", str(ROOT / "tests/drive.lua"), "-skip_gameinfo", "-nomouse"], cwd=EMU, env=env, stdin=subprocess.DEVNULL, capture_output=True)
    return [dict(zip(w[1::2], map(int, w[2::2])), f=int(w[0])) for w in (x.split() for x in (out / "log.txt").read_text().splitlines())]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", type=int)
    ap.add_argument("--frames", type=int, default=4600)
    ap.add_argument("--snaps", default="")
    ap.add_argument("--hands", default="", choices=("human",), help="slow to see and slow to turn, as a person is")
    ap.add_argument("--how", default="", choices=("off", "ram", "flat"), help="drive badly: off the road, into the cars, or without ever lifting off the gas. That must cost crashes, bumps, or time off the road")
    ap.add_argument("--out", default=str(ROOT / "build/drive"))
    a = ap.parse_args()
    snaps = [int(x) for x in a.snaps.split(",") if x]
    stages = [a.stage - 1] if a.stage else range(5)
    with ThreadPoolExecutor(5) as ex:
        logs = list(ex.map(lambda n: drive(Path(a.out) / f"stage{n + 1}", n, a.frames, snaps, how=a.how, hands=a.hands), stages))
    bad = 0
    for n, log in zip(stages, logs):
        race = next((x for x in log if x["state"] == 2), None)
        end = next((x for x in log if x["state"] in (3, 4)), None)
        if not race or not end:
            print(f"stage {n + 1}: didn't finish: {log[-1] if log else 'nothing'}")
            bad += 1
            continue
        ok = end["over"] == 0 and (end["state"] == 3 if not a.how else end["crashes"] > 0 if a.how == "off" else end["bumps"] > 0 if a.how == "ram" else end["off"] > 0)
        bad += not ok
        print(f"stage {n + 1}: {'home' if end['state'] == 3 else 'OUT OF TIME at segment %d' % end['seg']} in {(end['f'] - race['f']) / 60:.1f} s with {end['timer']} s left, "
              f"score {end['score']}, {end['crashes']} crashes, {end['bumps']} bumps, off the road {end['off'] / 60:.1f} s, {end['lanes']} cars changed lanes, {end['late'] - race['late']} of {end['pics'] - race['pics']} pictures late, busiest line {end['dma']}")
    sys.exit(bad > 0)


if __name__ == "__main__":
    main()
