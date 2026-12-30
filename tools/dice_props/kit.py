"""Shared mesh kit of the modelled dice effect props (tools/gen_joker_growth_props.py, tools/gen_dice_props.py). Runs inside Blender.
Blender (x, y, z) arrives in Roblox as (-x, z, y); front = -Y = Roblox -Z. Studs at the 4-stud die."""
import json, math, os

import bmesh
import bpy
from mathutils import Matrix, Vector as V


class Mesh:
    """Faceted mesh builder. g(row, u) -> uv of colour row `row` at brightness u (0 dark, 1 bright)."""

    def __init__(self, g):
        self.g = g
        self.v, self.f, self.uv, self.m = [], [], [], Matrix()

    def face(self, pts, uvs):
        n = len(self.v)
        self.v += [self.m @ V(p) for p in pts]
        self.f.append(tuple(range(n, n + len(pts))))
        self.uv.append(uvs if isinstance(uvs, list) else [uvs] * len(pts))

    def at(self, m):
        self.m = m
        return self

    def octa(self, c, r, uv, dark=None, h=None, n=4):
        h, c = h or r, V(c)
        ring = [c + V((r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n), 0)) for i in range(n)]
        for i in range(n):
            a, b = ring[i], ring[(i + 1) % n]
            self.face([a, b, c + V((0, 0, h))], uv)
            self.face([b, a, c - V((0, 0, h))], dark or uv)

    def tube(self, path, radii, uvf, n=5, flat=None):
        """Swept tube. flat = (side vector, thickness ratio) turns it into a faceted leaf blade. uvf(t, k) -> uv of ring position t, facet k."""
        path = [V(p) for p in path]
        rings, m = [], len(path)
        prev = None
        for i, p in enumerate(path):
            d = (path[min(i + 1, m - 1)] - path[max(i - 1, 0)]).normalized()
            s = V(flat[0]) if flat else (prev if prev is not None else V((0.31, 0.17, 0.93)))
            s = (s - d * s.dot(d)).normalized()
            prev = s
            q = d.cross(s)
            k = flat[1] if flat else 1
            nn = 4 if flat else n
            rings.append([p + (s * math.cos(math.tau * j / nn) + q * math.sin(math.tau * j / nn) * k) * radii[i] for j in range(nn)])
        nn = len(rings[0])
        for i in range(m - 1):
            t0, t1 = i / (m - 1), (i + 1) / (m - 1)
            for j in range(nn):
                a, b, c, d = rings[i][j], rings[i][(j + 1) % nn], rings[i + 1][(j + 1) % nn], rings[i + 1][j]
                u0, u1 = uvf(t0, j), uvf(t1, j)
                if radii[i + 1] < 1e-3:
                    self.face([a, b, path[i + 1]], [u0, u0, u1])
                elif radii[i] < 1e-3:
                    self.face([path[i], c, d], [u0, u1, u1])
                else:
                    self.face([a, b, c, d], [u0, u0, u1, u1])
        for i, ring in ((0, list(reversed(rings[0]))), (m - 1, rings[-1])):
            if radii[i] >= 1e-3:
                self.face(ring, uvf(i / (m - 1), 0))

    def leaf(self, base, tip, side, width, bend=(0, 0, 0), rows=("leaf", "shade"), thick=0.16, lo=0.0, hi=1.0):
        """Broad pointed blade: light half / dark half, dark at the stem and bright at the tip."""
        base, tip, bend = V(base), V(tip), V(bend)
        ts = (0, 0.16, 0.42, 0.72, 1)
        ws = (0.12, 0.62, 1.0, 0.68, 0)
        path = [base.lerp(tip, t) + bend * math.sin(math.pi * t) for t in ts]
        self.tube(path, [w * width / 2 for w in ws], lambda t, k: self.g(rows[0] if k in (0, 3) else rows[1], lo + (hi - lo) * ts[round(t * 4)]), flat=(side, thick))

    def vine(self, path, r0, r1, row="vine", n=5):
        m = len(path)
        rad = [r0 + (r1 - r0) * i / (m - 1) for i in range(m)]
        self.tube(path, rad, lambda t, k: self.g(row if k % 2 else "shade", 0.25 + 0.75 * t), n=n)

    def spike(self, base, d, r, h, bend=(0, 0, 0), rows=("leaf", "shade"), n=6, lo=0.12):
        base, d, bend = V(base), V(d), V(bend)
        path = [base + d * (h * t) + bend * t * t for t in (0, 0.35, 0.72, 1)]
        self.tube(path, [r, r * 0.92, r * 0.5, 0], lambda t, k: self.g(rows[k % len(rows)], lo + (1 - lo) * t), n=n)


