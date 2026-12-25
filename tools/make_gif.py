#!/usr/bin/env python3
"""Films docs/driver.gif and takes the README's pictures, with the tests' bot driving: .venv/bin/python tools/make_gif.py (needs ffmpeg)"""
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from drive import drive  # noqa: E402
from PIL import Image  # noqa: E402

NAMES = "palm_coast red_mesa pine_pass foggy_moor night_drive neon_city".split()
FROM = [1250, 1100, 1240, 1020, 1500, 1200]           # the frame each stage's shot begins at
STILL = [24, 30, 12, 20, 20, 36]
N = 42
tmp = ROOT / "build/film"


def film(i):
    first = [290] if i == 0 else []
    drive(tmp / str(i), i, FROM[i] + 4 * N + 5, first + [FROM[i] + 4 * k for k in range(N)], start=300 if first else 150)
    ps = sorted((tmp / str(i) / "a7800").glob("*.png"))
    if first:
        still(ps.pop(0), "title")
    still(ps[STILL[i]], NAMES[i])
    return ps


def still(p, name):
    Image.open(p).convert("RGB").resize((640, 486), 0).quantize(64).save(ROOT / f"docs/{name}.png", optimize=True)


(ROOT / "docs").mkdir(exist_ok=True)
with ThreadPoolExecutor(6) as ex:
    ps = [p for s in ex.map(film, range(6)) for p in s]
(tmp / "all").mkdir(exist_ok=True)
for i, p in enumerate(ps):
    Image.open(p).convert("RGB").resize((480, 364), 0).save(tmp / f"all/{i:04}.png")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "15", "-i", str(tmp / "all/%04d.png"), "-frames:v", str(len(ps)),
                "-vf", "split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=none", str(ROOT / "docs/driver.gif")], check=True)
print(f"docs/driver.gif: {(ROOT / 'docs/driver.gif').stat().st_size // 1024} K, {len(ps)} pictures")
