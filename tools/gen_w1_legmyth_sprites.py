#!/usr/bin/env python3
"""Sprites of the W1 Legendary / Mythic dice VFX (L02 Warchant, M01 Dreadwing): 256 px white on alpha, tinted at run time.

  python tools/gen_w1_legmyth_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/L02/FxTex_GravitySpoke.png, M01/FxTex_DreadMark.png, M01/FxTex_FlameStream.png.
FlameStream: long axis horizontal, head right (same convention as FxTex_Spike, so VelocityParallel works).
Manifest: docs/DICE_VFX_W1_LEGMYTH_TEXTURES.md. Not uploaded here (an uploader does that, group 33284082).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def poly(d, pts, a=255):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, a))


def cut(d, pts):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(0, 0, 0, 0))


def finish(im, glow):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def gravity_spoke():
    """Eight thin curved spokes (a swirl) converging on a small hollow centre, plus a faint outer rim."""
    im = canvas(); d = ImageDraw.Draw(im)
    c = N / 2
    for i in range(8):
        a0 = i * math.tau / 8
        pts_l, pts_r = [], []
        for s in range(0, 21):
            t = s / 20
            r = 26 + t * 98
            a = a0 + 0.9 * t                      # swirl
            w = (1 - t) * 0.16 + 0.015            # wide near the centre, thin at the rim
            pts_l.append((c + r * math.cos(a - w), c + r * math.sin(a - w)))
            pts_r.append((c + r * math.cos(a + w), c + r * math.sin(a + w)))
        poly(d, pts_l + pts_r[::-1])
    d.ellipse([(c - 124) * SS, (c - 124) * SS, (c + 124) * SS, (c + 124) * SS], outline=(255, 255, 255, 150), width=3 * SS)
    d.ellipse([(c - 20) * SS, (c - 20) * SS, (c + 20) * SS, (c + 20) * SS], fill=(0, 0, 0, 0))
    return finish(im, 3)


def dread_mark():
    """A thin ring with a tall S-curved flame tongue inside and two small side tongues (no face, no eye)."""
    im = canvas(); d = ImageDraw.Draw(im)
    c = N / 2
    d.ellipse([(c - 118) * SS, (c - 118) * SS, (c + 118) * SS, (c + 118) * SS], fill=(255, 255, 255, 255))
    d.ellipse([(c - 104) * SS, (c - 104) * SS, (c + 104) * SS, (c + 104) * SS], fill=(0, 0, 0, 0))

    def tongue(cx, base, h, w, lean):
        left, right = [], []
        for s in range(0, 25):
            t = s / 24
            y = base - t * h
            wob = lean * math.sin(t * math.pi * 1.6)
            half = w * (1 - t) ** 0.8 * (1 + 0.15 * math.sin(t * 9))
            left.append((cx + wob - half, y)); right.append((cx + wob + half, y))
        poly(d, left + right[::-1])
    tongue(c, c + 74, 150, 26, 14)
    tongue(c - 46, c + 52, 78, 15, -8)
    tongue(c + 46, c + 52, 78, 15, 8)
    return finish(im, 5)


def flame_stream():
    """A wavy flame-tongue strip: broad ragged tail on the left narrowing to a point on the right, two inner cuts."""
    im = canvas(); d = ImageDraw.Draw(im)
    top, bot = [], []
    for s in range(0, 61):
        t = s / 60
        x = 8 + t * 240
        half = 50 * (1 - t) ** 0.75 * min(1.0, 0.35 + t * 6)   # broad rounded tail, long taper to the right point
        half *= 1 + 0.12 * math.sin(t * 22)                      # flame ripple on the edges
        wave = 10 * math.sin(t * 9 + 0.6) * t * (1 - t) * 3      # the strip snakes
        top.append((x, 128 - half - wave)); bot.append((x, 128 + half - wave))
    poly(d, top + bot[::-1])
    poly(d, top + bot[::-1])
    for x0, w in ((70, 60), (130, 50)):
        cut(d, [(x0, 126), (x0 + w, 124), (x0 + w, 130), (x0, 131)])
    return finish(im, 5)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in (
        ("L02", "FxTex_GravitySpoke", gravity_spoke),
        ("M01", "FxTex_DreadMark", dread_mark),
        ("M01", "FxTex_FlameStream", flame_stream),
    ):
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