ROT = lambda deg, ax: Matrix.Rotation(math.radians(deg), 4, ax)
MOVE = lambda *p: Matrix.Translation(p)


def build(name, draw, mat, new):
    m = new()
    draw(m)
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in m.v], [], m.f)
    uv = me.uv_layers.new(name="UVMap")
    for p, us in zip(me.polygons, m.uv):
        for li, u in zip(p.loop_indices, us):
            uv.data[li].uv = u
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    c = [V(b) for b in o.bound_box]
    lo, hi = [min(v[i] for v in c) for i in range(3)], [max(v[i] for v in c) for i in range(3)]
    mid = [(a + b) / 2 for a, b in zip(lo, hi)]
    size = [b - a for a, b in zip(lo, hi)]
    return o, len(me.polygons), [round(size[0], 4), round(size[2], 4), round(size[1], 4)], [round(-mid[0], 3), round(mid[2], 3), round(mid[1], 3)]


def export(groups, info_path, sheet=None):
    """groups = [(texture png, fbx folder, {prop name: draw(mesh)}, mesh factory)]."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    info, x = {}, 0
    for tex, folder, items, new in groups:
        mat = bpy.data.materials.new(os.path.basename(folder))
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(tex)
        nt.links.new(t.outputs[0], bsdf.inputs["Base Color"])
        nt.links.new(t.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 0.35
        bsdf.inputs["Roughness"].default_value = 0.7
        os.makedirs(folder, exist_ok=True)
        for name, draw in items.items():
            o, tris, size, mid = build(name, draw, mat, new)
            info[name] = {"tris": tris, "size": size, "centre": mid}
            for q in sc.objects:
                q.select_set(q is o)
            bpy.context.view_layer.objects.active = o
            bpy.ops.export_scene.fbx(filepath=os.path.join(folder, name + ".fbx"), use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z",
                                     axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE", bake_anim=False, path_mode="AUTO")
            k = 8 / max(size)
            o.scale = (k, k, k)
            i = x
            o.location = V(((i % 5) * 10, (i // 5) * 11, 0)) - V((-mid[0], mid[2], mid[1])) * k
            x += 1
    json.dump(info, open(info_path, "w"), indent=1)
    for n, i in info.items():
        print("PROP", n, i)
    if sheet:
        w = bpy.data.worlds.new("w")
        sc.world = w
        w.use_nodes = True
        next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.05, 0.05, 0.08, 1)
        for e, r in ((2.4, (0.5, 0.35, 0.3)), (0.8, (1.1, -0.6, 2))):
            l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN"))
            l.data.energy, l.rotation_euler = e, r
            sc.collection.objects.link(l)
        c = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
        sc.collection.objects.link(c)
        sc.camera = c
        c.data.type, c.data.ortho_scale = "ORTHO", 52
        aim = V((20, 16.5, 0))
        c.location = aim + V((0, -40, 45))
        c.rotation_euler = (aim - c.location).to_track_quat("-Z", "Y").to_euler()
        sc.view_settings.view_transform = "Standard"
        sc.render.resolution_x, sc.render.resolution_y = 1600, 1250
        sc.render.filepath = sheet
        bpy.ops.render.render(write_still=True)



# ---- shared palette + shapes of the per-die prop files (tools/dice_props/<ID>.py) ---------------------------------------------
# One 1024 texture serves every die: 4 x 32 colour ramps, dark -> bright. APPEND ONLY: meshes carry the slot in their UVs.
RAMPS = [
    ("iron", "#1E1B26", "#4A4558", "#A59EBB"), ("fire", "#C23A02", "#FF8A1A", "#FFE9A0"), ("ember", "#6E1D04", "#DD4501", "#FF9A2E"), ("gold", "#9A5E0C", "#FFC02E", "#FFF4CF"),
    ("sun", "#D9730A", "#FFB300", "#FFF1B8"), ("rust", "#5E0F0C", "#B3261E", "#F2643C"), ("crimson", "#4A0610", "#C01228", "#FF5A64"), ("hot", "#B01030", "#FF4A6E", "#FFE5F1"),
    ("dark", "#0C060C", "#241219", "#5A2A38"), ("red", "#7A0A1E", "#FF2D55", "#FFC2CC"), ("blue", "#0E3A94", "#2D8CFF", "#C6E6FF"), ("violet", "#4A12A0", "#B845F0", "#F3D4FF"),
    ("void", "#07040F", "#1C1138", "#4E3A8C"), ("white", "#9AA6BC", "#E8EEF8", "#FFFFFF"), ("steel", "#3A4252", "#8C98AE", "#E4ECF8"), ("magenta", "#7A1050", "#E0359A", "#FFD0EC"),
    ("mint", "#0F6B4C", "#7CFFB2", "#E8FFF2"), ("teal", "#0B4F4C", "#20CEB1", "#B9FFF0"), ("cyan", "#0B5A78", "#40E4F5", "#E0FCFF"), ("ice", "#2C6C9C", "#8FDCF8", "#F4FCFF"),
    ("navy", "#050B1C", "#122347", "#41629E"), ("green", "#17492C", "#4FB56A", "#CFF7C0"), ("lime", "#4B6A12", "#B4DE28", "#F4FFBE"), ("jade", "#12493A", "#55A883", "#D2F5E4"),
    ("bone", "#8C7756", "#E6D6B2", "#FFFBEE"), ("wood", "#2B180E", "#6E4426", "#B98455"), ("stone", "#2E2B33", "#6E6A78", "#BDB9C6"), ("brass", "#5A3A10", "#B8862F", "#F3D48A"),
    ("pink", "#A02870", "#FF7AC8", "#FFE4F4"), ("rose", "#7E1B40", "#E65C8E", "#FFD0E0"), ("lilac", "#5B468C", "#A893DC", "#F0E8FF"), ("indigo", "#1C2A8A", "#5A6CF0", "#D6DCFF"),
    ("shadow", "#08040F", "#1E0F33", "#5A2C96"), ("wine", "#2C0410", "#6E0A22", "#B8304A"), ("coal", "#0B090A", "#201B1D", "#5C5254"), ("paper", "#A88C5C", "#F0DEB0", "#FFF9E6"),
    ("purple", "#2E0C5C", "#7D30D5", "#D9AEFF"), ("orange", "#8A2C06", "#F2772B", "#FFD0A0"), ("yellow", "#B07A00", "#FFD91A", "#FFFBC8"), ("aqua", "#0C3F86", "#38A8FF", "#D4F2FF"),
    # bosses (tools/dice_props/<three letters>.py)
    ("chitin", "#1B1426", "#54406C", "#A08CC0"), ("mauve", "#3E2E66", "#8468B4", "#C9B4EC"), ("hexrock", "#2A1638", "#5C3A78", "#A98BCB"), ("moss", "#2A3A14", "#6C8A34", "#C4DC7C"),
    ("bark", "#2A1A18", "#5E4540", "#A98C7C"),
    ("cerise", "#4A0A2C", "#C21760", "#FF6AA8"), ("amethyst", "#3C0C6E", "#A02CE8", "#E9A4FF"), ("plum", "#2A0A4A", "#6E22A0", "#C070E8"), ("basalt", "#17131A", "#3A323C", "#7A6E78"),
    ("sea", "#063447", "#15879A", "#6FE3DC"), ("coral", "#7E1C33", "#DE4C68", "#FF9AA2"), ("root", "#1E141B", "#4B3542", "#8F7080"), ("clay", "#453A72", "#8E7EBE", "#CFC2EC"), ("slate", "#262A48", "#5A6392", "#A3ACD4"),
    ("neon", "#1C8A34", "#58F25C", "#E6FFD2"),
    ("copper", "#4A2113", "#B8622F", "#F2B07C"),
    # Legends of Uruk
    ("terra", "#6B3A22", "#C98B5E", "#F3D2AC"), ("lapis", "#142A6E", "#2F56B0", "#93B8F5"), ("dawn", "#8E3A52", "#F27C8D", "#FFDDD2"), ("ash", "#3C4348", "#9FB3B8", "#EAF2F3"),
    ("reed", "#4C5A22", "#8FA65A", "#DDE4A6"), ("cedar", "#1C3F26", "#3F7A4A", "#A8CF8E"), ("sand", "#8C6A3A", "#D9B97A", "#FBECC4"), ("tar", "#0A0F10", "#1B2A2C", "#4A6A6A"),
    ("loam", "#451409", "#A8452B", "#F09A72"), ("meadow", "#1C4710", "#5DA524", "#CDF45E"),
    ("gloom", "#141821", "#485163", "#A2ADC0"), ("pitch", "#090A10", "#1E212C", "#4C5364"),
]
ROW = {r[0]: i for i, r in enumerate(RAMPS)}
SUN = V((-0.45, -0.55, 0.75)).normalized()  # painted light: upper left, towards the viewer


def ramp_uv(row, u):
    i = ROW[row]
    return ((i // 32 + 0.06 + 0.88 * min(1, max(0, u))) / 4, 1 - (i % 32 + 0.5) / 32)


def draw_palette(path):
    from PIL import Image
    hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
    im = Image.new("RGB", (1024, 1024))
    for n, (_, *stops) in enumerate(RAMPS):
        a, b, c = map(hx, stops)
        for x in range(256):
            t = min(1, max(0, (x / 255 - 0.06) / 0.88))
            p, q, k = (a, b, t * 2) if t < 0.5 else (b, c, t * 2 - 1)
            im.paste(tuple(round(p[i] + (q[i] - p[i]) * k) for i in range(3)), (n // 32 * 256 + x, n % 32 * 32, n // 32 * 256 + x + 1, n % 32 * 32 + 32))
    im.save(path)


class Prop(Mesh):
    """Shapes painted by their own facing (SUN). Every shape is closed: Roblox draws one side only."""

    def __init__(self):
        super().__init__(ramp_uv)

    def lit(self, pts, row, out, u=0.5, k=0.42):
        """Face whose brightness follows its normal; `out` = a direction that points away from the solid."""
        q = [V(p) for p in pts]
        n = sum(((q[i] - q[0]).cross(q[i + 1] - q[0]) for i in range(1, len(q) - 1)), V())
        n = n.normalized() if n.length > 1e-9 else V((0, 0, 1))
        if n.dot(V(out)) < 0:
            n = -n
        self.face(pts, self.g(row, u + k * n.dot(SUN)))

    def ribbon(self, path, widths, normal, thick, rows, lo=0.15, hi=1.0, side=None):
        """Two-tone blade along any path: outer half rows[0], inner half rows[1], ridge along `normal`, dark start, bright end.
        side = fixed width direction instead: a sheet that may curl over (`normal` is unused then)."""
        path, N, m = [V(p) for p in path], V(normal).normalized(), len(path)
        secs = []
        for i, p in enumerate(path):
            d = (path[min(i + 1, m - 1)] - path[max(i - 1, 0)]).normalized()
            if side:
                N = V(side).cross(d).normalized()
            s = d.cross(N).normalized()
            w = widths[i]
            secs.append([p + s * w / 2, p + N * thick * min(1, w * 2) / 2, p - s * w / 2, p - N * thick * min(1, w * 2) / 2])
        for i in range(m - 1):
            u0, u1 = lo + (hi - lo) * i / (m - 1), lo + (hi - lo) * (i + 1) / (m - 1)
            for j in range(4):
                r = rows[0] if j in (0, 3) else rows[1]
                a, b, c, d = secs[i][j], secs[i][(j + 1) % 4], secs[i + 1][(j + 1) % 4], secs[i + 1][j]
                if widths[i + 1] < 1e-3:
                    self.face([a, b, path[i + 1]], [self.g(r, u0), self.g(r, u0), self.g(r, u1)])
                elif widths[i] < 1e-3:
                    self.face([path[i], c, d], [self.g(r, u0), self.g(r, u1), self.g(r, u1)])
                else:
                    self.face([a, b, c, d], [self.g(r, u0), self.g(r, u0), self.g(r, u1), self.g(r, u1)])
        for i in (0, m - 1):
            if widths[i] >= 1e-3:
                self.face(secs[i], self.g(rows[1], lo if i == 0 else hi))

    def arc(self, r, a0, a1, w, rows, thick=0.25, n=8, axes=((1, 0, 0), (0, 0, 1)), c=(0, 0, 0), grow=0.0, peak=0.5, lo=0.15, hi=1.0, ends=(0, 0)):
        """Crescent blade: degrees a0 -> a1 on a circle spanned by `axes`; widest at `peak`; grow = radius gained over the arc."""
        X, Y, C = V(axes[0]), V(axes[1]), V(c)
        path, ws = [], []
        for i in range(n + 1):
            t = i / n
            a = math.radians(a0 + (a1 - a0) * t)
            path.append(C + (X * math.cos(a) + Y * math.sin(a)) * (r + grow * t))
            k = t / peak if t < peak else (1 - t) / (1 - peak)
            e = ends[0] if t < peak else ends[1]
            ws.append(w * (e + (1 - e) * math.sin(math.pi / 2 * max(0, k))))
        ws = [0 if x < 1e-6 else x for x in ws]
        self.ribbon(path, ws, X.cross(Y), thick, rows, lo, hi)

    def flame(self, base, h, w, sway=0.25, rows=("fire", "ember"), normal=(0, -1, 0), up=(0, 0, 1), thick=0.5, lo=0.05, hi=1.0):
        """Curved flame tongue standing on `base`."""
        B0, U, N = V(base), V(up).normalized(), V(normal)
        S = U.cross(N).normalized()
        ts = (0, 0.14, 0.34, 0.58, 0.8, 1)
        ws = (0.35, 0.85, 1.0, 0.68, 0.32, 0)
        self.ribbon([B0 + U * h * t + S * h * sway * (0.55 * math.sin(math.tau * 0.75 * t) + 0.25 * t) for t in ts], [w * k for k in ws], N, w * thick, rows, lo, hi)

    def slab(self, pts, thick, row, edge=None, u=0.5, k=0.42):
        """Thick panel over any (nearly flat) outline."""
        q = [V(p) for p in pts]
        n = sum(((q[i] - q[0]).cross(q[i + 1] - q[0]) for i in range(1, len(q) - 1)), V()).normalized() * thick / 2
        c = sum(q, V()) / len(q)
        self.lit([p + n for p in q], row, n, u, k)
        self.lit([p - n for p in q], row, -n, u, k)
        for i in range(len(q)):
            a, b = q[i], q[(i + 1) % len(q)]
            self.lit([a + n, b + n, b - n, a - n], edge or row, (a + b) / 2 - c, u, k)

    def plate(self, poly, depth, row, bevel=0.25, face=None, u=0.5, k=0.42, y=0.0):
        """Jewel-cut plaque: outline of (x, z) in the front plane, bevelled facets rise to a smaller face."""
        c = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
        inn = [(c[0] + (p[0] - c[0]) * (1 - bevel), c[1] + (p[1] - c[1]) * (1 - bevel)) for p in poly]
        for s in (-1, 1):
            f = y + s * depth / 2
            for i in range(len(poly)):
                j = (i + 1) % len(poly)
                m = ((poly[i][0] + poly[j][0]) / 2 - c[0], s * depth, (poly[i][1] + poly[j][1]) / 2 - c[1])
                self.lit([(poly[i][0], y, poly[i][1]), (poly[j][0], y, poly[j][1]), (inn[j][0], f, inn[j][1]), (inn[i][0], f, inn[i][1])], row, m, u, k)
            self.lit([(p[0], f, p[1]) for p in inn], face or row, (0, s, 0), u + 0.12, k * 0.6)

    def gem(self, c, r, h, row, n=4, turn=0.0, u=0.5):
        """Long crystal."""
        c = V(c)
        ring = [c + V((r * math.cos(turn + math.tau * i / n), r * math.sin(turn + math.tau * i / n), 0)) for i in range(n)]
        for i in range(n):
            a, b = ring[i], ring[(i + 1) % n]
            for s in (1, -1):
                t = c + V((0, 0, h * s))
                self.lit([a, b, t], row, (a + b) / 2 - c + V((0, 0, r * s * 0.5)), u, 0.45)

    def orb(self, c, r, row, sub=1, sq=(1, 1, 1), u=0.5, k=0.45):
        """Faceted ball (sub 1 = 80 faces, 0 = 20)."""
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1)
        c = V(c)
        for f in bm.faces:
            pts = [c + V((v.co.x * sq[0], v.co.y * sq[1], v.co.z * sq[2])) * r for v in f.verts]
            self.lit(pts, row, sum(pts, V()) / 3 - c, u, k)
        bm.free()

    def box(self, c, s, row, u=0.5, k=0.42, chamfer=0.0):
        """Box; chamfer cuts the 12 edges (fraction of the shortest side)."""
        c, h = V(c), V(s) / 2
        e = chamfer * min(h) * 2
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2)
        for v in bm.verts:
            v.co = V((v.co.x * h.x, v.co.y * h.y, v.co.z * h.z))
        if e:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=e, segments=1, affect="EDGES")
        for f in bm.faces:
            self.lit([c + v.co for v in f.verts], row, f.normal, u, k)
        bm.free()

    def hoop(self, r, w, h, row, n=24, a0=0, a1=360, z=0.0, wob=None, u=0.55, k=0.4):
        """Flat ring on the floor (XY plane), bevelled; wob(i) scales the outer radius of step i (blazing or toothed rims)."""
        full = abs(a1 - a0) >= 359.9
        P = []
        for i in range(n if full else n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            d, ro = V((math.cos(a), math.sin(a), 0)), r * (wob(i) if wob else 1)
            Z = V((0, 0, z))
            P.append((d * ro + Z, d * (r - w / 2) + Z + V((0, 0, h)), d * (r - w) + Z, d))
        m = len(P)
        for i in range(m if full else m - 1):
            a, b = P[i], P[(i + 1) % m]
            d = a[3] + b[3]
            self.lit([a[0], b[0], b[1], a[1]], row, d + V((0, 0, 1)), u, k)
            self.lit([a[1], b[1], b[2], a[2]], row, V((0, 0, 1)) - d, u, k)
            self.lit([a[0], b[0], b[2], a[2]], row, (0, 0, -1), u, k)
        if not full:
            for e, s in ((P[0], -1), (P[-1], 1)):
                self.lit(e[:3], row, V((-e[3].y, e[3].x, 0)) * s * (1 if a1 > a0 else -1), u, k)

    def star(self, n, ro, ri, depth, row, face=None, turn=90, c=(0, 0), y=0.0, u=0.5):
        """Faceted star in the front plane: 2n points around a raised centre."""
        pts = []
        for i in range(2 * n):
            a, r = math.radians(turn + 180 * i / n), ri if i % 2 else ro
            pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
        for s in (-1, 1):
            t = (c[0], y + s * depth / 2, c[1])
            for i in range(2 * n):
                p, q = pts[i], pts[(i + 1) % (2 * n)]
                m = V((q[1] - p[1], 0, p[0] - q[0]))
                m = m if m.dot(V((p[0] - c[0], 0, p[1] - c[1]))) > 0 else -m
                self.lit([(p[0], y, p[1]), (q[0], y, q[1]), t], (face if face and i % 2 else row), m.normalized() + V((0, s * 0.6, 0)), u, 0.5)


    def lathe(self, prof, n=16, c=(0, 0, 0), turn=0.0, u=0.5, k=0.42):
        """Turned body round Z: prof = [(radius, z, row of the band that follows)] from the top of the axis to the bottom."""
        C = V(c)
        d = [V((math.cos(turn + math.tau * i / n), math.sin(turn + math.tau * i / n), 0)) for i in range(n)]
        for (r0, z0, row), (r1, z1, _) in zip(prof, prof[1:]):
            for i in range(n):
                a, b = d[i], d[(i + 1) % n]
                pts = [a * r0 + V((0, 0, z0)), b * r0 + V((0, 0, z0)), b * r1 + V((0, 0, z1)), a * r1 + V((0, 0, z1))]
                pts = [p + C for j, p in enumerate(pts) if not (r0 < 1e-6 and j == 1) and not (r1 < 1e-6 and j == 2)]
                self.lit(pts, row, (a + b) / 2 * (z0 - z1) + V((0, 0, r1 - r0)), u, k)

    def around(self, n, draw, base=None, a0=0.0, sweep=360.0):
        """draw(i) n times round Z. `base` (matrix) goes on last, e.g. ROT(90, "X") stands the ring up in the front plane."""
        for i in range(n):
            self.at((base or Matrix()) @ Matrix.Rotation(math.radians(a0 + sweep * i / n), 4, "Z"))
            draw(i)
        self.at(Matrix())

    def cone(self, h, r0, r1, row, n=9, w=0.42, z=0.0, lo=0.95, hi=0.2):
        """Light cone of thin slats: radius r0 at height z + h, r1 at z."""
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            w0, w1 = math.tau * r0 / n * w, math.tau * r1 / n * w
            t, b = d * r0 + V((0, 0, z + h)), d * r1 + V((0, 0, z))
            q = d * 0.09
            hu, lu = self.g(row, lo), self.g(row, hi)
            self.face([t - s * w0 / 2, t + s * w0 / 2, b + s * w1 / 2, b - s * w1 / 2], [hu, hu, lu, lu])
            for k in (-1, 1):
                self.face([t + s * w0 / 2 * k, t - q, b - q, b + s * w1 / 2 * k], [hu, hu, lu, lu])
            self.face([t - s * w0 / 2, t + s * w0 / 2, t - q], hu)
            self.face([b - s * w1 / 2, b + s * w1 / 2, b - q], lu)

    def sword(self, L=3.2, w=0.42, blade=("white", "steel"), guard="gold", gem="red", grip="dark", gw=1.1):
        """Longsword: guard at the origin, blade along +Z, flat side to the viewer."""
        self.ribbon([(0, 0, 0.1), (0, 0, L * 0.3), (0, 0, L * 0.82), (0, 0, L)], [w, w * 0.94, w * 0.8, 0], (0, -1, 0), 0.4, blade, 0.45, 1.0)
        self.plate([(-gw / 2, 0.16), (-gw * 0.15, 0.1), (gw * 0.15, 0.1), (gw / 2, 0.16), (gw * 0.4, -0.1), (0, -0.2), (-gw * 0.4, -0.1)], 0.3, guard)
        self.box((0, 0, -0.48), (0.16, 0.16, 0.62), grip)
        self.gem((0, 0, -0.92), 0.2, 0.26, gem)
        self.gem((0, -0.12, 0), 0.17, 0.2, gem)

    def link(self, L, row, r=0.11, w=0.42, n=4):
        """One chain link along X, centred."""
        P = [(-L / 2, 0, 0), (-L / 4, 0, w / 2), (L / 4, 0, w / 2), (L / 2, 0, 0), (L / 4, 0, -w / 2), (-L / 4, 0, -w / 2)]
        for i in range(6):
            a, b = V(P[i]), V(P[(i + 1) % 6])
            d = (b - a) * 0.08
            self.tube([a - d, b + d], [r, r], lambda t, k: self.g(row, 0.35 + 0.15 * k), n=n)

    def chunk(self, c, r, row, seed=0, u=0.5):
        """Irregular rock."""
        c, bm = V(c), bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
        for i, v in enumerate(bm.verts):
            v.co *= r * (0.78 + 0.34 * abs(math.sin(i * 2.7 + seed * 1.9)))
        for f in bm.faces:
            self.lit([c + v.co for v in f.verts], row, f.normal, u, 0.45)
        bm.free()

    def cracks(self, r0, r1, n, row, w=0.3, z=0.05, seed=0, kinks=3):
        """Zigzag floor cracks running outwards."""
        for i in range(n):
            a = math.tau * (i + 0.3 * math.sin(i * 3.1 + seed)) / n
            L = r0 + (r1 - r0) * (0.72 + 0.28 * math.sin(i * 2.3 + seed + 1))
            path = []
            for j in range(kinks + 1):
                t = j / kinks
                b = a + (0.16 if j % 2 else -0.1) * (1 if i % 2 else -1) * (0 if j == 0 else 1)
                rr = r0 + (L - r0) * t
                path.append((rr * math.cos(b), rr * math.sin(b), z))
            self.ribbon(path, [w * (1 - j / kinks) for j in range(kinks + 1)], (0, 0, 1), 0.3, (row, row), 1.0, 0.35)

    def bolt(self, pts, w, rows, normal=(0, -1, 0), lo=0.4, hi=1.0):
        """Zigzag lightning through the points."""
        n = len(pts)
        self.ribbon(pts, [0 if i in (0, n - 1) else w * (1.0 - 0.45 * i / n) for i in range(n)], normal, 0.5, rows, lo, hi)

    def chain(self, path, row, L=0.95, r=0.12, w=0.5):
        """Chain of links along a polyline; every second link is turned a quarter."""
        base, P = self.m.copy(), [V(p) for p in path]
        step, left, k = L * 0.7, 0.0, 0
        for a, b in zip(P, P[1:]):
            d = b - a
            X = d.normalized()
            Y = X.cross(V((0.13, 0.21, 0.97)) if abs(X.z) < 0.9 else V((0, 1, 0))).normalized()
            R = Matrix((X, Y, X.cross(Y))).transposed().to_4x4()
            t = left
            while t < d.length:
                self.at(base @ Matrix.Translation(a + X * t) @ R @ Matrix.Rotation(math.radians(20 + 90 * (k % 2)), 4, "X"))
                self.link(L, row, r, w, 3)
                t += step
                k += 1
            left = t - d.length
        self.at(base)

    def place(self, base, draw):
        """A whole finished shape at `base` (draw may set its own matrices)."""
        p = Prop()
        draw(p)
        n = len(self.v)
        self.v += [self.m @ base @ v for v in p.v]
        self.f += [tuple(i + n for i in f) for f in p.f]
        self.uv += p.uv

    def coin(self, r=1.0, row="gold", n=12, mark="sun", c=(0, 0, 0)):
        """Thick coin facing the viewer: raised rim, sunk face, square mark."""
        base = self.m.copy()
        self.at(base @ Matrix.Translation(c) @ Matrix.Rotation(math.radians(90), 4, "X"))
        t = r * 0.16
        self.lathe([(0, t * 0.5, row), (r * 0.72, t * 0.5, mark), (r * 0.78, t, row), (r * 0.95, t, row), (r, t * 0.6, row), (r, -t * 0.6, row), (r * 0.95, -t, row), (r * 0.78, -t, mark), (r * 0.72, -t * 0.5, row), (0, -t * 0.5, row)], n, u=0.34)
        self.box((0, 0, 0), (r * 0.5, r * 0.5, t * 1.9), mark, 0.4)
        self.at(base)

    def outline(self, pts, w, thick, row, normal=(0, -1, 0), u=0.5):
        """Closed glowing line through the points (constant width)."""
        q = [V(p) for p in pts]
        N = V(normal)
        for a, b in zip(q, q[1:] + q[:1]):
            d = (b - a).normalized()
            s, e = d.cross(N) * w / 2, d * w * 0.4
            self.slab([a - e + s, b + e + s, b + e - s, a - e - s], thick, row, None, u, 0.25)

    def flower(self, n, r, w, rows, core="sun", normal=(0, 0, 1), lift=0.35, notch=False):
        """Blossom facing `normal`: n two-tone petals round a faceted heart."""
        base = self.m.copy()
        R = V(normal).to_track_quat("Z", "Y").to_matrix().to_4x4()
        for i in range(n):
            self.at(base @ R @ Matrix.Rotation(math.tau * i / n, 4, "Z"))
            p = [(0.15 * r, 0, 0), (0.45 * r, 0, lift * r * 0.35), (0.78 * r, 0, lift * r * 0.7), (r, 0, lift * r)]
            self.ribbon(p, [w * 0.35, w, w * 0.95, w * 0.35 if notch else 0], (0, 0, 1), 0.22, rows, 0.35, 0.95)
        self.at(base @ R)
        self.orb((0, 0, 0.08 * r), 0.2 * r, core, 0, sq=(1, 1, 0.7), u=0.6)
        self.at(base)

    def loop(self, r, rad, row, n=24, u=0.6, rz=None):
        """Thin round ring in the XY plane; rz stretches it to an ellipse (Y radius)."""
        rz = rz or r
        p = [(r * math.cos(math.tau * i / n), rz * math.sin(math.tau * i / n), 0) for i in range(n + 1)]
        self.tube(p, [rad] * (n + 1), lambda t, k: self.g(row, u + 0.12 * (k - 1.5)), n=4)

    def hand(self, row, curl=0.0, spread=6.0, cuff=None, u=0.5, thumb=35.0):
        """Open right hand: fingers up (+Z), palm to -Y, wrist at the origin, about 4 studs tall; curl bends the fingers to the palm."""
        base = self.m.copy()
        self.box((0, 0, 0.15), (1.25, 0.7, 0.9), row, u - 0.05, chamfer=0.14)
        self.box((0, 0, 1.2), (1.9, 0.68, 1.6), row, u, chamfer=0.16)
        for i in range(4):
            q = base @ MOVE(-0.72 + 0.48 * i, 0, 1.9) @ ROT(spread * (i - 1.5), "Y")
            k = (0.86, 1.0, 0.94, 0.76)[i]
            for j in range(3):
                q = q @ ROT(curl, "X")
                ln = (0.8, 0.62, 0.5)[j] * k
                self.at(q)
                self.box((0, 0, ln / 2), (0.42 - 0.04 * j, 0.46 - 0.05 * j, ln * 1.12), row, u + 0.04 * j, chamfer=0.2)
                q = q @ MOVE(0, 0, ln)
        q = base @ MOVE(-0.85, -0.12, 0.75) @ ROT(-thumb, "Y")
        for j in range(2):
            q = q @ ROT(curl * 0.8, "X")
            self.at(q)
            self.box((0, 0, 0.42), (0.46 - 0.05 * j, 0.5 - 0.05 * j, 0.92), row, u, chamfer=0.2)
            q = q @ MOVE(0, 0, 0.8) @ ROT(thumb * 0.5, "Y")
        self.at(base)
        if cuff:
            self.lathe([(0, 0.05, cuff), (0.98, 0.05, cuff), (1.08, -0.15, cuff), (0.98, -0.42, cuff), (0, -0.42, cuff)], 8, u=0.45)


CIRC = lambda r, n, turn=0: [(r * math.cos(math.radians(turn + 360 * i / n)), r * math.sin(math.radians(turn + 360 * i / n))) for i in range(n)]
MIRROR = Matrix.Scale(-1, 4, (1, 0, 0))
