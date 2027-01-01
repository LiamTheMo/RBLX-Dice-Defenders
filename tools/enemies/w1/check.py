"""Read-only inspection of an owner .blend copy. usage: blender -b <blend> --python check.py -- <out.json>
Writes object/mesh/rig/action/material stats used by docs/ENEMY_W1_CHECK.md."""
import sys, json, bpy, bmesh, numpy as np
out = sys.argv[sys.argv.index("--") + 1]
res = {"file": bpy.data.filepath, "objects": [], "actions": [], "materials": [], "images": []}
dg = bpy.context.evaluated_depsgraph_get()
tot_tris = 0
allv = []
for o in bpy.data.objects:
    d = {"name": o.name, "type": o.type, "parent": o.parent.name if o.parent else None, "loc": [round(x, 3) for x in o.location], "rot": [round(x, 3) for x in o.rotation_euler],
         "scale": [round(x, 3) for x in o.scale], "hide": o.hide_viewport or o.hide_render, "modifiers": [(m.type, m.name) for m in o.modifiers]}
    if o.type == "MESH":
        me = o.data
        bm = bmesh.new(); bm.from_mesh(me)
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        d.update(verts=len(me.vertices), faces=len(me.polygons), tris=tris, uv=[u.name for u in me.uv_layers], mats=[m.name if m else None for m in me.materials],
                 vgroups=len(o.vertex_groups), vg_names=[g.name for g in o.vertex_groups][:80],
                 nonmanifold_edges=sum(1 for e in bm.edges if not e.is_manifold), loose_verts=sum(1 for v in bm.verts if not v.link_edges),
                 loose_edges=sum(1 for e in bm.edges if not e.link_faces), max_infl=0, shape_keys=len(me.shape_keys.key_blocks) if me.shape_keys else 0)
        # influence count
        mx = 0; cnt = {}
        for v in me.vertices:
            n = sum(1 for g in v.groups if g.weight > 0.001)
            cnt[n] = cnt.get(n, 0) + 1
        d["infl_hist"] = cnt
        # uv bounds and uv overlap hint
        if me.uv_layers:
            uv = np.array([l.uv[:] for l in me.uv_layers.active.data]); d["uv_bounds"] = [uv.min(0).round(3).tolist(), uv.max(0).round(3).tolist()]
        # bbox world
        co = np.array([(o.matrix_world @ v.co)[:] for v in me.vertices]); d["bbox_min"] = co.min(0).round(3).tolist(); d["bbox_max"] = co.max(0).round(3).tolist()
        allv.append(co)
        # flipped normals heuristic: fraction of faces whose normal points toward centroid
        c = co.mean(0); bad = 0
        for p in me.polygons:
            pc = np.array((o.matrix_world @ p.center)[:]); nrm = np.array((o.matrix_world.to_3x3() @ p.normal)[:])
            if np.dot(nrm, pc - c) < 0: bad += 1
        d["inward_normal_frac"] = round(bad / max(1, len(me.polygons)), 3)
        # connected components
        bm.verts.ensure_lookup_table(); seen = set(); comps = 0
        for v in bm.verts:
            if v.index in seen: continue
            comps += 1; st = [v]; seen.add(v.index)
            while st:
                x = st.pop()
                for e in x.link_edges:
                    w = e.other_vert(x)
                    if w.index not in seen: seen.add(w.index); st.append(w)
        d["components"] = comps
        bm.free(); tot_tris += tris
    if o.type == "ARMATURE":
        a = o.data
        d["bones"] = {b.name: {"parent": b.parent.name if b.parent else None, "head": [round(x, 3) for x in b.head_local], "tail": [round(x, 3) for x in b.tail_local], "deform": b.use_deform} for b in a.bones}
        d["nbones"] = len(a.bones); d["pose_position"] = a.pose_position
        d["anim_action"] = o.animation_data.action.name if o.animation_data and o.animation_data.action else None
        d["nla"] = [(t.name, [s.action.name for s in t.strips]) for t in o.animation_data.nla_tracks] if o.animation_data else []
    res["objects"].append(d)
res["total_tris"] = tot_tris
if allv:
    a = np.vstack(allv); res["bbox_min"] = a.min(0).round(3).tolist(); res["bbox_max"] = a.max(0).round(3).tolist()
for a in bpy.data.actions:
    fr = a.frame_range; ch = {}
    for fc in a.fcurves if hasattr(a, "fcurves") else []:
        ch[fc.data_path.split('"')[1] if '"' in fc.data_path else fc.data_path] = 1
    kp = sorted({int(round(k.co[0])) for fc in (a.fcurves if hasattr(a, "fcurves") else []) for k in fc.keyframe_points})
    res["actions"].append({"name": a.name, "range": [fr[0], fr[1]], "fake": a.use_fake_user, "users": a.users, "nchannels": len(ch), "keys": len(kp), "cyclic": any(getattr(m, "type", "") == "CYCLES" for fc in (a.fcurves if hasattr(a, "fcurves") else []) for m in fc.modifiers)})
for m in bpy.data.materials:
    d = {"name": m.name, "nodes": [n.type for n in m.node_tree.nodes] if m.use_nodes and m.node_tree else [], "users": m.users}
    if m.use_nodes and m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED":
                d["emission"] = [round(x, 2) for x in n.inputs["Emission Color"].default_value[:3]]; d["emission_strength"] = n.inputs["Emission Strength"].default_value
                d["base"] = [round(x, 2) for x in n.inputs["Base Color"].default_value[:3]]
            if n.type == "TEX_IMAGE" and n.image: d["image"] = [n.image.name, list(n.image.size), n.image.filepath]
    res["materials"].append(d)
for i in bpy.data.images: res["images"].append([i.name, list(i.size), i.filepath, i.packed_file is not None])
sc = bpy.context.scene; res["scene"] = {"fps": sc.render.fps, "unit": sc.unit_settings.system, "scale_length": sc.unit_settings.scale_length, "frame": [sc.frame_start, sc.frame_end]}
json.dump(res, open(out, "w"), indent=1)
print("CHECKED", tot_tris)
