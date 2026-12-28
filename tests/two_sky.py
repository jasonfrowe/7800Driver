#!/usr/bin/env python3
"""The two-player cart: the skies' colours must change at the same lines in every frame, whichever buffer's showing. A race on each road, and
24 frames of it one after another: .venv/bin/python tests/two_sky.py OUTDIR [FIRST FRAME] (needs Pillow)"""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import two  # noqa: E402

FROM, N = int(sys.argv[2]) if len(sys.argv) > 2 else 1200, 24
SKIES = {"top": (26, 52), "bottom": (122, 148)}         # lines of the 243: from the two black ones between them to where the mountains may begin


def run(out, n):
    two.race(out / str(n), n, FROM + N + 5, range(FROM, FROM + N))
    ims = [Image.open(p).convert("RGB") for p in sorted((out / str(n) / "a7800").glob("*.png"))]
    said, ok = [], len(ims) == N
    k = ims[0].height / 243
    ok = ok and not any(any(im.getpixel((x, int((y + .5) * k)))) for im in ims for x in range(0, im.width, 8) for y in (122, 123))
    # the sky's colour mustn't come early, either, in the last line of the road
    sky = ims[0].getpixel((3, int(124.5 * k)))
    ok = ok and (sky == (0, 0, 0) or not any(im.getpixel((x, int(121.5 * k))) == sky for im in ims for x in range(im.width)))
    for name, (a, b) in SKIES.items():
        seen = set()
        for im in ims:
            for x in (3, im.width // 2, im.width - 4):
                c = [im.getpixel((x, int((y + .5) * k))) for y in range(a, b)]
                seen.add(tuple(a + i for i in range(1, len(c)) if c[i] != c[i - 1]))
        ok &= len(seen) == 1
        said.append(f"{name} {' or '.join(str(list(s)) for s in sorted(seen))}")
    if n == 3:                                          # the fog has no mountains to hide the ground's top: none of its colour in the line above, and no sky in its own
        im = ims[0]
        fog = im.getpixel((3, int((SKIES["bottom"][1] + 10.5) * k)))
        for y in (84, 180):
            line = lambda im, y: [im.getpixel((x, int((y + .5) * k))) for x in range(im.width)]
            # the tarmac's colour, which is the background's. (Not the verge's: far cars have that grey too)
            early = sum(line(im, y - 1).count((0x33, 0x33, 0x33)) > im.width // 16 for im in ims)
            late = sum(line(im, y).count(fog) > im.width // 8 for im in ims)
            ok = ok and not early and not late
            said.append(f"the ground's top is early in {early} and late in {late} of {len(ims)}")
    return ok, f"stage {n + 1}: colours change at lines: " + "; ".join(said)


if __name__ == "__main__":
    out = Path(sys.argv[1]).resolve()
    with ThreadPoolExecutor(6) as ex:
        res = list(ex.map(lambda n: run(out, n), range(6)))
    for ok, t in res:
        print("good" if ok else "BAD ", t)
    sys.exit(not all(r[0] for r in res))
