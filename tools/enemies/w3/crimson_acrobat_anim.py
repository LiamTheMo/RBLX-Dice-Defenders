"""W3B2 Crimson Acrobat: walk and clips (reference strips: Assets/Models/Enemies/_v2/W3B2_CrimsonAcrobat/vfx_concepts). exec() after poser.py.
animate(rig) writes CrimsonAcrobat_Walk and CrimsonAcrobat_<Clip>; ability impacts sit on BossAbilityLib's CastAt."""

FPS = 30
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "UpperArm", "Forearm"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"HairA": ("Head", 0.08, 0.7), "HairB": ("Head", 0.16, 0.8), "HairC": ("Head", 0.24, 0.9), "Lock_L": ("Head", 0.12, 0.9), "Lock_R": ("Head", 0.12, 0.9),
         "SkirtB": ("Hips", 0.12, 1.0), "SkirtF": ("Hips", 0.12, 1.0), "Skirt_L": ("Hips", 0.12, 1.0), "Skirt_R": ("Hips", 0.12, 1.0)}
WALK_FRAMES, DUTY = 48, 0.6
REACH = 3 * 10.08 / 15 * DUTY * WALK_FRAMES / FPS / 2  # planted feet travel at the boss's 3 studs a second (15 studs tall in game)
sin, cos, tau = math.sin, math.cos, math.tau
_W = (1.92, 0.0, 4.92)


def at(x, y, z):
    """Offset that puts the left wrist (or both, mirrored) at an absolute spot."""
    return (x - _W[0], y - _W[1], z - _W[2])


def at_r(x, y, z):
    """The same for the right wrist."""
    return (x + _W[0], y - _W[1], z - _W[2])


def toe(a):
    """How far the ankle rises when the foot stands on its toes, pointed down `a` degrees."""
    a = math.radians(max(0, a))
    return 0.95 * sin(a) + 0.5 * cos(a) - 0.5


def flare(d, hair=0.0):
    """The skirt opens on all sides by d degrees, the hair lifts by `hair`."""
    return {"SkirtF": (-d, 0, 0), "SkirtB": (d, 0, 0), "Skirt_L": (0, -d, 0), "Skirt_R": (0, d, 0), "HairA": (hair * 0.6, 0, 0), "HairB": (hair * 0.3, 0, 0), "HairC": (hair * 0.2, 0, 0)}


def dress(pose):
    """The skirt follows the legs under it."""
    f = max(0, *(-pose.get(f"foot_{s}", (0, 0, 0))[1] for s in "LR"))
    b = max(0, *(pose.get(f"foot_{s}", (0, 0, 0))[1] for s in "LR"))
    w = [max(0, pose.get(f"foot_{s}", (0, 0, 0))[0] * k) for s, k in (("L", 1), ("R", -1))]
    lift = [max(0, pose.get(f"foot_{s}", (0, 0, 0))[2] - 0.45) for s in "LR"]
    # bent knees push the front of the skirt out, and a leaning pelvis must not press it back into them
    drop = min(pose.get(f"foot_{s}", (0, 0, 0))[2] for s in "LR") - pose.get("hips", (0, 0, 0))[2]
    knee = max(0, math.degrees(math.acos(1 - min(1, max(0, drop) / 4.4))) - 2) * 1.12 + max(0, pose.get("Hips", (0, 0, 0))[0]) if 0.35 < drop < 3 else 0  # below that she is lying in it
    return add(pose, {"SkirtF": (-9 * f - 10 * max(lift) - knee, 0, 0), "SkirtB": (8 * b, 0, 0), "Skirt_L": (0, -9 * w[0] - 4 * lift[0] - 0.75 * knee, 0), "Skirt_R": (0, 9 * w[1] + 4 * lift[1] + 0.75 * knee, 0)})


