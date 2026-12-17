"""Mage Orc VFX sprites (own art, white on transparent, tinted in game): SpikeRing, RuneSeal, CrackWeb, Ridge.
Run: python tools/enemies/w1/gen_mageorc_sprites.py  -> tools/enemies/w1/out/mageorc/*.png"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent / "out" / "mageorc"
OUT.mkdir(parents=True, exist_ok=True)
S, SS = 512, 4  # final size, supersample
W = (255, 255, 255, 255)


def canvas(w=S, h=S):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def save(img, name):
    img.resize((img.width // SS, img.height // SS), Image.LANCZOS).save(OUT / name)


def pt(c, r, a):
    return (c + r * math.cos(a), c + r * math.sin(a))


def ring(d, c, r0, r1, fill=W):
    d.ellipse([c - r1, c - r1, c + r1, c + r1], fill=fill)
    d.ellipse([c - r0, c - r0, c + r0, c + r0], fill=(0, 0, 0, 0))


def spike_ring():
    im = canvas()
    d = ImageDraw.Draw(im)
    c, u = S * SS / 2, S * SS
    d.ellipse([c - 0.40 * u, c - 0.40 * u, c + 0.40 * u, c + 0.40 * u], fill=(255, 255, 255, 36))  # faint fill
    n = 24
    for i in range(n):  # flat triangular thorns, every other one longer
        a = 2 * math.pi * i / n
        long = 0.5 if i % 2 == 0 else 0.455
        w = math.pi / n * 0.8
        d.polygon([pt(c, 0.385 * u, a - w), pt(c, long * u, a), pt(c, 0.385 * u, a + w)], fill=W)
    ring(d, c, 0.33 * u, 0.395 * u)
    ring(d, c, 0.27 * u, 0.295 * u, (255, 255, 255, 200))
    save(im, "MO_SpikeRing.png")


def rune_seal():
    im = canvas()
    d = ImageDraw.Draw(im)
    c, u = S * SS / 2, S * SS
    d.ellipse([c - 0.4 * u, c - 0.4 * u, c + 0.4 * u, c + 0.4 * u], fill=(255, 255, 255, 30))
    ring(d, c, 0.455 * u, 0.48 * u)
    ring(d, c, 0.385 * u, 0.405 * u)
    for i in range(16):  # tick dashes between the rings
        a = 2 * math.pi * i / 16 + math.pi / 16
        d.line([pt(c, 0.415 * u, a), pt(c, 0.445 * u, a)], fill=W, width=int(0.008 * u))
    for k in range(4):  # compass diamonds N/E/S/W
        a = k * math.pi / 2
        d.polygon([pt(c, 0.36 * u, a), pt(c, 0.44 * u, a + 0.11), pt(c, 0.5 * u, a), pt(c, 0.44 * u, a - 0.11)], fill=W)
    sq = 0.17 * u  # centre: square with a diamond in it
    d.rectangle([c - sq, c - sq, c + sq, c + sq], outline=W, width=int(0.012 * u))
    dm = 0.15 * u
    d.polygon([(c, c - dm), (c + dm, c), (c, c + dm), (c - dm, c)], fill=(255, 255, 255, 230))
    save(im, "MO_RuneSeal.png")


def crack_web():
    random.seed(7)
    im = canvas()
    d = ImageDraw.Draw(im)
    c, u = S * SS / 2, S * SS

    def branch(x, y, a, length, width, depth):
        steps = max(3, int(length / (0.04 * u)))
        for _ in range(steps):
            na = a + random.uniform(-0.45, 0.45)
            nx, ny = x + math.cos(na) * 0.04 * u, y + math.sin(na) * 0.04 * u
            d.line([(x, y), (nx, ny)], fill=W, width=max(2, int(width)))
            x, y, a = nx, ny, na
            if depth > 0 and random.random() < 0.12:
                branch(x, y, a + random.choice((-1, 1)) * random.uniform(0.5, 1.1), length * 0.5, width * 0.6, depth - 1)
            if math.hypot(x - c, y - c) > 0.49 * u:
                break

    for i in range(9):
        branch(c, c, 2 * math.pi * i / 9 + random.uniform(-0.2, 0.2), 0.5 * u, 0.014 * u, 1)
    d.ellipse([c - 0.03 * u, c - 0.03 * u, c + 0.03 * u, c + 0.03 * u], fill=W)
    save(im, "MO_CrackWeb.png")


def ridge():
    random.seed(11)
    w, h = 1024, 128
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pts, x = [], 0
    while x <= w:
        pts.append((x * SS, (h * (0.55 + 0.35 * random.random())) * SS))
        x += random.randint(40, 110)
    pts[-1] = (w * SS, pts[-1][1])
    d.polygon([(0, 0), (w * SS, 0)] + pts[::-1], fill=(255, 255, 255, 255))  # solid above the ridge line
    out = im.resize((w, h), Image.LANCZOS)
    px = out.load()
    for y in range(h):  # fade the sky down toward the ridge so only the silhouette edge reads
        for xx in range(w):
            r, g, b, a = px[xx, y]
            px[xx, y] = (r, g, b, int(a * (1 - 0.55 * y / h)))
    out.save(OUT / "MO_Ridge.png")


if __name__ == "__main__":
    spike_ring()
    rune_seal()
    crack_web()
    ridge()
    print("ok", sorted(p.name for p in OUT.iterdir()))
