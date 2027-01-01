"""Mage Orc (W1B2) cast / pose actions. Run in Blender with W1B2_MageOrc.blend open:
    exec(open(r"<repo>/tools/enemies/w1/author_clips_mageorc.py").read())
Needs clip_author.py (same folder). Creates `MageOrc_<Ability>` for BossKits.HexWarlord (GravityHymn, RaiderCall, HellfireMeteor,
WarChant, HexBarrier) plus MageOrc_Phase2 / Phase3 / Death / Entrance / Stagger / ChantHold / BarrierHold. 30 fps, frame 1 = first
pose, `impact` marker = the strike frame (BossAbilityLib CastAt = impact seconds, ClipSeconds = clip length). Events stay PLAIN: the
MageOrcFx hooks already play every shake / hit stop / flash of these abilities. Pose notes: BOSS_ABILITY_VFX_PROMPTS.md (f) lines."""
import os

HERE = os.path.dirname(os.path.abspath(globals().get("__file__", r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\tools\enemies\w1\x.py")))
exec(open(os.path.join(HERE, "clip_author.py")).read())

rig = bpy.data.objects["MageOrcRig"]
A = Author(rig)


def armR(rx=0, ry=0, fx=0, rz=0, fu=0):
    """rx < 0 forward / up, ry > 0 out to the side (about the front axis), fx < 0 bends the elbow forward, rz > 0 yaws a forward
    arm inward (applied AFTER rx: that is what brings two forward fists together), fu > 0 bends the elbow of a sideways arm UP (fist
    beside the head, the conducting / flexing arms of mockups 10 / 50)."""
    return {"Arm_R": (rx, ry, rz), "Forearm_R": (fx, fu, 0)}


def armL(rx=0, ry=0, fx=0, rz=0, fu=0):
    return {"Arm_L": (rx, -ry, -rz), "Forearm_L": (fx, -fu, 0)}


def arms(rx=0, ry=0, fx=0, rz=0, fu=0):
    return mix(armR(rx, ry, fx, rz, fu), armL(rx, ry, fx, rz, fu))


def torso(c=0, h=0, b=0, tw=0):  # chest / head pitch (+ = forward / bow), body pitch, chest twist
    return {"Chest": (c, 0, tw), "Head": (h, 0, 0), "Body": (b, 0, 0)}


def legs(k):
    return sym(Thigh=(-0.8 * k, 0, 0), Shin=(1.6 * k, 0, 0), Foot=(-0.8 * k, 0, 0))


def cape(a):  # + trails behind (lunge forward), - swings forward (sudden stop / lean back); cloth lags with its own spread
    return {"Cape1": (a, 0, 0), "Cape2": (a * 0.9, 0, 0), "Cape3": (a * 0.8, 0, 0), "Tabard": (a * 0.6, 0, 0), "Hem": (a * 0.5, 0, 0)}


def at(y=0, z=0, x=0):
    return {"@Body": (x, y, z)}


IP = {"ip": "LINEAR"}
AIR = {"air": True}
clips = {}


def clip(name, keys, markers, **kw):
    clips[name] = A.action("MageOrc_" + name, keys, markers, **kw)


# ---- GravityHymn (CastAt 1.2, clip 2.0): head bows, arms spread palms up, lean in and tremble, FISTS CLAP at the strike ----
spread = mix(torso(8, 22), arms(-10, 68, -22), legs(10), cape(10))
clip("GravityHymn", [
    (1, {}),
    (6, mix(torso(-6, -4), arms(-14, 20, -10), cape(-8))),
    (16, spread),
    (24, mix(spread, torso(16, 20), arms(-10, 72, -24), cape(-14))),
    (27, mix(spread, torso(15, 21), arms(-8, 75, -26), cape(-10))),
    (30, mix(spread, torso(17, 19), arms(-12, 70, -22), cape(-16))),
    (33, mix(spread, torso(16, 20), arms(-9, 74, -25), cape(-12))),
    (36, mix(spread, torso(18, 22), arms(-12, 76, -24), cape(-16)), IP),
    (37, mix(torso(22, 26), arms(-66, 0, -66, 47), legs(18), cape(26), at(-0.4)), IP),
    (41, mix(torso(24, 28), arms(-72, 0, -60, 38), legs(20), cape(34), at(-0.5))),
    (50, mix(torso(10, 14), arms(-24, 12, -30), legs(10), cape(-10))),
    (61, {}),
], [(37, "impact")])

# ---- RaiderCall (1.0 / 1.8): right fist rises overhead, lean back, fist slams down, squash, rebound, fist lifted ----
clip("RaiderCall", [
    (1, {}),
    (6, mix(torso(8, 6), armR(-24, 8, -20), armL(-6, 30, -10), legs(10))),
    (16, mix(torso(-16, -14), armR(-150, 10, -15), armL(-10, 42, -10), legs(6), cape(-14))),
    (24, mix(torso(-17, -15), armR(-160, 8, -12), armL(-10, 44, -10), legs(6), cape(-16))),
    (28, mix(torso(-16, -14), armR(-158, 10, -12), armL(-10, 40, -10), legs(6), cape(-14))),
    (30, mix(torso(-18, -16), armR(-170, 8, -10), armL(-10, 44, -10), legs(6)), IP),
    (31, mix(torso(26, 18), armR(-34, 10, -22), armL(-30, 38, -20), legs(30), cape(28), at(-0.3)), IP),
    (35, mix(torso(30, 22), armR(-28, 8, -20), armL(-26, 34, -18), legs(34), cape(30))),
    (41, mix(torso(20, 14), armR(-44, 12, -28), armL(-16, 30, -14), legs(22), cape(12))),
    (48, mix(torso(8, 4), armR(-78, 14, -40), armL(-8, 24, -10), legs(10))),
    (55, {}),
], [(31, "impact")])

# ---- HellfireMeteor (1.5 / 2.3): crouch, both fists to the sky, head back, hold, thrust forward, pant ----
sky = mix(torso(-24, -32), arms(-168, 16, -8), legs(4), cape(-16))
clip("HellfireMeteor", [
    (1, {}),
    (8, mix(torso(14, 8), arms(-22, 12, -24), legs(26), cape(8))),
    (22, mix(torso(20, -8), arms(-26, 14, -30), legs(38), cape(12))),
    (32, mix(torso(-10, -18), arms(-120, 16, -16), legs(14), cape(-8))),
    (40, sky),
    (43, mix(sky, torso(-26, -34), arms(-172, 18, -6))),
    (45, mix(sky, torso(-24, -32)), IP),
    (46, mix(torso(24, 16), arms(-90, 8, -12), legs(20), cape(30), at(-0.7)), IP),
    (50, mix(torso(26, 22), arms(-82, 6, -14), legs(22), cape(36), at(-0.8))),
    (56, mix(torso(14, 26), arms(-24, 12, -22), legs(14), cape(8))),
    (62, mix(torso(18, 28), arms(-22, 12, -24), legs(16), cape(4))),
    (70, {}),
], [(46, "impact")])

# ---- WarChant (1.5 / 2.3, mockups 52 / 10 / 50): crouch with fists on thighs, rise arms out and up, LEFT fist cocked up then slammed down
# in front of the chest (the right arm flexes up and out), conductor pose with the fists up beside the head ----
conductor = mix(torso(-4, -4), arms(-10, 78, 0, 0, 72), legs(8), cape(4))
clip("WarChant", [
    (1, {}),
    (8, mix(torso(18, -10), arms(-18, 14, -34), legs(34), cape(10))),
    (22, mix(torso(22, -26), arms(-16, 16, -38), legs(44), cape(14))),
    (30, mix(torso(8, -14), arms(-40, 40, -20), legs(24), cape(2))),
    (42, mix(torso(-14, -18), arms(-10, 80, 0, 0, 50), legs(8), cape(-14))),
    (45, mix(torso(-15, -19), armR(-10, 82, 0, 0, 56), armL(-30, 66, 0, 0, 100), legs(8), cape(-16)), IP),
    (46, mix(torso(24, 14, 0, -8), armL(-66, 6, -44), armR(-10, 80, 0, 0, 70), legs(26), cape(30), at(-0.4)), IP),
    (50, mix(torso(26, 16, 0, -8), armL(-60, 6, -48), armR(-10, 82, 0, 0, 74), legs(30), cape(32))),
    (56, conductor),
    (63, mix(conductor, armR(-12, 70, 0, 0, 84), armL(-12, 84, 0, 0, 60), torso(-5, -5))),
    (70, mix(conductor, torso(-3, -3))),
], [(46, "impact")])

# ---- HexBarrier (1.0 / 1.8): arms cross, head down, cloak wraps, hold, arms thrown wide ----
guard = mix(torso(12, 24), arms(-58, 0, -84, 56), legs(12), cape(-22))
clip("HexBarrier", [
    (1, {}),
    (10, guard),
    (20, mix(guard, torso(13, 26), cape(-26))),
    (25, mix(guard, torso(12, 24), cape(-20))),
    (29, mix(guard, torso(14, 27), cape(-26)), IP),
    (31, mix(torso(-12, -14), arms(-10, 90, -4), legs(8), cape(24)), IP),
    (36, mix(torso(-16, -18), arms(-10, 98, -2), legs(6), cape(30))),
    (44, mix(torso(-6, -6), arms(-14, 66, -14), legs(6), cape(4))),
    (55, {}),
], [(31, "impact")])

# ---- Phase2 (roar, 1.6 s): lean in, burst back with arms thrown up, shake, settle ----
roar = mix(torso(-26, -34), arms(-30, 80, -14), legs(8), cape(-18))
clip("Phase2", [
    (1, {}),
    (9, mix(torso(18, 14), arms(-24, 12, -28), legs(30), cape(10))),
    (15, mix(torso(18, 14), arms(-24, 12, -28), legs(32)), IP),
    (18, roar),
    (23, mix(roar, torso(-24, -32), arms(-34, 86, -10))),
    (28, mix(roar, torso(-27, -35), arms(-28, 76, -16))),
    (34, mix(roar, torso(-24, -32), arms(-34, 86, -10))),
    (42, mix(torso(-6, -6), arms(-16, 30, -18), legs(6), cape(-4))),
    (49, {}),
], [(18, "roar")])

# ---- Phase3 (bigger: stomp, fists to the sky, roar, 2.0 s) ----
clip("Phase3", [
    (1, {}),
    (9, mix(torso(20, 10), arms(-28, 14, -28), legs(38), cape(12))),
    (17, mix(torso(20, 10), arms(-28, 14, -28), legs(42)), IP),
    (19, mix(torso(-10, -8), arms(-40, 40, -14), legs(4), cape(-6), at(0, 0.35)), {"air": True, "ip": "LINEAR"}),
    (21, mix(torso(22, 14), arms(-50, 30, -30), legs(32), cape(24)), IP),
    (27, mix(torso(-22, -36), arms(-166, 20, -8), legs(6), cape(-18))),
    (33, mix(torso(-24, -38), arms(-170, 22, -6), legs(6), cape(-20))),
    (39, mix(torso(-22, -36), arms(-164, 18, -10), legs(6), cape(-16))),
    (45, mix(torso(-22, -36), arms(-168, 20, -8), legs(6), cape(-18))),
    (53, mix(torso(-6, -10), arms(-40, 26, -24), legs(10), cape(-4))),
    (61, {}),
], [(21, "stomp"), (27, "roar")])

# ---- Death (1.6 s + hold): jolt back, staggers, drops to the knees, folds forward and holds the slump ----
slump = mix(torso(26, 30, 4), arms(-14, 10, -16), legs(74), cape(24))
clip("Death", [
    (1, {}),
    (5, mix(torso(-20, -24), arms(-16, 54, -14), legs(8), cape(-20), at(0.5)), IP),
    (13, mix(torso(-12, -16), arms(-14, 46, -14), legs(18), cape(-12), at(0.6))),
    (21, mix(torso(18, 24), arms(-34, 24, -28), legs(52), cape(14))),
    (29, mix(torso(20, 26, 2), arms(-26, 14, -20), legs(62), cape(20))),
    (37, slump),
    (41, mix(slump, torso(30, 34, 4))),
    (49, mix(slump, torso(30, 34, 4))),
], [(29, "collapse")])

# ---- Entrance (1.5 s): lands crouched, rises, roars (mockup 26), settles ----
land = mix(torso(28, 12), arms(-40, 16, -34), legs(62), cape(26))
clip("Entrance", [
    (1, land),
    (8, mix(land, torso(24, 10), legs(52))),
    (18, mix(torso(6, 2), arms(-24, 30, -18), legs(22), cape(0))),
    (24, mix(torso(-26, -34), arms(-30, 82, -12), legs(8), cape(-20))),
    (30, mix(torso(-24, -32), arms(-34, 86, -10), legs(8), cape(-14))),
    (36, mix(torso(-27, -35), arms(-28, 78, -14), legs(8), cape(-20))),
    (46, {}),
], [(1, "land"), (24, "roar")])

# ---- Stagger (totem / barrier broken): reels back, one hand to the head, recovers ----
clip("Stagger", [
    (1, {}),
    (4, mix(torso(-20, -20), armR(-24, 50, -10), armL(-30, 44, -10), legs(8), cape(-22), at(0.7), {"Body": (-4, 0, 6)})),
    (11, mix(torso(-10, -10), armR(-120, 20, -120), armL(-12, 40, -12), legs(14), cape(-10), at(0.8), {"Body": (-2, 0, -5)})),
    (20, mix(torso(-4, 4), armR(-110, 20, -110), armL(-8, 26, -10), legs(10), cape(0), at(0.4))),
    (29, mix(torso(2, 2), armR(-40, 16, -30), legs(4), at(0.1))),
    (37, {}),
], [(4, "hit")])

# ---- ChantHold (loop 1.0 s): conductor sway while the totem stands; started by code, ended with BossClips.Stop ----
clip("ChantHold", [
    (1, conductor),
    (16, mix(conductor, armR(-12, 70, 0, 0, 84), armL(-12, 84, 0, 0, 60), torso(-5, -5), cape(8))),
    (31, conductor),
], [(16, "sway")], loop=True)

# ---- BarrierHold (loop 1.0 s): arms hover wide, slow breathing while the barrier channel lasts ----
hover = mix(torso(-6, -6), arms(-14, 66, -14), legs(6), cape(4))
clip("BarrierHold", [
    (1, hover),
    (16, mix(hover, arms(-14, 74, -12), torso(-8, -8), cape(10))),
    (31, hover),
], [(16, "breath")], loop=True)

rig.animation_data.action = bpy.data.actions["W1B2_MageOrc_Walk"]
A.clear_pose()
print("authored", {k: (int(v.frame_range[0]), int(v.frame_range[1])) for k, v in clips.items()})
