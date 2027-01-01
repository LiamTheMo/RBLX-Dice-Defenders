"""The dice props' palette taken by the black water: the drowned bosses (RB14, RB15) use the props of S08 and S09 with this texture instead.
  python tools/dice_props/drowned.py  ->  Assets/Models/Dice/_props/palette_drowned.png (upload it, id in Effects/Boss/DrownedLook.luau)"""
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SILVER, SLATE, VIOLET, JADE, ASH = ("#3E3F4A", "#8E8F9C", "#D2D3DC"), ("#15131B", "#3A3645", "#7C768C"), ("#1C1531", "#4A3C7C", "#9A8AD0"), ("#0C5A40", "#2FE39A", "#D9FFEF"), ("#6E7280", "#C9CCD6", "#FFFFFF")
TURN = {"gold": SILVER, "crimson": ("#1C0A12", "#5A2036", "#96566A"), "rust": ("#050708", "#12181A", "#39494A"), "sun": JADE, "brass": JADE, "copper": SLATE, "terra": SLATE, "brick": SLATE, "clay": SLATE, "sand": ASH, "lapis": VIOLET, "cedar": SLATE, "wood": SLATE, "bark": SLATE,
        "rose": ("#3A1424", "#8E3557", "#D97C9C"), "pink": ("#3A1424", "#8E3557", "#D97C9C"), "hot": ("#3A1424", "#8E3557", "#D97C9C"), "teal": JADE, "white": ASH, "amber": JADE, "fire": JADE, "cream": ASH}

src = (ROOT / "tools/dice_props/kit.py").read_text(encoding="utf8")
RAMPS = eval(re.search(r"^RAMPS = (\[.*?^\])", src, re.S | re.M).group(1))
im = Image.open(ROOT / "Assets/Models/Dice/_props/palette.png").convert("RGB")
hx = lambda h: [int(h[i:i + 2], 16) for i in (1, 3, 5)]
for n, (name, *_) in enumerate(RAMPS):
    if name not in TURN:
        continue
    a, b, c = map(hx, TURN[name])
    for x in range(256):
        t = min(1, max(0, (x / 255 - 0.06) / 0.88))
        p, q, k = (a, b, t * 2) if t < 0.5 else (b, c, t * 2 - 1)
        x0, y0 = n // 32 * 256 + x, n % 32 * 32
        im.paste(tuple(round(p[i] + (q[i] - p[i]) * k) for i in range(3)), (x0, y0, x0 + 1, y0 + 32))
im.save(ROOT / "Assets/Models/Dice/_props/palette_drowned.png")
print(im.size, sorted(set(TURN) - {r[0] for r in RAMPS}))
