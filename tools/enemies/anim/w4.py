"""Shared words of the World 4 bosses (exec'd by their files): the limbs and loose cloth come from the walk in tools/enemies/w4/<stem>_anim.py."""
OUT, HIPS, CHEST, HEAD, HAND = BOSS, "Hips", "Chest", "Head", "Hand"
FOLLOW = ("Hand_L", "Hand_R")
_w4 = {**globals()}
for f in (os.path.join("w3", "gait.py"), os.path.join("w4", "moves.py"), os.path.join("w4", STEM + "_anim.py")):
    exec(open(os.path.join(HERE, "..", f), encoding="utf-8").read(), _w4)
LIMBS, RIG = _w4["LIMBS"], next(o.name for o in bpy.data.objects if o.type == "ARMATURE")
LOOSE = {k: v for k, v in _w4["LOOSE"].items() if k in bpy.data.objects[RIG].data.bones}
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
