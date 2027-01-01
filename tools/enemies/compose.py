"""Side-by-side sheet: reference crop | our shaded render | silhouette diff (green=both, red=ref only, blue=ours only).
usage: python compose.py <work_dir> <out_dir>"""
import sys, numpy as np
from PIL import Image, ImageDraw
work, out = sys.argv[1:3]
def bb(m):
    ys, xs = np.where(m); return m[ys.min():ys.max()+1, xs.min():xs.max()+1]
rows = []
for v in ["front", "side", "back", "tq"]:
    ref = Image.open(f"{work}/ref_{v}.png").convert("RGB"); sh = Image.open(f"{out}/shade_{v}.png").convert("RGB")
    H = 300; ref = ref.resize((int(ref.width * H / ref.height), H)); sh = sh.resize((int(sh.width * H / sh.height), H))
    if v != "tq":
        a = np.asarray(Image.open(f"{out}/mask_{v}.png").convert("L")) > 127; b = np.asarray(Image.open(f"{work}/mask_{v}.png")) > 127
        ca, cb = bb(a), bb(b); yi = (np.arange(cb.shape[0]) * ca.shape[0] / cb.shape[0]).astype(int); xi = (np.arange(cb.shape[1]) * ca.shape[1] / cb.shape[1]).astype(int)
        r = ca[np.ix_(yi, xi)]; img = np.zeros((*cb.shape, 3), np.uint8); img[r & cb] = (60, 200, 60); img[cb & ~r] = (220, 60, 60); img[r & ~cb] = (70, 90, 255)
        df = Image.fromarray(img).resize((int(cb.shape[1] * H / cb.shape[0]), H), Image.NEAREST)
    else: df = Image.new("RGB", (10, H))
    row = Image.new("RGB", (ref.width + sh.width + df.width + 20, H), (30, 30, 30)); row.paste(ref, (0, 0)); row.paste(sh, (ref.width + 10, 0)); row.paste(df, (ref.width + sh.width + 20, 0))
    ImageDraw.Draw(row).text((4, 4), v, fill=(255, 255, 0)); rows.append(row)
hp = f"{work}/../hero.png"
import os
if os.path.exists(hp) and os.path.exists(f"{out}/shade_hero.png"):
    a = Image.open(hp).convert("RGB"); b = Image.open(f"{out}/shade_hero.png").convert("RGB"); H = 400
    a = a.resize((int(a.width * H / a.height), H)); b = b.resize((int(b.width * H / b.height), H))
    r = Image.new("RGB", (a.width + b.width + 10, H), (30, 30, 30)); r.paste(a, (0, 0)); r.paste(b, (a.width + 10, 0)); rows.append(r)
W = max(r.width for r in rows); sheet = Image.new("RGB", (W, sum(r.height for r in rows) + 10), (30, 30, 30)); y = 0
for r in rows: sheet.paste(r, (0, y)); y += r.height + 3
sheet.save(f"{out}/compare.png"); print(sheet.size)
