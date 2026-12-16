"""Conservative hidden-triangle removal for skinned enemy meshes (run inside Blender: live MCP or headless), with a hole metric.

Why a z-buffer and not ray casting: Roblox draws single-sided, so only FRONT-facing triangles hide anything; a back face never occludes.
A software z-buffer with back-face culling is exactly that rule and finds, per view, the nearest front-facing triangle of every pixel.

cull():   a triangle is visible if, in ANY view of ANY pose, it is the nearest front-facing triangle of some pixel, or is within `tol_rel` x
          size of it (near-coplanar fused parts keep both, their textures may differ). Views = 26 cube directions + `views` Fibonacci
          directions (orthographic, `res` px) on the rest pose, a rotating subset of them on every sampled walk pose (`frames` evenly
          spaced action frames, plus the 3 most deformed frames). Then `rings` rings of edge-neighbours of every visible triangle are kept
          too (a removed triangle next to a visible one could open a seam). Then a VALIDATION loop on fresh random directions at higher
          resolution: any removed triangle that is the nearest front face of a pixel is put back (with its ring), until none is seen.
hole_metric(): original vs result from many fresh views and poses: fraction of originally covered pixels that are uncovered (3 px
          tolerance for silhouette shifts) or whose depth became deeper than `dtol_rel` x size (the viewer looks into the body).
optimise(): cull, then decimate (planar dissolve + collapse) toward `budget` only while the hole metric stays under `max_hole`
          (tries budget, 1.15x, 1.3x, 1.5x; no decimation if none passes).
CLI: blender -b file.blend --python tools/enemies/cull_hidden.py -- --views 150 --frames 24 --action NAME [--save out.blend]"""
import bpy, bmesh, math, sys, time
import numpy as np


# ---------------------------------------------------------------- geometry

def fibonacci(n, off=0.5):
    i = np.arange(n) + off
    phi = np.arccos(1 - 2 * i / n)
    th = math.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)], 1)


