"""King Ant (W1B1) cast / pose actions. Run in Blender with W1B1_KingAnt.blend open:
    exec(open(r"<repo>/tools/enemies/w1/author_clips_kingant.py").read())
Needs clip_author.py (same folder). Creates the `KingAnt_<Ability>` actions (ability ids of BossKits.HiveSovereign), plus
KingAnt_Phase2 / Phase3 / Death / Entrance / Stagger / ChrysalisHold. 30 fps, frame 1 = first pose, `impact` marker = the strike frame
(ability timings from BossAbilityLib: CastAt = impact seconds, ClipSeconds = clip length). Events stay PLAIN (no Feel preset): the
KingAntFx hooks already play every shake / hit stop / preset. Pose notes: docs/BOSS_CLIPS.md, BOSS_ABILITY_VFX_PROMPTS.md (f) lines."""
import os

HERE = os.path.dirname(os.path.abspath(globals().get("__file__", r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\tools\enemies\w1\x.py")))
exec(open(os.path.join(HERE, "clip_author.py")).read())

rig = bpy.data.objects["KingAntRig"]
A = Author(rig)


def wings(o, rx=0, tip=0):  # o: degrees out from folded (110 = fully spread), rx: <0 forward / >0 swept back
    return sym(Wing=(rx, o, 0), Edge=(0, tip, 0), Fan=(rx * 0.8, o * 0.85, 0), Lobe=(0, tip * 0.8, 0))


def arms(rx=0, ry=0, fx=0):  # rx < 0 swings forward, ry out to the side, fx < 0 bends the elbow forward
    return sym(Arm=(rx, ry, 0), Forearm=(fx, 0, 0))


def torso(c=0, h=0, b=0, tw=0):  # chest / head pitch (+ = forward / bow), body pitch, chest twist
    return {"Chest": (c, 0, tw), "Head": (h, 0, 0), "Body": (b, 0, 0)}


def legs(k, w=0):  # knee bend, k degrees; w = feet apart (degrees out at the hips)
    return sym(Thigh=(-0.8 * k, w, 0), Shin=(1.6 * k, 0, 0), Foot=(-0.8 * k, -w, 0))


def ant(a, s=0):  # antennae pitch (+ = forward), s = splay out to the sides
    return sym(Antenna=(a, s, 0), Tip=(a * 1.2, s * 0.5, 0))


# Wing bones hang down and back, the blade's plane facing out (measured from KingAnt_Wings: length axis, plane normal). wv() solves the
# armature-axes rotation that turns the wing so its plane FACES THE FRONT, pointing `elev` degrees above the horizontal (negative = hanging
# out and down) and `az` degrees back; that is how the mockups (06 / 27 / 36) show spread wings, wide and face-on, not edge-on blades.
_WL = Vector((-0.16, 0.27, -0.95)).normalized()
_WN = Vector((0.86, 0.51, 0))
_WN = (_WN - _WN.dot(_WL) * _WL).normalized()


def _frame(a, b):
    c = a.cross(b)
    return Matrix(((a.x, b.x, c.x), (a.y, b.y, c.y), (a.z, b.z, c.z)))


def wv(elev, az=10, tip=0, tilt=0.6):
    e, a = math.radians(elev), math.radians(az)
    lp = Vector((-math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    v = Vector((0, -1, tilt))
    d = _frame(lp, (v - v.dot(lp) * lp).normalized()) @ _frame(_WL, _WN).inverted()
    eu = tuple(math.degrees(x) for x in d.to_euler("XYZ"))
    return sym(Wing=eu, Fan=eu, Edge=(0, tip, 0), Lobe=(0, tip * 0.8, 0))


def at(y=0, z=0, x=0):
    return {"@Body": (x, y, z)}  # Body translation (y < 0 = forward)


IP = {"ip": "LINEAR"}
AIR = {"air": True}
clips = {}


def clip(name, keys, markers, **kw):
    clips[name] = A.action("KingAnt_" + name, keys, markers, **kw)


# ---- WingGale (CastAt 1.0, clip 1.8): wings open 70 -> 110, 250 ms freeze, snap down at the strike, overshoot, antennae whip ----
open_pose = mix(torso(-26, -16), wings(110, -10, 10), arms(-10, 75), legs(14), ant(-30))
clip("WingGale", [
    (1, {}),
    (6, mix(torso(-10, -5), wings(18), arms(-5, 15), legs(12), ant(-10))),
    (14, mix(torso(-22, -12), wings(70, -5, 6), arms(-15, 50), legs(15), ant(-25))),
    (22, open_pose),
    (25, mix(open_pose, wings(103, -10, 14))),
    (28, open_pose),
    (30, mix(open_pose, torso(-28, -18), wings(112, -12, 12)), IP),
    (31, mix(torso(14, 8, 3), wings(-6, -40, -12), arms(-50, 22, -25), legs(20), ant(25), at(-0.5)), IP),
    (35, mix(torso(20, 12, 4), wings(-4, -48, -20), arms(-55, 18, -30), legs(24), ant(40), at(-0.7))),
    (41, mix(torso(8, 4), wings(34, -14, 10), arms(-25, 20), legs(12), ant(-12))),
    (47, mix(torso(3, 1), wings(12, -6), arms(-8, 10), legs(5), ant(8))),
    (55, {}),
], [(31, "impact")])

# ---- BroodSac (1.2 / 2.0): pull back, bow 30, throat swell tremble, head thrusts up and out, antennae whip ----
bow = mix(torso(30, 12), arms(-12, 6, -10), legs(12), wings(8), ant(18))
clip("BroodSac", [
    (1, {}),
    (6, mix(torso(-9, -4), arms(0, 10), legs(8), ant(-10))),
    (16, bow),
    (24, mix(bow, torso(32, 14))),
    (27, mix(bow, torso(29, 10), ant(24))),
    (30, mix(bow, torso(33, 15), ant(14))),
    (33, mix(bow, torso(30, 11), ant(22))),
    (36, mix(bow, torso(32, 13)), IP),
    (37, mix(torso(8, -28, 2), arms(-28, 24, -20), legs(18), wings(14), ant(-30), at(-0.9)), IP),
    (41, mix(torso(4, -38, 2), arms(-30, 26, -22), legs(20), wings(20), ant(-45), at(-1.0))),
    (48, mix(torso(7, -10), arms(-12, 14), legs(10), ant(10))),
    (61, {}),
], [(37, "impact")])

# ---- Chrysalis (1.5 / 2.3): crouch, arms crossed, wings sweep forward and wrap; rise, spread, claws thrust; stand tall ----
wrap = mix(torso(18, 18), sym(Arm=(-62, -22, 0), Forearm=(-85, 0, 0), Hand=(-15, 0, 0)), legs(44), wings(-12, -78, 6), ant(14))
tall = mix(torso(-4, -2), arms(-8, 72, -40), legs(6, 10), wv(-46, 8), ant(-8, 8))
clip("Chrysalis", [
    (1, {}),
    (8, mix(torso(8, 8), arms(-30, -8, -30), legs(22), wings(0, -30), ant(8))),
    (22, wrap),
    (27, mix(wrap, torso(20, 20), wings(-14, -82, 8))),
    (40, mix(torso(-26, -24), arms(-10, 80, -8), wings(86, -8, 8), legs(6), ant(-35))),
    (45, mix(torso(-27, -25), arms(-12, 82, -10), wings(92, -8, 8), legs(4), ant(-36)), IP),
    (46, mix(torso(12, 6, 4), arms(-70, 18, -50), wings(60, -14, 8), legs(14), ant(25), at(-0.5)), IP),
    (52, mix(torso(2, 0), arms(-40, 22, -35), wings(48, -6, 6), legs(8), ant(0))),
    (60, mix(tall, torso(-8, -5))),
    (70, tall),
], [(46, "impact")])

# ---- Updraft (1.0 / 1.8): deep wide crouch, hands low, wings swept back; snap up, a big wing beat (wings spread face-on, up and out,
# mockups 06 / 27), rise on the toes, wings down-stroke, settle ----
dip = mix(torso(28, 10), arms(-34, 22, -30), legs(60, 14), wings(14, 32), ant(-6, 6))
clip("Updraft", [
    (1, {}),
    (8, mix(torso(18, 8), arms(-22, 14, -22), legs(38, 8), wings(-6, -48), ant(8))),
    (20, dip),
    (28, mix(dip, torso(30, 12), legs(64, 14))),
    (30, mix(dip, torso(28, 10), wings(12, 38)), IP),
    (31, mix(torso(-14, -10), arms(-14, 44, -34), wv(58, 12), ant(-30, 10), sym(Thigh=(0, 6, 0), Foot=(-18, 0, 0)), at(0, 0.45)), {"air": True, "ip": "LINEAR"}),
    (35, mix(torso(-18, -12), arms(-12, 48, -36), wv(74, 12), ant(-34, 12), sym(Thigh=(0, 6, 0), Foot=(-20, 0, 0)), at(0, 0.55)), AIR),
    (42, mix(torso(-8, -6), arms(-12, 40, -30), wv(30, 8), legs(8, 6), ant(-10, 6))),
    (48, mix(torso(-4, -2), arms(-10, 26, -20), wv(-45, 8), legs(6, 4), ant(-4))),
    (55, {}),
], [(31, "impact")])

# ---- Devour (1.0 / 1.8): tip back, head thrown back jaws open, arms wide bent with claws curled, antennae splayed (mockups 14 / 39), wings
# hanging half open; head snaps forward (jaws slam, 80 ms), shoulders hunch, chest swells ----
tipback = mix(torso(-30, -34), arms(-20, 54, -46), legs(12, 6), wv(-70, 8), ant(-34, 26))
clip("Devour", [
    (1, {}),
    (5, mix(torso(6, 4), arms(-6, 8), ant(8))),
    (13, mix(torso(-22, -22), arms(-18, 40, -30), legs(10, 4), wv(-78, 8), ant(-24, 16))),
    (21, tipback),
    (25, mix(tipback, torso(-32, -38), ant(-38, 30))),
    (28, tipback),
    (30, mix(tipback, torso(-34, -40)), IP),
    (31, mix(torso(20, 26), arms(-52, 12, -30), legs(22), wv(-80, 8), ant(30), at(-0.7)), IP),
    (35, mix(torso(24, 30), arms(-56, 10, -34), legs(24), wv(-82, 8), ant(44), at(-0.85))),
    (42, mix(torso(-6, -4), arms(-14, 16), legs(8), ant(-6))),
    (55, {}),
], [(31, "impact")])

# ---- HiveFrenzy (1.0 / 1.8, a Dive): deep wide sprinter crouch claws on the floor wings snapped up and wide (mockup 36), coil, launch
# near horizontal claws forward, brake slide low with claws forward, rise ----
def low(pose, m=1.1):  # a body lying low: floor clearance instead of the foot rule
    return A.floored(pose, m)


crouch = mix(torso(38, 14), arms(-64, 26, -16), legs(74, 18), wv(55, 8), ant(-12, 10))
dive = mix(torso(-4, -30, 80), arms(-150, -20, -12), wv(40, 40), legs(6), ant(-40, 6))
clip("HiveFrenzy", [
    (1, {}),
    (12, mix(crouch, torso(34, 12), legs(64, 16), wv(45, 8))),
    (22, crouch),
    (27, mix(crouch, torso(44, -8), legs(80, 20), at(0.5))),
    (30, mix(crouch, torso(46, -12), legs(84, 20), at(0.6)), IP),
    (31, low(mix(dive, torso(-4, -26, 70), at(-0.6)), 1.6), {"air": True, "ip": "LINEAR"}),
    (36, low(mix(dive, at(-1.6)), 1.3), AIR),
    (40, mix(torso(34, -10), arms(-72, 24, -22), legs(62, 16), wv(48, 10), ant(-10, 10))),
    (46, mix(torso(6, 2, 6), arms(-18, 24, -10), legs(18), wings(22, 4), ant(10))),
    (55, {}),
], [(31, "impact")])

# ---- Phase2 (roar, 1.6 s): crouch, burst up, wings thrash, settle ----
roar = mix(torso(-30, -32), arms(-8, 72), wings(100, -10, 8), legs(10), ant(-40))
clip("Phase2", [
    (1, {}),
    (8, mix(torso(16, 10), arms(-26, 12, -20), legs(36), wings(10, -20), ant(10))),
    (14, mix(torso(16, 10), arms(-26, 12, -20), legs(38), wings(8, -22)), IP),
    (17, roar),
    (22, mix(roar, wings(84, -10, 4))),
    (27, mix(roar, wings(106, -10, 10))),
    (32, mix(roar, wings(88, -10, 4))),
    (37, mix(roar, wings(104, -10, 10), torso(-28, -30))),
    (43, mix(torso(-8, -8), arms(-14, 34), wings(40, -4, 4), legs(6), ant(-10))),
    (49, {}),
], [(17, "roar")])

# ---- Phase3 (bigger roar + stomp, 2.0 s): coil, leap, the stomp lands on ONE KNEE (mockup 09), head up, arms low and wide with claws spread,
# wings half open; holds the roar kneeling, rises ----
KNEE_LEGS = mix({"Thigh_R": (-72, 0, 0), "Shin_R": (84, 0, 0), "Foot_R": (-12, 0, 0)}, {"Thigh_L": (10, 0, 0), "Shin_L": (110, 0, 0), "Foot_L": (-20, 0, 0)})
kneel = mix(torso(-14, -30), arms(-30, 50, -42), KNEE_LEGS, wv(-38, 8), ant(-40, 22))
clip("Phase3", [
    (1, {}),
    (9, mix(torso(20, 12), arms(-34, 14, -24), legs(46), wings(8, -26), ant(14))),
    (17, mix(torso(20, 12), arms(-34, 14, -24), legs(50), wings(6, -28)), IP),
    (19, mix(torso(-10, -6), arms(-12, 70), legs(8), wv(60, 12), sym(Thigh=(-12, 0, 0)), at(0, 0.3)), {"air": True, "ip": "LINEAR"}),
    (21, mix(kneel, torso(10, 0)), IP),
    (26, kneel),
    (32, mix(kneel, torso(-18, -34), arms(-26, 56, -40), wv(-30, 8), ant(-46, 26))),
    (38, kneel),
    (44, mix(kneel, torso(-18, -34), arms(-26, 56, -40), wv(-30, 8), ant(-46, 26))),
    (52, lerp_pose(kneel, {}, 0.55)),
    (61, {}),
], [(21, "stomp"), (26, "roar")])

# ---- Death (1.6 s + hold, mockup 07): flung back head back, stagger with the wings drooping, knees buckle, kneels head down, falls forward
# and lies prone face down with the wings flat out sideways; holds the last frame ----
prone = low(mix(torso(0, -22, 82), arms(-150, -42, -10), wv(6, 0), legs(4, 8), ant(22, 10)), 0.5)
clip("Death", [
    (1, {}),
    (5, mix(torso(-24, -26), arms(-12, 54, -30), wv(46, 10), legs(10), ant(-30, 18), at(0.5)), IP),
    (12, mix(torso(-10, -12), arms(-10, 30, -26), wv(-62, 10, 8), legs(16), ant(-14, 10), at(0.7))),
    (20, mix(torso(20, 22), arms(-26, 24, -20), legs(58), wv(-70, 10, 8), ant(18))),
    (28, mix(torso(28, 34), arms(-34, 26, -22), KNEE_LEGS, wv(-60, 10, 8), ant(24))),
    (36, mix(torso(48, 46, 30), arms(-70, 30, -16), legs(40, 6), wv(-30, 8), ant(28)), AIR),
    (44, prone, AIR),
    (61, prone, AIR),
], [(28, "collapse")], hold=True)

# ---- Entrance (1.5 s): lands crouched, rises, roars, settles ----
land = mix(torso(30, 14), arms(-46, 14, -30), legs(70), wings(48, 8, 8), ant(-8))
clip("Entrance", [
    (1, land),
    (8, mix(land, torso(26, 12), legs(60))),
    (18, mix(torso(8, 4), arms(-24, 24, -14), legs(26), wings(40, -4), ant(0))),
    (24, mix(torso(-30, -32), arms(-8, 74), wings(104, -8, 10), legs(8), ant(-40))),
    (30, mix(torso(-30, -32), arms(-8, 76), wings(88, -8, 6), legs(8), ant(-40))),
    (36, mix(torso(-31, -33), arms(-8, 78), wings(106, -8, 12), legs(8), ant(-42))),
    (46, {}),
], [(1, "land"), (24, "roar")])

# ---- Stagger (chrysalis broken / stunned): flung back, flail, recover ----
clip("Stagger", [
    (1, {}),
    (4, mix(torso(-22, -26), arms(-6, 48), wings(60, 4, 10), legs(8), ant(-34), at(0.8), {"Body": (-4, 0, 6)})),
    (11, mix(torso(-14, -16), arms(-4, 36), wings(48, 2, 6), legs(14), ant(-20), at(0.9), {"Body": (-2, 0, -5)})),
    (20, mix(torso(-8, -10), arms(-4, 22), wings(30), legs(10), ant(-10), at(0.5))),
    (30, mix(torso(2, 0), arms(-6, 8), legs(4), at(0.1))),
    (37, {}),
], [(4, "hit")])

# ---- ChrysalisHold (loop 1.0 s): the stand-tall breathing pose while the cocoon stands; started by code, ended with BossClips.Stop ----
clip("ChrysalisHold", [
    (1, tall),
    (16, mix(tall, torso(-8, -6), wv(-36, 8), arms(-8, 78, -38), ant(-14, 10))),
    (31, tall),
], [(16, "breath")], loop=True)

# park the rig on the walk again
for n in ("W1B1_KingAnt_Walk",):
    rig.animation_data.action = bpy.data.actions[n]
A.clear_pose()
print("authored", {k: (int(v.frame_range[0]), int(v.frame_range[1])) for k, v in clips.items()})
