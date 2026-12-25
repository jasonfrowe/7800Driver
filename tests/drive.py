#!/usr/bin/env python3
"""A bot drives, headless: tests/drive.py [--stage N] [--frames N] [--snaps 600,900] [--out DIR]

By default it drives the six stages, each from its own start, at once, and says how long each took and how many pictures
were late (more than two frames). With --tour N it's one drive from the first stage through N gates."""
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
NAMES = "state stage timer score late pics speed pos px crash hurt pval haspad car_h cars car_x wcentre t_cl t_ch first offr car_to ph gate_was bonus lut_lo info sections round car_vh far_k HIDE".split()


def drive(out, stage=0, frames=5500, snaps=(), start=150, joy="paddle", cfg=None, how="", hands="", lap=0, lua=ROOT / "tests/drive.lua"):
    out = Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    for p in (out / "a7800").glob("*.png"):
        p.unlink()
    s = symbols()
    env = dict(os.environ, BOT_SYMS=" ".join(f"{n}={s[n]:x}" for n in NAMES), BOT_OUT=str(out / "log.txt"), BOT_FRAMES=str(frames),
               BOT_SNAPS=",".join(map(str, snaps)), BOT_STAGE=str(stage), BOT_START=str(start), BOT_HOW=how, BOT_HANDS=hands, BOT_ROUND=str(lap), BOT_GEN=str(ROOT / "src/gen"))
    subprocess.run([str(EMU / "mame64"), "a7800", "-cart", str(ROOT / "build/7800_Driver.a78"), "-joy1", joy, "-video", "none", "-sound", "none", "-nothrottle",
                    "-seconds_to_run", str(frames // 60 + 5), "-snapshot_directory", str(out), "-cfg_directory", str(cfg or out / "cfg"), "-nvram_directory", str(out / "nv"),
                    "-autoboot_script", str(lua), "-skip_gameinfo", "-nomouse"], cwd=EMU, env=env, stdin=subprocess.DEVNULL, capture_output=True)
    return [dict(zip(w[1::2], map(int, w[2::2])), f=int(w[0])) for w in (x.split() for x in (out / "log.txt").read_text().splitlines())]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", type=int)
    ap.add_argument("--frames", type=int, default=5500)
    ap.add_argument("--snaps", default="")
    ap.add_argument("--hands", default="", choices=("human", "good"), help="human: slow to see and slow to turn, as a person is. good: a good player, who lifts off rather than hit a car")
    ap.add_argument("--how", default="", choices=("off", "ram", "flat", "clear"), help="clear: no traffic, for the best time there is. Or drive badly: off the road, into the cars, or without ever lifting off the gas. That must cost crashes, bumps, or time off the road")
    ap.add_argument("--out", default=str(ROOT / "build/drive"))
    ap.add_argument("--tour", type=int, default=0, metavar="N", help="non-stop, from the first stage through N gates")
    ap.add_argument("--round", type=int, default=1, help="2: each stage with the second round's traffic")
    a = ap.parse_args()
    snaps = [int(x) for x in a.snaps.split(",") if x]
    if a.tour:
        log = [x for x in drive(Path(a.out) / "tour", 0, 400 + 4000 * a.tour, snaps, how=a.how, hands=a.hands, lap=a.round - 1) if x["state"] in (2, 3)]
        log = log[:next((i + 1 for i, x in enumerate(log) if x["state"] == 3), len(log))]       # (the bot would play again)
        for x, y in zip(log, log[1:]):
            if y["state"] == 2 and y["stage"] == x["stage"]:         # the last frame, between gates
                break
            n = y["pics"] - x["pics"]
            print(f"stage {x['stage'] + 1}: " + (f"gate in {(y['f'] - x['f']) / 60:.1f} s with {y['bonus']} s left, {y['timer']} after it" if y["state"] == 2 else f"OUT OF TIME at segment {y['seg']}") +
                  f", {y['crashes'] - x['crashes']} crashes, {y['bumps'] - x['bumps']} bumps, off the road {(y['off'] - x['off']) / 60:.1f} s, {y['late'] - x['late']} of {n} pictures late")
        wrong = log[-1]["wrong"]
        print(f"score {log[-1]['score']}, {wrong} bytes of the new stages wrong")
        gates = sum(x["state"] == 2 for x in log) - 1
        sys.exit(wrong > 0 or any(x["over"] for x in log) or gates < a.tour - 1)
    stages = [a.stage - 1] if a.stage else range(6)
    with ThreadPoolExecutor(6) as ex:
        logs = list(ex.map(lambda n: drive(Path(a.out) / f"stage{n + 1}", n, a.frames, snaps, how=a.how, hands=a.hands, lap=a.round - 1), stages))
    bad = 0
    for n, log in zip(stages, logs):
        race = next((x for x in log if x["state"] == 2), None)
        end = next((x for x in log if x["state"] == 3 or race and x["state"] == 2 and x["stage"] != race["stage"]), None)
        if not race or not end:
            print(f"stage {n + 1}: didn't finish: {log[-1] if log else 'nothing'}")
            bad += 1
            continue
        ok = end["over"] == 0 and (end["state"] == 2 if a.how in ("", "clear") else end["crashes"] > 0 if a.how == "off" else end["bumps"] > 0 if a.how == "ram" else end["off"] > 0)
        got = log[-1]["stage"] != race["stage"]        # it has gone on into the next stage: is that all there?
        ok = ok and log[-1]["wrong"] == 0
        bad += not ok
        print(f"stage {n + 1}: {'home' if end['state'] == 2 else 'OUT OF TIME at segment %d' % end['seg']} in {(end['f'] - race['f']) / 60:.1f} s with {end['bonus'] if end['state'] == 2 else 0} s left, "
              f"score {end['score']}, {end['crashes']} crashes, {end['bumps']} bumps, off the road {end['off'] / 60:.1f} s, {end['lanes']} cars changed lanes, {end['late'] - race['late']} of {end['pics'] - race['pics']} pictures late, busiest line {end['dma']}" + (f", {log[-1]['wrong']} bytes of the next stage wrong" if got else ""))
    sys.exit(bad > 0)


if __name__ == "__main__":
    main()
