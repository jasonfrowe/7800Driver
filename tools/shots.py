#!/usr/bin/env python3
"""Puts a run's pictures side by side: tools/shots.py DIR OUT.png [COLUMNS]"""
import sys
from pathlib import Path
from PIL import Image
ps = sorted((Path(sys.argv[1]) / "a7800").glob("*.png"))
n = int(sys.argv[3]) if len(sys.argv) > 3 else 3
im = Image.new("RGB", (n * 484, -(-len(ps) // n) * 368), (60, 60, 60))
for i, p in enumerate(ps):
    im.paste(Image.open(p).convert("RGB").resize((480, 364), 0), (i % n * 484, i // n * 368))
im.save(sys.argv[2])
