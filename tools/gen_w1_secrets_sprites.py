#!/usr/bin/env python3
"""Sprites of the W1 Secret dice VFX (S03 Revenant, S04 Sanguine): 256 px white on alpha, tinted at run time.

  python tools/gen_w1_secrets_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/S03/FxTex_ShadowHand.png, S04/FxTex_OathBlade.png, S04/FxTex_CrossSwords.png.
OathBlade: long axis horizontal, point right (same convention as FxTex_Spike, so VelocityParallel works).
ShadowHand: wrist at the bottom, fingers up (a hand rising out of a rune circle). Plain silhouettes, no text.
Manifest: docs/DICE_VFX_W1_SECRETS_TEXTURES.md. Not uploaded here (an uploader does that, group 33284082).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def poly(d, pts, a=255):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, a))


def rrect(d, x0, y0, x1, y1, r):
    d.rounded_rectangle([x0 * SS, y0 * SS, x1 * SS, y1 * SS], radius=r * SS, fill=(255, 255, 255, 255))


def finish(im, glow):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def shadow_hand():
    """Open hand, claw-like: palm, four tapering fingers (centre two tallest), an angled thumb, a tapering wrist."""
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(100, 256), (110, 190), (150, 190), (160, 256)])             # wrist
    rrect(d, 84, 120, 176, 200, 14)                                         # palm
    for x0, top in ((86, 52), (108, 28), (130, 22), (152, 46)):             # four fingers, claw tips
        poly(d, [(x0, 130), (x0 + 20, 130), (x0 + 16, top + 14), (x0 + 10, top), (x0 + 4, top + 14)])
    poly(d, [(86, 168), (86, 140), (56, 118), (40, 100), (36, 122), (60, 160)])  # thumb
    return finish(im, 4)


def sword_pts(cx, cy, length, ang, blade_w=8, guard=26):
    """A sword along direction ang (radians, point at +): returns (blade, guard, grip, pommel) polygons around (cx, cy)."""
    ux, uy = math.cos(ang), math.sin(ang)
    px, py = -uy, ux
    def P(t, s):
        return (cx + ux * t + px * s, cy + uy * t + py * s)
    h = length / 2
    blade = [P(-h * 0.1, -blade_w), P(h * 0.8, -blade_w * 0.8), P(h, 0), P(h * 0.8, blade_w * 0.8), P(-h * 0.1, blade_w)]
    guard_p = [P(-h * 0.1 - 5, -guard), P(-h * 0.1 + 5, -guard), P(-h * 0.1 + 5, guard), P(-h * 0.1 - 5, guard)]
    grip = [P(-h * 0.6, -4), P(-h * 0.1 - 5, -4), P(-h * 0.1 - 5, 4), P(-h * 0.6, 4)]
    pommel = [P(-h * 0.6 - 10, 0), P(-h * 0.6, -9), P(-h * 0.6, 9)]
    return blade, guard_p, grip, pommel


def oath_blade():
    """One thin sword, point right, pommel left, crossguard a quarter in; reads as a streak when stretched."""
    im = canvas(); d = ImageDraw.Draw(im)
    for part in sword_pts(128, 128, 236, 0.0, blade_w=9, guard=24):
        poly(d, part)
    return finish(im, 4)


def cross_swords():
    """Two swords crossed in an X, points up (a duel mark)."""
    im = canvas(); d = ImageDraw.Draw(im)
    for ang in (math.radians(-55), math.radians(-125)):
        for part in sword_pts(128, 128, 230, ang, blade_w=9, guard=24):
            poly(d, part)
    return finish(im, 5)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in (
        ("S03", "FxTex_ShadowHand", shadow_hand),
        ("S04", "FxTex_OathBlade", oath_blade),
        ("S04", "FxTex_CrossSwords", cross_swords),
    ):
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