def cube_dirs():
    d = [(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if (x, y, z) != (0, 0, 0)]
    d = np.array(d, float)
    return d / np.linalg.norm(d, axis=1, keepdims=True)


def triangulate(mesh):
    bm = bmesh.new(); bm.from_mesh(mesh.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(mesh.data); bm.free(); mesh.data.update()


def posed(mesh):
    """world coordinates of the evaluated (armature-deformed) vertices + triangle index array of the evaluated mesh."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = mesh.evaluated_get(dg)
    me = ev.to_mesh()
    try:
        co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co)
        t = np.empty(len(me.polygons) * 3, dtype=np.int64); me.polygons.foreach_get("vertices", t)
    finally:
        ev.to_mesh_clear()
    m = np.array(mesh.matrix_world)
    return co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3], t.reshape(-1, 3)


def snapshot(mesh, rig, action, nframes, only=None):
    """{'P': [coords per pose], 'T': tris, 'frames': [...]} for the rest pose and nframes evenly spaced action frames
    (+ the 3 most deformed ones). Topology must not change between poses."""
    sc = bpy.context.scene
    P = []; labels = []
    if rig is not None:
        rig.data.pose_position = "REST"; bpy.context.view_layer.update()
    p0, T = posed(mesh); P.append(p0); labels.append("rest")
    if rig is not None and action is not None:
        rig.data.pose_position = "POSE"
        rig.animation_data_create().action = action
        a0, a1 = int(action.frame_range[0]), int(action.frame_range[1])
        fr = sorted(set(int(round(a0 + (a1 - a0) * k / max(nframes, 1))) for k in range(nframes + 1)))
        if only is not None:  # the exact frames of an earlier snapshot (so two meshes are compared in the same poses)
            for f in only:
                if f != "rest":
                    sc.frame_set(f); bpy.context.view_layer.update()
                    P.append(posed(mesh)[0]); labels.append(f)
            return {"P": P, "T": T, "frames": labels}
        disp = []
        for f in range(a0, a1 + 1):
            sc.frame_set(f); bpy.context.view_layer.update()
            p, _ = posed(mesh)
            disp.append((float(np.abs(p - p0).sum()), f, p))
        by_f = {f: p for _, f, p in disp}
        extremes = [f for _, f, _ in sorted(disp, key=lambda x: -x[0])[:3]]
        for f in sorted(set(fr) | set(extremes)):
            P.append(by_f[f]); labels.append(f)
    return {"P": P, "T": T, "frames": labels}


def normals(P, T):
    a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    n = np.cross(b - a, c - a)
    ln = np.linalg.norm(n, axis=1, keepdims=True)
    return n / np.maximum(ln, 1e-20)


def basis(d):
    a = np.array([0.0, 0, 1]) if abs(d[2]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(d, a); u /= np.linalg.norm(u)
    return u, np.cross(d, u)


def raster(P, T, N, d, res, center, half, tol=0.0, known=None):
    """Orthographic z-buffer along unit direction d (camera looks along d), front-facing triangles only.
    Returns (zbuf float32 res x res, id int32 res x res (-1 none), near: ids within `tol` of the winner at some pixel, minus `known`)."""
    u, v = basis(d)
    Q = P - center
    X = (Q @ u) / half * 0.5 * res + res / 2
    Y = (Q @ v) / half * 0.5 * res + res / 2
    Z = Q @ d
    front = np.nonzero(N @ d < 0)[0]
    x3, y3, z3 = X[T[front]], Y[T[front]], Z[T[front]]
    x0 = np.maximum(np.floor(x3.min(1) - 0.5).astype(int), 0); x1 = np.minimum(np.ceil(x3.max(1) - 0.5).astype(int), res - 1)
    y0 = np.maximum(np.floor(y3.min(1) - 0.5).astype(int), 0); y1 = np.minimum(np.ceil(y3.max(1) - 0.5).astype(int), res - 1)
    zb = np.full((res, res), np.inf, np.float32)
    ib = np.full((res, res), -1, np.int32)
    cache = []
    for k, t in enumerate(front):
        if x1[k] < x0[k] or y1[k] < y0[k]:
            cache.append(None); continue
        xs = np.arange(x0[k], x1[k] + 1) + 0.5; ys = np.arange(y0[k], y1[k] + 1) + 0.5
        gx, gy = np.meshgrid(xs, ys)
        ax, ay, bx, by, cx, cy = x3[k, 0], y3[k, 0], x3[k, 1], y3[k, 1], x3[k, 2], y3[k, 2]
        det = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(det) < 1e-9:
            m = np.zeros(gx.shape, bool); z = np.zeros(gx.shape)
        else:
            w1 = ((gx - ax) * (cy - ay) - (cx - ax) * (gy - ay)) / det
            w2 = ((bx - ax) * (gy - ay) - (gx - ax) * (by - ay)) / det
            w0 = 1 - w1 - w2
            m = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
            z = w0 * z3[k, 0] + w1 * z3[k, 1] + w2 * z3[k, 2]
        if not m.any():  # sub-pixel triangle: it still claims the pixel of its centre
            px = min(max(int((ax + bx + cx) / 3), 0), res - 1); py = min(max(int((ay + by + cy) / 3), 0), res - 1)
            if px >= x0[k] and px <= x1[k] and py >= y0[k] and py <= y1[k]:
                m = np.zeros(gx.shape, bool); m[py - y0[k], px - x0[k]] = True
                z = np.full(gx.shape, (z3[k, 0] + z3[k, 1] + z3[k, 2]) / 3)
        cache.append((m, z))
        if m.any():
            sub = zb[y0[k]:y1[k] + 1, x0[k]:x1[k] + 1]
            upd = m & (z < sub)
            sub[upd] = z[upd]
            ib[y0[k]:y1[k] + 1, x0[k]:x1[k] + 1][upd] = t
    near = set()
    if tol > 0:
        for k, t in enumerate(front):
            if cache[k] is None or (known is not None and known[t]):
                continue
            m, z = cache[k]
            if (m & (z <= zb[y0[k]:y1[k] + 1, x0[k]:x1[k] + 1] + tol)).any():
                near.add(int(t))
    return zb, ib, near


def edge_neighbours(T, nv):
    """for each triangle the triangles that share an edge with it (sparse as two index arrays a->b)."""
    e = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    tri = np.concatenate([np.arange(len(T))] * 3)
    key = np.sort(e, 1)
    key = key[:, 0].astype(np.int64) * nv + key[:, 1]
    o = np.argsort(key, kind="stable")
    key, tri = key[o], tri[o]
    same = key[1:] == key[:-1]
    a, b = tri[:-1][same], tri[1:][same]
    return np.concatenate([a, b]), np.concatenate([b, a])


def dilate(vis, na, nb, rings):
    vis = vis.copy()
    for _ in range(rings):
        new = np.zeros_like(vis); new[nb[vis[na]]] = True
        vis |= new
    return vis


def frame_of(P):
    lo, hi = P.min(0), P.max(0)
    return (lo + hi) / 2, float(np.linalg.norm(hi - lo))


# ---------------------------------------------------------------- cull

def cull(mesh, rig, action=None, views=150, frames=24, res=768, tol_rel=0.002, rings=1, vres=1024, vviews=96, log=print):
    t0 = time.time()
    triangulate(mesh)
    snap = snapshot(mesh, rig, action, frames)
    T = snap["T"]; nt = len(T)
    center, size = frame_of(snap["P"][0])
    half = size * 0.56
    tol = size * tol_rel
    dirs = np.concatenate([cube_dirs(), fibonacci(views)])
    visible = np.zeros(nt, bool)
    for k, P in enumerate(snap["P"]):
        N = normals(P, T)
        c, s = frame_of(P)
        use = dirs if k == 0 else dirs[(k % 4)::4]
        for d in use:
            _, ib, near = raster(P, T, N, d, res, c, half, tol, visible)
            visible[np.unique(ib[ib >= 0])] = True
            for t in near:
                visible[t] = True
    seen = int(visible.sum())
    na, nb = edge_neighbours(T, len(snap["P"][0]))
    keep = dilate(visible, na, nb, rings)
    # validation on fresh directions / higher resolution: put back anything that shows
    rng = np.random.default_rng(7)
    vp = [snap["P"][0]] + [snap["P"][i] for i in np.linspace(1, len(snap["P"]) - 1, min(4, len(snap["P"]) - 1)).astype(int)] if len(snap["P"]) > 1 else [snap["P"][0]]
    rounds = []
    for rd in range(4):
        removed_seen = set(); covered = 0; bad = 0
        vd = rng.normal(size=(vviews, 3)); vd /= np.linalg.norm(vd, axis=1, keepdims=True)
        for j, d in enumerate(vd):
            P = vp[j % len(vp)]
            N = normals(P, T); c, s = frame_of(P)
            _, ib, _ = raster(P, T, N, d, vres, c, half)
            hit = ib[ib >= 0]
            covered += hit.size
            gone = ~keep[hit]
            bad += int(gone.sum())
            removed_seen.update(int(x) for x in np.unique(hit[gone]))
        rounds.append({"covered_px": covered, "removed_seen_px": bad, "tris_put_back": len(removed_seen)})
        if not removed_seen:
            break
        back = np.zeros(nt, bool); back[list(removed_seen)] = True
        keep |= dilate(back, na, nb, rings)
    kill = np.nonzero(~keep)[0]
    bm = bmesh.new(); bm.from_mesh(mesh.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[int(i)] for i in kill], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(mesh.data); bm.free(); mesh.data.update()
    info = {"tris_before_cull": nt, "tris_after_cull": nt - len(kill), "removed": int(len(kill)), "directly_visible": seen,
            "poses": snap["frames"], "views": len(dirs), "rings": rings, "validation_rounds": rounds, "seconds": round(time.time() - t0)}
    return info, snap


# ---------------------------------------------------------------- hole metric

def _minfilter(a, r):
    out = a.copy()
    pad = np.pad(a, r, constant_values=np.inf)
    h, w = a.shape
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            out = np.minimum(out, pad[r + dy:r + dy + h, r + dx:r + dx + w])
    return out


def hole_metric(snap_a, snap_b, size_views=96, res=1024, dtol_rel=0.008, seed=11, dirs=None):
    """snap_a original, snap_b result (same frames). Returns dict: hole_pct (uncovered or looks into the body), uncovered_pct, deep_pct."""
    rng = np.random.default_rng(seed)
    center, size = frame_of(snap_a["P"][0]); half = size * 0.56; dtol = size * dtol_rel
    idx = [0] + list(np.linspace(1, len(snap_a["P"]) - 1, min(5, len(snap_a["P"]) - 1)).astype(int)) if len(snap_a["P"]) > 1 else [0]
    if dirs is not None:
        size_views = len(dirs); idx = list(range(len(snap_a["P"])))
    cov = unc = deep = 0
    worst = 0.0
    for j in range(size_views):
        d = rng.normal(size=3); d /= np.linalg.norm(d)
        # include below / above and the 26 cube directions in the first views
        if dirs is not None:
            d = dirs[j]
        elif j < 26:
            d = cube_dirs()[j]
        k = idx[j % len(idx)]
        Pa, Pb = snap_a["P"][k], snap_b["P"][k]
        c, _ = frame_of(Pa)
        za, ia, _ = raster(Pa, snap_a["T"], normals(Pa, snap_a["T"]), d, res, c, half)
        zb, ib, _ = raster(Pb, snap_b["T"], normals(Pb, snap_b["T"]), d, res, c, half)
        a_cov = ia >= 0
        zb3 = _minfilter(zb, 1 if res <= 512 else 2)
        uncovered = a_cov & ~np.isfinite(zb3)
        deeper = a_cov & np.isfinite(zb3) & (zb3 - za > dtol)
        n = int(a_cov.sum()); u = int(uncovered.sum()); dp = int(deeper.sum())
        cov += n; unc += u; deep += dp
        worst = max(worst, 100.0 * (u + dp) / max(n, 1))
    return {"hole_pct": round(100.0 * (unc + deep) / max(cov, 1), 4), "uncovered_pct": round(100.0 * unc / max(cov, 1), 4),
            "deep_pct": round(100.0 * deep / max(cov, 1), 4), "worst_view_pct": round(worst, 4), "views": size_views}


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def optimise(mesh, rig, action, budget=None, max_hole=0.05, **kw):
    """cull + conservative decimation. Needs tools/enemies/w1/w1lib.py on sys.path for decimate()."""
    import w1lib
    info, orig = cull(mesh, rig, action, **kw)
    base = mesh.data.copy()
    final_snap = snapshot(mesh, rig, action, 0, orig["frames"])
    info["hole_after_cull"] = hole_metric(orig, final_snap)
    info["decimation_attempts"] = []
    if budget and tri_count(mesh) > budget:
        for k in (1.0, 1.15, 1.3, 1.5):
            mesh.data = base.copy()
            w1lib.decimate(mesh, int(budget * k))
            snap = snapshot(mesh, rig, action, 0, orig["frames"])
            m = hole_metric(orig, snap)
            info["decimation_attempts"].append({"target": int(budget * k), "tris": tri_count(mesh), **m})
            if m["hole_pct"] <= max_hole:
                info["decimated"] = True
                break
        else:
            mesh.data = base.copy()
            info["decimated"] = False
        if mesh.data.name != base.name and not info.get("decimated"):
            pass
    info["tris_final"] = tri_count(mesh)
    final_snap = snapshot(mesh, rig, action, 0, orig["frames"])
    info["hole_final"] = hole_metric(orig, final_snap, seed=23)
    return info


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = {"views": 150, "frames": 24, "action": None, "save": None}
    for k in range(0, len(argv), 2):
        opt[argv[k].lstrip("-")] = argv[k + 1]
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    act = bpy.data.actions.get(opt["action"]) if opt["action"] else None
    inf, orig = cull(mesh, rig, act, int(opt["views"]), int(opt["frames"]))
    inf["hole"] = hole_metric(orig, snapshot(mesh, rig, act, 0, orig["frames"]))
    print(inf)
    if opt["save"]:
        bpy.ops.wm.save_as_mainfile(filepath=opt["save"])
