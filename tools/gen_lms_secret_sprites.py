#!/usr/bin/env python3
"""Secret identity sprites (S01 Abductor, S02 Ruinshrine, S03 Revenant): 256 px white on alpha, tinted at run time.

  python tools/gen_lms_secret_sprites.py [outdir]      default Assets/UI/vfx/dice
S01: UfoSaucer (side view, rim lights), TractorCone (soft cone, apex up, scan bands), DroneDot (tiny saucer),
     SaucerShadow (soft dark-friendly ellipse), ScanSweep (soft disc with a bright sweep wedge, flat on the ground).
S02: ShrineGate (broken torii gate, hollow centre), CutLines (four thin slash lines), FingerTalisman (five hanging fingers on a rail).
S03: SoldierEyes (six eye pairs on a circle, flat on the ground).
Plain silhouettes, no text. Uploaded to group 33284082 (ids in Assets/UI/vfx/dice/UPLOADS.json).
"""
import math, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from gen_w1_secrets_sprites import canvas, poly, rrect, finish, SS

C = 128


def ell(d, x0, y0, x1, y1, a=255):
    d.ellipse([x0 * SS, y0 * SS, x1 * SS, y1 * SS], fill=(255, 255, 255, a))


def line(d, pts, w, a=255):
    d.line([(x * SS, y * SS) for x, y in pts], fill=(255, 255, 255, a), width=int(w * SS), joint="curve")


def from_alpha(a):
    """float alpha array (0..1, 256x256) -> white RGBA image."""
    im = np.zeros((256, 256, 4), np.uint8)
    im[..., :3] = 255
    im[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(im, "RGBA")


def ufo_saucer():
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 92, 70, 164, 138)                                  # dome
    ell(d, 14, 112, 242, 172)                                 # hull disc
    poly(d, [(60, 160), (196, 160), (170, 196), (86, 196)])   # belly
    for x in (54, 90, 128, 166, 202):                         # rim lights (cut dark by a thin gap above them)
        ell(d, x - 9, 136, x + 9, 152, 255)
    rrect(d, 104, 196, 152, 210, 6)                           # emitter lens
    return finish(im, 5)


def tractor_cone():
    y, x = np.mgrid[0:256, 0:256].astype(float)
    t = y / 255.0                                             # 0 apex .. 1 base
    half = 8 + 112 * t
    inside = np.clip((half - np.abs(x - 127.5)) / 10.0, 0, 1)
    fall = (0.55 + 0.45 * t) * (1 - 0.5 * np.abs(x - 127.5) / np.maximum(half, 1))
    bands = 0.78 + 0.22 * np.cos(t * 2 * math.pi * 7)
    edge = 1 + 0.5 * np.clip(1 - np.abs(np.abs(x - 127.5) - half) / 6.0, 0, 1)
    a = inside * fall * bands * edge * 0.7
    a *= np.clip(t * 6, 0, 1)                                 # soft apex
    return from_alpha(a)


def drone_dot():
    im = canvas(); d = ImageDraw.Draw(im)
    ell(d, 98, 84, 158, 130)
    ell(d, 40, 112, 216, 160)
    ell(d, 118, 166, 138, 180, 255)
    for x in (70, 128, 186):
        ell(d, x - 7, 128, x + 7, 142, 255)
    return finish(im, 7)


def saucer_shadow():
    y, x = np.mgrid[0:256, 0:256].astype(float)
    r = np.sqrt(((x - 127.5) / 127.5) ** 2 + ((y - 127.5) / 127.5) ** 2)
    a = np.clip(1 - r, 0, 1) ** 0.6
    a *= 0.35 + 0.65 * np.clip(1 - np.abs(r - 0.55) / 0.5, 0, 1)   # denser rim than centre (a disc, not a blob)
    return from_alpha(a)


