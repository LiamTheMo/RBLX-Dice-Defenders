#!/usr/bin/env python3
"""Sprites of the W1 Rare dice VFX (R01 Verdict, R02 Bounty, R03 Swarmer, R04 Gate Hound): 256 px white on alpha,
tinted at run time by colour ramps.

  python tools/gen_w1_rares_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/R01/FxTex_RankSigil.png, R02/FxTex_ScrollRibbon.png, R03/FxTex_AntSilhouette.png, R03/FxTex_MandibleCrescent.png,
R04/FxTex_ThreeEyes.png. Long axis horizontal, head / tip to the right (VelocityParallel convention, as FxTex_Spike).
Manifest: docs/DICE_VFX_W1_RARES_TEXTURES.md. Not uploaded here (an uploader does that, group 33284082).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

N, SS = 256, 4
W = (255, 255, 255, 255)


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def pts(p):
    return [(x * SS, y * SS) for x, y in p]


def ink(d):
    return 255 if d.mode == "L" else W


def poly(d, p):
    d.polygon(pts(p), fill=ink(d))


def ell(d, cx, cy, rx, ry):
    d.ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=ink(d))


def line(d, p, w):
    d.line(pts(p), fill=ink(d), width=int(w * SS), joint="curve")


def finish(im, glow=0):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.55)))
        im = Image.alpha_composite(g, im)
    return im


def hexagon(cx, cy, r, rot=0):
    return [(cx + r * math.cos(math.radians(60 * i + rot)), cy + r * math.sin(math.radians(60 * i + rot))) for i in range(6)]


def rank_sigil():
    """Hex seal: heavy outer hexagon ring, thin inner ring, three stacked chevrons, six ticks outside."""
    im = canvas(); d = ImageDraw.Draw(im)
    c = N / 2
    poly(d, hexagon(c, c, 100)); d2 = Image.new("L", im.size, 0); hole = ImageDraw.Draw(d2)
    hole.polygon(pts(hexagon(c, c, 86)), fill=255)
    im.paste((0, 0, 0, 0), mask=d2)
    d = ImageDraw.Draw(im)
    poly(d, hexagon(c, c, 74)); d3 = Image.new("L", im.size, 0); ImageDraw.Draw(d3).polygon(pts(hexagon(c, c, 68)), fill=255)
    im.paste((0, 0, 0, 0), mask=d3)
    d = ImageDraw.Draw(im)
    for k in range(3):  # chevrons point up
        y = c - 50 + k * 28
        poly(d, [(c - 40, y + 20), (c, y - 8), (c + 40, y + 20), (c + 40, y + 32), (c, y + 4), (c - 40, y + 32)])
    for i in range(6):  # ticks at the corners
        a = math.radians(60 * i + 30)
        line(d, [(c + 106 * math.cos(a), c + 106 * math.sin(a)), (c + 120 * math.cos(a), c + 120 * math.sin(a))], 7)
    return finish(im, 5)


def scroll_ribbon():
    """Horizontal ribbon scroll: wavy banner body, rolled ends, three text-less lines."""
    im = canvas(); d = ImageDraw.Draw(im)
    top = [(40 + i * 6.6, 92 + 7 * math.sin(i * 0.5)) for i in range(0, 28)]
    bot = [(40 + i * 6.6, 164 + 7 * math.sin(i * 0.5)) for i in range(27, -1, -1)]
    poly(d, top + bot)
    ell(d, 38, 128, 14, 40); ell(d, 218, 128, 14, 40)  # rolled ends
    cut = Image.new("L", im.size, 0); cd = ImageDraw.Draw(cut)
    for y in (118, 130, 142):  # carve three line marks
        cd.rectangle([78 * SS, y * SS, 178 * SS, (y + 4) * SS], fill=255)
    ell(cd, 38, 128, 6, 26); ell(cd, 218, 128, 6, 26)
    im.paste((0, 0, 0, 0), mask=cut)
    return finish(im, 4)


def ant_silhouette():
    """Side-on ant, head right, two wings raised, six legs, antennae and small mandibles."""
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 66, 150, 40, 30)  # abdomen
    ell(d, 128, 142, 22, 18)  # thorax
    ell(d, 178, 134, 24, 20)  # head
    poly(d, [(196, 140), (230, 146), (214, 132)]); poly(d, [(196, 148), (230, 156), (212, 160)])  # mandibles
    line(d, [(188, 118), (210, 88), (232, 84)], 4); line(d, [(176, 116), (190, 84), (214, 70)], 4)  # antennae
    for x0, dx in ((118, -22), (130, 0), (140, 24)):  # legs
        line(d, [(x0, 156), (x0 + dx, 190), (x0 + dx * 1.3, 226)], 5)
    poly(d, [(120, 126), (96, 62), (84, 40), (132, 70), (146, 118)]); poly(d, [(132, 124), (130, 70), (150, 44), (162, 84), (150, 122)])  # wings
    return finish(im, 3)


def mandible_crescent():
    """Two jaws closing from above and below, tips pointing right and meeting near the middle."""
    base = Image.new("L", (N * SS, N * SS), 0)
    # one jaw: a curved horn, mirrored for the other
    horn = Image.new("L", base.size, 0); h = ImageDraw.Draw(horn)
    h.polygon(pts([(20, 20), (120, 18), (210, 76), (232, 116), (196, 96), (130, 58), (60, 46)]), fill=255)
    lower = horn.transpose(Image.FLIP_TOP_BOTTOM)
    m = ImageChops.lighter(horn, lower)
    im = Image.new("RGBA", m.size, (255, 255, 255, 0)); im.putalpha(m)
    return finish(im, 4)


def three_eyes():
    """Three almond slit eyes in a row (middle one larger) with soft glow."""
    im = canvas(); d = ImageDraw.Draw(im)
    for cx, s in ((52, 0.8), (128, 1.0), (204, 0.8)):
        w, h = 40 * s, 22 * s
        poly(d, [(cx - w, 128 + 6 * s), (cx - w * 0.2, 128 - h), (cx + w, 128 - 8 * s), (cx + w * 0.2, 128 + h)])
    return finish(im, 8)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in (
        ("R01", "FxTex_RankSigil", rank_sigil),
        ("R02", "FxTex_ScrollRibbon", scroll_ribbon),
        ("R03", "FxTex_AntSilhouette", ant_silhouette),
        ("R03", "FxTex_MandibleCrescent", mandible_crescent),
        ("R04", "FxTex_ThreeEyes", three_eyes),
    ):
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
