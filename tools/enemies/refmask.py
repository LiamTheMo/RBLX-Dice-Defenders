"""Cut views out of a ChatGPT turnaround sheet and make binary silhouette masks.
usage: python -I refmask.py <sheet.png> <outdir> ; crops are SHEET-specific (edit VIEWS)."""
import sys, numpy as np
from PIL import Image
VIEWS = {  # name: (x0,y0,x1,y1) in sheet pixels, for RiftCrawler reference_sheet.png
    "front": (14, 358, 284, 575), "side": (296, 358, 582, 575),
    "back": (592, 358, 850, 575), "tq": (856, 358, 1135, 575)}
def mask(img, thr=60):
    a = np.asarray(img.convert("RGB")).astype(float)
    bg = np.array([123.0, 123.0, 123.0])  # flat grey sheet background
    m = np.abs(a - bg).sum(2) > thr
    from scipy.ndimage import binary_fill_holes, binary_closing
    return binary_fill_holes(binary_closing(m, iterations=2))
def bbox(m):
    ys, xs = np.where(m); return xs.min(), ys.min(), xs.max(), ys.max()
if __name__ == "__main__":
    sheet, out = sys.argv[1:3]
    im = Image.open(sheet)
    import os; os.makedirs(out, exist_ok=True)
    for k, b in VIEWS.items():
        c = im.crop(b); m = mask(c)
        x0, y0, x1, y1 = bbox(m)
        print(k, "crop", b, "bbox", (x0, y0, x1, y1), "w,h", x1 - x0 + 1, y1 - y0 + 1)
        c.save(f"{out}/ref_{k}.png"); Image.fromarray((m * 255).astype("uint8")).save(f"{out}/mask_{k}.png")
