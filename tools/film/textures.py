"""python tools/film/textures.py     the painted surfaces of the drop films -> Assets/Models/Dice/_films/tex/*.png (1024, all repeat without a seam)
road   wet asphalt: opaque stone, clear puddles (the mirrored street under it shows through), cracks, patches
water  ripples of light, for the black water of a domain (white, tinted in the game)
clouds a night sky: soft banks, bright from below (white, tinted; repeats sideways only)"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

N = 1024
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "Assets/Models/Dice/_films/tex")
rng = np.random.default_rng(6)
Y, X = np.mgrid[0:N, 0:N]


def noise(beta, lo=1, hi=N, sx=1.0, sy=1.0):
    """Repeating noise with a power spectrum f^-beta between lo and hi waves per picture; 0..1. sx, sy > 1 stretch it that way."""
    fy, fx = np.meshgrid(np.fft.fftfreq(N) * N * sy, np.fft.fftfreq(N) * N * sx, indexing="ij")
    f = np.hypot(fx, fy)
    amp = np.where((f >= lo) & (f <= hi), np.maximum(f, 1) ** (-beta / 2), 0)
    z = np.fft.ifft2(amp * np.exp(2j * np.pi * rng.random((N, N)))).real
    z = (z - z.mean()) / z.std()
    return np.clip(0.5 + z / 5, 0, 1)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cells(n, wobble):
    """Repeating cracked cells: distance to the nearest border between n random cells, in pixels."""
    p = rng.random((n, 2)) * N
    p = np.concatenate([p + (i * N, j * N) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    dx, dy = (noise(4.4, 2, 90) - 0.5) * wobble, (noise(4.4, 2, 90) - 0.5) * wobble
    from scipy.spatial import cKDTree
    d, _ = cKDTree(p).query(np.stack([(Y + dy).ravel(), (X + dx).ravel()], 1), k=2)
    return (d[:, 1] - d[:, 0]).reshape(N, N)


def save(name, rgb, a):
    im = np.dstack([np.broadcast_to(np.asarray(c, float), (N, N)) for c in rgb] + [np.broadcast_to(a, (N, N))])
    Image.fromarray((np.clip(im, 0, 1) * 255).astype("uint8"), "RGBA").save(os.path.join(OUT, name + ".png"))


os.makedirs(OUT, exist_ok=True)
# road
stains, grain, fine = noise(2.6, 2, 40), noise(0.6, 60), noise(0.2, 200)
v = 0.21 + 0.13 * (stains - 0.5) + 0.22 * (grain - 0.5) + 0.12 * (fine - 0.5)
v += 0.10 * (gaussian_filter(rng.random((N, N)), 0.7, mode="wrap") > 0.63)  # light grit
for x0, y0, w, h in ((90, 520, 230, 150), (640, 120, 150, 330), (520, 800, 300, 120)):  # mended patches
    inside = smooth(-3, 3, np.minimum.reduce([X - x0, x0 + w - X, Y - y0, y0 + h - Y]).astype(float))
    seam = np.exp(-((np.minimum.reduce([X - x0, x0 + w - X, Y - y0, y0 + h - Y]) / 3.0) ** 2))
    v = v * (1 - inside) + (v * 0.72) * inside - 0.12 * seam
big, small = cells(9, 260), cells(60, 170)
where = smooth(0.48, 0.6, noise(3, 2, 12))
crack = np.maximum(np.exp(-((big / 5.0) ** 2)), np.exp(-((small / 3.2) ** 2)) * where)
v = v * (1 - 0.86 * crack) + 0.10 * np.roll(crack, 3, 0) * (1 - crack)  # a lit lip under each crack
pool = noise(5, 2, 14, 1, 1.5)
wet = smooth(0.6, 0.64, pool)
rim = np.exp(-(((pool - 0.6) / 0.012) ** 2))
v = v * (1 - 0.45 * smooth(0.48, 0.61, pool)) + 0.05 * rim  # darker where it is damp
a = 0.92 - 0.34 * smooth(0.46, 0.6, pool) - 0.56 * wet
a = np.maximum(a, crack * 0.9 * (1 - wet))
save("road", (v * 1.0, v * 0.93, v * 1.08), a)
# water: thin bright lines where ripples cross
r = np.minimum(np.abs(noise(2, 5, 20, 2.6, 1) - 0.5), 1.4 * np.abs(noise(2, 9, 34, 2.6, 1) - 0.5))
save("water", (1, 1, 1), 0.8 * np.exp(-((r / 0.022) ** 2)) * smooth(0.42, 0.62, noise(3, 2, 9, 2, 1)) + 0.10 * smooth(0.5, 0.75, noise(3, 2, 20, 2, 1)))
# clouds: thick at the top, broken over the horizon, lit from below
h = Y / N  # 0 = top of the sky
d = noise(3.6, 2, 160, 2.6, 1)
wx, wy = (noise(4, 2, 40) - 0.5) * 260, (noise(4, 2, 40) - 0.5) * 120
d = map_coordinates(d, [(Y + wy) % N, (X + wx) % N], order=1, mode="grid-wrap")  # curls
d = 0.8 * d + 0.2 * noise(3, 6, 200, 1.8, 1)
cover = smooth(0.40, 0.74, d - 0.4 * smooth(0.9, 1.0, h) - 0.3 * smooth(0.05, 0.0, h))
under = gaussian_filter(cover, (14, 6), mode=("nearest", "wrap"))
edge = under - np.roll(under, -40, 0)  # thicker here than a bit lower: an underside
light = np.clip(0.42 + 1.1 * np.clip(edge, -0.25, 1) + 0.4 * (d - 0.5) + 0.25 * h, 0.12, 1)
save("clouds", (light,) * 3, 0.92 * cover)
print(sorted(os.listdir(OUT)))
