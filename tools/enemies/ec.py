"""Shared Blender-side helpers (run inside blender -b): lofts, colours, render, silhouette IoU.
Axes: Blender front = -Y, X lateral, Z up, feet on Z=0."""
import bpy, bmesh, json, math, numpy as np, os
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PAL = {"plate": (0.15, 0.065, 0.32), "plate2": (0.32, 0.17, 0.58), "dark": (0.030, 0.024, 0.052),
       "glow": (0.05, 0.80, 1.00), "fang": (0.38, 0.33, 0.46)}
CID = list(PAL)

def lm(work):
    d = json.load(open(f"{work}/landmarks.json")); return d

class Conv:  # sheet px -> studs
    def __init__(s, d):
        s.k = d["scale_studs_per_px"]; s.x0 = d["side_x0"]; s.xc = s.x0 + 133.5; s.g = d["ground_y"]; s.fc = d["front_xc"]
    def y(s, xpx): return (xpx - s.xc) * s.k          # side x -> Y (head -Y)
    def z(s, ypx): return (s.g - ypx) * s.k
    def x(s, dx): return dx * s.k

def new_bm(): return bmesh.new()

def add_face(bm, vs, cid, flip=False):
    vs = vs[::-1] if flip else vs
    try: f = bm.faces.new(vs)
    except ValueError: return None
    f[bm.faces.layers.int["cid"]] = CID.index(cid) if isinstance(cid, str) else cid; return f

def loft(bm, rings, cid, cap_start=True, cap_end=True, flip=False):
    """rings: list of equal-length point lists (Vector). closed tube between consecutive rings."""
    vr = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(rings[0])
    for a, b in zip(vr, vr[1:]):
        for i in range(n):
            j = (i + 1) % n; add_face(bm, [a[i], a[j], b[j], b[i]], cid, flip)
    if cap_start: add_face(bm, vr[0][::-1], cid, flip)
    if cap_end: add_face(bm, vr[-1], cid, flip)
    return vr

def finish(name, bm, flat=True):
    bm.faces.ensure_lookup_table()
    cl = bm.faces.layers.int.get("cid")
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='BEAUTY')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name); 
    cids = [f[cl] for f in bm.faces]
    bm.to_mesh(me); bm.free()
    ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    for p in me.polygons:
        c = PAL[CID[cids[p.index]]]
        for li in p.loop_indices: ca.data[li].color = (*c, 1)
        p.use_smooth = not flat
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    return ob

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def make_bm():
    bm = bmesh.new(); bm.faces.layers.int.new("cid"); return bm

# ---------- rendering ----------
VIEWS = {"hero": ((1.0, -1.25, 0.62), 0), "front": ((0, -1, 0), 0), "side": ((1, 0, 0), 0), "back": ((0, 1, 0), 0), "tq": ((1, -1, 0), 0.0)}

def _setup(res_x, res_y, ortho, center):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.render.resolution_x, sc.render.resolution_y = res_x, res_y
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'Standard'
    cam = bpy.data.objects.get("Cam") or bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ortho; sc.camera = cam
    return sc, cam

def render(view, path, mode="mask", res=(540, 430), ortho=4.4, center=(0, 0, 1.0), pers=False, bg=0.48):
    sc, cam = _setup(res[0], res[1], ortho, center)
    d = Vector(VIEWS[view][0]).normalized()
    cam.data.type = 'PERSP' if pers else 'ORTHO'
    cam.data.lens = 70 if not pers else 48
    cam.location = Vector(center) + d * (9 if not pers else 8)
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    sh = sc.display.shading
    if mode == "mask":
        sc.display.render_aa = 'OFF'; sh.light = 'FLAT'; sh.color_type = 'SINGLE'; sh.single_color = (1, 1, 1)
        sc.world = bpy.data.worlds.new("w") if not sc.world else sc.world; sc.world.color = (0, 0, 0)
        sh.background_type = 'WORLD'
    else:
        sc.display.render_aa = '8'; sh.light = 'STUDIO'; sh.studio_light = 'Default'; sh.color_type = 'VERTEX'
        sc.world = bpy.data.worlds.new("w2") if not sc.world or sc.world.name == "w" else sc.world
        sc.world.color = (bg, bg, bg); sh.background_type = 'WORLD'
        sh.show_shadows = True; sh.show_cavity = False
    sc.render.filepath = path; sc.render.image_settings.file_format = 'PNG'
    bpy.ops.render.render(write_still=True)

def load_mask(path):
    im = bpy.data.images.load(path); w, h = im.size
    a = np.array(im.pixels[:]).reshape(h, w, 4)[::-1, :, 0] > 0.5   # top-row first
    bpy.data.images.remove(im); return a

def bbox_crop(m):
    ys, xs = np.where(m); return m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]

def iou(a, b):
    """bbox-normalised silhouette IoU + aspect error (a=render, b=reference)."""
    ca, cb = bbox_crop(a), bbox_crop(b)
    yi = (np.arange(cb.shape[0]) * ca.shape[0] / cb.shape[0]).astype(int)
    xi = (np.arange(cb.shape[1]) * ca.shape[1] / cb.shape[1]).astype(int)
    r = ca[np.ix_(yi, xi)]
    i = (r & cb).sum(); u = (r | cb).sum()
    asp = (ca.shape[1] / ca.shape[0]) / (cb.shape[1] / cb.shape[0])
    return i / u, asp

def tri_count(ob):
    me = ob.data; me.calc_loop_triangles(); return len(me.loop_triangles)

def export_fbx(path, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, global_scale=1.0,
        apply_scale_options='FBX_SCALE_UNITS', axis_forward='-Z', axis_up='Y', object_types={'MESH'}, mesh_smooth_type='FACE')
