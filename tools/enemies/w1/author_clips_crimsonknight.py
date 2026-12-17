"""Crimson Knight (W1B3) cast / pose actions. Run in Blender with W1B3_CrimsonKnight.blend open:
    ONLY = None            # or a list of clip names to (re)build, e.g. ["BladeRush", "Death"]
    exec(open(r"<repo>/tools/enemies/w1/author_clips_crimsonknight.py").read())
Needs clip_author.py (same folder). Creates `CrimsonKnight_<Ability>` for BossKits.CrimsonKnight (BladeRush, ShadowRanks, ParryStance,
VowMark, CrimsonFury) plus Phase2 / Phase3 / Death / Entrance / Stagger / ParryHold (loop) / ParryRecoil / ParryBreak. 30 fps, frame 1 =
first pose, `impact` marker = the strike frame (BossAbilityLib CastAt = impact seconds, ClipSeconds = clip length). Events stay PLAIN: the
CrimsonKnightFx hooks already play the shake / hit stop / flash of every ability.
The sword is 7.3 studs long and skinned to Hand_R; sword poses are solved by Author.ik from a grip point and a tip point (armature
space, front = -Y), the left hand follows the pommel. Pose notes: BOSS_ABILITY_VFX_PROMPTS.md (f) lines."""
import os

