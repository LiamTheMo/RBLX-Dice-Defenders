"""Remove triangles that can never be seen from outside, in any pose of an animation (run inside Blender: live MCP or headless).

A triangle is KEPT when, in at least one sampled pose, a ray leaving one of its sample points (centroid + 3 points near the corners),
lifted a hair off the surface along the normal, escapes to infinity in some direction of the front hemisphere. That is "visible from a
camera at any distance in any direction, from above and below too", and it is exact for backface-culled rendering (Roblox).
Triangles buried inside other parts, faces looking into the body, undersides fused to other parts and covered joints fail every ray and go.
Poses are the evaluated (armature-deformed) mesh at the sampled frames, so a face that only shows during the animation is kept.
UVs, vertex groups and every other triangle are untouched (bmesh face delete).

Use:  cull(mesh, rig, action, rays=600, frames=8)  -> info dict (tris_before, tris_after, removed, ...)
CLI:  blender -b file.blend --python tools/enemies/cull_hidden.py -- --rays 600 --frames 8 [--action NAME] [--save out.blend]
Larger --rays = stricter (fewer false deletions of tiny slivers); more --frames = safer for the walk. Costs roughly rays x tris x frames."""
import bpy, bmesh, math, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def fibonacci_sphere(n):
    i = np.arange(n) + 0.5
    phi = np.arccos(1 - 2 * i / n)
    th = math.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)], 1)


def _pose_visible(mesh, rig, dirs, eps_rel):
    """bool array per polygon: visible from outside in the current pose."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = mesh.evaluated_get(dg)
    me = ev.to_mesh()
    try:
        me.calc_loop_triangles()
        mw = mesh.matrix_world
        co = np.array([(mw @ v.co)[:] for v in me.vertices])
        tris = [(t.vertices[0], t.vertices[1], t.vertices[2]) for t in me.loop_triangles]
        poly = np.array([t.polygon_index for t in me.loop_triangles])
        tree = BVHTree.FromPolygons([Vector(c) for c in co], tris, all_triangles=True, epsilon=0.0)
        size = float(np.linalg.norm(co.max(0) - co.min(0)))
        eps = size * eps_rel
        far = size * 10.0
        vis_tri = np.zeros(len(tris), dtype=bool)
        t_arr = np.array(tris)
        a, b, c = co[t_arr[:, 0]], co[t_arr[:, 1]], co[t_arr[:, 2]]
        nrm = np.cross(b - a, c - a)
        ln = np.linalg.norm(nrm, axis=1)
        ok = ln > 1e-12
        nrm[ok] /= ln[ok, None]
        cen = (a + b + c) / 3
        rng = np.random.default_rng(1)
        for i in range(len(tris)):
            if not ok[i]:
                vis_tri[i] = True  # degenerate: keep
                continue
            n = nrm[i]
            sel = dirs[dirs @ n > 0.03]
            if len(sel) == 0:
                continue
            sel = sel[rng.permutation(len(sel))]
            samples = [cen[i], cen[i] * 0.7 + a[i] * 0.3, cen[i] * 0.7 + b[i] * 0.3, cen[i] * 0.7 + c[i] * 0.3]
            hit = False
            for s in samples:
                o = Vector((s + n * eps).tolist())
                for d in sel:
                    if tree.ray_cast(o, Vector(d.tolist()), far)[0] is None:
                        hit = True
                        break
                if hit:
                    break
            vis_tri[i] = hit
        nper = len(me.polygons)
        vis = np.zeros(nper, dtype=bool)
        for t, v in zip(poly, vis_tri):
            if v:
                vis[t] = True
        return vis
    finally:
        ev.to_mesh_clear()


def cull(mesh, rig, action=None, rays=600, frames=8, eps_rel=2e-4):
    """Delete never-visible polygons of `mesh` (in place). Frames: evenly spaced over the action (plus rest pose)."""
    sc = bpy.context.scene
    dirs = fibonacci_sphere(rays)
    n0 = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
    poses = []
    if rig is not None:
        rig.data.pose_position = "POSE"
    if action is not None and rig is not None:
        rig.animation_data_create().action = action
        a0, a1 = int(action.frame_range[0]), int(action.frame_range[1])
        poses = sorted(set(int(round(a0 + (a1 - a0) * k / frames)) for k in range(frames)))
    visible = None
    for f in poses or [sc.frame_current]:
        sc.frame_set(f)
        bpy.context.view_layer.update()
        v = _pose_visible(mesh, rig, dirs, eps_rel)
        visible = v if visible is None else (visible | v)
    if rig is not None:  # rest pose too
        rig.data.pose_position = "REST"
        bpy.context.view_layer.update()
        visible |= _pose_visible(mesh, rig, dirs, eps_rel)
        rig.data.pose_position = "POSE"
    bpy.context.view_layer.objects.active = mesh
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    bm.faces.ensure_lookup_table()
    kill = [bm.faces[i] for i in range(len(bm.faces)) if not visible[i]]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(mesh.data)
    bm.free()
    mesh.data.update()
    n1 = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
    return {"tris_before_cull": n0, "tris_after_cull": n1, "removed": n0 - n1, "rays": rays, "poses": poses}


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = {"rays": 600, "frames": 8, "action": None, "save": None}
    for k in range(0, len(argv), 2):
        opt[argv[k].lstrip("-")] = argv[k + 1]
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    act = bpy.data.actions.get(opt["action"]) if opt["action"] else None
    print(cull(mesh, rig, act, int(opt["rays"]), int(opt["frames"])))
    if opt["save"]:
        bpy.ops.wm.save_as_mainfile(filepath=opt["save"])
