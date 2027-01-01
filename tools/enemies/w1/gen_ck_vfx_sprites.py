"""Crimson Knight VFX sprites (own art, transparent PNG, white unless noted so ImageColor3 tints them).

Hard-edged faceted shapes the mockups use: target ring with 4 diamond studs, crescent, chevron, spiky bursts, oath seal,
padlock with crossed chains, tapered row line, flame tongues, crack web, crystal blade, chain strip, dashed ring.
Run: python gen_ck_vfx_sprites.py <outdir>   (writes FxTex_CK_*.png)
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SS = 3  # supersample


def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def done(im, w, h, glow=0.0):
    im = im.resize((w, h), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        a = g.split()[3].point(lambda v: int(v * 0.55))
        g.putalpha(a)
        im = Image.alpha_composite(g, im)
    return im


def poly(d, pts, fill, s):
    d.polygon([(x * s, y * s) for x, y in pts], fill=fill)


W = (255, 255, 255, 255)


def ring_pts(cx, cy, r, n, rot=0.0):
    return [(cx + r * math.cos(rot + i * 2 * math.pi / n), cy + r * math.sin(rot + i * 2 * math.pi / n)) for i in range(n)]


def facet_ring(d, cx, cy, ro, ri, n, fill, s, rot=0.0):
    # a polygonal (faceted) ring: outer and inner n-gons
    o, i = ring_pts(cx, cy, ro, n, rot), ring_pts(cx, cy, ri, n, rot)
    for k in range(n):
        poly(d, [o[k], o[(k + 1) % n], i[(k + 1) % n], i[k]], fill, s)


def diamond(d, cx, cy, w, h, fill, s):
    poly(d, [(cx, cy - h), (cx + w, cy), (cx, cy + h), (cx - w, cy)], fill, s)


def rune_seal(n=512):
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    s = SS
    c = n / 2
    facet_ring(d, c, c, n * 0.43, n * 0.375, 24, W, s)
    facet_ring(d, c, c, n * 0.33, n * 0.315, 24, (255, 255, 255, 190), s)
    for a, sz in ((0, 1.0), (90, 1.0), (180, 1.0), (270, 1.45)):  # bottom (270) = the front stud, larger
        ang = math.radians(a)
        px, py = c + math.cos(ang) * n * 0.465, c - math.sin(ang) * n * 0.465
        rad = 38 * sz
        poly(d, [(px + math.cos(ang) * rad, py - math.sin(ang) * rad), (px - math.sin(ang) * rad * 0.55, py - math.cos(ang) * rad * 0.55),
                 (px - math.cos(ang) * rad, py + math.sin(ang) * rad), (px + math.sin(ang) * rad * 0.55, py + math.cos(ang) * rad * 0.55)], W, s)
    return done(im, n, n, 5)


def crescent(w=1024, h=512):
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    s = SS
    pts = []
    n = 40
    # outer arc bows down, inner arc bows less: pointed tips at (60,150) and (964,150)
    for i in range(n + 1):
        t = i / n
        x = 60 + t * 904
        pts.append((x, 150 + 330 * math.sin(math.pi * t) ** 0.9))
    inner = []
    for i in range(n, -1, -1):
        t = i / n
        x = 60 + t * 904
        inner.append((x, 150 + 150 * math.sin(math.pi * t) ** 1.1))
    poly(d, pts + inner, W, s)
    return done(im, w, h, 6)


def chevron(w=512, h=256):
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    poly(d, [(256, 20), (490, 200), (490, 240), (256, 110), (22, 240), (22, 200)], W, SS)
    return done(im, w, h, 4)


def burst(n_pts, name, n=512):
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    c = n / 2
    pts = []
    for i in range(n_pts * 2):
        a = i * math.pi / n_pts - math.pi / 2
        r = n * (0.48 if i % 2 == 0 else 0.13)
        if n_pts == 12 and i % 4 == 2:
            r = n * 0.36
        if n_pts == 8 and i % 4 == 2:
            r = n * 0.36
        pts.append((c + r * math.cos(a), c + r * math.sin(a)))
    poly(d, pts, W, SS)
    return done(im, n, n, 7)


def oath_seal(n=512):
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    s = SS
    c = n / 2
    poly(d, ring_pts(c, c, n * 0.40, 24), (255, 255, 255, 90), s)  # dark disc fill reads as translucent
    facet_ring(d, c, c, n * 0.48, n * 0.42, 24, W, s)
    facet_ring(d, c, c, n * 0.36, n * 0.345, 24, (255, 255, 255, 200), s)
    for rot in (-math.pi / 2, math.pi / 2):  # hexagram
        t = ring_pts(c, c, n * 0.31, 3, rot)
        poly(d, t, (255, 255, 255, 0), s)
        for k in range(3):
            a, b = t[k], t[(k + 1) % 3]
            d.line([(a[0] * s, a[1] * s), (b[0] * s, b[1] * s)], fill=W, width=int(9 * s))
    diamond(d, c, c, 30, 46, W, s)
    for k in range(3):  # inward arrow triangles at 60 deg offsets between the chain positions
        ang = math.radians(-90 + 60 + k * 120)
        tip = (c + math.cos(ang) * n * 0.2, c + math.sin(ang) * n * 0.2)
        bx, by = c + math.cos(ang) * n * 0.27, c + math.sin(ang) * n * 0.27
        px, py = -math.sin(ang), math.cos(ang)
        poly(d, [tip, (bx + px * 16, by + py * 16), (bx - px * 16, by - py * 16)], W, s)
    return done(im, n, n, 5)


def dashed_ring(n=512, dashes=24):
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    c = n / 2
    for k in range(dashes):
        a0 = k * 360 / dashes
        d.arc([(c - n * 0.45) * SS, (c - n * 0.45) * SS, (c + n * 0.45) * SS, (c + n * 0.45) * SS], a0, a0 + 360 / dashes * 0.62, fill=W, width=int(12 * SS))
    return done(im, n, n, 4)


def lock(n=512):
    # baked colours: dark disc, steel padlock, crossed steel chains
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    s = SS
    c = n / 2
    poly(d, ring_pts(c, c, n * 0.42, 24), (20, 18, 26, 190), s)
    steel, steel2, dark = (200, 200, 208, 255), (154, 154, 166, 255), (40, 38, 48, 255)
    for sgn in (1, -1):  # crossed chains
        for k in range(-5, 6):
            x = c + sgn * k * 40
            y = c + k * 40
            if abs(k) < 2:
                continue
            ex = ImageDraw.Draw(im)
            ex.ellipse([(x - 22) * s, (y - 14) * s, (x + 22) * s, (y + 14) * s], outline=steel, width=int(8 * s))
    d = ImageDraw.Draw(im)
    d.arc([(c - 56) * s, (c - 100) * s, (c + 56) * s, (c + 10) * s], 180, 360, fill=steel2, width=int(18 * s))  # shackle
    poly(d, [(c - 78, c - 26), (c + 78, c - 26), (c + 86, c + 80), (c - 86, c + 80)], steel2, s)
    poly(d, [(c - 78, c - 26), (c + 78, c - 26), (c + 70, c - 6), (c - 70, c - 6)], steel, s)
    d.ellipse([(c - 13) * s, (c + 10) * s, (c + 13) * s, (c + 34) * s], fill=dark)
    poly(d, [(c - 7, c + 28), (c + 7, c + 28), (c + 11, c + 62), (c - 11, c + 62)], dark, s)
    return done(im, n, n, 0)


def line(w=1024, h=64):
    # baked: white-pink core fading to red edge, tapered to points at both ends
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = SS
    mid = h / 2
    poly(d, [(0, mid), (w * 0.12, mid - 11), (w * 0.88, mid - 11), (w, mid), (w * 0.88, mid + 11), (w * 0.12, mid + 11)], (255, 31, 61, 255), s)
    poly(d, [(w * 0.05, mid), (w * 0.15, mid - 5), (w * 0.85, mid - 5), (w * 0.95, mid), (w * 0.85, mid + 5), (w * 0.15, mid + 5)], (255, 150, 160, 255), s)
    poly(d, [(w * 0.1, mid), (w * 0.2, mid - 2), (w * 0.8, mid - 2), (w * 0.9, mid), (w * 0.8, mid + 2), (w * 0.2, mid + 2)], (255, 235, 238, 255), s)
    return done(im, w, h, 5)


def flame(n=512):
    # 7 polygonal tongues, the middle ones tallest, base at the bottom edge
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    hs = [0.55, 0.8, 0.65, 0.98, 0.7, 0.85, 0.5]
    for i, hgt in enumerate(hs):
        cx = n * (0.08 + i * 0.14)
        top = n * (1 - hgt)
        poly(d, [(cx - 34, n), (cx - 26, n * (1 - hgt * 0.45)), (cx + 6 * (1 if i % 2 else -1), top), (cx + 30, n * (1 - hgt * 0.5)), (cx + 38, n)], W, SS)
    return done(im, n, n, 5)


def crack_web(n=1024):
    rnd = random.Random(7)
    im = canvas(n, n)
    d = ImageDraw.Draw(im)
    c = n / 2

    def branch(x, y, ang, length, width, depth):
        pts = [(x, y)]
        steps = max(3, int(length / 38))
        for _ in range(steps):
            ang += rnd.uniform(-0.45, 0.45)
            x += math.cos(ang) * length / steps
            y += math.sin(ang) * length / steps
            pts.append((x, y))
        d.line([(px * SS, py * SS) for px, py in pts], fill=W, width=max(2, int(width * SS)), joint="curve")
        if depth > 0:
            for p in pts[1:-1:2]:
                if rnd.random() < 0.8:
                    branch(p[0], p[1], ang + rnd.choice((-1, 1)) * rnd.uniform(0.6, 1.1), length * 0.45, width * 0.7, depth - 1)

    for k in range(8):
        branch(c, c, k * 2 * math.pi / 8 + rnd.uniform(-0.15, 0.15), n * 0.45, 11, 2)
    return done(im, n, n, 3)


def crack_line(w=1024, h=64):
    rnd = random.Random(3)
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    pts, x, y = [], 0.0, h / 2
    while x < w:
        pts.append((x, y))
        x += rnd.uniform(40, 80)
        y = h / 2 + rnd.uniform(-20, 20)
    pts.append((w, h / 2))
    d.line([(px * SS, py * SS) for px, py in pts], fill=W, width=8 * SS, joint="curve")
    return done(im, w, h, 3)


def crystal(w=128, h=512):
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    s = SS
    poly(d, [(64, 6), (118, 90), (104, 440), (64, 506), (24, 440), (10, 90)], (255, 255, 255, 255), s)
    poly(d, [(64, 40), (86, 100), (80, 440), (64, 476)], (255, 255, 255, 255), s)
    d2 = ImageDraw.Draw(im)
    d2.line([(64 * s, 20 * s), (64 * s, 490 * s)], fill=(255, 255, 255, 255), width=int(10 * s))
    return done(im, w, h, 4)


def chain(w=512, h=64):
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    for k in range(9):
        x = 28 + k * 56
        d.ellipse([(x - 30) * SS, (h / 2 - 20) * SS, (x + 30) * SS, (h / 2 + 20) * SS], outline=W, width=8 * SS) if k % 2 == 0 else d.ellipse([(x - 20) * SS, (h / 2 - 14) * SS, (x + 20) * SS, (h / 2 + 14) * SS], outline=(235, 235, 235, 255), width=9 * SS)
    return done(im, w, h, 0)


SPRITES = {
    "RuneSeal": rune_seal,
    "Crescent": crescent,
    "Chevron": chevron,
    "Burst8": lambda: burst(8, "b8"),
    "Burst12": lambda: burst(12, "b12"),
    "OathSeal": oath_seal,
    "DashRing": dashed_ring,
    "Lock": lock,
    "Line": line,
    "Flame": flame,
    "CrackWeb": crack_web,
    "CrackLine": crack_line,
    "Crystal": crystal,
    "Chain": chain,
}

if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    out.mkdir(parents=True, exist_ok=True)
    for name, fn in SPRITES.items():
        fn().save(out / f"FxTex_CK_{name}.png")
        print("wrote", name)
