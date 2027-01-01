"""python tools/enemies/anim/sheet.py DIR Boss OUT.png : one row per clip from the frames run.py --sheet wrote."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

d, boss, out = sys.argv[1:4]
rows = {}
for f in sorted(Path(d).glob(f"{boss}_*@*.png")):
    rows.setdefault(f.name.split("@")[0], []).append(f)
w = 300
im = Image.new("RGB", (w * max(map(len, rows.values())), w * len(rows)), (40, 40, 44))
for r, (name, files) in enumerate(rows.items()):
    for c, f in enumerate(files):
        t = Image.open(f).convert("RGB")
        ImageDraw.Draw(t).text((6, 4), f"{name.split('_')[1]} {f.stem.split('_')[-1]}", fill=(255, 230, 0))
        im.paste(t, (c * w, r * w))
im.save(out)
print(out, im.size)