def scan_sweep():
    y, x = np.mgrid[0:256, 0:256].astype(float)
    dx, dy = x - 127.5, y - 127.5
    r = np.sqrt(dx * dx + dy * dy) / 127.5
    ang = np.arctan2(dy, dx)
    disc = np.clip(1 - r, 0, 1) ** 0.5 * 0.3
    wedge = np.clip(1 - np.abs(((ang + math.pi) % (2 * math.pi)) - 1.2) / 0.55, 0, 1) * np.clip(1 - r, 0, 1) ** 0.4
    a = disc + wedge * 0.8
    a[r > 1] = 0
    return from_alpha(a)


def shrine_gate():
    im = canvas(); d = ImageDraw.Draw(im)
    rrect(d, 40, 60, 66, 248, 3)                              # left pillar
    poly(d, [(190, 60), (216, 60), (216, 150), (205, 170), (212, 200), (196, 248), (190, 248)])  # right pillar, broken
    poly(d, [(14, 40), (60, 52), (196, 52), (242, 40), (230, 22), (196, 34), (60, 34), (26, 22)])  # curved lintel
    rrect(d, 56, 92, 200, 108, 2)                             # tie beam
    for i in range(5):                                        # sigil: a vertical blade of cuts in the middle
        rrect(d, 124 + (i - 2) * 6, 120, 130 + (i - 2) * 6, 176 - abs(i - 2) * 10, 2)
    poly(d, [(110, 210), (146, 210), (138, 232), (118, 232)])  # fallen block
    return finish(im, 4)


def cut_lines():
    im = canvas(); d = ImageDraw.Draw(im)
    for ang, off, w in ((-28, -40, 6), (14, 30, 5), (52, -70, 5), (-70, 60, 4)):
        a = math.radians(ang)
        ux, uy = math.cos(a), math.sin(a)
        cx, cy = C + off * -uy, C + off * ux
        poly(d, [(cx - ux * 124, cy - uy * 124), (cx - uy * w, cy + ux * w), (cx + ux * 124, cy + uy * 124), (cx + uy * w, cy - ux * w)])
    return finish(im, 3)


def finger_talisman():
    im = canvas(); d = ImageDraw.Draw(im)
    rrect(d, 14, 24, 242, 40, 5)                              # rail
    for i, ln in enumerate((120, 168, 190, 150, 100)):        # hanging fingers (rounded, tapered)
        x = 36 + i * 46
        line(d, [(x, 40), (x, 40 + ln)], 22)
        ell(d, x - 11, 40 + ln - 11, x + 11, 40 + ln + 11)
        rrect(d, x - 7, 40 + ln * 0.45, x + 7, 40 + ln * 0.45 + 4, 1)   # knuckle band
    return finish(im, 4)


def soldier_eyes():
    im = canvas(); d = ImageDraw.Draw(im)
    for i in range(6):
        a = math.radians(i * 60 + 15)
        cx, cy = C + math.cos(a) * 88, C + math.sin(a) * 88
        for s in (-11, 11):
            poly(d, [(cx + s - 7, cy), (cx + s, cy - 5), (cx + s + 7, cy), (cx + s, cy + 4)])
    ell(d, 116, 116, 140, 140, 90)
    return finish(im, 6)


SPRITES = (
    ("S01", "FxTex_UfoSaucer", ufo_saucer), ("S01", "FxTex_TractorCone", tractor_cone), ("S01", "FxTex_DroneDot", drone_dot),
    ("S01", "FxTex_SaucerShadow", saucer_shadow), ("S01", "FxTex_ScanSweep", scan_sweep),
    ("S02", "FxTex_ShrineGate", shrine_gate), ("S02", "FxTex_CutLines", cut_lines), ("S02", "FxTex_FingerTalisman", finger_talisman),
    ("S03", "FxTex_SoldierEyes", soldier_eyes),
)

if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Assets/UI/vfx/dice"
    for die, name, fn in SPRITES:
        (root / die).mkdir(parents=True, exist_ok=True)
        fn().save(root / die / (name + ".png")); print("wrote", root / die / (name + ".png"))
