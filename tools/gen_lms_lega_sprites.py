#!/usr/bin/env python3
"""Sprites of the Legendary group LEG_A idle / ability VFX (L02 Warchant, L03 Lunaris, L04 Dream Rail): 256 px white on alpha, tinted at run time.

  python tools/gen_lms_lega_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/L02/FxTex_Pennant.png, L03/FxTex_MoonPhase.png, L04/FxTex_RailTrack.png, L04/FxTex_GhostTrain.png, L04/FxTex_DreamZz.png.
Uploaded to group 33284082 (Assets/UI/vfx/dice/UPLOADS.json).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def poly(d, pts, a=255):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, a))


def rect(d, x0, y0, x1, y1, a=255):
    d.rectangle([x0 * SS, y0 * SS, x1 * SS, y1 * SS], fill=(255, 255, 255, a))


def finish(im, glow):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def pennant():
    """Tall war banner: a pole on the left, a tattered cloth with a wavy fly edge and two streamer tails."""
    im = canvas(); d = ImageDraw.Draw(im)
    rect(d, 40, 8, 47, 250)
    top, bot = [], []
    for s in range(0, 41):
        t = s / 40
        x = 47 + t * 170
        wave = 10 * math.sin(t * 7)
        top.append((x, 20 + wave + t * 40))
        bot.append((x, 120 + wave - t * 28 + 6 * math.sin(t * 19)))
    poly(d, top + bot[::-1])
    for k, (y0, ln) in enumerate([(70, 96), (110, 70)]):
        tail = []
        for s in range(0, 25):
            t = s / 24
            tail.append((47 + 150 + t * ln, y0 + 14 * math.sin(t * 5 + k) + t * 40 * (k + 1)))
        poly(d, [(x, y - 7 * (1 - t / 1.4)) for (x, y), t in zip(tail, [i / 24 for i in range(25)])] + [(x, y + 7 * (1 - t / 1.4)) for (x, y), t in zip(tail[::-1], [i / 24 for i in range(25)][::-1])], 230)
    return finish(im, 4)


def moon_phase():
    """2 x 2 grid of waxing phases (thin, quarter, gibbous, full) for the pip accent burst."""
    im = canvas(); d = ImageDraw.Draw(im)
    for i, off in enumerate([0.75, 0.45, 0.2, -1.0]):
        cx, cy, r = 64 + (i % 2) * 128, 64 + (i // 2) * 128, 46
        disc = Image.new("L", (N * SS, N * SS), 0); dd = ImageDraw.Draw(disc)
        dd.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=255)
        cutm = Image.new("L", (N * SS, N * SS), 0); cd = ImageDraw.Draw(cutm)
        if off > 0:
            sh = off * r * 0.9
            cd.ellipse([(cx - r + sh) * SS, (cy - r) * SS, (cx + r + sh) * SS, (cy + r) * SS], fill=255)
            m = Image.composite(Image.new("L", disc.size, 0), disc, cutm)
        else:
            m = disc
        layer = Image.new("RGBA", disc.size, (255, 255, 255, 0)); layer.putalpha(m)
        im = Image.alpha_composite(im, layer)
    return finish(im, 3)


def rail_track():
    """Two rails with sleepers running the full height of the square, centred, 25 percent wide: a 10 x 2.5 stud strip when sized 10."""
    im = canvas(); d = ImageDraw.Draw(im)
    for y in range(8, 250, 22):
        rect(d, 86, y, 170, y + 8, 200)
    rect(d, 100, 0, 107, 256); rect(d, 149, 0, 156, 256)
    rect(d, 96, 0, 98, 256, 120); rect(d, 158, 0, 160, 256, 120)
    return finish(im, 3)


def ghost_train():
    """Side silhouette (engine with rounded nose, three cars): body translucent, windows opaque, a funnel puff of light."""
    im = canvas(); d = ImageDraw.Draw(im)
    y0, y1 = 98, 160
    for k in range(3):
        x0 = 8 + k * 62
        d.rounded_rectangle([x0 * SS, y0 * SS, (x0 + 58) * SS, y1 * SS], radius=8 * SS, fill=(255, 255, 255, 90))
        for w in range(3):
            rect(d, x0 + 7 + w * 16, y0 + 12, x0 + 17 + w * 16, y0 + 30)
    d.rounded_rectangle([196 * SS, (y0 - 6) * SS, 248 * SS, y1 * SS], radius=22 * SS, fill=(255, 255, 255, 120))
    rect(d, 214, y0 - 22, 226, y0 - 4, 160)
    rect(d, 222, y0 + 12, 238, y0 + 30)
    for x in range(10, 250, 20):
        rect(d, x, y1, x + 9, y1 + 6, 160)
    return finish(im, 3)


def dream_zz():
    """Three stylised soft Z glyphs, big to small, rising to the right."""
    im = canvas(); d = ImageDraw.Draw(im)
    for cx, cy, s, w in [(70, 170, 62, 14), (140, 110, 44, 11), (196, 62, 30, 8)]:
        pts = [(cx - s, cy - s), (cx + s, cy - s), (cx - s, cy + s), (cx + s, cy + s)]
        d.line([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, 255), width=w * SS, joint="curve")
        for x, y in (pts[0], pts[1], pts[2], pts[3]):
            d.ellipse([(x - w / 2) * SS, (y - w / 2) * SS, (x + w / 2) * SS, (y + w / 2) * SS], fill=(255, 255, 255, 255))
    return finish(im, 5)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("Assets/UI/vfx/dice")
    for sub, name, fn in [("L02", "Pennant", pennant), ("L03", "MoonPhase", moon_phase), ("L04", "RailTrack", rail_track), ("L04", "GhostTrain", ghost_train), ("L04", "DreamZz", dream_zz)]:
        p = out / sub / f"FxTex_{name}.png"
        p.parent.mkdir(parents=True, exist_ok=True)
        fn().save(p)
        print(p)


main()
