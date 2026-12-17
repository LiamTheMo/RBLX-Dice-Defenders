"""Crimson Knight slash flipbook: 1024x1024, 4x4 cells of 256 px, row-major OneShot, white RGB with straight alpha.

A crescent sweeps along an arc over 16 frames (head runs ahead, tail follows, then thins out), the look of the kit's slash sheet
redrawn from scratch (the kit texture is third party). Run: python gen_ck_slash_sheet.py [out.png]
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

CELL, N = 256, 4


def frame(i: int) -> np.ndarray:
    p = (i + 1) / (N * N)  # 1/16 .. 1
    ss = 2
    s = CELL * ss
    y, x = np.mgrid[0:s, 0:s].astype(np.float64)
    cx, cy = s * 0.5, s * 0.60
    dx, dy = x - cx, cy - y
    r = np.hypot(dx, dy) / ss
    th = np.degrees(np.arctan2(dy, dx))  # -180..180, 90 = up
    R = 88.0
    head = 200.0 - 220.0 * min(1.0, p * 1.15)  # sweeps from the left (200) over the top to the right (-20)
    tail = head + (150.0 * min(1.0, p * 2.2) if p < 0.62 else 150.0 * (1 - (p - 0.62) / 0.38) ** 1.6)
    u = (tail - th) / max(tail - head, 1e-3)  # 0 at the tail end, 1 at the head
    inside = (u > 0) & (u < 1)
    taper = np.where(inside, np.sin(np.pi * np.clip(u, 0, 1)) ** 1.25, 0)
    grow = min(1.0, 0.35 + p * 1.6)
    thick = 36.0 * grow * np.where(inside, taper, 0)
    inner = R - thick * 0.9 + 6.0 * np.sin(np.pi * np.clip(u, 0, 1))  # crescent: inner edge bows out
    outer = R + thick * 0.30
    a = np.where(inside & (r > inner) & (r < outer), 1.0, 0.0)
    # soft edges and a hotter spine along the leading half
    edge = np.clip(np.minimum(r - inner, outer - r) / 2.5, 0, 1)
    a = a * edge * (0.55 + 0.45 * np.clip(u, 0, 1) ** 0.7)
    fade = 1.0 if p < 0.7 else max(0.0, 1.0 - (p - 0.7) / 0.3 * 0.85)
    im = Image.fromarray((np.clip(a * fade, 0, 1) * 255).astype(np.uint8)).resize((CELL, CELL), Image.LANCZOS)
    im = im.filter(ImageFilter.GaussianBlur(0.8))
    arr = np.asarray(im, dtype=np.float64) / 255.0
    arr[:4, :] = arr[-4:, :] = 0
    arr[:, :4] = arr[:, -4:] = 0
    return arr


def main() -> None:
    out = sys.argv[1] if len(sys.argv) > 1 else "out/FxTex_CK_SlashSheet.png"
    sheet = np.zeros((CELL * N, CELL * N), dtype=np.float64)
    for i in range(N * N):
        r, c = divmod(i, N)
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = frame(i)
    rgba = np.zeros((CELL * N, CELL * N, 4), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (np.clip(sheet, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()
