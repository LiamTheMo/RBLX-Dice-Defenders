"""King Ant flat shape sprites (512x512, white-grey RGB + straight alpha, tinted in game by particle colour).
Faceted hard-edged shapes with a bright edge line: thorn ring, rune ring (4 diamonds), crack net, goo splat, spike fan,
silk web ring, hex dome footprint, plus sign. Run: python gen_ka_sprites.py [outdir]"""
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S, SS = 512, 2
C = S * SS / 2
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "out", "ka")
os.makedirs(OUT, exist_ok=True)


def canvas():
    return Image.new("LA", (S * SS, S * SS), (255, 0))


def save(im, name, glow=6):
    a = im.split()[1]
    halo = a.filter(ImageFilter.GaussianBlur(glow * SS)).point(lambda v: int(v * 0.45))
    a2 = Image.fromarray(np.maximum(np.asarray(a), np.asarray(halo)))
    l = im.split()[0]
    out = Image.merge("LA", (l, a2)).resize((S, S), Image.LANCZOS).convert("RGBA")
    arr = np.asarray(out).copy()
    arr[..., :3] = np.where(arr[..., 3:4] > 0, arr[..., :3], 255)
    arr[:3] = arr[-3:] = 0
    arr[:, :3] = arr[:, -3:] = 0
    Image.fromarray(arr).save(os.path.join(OUT, name))
    print(name)


def poly(d, pts, fill, edge=255, w=3):
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=(fill, 255))
    d.line([(x * SS, y * SS) for x, y in pts] + [(pts[0][0] * SS, pts[0][1] * SS)], fill=(edge, 255), width=w * SS)


def pol(cx, cy, r, ang):
    return (cx + r * math.cos(ang), cy + r * math.sin(ang))


def thorn_ring():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    n = 14
    for i in range(n):  # outward barbs (long) and inward barbs (short), leaning (swept) like the mockup
        a = i * 2 * math.pi / n
        poly(d, [pol(c, c, 196, a - 0.09), pol(c, c, 250, a + 0.07), pol(c, c, 196, a + 0.12)], 200)
        a2 = a + math.pi / n
        poly(d, [pol(c, c, 176, a2 - 0.07), pol(c, c, 140, a2 + 0.05), pol(c, c, 176, a2 + 0.10)], 190)
    d.ellipse([(c - 200) * SS, (c - 200) * SS, (c + 200) * SS, (c + 200) * SS], outline=(255, 255), width=14 * SS)
    d.ellipse([(c - 192) * SS, (c - 192) * SS, (c + 192) * SS, (c + 192) * SS], outline=(210, 255), width=6 * SS)
    d.ellipse([(c - 180) * SS, (c - 180) * SS, (c + 180) * SS, (c + 180) * SS], outline=(255, 255), width=3 * SS)
    save(im, "KA_ThornRing.png")


def rune_ring():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    d.ellipse([(c - 214) * SS, (c - 214) * SS, (c + 214) * SS, (c + 214) * SS], outline=(255, 255), width=9 * SS)
    d.ellipse([(c - 200) * SS, (c - 200) * SS, (c + 200) * SS, (c + 200) * SS], outline=(190, 150), width=3 * SS)
    for k in range(4):
        a = k * math.pi / 2
        p = [pol(c, c, 214 + 30, a), pol(c, c, 214, a + 0.085), pol(c, c, 214 - 30, a), pol(c, c, 214, a - 0.085)]
        poly(d, p, 235, 255, 3)
    save(im, "KA_RuneRing.png")


