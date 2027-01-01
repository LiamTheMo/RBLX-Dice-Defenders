"""3D effect props of M05 Joker and M06 Growth: one texture per die, one mesh per prop (studs at the 4-stud die).

python tools/gen_joker_growth_props.py                       draws Assets/UI/vfx/dice/M05/JokerProps.png and M06/GrowthProps.png
blender -b --factory-startup -P tools/gen_joker_growth_props.py -- [sheet.png]
                                                             builds the meshes, exports FBX to Assets/Models/Dice/_overhaul_v3/W3/<die>/props
Blender (x, y, z) arrives in Roblox as (-x, z, y); front = -Y = Roblox -Z. The printed centre is the mesh centre from the die, for ClipData."""
import math, os, random, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets/Models/Dice/_overhaul_v3/W3")
TEX = {"Joker": os.path.join(ROOT, "Assets/UI/vfx/dice/M05/JokerProps.png"), "Growth": os.path.join(ROOT, "Assets/UI/vfx/dice/M06/GrowthProps.png")}
FOLDER = {"Joker": "M05_Joker", "Growth": "M06_Growth"}

# ---- textures ----------------------------------------------------------------------------------------------------------------
CARD = {"ink": (0, 0, 512, 768), "gem": (512, 0, 768, 384), "pink": (768, 0, 1024, 384), "gold": (512, 384, 768, 768)}  # px in the 1024 atlas
JCOL = ["#FFE9A0", "#FFC83C", "#C07A18", "#FFB3E0", "#FF4FB4", "#A3156F", "#8A3FD0", "#14060F"]
JC = {n: i for i, n in enumerate(["pale", "gold", "bronze", "blush", "pink", "plum", "purple", "ink"])}
GROW = [("#1C7A2E", "#5FD13A", "#D3FA74"), ("#0F5522", "#36A02E", "#8FE04A"), ("#1E7F2A", "#62CF38", "#B8F25A"), ("#A8701A", "#FFC93F", "#FFF3B4"),
        ("#7A4A10", "#DB9420", "#FFC93F"), ("#6FCB34", "#D4FF62", "#FFFFD6"), ("#DDEBC0", "#FFFFFF", "#FFFFFF"), ("#0B2E17", "#145A26", "#2A8A34")]
GR = {n: i for i, n in enumerate(["leaf", "shade", "vine", "gold", "amber", "glow", "white", "dark"])}


