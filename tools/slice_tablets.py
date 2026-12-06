"""Cut the 6 rarity tablets out of Assets/UI/new/real items/tablets (renamed from shards).png into
Assets/UI/new/real items/tablets/Tablet_<Rarity>.png: black background removed (flood fill from the cell edge, so the
black pip on the Common tablet stays), edge softened. Order is the sheet's: 3 x 2, Common..Secret. Needs Pillow + numpy + scipy."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "Assets" / "UI" / "new" / "real items"
RARITIES = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Secret"]

sheet = np.array(Image.open(SRC / "tablets (renamed from shards).png").convert("RGB"))
H, W, _ = sheet.shape
for i, name in enumerate(RARITIES):
    r, c = divmod(i, 3)
    cell = sheet[r * H // 2:(r + 1) * H // 2, c * W // 3:(c + 1) * W // 3]
    dark = cell.max(axis=2) < 24
    lab, _ = ndimage.label(dark)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    fg = ndimage.binary_erosion(~bg, iterations=1)  # shave the dark fringe
    alpha = Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0))
    out = Image.fromarray(cell).convert("RGBA")
    out.putalpha(alpha)
    out = out.crop(out.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    pad = 8
    canvas = Image.new("RGBA", (out.width + 2 * pad, out.height + 2 * pad))
    canvas.paste(out, (pad, pad))
    (SRC / "tablets").mkdir(exist_ok=True)
    canvas.save(SRC / "tablets" / f"Tablet_{name}.png")
    print(name, canvas.size)
