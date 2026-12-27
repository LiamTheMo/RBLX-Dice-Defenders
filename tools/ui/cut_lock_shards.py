"""Cuts Assets/UI/shows/LockBody.png into six jagged pieces: LockShards.png, 3 x 2 cells, each cell the body's own box (printed) with one piece
in its place. Run after make_show_sprites.py:  python tools/ui/cut_lock_shards.py"""
from pathlib import Path

from PIL import Image, ImageDraw

D = Path(__file__).resolve().parents[2] / "Assets" / "UI" / "shows"
body = Image.open(D / "LockBody.png").convert("RGBA")
box = body.getbbox()
part = body.crop(box)
w, h = part.size
# shared corner points (shares of the box), so the pieces fit without a gap
P = dict(a=(0, 0), b=(0.37, 0), c=(0.7, 0), d=(1, 0), e=(0, 0.58), f=(0.3, 0.46), g=(0.55, 0.6), h=(0.72, 0.4), i=(1, 0.52), j=(0, 1), k=(0.28, 1), l=(0.63, 1), m=(1, 1))
PIECES = ("abfe", "bchgf", "cdih", "efgkj", "gkl", "ghiml")
sheet = Image.new("RGBA", (w * 3, h * 2))
for n, names in enumerate(PIECES):
    mask = Image.new("L", (w * 4, h * 4))
    ImageDraw.Draw(mask).polygon([(P[c][0] * w * 4, P[c][1] * h * 4) for c in names], fill=255)
    cell = Image.new("RGBA", (w, h))
    cell.paste(part, (0, 0), mask.resize((w, h), Image.LANCZOS))
    sheet.paste(cell, (n % 3 * w, n // 3 * h))
sheet.save(D / "LockShards.png")
print("body box", box, "cell", (w, h))