def draw_textures():
    from PIL import Image, ImageDraw
    hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
    K = 2
    im = Image.new("RGB", (1024 * K, 1024 * K))
    d = ImageDraw.Draw(im)
    icon = Image.open(os.path.join(ROOT, "Assets/UI/icons/dice/M05_Joker.png")).convert("RGBA")
    icon = icon.crop(icon.getbbox())

    def card(name, inner, line, facets=None, emblem=True):
        x0, y0, x1, y1 = [v * K for v in CARD[name]]
        w = x1 - x0
        b = w * 0.075
        d.rectangle((x0, y0, x1, y1), fill=hx("#FFC83C"))
        d.polygon([(x0, y0), (x1, y0), (x0, y1)], fill=hx("#FFE07A"))
        d.rectangle((x0 + b * 0.55, y0 + b * 0.55, x1 - b * 0.55, y1 - b * 0.55), fill=hx("#E09A22"))
        box = (x0 + b, y0 + b, x1 - b, y1 - b)
        d.rectangle(box, fill=hx(inner))
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        if facets:
            pts = [(box[0], box[1]), (cx, box[1]), (box[2], box[1]), (box[2], cy), (box[2], box[3]), (cx, box[3]), (box[0], box[3]), (box[0], cy)]
            for i, c in enumerate(facets):
                d.polygon([pts[i], pts[(i + 1) % 8], (cx - w * 0.06, cy - w * 0.09)], fill=hx(c))
        g = b * 1.45
        d.rectangle((x0 + g, y0 + g, x1 - g, y1 - g), outline=hx(line), width=max(2, int(w * 0.014)))
        if emblem:
            s = w * 0.72 / icon.width
            e = icon.resize((int(icon.width * s), int(icon.height * s)), Image.LANCZOS)
            im.paste(e, (int(cx - e.width / 2), int(cy - e.height / 2)), e)

    card("ink", "#160813", "#FF4FB4")
    card("gem", "#E0359A", "#FFB3E0", ["#F75DBB", "#FF86CF", "#E0359A", "#C0207F", "#A3156F", "#8E1260", "#C0207F", "#F04BAE"], False)
    card("pink", "#E0359A", "#FFE3F3", ["#F04BAE", "#F75DBB", "#E0359A", "#C92A88", "#B81E7A", "#A81A6E", "#C92A88", "#EA43A6"])
    card("gold", "#FFB82E", "#FFF4CF", ["#FFD765", "#FFE48C", "#FFC83C", "#F2AE28", "#DE951C", "#CF8616", "#F2AE28", "#FFCF50"])
    for i, c in enumerate(JCOL):
        d.rectangle((i * 128 * K, 768 * K, (i + 1) * 128 * K, 1024 * K), fill=hx(c))
    os.makedirs(os.path.dirname(TEX["Joker"]), exist_ok=True)
    im.resize((1024, 1024), Image.LANCZOS).save(TEX["Joker"])

    g = Image.new("RGB", (256, 256))
    for r, stops in enumerate(GROW):
        a, b, c = map(hx, stops)
        for x in range(256):
            t = x / 255
            p, q, k = (a, b, t * 2) if t < 0.5 else (b, c, t * 2 - 1)
            col = tuple(round(p[i] + (q[i] - p[i]) * k) for i in range(3))
            for y in range(32):
                g.putpixel((x, r * 32 + y), col)
    os.makedirs(os.path.dirname(TEX["Growth"]), exist_ok=True)
    g.save(TEX["Growth"])


if "bpy" not in sys.modules:
    try:
        import bpy  # noqa: F401
    except ImportError:
        draw_textures()
        sys.exit()

# ---- meshes ------------------------------------------------------------------------------------------------------------------
sys.path.insert(0, os.path.join(ROOT, "tools"))
from dice_props.kit import MOVE, ROT, V, Mesh as Base, export  # noqa: E402

jc = lambda n: ((JC[n] + 0.5) / 8, 0.125)
gr = lambda row, u: (0.03 + 0.94 * max(0, min(1, u)), 1 - (GR[row] + 0.5) / 8)


class Mesh(Base):
    def card(self, w, h, face="ink", back="gem", t=0.1):
        """Rounded card in XZ, front = -Y."""
        c = w * 0.13
        ring = []
        for sx, sz in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            a, b = (sx * w / 2, sz * (h / 2 - c)), (sx * (w / 2 - c), sz * h / 2)
            mid = (sx * (w / 2 - c * 0.3), sz * (h / 2 - c * 0.3))
            ring += [a, mid, b] if sx * sz > 0 else [b, mid, a]

        def uv(name, p, flip):
            x0, y0, x1, y1 = CARD[name]
            u, v = p[0] / w + 0.5, 0.5 - p[1] / h
            u = 0.02 + 0.96 * (1 - u if flip else u)
            return ((x0 + (x1 - x0) * u) / 1024, 1 - (y0 + (y1 - y0) * (0.015 + 0.97 * v)) / 1024)

        self.face([(x, -t / 2, z) for x, z in ring], [uv(face, p, False) for p in ring])
        self.face([(x, t / 2, z) for x, z in reversed(ring)], [uv(back, p, True) for p in reversed(ring)])
        for i in range(12):
            a, b = ring[i], ring[(i + 1) % 12]
            self.face([(a[0], -t / 2, a[1]), (a[0], t / 2, a[1]), (b[0], t / 2, b[1]), (b[0], -t / 2, b[1])], jc("gold" if i % 3 else "pale"))


