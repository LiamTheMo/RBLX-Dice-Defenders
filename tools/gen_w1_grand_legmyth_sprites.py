#!/usr/bin/env python3
"""Sprites of the W1 grand per-ability VFX of M01 Dreadwing, L02 Warchant, L01 Carapax: 256 px white on alpha, tinted at run time.

  python tools/gen_w1_grand_legmyth_sprites.py [outdir]      default Assets/UI/vfx/dice
Writes <outdir>/M01/FxTex_FlameCrown.png, M01/FxTex_DreadSpikeRing.png, L02/FxTex_WarChantRing.png, L02/FxTex_HellPillar.png,
L01/FxTex_SwarmDisc.png, L01/FxTex_ShellScales.png. Uploaded by hand to group 33284082 (Assets/UI/vfx/dice/UPLOADS.json).
"""
import math, random, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N, SS = 256, 4
C = N / 2


def canvas():
    return Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))


def poly(d, pts, a=255):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, a))


def cut(d, pts):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(0, 0, 0, 0))


def disc(d, cx, cy, r, fill=(255, 255, 255, 255)):
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=fill)


def ring(d, r_out, r_in, a=255):
    d.ellipse([(C - r_out) * SS, (C - r_out) * SS, (C + r_out) * SS, (C + r_out) * SS], outline=(255, 255, 255, a), width=int((r_out - r_in) * SS))


def finish(im, glow):
    im = im.resize((N, N), Image.LANCZOS)
    if glow:
        g = im.filter(ImageFilter.GaussianBlur(glow))
        g.putalpha(g.split()[3].point(lambda v: int(v * 0.6)))
        im = Image.alpha_composite(g, im)
    return im


def tongue(d, cx, base, h, w, lean, ripple=0.12):
    left, right = [], []
    for s in range(0, 25):
        t = s / 24
        y = base - t * h
        wob = lean * math.sin(t * math.pi * 1.5)
        half = w * (1 - t) ** 0.85 * (1 + ripple * math.sin(t * 9))
        left.append((cx + wob - half, y)); right.append((cx + wob + half, y))
    poly(d, left + right[::-1])


def flame_crown():
    """Seven upright flame tongues (tall in the middle, short at the ends) on a curved base band: a floating crown."""
    im = canvas(); d = ImageDraw.Draw(im)
    heights = [86, 120, 158, 196, 158, 120, 86]
    for i, h in enumerate(heights):
        cx = 34 + i * 31.3
        base = 196 + 14 * math.sin((i / 6) * math.pi) * -1 + 10
        tongue(d, cx, base, h, 17 if i == 3 else 14, (i - 3) * 2.2)
    band = [(26 + t * 204, 200 + 14 * math.sin(t * math.pi) * -0.0 + 12 * (1 - math.sin(t * math.pi))) for t in [s / 30 for s in range(31)]]
    poly(d, band + [(x, y + 20) for x, y in band[::-1]])
    for i in range(7):
        cx = 34 + i * 31.3
        disc(d, cx, 210, 5, (0, 0, 0, 0))
    return finish(im, 5)


