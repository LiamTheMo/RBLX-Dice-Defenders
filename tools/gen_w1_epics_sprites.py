#!/usr/bin/env python3
"""Sprites of the W1 Epic / Legendary dice VFX (E01 Umbra, E02 Effigy, L01 Carapax): 256 px white on alpha, tinted at run time.

  python tools/gen_w1_epics_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/E01/FxTex_DiamondSigil.png, E02/FxTex_KneelChevron.png, L01/FxTex_WingRibbon.png, L01/FxTex_DevourOrb.png.
WingRibbon: long axis horizontal, head right (same convention as FxTex_Spike, so VelocityParallel works).
Manifest: docs/DICE_VFX_W1_EPICS_TEXTURES.md. Not uploaded here (an uploader does that, group 33284082).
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


def diamond(c, r):
    return [(c, c - r), (c + r, c), (c, c + r), (c - r, c)]


def diamond_sigil():
    """Mirror and shadow: an outer diamond outline, a second one offset behind it, a solid core diamond."""
    im = canvas(); d = ImageDraw.Draw(im)
    c = N / 2
    poly(d, diamond(c, 118)); cut(d, diamond(c, 100))      # outer outline
    poly(d, diamond(c, 78)); cut(d, diamond(c, 66))        # inner outline
    poly(d, diamond(c, 34))                                # core
    return finish(im, 5)


def kneel_chevron():
    """Two stacked downward chevrons (a forced kneel), flat."""
    im = canvas(); d = ImageDraw.Draw(im)
    for dy in (0, 76):
        poly(d, [(40, 50 + dy), (88, 50 + dy), (128, 100 + dy), (168, 50 + dy), (216, 50 + dy), (128, 156 + dy)])
    return finish(im, 4)


def wing_ribbon():
    """A swept insect-wing ribbon: broad rounded tail on the left narrowing to a point on the right, with two vein cuts."""
    im = canvas(); d = ImageDraw.Draw(im)
    top = [(14, 128 - 4), (44, 92), (96, 72), (160, 82), (214, 112), (244, 128)]
    bot = [(244, 128), (214, 138), (160, 150), (96, 156), (44, 150), (14, 132)]
    poly(d, top + bot)
    for x0 in (90, 140):
        cut(d, [(x0, 124), (x0 + 70, 124), (x0 + 70, 129), (x0, 129)])
    return finish(im, 5)


def devour_orb():
    """Orb: hot solid core, thin ring, soft halo (a swallowed light)."""
    im = canvas(); d = ImageDraw.Draw(im)
    c = N / 2
    r1, r2 = 66, 58
    d.ellipse([(c - r1) * SS, (c - r1) * SS, (c + r1) * SS, (c + r1) * SS], fill=(255, 255, 255, 220))
    d.ellipse([(c - r2) * SS, (c - r2) * SS, (c + r2) * SS, (c + r2) * SS], fill=(0, 0, 0, 0))
    d.ellipse([(c - 40) * SS, (c - 40) * SS, (c + 40) * SS, (c + 40) * SS], fill=(255, 255, 255, 255))
    out = finish(im, 10)
    halo = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    px = halo.load()
    for y in range(N):
        for x in range(N):
            r = math.hypot(x - c, y - c) / 120
            if r < 1:
                px[x, y] = (255, 255, 255, int(80 * (1 - r) ** 2))
    return Image.alpha_composite(halo, out)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in (
        ("E01", "FxTex_DiamondSigil", diamond_sigil),
        ("E02", "FxTex_KneelChevron", kneel_chevron),
        ("L01", "FxTex_WingRibbon", wing_ribbon),
        ("L01", "FxTex_DevourOrb", devour_orb),
    ):
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