def cards(m):
    for i in range(5):
        m.at(ROT(72 * i, "Z") @ MOVE(0, -3.3, 0.22 * math.sin(i * 2.4)) @ ROT(-10, "X") @ ROT(6 * math.cos(i * 2.1), "Y")).card(1.3, 1.9)


def crown(m):
    n = 8
    for i in range(n):
        a, b = [(math.cos(math.tau * (i + e - 0.5) / n), math.sin(math.tau * (i + e - 0.5) / n)) for e in (0, 1)]
        lo, hi, r0, r1 = -1.0, -0.55, 0.92, 1.02
        P = lambda p, r, z: (p[0] * r, p[1] * r, z)
        m.face([P(a, r0, lo), P(b, r0, lo), P(b, r1, hi), P(a, r1, hi)], jc("gold" if i % 2 else "pale"))
        m.face([P(a, r1, hi), P(b, r1, hi), (0, 0, hi + 0.1)], jc("bronze"))
        m.face([P(b, r0, lo), P(a, r0, lo), (0, 0, lo)], jc("bronze"))
    horn = lambda path, rad, cs: m.tube(path, rad, lambda t, k: jc(cs[k % len(cs)]), n=6)
    for s in (-1, 1):
        horn([(0.42 * s, 0, -0.55), (0.85 * s, 0, 0.2), (1.35 * s, 0, 0.42), (1.75 * s, 0, 0.05)], [0.5, 0.46, 0.3, 0.1], ["pink", "plum", "blush"])
        m.octa((1.82 * s, 0, -0.12), 0.25, jc("pale"), jc("gold"), n=6)
        star = [(0.5 if k % 2 == 0 else 0.22, math.tau * k / 10) for k in range(10)]
        pts = [(r * math.sin(a), 0.62 * s, 0.05 + r * math.cos(a)) for r, a in star]
        for k in range(10):
            f = [pts[k], pts[(k + 1) % 10], (0, 0.86 * s, 0.05)]
            m.face(f if s < 0 else f[::-1], jc("pale" if k % 2 else "gold"))
    horn([(0, 0, -0.55), (0, 0, 0.35), (0, 0, 0.95), (0, 0, 1.4)], [0.62, 0.5, 0.3, 0.1], ["purple", "plum", "purple"])
    m.octa((0, 0, 1.52), 0.27, jc("pale"), jc("gold"), n=6)


def card(m):
    m.card(2, 3)


def fan(m):
    for i in range(7):
        m.at(ROT(-(i - 3) * 20, "Y") @ MOVE(0, 0.07 * abs(i - 3), 3.7)).card(1.75, 2.65, "gem" if i % 2 else "ink", "gem" if i % 2 else "pink")


def half(name):
    def draw(m):
        x0, y0, x1, y1 = CARD[name]
        n, cols = 7, []
        for j in range(n + 1):
            u = j / n
            a = math.radians(-40 + 80 * u)
            h = 2.5 * (1 - 0.42 * (2 * u - 1) ** 2)
            cols.append((u, a, h))
        P = lambda c, s, r: (r * math.cos(c[1]), r * math.sin(c[1]), s * c[2])
        U = lambda c, s: ((x0 + (x1 - x0) * (0.02 + 0.96 * c[0])) / 1024, 1 - (y0 + (y1 - y0) * (0.5 - s * 0.485)) / 1024)
        for j in range(n):
            a, b = cols[j], cols[j + 1]
            m.face([P(a, -1, 3.2), P(b, -1, 3.2), P(b, 1, 3.2), P(a, 1, 3.2)], [U(a, -1), U(b, -1), U(b, 1), U(a, 1)])
            m.face([P(b, -1, 3.05), P(a, -1, 3.05), P(a, 1, 3.05), P(b, 1, 3.05)], [U(b, -1), U(a, -1), U(a, 1), U(b, 1)])
            for s in (-1, 1):
                f = [P(a, s, 3.05), P(b, s, 3.05), P(b, s, 3.2), P(a, s, 3.2)]
                m.face(f if s < 0 else f[::-1], jc("pale"))
        for c, s in ((cols[0], 1), (cols[-1], -1)):
            f = [P(c, -1, 3.05), P(c, -1, 3.2), P(c, 1, 3.2), P(c, 1, 3.05)]
            m.face(f if s > 0 else f[::-1], jc("pale"))
    return draw


