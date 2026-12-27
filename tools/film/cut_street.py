"""Street models of the Shibuya raid, cut into solid chunks for the drop films (Play/DropFilms): a slice slides off, a tower blows apart.

    blender -b --factory-startup -P tools/film/cut_street.py      -> Assets/Models/Dice/_films/STREET.fbx + STREET.json + STREET.png

Every chunk keeps the foot of its building as origin, so chunks placed at the same CFrame look like the whole building. Texture = the baked
image of the building (already uploaded with the raid map). Edge = the hot rim of the first cut. Names: <Prop><level><x half><y half>."""
import json, math, os, sys

import bmesh
import bpy
from mathutils import Matrix, Vector as V

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "Assets/Models/Worlds/_v2/R1_Shibuya/map/out")
OUT = os.path.join(ROOT, "Assets/Models/Dice/_films")


def plane(at, roll=0, pitch=0, axis="Z"):
    """A cut through `at`: its normal is `axis`, tilted by roll (about Y) and pitch (about X) degrees."""
    n = Matrix.Rotation(math.radians(roll), 3, "Y") @ Matrix.Rotation(math.radians(pitch), 3, "X") @ V({"X": (1, 0, 0), "Y": (0, 1, 0), "Z": (0, 0, 1)}[axis])
    return V(at), n


# prop: (asset, image id, level cuts from the bottom up, halves in x, halves in y, which level cut slides in the film)
CUTS = {
    "FlmOffice": ("OfficeBlock", 138306644787134, [plane((0, 0, 4.4), -9, 6), plane((0, 0, 8.6), 24, 8)], [plane((0.6, 0, 0), 12, 0, "X")], [plane((0, -0.2, 0), 0, 14, "Y")], 1),
    "FlmTower": ("CornerTower", 128662864257676, [plane((0, 0, 3.4), 7, 5), plane((0, 0, 6.6), -20, 7), plane((0, 0, 9.4), 8, -6), plane((0, 0, 12.0), -6, 9)], [plane((0.2, 0, 0), -9, 0, "X")], [plane((0, -0.4, 0), 0, -10, "Y")], 1),
    "FlmShop": ("StorefrontBay", 137156954239534, [plane((0, 0, 4.0), -15, 4)], [], [], 0),
    "FlmLamp": ("StreetLamp", 77937234857289, [plane((0, 0, 4.6), 28, 0)], [], [], 0),
}


def hull2d(pts):
    pts = sorted(set((round(x, 4), round(y, 4)) for x, y in pts))
    def half(ps):
        h = []
        for p in ps:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 1e-6:
                h.pop()
            h.append(p)
        return h[:-1]
    return half(pts) + half(pts[::-1])


def split(bm, co, no, keep_above, dark):
    """The part of bm on one side of the plane, closed with a flat cap; returns (bmesh or None, the outline of the cut)."""
    b = bm.copy()
    r = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=1e-5, plane_co=co, plane_no=no, clear_inner=keep_above, clear_outer=not keep_above)
    if not b.faces:
        b.free()
        return None, []
    cut = [g.co.copy() for g in r["geom_cut"] if isinstance(g, bmesh.types.BMVert)]
    ring = []
    if len(cut) >= 3:
        s = no.orthogonal().normalized()
        t = no.cross(s)
        ring = [co + s * x + t * y for x, y in hull2d([((p - co).dot(s), (p - co).dot(t)) for p in cut])]
        if len(ring) >= 3:
            f = b.faces.new([b.verts.new(p) for p in ring])
            f.normal_update()
            if (f.normal.dot(no) > 0) == keep_above:
                f.normal_flip()
            ly = b.loops.layers.uv.active
            for l in f.loops:
                l[ly].uv = dark
    return b, ring


