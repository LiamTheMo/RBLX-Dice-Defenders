"""python tools/enemies/w1/diff_angles.py <outdir> : per model and angle, % of pixels that differ by more than 24/255 between src and opt, plus a contact sheet."""
import sys, glob, os
import numpy as np
from PIL import Image
out = sys.argv[1]
ids = sorted({os.path.basename(p)[:4] for p in glob.glob(out + "/*_src_*.png")})
for i in ids:
    worst = []
    for fr in "ab":
        for k in range(8):
            a = np.asarray(Image.open(f"{out}/{i}_src_f{fr}_{k}.png").convert("RGB")).astype(int)
            b = np.asarray(Image.open(f"{out}/{i}_opt_f{fr}_{k}.png").convert("RGB")).astype(int)
            d = (np.abs(a - b).max(2) > 24)
            obj = (np.abs(a - a[0, 0]).max(2) > 24) | (np.abs(b - b[0, 0]).max(2) > 24)
            worst.append((round(100 * d.sum() / max(1, obj.sum()), 2), fr, k))
    print(i, "max % differing object pixels", max(worst), "mean", round(sum(w[0] for w in worst) / len(worst), 2))
    row = [Image.open(f"{out}/{i}_{t}_fb_{k}.png").resize((240, 240)) for t in ("src", "opt") for k in range(8)]
    sheet = Image.new("RGB", (240 * 8, 480))
    for n, im in enumerate(row):
        sheet.paste(im, ((n % 8) * 240, (n // 8) * 240))
    sheet.save(f"{out}/{i}_sheet.png")