def storm(m):
    rnd = random.Random(5)
    for i in range(14):
        a, y = i * 137.5, -7.5 + 15 * i / 13
        s = 0.7 + 0.5 * rnd.random()
        m.at(MOVE(0, y, 0) @ ROT(a, "Y") @ MOVE(0, 0, 1.3 + 0.9 * rnd.random()) @ ROT(rnd.uniform(-50, 50), "X") @ ROT(rnd.uniform(-60, 60), "Z") @ ROT(90, "Y")).card(1.3 * s, 1.95 * s, "ink", "gem", 0.09)


def wings(m):
    for s in (-1, 1):
        m.leaf((0.9 * s, 1.5, 0.3), (4.3 * s, 2.2, 2.7), (-0.55 * s, 0.25, 0.8), 2.5, (0, -0.2, 0.55))
        m.leaf((0.9 * s, 1.7, 0.1), (3.2 * s, 2.7, 0.5), (0, 0.3, 1), 1.3, (0, 0, 0.45), hi=0.75)
        m.vine([(0.3 * s, 1.8, -0.2), (0.7 * s, 1.7, 0.1), (1.3 * s, 1.55, 0.6)], 0.2, 0.12)


def garden(m):
    rnd = random.Random(3)
    for i in range(20):
        a = math.tau * i / 20 + rnd.uniform(-0.08, 0.08)
        r = 2.95 + rnd.uniform(-0.25, 0.25)
        o, side = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        h = rnd.uniform(0.7, 1.5)
        m.leaf(o * r, o * (r + 0.35) + side * rnd.uniform(-0.5, 0.5) + V((0, 0, h)), side, 0.42, rows=("leaf", "shade"), thick=0.3)
    for i in range(5):
        a = math.tau * (i + 0.35) / 5
        c = V((3.25 * math.cos(a), 3.25 * math.sin(a), 0.62))
        for k in range(5):
            b = math.tau * k / 5
            d = V((math.cos(b), math.sin(b), 0))
            m.leaf(c + d * 0.08, c + d * 0.62 + V((0, 0, 0.12)), (-d.y, d.x, 0), 0.42, rows=("white", "white"), thick=0.25)
        m.octa(c + V((0, 0, 0.1)), 0.2, gr("gold", 0.8), gr("amber", 0.5), n=5)


def helix(turns, r, z0, z1, a0, n, flare=0.0):
    return [((r + flare * math.sin(math.pi * i / n)) * math.cos(a0 + math.tau * turns * i / n), (r + flare * math.sin(math.pi * i / n)) * math.sin(a0 + math.tau * turns * i / n), z0 + (z1 - z0) * i / n) for i in range(n + 1)]


def leafy(m, path, every, size, start=1):
    for i in range(start, len(path) - 1, every):
        p, q = V(path[i]), V(path[i + 1])
        o = V((p.x, p.y, 0)).normalized()
        d = (o + (q - p).normalized() * 0.5 + V((0, 0, 0.35))).normalized()
        m.leaf(p, p + d * size, (q - p).normalized(), size * 0.5, thick=0.2, lo=0.2)


def vines(m):
    for s in (0, 1):
        p = helix(0.72, 2.9, -2, 2.1, math.pi * s, 12, 0.35)
        m.vine(p, 0.2, 0.05)
        leafy(m, p, 3, 0.95, 2)
        m.leaf(p[-1], V(p[-1]) + V((0, 0, 0.9)), (1, 0, 0), 0.45, thick=0.2, lo=0.3)


