#!/usr/bin/env python3
"""White-on-alpha 256 px sprites for the W1 Commons C04 Venomfang and C05 Deadeye -> Assets/UI/vfx/dice/<Id>/ + manifest.json.
Procedural (numpy + PIL, 4x supersampled). Not uploaded: see docs/DICE_VFX_W1_COMMONS2_TEXTURES.md."""
import json, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "UI", "vfx", "dice")
N, SS = 256, 4


def canvas():
    return Image.new("L", (N * SS, N * SS), 0)


def finish(mask, die, name):
    a = mask.resize((N, N), Image.LANCZOS)
    rgba = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    rgba.putalpha(a)
    os.makedirs(os.path.join(OUT, die), exist_ok=True)
    rgba.save(os.path.join(OUT, die, name + ".png"))


def P(x, y):  # unit coords (0..1) -> supersampled px
    return (x * N * SS, y * N * SS)


def glow(mask, radius):
    return mask.filter(ImageFilter.GaussianBlur(radius * SS))


def add(a, b):
    return Image.fromarray(np.clip(np.asarray(a, dtype=np.float32) + np.asarray(b, dtype=np.float32), 0, 255).astype("uint8"))


def drop():  # teardrop, tip up
    m = canvas(); d = ImageDraw.Draw(m)
    cx, cy, r = 0.5, 0.62, 0.2
    d.ellipse([P(cx - r, cy - r), P(cx + r, cy + r)], fill=255)
    d.polygon([P(cx - r * 0.97, cy - r * 0.25), P(cx, 0.1), P(cx + r * 0.97, cy - r * 0.25)], fill=255)
    core = m.filter(ImageFilter.GaussianBlur(1.2 * SS))
    return add(core, glow(m, 9).point(lambda v: v * 0.35))


def fang_flash():  # curved fang with a soft bloom and two side glints
    m = canvas(); d = ImageDraw.Draw(m)
    d.polygon([P(0.36, 0.2), P(0.64, 0.2), P(0.56, 0.5), P(0.5, 0.9), P(0.44, 0.5)], fill=255)
    d.polygon([P(0.5, 0.02), P(0.54, 0.2), P(0.46, 0.2)], fill=255)  # top point
    d.polygon([P(0.1, 0.2), P(0.36, 0.17), P(0.36, 0.23)], fill=255)  # glints
    d.polygon([P(0.9, 0.2), P(0.64, 0.17), P(0.64, 0.23)], fill=255)
    return add(m.filter(ImageFilter.GaussianBlur(1 * SS)), glow(m, 12).point(lambda v: v * 0.5))


def arrow_streak():  # thin pointed streak, tip right, bright spine fading to the tail
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    u, v = xx / (N - 1), (yy - N / 2) / (N / 2)
    width = np.clip(1 - u, 0, 1) ** 0.8 * 0.16 * np.clip(u * 12, 0, 1)  # tapers to a tip at u=1... flipped below
    width = (0.04 + 0.14 * (1 - u)) * np.clip((1 - u) * 16, 0, 1)  # thin pointed head at the right, wide soft tail
    a = np.clip(1 - np.abs(v) / np.maximum(width, 1e-3), 0, 1) ** 1.4
    a *= np.clip(u * 1.6, 0, 1) ** 1.2  # tail fades out to the left
    spine = np.exp(-(v / 0.035) ** 2) * np.clip(u * 1.3, 0, 1)
    out = np.clip(a * 0.8 + spine, 0, 1)
    return Image.fromarray((out * 255).astype("uint8"))


def rune_circle():  # TargetCircle look-alike: outer ring, tick ring, inner ring, 8-point star rune, centre dot
    m = canvas(); d = ImageDraw.Draw(m)
    cx = cy = 0.5

    def ring(r, w):
        d.ellipse([P(cx - r, cy - r), P(cx + r, cy + r)], outline=255, width=int(w * N * SS))
    ring(0.47, 0.012); ring(0.44, 0.005); ring(0.31, 0.01); ring(0.16, 0.008)
    for i in range(48):  # ticks between the outer rings
        a = i / 48 * math.tau
        r0, r1 = 0.36, 0.41 if i % 4 else 0.43
        d.line([P(cx + r0 * math.cos(a), cy + r0 * math.sin(a)), P(cx + r1 * math.cos(a), cy + r1 * math.sin(a))], fill=255, width=int(0.006 * N * SS))
    for i in range(8):  # star points
        a = i / 8 * math.tau
        tip = (cx + 0.3 * math.cos(a), cy + 0.3 * math.sin(a))
        l = (cx + 0.07 * math.cos(a + 0.4), cy + 0.07 * math.sin(a + 0.4))
        r = (cx + 0.07 * math.cos(a - 0.4), cy + 0.07 * math.sin(a - 0.4))
        d.polygon([P(*tip), P(*l), P(*r)], fill=255)
    d.ellipse([P(cx - 0.02, cy - 0.02), P(cx + 0.02, cy + 0.02)], fill=255)
    return add(m.filter(ImageFilter.GaussianBlur(0.8 * SS)), glow(m, 4).point(lambda v: v * 0.4))


def lens_flare():  # long horizontal anamorphic line + short vertical + soft core
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    x, y = (xx - N / 2) / (N / 2), (yy - N / 2) / (N / 2)
    horiz = np.exp(-(y / 0.035) ** 2) * np.clip(1 - np.abs(x), 0, 1) ** 1.3
    vert = np.exp(-(x / 0.03) ** 2) * np.clip(1 - np.abs(y) * 1.6, 0, 1) ** 1.5 * 0.6
    core = np.exp(-((x * x + y * y) / 0.012))
    halo = np.exp(-((x * x + y * y) / 0.08)) * 0.35
    out = np.clip(horiz + vert + core + halo, 0, 1)
    return Image.fromarray((out * 255).astype("uint8"))


SPRITES = [
    ("C04", "C04_Drop", drop, "Teardrop, tip up: venom drip falling from a fang tip", "FxTex_C04_Drop"),
    ("C04", "C04_FangFlash", fang_flash, "Fang-shaped muzzle flash with side glints and soft bloom", "FxTex_C04_FangFlash"),
    ("C05", "C05_ArrowStreak", arrow_streak, "Thin pointed streak, tip right: arrow flight and falling arrows", "FxTex_ArrowStreak"),
    ("C05", "C05_RuneCircle", rune_circle, "Ground rune plate: three rings, tick ring, 8-point star, centre dot (telegraph, 8 studs)", "FxTex_C05_RuneCircle"),
    ("C05", "C05_LensFlare", lens_flare, "Horizontal anamorphic lens flare with short vertical cross and soft core", "FxTex_C05_LensFlare"),
]

if __name__ == "__main__":
    manifest = []
    for die, name, fn, desc, key in SPRITES:
        finish(fn(), die, name)
        manifest.append({"die": die, "name": name, "key": key, "file": f"Assets/UI/vfx/dice/{die}/{name}.png", "size": [N, N],
                         "description": desc, "assetType": "Image", "groupId": 33284082, "uploaded": False, "assetId": None})
    json.dump(manifest, open(os.path.join(OUT, "W1_Commons2_manifest.json"), "w"), indent=1)
    print(len(manifest), "sprites")
