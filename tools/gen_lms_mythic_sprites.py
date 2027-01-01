#!/usr/bin/env python3
"""Mythic identity sprites (M01-M04): 256 px white on alpha, tinted at run time.

  python tools/gen_lms_mythic_sprites.py [outdir]      default Assets/UI/vfx/dice
M01 BreathCone (flame cone, tip left, mouth right, ragged edge), M02 HalfSun (semi-disc with a bright rim, flat side down),
M02 RayFan (nine tapered rays fanning up from the bottom centre), M02 TwelveTicks (twelve dots on a top arc),
M03 ClawMark (three slanted tapered claw strokes), M04 InfinityLoop (lemniscate with a fading tail).
Plain silhouettes, no text. Uploaded to group 33284082 (ids in Assets/UI/vfx/dice/UPLOADS.json).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_w1_secrets_sprites import canvas, poly, finish, SS

C = 128


def ell(d, x0, y0, x1, y1, a=255):
    d.ellipse([x0 * SS, y0 * SS, x1 * SS, y1 * SS], fill=(255, 255, 255, a))


def fade(im, axis, lo, hi):
    """Multiply alpha by a linear ramp lo..hi along x (axis 0) or y (axis 1)."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            t = (x if axis == 0 else y) / (im.width - 1)
            px[x, y] = (r, g, b, int(a * (lo + (hi - lo) * t)))
    return im


def breath_cone():
    im = canvas(); d = ImageDraw.Draw(im)
    n = 24
    top = [(14 + 232 * i / n, 128 - (6 + 100 * (i / n) ** 1.1) * (1 + 0.09 * math.sin(i * 2.3))) for i in range(n + 1)]
    bot = [(14 + 232 * i / n, 128 + (6 + 100 * (i / n) ** 1.1) * (1 + 0.09 * math.cos(i * 2.9))) for i in range(n, -1, -1)]
    poly(d, top + bot)
    return fade(finish(im, 6), 0, 1.0, 0.12)


def half_sun():
    im = canvas(); d = ImageDraw.Draw(im)
    pts = [(C + math.cos(math.radians(t)) * 118, 200 - math.sin(math.radians(t)) * 118) for t in range(0, 181, 3)]
    poly(d, pts)
    for t in range(0, 181, 3):  # bright rim: a thin ring just outside the disc
        a = math.radians(t)
        ell(d, C + math.cos(a) * 124 - 4, 200 - math.sin(a) * 124 - 4, C + math.cos(a) * 124 + 4, 200 - math.sin(a) * 124 + 4)
    return fade(finish(im, 6), 1, 0.35, 1.0)


def ray_fan():
    im = canvas(); d = ImageDraw.Draw(im)
    for k in range(9):
        a = math.radians(-90 - 80 + k * 20)
        w = 0.085 if k % 2 == 0 else 0.05
        r0, r1 = 40, (250 if k % 2 == 0 else 200)
        poly(d, [(C + math.cos(a - w) * r0, 252 + math.sin(a - w) * r0), (C + math.cos(a) * r1, 252 + math.sin(a) * r1),
                 (C + math.cos(a + w) * r0, 252 + math.sin(a + w) * r0)])
    return finish(im, 4)


def twelve_ticks():
    im = canvas(); d = ImageDraw.Draw(im)
    for i in range(12):
        a = math.radians(180 + i * 180 / 11)
        x, y = C + math.cos(a) * 112, 190 + math.sin(a) * 112
        s = 14 if i == 6 else 9  # the middle one is the hot step
        ell(d, x - s, y - s, x + s, y + s)
    return finish(im, 5)


def claw_mark():
    im = canvas(); d = ImageDraw.Draw(im)
    for k in range(3):
        ox = 36 + k * 62
        poly(d, [(ox, 10), (ox + 22, 26), (ox + 70, 246), (ox + 54, 200), (ox + 8, 40)])
    return finish(im, 4)


def infinity_loop():
    im = canvas(); d = ImageDraw.Draw(im)
    n = 120
    for i in range(n):  # lemniscate of Bernoulli, drawn as dots whose size and alpha fade along the tail
        t = i / n * 2 * math.pi
        den = 1 + math.sin(t) ** 2
        x, y = C + 112 * math.cos(t) / den, C + 112 * math.sin(t) * math.cos(t) / den * 1.6
        f = 0.25 + 0.75 * (i / n)
        s = 3 + 9 * f
        ell(d, x - s, y - s, x + s, y + s, int(255 * f))
    return finish(im, 3)


SPRITES = (
    ("M01", "FxTex_BreathCone", breath_cone),
    ("M02", "FxTex_HalfSun", half_sun),
    ("M02", "FxTex_RayFan", ray_fan),
    ("M02", "FxTex_TwelveTicks", twelve_ticks),
    ("M03", "FxTex_ClawMark", claw_mark),
    ("M04", "FxTex_InfinityLoop", infinity_loop),
)

if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in SPRITES:
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