def dread_spike_ring():
    """A thin outer ring and twelve long thorns pointing at the centre (a clamp): reads as shackles closing in."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 122, 112)
    for i in range(12):
        a = i * math.tau / 12
        ca, sa = math.cos(a), math.sin(a)
        tip = (C + 56 * ca, C + 56 * sa)
        bl = (C + 111 * math.cos(a - 0.11), C + 111 * math.sin(a - 0.11))
        br = (C + 111 * math.cos(a + 0.11), C + 111 * math.sin(a + 0.11))
        poly(d, [bl, tip, br])
    ring(d, 84, 80, 190)
    return finish(im, 4)


def war_chant_ring():
    """Two concentric bands: twelve notched ticks on the outer rim, six triangular war-glyphs in the channel, a thin inner ring."""
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 124, 118)
    for i in range(24):
        a = i * math.tau / 24
        r0, r1 = (100, 118) if i % 2 == 0 else (108, 118)
        poly(d, [(C + r0 * math.cos(a - 0.035), C + r0 * math.sin(a - 0.035)), (C + r1 * math.cos(a - 0.035), C + r1 * math.sin(a - 0.035)),
                 (C + r1 * math.cos(a + 0.035), C + r1 * math.sin(a + 0.035)), (C + r0 * math.cos(a + 0.035), C + r0 * math.sin(a + 0.035))])
    ring(d, 96, 90)
    for i in range(6):
        a = i * math.tau / 6 + math.pi / 6
        pts = []
        for k, rr in enumerate((84, 56, 56)):
            aa = a + (0, -0.16, 0.16)[k]
            pts.append((C + rr * math.cos(aa), C + rr * math.sin(aa)))
        poly(d, pts)
        disc(d, C + 70 * math.cos(a), C + 70 * math.sin(a), 4, (0, 0, 0, 0))
    ring(d, 40, 34, 200)
    return finish(im, 3)


def hell_pillar():
    """A tall tapered fire column (broad base, ragged flicker edges, two short side licks): a flame pillar billboard."""
    im = canvas(); d = ImageDraw.Draw(im)
    random.seed(7)
    left, right = [], []
    for s in range(0, 61):
        t = s / 60
        y = 248 - t * 240
        half = 62 * (1 - t) ** 0.6 * (0.55 + 0.45 * min(1, t * 8)) * (1 + 0.14 * math.sin(t * 20) + 0.06 * math.sin(t * 47))
        wob = 14 * math.sin(t * 6.5) * t
        left.append((C + wob - half, y)); right.append((C + wob + half, y))
    poly(d, left + right[::-1])
    tongue(d, C - 70, 236, 120, 22, -10)
    tongue(d, C + 72, 236, 100, 20, 9)
    cut(d, [(C - 6, 230), (C + 6, 230), (C + 4, 150), (C - 3, 120), (C - 8, 160)])
    return finish(im, 6)


def swarm_disc():
    """A void-centred disc of ~70 tiny beetle silhouettes on a loose spiral (the swarm seen from above)."""
    im = canvas(); d = ImageDraw.Draw(im)
    random.seed(3)
    n = 72
    for i in range(n):
        t = i / n
        r = 34 + t * 88
        a = t * math.tau * 3.1 + random.uniform(-0.12, 0.12)
        x, y = C + r * math.cos(a), C + r * math.sin(a)
        s = 7 + t * 4
        rot = a + math.pi / 2 + random.uniform(-0.5, 0.5)
        ca, sa = math.cos(rot), math.sin(rot)
        body = [(x + ca * px - sa * py, y + sa * px + ca * py) for px, py in [(-s * .55, -s * .8), (s * .55, -s * .8), (s * .7, s * .3), (0, s), (-s * .7, s * .3)]]
        poly(d, body)
        poly(d, [(x + ca * -s * .3 - sa * -s * 1.0, y + sa * -s * .3 + ca * -s * 1.0), (x + ca * s * .3 - sa * -s * 1.0, y + sa * s * .3 + ca * -s * 1.0),
                 (x + ca * 0 - sa * -s * 1.5, y + sa * 0 + ca * -s * 1.5)])
        cut(d, [(x + ca * -0.4 - sa * -s * .7, y + sa * -0.4 + ca * -s * .7), (x + ca * 0.4 - sa * -s * .7, y + sa * 0.4 + ca * -s * .7),
                (x + ca * 0.4 - sa * s * .8, y + sa * 0.4 + ca * s * .8), (x + ca * -0.4 - sa * s * .8, y + sa * -0.4 + ca * s * .8)])
    ring(d, 128, 126, 140)
    return finish(im, 2)


def shell_scales():
    """Two rings of overlapping rounded scale plates (carapace shingles) round a hollow centre."""
    im = canvas(); d = ImageDraw.Draw(im)
    for r, n, sz in ((100, 14, 26), (66, 9, 22)):
        for i in range(n):
            a = i * math.tau / n + (0.0 if r > 80 else math.pi / n)
            x, y = C + r * math.cos(a), C + r * math.sin(a)
            disc(d, x, y, sz)
            disc(d, x, y, sz - 4, (0, 0, 0, 0))
            disc(d, x, y, sz - 8)
    ring(d, 36, 30, 220)
    return finish(im, 3)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in (
        ("M01", "FxTex_FlameCrown", flame_crown),
        ("M01", "FxTex_DreadSpikeRing", dread_spike_ring),
        ("L02", "FxTex_WarChantRing", war_chant_ring),
        ("L02", "FxTex_HellPillar", hell_pillar),
        ("L01", "FxTex_SwarmDisc", swarm_disc),
        ("L01", "FxTex_ShellScales", shell_scales),
    ):
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
