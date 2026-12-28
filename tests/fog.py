#!/usr/bin/env python3
"""The one-player cart, in the fog: the ground must begin at the same line in every picture, with none of its colour in the line above.
There are no mountains to hide it. (two_sky.py looks at the other cart's.) .venv/bin/python tests/fog.py OUTDIR (needs Pillow)"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from drive import drive  # noqa: E402

FRAMES = [f + i for f in (1200, 2200, 3390) for i in range(20)]
ROAD = (0x33, 0x33, 0x33)

out = Path(sys.argv[1]).resolve()
drive(out, 3, FRAMES[-1] + 10, snaps=FRAMES, hands="human")
ims = [Image.open(p).convert("RGB") for p in sorted((out / "a7800").glob("*.png"))]
tops, early = set(), 0
for im in ims:
    k, fog = im.height / 243, im.getpixel((2, int(100.5 * im.height / 243)))
    line = lambda y: [im.getpixel((x, int((y + .5) * k))) for x in range(im.width)]
    y = next(y for y in range(140, 180) if line(y).count(fog) < im.width // 2)
    tops.add(y)
    early += line(y - 1).count(ROAD) > im.width // 16 or line(y)[0] == fog       # (it was changed in the middle of the line)
ok = len(ims) == len(FRAMES) and len(tops) == 1 and not early
print("good" if ok else "BAD ", f"the ground begins at line {sorted(tops)}, and in the middle of it in {early} of {len(ims)} pictures")
sys.exit(not ok)
