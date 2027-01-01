"""Colour the grayscale essence stone (Assets/UI/icons/materials/EssenceStone.png) into the seven Essence icons and write every
material icon at 512 px to Assets/UI/icons/materials/export/ (the files uploaded for BagSprites Mat<id>).

    python tools/make_essence_icons.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

SRC = Path(__file__).resolve().parents[1] / "Assets/UI/icons/materials"
OUT = SRC / "export"
STOPS = [48, 62, 110, 165, 215, 255]  # source gray -> ramp colour
INK = (20, 8, 28)  # the outline the die-item icons use
RAMPS = {
    "EssenceViolet": [INK, (66, 14, 128), (126, 34, 222), (170, 82, 255), (214, 158, 255), (255, 246, 255)],
    "EssenceAmber": [INK, (140, 48, 0), (232, 98, 0), (255, 146, 20), (255, 204, 92), (255, 252, 224)],
    "EssenceAzure": [INK, (8, 50, 138), (14, 112, 226), (44, 166, 255), (142, 220, 255), (240, 253, 255)],
    "EssenceJade": [INK, (2, 74, 42), (8, 146, 74), (36, 204, 104), (140, 246, 170), (238, 255, 242)],
    "EssenceCrimson": [INK, (98, 0, 20), (188, 8, 34), (236, 42, 56), (255, 132, 128), (255, 240, 236)],
    "EssencePearl": [INK, (92, 102, 132), (158, 170, 198), (204, 212, 232), (234, 240, 250), (255, 255, 255)],
}


def ramp(gray, colours):
    return np.stack([np.interp(gray, STOPS, [c[i] for c in colours]) for i in range(3)], -1)


RAINBOW = [(255, 70, 110), (255, 140, 40), (255, 214, 50), (70, 214, 110), (50, 180, 255), (110, 90, 255), (190, 70, 250)]


def prismatic(gray):
    """The colours run down the stone from tip to base; light and dark follow the same ramp as the other stones."""
    h, w = gray.shape
    y, x = np.mgrid[0:h, 0:w]
    t = np.clip((y / h * 0.8 + (1 - x / w) * 0.2 - 0.1) / 0.8, 0, 1)
    pure = np.stack([np.interp(t, np.linspace(0, 1, len(RAINBOW)), [c[i] for c in RAINBOW]) for i in range(3)], -1)
    mixes = [np.ones_like(pure) * INK, pure * 0.45, pure * 0.85, pure, pure * 0.5 + 127, pure * 0.06 + 240]
    out = np.ones_like(pure) * INK
    for i in range(len(STOPS) - 1):
        a, b = STOPS[i], STOPS[i + 1]
        f = ((gray - a) / (b - a))[..., None]
        out = np.where((gray >= a)[..., None], mixes[i] * (1 - f) + mixes[i + 1] * f, out)
    return out


def save(rgb, alpha, name):
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8), "RGBA")
    img.resize((512, 512), Image.LANCZOS).save(OUT / f"{name}.png", optimize=True)


def main():
    OUT.mkdir(exist_ok=True)
    stone = Image.open(SRC / "EssenceStone.png").convert("RGBA")
    x0, y0, x1, y1 = stone.getchannel("A").point(lambda v: 255 * (v > 128)).getbbox()  # square crop: the stone fills its cell
    half = max(x1 - x0, y1 - y0) // 2 + 16
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    stone = stone.crop((cx - half, cy - half, cx + half, cy + half))
    gray = np.asarray(stone.convert("L"), float)
    alpha = np.asarray(stone.getchannel("A"))
    for name, colours in RAMPS.items():
        save(ramp(gray, colours), alpha, name)
    save(prismatic(gray), alpha, "EssencePrismatic")
    for f in [*sorted(SRC.glob("Relic*.png")), SRC / "HexEmber.png", SRC / "ColonySeal.png"]:
        a = np.asarray(Image.open(f).convert("RGBA"))
        save(a[..., :3], a[..., 3], f.stem)


if __name__ == "__main__":
    main()