def dark_uv(bm, img):
    """A UV of the building's own dark wall."""
    w, h = img.size
    px = img.pixels[:]
    ly = bm.loops.layers.uv.active
    shades = []
    for f in bm.faces:
        c = sum((l[ly].uv for l in f.loops), V((0, 0))) / len(f.loops)
        i = (min(h - 1, int(c.y * h)) * w + min(w - 1, int(c.x * w))) * 4
        shades.append((sum(px[i:i + 3]), tuple(c)))
    shades.sort()
    return shades[len(shades) // 6][1]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc, objs, info = bpy.context.scene, [], {}

    def put(name, bm, mat, image):
        me = bpy.data.meshes.new(name)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        me.materials.clear()
        me.materials.append(mat)
        o = bpy.data.objects.new(name, me)
        sc.collection.objects.link(o)
        lo, hi = [min(v.co[i] for v in me.vertices) for i in range(3)], [max(v.co[i] for v in me.vertices) for i in range(3)]
        mid = [(a + b) / 2 for a, b in zip(lo, hi)]
        info[name] = {"tris": len(me.polygons), "size": [round(hi[0] - lo[0], 4), round(hi[2] - lo[2], 4), round(hi[1] - lo[1], 4)],
                      "centre": [round(-mid[0], 3), round(mid[2], 3), round(mid[1], 3)], "image": image}
        objs.append(o)

    hot = bpy.data.materials.new("Hot")
    for prop, (asset, image, levels, xs, ys, slide) in CUTS.items():
        path = os.path.join(SRC, asset, asset + ".blend")
        with bpy.data.libraries.load(path) as (a, b):
            b.objects = [n for n in a.objects if n.startswith(asset)]
        body = next(o for o in b.objects if o.name.startswith(asset + "_Body"))
        glow = [o for o in b.objects if o and "_Glow" in o.name]
        bm = bmesh.new()
        bm.from_mesh(body.data)
        bm.transform(body.matrix_world)
        dark = dark_uv(bm, next(i for i in bpy.data.images if i.name.startswith(asset + "_tex")))
        mat = body.data.materials[0]
        parts = [("", bm)]
        for kind, cuts in (("L", levels), ("x", xs), ("y", ys)):
            for i, (co, no) in enumerate(cuts):
                out = []
                for tag, m in parts:
                    if kind == "L" and i and tag != str(i + 1):  # the levels below are finished
                        out.append((tag, m))
                        continue
                    lo, ring = split(m, co, no, False, dark)
                    hi, _ = split(m, co, no, True, dark)
                    m.free()
                    a, z = (str(i + 1), str(i + 2)) if kind == "L" else (tag + ("a" if kind == "x" else "f"), tag + ("b" if kind == "x" else "r"))
                    out += [(t, q) for t, q in ((a, lo), (z, hi)) if q]
                    if kind == "L" and i == slide and ring:  # the hot rim, a thin ring in the plane of the cut
                        e, c = bmesh.new(), sum(ring, V()) / len(ring)
                        n = len(ring)
                        for side in (0.05, -0.05) * 2:  # drawn from both sides
                            o_, i_ = [e.verts.new(c + (p - c) * 1.012 + no * side) for p in ring], [e.verts.new(c + (p - c) * 0.93 + no * side) for p in ring]
                            for j in range(n):
                                q = [o_[j], o_[(j + 1) % n], i_[(j + 1) % n], i_[j]]
                                e.faces.new(q if len(e.faces) < 2 * n else q[::-1])
                        put(prop + "Edge", e, hot, None)
                parts = out
        for tag, m in parts:
            put(prop + tag, m, mat, image)
        for g in glow:
            e = bmesh.new()
            e.from_mesh(g.data)
            e.transform(g.matrix_world)
            put(prop + "Glow", e, hot, None)
    os.makedirs(OUT, exist_ok=True)
    json.dump(info, open(os.path.join(OUT, "STREET.json"), "w"), indent=1)
    for o in bpy.data.objects:
        o.select_set(o in objs)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "STREET.fbx"), use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                             object_types={"MESH"}, mesh_smooth_type="FACE", bake_anim=False, path_mode="AUTO")
    # a picture: every building with its chunks pushed apart
    x = 0
    for prop in CUTS:
        mine = [o for o in objs if o.name.startswith(prop)]
        c = V((0, 0, 6))
        for o in mine:
            m = V((-info[o.name]["centre"][0], info[o.name]["centre"][2], info[o.name]["centre"][1]))
            o.location = V((x, 0, 0)) + (m - c) * 0.35
        x += 22
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type, cam.data.ortho_scale = "ORTHO", 88
    aim = V((33, 0, 7))
    cam.location = aim + V((-30, -80, 34))
    cam.rotation_euler = (aim - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 560
    sc.render.filepath = os.path.join(OUT, "STREET.png")
    bpy.ops.render.render(write_still=True)
    print("CUT", len(objs), "meshes", sum(i["tris"] for i in info.values()), "tris", sorted(info))


main()