def walk(t):
    """A ballet stalk on the balls of her feet: the toes touch first, she rises over each step and the hips sway like a bell."""
    p = (t * FPS / WALK_FRAMES) % 1
    pose = {}
    for side, off in (("L", 0.0), ("R", 0.5)):
        s = 1 if side == "L" else -1
        q = (p - off) % 1
        if q < DUTY:
            u = q / DUTY
            y, a = lerp(-REACH, REACH, u), 34 - 14 * sin(math.pi * min(1, u * 1.3)) + 22 * smooth((u - 0.7) / 0.3)
            z = toe(a)
        else:
            u = (q - DUTY) / (1 - DUTY)
            y, a = lerp(REACH, -REACH, smooth(u)), 56 - 22 * smooth(u)
            z = toe(a) + 0.62 * sin(math.pi * u) ** 1.2
        pose[f"foot_{side}"] = (-0.17 * s, y, z)  # one foot in front of the other
        pose[f"Foot_{side}"] = (a, 0, 5 * s)
        k = cos(tau * (p - off) - 0.35)
        pose[f"hand_{side}"] = add({"h": (0.35 * s, 0.05, 0.28)}, {"h": (0.05 * s * k, 0.42 * k, 0.12 * abs(k))})["h"]
        pose[f"Hand_{side}"] = (-14 * cos(tau * (p - off) - 1.2), -16 * s, 0)
        pose[f"Fingers_{side}"] = (-10 * cos(tau * (p - off) - 1.7), 8 * s, 0)
    a = tau * p
    rise = cos(2 * a - 2.6)
    pose["hips"] = (-0.13 * sin(a + 0.5), 0.02, 0.17 + 0.1 * rise)
    pose["Hips"] = (-2, 4 * sin(a + 0.5), 7 * cos(a))
    pose["Spine"] = (-3, -3 * sin(a + 0.5), -5 * cos(a))
    pose["Chest"] = (-4 + 1.2 * rise, -2.5 * sin(a + 0.4), -8 * cos(a))
    pose["Head"] = (8, 1.8 * sin(a - 0.2), 6 * cos(a))
    pose["Hat"] = (1.5 * sin(2 * a), 0, 0)
    return add(dress(pose), {"HairA": (3 + 2 * rise, 0, 0), "HairC": (4 * sin(2 * a), 5 * sin(a - 0.6), 0)})


REST = {}


def wobble(keys_fn, t0, t1, amp):
    """Trembling between t0 and t1, growing over the span."""
    def f(t):
        p = dict(keys_fn(t))
        if t0 < t < t1:
            k = amp * smooth((t - t0) / (t1 - t0) * 1.6)
            p = add(p, {"Chest": (k * sin(t * 61), k * sin(t * 47), 0), "Head": (k * sin(t * 53 + 1), k * 1.4 * sin(t * 71), 0)})
        return p
    return f


def tiptoe(a=48, x=-0.14):
    """Both feet on point, close together; the hips rise with them."""
    return add(both(foot=(x, 0, toe(a)), Foot=(a, 0, 4)), {"hips": (0, 0, toe(a) - 0.06)})


def passe(a=52):
    """Standing on the right toes, the left foot at the right knee."""
    return {"foot_R": (0.33, 0.1, toe(a)), "Foot_R": (a, 0, 0), "foot_L": (-0.42, -0.25, 2.3), "Foot_L": (70, 0, 20), "pole_Foot_L": (2.0, 0.6, 0), "hips": (0, 0, toe(a) - 0.06)}


def spin(turns):
    return {"Root": (0, 0, 360 * turns)}