def crack_net():
    rng = np.random.default_rng(7)
    n = 46
    pts = []
    while len(pts) < n:
        p = rng.uniform(-1, 1, 2)
        if np.hypot(*p) < 1: pts.append(p)
    pts = np.array(pts) * 240 + 256
    s = 512
    y, x = np.mgrid[0:s, 0:s]
    d = np.stack([np.hypot(x - px, y - py) for px, py in pts])
    lab = d.argmin(0)
    edge = np.zeros((s, s), bool)
    edge[:-1] |= lab[:-1] != lab[1:]
    edge[:, :-1] |= lab[:, :-1] != lab[:, 1:]
    r = np.hypot(x - 256, y - 256) / 250
    keep = rng.random(n * 2) < 0.8
    a = Image.fromarray((edge * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
    core = np.asarray(a).astype(float) / 255
    glow = np.asarray(a.filter(ImageFilter.GaussianBlur(4))).astype(float) / 255
    fade = np.clip((1 - r) * 3, 0, 1)
    alpha = np.clip(core + glow * 0.8, 0, 1) * fade
    lum = np.clip(180 + core * 75, 0, 255)
    out = np.dstack([lum, lum, lum, alpha * 255]).astype(np.uint8)
    out[..., :3] = np.where(out[..., 3:] > 0, out[..., :3], 255)
    Image.fromarray(out, "RGBA").save(os.path.join(OUT, "KA_CrackNet.png"))
    print("KA_CrackNet.png")


def goo_splat():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    n = 8
    pts = []
    for i in range(2 * n):
        a = i * math.pi / n
        r = (205 if i % 2 == 0 else 95) * (1 if i % 4 else 0.85)
        pts.append(pol(c, c, r, a))
    poly(d, pts, 215, 255, 4)
    for i in range(6):  # droplets
        a = i * math.pi / 3 + 0.3
        x, y = pol(c, c, 232, a)
        poly(d, [pol(x, y, 17, a + k * math.pi / 3) for k in range(6)], 230, 255, 2)
    poly(d, [pol(c, c, 40, k * math.pi / 3) for k in range(6)], 255, 255, 2)
    save(im, "KA_GooSplat.png", 4)


def spike_fan():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    n = 12
    for i in range(n):
        a = i * 2 * math.pi / n + 0.1
        r = 250 if i % 2 == 0 else 170
        poly(d, [pol(c, c, 36, a - 0.12), pol(c, c, r, a), pol(c, c, 36, a + 0.12)], 225, 255, 2)
    save(im, "KA_SpikeFan.png", 4)


def web_ring():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    R = 215
    d.ellipse([(c - R) * SS, (c - R) * SS, (c + R) * SS, (c + R) * SS], outline=(255, 255), width=6 * SS)
    d.ellipse([(c - R * .45) * SS, (c - R * .45) * SS, (c + R * .45) * SS, (c + R * .45) * SS], outline=(210, 200), width=3 * SS)
    v = [pol(c, c, R, -math.pi / 2 + k * 2 * math.pi / 5) for k in range(5)]
    for k in range(5):
        a, b = v[k], v[(k + 2) % 5]
        d.line([(a[0] * SS, a[1] * SS), (b[0] * SS, b[1] * SS)], fill=(240, 255), width=5 * SS)
        d.line([(a[0] * SS, a[1] * SS), (c * SS, c * SS)], fill=(190, 150), width=2 * SS)
    save(im, "KA_WebRing.png", 5)


def hex_dome():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    R = 232
    for q in range(-6, 7):
        for r in range(-6, 7):
            x = c + 52 * (q + r / 2) * 1.0
            y = c + 52 * r * 0.866
            if math.hypot(x - c, y - c) < R - 20:
                d.polygon([(pol(x, y, 30, k * math.pi / 3)[0] * SS, pol(x, y, 30, k * math.pi / 3)[1] * SS) for k in range(6)], fill=(170, 70))
                d.line([(pol(x, y, 30, k * math.pi / 3)[0] * SS, pol(x, y, 30, k * math.pi / 3)[1] * SS) for k in list(range(6)) + [0]], fill=(255, 200), width=2 * SS)
    d.ellipse([(c - R) * SS, (c - R) * SS, (c + R) * SS, (c + R) * SS], outline=(255, 255), width=10 * SS)
    save(im, "KA_HexDome.png", 5)


def plus():
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    L, w = 200, 52
    pts = [(c - w, c - L), (c + w, c - L), (c + w, c - w), (c + L, c - w), (c + L, c + w), (c + w, c + w),
           (c + w, c + L), (c - w, c + L), (c - w, c + w), (c - L, c + w), (c - L, c - w), (c - w, c - w)]
    poly(d, pts, 225, 255, 5)
    save(im, "KA_Plus.png", 6)


for f in (thorn_ring, rune_ring, crack_net, goo_splat, spike_fan, web_ring, hex_dome, plus):
    f()


def chevron():  # upward double-chevron arrow (Updraft), symmetric under tint
    im = canvas(); d = ImageDraw.Draw(im)
    c = S / 2
    for k, dy in enumerate((70, -50)):
        y0 = c + dy
        pts = [(c, y0 - 120), (c + 170, y0 + 20), (c + 170, y0 + 90), (c, y0 - 40), (c - 170, y0 + 90), (c - 170, y0 + 20)]
        poly(d, pts, 225 if k == 0 else 190, 255, 5)
    save(im, "KA_Chevron.png", 6)


chevron()
