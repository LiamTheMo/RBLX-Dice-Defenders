"""Effect meshes of the Void Seer: FateEye, VoidCore, VoidHand, and two echoes of himself (SeerDash, SeerGhost) taken from posed frames of the rig.
exec() after kit.py; build_props(rig, body) needs the animated Void Seer. One flat colour each, front -Y, tinted in game."""


def eye(m):
    """A faceted almond with a hexagon iris frame, 6.4 wide."""
    N = 12
    lid = lambda k, r, y: V((3.2 * r * math.cos(math.tau * k / N) * (1 if k % 6 == 0 else 0.97), y, 1.75 * r * math.sin(math.tau * k / N) * abs(math.sin(math.tau * k / N)) ** 0.25))
    m.loft([[(0, 0.75, 0)], [lid(k, 0.55, 0.62) for k in range(N)], [lid(k, 1.0, 0.0) for k in range(N)], [lid(k, 0.82, -0.32) for k in range(N)], [lid(k, 0.66, -0.22) for k in range(N)], [(0, -0.3, 0)]], "x", "x")
    hexa = lambda r, y: [(r * math.sin(math.tau * k / 6), y, r * math.cos(math.tau * k / 6)) for k in range(6)]
    ids = [m.verts(hexa(r, y), "x") for r, y in ((1.12, -0.2), (1.12, -0.62), (0.84, -0.62), (0.84, -0.2))]
    for i in range(4):
        for k in range(6):
            j = (k + 1) % 6
            a = ids[(i + 1) % 4]
            m.face((ids[i][k], ids[i][j], a[j], a[k]), "x")


def core(m):
    """A cut crystal: eight-sided girdle, long point down, 3.4 wide and 5 tall."""
    r = lambda q, z, off: [(q * math.sin(math.tau * (k + off) / 8), q * math.cos(math.tau * (k + off) / 8), z) for k in range(8)]
    m.loft([[(0, 0, 2.4)], r(0.95, 1.75, 0), r(1.7, 0.6, 0.0), r(1.55, -0.3, 0.0), r(0.8, -1.7, 0), [(0, 0, -2.6)]], "x", "x")


def hand(m):
    """A giant right palm pressed down on the board, fingers toward -Y, 9 wide, 8.4 long."""
    box = lambda y, x0, x1, z0, z1: [(x0, y, z0), (x1, y, z0), (lerp(x1, x0, 0.12), y, z1), (lerp(x0, x1, 0.12), y, z1)]
    m.loft([box(4.2, -1.3, 1.3, 0.4, 1.7), box(3.0, -1.6, 1.6, 0.15, 1.9), box(0.6, -2.5, 2.3, 0.1, 1.8), box(-0.6, -2.6, 2.3, 0.2, 1.5)], "x", "x")
    for x, a, ln in ((-2.05, -0.34, 3.0), (-0.75, -0.1, 3.7), (0.55, 0.12, 3.6), (1.8, 0.38, 2.9)):
        q = lambda t, w, z0, z1: [(x + math.sin(a) * t - w, -0.4 - math.cos(a) * t, z0), (x + math.sin(a) * t + w, -0.4 - math.cos(a) * t, z0), (x + math.sin(a) * t + w * 0.7, -0.4 - math.cos(a) * t, z1), (x + math.sin(a) * t - w * 0.7, -0.4 - math.cos(a) * t, z1)]
        m.loft([q(0, 0.52, 0.35, 1.35), q(ln * 0.5, 0.56, 0.75, 1.75), q(ln * 0.8, 0.5, 0.3, 1.2), q(ln, 0.34, 0.0, 0.5)], "x", "x")
    t = lambda p, w, z0, z1: [(p[0], p[1] + w, z0), (p[0], p[1] - w, z0), (p[0], p[1] - w * 0.7, z1), (p[0], p[1] + w * 0.7, z1)]
    m.loft([t((1.6, 2.0), 0.75, 0.2, 1.5), t((3.0, 1.2), 0.62, 0.5, 1.5), t((4.2, -0.2), 0.4, 0.0, 0.7)], "x", "x")


def echo(sc, rig, body, action, seconds, name, faces):
    """A coarse still of him: the posed body cut down to `faces` triangles, back in rest height."""
    rig.data.pose_position = "POSE"
    rig.animation_data_create().action = bpy.data.actions[action]
    sc.frame_set(round(seconds * 30) + 1)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(body.evaluated_get(dg), depsgraph=dg)
    me.transform(body.matrix_world)
    me.use_fake_user = True  # props() clears unused data
    return me, name, faces


def build_props(sc0, rig, body):
    bpy.context.window.scene = sc0
    stills = [echo(sc0, rig, body, *q) for q in (("VoidSeer_EchoStep", 1.05, "SeerDash", 700), ("VoidSeer_Phase3", 0.95, "SeerGhost", 700))]
    sc, obs = props("SeerProps", [("FateEye", eye, "8A3FE8"), ("VoidCore", core, "7B3FE0"), ("VoidHand", hand, "F07BFF")])
    for me, name, faces in stills:
        me.use_fake_user = False
        me.materials.clear()
        me.materials.append(material("M_" + name, hexrgb("D65CFF")))
        me.polygons.foreach_set("material_index", [0] * len(me.polygons))
        ob = bpy.data.objects.new(name, me)
        sc.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        with bpy.context.temp_override(object=ob, active_object=ob):
            mod = ob.modifiers.new("Skin", "REMESH")  # one closed skin first, or cutting tears the many small parts apart
            mod.mode, mod.voxel_size = "VOXEL", 0.13
            bpy.ops.object.modifier_apply(modifier="Skin")
            mod = ob.modifiers.new("Cut", "DECIMATE")
            mod.ratio = faces / sum(len(p.vertices) - 2 for p in ob.data.polygons)
            bpy.ops.object.modifier_apply(modifier="Cut")
        lo, hi = (V([f(v.co[i] for v in ob.data.vertices) for i in range(3)]) for f in (min, max))
        ob.data.transform(Matrix.Translation(-(lo + hi) / 2))  # centred, like Roblox shows it
        obs[name] = ob
    return sc, obs