def clips():
    out = {}
    cross = add(tiptoe(), {"Chest": (-3, 0, 0), "Head": (10, 0, 0)}, both(hand=at(-0.25, -1.1, 7.35), Hand=(0, 30, 0)))
    wide = both(hand=at(3.45, -0.35, 7.9), Hand=(0, -40, 0), Fingers=(0, -12, 0))
    curtsey = add({"hips": (0, 0.25, -1.25), "Hips": (10, 0, 0), "Spine": (12, 0, 0), "Chest": (14, 0, 0), "Head": (22, 0, 0), "foot_R": (-0.35, 1.25, 0.45), "Foot_R": (46, 0, 0), "foot_L": (0.1, -0.35, 0)},
                  {"hand_L": at(3.0, 0.5, 6.6), "Hand_L": (0, -45, 0), "hand_R": at_r(-0.7, -1.25, 6.4), "Hand_R": (0, -40, 0)}, flare(10))
    # Crimson Pirouette: arms crossed on tiptoe, two and a half turns that speed up, then the ribbon arm cuts down. Impact 1.2 s
    turn = add(passe(), {"Chest": (-4, 0, 0)}, both(hand=at(0.5, -1.55, 7.2), Hand=(0, 30, 0)), flare(26, 30))
    turn2 = add(passe(), {"Chest": (-6, 0, 0), "Head": (6, 0, 0)}, wide, flare(52, 70))
    lash = add({"hips": (0.1, -0.35, -0.55), "Hips": (6, 0, 18), "Spine": (6, 0, 10), "Chest": (10, -6, 16), "Head": (-6, 6, -36), "foot_L": (0.2, 0.9, 0.3), "Foot_L": (38, 0, 0), "foot_R": (-0.3, -1.0, 0)},
               {"hand_R": at_r(-0.9, -2.75, 6.3), "Hand_R": (-60, 0, 0), "Fingers_R": (-20, 0, 0), "hand_L": at(2.9, 1.3, 8.4), "Hand_L": (30, -50, 0)}, flare(22, 24))
    out["CrimsonPirouette"] = (2.0, [(0, REST, "s"), (0.28, cross, "s"), (0.42, add(cross, spin(-0.08)), "s"), (0.72, add(turn, spin(0.6)), "in"), (1.08, add(turn2, spin(2.75)), "lin"),
                                     (1.2, add(lash, spin(3)), "out"), (1.32, add(lash, {"hips": (0, -0.1, -0.1)}, spin(3)), "out"), (1.52, add(lash, spin(3)), "s"), (2.0, spin(3), "s")],
                               [(1.08, "windup_end"), (1.2, "impact:SlamLight")], None)
    # Trapeze Vault: a deep dancer's crouch, then a tucked somersault while the model slides up the road. Impact 1.0 s
    crouch = add({"hips": (0, 0.35, -1.7), "Hips": (16, 0, 0), "Spine": (14, 0, 0), "Chest": (8, 0, 0), "Head": (-26, 0, 0)}, both(foot=(0.1, 0, 0), hand=at(2.3, 2.2, 6.2), Hand=(40, 0, 0)), flare(8))
    coil = add(crouch, {"hips": (0, 0.1, -0.3), "Hips": (4, 0, 0)})
    reach = add({"root": (0, 0, 2.6), "Spine": (-8, 0, 0), "Chest": (-10, 0, 0), "Head": (-12, 0, 0)}, both(foot=(-0.1, 0.5, -0.1), Foot=(62, 0, 0), hand=at(1.9, -1.4, 9.7), Hand=(-10, 0, 0)), flare(-6, 10))
    tuck = add({"root": (0, 0, 5.6), "Hips": (24, 0, 0), "Spine": (22, 0, 0), "Chest": (16, 0, 0), "Head": (16, 0, 0)}, both(foot=(0, -1.5, 2.6), Foot=(50, 0, 0), hand=at(0.8, -2.0, 4.6)), flare(20, 60))
    land = add({"hips": (0, 0.1, -1.5), "Spine": (10, 0, 0), "Chest": (8, 0, 0), "Head": (-10, 0, 0)}, both(foot=(0.45, 0, 0), Foot=(0, 0, 14)), wide, flare(24, 40))
    fl = lambda d: {"flip": (d, 0, 0)}
    out["TrapezeVault"] = (1.8, [(0, REST, "s"), (0.4, crouch, "s"), (0.78, add(crouch, {"hips": (0, 0, 0.05)}), "s"), (0.9, coil, "in"), (1.0, reach, "lin"), (1.14, add(tuck, fl(120)), "s"),
                                 (1.28, add(tuck, fl(290)), "lin"), (1.38, add(reach, {"root": (0, 0, -0.9)}, fl(360)), "out"), (1.46, add(land, fl(360)), "in"), (1.58, add(land, {"hips": (0, 0, 0.2)}, fl(360)), "s"),
                                 (1.8, fl(360), "s")], [(0.9, "windup_end"), (1.0, "impact:SlamLight"), (1.46, "land:SlamHeavy:0.7")], None)
    # Hat Trick: finger to the brim, a slow bow under the hat, wind up across the body, throw. Impact 1.2 s
    tip = add(tiptoe(20), {"hips": (0, 0, -0.1), "Chest": (4, 0, 0), "Head": (14, 0, 8), "Hat": (10, 0, 0), "hand_R": at_r(-1.35, -1.35, 8.5), "Hand_R": (-150, 0, 0), "hand_L": (0.5, 0.5, 0.5)})
    wind = add({"hips": (0.2, 0.35, -0.5), "Hips": (0, 0, -24), "Spine": (0, 0, -18), "Chest": (-6, 0, -30), "Head": (4, 0, 44), "Hat": (-14, 0, 0)},
               {"foot_L": (0.2, -0.9, 0.25), "Foot_L": (30, 0, 0), "foot_R": (-0.2, 0.7, 0), "hand_R": at_r(-1.2, 3.0, 7.6), "Hand_R": (0, 60, 0), "hand_L": at(1.3, -2.4, 7.2), "Hand_L": (-50, 0, 0)}, flare(8, 6))
    throw = add({"hips": (-0.1, -0.7, -0.5), "Hips": (6, 0, 26), "Spine": (6, 0, 20), "Chest": (8, 0, 34), "Head": (-8, 0, -52), "Hat": (-22, 0, 0)},
                {"foot_L": (0.2, -1.1, 0), "foot_R": (0.1, 1.2, 0.5), "Foot_R": (50, 0, 0), "hand_R": at_r(0.6, -2.9, 7.7), "Hand_R": (-40, 60, 0), "Fingers_R": (-25, 0, 0), "hand_L": at(2.6, 1.9, 6.6), "Hand_L": (40, 0, 0)}, flare(18, 26))
    out["HatTrick"] = (2.0, [(0, REST, "s"), (0.35, tip, "s"), (0.6, add(tip, {"Head": (6, 0, -6)}), "s"), (1.02, wind, "s"), (1.2, throw, "in"), (1.32, add(throw, {"Chest": (0, 0, 8), "hips": (0, -0.1, 0)}), "out"),
                              (1.58, throw, "s"), (2.0, REST, "s")], [(1.02, "windup_end"), (1.2, "impact:SlamLight")], None)
    # Grand Finale: a 3 s channel (breakable): she opens her arms, rises off the ground and turns faster and faster, then the great bow. Impact 3.0 s
    open_ = add(tiptoe(), {"Chest": (-8, 0, 0), "Head": (-6, 0, 0)}, wide, flare(8, 12))
    up_ = both(foot=(-0.14, 0.15, 0.4), Foot=(64, 0, 0), hand=at(3.1, -0.5, 9.2), Hand=(0, -20, 0))
    float_ = lambda z, d, h: add({"root": (0, 0, z), "Spine": (-6, 0, 0), "Chest": (-10, 0, 0), "Head": (-16, 0, 0)}, up_, flare(d, h))
    bow = add(curtsey, {"hips": (0, -0.1, -0.25), "Spine": (6, 0, 0), "hand_R": (-1.6, 1.6, 0.6), "hand_L": (0.2, 0.3, 0.6)}, flare(26, 30))
    out["GrandFinale"] = (3.8, [(0, REST, "s"), (0.4, open_, "s"), (0.7, add(open_, spin(0.05)), "s"), (1.5, add(float_(0.7, 24, 40), spin(1)), "in"), (2.2, add(float_(1.3, 40, 70), spin(3)), "lin"),
                                (2.75, add(float_(1.8, 52, 85), spin(5)), "lin"), (2.86, add(float_(2.1, 46, 80), spin(5)), "s"), (3.0, add(bow, spin(5)), "in"), (3.4, add(bow, spin(5)), "s"), (3.8, spin(5), "s")],
                         [(2.75, "windup_end"), (3.0, "impact:SlamHeavy")], None)
    # Life-cycle clips
    drop = add({"root": (0, 0, 7.5)}, both(foot=(-0.14, 0.1, 0), Foot=(66, 0, 0)), wide, flare(56, 120))
    out["Entrance"] = (2.0, [(0, add(drop, spin(-1.6)), "s"), (0.36, add(tiptoe(56), wide, flare(44, 70), spin(-0.25)), "in"), (0.5, add(land, spin(-0.02)), "out"), (0.72, add(tiptoe(), wide, flare(14, 16)), "s"),
                             (1.15, curtsey, "s"), (1.5, curtsey, "s"), (2.0, REST, "s")], [(0.36, "land:SlamLight"), (1.2, "roar")], None)
    snap_ = add(tiptoe(30), {"Hips": (0, 0, -14), "Chest": (-10, 6, -18), "Head": (-10, 14, 26), "hand_R": at_r(-3.2, -0.9, 8.7), "Hand_R": (0, 40, 0), "hand_L": at(0.7, -1.2, 5.9), "Hand_L": (0, 50, 0)}, flare(20, 30))
    out["Phase2"] = (1.2, [(0, REST, "s"), (0.3, crouch, "s"), (0.5, add(snap_, spin(1)), "out"), (0.85, add(snap_, spin(1)), "s"), (1.2, spin(1), "s")], [(0.5, "impact:SlamLight")], None)
    scream = add({"root": (0, 0, 1.1), "Spine": (-10, 0, 0), "Chest": (-16, 0, 0), "Head": (-26, 0, 0), "Hat": (-12, 0, 0)}, both(foot=(-0.1, 0.35, 0.1), Foot=(60, 0, 0), hand=at(3.3, 0.7, 7.0), Hand=(0, -60, 0), Fingers=(0, -20, 0)), flare(40, 95))
    out["Phase3"] = (1.5, [(0, REST, "s"), (0.4, add(crouch, {"Head": (30, 0, 0)}), "s"), (0.62, add(crouch, {"Head": (34, 0, 0)}), "s"), (0.76, scream, "out"), (1.15, scream, "s"), (1.5, REST, "s")], [(0.76, "roar")], (0.7, 1.2, 1.6))
    hit = add({"hips": (0.2, 0.8, -0.2), "Hips": (-12, 6, -12), "Spine": (-10, 0, 0), "Chest": (-14, 8, -14), "Head": (-20, 14, 12), "Hat": (-16, 0, 0)},
              {"foot_R": (-0.2, 1.3, 0), "foot_L": (0.2, -0.2, 0.35), "Foot_L": (-24, 0, 0), "hand_L": at(2.7, -1.7, 7.6), "Hand_L": (-50, 0, 0), "hand_R": at_r(-2.8, -1.4, 6.8), "Hand_R": (-40, 0, 0)}, flare(12, 10))
    sag = add({"hips": (0, 0.4, -0.9), "Spine": (8, 0, 0), "Chest": (12, -6, 4), "Head": (18, -10, 0)}, both(foot=(0.2, 0.2, 0), hand=(0.3, -0.5, -0.4)), {"hand_R": at_r(-0.4, -1.3, 8.0), "Hand_R": (-120, 0, 0)})
    out["Stagger"] = (1.0, [(0, REST, "s"), (0.14, hit, "out"), (0.34, hit, "s"), (0.62, sag, "s"), (1.0, REST, "s")], [], None)
    swoon = add({"hips": (0.1, 0.3, -0.7), "Hips": (-6, 8, 0), "Chest": (-14, 10, 0), "Head": (-22, 16, 0), "hand_R": at_r(-0.75, -0.95, 8.9), "Hand_R": (-150, 0, 0), "hand_L": at(2.9, 0.5, 6.0)}, both(foot=(0.1, 0.1, 0)), flare(12, 10))
    pool = add({"hips": (0.1, 0.5, -3.7), "Hips": (18, 4, 0), "Spine": (30, 0, 0), "Chest": (30, 8, 0), "Head": (34, 10, 12), "Hat": (16, 0, 0)},
               both(foot=(0.6, 1.5, 0.3), Foot=(62, 0, 0), hand=at(2.3, -1.9, 0.9), Hand=(-60, 0, 0)), {"SkirtF": (-66, 0, 0), "SkirtB": (58, 0, 0), "Skirt_L": (0, -62, 0), "Skirt_R": (0, 62, 0), "HairA": (-34, 0, 0), "HairB": (-10, 0, 0)})
    out["Death"] = (1.5, [(0, REST, "s"), (0.16, hit, "out"), (0.36, hit, "s"), (0.7, add(swoon, spin(0.5)), "s"), (1.1, add(pool, spin(1)), "in"), (1.2, add(pool, {"hips": (0, 0, 0.12)}, spin(1)), "out"), (1.5, add(pool, spin(1)), "s")],
                    [(1.1, "fall:SlamHeavy:0.8")], None)
    return out


def animate(rig):
    po = Poser(rig, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
    po.write("CrimsonAcrobat_Walk", po.sample(walk, WALK_FRAMES, FPS, True), loop=1)
    for name, (dur, keys, marks, shake) in clips().items():
        fn = (lambda k: lambda t: dress(po.at(k, t)))(keys)
        if shake:
            fn = wobble(fn, *shake)
        po.write("CrimsonAcrobat_" + name, po.sample(fn, round(dur * FPS), FPS, False), marks)
    return po
