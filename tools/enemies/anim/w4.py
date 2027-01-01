"""Shared words of the World 4 bosses (exec'd by their files): the limbs and loose cloth come from the walk in tools/enemies/w4/<stem>_anim.py."""
OUT, HIPS, CHEST, HEAD, HAND = BOSS, "Hips", "Chest", "Head", "Hand"
FOLLOW = ("Hand_L", "Hand_R")
_w4 = {**globals()}
for f in (os.path.join("w3", "gait.py"), os.path.join("w4", "moves.py"), os.path.join("w4", STEM + "_anim.py")):
    exec(open(os.path.join(HERE, "..", f), encoding="utf-8").read(), _w4)
LIMBS, RIG = _w4["LIMBS"], next(o.name for o in bpy.data.objects if o.type == "ARMATURE")
LOOSE = {k: v for k, v in _w4.get("LOOSE", {}).items() if k in bpy.data.objects[RIG].data.bones}
FIST, OPEN = both(Fingers=(0, 34, 0)), both(Fingers=(0, -40, 0))


def heel(a):
    """How far the ankle rises when the foot rolls onto its toes by `a` degrees."""
    a = math.radians(max(0, a))
    return TOE * math.sin(a) + ANKLE * math.cos(a) - ANKLE


def ft(s, x=0, y=0, pitch=0, yaw=0):
    """A planted foot: x outward, y back; pitch lifts the heel off the floor."""
    return step(s, x, y, heel(pitch), pitch, yaw)


def flat(s, rx=0, ry=0, rz=0):
    """Hand turned against its forearm; -rx cocks it up like a palm strike."""
    return {f"Hand_{s}": (rx, side(s) * ry, side(s) * rz)}


def flats(rx=0, ry=0, rz=0):
    return {**flat("L", rx, ry, rz), **flat("R", rx, ry, rz)}


PALM_L = (-1, 0, 0)  # where a left palm looks at rest: at the thigh


def aimed(pose, fingers, palm, side="L"):
    """The free hand turned so its fingers and its palm point along these directions, whatever the arm does (clips of the films)."""
    n, rest = f"Hand_{side}", PO.head
    out = PO.solve({k: v for k, v in pose.items() if k != n})[0]

    def turn(b):
        up = turn(PO.parent[b]) if PO.parent[b] else Matrix.Identity(3)
        return up @ PO.R[b] @ out[b][1].to_matrix() @ PO.R[b].inverted()

    def frame(f, p):
        f = Vector(f).normalized()
        p = (Vector(p) - f * Vector(p).dot(f)).normalized()
        return Matrix((f, p, f.cross(p))).transposed()
    f0 = rest[f"Fingers_{side}"] - rest[n]
    want = frame(fingers, palm) @ frame(f0, PALM_L).transposed()
    e = (turn(PO.parent[n]).inverted() @ want).to_euler("XYZ")
    return {**pose, n: tuple(math.degrees(a) for a in e)}


def grip(s, curl):
    return {f"Fingers_{s}": (0, side(s) * curl, 0)}


def up(z):
    """The whole figure off the ground."""
    return {"root": (0, 0, z)}


def air(l=(0.1, -0.4, 0.2, 30), r=(0.1, 0.7, 0.5, 45)):
    """Dangling feet of a jump or a float: (x, y, z, pitch)."""
    return {**step("L", *l), **step("R", *r)}


def key(t0, a, *rest):
    """key(0, pose, t, pose, ease, t, pose, ease ...) -> keys."""
    out = [(t0, a, "s")]
    for i in range(0, len(rest), 3):
        out.append(tuple(rest[i:i + 3]))
    return out


def runner(arms, seconds=0.56, stride=1.9, lean=18):
    """A sprint cycle (it loops). arms(s) -> pose of the hands; s = 1 right hand ahead, -1 left hand ahead, 0 in passing."""
    def put(front, back, s):  # one foot out in front, the other thrown up behind
        return add(body(0.75, 0.2, lean=lean, chest=10, head=-lean - 6, twist=15 * s), step(front, -0.15, -stride, 0.2, -16), step(back, -0.1, stride, 1.2, 66), arms(s))

    def through(stands, swings):
        return add(body(0.5, 0.2, lean=lean, chest=8, head=-lean - 4), step(stands, -0.1, 0.1, 0, 8), step(swings, 0, -0.7, 1.7, 44), arms(0))
    a, b, h = put("L", "R", 1), put("R", "L", -1), seconds / 4
    return Clip(seconds, key(0, a, h, through("L", "R"), "s", 2 * h, b, "s", 3 * h, through("R", "L"), "s", 4 * h, a, "s"))
