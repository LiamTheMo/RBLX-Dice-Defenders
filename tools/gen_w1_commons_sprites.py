#!/usr/bin/env python3
"""Sprites of the W1 Common dice VFX (C01 Manacite, C02 Flurry): 256 px white on alpha, tinted at run time by colour ramps.

  python tools/gen_w1_commons_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/C01/FxTex_ManaMote.png, <outdir>/C02/FxTex_SpeedChevron.png, <outdir>/C02/FxTex_DaggerGhost.png.
Long axis horizontal, head to the right (same convention as FxTex_Spike / FxTex_R03_Lance, so VelocityParallel works).
Manifest: docs/DICE_VFX_W1_COMMONS_TEXTURES.md. Not uploaded here (an uploader does that, group 33284082).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def poly(d, pts, a=255):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, a))


def finish(im, glow):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def mana_mote():
    """Soft diamond: a faceted core with a hot centre and a soft halo."""
    im = canvas(); d = ImageDraw.Draw(im)
    c = N / 2
    poly(d, [(c, c - 70), (c + 44, c), (c, c + 70), (c - 44, c)], 255)
    poly(d, [(c, c - 34), (c + 20, c), (c, c + 34), (c - 20, c)], 255)
    out = finish(im, 14)
    halo = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    px = halo.load()
    for y in range(N):
        for x in range(N):
            r = math.hypot(x - c, y - c) / 118
            if r < 1:
                px[x, y] = (255, 255, 255, int(70 * (1 - r) ** 2))
    return Image.alpha_composite(halo, out)


def speed_chevron():
    """Flat '>' chevron (two stacked arrowheads read as speed), head right."""
    im = canvas(); d = ImageDraw.Draw(im)
    for dx in (0, 58):
        poly(d, [(52 + dx, 58), (96 + dx, 58), (150 + dx, 128), (96 + dx, 198), (52 + dx, 198), (106 + dx, 128)])
    return finish(im, 4)


def dagger_ghost():
    """Flat blade silhouette: pointed blade, small crossguard, short grip; tip to the right."""
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(100, 112), (236, 128), (100, 144)])  # blade
    poly(d, [(84, 92), (100, 92), (100, 164), (84, 164)])  # guard
    poly(d, [(26, 119), (84, 119), (84, 137), (26, 137)])  # grip
    poly(d, [(14, 114), (26, 114), (26, 142), (14, 142)])  # pommel
    return finish(im, 6)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in (("C01", "FxTex_ManaMote", mana_mote), ("C02", "FxTex_SpeedChevron", speed_chevron), ("C02", "FxTex_DaggerGhost", dagger_ghost)):
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
