"""Sprites of M05 Joker and M06 Growth (white on alpha, tinted at run time): JokerSeal (card-suit floor seal), BloomSeal (petal shockwave ring), LightShaft (soft light column).

python tools/gen_joker_growth_sprites.py     writes Assets/UI/vfx/dice/M05|M06/FxTex_*.png (512 px, uploaded to group 33284082)"""
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
N, K = 512, 3
S = N * K


def layer():
    m = Image.new("L", (S, S), 0)
    return m, ImageDraw.Draw(m)


def save(mask, path, glow=0):
    m = mask.resize((N, N), Image.LANCZOS)
    if glow:
        m = ImageChops.lighter(m, m.filter(ImageFilter.GaussianBlur(glow)).point(lambda v: int(v * 0.75)))
    out = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    out.putalpha(m)
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path)


def star4(r, waist, turn=0.0, c=S / 2):
    """Concave four-point diamond, the card-table outline."""
    pts = []
    for q in range(4):
        a0 = turn + q * math.pi / 2
        for i in range(24):
            t = i / 24 * math.pi / 2
            k = r * (1 - (1 - waist) * math.sin(2 * t) ** 0.8)
            pts.append((c + k * math.cos(a0 + t), c + k * math.sin(a0 + t)))
    return pts


def suit(kind, size):
    m = Image.new("L", (int(size), int(size)), 0)
    d, s = ImageDraw.Draw(m), size
    P = lambda *p: [(x * s, y * s) for x, y in p]
    if kind in "sh":
        d.ellipse((0.06 * s, 0.34 * s, 0.52 * s, 0.80 * s), fill=255)
        d.ellipse((0.48 * s, 0.34 * s, 0.94 * s, 0.80 * s), fill=255)
        d.polygon(P((0.08, 0.50), (0.5, 0.02), (0.92, 0.50), (0.5, 0.72)), fill=255)
        if kind == "s":
            d.polygon(P((0.5, 0.55), (0.68, 0.98), (0.32, 0.98)), fill=255)
        else:
            m = m.transpose(Image.FLIP_TOP_BOTTOM)
    elif kind == "d":
        d.polygon(P((0.5, 0.0), (0.88, 0.5), (0.5, 1.0), (0.12, 0.5)), fill=255)
    else:
        for x, y in ((0.5, 0.26), (0.26, 0.6), (0.74, 0.6)):
            d.ellipse(((x - 0.23) * s, (y - 0.23) * s, (x + 0.23) * s, (y + 0.23) * s), fill=255)
        d.polygon(P((0.5, 0.45), (0.68, 0.98), (0.32, 0.98)), fill=255)
    return m


def joker_seal():
    m, d = layer()
    c = S / 2
    d.polygon(star4(S * 0.485, 0.62), fill=255)
    d.polygon(star4(S * 0.44, 0.60), fill=70)
    d.polygon(star4(S * 0.40, 0.58), fill=200)
    d.polygon(star4(S * 0.385, 0.57), fill=60)
    for q, k in enumerate("shdc"):
        a = q * 90
        r = S * 0.225
        g = suit(k, S * 0.17).rotate(-a, expand=True, resample=Image.BICUBIC)
        x, y = c + r * math.sin(math.radians(a)), c - r * math.cos(math.radians(a))
        m.paste(255, (int(x - g.width / 2), int(y - g.height / 2)), g)
    d.polygon(star4(S * 0.085, 0.45, math.pi / 4), fill=255)
    save(m, ROOT / "M05/FxTex_JokerSeal.png", 7)


def bloom_seal():
    m, d = layer()
    c = S / 2
    for i in range(24):
        a = math.tau * i / 24
        r0, r1, w = (0.30, 0.485, 0.045) if i % 2 == 0 else (0.33, 0.43, 0.028)
        P = lambda r, t: (c + S * (r * math.cos(a) - t * math.sin(a)), c + S * (r * math.sin(a) + t * math.cos(a)))
        d.polygon([P(r0, 0), P((r0 * 1.6 + r1) / 2.6, w), P(r1, 0), P((r0 * 1.6 + r1) / 2.6, -w)], fill=255 if i % 2 == 0 else 170)
    for r, w, v in ((0.295, 0.016, 255), (0.255, 0.006, 190)):
        d.ellipse((c - r * S, c - r * S, c + r * S, c + r * S), outline=v, width=int(w * S))
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        d.line([(c + S * 0.06 * math.cos(a), c + S * 0.06 * math.sin(a)), (c + S * 0.24 * math.cos(a), c + S * 0.24 * math.sin(a))], fill=90, width=int(S * 0.006))
    save(m, ROOT / "M06/FxTex_BloomSeal.png", 9)


def light_shaft():
    im = Image.new("L", (N, N), 0)
    px = im.load()
    rays = ((0.0, 0.05, 1.0), (-0.085, 0.025, 0.75), (0.10, 0.03, 0.7), (-0.17, 0.018, 0.5), (0.185, 0.02, 0.45), (0.045, 0.014, 0.8))
    for y in range(N):
        v = y / (N - 1)
        fade = min(1, v / 0.55) ** 1.3 * min(1, (1 - v) / 0.05)
        for x in range(N):
            u = x / (N - 1) - 0.5
            k = 0.42 * math.exp(-((u / 0.15) ** 2)) + sum(a * 0.6 * math.exp(-(((u - o) / w) ** 2)) for o, w, a in rays)
            px[x, y] = int(255 * min(1, k) * fade)
    save(im, ROOT / "M05/FxTex_LightShaft.png")


joker_seal()
bloom_seal()
light_shaft()
