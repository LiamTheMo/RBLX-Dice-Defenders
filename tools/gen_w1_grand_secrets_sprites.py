#!/usr/bin/env python3
"""Grand-secret sprites (S04 Sanguine, S03 Revenant): 256 px white on alpha, tinted at run time.

  python tools/gen_w1_grand_secrets_sprites.py [outdir]      default Assets/UI/vfx/dice
S04: BladeRose (8 swords ring, points in), BloodBead (teardrop), CounterX (thin parry X), BladeFan (5 swords fan, points up),
     DuelBrackets (four corner brackets), SpinBlade (sword with two motion arcs, point right).
S03: ShadowSoldier (spear figure silhouette, light-made), SoulWisp (ghost flame, tail down), ShackleCuff (open shackle + link),
     FearEye (eye with a down tear and cracks), ReaperSkull (skull), SoulSpiral (three-arm spiral of dots).
Plain silhouettes, no text. Uploaded by hand to group 33284082 (ids in Assets/UI/vfx/dice/UPLOADS.json).
"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw
from gen_w1_secrets_sprites import canvas, poly, rrect, finish, sword_pts, SS

C = 128


def ell(d, x0, y0, x1, y1, a=255):
    d.ellipse([x0 * SS, y0 * SS, x1 * SS, y1 * SS], fill=(255, 255, 255, a))


def line(d, pts, w):
    d.line([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, 255), width=int(w * SS), joint="curve")


def sword(d, cx, cy, length, ang, bw=8, guard=22):
    for part in sword_pts(cx, cy, length, ang, blade_w=bw, guard=guard):
        poly(d, part)


def blade_rose():
    im = canvas(); d = ImageDraw.Draw(im)
    for i in range(8):  # swords on a ring, points toward the centre
        a = math.radians(i * 45)
        sword(d, C + math.cos(a) * 78, C + math.sin(a) * 78, 100, a + math.pi, bw=7, guard=14)
    return finish(im, 3)


def blood_bead():
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 78, 110, 178, 210, 255)
    poly(d, [(128, 30), (96, 130), (160, 130)])
    return finish(im, 6)


def counter_x():
    im = canvas(); d = ImageDraw.Draw(im)
    for a in (math.radians(45), math.radians(135)):
        ux, uy = math.cos(a), math.sin(a)
        px, py = -uy * 9, ux * 9
        poly(d, [(C - ux * 124, C - uy * 124), (C + px, C + py), (C + ux * 124, C + uy * 124), (C - px, C - py)])
    ell(d, 108, 108, 148, 148)
    return finish(im, 5)


def blade_fan():
    im = canvas(); d = ImageDraw.Draw(im)
    for deg in (-60, -30, 0, 30, 60):  # pommels meet at the bottom, points fan out
        a = math.radians(-90 + deg)
        sword(d, C + math.cos(a) * 70, 220 + math.sin(a) * 70, 150, a, bw=8, guard=16)
    return finish(im, 4)


def duel_brackets():
    im = canvas(); d = ImageDraw.Draw(im)
    for sx in (-1, 1):
        for sy in (-1, 1):
            line(d, [(C + sx * 52, C + sy * 112), (C + sx * 112, C + sy * 112), (C + sx * 112, C + sy * 52)], 12)
    ell(d, 118, 118, 138, 138)
    return finish(im, 4)


def spin_blade():
    im = canvas(); d = ImageDraw.Draw(im)
    sword(d, 150, C, 170, 0.0, bw=9, guard=22)
    for r, a0 in ((56, 140), (88, 150)):  # motion arcs trailing behind the blade
        pts = [(80 + math.cos(math.radians(t)) * r * 0.7, C + math.sin(math.radians(t)) * r) for t in range(a0, a0 + 80, 4)]
        line(d, pts, 7)
    return finish(im, 4)


def shadow_soldier():
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 108, 40, 148, 80)                                       # head
    poly(d, [(96, 84), (160, 84), (172, 170), (150, 170), (128, 130), (106, 170), (84, 170)])   # torso + cloak
    poly(d, [(100, 170), (126, 170), (118, 246), (96, 246)])        # legs
    poly(d, [(130, 170), (156, 170), (160, 246), (138, 246)])
    poly(d, [(172, 16), (180, 16), (188, 60), (176, 250), (168, 250), (170, 60)])   # spear
    poly(d, [(168, 16), (176, 0), (184, 16)])
    return finish(im, 4)


def soul_wisp():
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 84, 40, 172, 128)
    poly(d, [(92, 100), (164, 100), (150, 160), (134, 210), (128, 252), (122, 210), (106, 160)])
    ell(d, 110, 62, 126, 82, 0)                                     # eyes cut-outs via alpha 0 would not erase; kept simple
    return finish(im, 6)


def shackle_cuff():
    im = canvas(); d = ImageDraw.Draw(im)
    pts = [(C + math.cos(math.radians(t)) * 70, 112 + math.sin(math.radians(t)) * 70) for t in range(-40, 221, 5)]
    line(d, pts, 22)                                                 # open C-shaped cuff
    rrect(d, 40, 160, 96, 196, 8); rrect(d, 160, 160, 216, 196, 8)   # lugs
    for i in range(3):                                               # a chain link below
        rrect(d, 108, 190 + i * 24, 148, 214 + i * 24, 10)
    return finish(im, 4)


def fear_eye():
    im = canvas(); d = ImageDraw.Draw(im)
    top = [(10 + 236 * t / 24, 110 - 56 * math.sin(math.pi * t / 24)) for t in range(25)]
    bot = [(10 + 236 * t / 24, 110 + 56 * math.sin(math.pi * t / 24)) for t in range(24, -1, -1)]
    poly(d, top + bot)
    ell(d, 96, 74, 160, 146)
    poly(d, [(122, 170), (134, 170), (128, 246)])                    # tear / crack down
    poly(d, [(40, 150), (28, 190), (46, 176)]); poly(d, [(216, 150), (228, 190), (210, 176)])
    return finish(im, 5)


def reaper_skull():
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 56, 24, 200, 168); rrect(d, 88, 140, 168, 220, 12)
    for x in (104, 124, 144):
        rrect(d, x, 200, x + 12, 236, 3)
    return finish(im, 4)


def soul_spiral():
    im = canvas(); d = ImageDraw.Draw(im)
    for arm in range(3):
        for i in range(26):
            t = i / 25
            a = arm * 2.094 + t * 4.2
            r = 14 + t * 108
            s = 5 + 11 * t
            ell(d, C + math.cos(a) * r - s, C + math.sin(a) * r - s, C + math.cos(a) * r + s, C + math.sin(a) * r + s, int(255 * (0.4 + 0.6 * t)))
    return finish(im, 3)


SPRITES = (
    ("S04", "FxTex_BladeRose", blade_rose), ("S04", "FxTex_BloodBead", blood_bead), ("S04", "FxTex_CounterX", counter_x),
    ("S04", "FxTex_BladeFan", blade_fan), ("S04", "FxTex_DuelBrackets", duel_brackets), ("S04", "FxTex_SpinBlade", spin_blade),
    ("S03", "FxTex_ShadowSoldier", shadow_soldier), ("S03", "FxTex_SoulWisp", soul_wisp), ("S03", "FxTex_ShackleCuff", shackle_cuff),
    ("S03", "FxTex_FearEye", fear_eye), ("S03", "FxTex_ReaperSkull", reaper_skull), ("S03", "FxTex_SoulSpiral", soul_spiral),
)

if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in SPRITES:
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
