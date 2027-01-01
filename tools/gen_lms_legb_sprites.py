#!/usr/bin/env python3
"""Sprites of the LEG_B dice VFX (L05 Gigabot, L06 Phantom, L07 Sealcube, L08 Arbiter): 256 px white on alpha, tinted at run time.

  python tools/gen_lms_legb_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/L05/FxTex_RadarSweep.png, FxTex_GearPair.png; L06/FxTex_GhostCube.png; L07/FxTex_CubeWire.png, FxTex_SealTag.png,
FxTex_GridLattice.png; L08/FxTex_SpokeWheel.png. Uploaded to group 33284082 (Assets/UI/vfx/dice/UPLOADS.json).
"""
import math, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4
C = N / 2


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def pts(p):
    return [(x * SS, y * SS) for x, y in p]


def line(d, a, b, w, al=255):
    d.line(pts([a, b]), fill=(255, 255, 255, al), width=int(w * SS))


def disc(d, cx, cy, r, fill=(255, 255, 255, 255)):
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=fill)


def finish(im, glow=0.0):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def radar_sweep():
    """Pie wedge fading away behind a bright leading edge (points right), a thin rim arc and a hub dot: a radar scan."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    dx, dy = x - C, y - C
    r = np.hypot(dx, dy)
    th = np.degrees(np.arctan2(dy, dx))  # 0 = right, negative = up
    span = 62.0
    behind = -th  # degrees behind the leading edge when th in [-span, 0]
    wedge = np.where((th <= 0) & (th >= -span), 1 - behind / span, 0) ** 1.6
    wedge *= np.clip(1 - r / 124, 0, 1) ** 0.5 * (r < 122)
    lead = np.where((np.abs(th) < 1.6) & (r < 122), 1.0, 0.0)
    rim = np.where((np.abs(r - 120) < 2.0) & (th <= 0) & (th >= -span), 0.9, 0.0)
    faint = np.where(np.abs(r - 120) < 1.0, 0.25, 0.0) + np.where(np.abs(r - 70) < 0.8, 0.15, 0.0)
    hub = np.where(r < 7, 1.0, 0.0)
    a = np.clip(np.maximum.reduce([wedge * 0.85, lead, rim, faint, hub]), 0, 1)
    im = np.zeros((N, N, 4), np.uint8)
    im[..., :3] = 255
    im[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(im, "RGBA").filter(ImageFilter.GaussianBlur(0.6))


def gear(d, cx, cy, r, teeth, hole, phase=0.0):
    p = []
    n = teeth * 4
    for i in range(n):
        a = phase + i * math.tau / n
        rr = r * (1.0 if i % 4 in (0, 1) else 0.8)
        p.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d.polygon(pts(p), fill=(255, 255, 255, 255))
    disc(d, cx, cy, hole, (0, 0, 0, 0))
    disc(d, cx, cy, hole * 0.35)


def gear_pair():
    """Two interlocking gears (a big one low left, a smaller one upper right): the mech clanks into place."""
    im = canvas(); d = ImageDraw.Draw(im)
    gear(d, 92, 150, 78, 12, 26, 0.0)
    gear(d, 184, 84, 52, 8, 17, math.pi / 8 + 0.18)
    return finish(im, 3)


def iso(cx, cy, s):
    t = (cx, cy - s)
    ur = (cx + s * 0.866, cy - s / 2)
    lr = (cx + s * 0.866, cy + s / 2)
    b = (cx, cy + s)
    ll = (cx - s * 0.866, cy + s / 2)
    ul = (cx - s * 0.866, cy - s / 2)
    m = (cx, cy)
    return t, ur, lr, b, ll, ul, m


def ghost_cube():
    """A soft translucent cube: pale faces, edge lines, a faint inner cross (reads as a ghost copy of a die)."""
    im = canvas(); d = ImageDraw.Draw(im)
    t, ur, lr, b, ll, ul, m = iso(C, C, 100)
    d.polygon(pts([t, ur, m, ul]), fill=(255, 255, 255, 70))
    d.polygon(pts([ul, m, b, ll]), fill=(255, 255, 255, 38))
    d.polygon(pts([m, ur, lr, b]), fill=(255, 255, 255, 22))
    for a, c in [(t, ur), (ur, lr), (lr, b), (b, ll), (ll, ul), (ul, t)]:
        line(d, a, c, 5, 235)
    for c in (ul, ur, b):
        line(d, m, c, 3, 120)
    return finish(im, 4).filter(ImageFilter.GaussianBlur(0.8))


def cube_wire():
    """Crisp wire cube: bright outer hexagon, thinner back edges, bright corner studs (a sealing cage)."""
    im = canvas(); d = ImageDraw.Draw(im)
    t, ur, lr, b, ll, ul, m = iso(C, C, 110)
    for a, c in [(t, ur), (ur, lr), (lr, b), (b, ll), (ll, ul), (ul, t)]:
        line(d, a, c, 4.5)
    for c in (ul, ur, b):
        line(d, m, c, 2.2, 150)
    for c in (t, ur, lr, b, ll, ul):
        disc(d, c[0], c[1], 8)
    disc(d, m[0], m[1], 5, (255, 255, 255, 160))
    return finish(im, 2.5)


def seal_tag():
    """Upright paper strip with a swallow-tail bottom, a ringed seal mark and two cross ticks (an ofuda-style tag)."""
    im = canvas(); d = ImageDraw.Draw(im)
    x0, x1, y0, y1 = 84, 172, 10, 246
    body = [(x0, y0), (x1, y0), (x1, y1), (C, y1 - 26), (x0, y1)]
    d.polygon(pts(body), fill=(255, 255, 255, 200))
    cy = 92
    disc(d, C, cy, 30, (0, 0, 0, 0))
    d.ellipse([(C - 30) * SS, (cy - 30) * SS, (C + 30) * SS, (cy + 30) * SS], outline=(255, 255, 255, 255), width=4 * SS)
    line(d, (C - 14, cy - 14), (C + 14, cy + 14), 5)
    line(d, (C - 14, cy + 14), (C + 14, cy - 14), 5)
    for y in (150, 176, 202):
        line(d, (C - 22, y), (C + 22, y), 5, 0)
        d.line([(C - 22) * SS, y * SS, (C + 22) * SS, y * SS], fill=(0, 0, 0, 0), width=4 * SS)
    d.rectangle([x0 * SS, y0 * SS, x1 * SS, (y0 + 10) * SS], fill=(255, 255, 255, 255))
    return finish(im, 2)


def grid_lattice():
    """Flat square lattice (6 x 6 cells) with a heavy border and corner brackets: a seal grid laid on the ground."""
    im = canvas(); d = ImageDraw.Draw(im)
    a, b = 20, 236
    for i in range(7):
        v = a + (b - a) * i / 6
        w = 5 if i in (0, 6) else 2.6
        line(d, (v, a), (v, b), w, 255 if i in (0, 6) else 170)
        line(d, (a, v), (b, v), w, 255 if i in (0, 6) else 170)
    for cx, cy in [(a, a), (b, a), (a, b), (b, b)]:
        disc(d, cx, cy, 11)
    return finish(im, 2.5)


def spoke_wheel():
    """Eight-handled wheel: rim ring, hub ring, eight spokes whose handles stick out past the rim as knobs."""
    im = canvas(); d = ImageDraw.Draw(im)
    for r, w in ((92, 9), (30, 7)):
        d.ellipse([(C - r) * SS, (C - r) * SS, (C + r) * SS, (C + r) * SS], outline=(255, 255, 255, 255), width=w * SS)
    for i in range(8):
        a = i * math.tau / 8
        ca, sa = math.cos(a), math.sin(a)
        line(d, (C + 30 * ca, C + 30 * sa), (C + 112 * ca, C + 112 * sa), 8)
        disc(d, C + 117 * ca, C + 117 * sa, 11)
    disc(d, C, C, 12)
    return finish(im, 2.5)


JOBS = {
    "L05": [("RadarSweep", radar_sweep), ("GearPair", gear_pair)],
    "L06": [("GhostCube", ghost_cube)],
    "L07": [("CubeWire", cube_wire), ("SealTag", seal_tag), ("GridLattice", grid_lattice)],
    "L08": [("SpokeWheel", spoke_wheel)],
}

if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "Assets/UI/vfx/dice"
    for die, items in JOBS.items():
        (out / die).mkdir(parents=True, exist_ok=True)
        for name, fn in items:
            fn().save(out / die / f"FxTex_{name}.png")
            print("wrote", die, name)
