"""White effect sprites of the World 3 bosses -> Assets/UI/vfx/bosses/FxTex_{SquareSpiral,HexSpiral,SilkBand}.png (512 px, tinted in game)."""
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[3] / "Assets/UI/vfx/bosses"
S, K = 512, 4


def save(mask, name, glow=9):
    mask = mask.resize((S, S), Image.LANCZOS)
    soft = mask.filter(ImageFilter.GaussianBlur(glow)).point(lambda a: int(a * 0.45))
    im = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    im.putalpha(ImageChops.lighter(mask, soft))
    im.save(OUT / f"FxTex_{name}.png")


def spiral(name, sides, turns, inner, outer, width, phase):
    """A polygon spiral line that starts at the outer frame and winds in; a closed frame surrounds it."""
    n, big = S * K, Image.new("L", (S * K, S * K), 0)
    d = ImageDraw.Draw(big)
    at = lambda r, k: (n / 2 + r * n / 2 * math.cos(phase + math.tau * k / sides), n / 2 + r * n / 2 * math.sin(phase + math.tau * k / sides))
    steps = turns * sides
    line = [at(outer + (inner - outer) * k / steps, k) for k in range(steps + 1)]
    frame = [at(0.93, k) for k in range(sides + 2)]
    for pts, w in ((frame, width * 0.55), (line, width)):
        w = int(w * n)
        d.line(pts, fill=255, width=w, joint="curve")
        for x, y in pts:
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    save(big, name)


def silk():
    """A ribbon seen along its length: bright hems, two soft folds, both ends drawn to a point."""
    big = Image.new("L", (S, S), 0)
    px = big.load()
    for x in range(S):
        u = x / (S - 1)
        half = 0.42 * min(1, math.sin(math.pi * u) * 2.2) ** 0.8
        mid = 0.5 + 0.035 * math.sin(u * math.tau * 1.5)
        for y in range(S):
            q = abs(y / (S - 1) - mid) / max(half, 1e-4)
            if q < 1:
                fold = 0.5 + 0.5 * math.sin((y / S - mid) * 26 + u * 7)
                px[x, y] = int(255 * min(1, 0.42 + 0.3 * fold + (0.6 if q > 0.86 else 0)) * min(1, (1 - q) * 18))
    save(big.rotate(90), "SilkBand", 4)  # a Beam runs down the picture


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    spiral("SquareSpiral", 4, 3, 0.1, 0.74, 0.042, -math.pi / 2)
    spiral("HexSpiral", 6, 2, 0.14, 0.7, 0.05, -math.pi / 2)
    silk()
