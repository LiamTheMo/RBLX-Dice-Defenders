"""Blender-side helper for authoring boss cast / pose actions (docs/BOSS_CLIPS.md) on an existing boss armature.

Run inside Blender (MCP execute_blender_code or `blender --python`): `exec(open(PATH).read())`, then use `Author(rig)`.

Poses are written in ARMATURE axes, not bone-roll axes, so they read like a sketch (Blender: +Z up, front = -Y, right side = -X):
  pose = {"Chest": (rx, ry, rz), "@Body": (tx, ty, tz), ...}   degrees / Blender units, missing bone = rest
  +rx  tilts the bone's top toward the front (bow / lean forward); a hanging limb swings BACK with +rx, forward with -rx
  +ry  on a right-side (_R) bone swings a hanging limb out to the side; on _L bones use -ry (sym() mirrors for you)
  "@Bone" is an armature-space translation of that bone (Root / Body only in practice)
Rotation of a child is relative to its parent's already-applied rotation (like a skeleton in the viewport).
`Author.solve` turns that into the bone-local `matrix_basis` Blender (and the baker) wants: basis = Rrest^-1 d Rrest.
Keys with leg bends are auto-grounded (Body z is lowered so the lowest foot stays at its rest height) unless air=True.
"""
import math

import bpy
from mathutils import Euler, Matrix, Vector

FPS = 30
KNEE_Z = 0.5  # lowest allowed knee height (a knee is about this thick), see Author.grounded


def sym(**kw):
    """sym(Arm=(rx,ry,rz)) -> {"Arm_R": v, "Arm_L": mirrored v} (rotation mirrored across the X = 0 plane)."""
    out = {}
    for k, v in kw.items():
        out[k + "_R"] = tuple(v)
        out[k + "_L"] = (v[0], -v[1], -v[2])
    return out


def mix(*poses, **scaled):
    """Merge pose dicts left to right (later wins)."""
    out = {}
    for p in poses:
        out.update(p)
    return out


def lerp_pose(a, b, t):
    """Component-wise blend of two poses (missing bone = 0)."""
    out = {}
    for k in set(a) | set(b):
        va, vb = a.get(k, (0, 0, 0)), b.get(k, (0, 0, 0))
        out[k] = tuple(x + (y - x) * t for x, y in zip(va, vb))
    return out


def scale_pose(p, s):
    return {k: tuple(x * s for x in v) for k, v in p.items()}


