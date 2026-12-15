"""Bake colour + soft AO into one 1024 atlas (no lights, no emission needed at runtime).
usage: blender -b <out>/RiftCrawler_model.blend --python bake_rc3.py -- <out_dir>
Main parts share one UV atlas (RC_Atlas). Eyes/Cracks_* keep a flat cyan material (RC_Cyan) so Roblox Studio can make them Neon."""
import sys, os, bpy, numpy as np
out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
S = 1024; AO_SAMPLES = 48
main = [o for o in bpy.data.objects if not (o.name.startswith("Cracks_") or o.name == "Eyes")]
glow = [o for o in bpy.data.objects if o not in main]
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = AO_SAMPLES
sc.cycles.use_denoising = False
# ---- UVs: smart project all main parts in one multi-object edit session, then pack
bpy.ops.object.select_all(action='DESELECT')
for o in main: o.select_set(True)
bpy.context.view_layer.objects.active = main[0]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=1.2, island_margin=0.004, correct_aspect=True)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin=0.003); bpy.ops.object.mode_set(mode='OBJECT')
# ---- bake material: vertex colour -> base colour, image node as target
def mat_with(name, image=None, vcol=False, flat=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    o_ = nt.nodes.new("ShaderNodeOutputMaterial"); b = nt.nodes.new("ShaderNodeBsdfPrincipled"); b.inputs["Roughness"].default_value = 1.0
    nt.links.new(b.outputs[0], o_.inputs[0])
    if vcol: a = nt.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"; nt.links.new(a.outputs[0], b.inputs["Base Color"])
    if flat: b.inputs["Base Color"].default_value = (*flat, 1)
    if image: t = nt.nodes.new("ShaderNodeTexImage"); t.image = image; t.interpolation = 'Closest'; nt.nodes.active = t; nt.links.new(t.outputs[0], b.inputs["Base Color"]) if not vcol else None
    return m
img_c = bpy.data.images.new("bake_col", S, S); img_a = bpy.data.images.new("bake_ao", S, S)
def bake(kind, image):
    m = mat_with("tmp_" + kind, image=image, vcol=(kind == "DIFFUSE"))
    if kind == "DIFFUSE":   # make the image node the active target but keep colour wiring
        nt = m.node_tree; t = nt.nodes.new("ShaderNodeTexImage"); t.image = image; nt.nodes.active = t
    for o in main: o.data.materials.clear(); o.data.materials.append(m)
    bpy.ops.object.select_all(action='DESELECT')
    for o in main: o.select_set(True)
    bpy.context.view_layer.objects.active = main[0]
    if kind == "DIFFUSE":
        sc.render.bake.use_pass_direct = False; sc.render.bake.use_pass_indirect = False; sc.render.bake.use_pass_color = True
    bpy.ops.object.bake(type=kind, margin=6, use_clear=True)
bake("DIFFUSE", img_c); bake("AO", img_a)
c = np.array(img_c.pixels[:]).reshape(S, S, 4); a = np.array(img_a.pixels[:]).reshape(S, S, 4)[..., :1]
ao = 0.32 + 0.68 * a          # keep shadows soft, never pitch black
rgb = (c[..., :3] ** 1.5) * ao
res = np.concatenate([rgb, np.ones((S, S, 1))], -1)
atlas = bpy.data.images.new("RC_Atlas", S, S); atlas.pixels = res.ravel().tolist(); atlas.filepath_raw = os.path.join(out, "RiftCrawler_atlas.png"); atlas.file_format = 'PNG'; atlas.save()
final = mat_with("RC_Atlas", image=atlas)
for o in main: o.data.materials.clear(); o.data.materials.append(final); [setattr(p, "use_smooth", False) for p in o.data.polygons]
cy = bpy.data.materials.new("RC_Cyan"); cy.use_nodes = True; bs = next(n for n in cy.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Base Color"].default_value = (0.05, 0.8, 1, 1); bs.inputs["Roughness"].default_value = 1
for o in glow: o.data.materials.clear(); o.data.materials.append(cy)
for ob in bpy.data.objects:
    if ob.type == 'MESH':
        for ca in list(ob.data.color_attributes): ob.data.color_attributes.remove(ca)
for m in list(bpy.data.materials):
    if m.users == 0: bpy.data.materials.remove(m)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "RiftCrawler_baked.blend")); print("BAKED ok", atlas.filepath_raw)