def twist(m):
    for s in (0, 1):
        p = helix(1.1, 2.75, -2.1, 5.2, math.pi * s, 20, 0.45)
        m.vine(p, 0.46, 0.16)
        leafy(m, p, 3, 1.25, 2)


def blossom(m):
    """Open flower, six broad outer leaves, six upright inner petals and a glowing bud. Sits on z = 0, radius about 4."""
    for i in range(6):
        a = math.tau * i / 6
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.leaf(d * 0.4, d * 4.0 + V((0, 0, 1.5)), s, 2.1, (0, 0, -0.55), thick=0.14)
        a += math.pi / 6
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.leaf(d * 0.35 + V((0, 0, 0.1)), d * 2.5 + V((0, 0, 3.1)), s, 1.8, d * 0.6 + V((0, 0, -0.35)), rows=("glow", "leaf"), thick=0.14, lo=0.15)


def bud(m):
    for i in range(5):
        a = math.tau * i / 5
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.leaf(d * 0.2, V((0, 0, 2.4)) + d * 0.12, s, 1.35, d * 0.85, rows=("glow", "gold"), lo=0.3)


def seed(m):
    """Golden seed cracked in two, halves leaning open. Sits on z = 0."""
    for s in (-1, 1):
        m.at(MOVE(0.55 * s, 0, 0) @ ROT(30 * s, "Y"))
        rows, n = [(0, 0), (0.75, 0.28), (1.25, 0.95), (1.2, 1.75), (0.75, 2.4)], 6
        arc = [math.radians(-90 + 180 * k / n) for k in range(n + 1)]
        P = lambda r, z, a: (s * r * math.cos(a), r * math.sin(a), z)
        for i in range(4):
            (r0, z0), (r1, z1) = rows[i], rows[i + 1]
            for k in range(n):
                f = [P(r0, z0, arc[k]), P(r0, z0, arc[k + 1]), P(r1, z1, arc[k + 1]), P(r1, z1, arc[k])]
                f = f if s > 0 else f[::-1]
                f = [p for j, p in enumerate(f) if j == 0 or (V(p) - V(f[j - 1])).length > 1e-4]
                m.face(f, gr("gold" if (i + k) % 2 else "amber", 0.3 + 0.17 * i))
        edge = [P(r, z, a) for a in (arc[0],) for r, z in rows] + [P(r, z, arc[-1]) for r, z in reversed(rows[1:])]
        m.face(edge if s < 0 else edge[::-1], gr("glow", 0.95))
        m.face([P(0.75, 2.4, a) for a in arc][:: 1 if s > 0 else -1], gr("gold", 1))


def thorns(m):
    for i in range(9):
        a = math.tau * i / 9
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        h = (4.6, 3.1, 3.8)[i % 3]
        m.spike(d * 3.2, (d * 0.32 + V((0, 0, 1))).normalized(), 0.78, h, -d * 1.5 + s * 0.3)
        a += math.pi / 9
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 3.9, (d * 0.7 + V((0, 0, 1))).normalized(), 0.42, 1.7, -d * 0.4)


def roots(m):
    rnd = random.Random(11)
    for i in range(9):
        a = math.tau * i / 9 + rnd.uniform(-0.15, 0.15)
        p, x = [], V((0.45 * math.cos(a), 0.45 * math.sin(a), 1.3))
        for k in range(7):
            p.append(tuple(x))
            a += rnd.uniform(-0.42, 0.42)
            x = x + V((math.cos(a), math.sin(a), 0)) * (0.75 + 0.1 * k)
            x.z = max(0.05, 0.55 * math.sin(k * 1.4 + i) * (1 - k / 7) + 0.12)
        m.vine(p, 0.38, 0.05, n=4)
        q, b = V(p[4]), a + rnd.choice((-0.9, 0.9))
        m.vine([p[3], q + V((math.cos(b), math.sin(b), 0)) * 0.6, q + V((math.cos(b), math.sin(b), 0)) * 1.7], 0.2, 0.03, n=4)