class Author:
    def __init__(self, rig, feet=("Foot_R", "Foot_L")):
        self.rig = rig
        self.feet = feet
        bones = list(rig.data.bones)
        self.R = {b.name: b.matrix_local.to_3x3() for b in bones}
        self.parent = {b.name: (b.parent.name if b.parent else None) for b in bones}
        self.order, seen = [], set()
        def add(b):
            if b.name in seen:
                return
            if b.parent:
                add(b.parent)
            seen.add(b.name)
            self.order.append(b.name)
        for b in bones:
            add(b)
        self.rig.data.pose_position = "POSE"
        self.knees = tuple(f.replace("Foot", "Shin") for f in feet)
        self.rest_foot = self._foot_z({})[0]

    # -- math --------------------------------------------------------------------------------------------------
    def solve(self, pose):
        """{bone: (location Vector, quaternion)} bone-local basis for an armature-axes pose."""
        D, out = {}, {}
        for n in self.order:
            p = self.parent[n]
            Dp = D[p] if p else Matrix.Identity(3)
            d = Euler([math.radians(a) for a in pose.get(n, (0, 0, 0))], "XYZ").to_matrix()
            D[n] = Dp @ d
            R = self.R[n]
            out[n] = (R.inverted() @ Dp.inverted() @ Vector(pose.get("@" + n, (0, 0, 0))), (R.inverted() @ d @ R).to_quaternion())
        return out

    def fk(self, pose):
        """{bone: 4x4 armature-space pose matrix} by forward kinematics (no scene / depsgraph involved)."""
        P = {}
        for n, (loc, q) in self.solve(pose).items():
            b = self.rig.data.bones[n]
            basis = Matrix.Translation(loc) @ q.to_matrix().to_4x4()
            if b.parent:
                P[n] = P[b.parent.name] @ (b.parent.matrix_local.inverted() @ b.matrix_local) @ basis
            else:
                P[n] = b.matrix_local @ basis
        return P

    def point(self, P, bone, rest_point):
        """Where a point that sits at `rest_point` (armature space, rest pose) on `bone` is in the pose P (from fk)."""
        return P[bone] @ self.rig.data.bones[bone].matrix_local.inverted() @ Vector(rest_point)

    def ik(self, pose, chain, goals, iters=2500, seed=1, reg=2e-5):
        """Tiny gradient-free IK: solve the (rx, ry, rz) degrees of every bone in `chain` so each goal
        (bone, rest_point, target_point, weight) is met in armature space; the other bones of `pose` stay. Returns
        (pose, residual length). Random-restart hill climbing, plenty for arm chains."""
        import random
        rnd = random.Random(seed)
        start = [v for b in chain for v in pose.get(b, (0, 0, 0))]

        def build(x):
            q = dict(pose)
            for i, b in enumerate(chain):
                q[b] = tuple(x[3 * i:3 * i + 3])
            return q

        def loss(x):
            P = self.fk(build(x))
            return sum(w * (self.point(P, b, rp) - Vector(t)).length_squared for b, rp, t, w in goals) + reg * sum((v - v0) ** 2 for v, v0 in zip(x, start))

        x, best, step = start[:], loss(start), 40.0
        for it in range(iters):
            c = x[:]
            if rnd.random() < 0.25:
                c = [v + rnd.gauss(0, step * 0.4) for v in c]
            else:
                i = rnd.randrange(len(c))
                c[i] += rnd.gauss(0, step)
            c = [max(-200, min(200, v)) for v in c]
            lc = loss(c)
            if lc < best:
                x, best = c, lc
            if it % 500 == 499:
                step *= 0.55
        P = self.fk(build(x))
        res = sum((self.point(P, b, rp) - Vector(t)).length for b, rp, t, w in goals)
        return build(x), res

    def _foot_z(self, pose):
        """Lowest foot-tail height and lowest knee height (armature space) of a pose."""
        P = self.fk(pose)
        foot = min((P[f] @ Vector((0, self.rig.data.bones[f].length, 0))).z for f in self.feet if f in P)
        # a kneeling pose rests on the knees (shin heads), not on the feet that hang in the air behind
        knee = min((P[k].translation.z for k in self.knees if k in P), default=99)
        return foot, knee

    def grounded(self, pose):
        """pose with '@Body' z raised / lowered so the lowest foot sits at its rest height (applies to leg-bending poses)."""
        p = dict(pose)
        p.setdefault("@Body", (0, 0, 0))
        for _ in range(2):  # two passes: moving Body does not change the leg shape, one is exact; the second is a safety
            foot, knee = self._foot_z(p)
            dz = max(self.rest_foot - foot, KNEE_Z - knee)
            b = p["@Body"]
            p["@Body"] = (b[0], b[1], b[2] + dz)
        return p

    def floored(self, pose, margin=0.35, skip=("Wing", "Edge", "Fan", "Lobe", "Antenna", "Tip", "Plume", "Cape", "Tabard", "Hem")):
        """pose with '@Body' z set so the lowest head / tail of any non-cloth bone sits `margin` above the floor (a prone / lying body:
        `grounded` only looks at the feet)."""
        p = dict(pose)
        p.setdefault("@Body", (0, 0, 0))
        for _ in range(2):
            P = self.fk(p)
            z = min(min(self.point(P, b.name, b.head_local).z, self.point(P, b.name, b.tail_local).z)
                    for b in self.rig.data.bones if not b.name.startswith(skip))
            bb = p["@Body"]
            p["@Body"] = (bb[0], bb[1], bb[2] + margin - z)
        return p

    # -- actions -----------------------------------------------------------------------------------------------
    def action(self, name, keys, markers=(), hold=True, loop=False):
        """keys: [(frame, pose) | (frame, pose, {"ip": "LINEAR"|"BEZIER"|"CONSTANT", "air": bool})], frame 1 first.
        markers: [(frame, "impact[:Preset[:scale]]")]; every action gets at least one marker (the baker would otherwise fall
        back to the scene timeline markers, which the walk uses)."""
        if name in bpy.data.actions:
            bpy.data.actions.remove(bpy.data.actions[name])
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        ad = self.rig.animation_data_create()
        ad.action = act
        keys = [(k[0], k[1], k[2] if len(k) > 2 else {}) for k in keys]
        bones = sorted({b.lstrip("@") for _, p, _ in keys for b in p})
        legs = {"Thigh_R", "Thigh_L", "Shin_R", "Shin_L", "Foot_R", "Foot_L"}
        prev = {}
        for f, pose, o in keys:
            if not o.get("air") and (legs & set(pose)):
                pose = self.grounded(pose)
            solved = self.solve(pose)
            bpy.context.scene.frame_set(f)
            for n in bones:
                loc, q = solved[n]
                if n in prev and prev[n].dot(q) < 0:
                    q = -q  # keep the quaternion on one hemisphere so interpolation never flips
                prev[n] = q.copy()
                pb = self.rig.pose.bones[n]
                pb.rotation_mode = "QUATERNION"
                pb.location, pb.rotation_quaternion = loc, q
                pb.keyframe_insert("rotation_quaternion", frame=f, group=n)
                pb.keyframe_insert("location", frame=f, group=n)
        self._interpolate(act, keys)
        a0, a1 = keys[0][0], keys[-1][0]
        act.use_frame_range = True
        act.frame_start, act.frame_end = a0, a1
        for f, m in markers or [(a0, "start")]:
            act.pose_markers.new(m).frame = f
        act["hold"], act["loop"] = int(hold), int(loop)
        return act

    def _interpolate(self, act, keys):
        slot = self.rig.animation_data.action_slot
        fcs = [fc for l in act.layers for s in l.strips for fc in s.channelbag(slot).fcurves]
        for fc in fcs:
            for kp in fc.keyframe_points:
                kp.interpolation = "BEZIER"
            for (f, _, o), kp in zip(keys, fc.keyframe_points):
                if o.get("ip"):
                    kp.interpolation = o["ip"]
            fc.update()

    def clear_pose(self):
        for pb in self.rig.pose.bones:
            pb.location = (0, 0, 0)
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.rotation_euler = (0, 0, 0)