HERE = os.path.dirname(os.path.abspath(globals().get("__file__", r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\tools\enemies\w1\x.py")))
exec(open(os.path.join(HERE, "clip_author.py")).read())

rig = bpy.data.objects["CrimsonKnightRig"]
A = Author(rig)
ONLY = globals().get("ONLY")

# sword in the rest pose (hand-local geometry measured from the Hand_R vertex group: pommel, grip centre, tip; blade axis)
POM = Vector((-3.01, -1.75, 6.21))
GRIP = Vector((-2.04, -0.83, 6.03))
TIP = Vector((2.52, 3.06, 6.5))
AX = (TIP - POM).normalized()
_hl = rig.data.bones["Hand_L"]
HAND_L = (_hl.head_local + _hl.tail_local) / 2


def torso(c=0, h=0, b=0, tw=0):
    return {"Chest": (c, 0, tw), "Head": (h, 0, 0), "Body": (b, 0, 0)}


def legs(k, w=0):  # knee bend k degrees, feet apart w degrees
    return sym(Thigh=(-0.8 * k, w, 0), Shin=(1.6 * k, 0, 0), Foot=(-0.8 * k, -w, 0))


def cape(a):  # + trails behind, - swings forward
    return {"Cape1": (a, 0, 0), "Cape2": (a * 0.9, 0, 0), "Cape3": (a * 0.8, 0, 0), "Cape4": (a * 0.7, 0, 0), "Tabard": (a * 0.5, 0, 0)}


def plume(a):  # + pulls forward over the face, - streams back
    return {"Plume1": (a, 0, 0), "Plume2": (a * 0.7, 0, 0), "Plume3": (a * 0.6, 0, 0), "Plume4": (a * 0.5, 0, 0)}


def at(y=0, z=0, x=0):
    return {"@Body": (x, y, z)}


def sword(base, grip, tip, left=False, seed=1):
    """base pose + right arm IK so the grip centre / blade tip reach the given points; left=True puts the left hand on the pommel."""
    p, _ = A.ik(dict(base), ["Arm_R", "Forearm_R", "Hand_R"], [("Hand_R", GRIP, Vector(grip), 3.0), ("Hand_R", TIP, Vector(tip), 1.0)], seed=seed)
    if left:
        target = A.point(A.fk(p), "Hand_R", POM + AX * 0.5)
        p, _ = A.ik(p, ["Arm_L", "Forearm_L"], [("Hand_L", HAND_L, target, 3.0)], seed=seed)
    return p


def g(pose):
    return A.grounded(pose)


def blade(grip, phi, dz, reach=6.0):
    """tip point for a blade held at `grip` pointing phi degrees from the front toward the knight's right (0 front, 90 right, 135 back-right,
    -90 left) and dz up (+) / down (-) per unit length; the grip-to-tip length of the sword is 6.0."""
    d = Vector((-math.sin(math.radians(phi)), -math.cos(math.radians(phi)), dz)).normalized()
    return Vector(grip) + d * reach


def cleave(c, tw, grip, phi, dz, legs_, back=0.0, head=0.0, arms=None):
    """two-handed horizontal-cleave pose: chest lean c / twist tw (+ twists toward the knight's left, the cutting direction), counter-turned
    head, body shifted `back` studs (+ = back), legs_ a leg dict; `arms` = the previous frame's arm angles (keeps the IK solution continuous)."""
    base = mix(torso(c, 0, 0, tw), {"Head": (0, 0, -0.6 * tw + head)}, legs_, cape(-0.3 * tw), plume(0.2 * tw), at(back), arms or {})
    p, _ = A.ik(dict(g(base)), ["Arm_R", "Forearm_R", "Hand_R"], [("Hand_R", GRIP, Vector(grip), 3.0), ("Hand_R", TIP, blade(grip, phi, dz), 1.0)], iters=900, seed=1, reg=2e-4)
    target = A.point(A.fk(p), "Hand_R", POM + AX * 0.5)
    p, _ = A.ik(p, ["Arm_L", "Forearm_L"], [("Hand_L", HAND_L, target, 3.0)], iters=500, seed=1, reg=2e-4)
    return p


def stance(front_l, back_r, w=8):
    """left foot forward by front_l degrees of thigh swing (knee bends with it), right foot back; back_r = weight on the back leg bend."""
    return {"Thigh_L": (-front_l, -w, 0), "Shin_L": (front_l * 1.2 + 6, 0, 0), "Foot_L": (front_l * 0.25, w, 0),
            "Thigh_R": (back_r * 0.5, w, 0), "Shin_R": (back_r * 1.3, 0, 0), "Foot_R": (-back_r * 0.2, -w, 0)}


# ---- named poses (built on first use) -----------------------------------------------------------------------------------------
_pose = {}
KNEEL_LEGS = mix(
    {"Thigh_R": (-72, 0, 0), "Shin_R": (84, 0, 0), "Foot_R": (-12, 0, 0)},
    {"Thigh_L": (10, 0, 0), "Shin_L": (110, 0, 0), "Foot_L": (-20, 0, 0)},
)

DEFS = {
    # crouch, sword down at the right side and back, left hand forward (BladeRush windup)
    "TRAIL": lambda: sword(g(mix(torso(26, -12), legs(46), cape(10), plume(-10), {"Arm_L": (-55, -10, 0), "Forearm_L": (-25, 0, 0)})), (-1.9, 0.3, 3.4), (-3.5, 6.4, 1.3)),
    "COIL": lambda: sword(g(mix(torso(32, -14), legs(54), cape(16), plume(-14), at(0.5), {"Arm_L": (-60, -12, 0), "Forearm_L": (-25, 0, 0)})), (-1.9, 1.0, 3.2), (-3.3, 7.0, 1.4)),
    # stretched dive, sword trailing, left arm forward (air)
    "LAUNCH": lambda: sword(mix(torso(10, -26, 52), cape(-34), plume(-12), {"Arm_L": (-100, -8, 0), "Forearm_L": (-10, 0, 0)}, at(-0.6, 0.3)), (-1.6, 1.4, 3.6), (-3.0, 8.4, 4.4)),
    "LAUNCH2": lambda: sword(mix(torso(8, -26, 58), cape(-38), plume(-14), {"Arm_L": (-104, -8, 0), "Forearm_L": (-8, 0, 0)}, at(-1.6, 0.2)), (-1.6, 1.8, 3.4), (-3.0, 8.8, 4.0)),
    # brake slide: legs forward, left hand on the floor, sword dragging
    "BRAKE": lambda: sword(
        g(mix(torso(-6, -4, -12), {"Thigh_R": (-56, 0, 0), "Shin_R": (46, 0, 0), "Foot_R": (-8, 0, 0), "Thigh_L": (-48, 0, 0), "Shin_L": (40, 0, 0), "Foot_L": (-8, 0, 0)}, cape(-36), plume(20), {"Arm_L": (-96, -14, 0), "Forearm_L": (-30, 0, 0)})),
        (-2.2, -0.2, 2.5), (-3.2, 5.6, 0.1)),
    # sword lifted off the shoulder, point down in front, both hands
    "PD": lambda: sword(g(mix(torso(-6, -4), legs(6), cape(-6))), (0, -1.0, 6.6), (0, -2.4, 0.9), left=True),
    "PD_LOW": lambda: sword(g(mix(torso(14, 10), legs(26), cape(4))), (0, -1.2, 5.4), (0, -4.4, 0.7), left=True),
    # planted, standing, both hands on the pommel, feet wide
    "PLANT": lambda: sword(g(mix(torso(6, 2), legs(6, 10), cape(0))), (0, -1.6, 6.0), (0, -2.5, 0.1), left=True),
    "PLANT_JOLT": lambda: sword(g(mix(torso(-3, 0), legs(8, 10), cape(10), at(0.25))), (0, -1.6, 6.0), (0, -2.5, 0.1), left=True),
    "PLANT_JOLT2": lambda: sword(g(mix(torso(2, 3), legs(6, 10), cape(-4), at(0.08))), (0, -1.6, 6.0), (0, -2.5, 0.1), left=True),
    # one-knee kneel, sword planted / hovering just above the floor, head bowed
    "KNEEL": lambda: sword(g(mix(torso(18, 30), KNEEL_LEGS, cape(8), plume(14))), (0, -1.3, 4.7), (0, -4.8, 0.1), left=True),
    "KNEEL_HOVER": lambda: sword(g(mix(torso(16, 28), KNEEL_LEGS, cape(6), plume(12))), (0, -1.2, 5.3), (0, -4.4, 0.9), left=True),
    "KNEEL_DEAD": lambda: sword(g(mix(torso(30, 46), KNEEL_LEGS, cape(20), plume(24))), (0, -1.2, 4.2), (0, -4.2, 0.1), left=True),
    # sword overhead in both hands, back arched; slam down in front
    "RAISED": lambda: sword(g(mix(torso(-20, -18), legs(8), cape(-14), plume(-18))), (0, -0.2, 7.4), (0, 0.6, 13.3), left=True),
    "SLAM": lambda: sword(g(mix(torso(24, 12), legs(28), cape(26), plume(24))), (0, -1.4, 4.6), (0, -4.8, 0.1), left=True),
    "HUNCH": lambda: sword(g(mix(torso(22, 24), legs(22), cape(8), plume(16))), (0, -1.4, 4.4), (0, -4.6, 0.1), left=True),
    "HUNCH2": lambda: sword(g(mix(torso(27, 28), legs(26), cape(14), plume(22))), (0, -1.4, 4.2), (0, -4.6, 0.1), left=True),
    # stagger: reel back, sword swung out to the side; drops to a knee
    "REEL": lambda: sword(g(mix(torso(-20, -18, -5), legs(20), cape(-26), plume(-20), at(0, 0.9), {"Arm_L": (-30, -55, 0)})), (-2.4, -0.8, 4.2), (-5.0, 3.0, 2.0)),
    "REEL_KNEE": lambda: sword(
        g(mix(torso(12, 22), {"Thigh_R": (-52, 0, 0), "Shin_R": (74, 0, 0), "Foot_R": (-14, 0, 0), "Thigh_L": (-8, 0, 0), "Shin_L": (66, 0, 0), "Foot_L": (-6, 0, 0)}, cape(10), plume(10), at(0, 0.4), {"Arm_L": (-24, -20, -10)})),
        (-1.9, -0.2, 3.4), (-4.0, 4.8, 0.9)),
    # one-hand sword raised, roar
    "ROAR": lambda: sword(g(mix(torso(-26, -30), legs(8), cape(-20), plume(-22), {"Arm_L": (-24, -62, 0), "Forearm_L": (-10, 0, 0)})), (-1.6, -0.4, 7.4), (-1.8, 0.5, 13.4)),
    "COIL_S": lambda: g(mix(torso(18, 8), legs(34), cape(10), plume(8))),
}


def P(name):
    if name not in _pose:
        _pose[name] = DEFS[name]()
    return _pose[name]


def blend(name, t):
    return lerp_pose({}, P(name), t)


def mixp(name, *extra):
    return mix(P(name), *extra)


IP = {"ip": "LINEAR"}
AIR = {"air": True}
clips = {}


def clip(name, keys, markers, **kw):
    if ONLY is None or name in ONLY:
        clips[name] = A.action("CrimsonKnight_" + name, keys, markers, **kw)


# ---- BladeRush (CastAt 1.0, clip 1.83; the server Dive + row Slash): a HEAVY two-handed great-sword cleave, right to left across the front.
# 0.00-0.47 s anticipation (weight shifts back and low, torso coils right, the blade is drawn back and above, ease-in), 0.47-0.57 s hold,
# 0.57-1.03 s the cleave accelerates (ease-in) and the blade crosses the front at peak speed = `impact` (f31 = 1.0 s) with a full-body turn
# and a lunge onto the left foot, 1.03-1.2 s hard ease-out only after impact: the mass overshoots (torso twist, blade dragging low, a dip
# on the plant foot), then ~0.6 s slow recovery, the blade tip dragging then lifting back onto the shoulder ----
# control keys (frame, c, tw, grip, phi, dz, stance front, stance back, body back, head): cubic-Hermite through them, one IK pose per frame
BR_KEYS = [
    (8, -4, -26, (-2.7, 0.6, 7.0), 128, 0.25, 8, 30, 0.4, 0),
    (15, -10, -50, (-3.3, 1.7, 7.7), 135, 0.35, 6, 46, 0.9, 0),  # drawn: weight back and low, blade behind and above
    (18, -11, -55, (-3.4, 1.9, 7.8), 137, 0.36, 5, 52, 1.0, 0),  # hold
    (22, -9, -52, (-3.35, 1.7, 7.6), 134, 0.33, 7, 52, 0.95, 0),
    (26, -4, -30, (-3.0, 0.6, 7.2), 118, 0.12, 20, 48, 0.4, 0),
    (28, 2, -6, (-2.4, -0.9, 6.6), 78, -0.05, 34, 40, -0.3, 0),
    (31, 8, 34, (-0.7, -2.3, 6.1), 8, -0.1, 50, 30, -1.3, 0),  # impact: blade across the front at peak speed, lunge onto the left foot
    (33, 12, 52, (1.0, -2.4, 5.6), -34, -0.2, 52, 28, -1.5, 0),
    (36, 16, 66, (2.3, -1.4, 4.8), -82, -0.32, 50, 34, -1.4, 10),  # overshoot: the mass keeps going, torso twisted, blade low
    (40, 28, 50, (1.7, -1.5, 3.9), -66, -0.6, 46, 56, -1.0, 16),  # dip on the plant foot, tip dragging
    (45, 22, 38, (1.9, -1.3, 4.5), -88, -0.35, 38, 42, -0.8, 10),  # recovery: the tip drags, then lifts
    (53, 4, 3, (-1.7, -0.9, 6.0), -130, 0.05, 6, 8, 0.0, 0),  # sword back on the shoulder, weight settled
]
BR_STOP = {15, 18, 40, 53}  # zero tangent: the draw settles into the hold, and the dip before the slow recovery


def br_pose_at(f, prev):
    ks, n = BR_KEYS, len(BR_KEYS)
    i = max(k for k in range(n - 1) if ks[k][0] <= f) if f < ks[-1][0] else n - 2
    f0, f1 = ks[i][0], ks[i + 1][0]
    u = (f - f0) / (f1 - f0)
    h = (2 * u**3 - 3 * u**2 + 1, u**3 - 2 * u**2 + u, -2 * u**3 + 3 * u**2, u**3 - u**2)

    def tan(k):
        if ks[k][0] in BR_STOP or k in (0, n - 1):
            return None
        return lambda a: (a(k + 1) - a(k - 1)) / (ks[k + 1][0] - ks[k - 1][0])

    def val(a):
        t0, t1 = tan(i), tan(i + 1)
        m0 = (t0(a) if t0 else 0) * (f1 - f0)
        m1 = (t1(a) if t1 else 0) * (f1 - f0)
        return h[0] * a(i) + h[1] * m0 + h[2] * a(i + 1) + h[3] * m1

    num = lambda j: (lambda k: ks[k][j])
    grip = tuple(val(lambda k, a=a: ks[k][3][a]) for a in range(3))
    return cleave(val(num(1)), val(num(2)), grip, val(num(4)), val(num(5)), stance(val(num(6)), val(num(7))), val(num(8)), val(num(9)), arms=prev)


BR_POSES = {}
_prev = {}
for _f in range(8, 54) if (ONLY is None or "BladeRush" in ONLY) else ():
    pz = br_pose_at(_f, _prev)
    _prev = {k: v for k, v in pz.items() if k in ("Arm_R", "Forearm_R", "Hand_R", "Arm_L", "Forearm_L", "Hand_L")}
    BR_POSES[_f] = pz

# ---- BladeRush (CastAt 1.0, clip 1.83; the server Dive + row Slash): a HEAVY two-handed great-sword cleave, right to left across the front.
# 0.00-0.47 s anticipation (weight shifts back and low, torso coils right, the blade is drawn back and above, ease-in), 0.47-0.57 s hold,
# 0.57-1.03 s the cleave accelerates (ease-in) and the blade crosses the front at peak speed = `impact` (f31 = 1.0 s) with a full-body turn
# and a lunge onto the left foot, then a hard ease-out only after impact: the mass overshoots (torso twist, blade dragging low, a dip
# on the plant foot), ~0.6 s slow recovery, the blade tip dragging then lifting back onto the shoulder ----
if ONLY is None or "BladeRush" in ONLY:
    clip("BladeRush", [(1, {})] + [(f, BR_POSES[f]) for f in range(8, 54)] + [(55, {})], [(31, "impact")])

# ---- ShadowRanks (1.0 / 1.8): sword off the shoulder point down overhead, hold, plunge into the floor, one-knee kneel, rise ----
clip("ShadowRanks", [
    (1, {}),
    (8, blend("PD", 0.55)),
    (16, P("PD")),
    (22, mixp("PD", torso(-9, -6))),
    (26, P("PD")),
    (28, P("PD"), IP),
    (31, P("KNEEL"), IP),
    (35, mixp("KNEEL", torso(22, 34))),
    (41, P("KNEEL")),
    (48, lerp_pose(P("KNEEL"), {}, 0.55)),
    (55, {}),
], [(31, "impact")])

# ---- ParryStance (1.0 / 1.8): sword lifted point down, hold, plant it, both hands on the pommel, feet wide; ends IN the stance ----
clip("ParryStance", [
    (1, {}),
    (8, blend("PD", 0.5)),
    (16, P("PD")),
    (22, mixp("PD", torso(-9, -6))),
    (26, P("PD")),
    (28, P("PD"), IP),
    (31, P("PLANT_JOLT"), IP),
    (35, P("PLANT_JOLT2")),
    (42, P("PLANT")),
    (55, P("PLANT")),
], [(31, "impact")])

# ---- ParryHold (loop 1.0 s): the planted guard, plume and cape swaying; started by code, ended with BossClips.Stop ----
clip("ParryHold", [
    (1, P("PLANT")),
    (16, mixp("PLANT", plume(10), cape(6), torso(5, 3))),
    (31, P("PLANT")),
], [(16, "sway")], loop=True)

# ---- ParryRecoil (0.4 s): a blow answered; jolts 0.25 stud back and settles in the stance (starts and ends in ParryHold's pose) ----
clip("ParryRecoil", [
    (1, P("PLANT")),
    (3, P("PLANT_JOLT")),
    (7, P("PLANT_JOLT2")),
    (13, P("PLANT")),
], [(3, "hit")])

# ---- ParryBreak (stun 2 s, starts in the stance): reels back, drops a knee, head shakes, rises ----
clip("ParryBreak", [
    (1, P("PLANT")),
    (5, P("REEL")),
    (12, P("REEL_KNEE")),
    (19, mixp("REEL_KNEE", {"Head": (22, 0, 16)})),
    (26, mixp("REEL_KNEE", {"Head": (22, 0, -16)})),
    (33, mixp("REEL_KNEE", {"Head": (24, 0, 12)})),
    (42, P("REEL_KNEE")),
    (52, lerp_pose(P("REEL_KNEE"), {}, 0.5)),
    (61, {}),
], [(5, "hit")])

# ---- VowMark (1.2 / 2.0): sword point down, sink to one knee, head bowed, hold, plunge ----
clip("VowMark", [
    (1, {}),
    (8, blend("PD", 0.5)),
    (16, P("PD")),
    (22, P("PD_LOW")),
    (28, P("KNEEL_HOVER")),
    (33, mixp("KNEEL_HOVER", torso(18, 32))),
    (36, P("KNEEL_HOVER"), IP),
    (37, P("KNEEL"), IP),
    (41, mixp("KNEEL", torso(22, 34))),
    (48, P("KNEEL")),
    (55, lerp_pose(P("KNEEL"), {}, 0.5)),
    (61, {}),
], [(37, "impact")])

# ---- CrimsonFury (1.0 / 1.8): sword overhead in both hands, arched, trembling; slam down, hunched and heaving ----
clip("CrimsonFury", [
    (1, {}),
    (7, blend("RAISED", 0.35)),
    (16, P("RAISED")),
    (21, mixp("RAISED", torso(-22, -20))),
    (25, P("RAISED")),
    (28, mixp("RAISED", torso(-22, -20))),
    (30, P("RAISED"), IP),
    (31, P("SLAM"), IP),
    (35, mixp("SLAM", torso(28, 16))),
    (41, P("HUNCH")),
    (46, P("HUNCH2")),
    (50, P("HUNCH")),
    (55, {}),
], [(31, "impact")])

# ---- Phase2 (roar, 1.6 s, mockup 33): coil, burst with the sword raised in one hand, roar; then drops to ONE KNEE and plants the sword,
# the left hand on the pommel, head bowed: the clip ENDS in that pose (KNEEL) ----
clip("Phase2", [
    (1, {}),
    (9, P("COIL_S")),
    (15, P("COIL_S"), IP),
    (18, P("ROAR")),
    (23, mixp("ROAR", torso(-28, -32))),
    (28, P("ROAR")),
    (34, mixp("ROAR", torso(-28, -32))),
    (41, P("KNEEL_HOVER")),
    (46, P("KNEEL")),
    (49, P("KNEEL")),
], [(18, "roar")])

# ---- Phase3 (bigger roar + stomp, 2.0 s, mockup 29): coil, stamp with the sword, raise it in both hands, roar; then lowers it onto the
# shoulder and ENDS standing tall, chest up, feet apart, the sword on the shoulder (the rest-style pose, not the raised one) ----
TALL = mix(torso(-6, -4), legs(4, 8), cape(-6), plume(-6))
clip("Phase3", [
    (1, {}),
    (9, P("COIL_S")),
    (17, mixp("COIL_S", legs(40))),
    (21, P("SLAM")),
    (27, P("RAISED")),
    (33, mixp("RAISED", torso(-24, -22))),
    (39, P("RAISED")),
    (45, mixp("RAISED", torso(-24, -22))),
    (53, lerp_pose(P("RAISED"), TALL, 0.7)),
    (58, TALL),
    (61, TALL),
], [(21, "stomp"), (27, "roar")])

# ---- Death (1.6 s + hold): reels, drops to a knee, leans on the planted sword, slumps and holds ----
clip("Death", [
    (1, {}),
    (5, P("REEL")),
    (13, P("REEL_KNEE")),
    (21, P("KNEEL_HOVER")),
    (29, P("KNEEL")),
    (37, P("KNEEL_DEAD")),
    (41, mixp("KNEEL_DEAD", torso(32, 48))),
    (49, mixp("KNEEL_DEAD", torso(32, 48))),
], [(29, "collapse")])

# ---- Entrance (1.5 s): lands kneeling on the planted sword, rises, flourishes it overhead, shoulders it ----
clip("Entrance", [
    (1, P("KNEEL")),
    (9, mixp("KNEEL", torso(16, 26))),
    (18, P("PLANT")),
    (24, P("RAISED")),
    (32, mixp("RAISED", torso(-22, -20))),
    (40, lerp_pose(P("RAISED"), {}, 0.5)),
    (46, {}),
], [(1, "land"), (24, "roar")])

# ---- Stagger (stunned / broken): reel back, drop to a knee, recover ----
clip("Stagger", [
    (1, {}),
    (4, P("REEL")),
    (12, P("REEL_KNEE")),
    (22, lerp_pose(P("REEL_KNEE"), {}, 0.4)),
    (30, lerp_pose(P("REEL_KNEE"), {}, 0.8)),
    (37, {}),
], [(4, "hit")])

rig.animation_data.action = bpy.data.actions.get("W1B3_CrimsonKnight_Walk")  # may be absent in the authoring file
A.clear_pose()
print("authored", {k: (int(v.frame_range[0]), int(v.frame_range[1])) for k, v in clips.items()})
