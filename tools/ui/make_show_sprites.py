"""Renders the sprites of the level-up and unlock shows (client LevelUpFx, UnlockFx) to Assets/UI/shows/*.png.

    "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/ui/make_show_sprites.py

LockBody / LockShackle share one frame, so drawn at the same place they are one padlock. LockShards.png is the body cut into six (a 3x2 sheet of
full frames). Chain tiles sideways. MedalRim is gold, MedalFace is white (the client tints it per level band), Blade is one wing feather.
"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Assets", "UI", "shows")
SIZE = 512
INK = (0.012, 0.010, 0.022, 1)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 48
    s.cycles.use_denoising = False
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = SIZE
    s.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.75, 0.78, 1, 1)
    bg.inputs[1].default_value = 0.55
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.4
    cam.location = (0, -6, 0)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    s.collection.objects.link(cam)
    s.camera = cam
    for loc, power, size in (((-3, -5, 4), 520, 2.5), ((4, -4, -1), 110, 3)):
        light = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA"))
        light.data.energy, light.data.size = power, size
        light.location = loc
        light.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        s.collection.objects.link(light)
    return s


def mat(name, color, metal=0.35, rough=0.34, glow=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


def outline(ob, width):
    """An inverted hull: the chunky dark line every icon of the game has."""
    m = bpy.data.materials.get("ink")
    if m is None:
        m = bpy.data.materials.new("ink")
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()
        out, mix = t.nodes.new("ShaderNodeOutputMaterial"), t.nodes.new("ShaderNodeMixShader")
        geo, em, clear = t.nodes.new("ShaderNodeNewGeometry"), t.nodes.new("ShaderNodeEmission"), t.nodes.new("ShaderNodeBsdfTransparent")
        em.inputs[0].default_value = INK
        # seen by the camera only: a hull that also stopped light would leave everything inside it black
        path, seen, both = t.nodes.new("ShaderNodeLightPath"), t.nodes.new("ShaderNodeMath"), t.nodes.new("ShaderNodeMath")
        seen.operation, both.operation = "SUBTRACT", "MAXIMUM"
        seen.inputs[0].default_value = 1
        t.links.new(path.outputs["Is Camera Ray"], seen.inputs[1])
        t.links.new(geo.outputs["Backfacing"], both.inputs[0])
        t.links.new(seen.outputs[0], both.inputs[1])
        t.links.new(both.outputs[0], mix.inputs[0])
        t.links.new(em.outputs[0], mix.inputs[1])
        t.links.new(clear.outputs[0], mix.inputs[2])
        t.links.new(mix.outputs[0], out.inputs[0])
    ob.data.materials.append(m)
    mod = ob.modifiers.new("ink", "SOLIDIFY")
    mod.thickness, mod.offset = width, 1
    mod.use_flip_normals, mod.use_rim = True, False
    mod.material_offset = len(ob.data.materials) - 1


def add(name, bm, material, bevel=0.0, ink=0.05, smooth=True):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(material)
    if bevel:
        b = ob.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, 4, "ANGLE"
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
        ob.modifiers.new("wn", "WEIGHTED_NORMAL").keep_sharp = True
    if ink:
        outline(ob, ink)
    return ob


def plate(points, front, back):
    """A flat polygon (x, z) given depth from y = front to y = back."""
    bm = bmesh.new()
    a = [bm.verts.new((x, front, z)) for x, z in points]
    b = [bm.verts.new((x, back, z)) for x, z in points]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(points)
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    return bm


def tube(path, radius, closed, sides=20):
    bm = bmesh.new()
    n, rings = len(path), []
    for i, p in enumerate(path):
        p = Vector(p)
        q = Vector(path[(i + 1) % n]) if closed or i < n - 1 else p
        o = Vector(path[i - 1]) if closed or i > 0 else p
        t = (q - o).normalized()
        up = Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((0, 0, 1))
        a = t.cross(up).normalized()
        b = t.cross(a)
        rings.append([bm.verts.new(p + radius * (math.cos(k / sides * math.tau) * a + math.sin(k / sides * math.tau) * b)) for k in range(sides)])
    for i in range(n if closed else n - 1):
        r, s = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            bm.faces.new((r[k], r[(k + 1) % sides], s[(k + 1) % sides], s[k]))
    if not closed:
        bm.faces.new(rings[0])
        bm.faces.new(rings[-1][::-1])
    return bm


def ngon(n, r, turn=0.0, sx=1.0):
    return [(sx * r * math.sin(i / n * math.tau + turn), r * math.cos(i / n * math.tau + turn)) for i in range(n)]


def rounded(w, h, r, steps=8):
    pts = []
    for cx, cz, a in ((w - r, h - r, 0), (-w + r, h - r, 1), (-w + r, -h + r, 2), (w - r, -h + r, 3)):
        for i in range(steps + 1):
            t = (a + i / steps) * math.pi / 2
            pts.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return pts


def shift(pts, dx, dz):
    return [(x + dx, z + dz) for x, z in pts]


def render(name, w=SIZE, h=SIZE, scale=2.4):
    s = bpy.context.scene
    s.render.resolution_x, s.render.resolution_y = w, h
    s.camera.data.ortho_scale = scale
    s.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


GOLD, DEEP = (1.0, 0.56, 0.06), (0.62, 0.24, 0.02)


def lock_body():
    reset()
    gold, deep = mat("gold", GOLD, 0.45, 0.28), mat("deep", DEEP, 0.4, 0.4)
    add("body", plate(shift(rounded(0.78, 0.6, 0.2), 0, -0.36), -0.22, 0.22), gold, 0.09, 0.055)
    add("inset", plate(shift(rounded(0.6, 0.42, 0.13), 0, -0.36), -0.27, -0.1), deep, 0.03, 0)
    add("plate", plate(shift(rounded(0.54, 0.36, 0.1), 0, -0.36), -0.33, -0.1), gold, 0.04, 0)
    hole = mat("hole", (0.02, 0.012, 0.03), 0, 0.8)
    add("hole", plate(shift(ngon(28, 0.13), 0, -0.29), -0.36, -0.3), hole, 0, 0)
    add("slot", plate([(-0.055, -0.33), (0.055, -0.33), (0.1, -0.6), (-0.1, -0.6)], -0.36, -0.3), hole, 0, 0)
    for x in (-1, 1):
        for z in (-0.02, -0.7):
            add("rivet", plate(shift(ngon(16, 0.045), x * 0.67, z), -0.27, -0.1), mat("rivet", (1, 0.8, 0.35)), 0.015, 0)
    render("LockBody")


def lock_shackle():
    reset()
    steel = mat("steel", (0.62, 0.68, 0.86), 0.7, 0.26)
    path = [(-0.46, 0, -0.1), (-0.46, 0, 0.42)]
    path += [(-0.46 * math.cos(t), 0, 0.42 + 0.46 * math.sin(t)) for t in [i / 24 * math.pi for i in range(1, 24)]]
    path += [(0.46, 0, 0.42), (0.46, 0, -0.1)]
    add("shackle", tube(path, 0.135, False), steel, 0, 0.055)
    render("LockShackle")


def chain():
    """Two links, one flat and one on edge: 512 x 256 repeats seamlessly sideways."""
    reset()
    steel = mat("steel", (0.42, 0.44, 0.58), 0.75, 0.3)

    def link(x, edge):
        pts = []
        for i in range(48):
            t = i / 48 * math.tau
            cx = 0.3 if math.cos(t) > 0 else -0.3
            lx, lz = cx + 0.26 * math.cos(t), 0.26 * math.sin(t)
            pts.append((x + lx, lz if edge else 0, 0 if edge else lz))
        add("link", tube(pts, 0.085, True, 16), steel, 0, 0.045)

    for i in range(-3, 4):
        link(i * 0.8, i % 2 == 1)
    render("Chain", 512, 256, 1.6)


def medal():
    # a rounded hexagon, like a die seen on its corner
    def hexa(r, corner):
        pts = []
        for i in range(6):
            a = i / 6 * math.tau
            c = Vector((math.sin(a), math.cos(a))) * (r - corner / math.cos(math.pi / 6))
            for k in range(7):
                t = a + (k / 6 - 0.5) * math.tau / 6
                pts.append((c.x + corner * math.sin(t), c.y + corner * math.cos(t)))
        return pts

    reset()
    gold, deep = mat("gold", GOLD, 0.5, 0.26), mat("deep", DEEP, 0.4, 0.4)
    ring = plate(hexa(1.08, 0.2), -0.2, 0.2)
    rim = add("rim", ring, gold, 0.07, 0)
    hole = add("cut", plate(hexa(0.83, 0.15), -1, 1), gold, 0, 0, False)
    cut = rim.modifiers.new("cut", "BOOLEAN")
    cut.object, cut.operation = hole, "DIFFERENCE"
    rim.modifiers.move(len(rim.modifiers) - 1, 0)
    outline(rim, 0.05)
    hole.hide_render = True
    inner = add("inner", plate(hexa(0.88, 0.16), -0.12, 0.05), deep, 0.02, 0)
    cut2 = inner.modifiers.new("cut", "BOOLEAN")
    small = add("cut2", plate(hexa(0.8, 0.14), -1, 1), gold, 0, 0, False)
    cut2.object, cut2.operation = small, "DIFFERENCE"
    inner.modifiers.move(len(inner.modifiers) - 1, 0)
    small.hide_render = True
    for i in range(6):  # studs on the corners
        a = i / 6 * math.tau
        add("stud", plate(shift(ngon(20, 0.075), 0.93 * math.sin(a), 0.93 * math.cos(a)), -0.3, -0.1), mat("stud", (1, 0.86, 0.5), 0.3, 0.2), 0.03, 0.02)
    render("MedalRim")

    reset()
    white, shade = mat("white", (0.82, 0.82, 0.82), 0.1, 0.3), mat("shade", (0.5, 0.5, 0.5), 0.1, 0.4)
    add("face", plate(hexa(0.86, 0.15), 0, 0.2), shade, 0.02, 0)
    # three rhombi of a die in very low relief, so the tinted face still reads as a die
    c = [(0.74 * math.sin(i / 6 * math.tau), 0.74 * math.cos(i / 6 * math.tau)) for i in range(6)]
    for i, tone in ((5, 0.95), (1, 0.62), (3, 0.42)):
        m = mat("t%d" % i, (tone, tone, tone), 0.05, 0.35)
        pts = [(0, 0), c[i], c[(i + 1) % 6], c[(i + 2) % 6]]
        mid = Vector((sum(p[0] for p in pts) / 4, sum(p[1] for p in pts) / 4))
        pts = [tuple(mid + (Vector(p) - mid) * 0.95) for p in pts]
        add("rh", plate(pts, -0.06, 0.1), m, 0.03, 0)
    render("MedalFace")


def blade():
    """One feather, pointing up, its root at the bottom of the frame's middle: the client fans five a side."""
    reset()
    gold, deep = mat("gold", GOLD, 0.5, 0.25), mat("hi", (1, 0.82, 0.36), 0.35, 0.25)
    shape = [(-0.1, -1.0), (0.1, -1.0), (0.26, -0.4), (0.33, 0.2), (0.24, 0.66), (-0.04, 1.04), (-0.2, 0.62), (-0.25, 0.1), (-0.2, -0.45)]
    add("blade", plate(shape, -0.1, 0.1), gold, 0.05, 0.045)
    ridge = [(0.0, -0.85), (0.07, -0.4), (0.09, 0.15), (0.05, 0.6), (-0.015, 0.86), (-0.03, 0.55), (-0.03, 0.1), (-0.02, -0.4)]
    add("ridge", plate(ridge, -0.17, 0), deep, 0.03, 0)
    render("Blade")


os.makedirs(OUT, exist_ok=True)
for f in (lock_body, lock_shackle, chain, medal, blade):
    f()
print("SHOW SPRITES OK")
