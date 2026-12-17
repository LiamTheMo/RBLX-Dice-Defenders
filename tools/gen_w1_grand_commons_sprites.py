#!/usr/bin/env python3
"""White-on-alpha 256 px idle/ability sprites for the grand W1 Commons C01-C05 -> Assets/UI/vfx/dice/<Id>/FxTex_<Key>.png.
Procedural (numpy + PIL, 4x supersampled). Upload: group 33284082, assetType Image (see Assets/UI/vfx/dice/UPLOADS.json)."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "UI", "vfx", "dice")
N, SS = 256, 4
M = N * SS


def canvas():
    return Image.new("L", (M, M), 0)


def P(x, y):
    return (x * M, y * M)


def finish(mask, die, name):
    a = mask.resize((N, N), Image.LANCZOS)
    rgba = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    rgba.putalpha(a)
    os.makedirs(os.path.join(OUT, die), exist_ok=True)
    rgba.save(os.path.join(OUT, die, name + ".png"))


def add(a, b):
    return Image.fromarray(np.clip(np.asarray(a, dtype=np.float32) + np.asarray(b, dtype=np.float32), 0, 255).astype("uint8"))


def glow(m, r, k):
    return m.filter(ImageFilter.GaussianBlur(r * SS)).point(lambda v: int(v * k))


def arc(d, r, a0, a1, w):
    box = [P(0.5 - r, 0.5 - r), P(0.5 + r, 0.5 + r)]
    d.arc(box, a0, a1, fill=255, width=int(w * M))


def mana_ring():  # C01: broken double rune ring with six diamonds
    m = canvas(); d = ImageDraw.Draw(m)
    for i in range(6):
        a = i * 60
        arc(d, 0.40, a + 8, a + 52, 0.012)
        arc(d, 0.30, a + 20, a + 40, 0.008)
        t = math.radians(a)
        cx, cy = 0.5 + 0.40 * math.cos(t), 0.5 + 0.40 * math.sin(t)
        s = 0.035
        d.polygon([P(cx, cy - s), P(cx + s * 0.7, cy), P(cx, cy + s), P(cx - s * 0.7, cy)], fill=255)
    return add(m.filter(ImageFilter.GaussianBlur(0.8 * SS)), glow(m, 7, 0.5))


def wind_ring():  # C02: three tapered swept arcs chasing round the centre
    m = canvas(); d = ImageDraw.Draw(m)
    for i in range(3):
        a0 = i * 120
        for k in range(40):
            f = k / 39
            a = math.radians(a0 + 70 * f)
            r = 0.42 - 0.06 * f
            w = 0.018 * (1 - f) + 0.002
            x, y = 0.5 + r * math.cos(a), 0.5 + r * math.sin(a)
            d.ellipse([P(x - w, y - w), P(x + w, y + w)], fill=int(255 * (0.25 + 0.75 * f)))
    return add(m.filter(ImageFilter.GaussianBlur(1.0 * SS)), glow(m, 6, 0.45))


def frost_breath():  # C03: soft puff, three lobes stretching right, thin wisps on top
    m = canvas(); d = ImageDraw.Draw(m)
    for cx, cy, rx, ry, v in [(0.28, 0.5, 0.14, 0.12, 255), (0.45, 0.47, 0.17, 0.13, 220), (0.66, 0.5, 0.2, 0.15, 170), (0.84, 0.5, 0.12, 0.1, 110)]:
        d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=v)
    w = canvas(); dw = ImageDraw.Draw(w)
    for y, x1 in [(0.36, 0.9), (0.62, 0.95), (0.5, 0.98)]:
        dw.line([P(0.3, y), P(0.6, y + (0.5 - y) * 0.2), P(x1, 0.5 + (y - 0.5) * 1.4)], fill=120, width=int(0.02 * M))
    return add(m.filter(ImageFilter.GaussianBlur(9 * SS)), w.filter(ImageFilter.GaussianBlur(4 * SS)))


def venom_pool():  # C04: irregular puddle, bright rim, hollow bubbles
    rng = np.random.RandomState(4)
    m = canvas(); d = ImageDraw.Draw(m)
    pts = []
    for i in range(48):
        a = i / 48 * 2 * math.pi
        r = 0.36 + 0.04 * math.sin(3 * a + 1) + 0.025 * math.sin(7 * a)
        pts.append(P(0.5 + r * math.cos(a), 0.5 + r * math.sin(a)))
    d.polygon(pts, fill=95)
    rim = canvas(); dr = ImageDraw.Draw(rim); dr.line(pts + [pts[0]], fill=255, width=int(0.014 * M))
    b = canvas(); db = ImageDraw.Draw(b)
    for _ in range(7):
        a, rr = rng.uniform(0, 2 * math.pi), rng.uniform(0.02, 0.2)
        x, y, s = 0.5 + rr * math.cos(a), 0.5 + rr * math.sin(a), rng.uniform(0.02, 0.045)
        db.ellipse([P(x - s, y - s), P(x + s, y + s)], outline=255, width=int(0.008 * M))
    out = add(add(m.filter(ImageFilter.GaussianBlur(5 * SS)), rim.filter(ImageFilter.GaussianBlur(1.6 * SS)).point(lambda v: int(v * 0.75))), b.filter(ImageFilter.GaussianBlur(0.7 * SS)))
    return out


def sight_ring():  # C05: thin ring, four ticks outside, four inner chevrons, centre dot
    m = canvas(); d = ImageDraw.Draw(m)
    arc(d, 0.30, 0, 360, 0.01)
    for i in range(4):
        t = math.radians(i * 90)
        c, s = math.cos(t), math.sin(t)
        d.line([P(0.5 + 0.30 * c, 0.5 + 0.30 * s), P(0.5 + 0.46 * c, 0.5 + 0.46 * s)], fill=255, width=int(0.014 * M))
        px, py = -s, c
        tip = (0.5 + 0.18 * c, 0.5 + 0.18 * s)
        d.polygon([P(*tip), P(0.5 + 0.25 * c + 0.03 * px, 0.5 + 0.25 * s + 0.03 * py), P(0.5 + 0.25 * c - 0.03 * px, 0.5 + 0.25 * s - 0.03 * py)], fill=255)
    d.ellipse([P(0.485, 0.485), P(0.515, 0.515)], fill=255)
    return add(m.filter(ImageFilter.GaussianBlur(0.8 * SS)), glow(m, 6, 0.4))


for die, key, fn in [("C01", "W1ManaRing", mana_ring), ("C02", "W1WindRing", wind_ring), ("C03", "W1FrostBreath", frost_breath),
                     ("C04", "W1VenomPool", venom_pool), ("C05", "W1SightRing", sight_ring)]:
    finish(fn(), die, "FxTex_" + key)
    print("wrote", die, key)