def pod(m):
    m.octa((0, 0, 1.25), 1.15, gr("glow", 0.95), gr("glow", 0.55), 1.15, n=8)
    for i in range(6):
        a = math.tau * i / 6
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.leaf(d * 0.15, d * 1.55 + V((0, 0, 1.55)), s, 1.05, d * 0.45 + V((0, 0, -0.35)))


def sprouts(m):
    for i in range(7):
        a = math.tau * i / 7
        r = 4.3 if i % 2 else 5.4
        c = V((r * math.cos(a), r * math.sin(a), 0))
        m.at(MOVE(*c) @ ROT(math.degrees(a) + 40 * i, "Z"))
        m.vine([(0, 0, 0), (0.05, 0, 0.5), (0, 0, 0.95)], 0.13, 0.1)
        for s in (-1, 1):
            m.leaf((0, 0, 0.9), (1.05 * s, 0, 1.55), (0, 1, 0), 0.62, (0, 0, 0.2), thick=0.2, lo=0.2)


def bramble(m):
    """Lane vines, 20 studs long (Y -10 to 10), braided, with gold thorns and leaves. The clip grows it out of the die along -Y."""
    n = 26
    for j, (r, th) in enumerate(((1.9, 0.62), (1.9, 0.5), (1.2, 0.4))):
        a0 = math.tau * j / 3
        p = []
        for i in range(n + 1):
            y, a = 10 - 20 * i / n, a0 + math.tau * 2.1 * i / n
            k = min(1, 0.35 + i / 7) * (1 - 0.35 * max(0, i / n - 0.7) / 0.3)
            p.append((r * k * math.cos(a) * 1.35, y, 0.95 + r * k * 0.75 * math.sin(a)))
        m.vine(p, th, 0.12)
        for i in range(2 + j, n - 1, 4):
            q, a = V(p[i]), a0 + math.tau * 2.1 * i / n
            d = V((math.cos(a), -0.35, math.sin(a))).normalized()
            m.spike(q + d * 0.15, d, 0.2, 0.95, (0, -0.25, 0), rows=("gold", "amber"), n=4, lo=0.2)
        for i in range(4 + j, n - 1, 5):
            q, a = V(p[i]), a0 + math.tau * 2.1 * i / n + 0.8
            d = V((math.cos(a), -0.9, math.sin(a))).normalized()
            m.leaf(q, q + d * 1.9, (0, 0.6, 1), 0.85, thick=0.2, lo=0.25)


def bolt(m):
    m.octa((0, 0, 0), 0.52, gr("gold", 0.95), gr("gold", 0.6), 0.75, n=6)
    for i in range(4):
        a = math.tau * i / 4
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.leaf(d * 0.35 - V((0, 0, 0.1)), d * 1.35 + V((0, 0, 0.45)) + s * 0.4, s, 0.6, thick=0.2, lo=0.25)


PROPS = {
    "Joker": {"JokerCards": cards, "JokerCrown": crown, "JokerCard": card, "JokerFan": fan, "JokerHalfPink": half("pink"), "JokerHalfGold": half("gold"), "JokerStorm": storm},
    "Growth": {"GrowWings": wings, "GrowGarden": garden, "GrowVines": vines, "GrowTwist": twist, "GrowBlossom": blossom, "GrowBud": bud, "GrowSeed": seed, "GrowThorns": thorns,
               "GrowRoots": roots, "GrowPod": pod, "GrowSprouts": sprouts, "GrowBramble": bramble, "GrowBolt": bolt},
}


GROUPS = [(TEX[d], os.path.join(OUT, FOLDER[d], "props"), PROPS[d], lambda: Mesh(gr)) for d in PROPS]
export(GROUPS, os.path.join(OUT, "joker_growth_props.json"), sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None)
