"""Pose solver for the World 3 rigs: poses are written in ARMATURE axes (front -Y, +Z up, left = +X), limbs by IK.

A pose is {key: (x, y, z)}; a missing key is rest.
  "hips"              translation of the Hips bone
  "<Bone>"            local rotation in degrees about armature axes, on top of the parent's
  "hand_L" "foot_L"   offset of the wrist / ankle from its rest place (IK moves the two bones above it)
  "root" "Root"       moves / turns the whole figure, planted hands and feet included; "flip" (deg, 0, 0) somersaults it round PIVOT
  "aim_<Hand>"        aims = {hand: rest direction of its weapon}: how far the weapon's direction moves from rest; "roll_<Hand>" turns it
  "Hand_L" "Foot_L"   ABSOLUTE orientation of the hand / foot (0 = flat on the ground, whatever the body does);
                      a limb named in `follow` turns with its forearm instead (hanging hands)
+rx bows the front down and lifts whatever points backward; +rz turns the front to the character's left ... (right-hand rule).
clip() blends keyed poses, adds lag on the loose bones and writes a Blender action that gen_clip_luau.py bakes."""
import math

import bpy
from mathutils import Euler, Matrix, Vector


def ease(t, kind):
    if kind == "in":
        return t * t * t
    if kind == "hit":  # a strike that can still be followed by eye
        return t * t
    if kind == "out":
        return 1 - (1 - t) ** 3
    if kind == "back":  # shoots a little past the pose and settles
        t -= 1
        return 1 + 2.9 * t * t * t + 1.9 * t * t
    if kind == "lin":
        return t
    return t * t * (3 - 2 * t)


def mirror(pose):
    out = {}
    for k, v in pose.items():
        k2 = k[:-1] + ("R" if k[-1] == "L" else "L") if k[-2:] in ("_L", "_R") else k
        out[k2] = (-v[0], v[1], v[2]) if k[0].islower() else (v[0], -v[1], -v[2])
    return out


def both(**kw):
    """both(hand=(x, y, z)) -> hand_L and its mirror image hand_R."""
    left = {k + "_L": v for k, v in kw.items()}
    return {**left, **mirror(left)}


def add(*poses):
    out = {}
    for p in poses:
        for k, v in p.items():
            a = out.get(k, (0, 0, 0))
            out[k] = tuple(x + y for x, y in zip(a, v))
    return out


def blend(a, b, t):
    return {k: tuple(x + (y - x) * t for x, y in zip(a.get(k, (0, 0, 0)), b.get(k, (0, 0, 0)))) for k in set(a) | set(b)}


PIVOT = Vector((0, 0, 5.4))


