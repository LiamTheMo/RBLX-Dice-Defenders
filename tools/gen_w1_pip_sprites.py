#!/usr/bin/env python3
"""Pip-tier accent sprites of the 17 World 1 dice (docs/DICE_PIP_VISUALS.md): 256 px white on alpha, tinted at run time.

  python tools/gen_w1_pip_sprites.py [outdir]      default Assets/UI/vfx/dice/pips
Writes <outdir>/FxTex_Pip<Name>.png, one motif per die (shard, wind arcs, claw rake, fang drops, sight ticks, rank chevrons, coin star,
honeycomb, triple fang arcs, eclipse crescent, eye glyph, snowflake, scute plates, flame spears, feather fan, soul wisp, blood blade).
Uploaded by hand to group 33284082 as Image (Assets/UI/vfx/dice/UPLOADS.json).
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


def ring(d, r_out, r_in, a=255, cx=C, cy=C):
    d.ellipse([(cx - r_out) * SS, (cy - r_out) * SS, (cx + r_out) * SS, (cy + r_out) * SS], outline=(255, 255, 255, a), width=int((r_out - r_in) * SS))


def arc(d, r, w, a0, a1, cx=C, cy=C):
    d.arc([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], a0, a1, fill=(255, 255, 255, 255), width=int(w * SS))


def rot(pts, deg, cx=C, cy=C):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


def finish(im, glow=5):
    im = im.resize((N, N), Image.LANCZOS)
    g = im.filter(ImageFilter.GaussianBlur(glow))
    g.putalpha(g.split()[3].point(lambda v: int(v * 0.55)))
    return Image.alpha_composite(g, im)


def shard():  # C01: three upright mana crystals
    im = canvas(); d = ImageDraw.Draw(im)
    for cx, w, h, base in [(C, 34, 190, 232), (C - 62, 24, 120, 232), (C + 62, 24, 140, 232)]:
        top = base - h
        poly(d, [(cx, top), (cx + w, base - h * 0.62), (cx + w * 0.7, base), (cx - w * 0.7, base), (cx - w, base - h * 0.62)])
        cut(d, [(cx, top + 14), (cx + 3, base - 12), (cx - 3, base - 12)])
    return finish(im)


def windarcs():  # C02: three nested wind swooshes
    im = canvas(); d = ImageDraw.Draw(im)
    for r, w, a0, a1 in [(96, 14, 200, 330), (70, 12, 150, 290), (44, 10, 220, 340)]:
        arc(d, r, w, a0, a1)
    return finish(im)


def rake():  # C03: three claw slashes
    im = canvas(); d = ImageDraw.Draw(im)
    for off in (-52, 0, 52):
        poly(d, rot([(C + off - 7, 20), (C + off + 9, 20), (C + off + 3, 236), (C + off - 3, 236)], -18))
        poly(d, rot([(C + off - 3, 20), (C + off + 9, 20), (C + off + 4, 236), (C + off - 1, 236)], -18))
    return finish(im)


def fangdrops():  # C04: two fangs with venom drops
    im = canvas(); d = ImageDraw.Draw(im)
    for sx in (-1, 1):
        cx = C + sx * 58
        poly(d, [(cx - 40, 24), (cx + 40, 24), (cx + 30, 110), (cx + sx * 6, 168), (cx - 30, 110)])
        poly(d, [(cx + sx * 6, 184), (cx + sx * 6 - 14, 214), (cx + sx * 6 + 14, 214)])
        disc(d, cx + sx * 6, 220, 15)
    return finish(im)


def sightticks():  # C05: sight ring with four ticks and a centre dot
    im = canvas(); d = ImageDraw.Draw(im)
    ring(d, 84, 70)
    for a in (0, 90, 180, 270):
        poly(d, rot([(C - 8, 14), (C + 8, 14), (C + 5, 86), (C - 5, 86)], a))
    disc(d, C, C, 12)
    return finish(im)


def chevrons():  # R01: three stacked rank chevrons
    im = canvas(); d = ImageDraw.Draw(im)
    for i in range(3):
        y = 60 + i * 56
        poly(d, [(C - 96, y), (C, y - 44), (C + 96, y), (C + 96, y + 22), (C, y - 22), (C - 96, y + 22)])
    return finish(im)


def coinstar():  # R02: coin with a star cut-out and rim ticks
    im = canvas(); d = ImageDraw.Draw(im)
    disc(d, C, C, 100)
    hole(d, C, C, 84)
    star = []
    for i in range(10):
        r = 62 if i % 2 == 0 else 26
        a = math.radians(-90 + i * 36)
        star.append((C + r * math.cos(a), C + r * math.sin(a)))
    poly(d, star)
    return finish(im)


def honeycomb():  # R03: seven hex cells
    im = canvas(); d = ImageDraw.Draw(im)
    r = 38
    cells = [(0, 0)] + [(math.cos(math.radians(60 * i + 30)) * 68, math.sin(math.radians(60 * i + 30)) * 68) for i in range(6)]
    for dx, dy in cells:
        hexp = [(C + dx + r * math.cos(math.radians(60 * k)), C + dy + r * math.sin(math.radians(60 * k))) for k in range(6)]
        poly(d, hexp)
        inner = [(C + dx + (r - 9) * math.cos(math.radians(60 * k)), C + dy + (r - 9) * math.sin(math.radians(60 * k))) for k in range(6)]
        cut(d, inner)
    return finish(im)


def triplebite():  # R04: three fang crescents around a gap
    im = canvas(); d = ImageDraw.Draw(im)
    for a in (-90, 30, 150):
        arc(d, 92, 22, a - 38, a + 38)
        tip = rot([(C, C - 92), (C - 16, C - 62), (C + 16, C - 62)], a + 90 - 90)
        poly(d, rot([(C - 14, C - 70), (C + 14, C - 70), (C, C - 28)], a + 90))
    return finish(im)


def eclipse():  # E01: crescent over a ring
    im = canvas(); d = ImageDraw.Draw(im)
    disc(d, C, C, 96)
    hole(d, C + 38, C - 8, 84)
    ring(d, 112, 106, 160)
    return finish(im)


def eyeglyph():  # E02: triangle with an eye
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(C, 18), (C + 108, 218), (C - 108, 218)])
    cut(d, [(C, 56), (C + 76, 198), (C - 76, 198)])
    poly(d, [(C - 52, 150), (C, 112), (C + 52, 150), (C, 188)])
    hole(d, C, 150, 14)
    disc(d, C, 150, 7)
    return finish(im)


def snowflake():  # E03: six-arm snowflake
    im = canvas(); d = ImageDraw.Draw(im)
    for k in range(6):
        a = k * 60
        poly(d, rot([(C - 7, C - 110), (C + 7, C - 110), (C + 7, C), (C - 7, C)], a))
        poly(d, rot([(C, C - 84), (C + 36, C - 118), (C + 28, C - 126), (C, C - 100), (C - 28, C - 126), (C - 36, C - 118)], a))
    disc(d, C, C, 20)
    return finish(im)


def scutes():  # L01: three overlapping shield plates
    im = canvas(); d = ImageDraw.Draw(im)
    for dx, dy in [(-46, 30), (46, 30), (0, -40)]:
        pts = [(C + dx - 50, 60 + dy + 100), (C + dx - 50, 60 + dy + 30), (C + dx, 60 + dy - 20), (C + dx + 50, 60 + dy + 30), (C + dx + 50, 60 + dy + 100), (C + dx, 60 + dy + 150)]
        poly(d, pts)
        cut(d, [(x * 0.82 + C * 0.18 * 0 + (C + dx) * 0.18, y * 0.82 + (60 + dy + 65) * 0.18) for x, y in pts])
    return finish(im)


def spears():  # L02: three upright flame spears
    im = canvas(); d = ImageDraw.Draw(im)
    for cx, h in [(C, 220), (C - 64, 150), (C + 64, 150)]:
        poly(d, [(cx, 236 - h), (cx + 24, 236 - h * 0.35), (cx + 10, 236), (cx - 10, 236), (cx - 24, 236 - h * 0.35)])
    return finish(im)


def feathers():  # M01: fan of three spiked feathers
    im = canvas(); d = ImageDraw.Draw(im)
    for a, L in [(-38, 160), (0, 200), (38, 160)]:
        pts = [(C, 232), (C - 22, 232 - L * 0.5), (C - 12, 232 - L * 0.68), (C, 232 - L), (C + 12, 232 - L * 0.68), (C + 22, 232 - L * 0.5)]
        poly(d, rot(pts, a, C, 232))
    return finish(im)


def wisp():  # S03: soul wisp with a curled tail
    im = canvas(); d = ImageDraw.Draw(im)
    disc(d, C, 84, 52)
    poly(d, [(C - 46, 96), (C + 46, 96), (C + 10, 244), (C - 10, 244)])
    poly(d, [(C + 30, 150), (C + 90, 130), (C + 100, 160), (C + 40, 190)])
    hole(d, C - 18, 80, 11)
    hole(d, C + 18, 80, 11)
    return finish(im)


def bloodblade():  # S04: sword cross with a blood drop
    im = canvas(); d = ImageDraw.Draw(im)
    poly(d, [(C, 8), (C + 18, 40), (C + 12, 170), (C - 12, 170), (C - 18, 40)])
    poly(d, [(C - 70, 150), (C + 70, 150), (C + 60, 172), (C - 60, 172)])
    poly(d, [(C - 8, 172), (C + 8, 172), (C + 8, 214), (C - 8, 214)])
    disc(d, C, 226, 14)
    disc(d, C, 118, 11, 0)
    cut(d, [(C, 58), (C + 7, 90), (C, 112), (C - 7, 90)])
    return finish(im)


SPRITES = {
    "PipShard": shard, "PipWindArcs": windarcs, "PipRake": rake, "PipFangDrops": fangdrops, "PipSightTicks": sightticks,
    "PipChevrons": chevrons, "PipCoinStar": coinstar, "PipHoneycomb": honeycomb, "PipTripleBite": triplebite,
    "PipEclipse": eclipse, "PipEyeGlyph": eyeglyph, "PipSnowflake": snowflake, "PipScutes": scutes, "PipSpears": spears,
    "PipFeathers": feathers, "PipWisp": wisp, "PipBloodBlade": bloodblade,
}

if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "Assets/UI/vfx/dice/pips"
    out.mkdir(parents=True, exist_ok=True)
    for name, fn in SPRITES.items():
        fn().save(out / f"FxTex_{name}.png")
    print(len(SPRITES), "sprites ->", out)
