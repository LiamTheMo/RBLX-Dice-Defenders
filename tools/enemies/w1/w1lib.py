"""Shared helpers for the World 1 enemy optimisation (run inside Blender: live MCP or headless).
Never touches the owner's originals: every model is a copy opened from <ID>/optimized/src_*.blend and saved as <Name>_opt.blend there."""
import bpy, bmesh, json, math, os, sys
import numpy as np
from mathutils import Matrix, Vector

ROOT = r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\Assets\Models\Enemies\_v2"


def clean_scene():
    """Remove studio props (Backdrop, lights, cameras) from the working copy; keep mesh + armature."""
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA") or o.name.startswith(("Backdrop", "Sweep", "Cyclorama")):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    meshes.sort(key=lambda o: -len(o.data.vertices))
    mesh = meshes[0]
    if len(meshes) > 1:
        merge_extra_meshes(mesh, meshes[1:])
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    return mesh, rig


def merge_extra_meshes(body, extras):
    """Join extra meshes (King Ant wings) into the body: the template loader takes ONE MeshPart with one TextureID, so the extra mesh's
    texture goes into a strip under the body map (body UV v -> 0.2 + 0.8 v, extra v -> 0.2 v; the strip is 512 of 2560 rows) and every
    face uses the body material. The wing alpha is baked over a dark lilac (TextureID has no alpha): see docs/ENEMY_W1_CHECK.md.
    Writes <dir of the body image>/<body name>_Atlas.png (the texture to upload)."""
    import numpy as np
    opt = os.path.dirname(bpy.data.filepath)

    def load(img):  # the work copy sits in optimized/, the PNGs in its parent: float RGBA rows top-down
        im = bpy.data.images.load(os.path.join(os.path.dirname(opt), img.name + ".png"), check_existing=False)
        im.colorspace_settings.name = "Non-Color"  # raw bytes / 255: no sRGB round trip
        a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)[::-1]
        return a
    bimg = next(n.image for m in body.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE")
    body_uv = body.data.uv_layers[0]
    for l in body_uv.data:
        l.uv = (l.uv[0], 0.2 + 0.8 * l.uv[1])
    for ex in extras:
        ex_uv = ex.data.uv_layers[0]
        eimg = next(n.image for m in ex.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE")
        for l in ex_uv.data:
            l.uv = (l.uv[0], 0.2 * l.uv[1])
        ex_uv.name = body_uv.name
        ex.data.materials.clear()
        ex.data.materials.append(body.data.materials[0])
        base, wing = load(bimg), load(eimg)
        h, w = base.shape[0], base.shape[1]
        ys = np.minimum((np.arange(h // 4) * wing.shape[0] / (h // 4)).astype(int), wing.shape[0] - 1)  # nearest resize to w x h/4
        xs = np.minimum((np.arange(w) * wing.shape[1] / w).astype(int), wing.shape[1] - 1)
        wing = wing[ys][:, xs]
        flat = wing[..., :3] * wing[..., 3:] + np.array([60, 52, 78], dtype=np.float32) / 255 * (1 - wing[..., 3:])  # bg in raw bytes
        atlas = np.concatenate([base[..., :3], flat], axis=0)
        out = bpy.data.images.new("atlas", w, h + h // 4, alpha=False)
        out.colorspace_settings.name = "Non-Color"
        out.pixels = np.concatenate([atlas, np.ones(atlas.shape[:2] + (1,), np.float32)], axis=2)[::-1].ravel().tolist()
        out.filepath_raw = os.path.join(opt, body.name + "_Atlas.png"); out.file_format = "PNG"; out.save()
        out.colorspace_settings.name = "sRGB"
        next(n for m in body.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image = out  # the working render shows the atlas
    with bpy.context.temp_override(object=body, active_object=body, selected_editable_objects=[body] + list(extras)):
        bpy.ops.object.join()


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def component_volumes(ob):
    """signed volume per connected component (negative = flipped normals), via bmesh."""
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    seen = set(); out = []
    for v0 in bm.verts:
        if v0.index in seen:
            continue
        comp = []; st = [v0]; seen.add(v0.index)
        while st:
            x = st.pop(); comp.append(x)
            for e in x.link_edges:
                w = e.other_vert(x)
                if w.index not in seen:
                    seen.add(w.index); st.append(w)
        fs = {f for v in comp for f in v.link_faces}
        vol = 0.0
        for f in fs:
            vs = [v.co for v in f.verts]
            for i in range(1, len(vs) - 1):
                vol += vs[0].dot(vs[i].cross(vs[i + 1])) / 6.0
        out.append((len(comp), vol))
    bm.free()
    return out


def fix_flipped(ob):
    """reverse the faces of closed components whose signed volume is negative (inside-out shells: Roblox culls back faces)."""
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    seen = set(); fixed = 0
    for v0 in bm.verts:
        if v0.index in seen:
            continue
        comp = []; st = [v0]; seen.add(v0.index)
        while st:
            x = st.pop(); comp.append(x)
            for e in x.link_edges:
                w = e.other_vert(x)
                if w.index not in seen:
                    seen.add(w.index); st.append(w)
        fs = list({f for v in comp for f in v.link_faces})
        vol = sum(f.verts[0].co.dot(f.verts[i].co.cross(f.verts[i + 1].co)) / 6.0 for f in fs for i in range(1, len(f.verts) - 1))
        if vol < 0 and all(e.is_manifold for v in comp for e in v.link_edges):
            bmesh.ops.reverse_faces(bm, faces=fs); fixed += 1
    bm.to_mesh(ob.data); bm.free(); ob.data.update()
    return fixed


def decimate(ob, target, angle_deg=1.5):
    """planar dissolve (UV-delimited, loses no shape) then collapse to the target tris, vertex weights kept."""
    arm_mods = [(m.name, m.object) for m in ob.modifiers if m.type == "ARMATURE"]
    for n, _ in arm_mods:
        ob.modifiers.remove(ob.modifiers[n])
    before = tri_count(ob)
    me = ob.data
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(angle_deg), verts=bm.verts, edges=bm.edges, delimit={"UV", "MATERIAL"})
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    mid = tri_count(ob)
    if mid > target:
        d = ob.modifiers.new("Dec", "DECIMATE"); d.decimate_type = "COLLAPSE"; d.ratio = target / mid
        d.use_collapse_triangulate = True
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
            bpy.ops.object.modifier_apply(modifier="Dec")
    for n, o in arm_mods:
        m = ob.modifiers.new(n, "ARMATURE"); m.object = o
    return before, mid, tri_count(ob)


def limit_weights(ob, maxn=4):
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.vertex_group_clean(group_select_mode="ALL", limit=0.01)
        bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=maxn)
        bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)


def export_fbx(path, mesh, rig, scale=1.0):
    """No animation in the FBX (Roblox plays it from baked data); armature at rest."""
    rig.data.pose_position = "REST"
    if rig.animation_data:
        rig.animation_data.action = None
    bpy.ops.object.select_all(action="DESELECT")
    mesh.select_set(True); rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    with bpy.context.temp_override(selected_objects=[mesh, rig], active_object=rig):
      bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, global_scale=scale,
                               apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                               object_types={"MESH", "ARMATURE"}, mesh_smooth_type="FACE", add_leaf_bones=False,
                               bake_anim=False, path_mode="COPY", embed_textures=True)
    rig.data.pose_position = "POSE"


def bake_action(rig, action, scale=1.0, step=1):
    """Per frame, per bone: local basis (loc xyz, quat xyzw) in the bone's own rest frame = what Roblox Bone.Transform takes.
    Returns {frames, fps, bones: {name: [px,py,pz,qx,qy,qz,qw per frame]}}."""
    rig.animation_data_create().action = action
    a0, a1 = int(action.frame_range[0]), int(action.frame_range[1])
    fps = bpy.context.scene.render.fps
    bones = {b.name: [] for b in rig.pose.bones}
    for f in range(a0, a1 + 1, step):
        bpy.context.scene.frame_set(f)
        for pb in rig.pose.bones:
            m = pb.matrix_basis
            t = m.to_translation() * scale
            q = m.to_quaternion()
            bones[pb.name] += [t.x, t.y, t.z, q.x, q.y, q.z, q.w]
    return {"frames": (a1 - a0) + 1, "fps": fps, "bones": bones}


def render_pair(mesh, rig, path, yaw_deg=35, pitch_deg=18, size=640):
    """Workbench textured still (flat light) of the working scene from a 3/4 view; restores scene settings."""
    sc = bpy.context.scene
    keep = (sc.render.engine, sc.render.resolution_x, sc.render.resolution_y, sc.camera, sc.render.filepath, sc.render.film_transparent)
    sh = sc.display.shading
    keep_sh = (sh.light, sh.color_type, sh.show_cavity)
    co = np.array([(mesh.matrix_world @ v.co)[:] for v in mesh.data.vertices])
    mn, mx = co.min(0), co.max(0); ctr = Vector(((mn + mx) / 2).tolist()); ext = float(np.linalg.norm(mx - mn))
    cd = bpy.data.cameras.new("tmpcam"); cam = bpy.data.objects.new("tmpcam", cd); sc.collection.objects.link(cam)
    yaw, pit = math.radians(yaw_deg), math.radians(pitch_deg)
    d = ext * 1.35
    cam.location = ctr + Vector((d * math.sin(yaw) * math.cos(pit), -d * math.cos(yaw) * math.cos(pit), d * math.sin(pit)))
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    cd.lens = 50
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"; sc.render.resolution_x = sc.render.resolution_y = size; sc.render.film_transparent = False
    sh.light = "FLAT"; sh.color_type = "TEXTURE"; sh.show_cavity = False
    sc.render.filepath = path
    old_hide = rig.hide_render; rig.hide_render = True
    bpy.ops.render.render(write_still=True)
    rig.hide_render = old_hide
    sc.render.engine, sc.render.resolution_x, sc.render.resolution_y, sc.camera, sc.render.filepath, sc.render.film_transparent = keep
    sh.light, sh.color_type, sh.show_cavity = keep_sh
    bpy.data.objects.remove(cam, do_unlink=True); bpy.data.cameras.remove(cd)


def process(cfg):
    """cfg: dir (ID_Name), src (blend file name in optimized/), name (Enemy name), target (tris or None), action (name)."""
    opt = os.path.join(ROOT, cfg["dir"], "optimized")
    bpy.ops.wm.open_mainfile(filepath=os.path.join(opt, cfg["src"]))
    mesh, rig = clean_scene()
    sc = bpy.context.scene
    act = bpy.data.actions[cfg["action"]]
    rig.animation_data_create().action = act
    sc.frame_set(int(act.frame_range[0]))
    info = {"name": cfg["name"], "mesh": mesh.name, "rig": rig.name, "bones": len(rig.data.bones), "action": act.name,
            "frame_range": list(act.frame_range), "fps": sc.render.fps}
    vol = component_volumes(mesh)
    info["components"] = len(vol); info["flipped_components"] = sum(1 for n, v in vol if v < 0)
    info["height_m"] = round(float(max(v.co.z for v in mesh.data.vertices)), 3)
    info["tris_before"] = tri_count(mesh)
    info["flipped_fixed"] = fix_flipped(mesh)
    render_pair(mesh, rig, os.path.join(opt, "before.png"))
    if cfg.get("cull"):  # conservative hidden-face removal + hole-checked decimation (tools/enemies/cull_hidden.py)
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
        import cull_hidden
        info["cull"] = cull_hidden.optimise(mesh, rig, act, cfg.get("target"), **cfg["cull"])
        cfg = dict(cfg, target=None)
    if cfg.get("target") and info["tris_before"] > cfg["target"]:
        _, _, after = decimate(mesh, cfg["target"])
    else:
        after = tri_count(mesh)
    limit_weights(mesh)
    mesh.data.update()
    info["tris_after"] = tri_count(mesh)
    info["verts_after"] = len(mesh.data.vertices)
    hist = {}
    for v in mesh.data.vertices:
        n = len([g for g in v.groups if g.weight > 0.001]); hist[n] = hist.get(n, 0) + 1
    info["influence_hist"] = hist
    info["unweighted_verts"] = hist.get(0, 0)
    vol = component_volumes(mesh); info["flipped_after"] = sum(1 for n, v in vol if v < 0)
    sc.frame_set(int(act.frame_range[0]))
    render_pair(mesh, rig, os.path.join(opt, "after.png"))
    # bake the walk (Roblox Bone.Transform = Blender basis conjugated by diag(-1,1,-1), see docs/ENEMY_W1_CHECK.md)
    b = bake_action(rig, act, 1.0)
    n0 = b["frames"]
    # drop the duplicated loop frame
    fr = {k: v for k, v in b["bones"].items()}
    dup = all(max(abs(a - c) for a, c in zip(v[:7], v[-7:])) < 1e-3 for v in fr.values())
    frames = n0 - 1 if dup else n0
    joints = {}
    for k, v in fr.items():
        out = []
        for f in range(frames):
            tx, ty, tz, qx, qy, qz, qw = v[f * 7:f * 7 + 7]
            out += [-tx, ty, -tz, -qx, qy, -qz, qw]
        moving = any(abs(x) > 5e-4 for f in range(frames) for x in out[f * 7:f * 7 + 3]) or any(abs(abs(out[f * 7 + 6]) - 1) > 1e-5 for f in range(frames))
        if moving:
            joints[k] = out
    info["anim_frames"] = frames; info["anim_loop_dup_dropped"] = dup; info["moving_bones"] = sorted(joints)
    json.dump({"fps": b["fps"], "frames": frames, "joints": joints}, open(os.path.join(opt, cfg["name"] + "_walk.json"), "w"))
    rig.animation_data.action = None
    fbx = os.path.join(opt, "Enemy_" + cfg["name"] + ".fbx")
    export_fbx(fbx, mesh, rig, 1.0)
    info["fbx"] = fbx; info["fbx_bytes"] = os.path.getsize(fbx)
    rig.animation_data.action = act
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(opt, cfg["name"] + "_opt.blend"))
    json.dump(info, open(os.path.join(opt, "metrics.json"), "w"), indent=1)
    return info