class Poser:
    """limbs: {effector: (upper, lower)}, e.g. {"Hand_L": ("UpperArm_L", "Forearm_L")}; (upper, slide) for a one-piece limb.
    loose: {bone: (driver bone, lag seconds, gain)}: the bone trails its driver's turning."""

    def __init__(self, rig, limbs, loose=None, follow=(), hips="Hips", aims=None):
        self.rig, self.limbs, self.loose, self.follow, self.hips, self.aims = rig, limbs, loose or {}, follow, hips, aims or {}
        self.b = {b.name: b for b in rig.data.bones}
        self.head = {n: b.head_local.copy() for n, b in self.b.items()}
        self.R = {n: b.matrix_local.to_3x3() for n, b in self.b.items()}
        self.parent = {n: b.parent.name if b.parent else None for n, b in self.b.items()}
        self.order = [b.name for b in rig.data.bones]  # parents first in Blender's list
        self.skip = {x for u in limbs.values() for x in u}

    def solve(self, pose):
        """{bone: (location, quaternion)} in bone space (matrix_basis), plus the posed head positions."""
        D, P = {None: Matrix.Identity(3)}, {}
        ik = {self.limbs[e][0]: e for e in self.limbs}
        for n in self.order:
            p = self.parent[n]
            if n not in P:
                P[n] = (P[p] + D[p] @ (self.head[n] - self.head[p])) if p else self.head[n].copy()
            if n == self.hips:
                P[n] += D["Root"] @ Vector(pose.get("hips", (0, 0, 0)))
            if n in ik:
                self._limb(n, ik[n], pose, D, P)
            elif n in self.aims:  # a held weapon: "aim_<hand>" = change of the direction it points in, whatever the arm does
                r = self.aims[n]
                D[n] = D["Root"] @ r.rotation_difference((r + Vector(pose.get("aim_" + n, (0, 0, 0)))).normalized()).to_matrix() @ Matrix.Rotation(math.radians(pose.get("roll_" + n, (0, 0, 0))[0]), 3, r)
            elif n not in D:
                e = Euler([math.radians(a) for a in pose.get(n, (0, 0, 0))], "XYZ").to_matrix()
                D[n] = D["Root"] @ e if n in self.limbs and n not in self.follow else D[p] @ e
            if n == "Root":
                D[n] = D[n] @ Matrix.Rotation(math.radians(pose.get("flip", (0, 0, 0))[0]), 3, "X")
                P[n] = P[n] + Vector(pose.get("root", (0, 0, 0))) + (PIVOT - D[n] @ PIVOT if pose.get("flip", (0, 0, 0))[0] else Vector())
        out = {}
        for n in self.order:
            p = self.parent[n]
            local = self.R[n].inverted() @ D[p].inverted() @ D[n] @ self.R[n]
            rest = (P[p] + D[p] @ (self.head[n] - self.head[p])) if p else self.head[n]
            loc = self.R[n].inverted() @ D[p].inverted() @ (P[n] - rest)
            out[n] = (loc if loc.length > 1e-4 else Vector(), local.to_quaternion())
        return out, P

    def _peg(self, up, eff, pose, D, P):
        """One stiff bone from shoulder to wrist (the old part rigs): it points at the target and the hand slides up to `slide` of its length to reach it."""
        slide = self.limbs[eff][1]
        s0, w0 = self.head[up], self.head[eff]
        t = P["Root"] + D["Root"] @ (w0 - self.head["Root"] + Vector(pose.get(eff[0].lower() + eff[1:], (0, 0, 0))))
        d, line = t - P[up], D[self.parent[up]] @ (w0 - s0)
        n = line.length
        D[up] = line.rotation_difference(d).to_matrix() @ D[self.parent[up]] @ Matrix.Rotation(math.radians(pose.get("twist_" + eff, (0, 0, 0))[0]), 3, w0 - s0)
        P[eff] = P[up] + d.normalized() * min(max(d.length, n * (1 - slide)), n * (1 + slide))

    def _limb(self, up, eff, pose, D, P):
        lo = self.limbs[eff][1]
        if not isinstance(lo, str):
            return self._peg(up, eff, pose, D, P)
        s0, e0, w0 = self.head[up], self.head[lo], self.head[eff]
        a, b = (e0 - s0).length, (w0 - e0).length
        s = P[up]
        t = P["Root"] + D["Root"] @ (w0 - self.head["Root"] + Vector(pose.get(eff[0].lower() + eff[1:], (0, 0, 0))))
        d = t - s
        r = min(max(d.length, abs(a - b) + 0.1), (a + b) * 0.985)
        d.normalize()
        rest_line = (w0 - s0).normalized()
        pole = D[self.parent[up]] @ ((e0 - s0) - rest_line * (e0 - s0).dot(rest_line)) + Vector(pose.get("pole_" + eff, (0, 0, 0)))
        pole = (pole - d * pole.dot(d)).normalized()
        x = (r * r + a * a - b * b) / (2 * r)
        e = s + d * x + pole * math.sqrt(max(a * a - x * x, 0.0))
        w = s + d * r

        def frame(u, v):
            u = u.normalized()
            n = u.cross(v).normalized()
            return Matrix((u, n, u.cross(n))).transposed()

        D[up] = frame(e - s, w - e) @ frame(e0 - s0, w0 - e0).inverted()
        D[lo] = frame(w - e, e - s) @ frame(w0 - e0, e0 - s0).inverted()
        P[lo], P[eff] = e, w

    def at(self, keys, t):
        for (t0, a, _), (t1, b, k) in zip(keys, keys[1:]):
            if t <= t1:
                return blend(a, b, ease(min(1, max(0, (t - t0) / (t1 - t0))), k))
        return keys[-1][1]

    def sample(self, fn, frames, fps, loop):
        """fn(t) -> pose, with the loose bones trailing their driver."""
        dur = frames / fps
        poses = []
        for f in range(frames if loop else frames + 1):
            t = f / fps
            p = dict(fn(t))
            for bone, (drv, lag, gain) in self.loose.items():
                back = fn((t - lag) % dur if loop else max(0.0, t - lag))
                chain, now, old = drv, Vector(), Vector()
                while chain:  # turning adds up along the spine
                    now += Vector(p.get(chain, (0, 0, 0)))
                    old += Vector(back.get(chain, (0, 0, 0)))
                    chain = self.parent[chain]
                rise = p.get("hips", (0, 0, 0))[2] - back.get("hips", (0, 0, 0))[2]
                d = (old - now) * gain
                d.x += rise * -14 * gain * (1 if self.b[bone].tail_local.y > self.b[bone].head_local.y + 0.5 else 0)
                p[bone] = tuple(a + max(-45, min(45, b)) for a, b in zip(p.get(bone, (0, 0, 0)), d))
            poses.append(p)
        return poses

    def write(self, name, poses, markers=(), fps=30, hold=1, loop=0):
        old = bpy.data.actions.get(name)
        if old:
            bpy.data.actions.remove(old)
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        self.rig.animation_data_create().action = act
        last = {}
        for i, p in enumerate(poses):
            for n, (loc, q) in self.solve(p)[0].items():
                pb = self.rig.pose.bones[n]
                if n in last and q.dot(last[n]) < 0:
                    q.negate()
                last[n] = q
                pb.location, pb.rotation_quaternion = loc, q
                pb.keyframe_insert("rotation_quaternion", frame=i + 1)
                if n in (self.hips, "Root"):
                    pb.keyframe_insert("location", frame=i + 1)
        for t, m in markers:
            mk = act.pose_markers.new(m)
            mk.frame = round(t * fps) + 1
        act["hold"], act["loop"] = hold, loop
        return act
