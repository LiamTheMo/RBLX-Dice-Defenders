#!/usr/bin/env python3
"""Sprites of the grand W1 Epic / Rare dice VFX (E01-E03, R01-R04): 256 px white on alpha, tinted at run time.

  python tools/gen_w1_grand_epicrare_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/<Die>/FxTex_<Name>.png (list in SPRITES). Uploaded to group 33284082 as Image; ids live in FxTextures.
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4
C = N / 2


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def P(pts):
    return [(x * SS, y * SS) for x, y in pts]


def poly(d, pts, a=255):
    d.polygon(P(pts), fill=(255, 255, 255, a))


def cut(d, pts):
    d.polygon(P(pts), fill=(0, 0, 0, 0))


def disc(d, cx, cy, r, a=255):
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=(255, 255, 255, a))


def hole(d, cx, cy, r):
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=(0, 0, 0, 0))


def finish(im, glow=4):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def rot(pts, a, cx=C, cy=C):
    ca, sa = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * ca - (y - cy) * sa, cy + (x - cx) * sa + (y - cy) * ca) for x, y in pts]


def ring(d, r, w):
    disc(d, C, C, r)
    hole(d, C, C, r - w)


def umbra_card():
    """A tall diamond card with an offset ghost outline behind it and a slit eye in the face."""
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(C + 22, 14), (C + 92, C), (C + 22, 242), (C - 48, C)], 120)
    cut(d, [(C + 22, 40), (C + 66, C), (C + 22, 216), (C - 22, C)])
    poly(d, [(C, 10), (C + 72, C), (C, 246), (C - 72, C)])
    cut(d, [(C, 40), (C + 48, C), (C, 216), (C - 48, C)])
    poly(d, [(C - 30, C), (C, C - 14), (C + 30, C), (C, C + 14)])
    return finish(im, 5)


def orbit_diamonds():
    """Thin ring carrying six small diamonds (spin it for an orbit of shadow cards)."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 112, 3)
    for i in range(6):
        a = i * math.pi / 3
        x, y = C + 112 * math.cos(a), C + 112 * math.sin(a)
        poly(d, rot([(x, y - 17), (x + 11, y), (x, y + 17), (x - 11, y)], a + math.pi / 2, x, y))
    return finish(im, 4)


def glyph_ring():
    """Stone rune plate: outer ring, eight glyph blocks, inner ring."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 120, 5)
    ring(d, 62, 4)
    for i in range(8):
        a = i * math.pi / 4
        x, y = C + 92 * math.cos(a), C + 92 * math.sin(a)
        blk = [(x - 9, y - 14), (x + 9, y - 14), (x + 9, y + 14), (x - 9, y + 14)]
        poly(d, rot(blk, a + math.pi / 2, x, y))
        bar = [(x - 3, y - 6), (x + 3, y - 6), (x + 3, y + 6), (x - 3, y + 6)]
        cut(d, rot(bar, a, x, y))
    return finish(im, 4)


def pray_hands():
    """Two praying hands (flat pointed leaf pair meeting at the top) over a wrist block."""
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(C, 24), (C - 52, 92), (C - 46, 190), (C - 4, 190), (C - 4, 70)])
    poly(d, [(C, 24), (C + 52, 92), (C + 46, 190), (C + 4, 190), (C + 4, 70)])
    poly(d, [(C - 40, 198), (C + 40, 198), (C + 52, 238), (C - 52, 238)])
    for y in (110, 134, 158):
        cut(d, [(C - 40, y), (C - 12, y), (C - 12, y + 4), (C - 40, y + 4)])
        cut(d, [(C + 12, y), (C + 40, y), (C + 40, y + 4), (C + 12, y + 4)])
    return finish(im, 5)


def frost_crown():
    """Ring with twelve outward ice spikes alternating long and short."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 74, 6)
    for i in range(12):
        a = i * math.pi / 6
        L = 124 if i % 2 == 0 else 100
        poly(d, rot([(C + 70, C - 9), (C + L, C), (C + 70, C + 9)], a))
    return finish(im, 4)


def icicle_fan():
    """Fan of five icicles rising from one base point (point up)."""
    im = canvas(); d = ImageDraw.Draw(im)
    for ang, L, w in ((-50, 150, 16), (-25, 190, 20), (0, 230, 24), (25, 190, 20), (50, 150, 16)):
        a = math.radians(ang)
        base = [(C - w, 244), (C + w, 244), (C, 244 - L)]
        poly(d, rot(base, a, C, 244))
    return finish(im, 4)


def verdict_scale():
    """Scales of judgement: post, beam, two pans on chains."""
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(C - 6, 40), (C + 6, 40), (C + 6, 214), (C - 6, 214)])
    poly(d, [(C - 44, 226), (C + 44, 226), (C + 30, 244), (C - 30, 244)])
    poly(d, [(C - 84, 52), (C + 84, 52), (C + 84, 62), (C - 84, 62)])
    for sx in (-1, 1):
        x = C + sx * 80
        poly(d, [(x - 1, 62), (x + 1, 62), (x + 40 * 0.0 + 0, 150), (x - 1, 150)])
        poly(d, [(x - 38, 150), (x + 38, 150), (x + 26, 176), (x - 26, 176)])
        poly(d, [(x - 2, 62), (x + 2, 62), (x - 34, 150), (x - 36, 150)])
        poly(d, [(x - 2, 62), (x + 2, 62), (x + 36, 150), (x + 34, 150)])
    disc(d, C, 44, 14)
    return finish(im, 4)


def coin_ring():
    """Ring of eight coins (disc with a centre hole) around a thin circle."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 100, 3)
    for i in range(8):
        a = i * math.pi / 4
        x, y = C + 100 * math.cos(a), C + 100 * math.sin(a)
        disc(d, x, y, 22)
        hole(d, x, y, 13)
        disc(d, x, y, 6)
    return finish(im, 4)


def ant_trail():
    """A wavy foraging line of eleven ant-sized beads, thickest at the head (right)."""
    im = canvas(); d = ImageDraw.Draw(im)
    for i in range(11):
        t = i / 10
        x = 20 + t * 216
        y = C + 22 * math.sin(t * 7)
        disc(d, x, y, 5 + 8 * t)
        disc(d, x - 9, y + 8 * math.cos(t * 7), 3 + 3 * t, 150)
    return finish(im, 3)


def fang_ring():
    """Ring of three big curved fangs pointing inward and three small ones between them."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 118, 5)
    for i in range(6):
        a = i * math.pi / 3 + math.pi / 6
        L, w = (70, 20) if i % 2 == 0 else (42, 12)
        poly(d, rot([(C + 114, C - w), (C + 114, C + w), (C + 114 - L, C + 2)], a))
    return finish(im, 4)


SPRITES = (
    ("E01", "UmbraCard", umbra_card),
    ("E01", "OrbitDiamonds", orbit_diamonds),
    ("E02", "GlyphRing", glyph_ring),
    ("E02", "PrayHands", pray_hands),
    ("E03", "FrostCrown", frost_crown),
    ("E03", "IcicleFan", icicle_fan),
    ("R01", "VerdictScale", verdict_scale),
    ("R02", "CoinRing", coin_ring),
    ("R03", "AntTrail", ant_trail),
    ("R04", "FangRing", fang_ring),
)

if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in SPRITES:
        (root / die).mkdir(parents=True, exist_ok=True)
        p = root / die / ("FxTex_" + name + ".png")
        fn().save(p)
        print("wrote", p)