def render_frames(rig, jobs, out_dir, cam_loc, cam_target, size=(420, 520), lens=55):
    """Render `jobs` = [(actionName, frame)] with Workbench from one camera to out_dir/<i>.png and return the paths (Blender's
    Python has no PIL: tools/enemies/w1/clip_sheet.py joins them with the system Python). Restores the scene."""
    import os
    sc = bpy.context.scene
    keep = dict(engine=sc.render.engine, rx=sc.render.resolution_x, ry=sc.render.resolution_y, cam=sc.camera,
                fp=sc.render.filepath, fr=sc.frame_current, pct=sc.render.resolution_percentage)
    shading = sc.display.shading
    keep_sh = (shading.light, shading.color_type, shading.show_shadows)
    cam_data = bpy.data.cameras.new("_tmpcam")
    cam_data.lens = lens
    cam = bpy.data.objects.new("_tmpcam", cam_data)
    sc.collection.objects.link(cam)
    cam.location = Vector(cam_loc)
    cam.rotation_euler = (Vector(cam_target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    try:
        sc.render.engine = "BLENDER_WORKBENCH"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = size[0], size[1], 100
    shading.light, shading.color_type, shading.show_shadows = "STUDIO", "SINGLE", False
    shading.single_color = (0.78, 0.8, 0.86)
    keep_ol = (shading.show_object_outline, shading.show_cavity)
    shading.show_object_outline, shading.show_cavity = True, True
    cyc = bpy.data.objects.get("Cyclorama")  # the portrait backdrop hides the boss's shadow-less silhouette horizon: not wanted here
    keep_cyc = cyc.hide_render if cyc else None
    if cyc:
        cyc.hide_render = True
    os.makedirs(out_dir, exist_ok=True)
    paths = []
    ad = rig.animation_data_create()
    for i, (an, fr) in enumerate(jobs):
        ad.action = bpy.data.actions[an]
        sc.frame_set(fr)
        sc.render.filepath = os.path.join(out_dir, f"{i}.png")
        bpy.ops.render.render(write_still=True)
        paths.append(sc.render.filepath)
    sc.camera = keep["cam"]
    bpy.data.objects.remove(cam)
    bpy.data.cameras.remove(cam_data)
    sc.render.engine, sc.render.resolution_x, sc.render.resolution_y = keep["engine"], keep["rx"], keep["ry"]
    sc.render.filepath, sc.render.resolution_percentage = keep["fp"], keep["pct"]
    shading.light, shading.color_type, shading.show_shadows = keep_sh
    shading.show_object_outline, shading.show_cavity = keep_ol
    if cyc:
        cyc.hide_render = keep_cyc
    sc.frame_set(keep["fr"])
    return paths
