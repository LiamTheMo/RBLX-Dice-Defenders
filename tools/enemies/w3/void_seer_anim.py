"""W3B3 Void Seer: walk and clips (reference strips: Assets/Models/Enemies/_v2/W3B3_VoidSeer/vfx_concepts). exec() after poser.py.
animate(rig) writes VoidSeer_Walk and VoidSeer_<Clip>; ability impacts sit on BossAbilityLib's CastAt."""

FPS = 30
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "UpperArm", "Forearm"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"HairB": ("Head", 0.08, 0.6), "CapeA": ("Chest", 0.12, 0.9), "CapeB": ("Chest", 0.22, 1.1), "Sash": ("Hips", 0.12, 1.0), "SashB": ("Hips", 0.22, 1.1)}
WALK_FRAMES, DUTY = 42, 0.6
REACH = 3 * 10.38 / 15 * DUTY * WALK_FRAMES / FPS / 2  # planted feet travel at the boss's 3 studs a second (15 studs tall in game)
sin, cos, tau = math.sin, math.cos, math.tau
_W = (1.9, -0.08, 5.1)


def at(x, y, z):
    """Offset that puts the left wrist (or both, mirrored) at an absolute spot."""
    return (x - _W[0], y - _W[1], z - _W[2])


def at_r(x, y, z):
    """The same for the right wrist."""
    return (x + _W[0], y - _W[1], z - _W[2])


def heel(a):
    """How far the ankle rises when the boot rolls onto its toe by `a` degrees."""
    a = math.radians(max(0, a))
    return 1.1 * sin(a) + 0.95 * cos(a) - 0.95


def fly(d, side=0.0):
    """The cape and the sash stream back by d degrees; `side` lifts the cape out to his right."""
    return {"CapeA": (d * 0.7, side, 0), "CapeB": (d * 0.6, side * 0.5, 0), "Sash": (d * 0.3, 0, 0), "SashB": (d * 0.3, 0, 0)}


def dress(pose):
    """The sash rides on the left thigh, and the cape swings out over a raised right arm."""
    f = max(0, *(-pose.get(f"foot_{s}", (0, 0, 0))[1] for s in "LR"))
    drop = min(pose.get(f"foot_{s}", (0, 0, 0))[2] for s in "LR") - pose.get("hips", (0, 0, 0))[2]
    lift = max(0, pose.get("foot_L", (0, 0, 0))[2] - pose.get("hips", (0, 0, 0))[2])
    bend = max(0, math.degrees(math.acos(1 - min(1, max(0, drop) / 4.2))) - 6) * 0.95 if drop > 0.25 else 0
    h = pose.get("hand_R", (0, 0, 0))
    raised = min(1, max(0, h[2]) / 3)
    ahead = max(0, -h[1]) * raised
    return add(pose, {"Sash": (-9 * f - max(bend, 12 * lift), 0, 0), "SashB": (5 * f + 0.4 * bend, 0, 0), "CapeA": (-7 * ahead, 24 * raised, 0), "CapeB": (0, -10 * raised, 0)})


FIST = both(Fingers=(0, 34, 0))


def walk(t):
    """A heavy, sure stride: heel first, wide arms with closed fists, the shoulders turning against the hips."""
    p = (t * FPS / WALK_FRAMES) % 1
    pose = {}
    for side, off in (("L", 0.0), ("R", 0.5)):
        s = 1 if side == "L" else -1
        q = (p - off) % 1
        if q < DUTY:
            u = q / DUTY
            y, a = lerp(-REACH, REACH, u), -16 * (1 - smooth(u / 0.16)) + 34 * smooth((u - 0.62) / 0.38)
            z = heel(a) if a > 0 else 0.55 * sin(math.radians(-a))
        else:
            u = (q - DUTY) / (1 - DUTY)
            y, a = lerp(REACH, -REACH, smooth(u)), lerp(34, -16, smooth(u))
            z = lerp(heel(34), 0.15, smooth(u)) + 0.62 * sin(math.pi * u)
        pose[f"foot_{side}"] = (-0.38 * s, y, z)
        pose[f"Foot_{side}"] = (a, 0, 0)
        k = cos(tau * (p - off) - 0.3)  # the arm goes with the opposite leg
        pose[f"hand_{side}"] = (0.18 * s - 0.25 * s * max(0, -k), 0.15 + 1.0 * k, 0.24 + 0.34 * abs(k))
        pose[f"Hand_{side}"] = (-10 * k, 0, 0)
    a = tau * p
    pose["hips"] = (-0.1 * sin(a + 0.4), -0.05, -0.16 + 0.09 * cos(2 * a - 2.5))
    pose["Hips"] = (3, 2.4 * sin(a + 0.4), 8 * cos(a))
    pose["Spine"] = (1, -1.5 * sin(a + 0.4), -6 * cos(a))
    pose["Chest"] = (1, -1.2 * sin(a + 0.4), -9 * cos(a))
    pose["Head"] = (-3, 0, 7 * cos(a))
    return add(dress(pose), FIST, fly(16 + 5 * sin(2 * a)), {"CapeB": (6 * sin(2 * a - 1), 4 * sin(a), 0)})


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


def spin(turns):
    return {"Root": (0, 0, 360 * turns)}


def stance(d, w=0.5, ahead=0.0):
    """A wide fighting stance, hips `d` lower; `ahead` puts the left foot forward."""
    return add({"hips": (0, 0, -d)}, {"foot_L": (w, -ahead, 0), "Foot_L": (0, 0, 10), "foot_R": (-w, ahead, 0), "Foot_R": (0, 0, -10)})


def clips():
    out = {}
    OPEN = {"Fingers_R": (0, 46, 0)}
    UP_R, UP_L = {"pole_Hand_R": (-0.5, 0.2, -2)}, {"pole_Hand_L": (0.5, 0.2, -2)}  # elbow down: the palm can face the front
    # Void Palm: horse stance, the right hand drawn back with the void in it, then one huge step-in palm. Impact 1.0 s
    horse = add(stance(0.8, 0.75), {"Chest": (4, 0, -8), "Head": (0, 0, 8), "hand_L": at(1.5, -1.7, 6.5), "hand_R": at_r(-1.75, 0.5, 6.0)}, FIST)
    wind = add(stance(1.0, 0.7, 0.35), {"Hips": (0, 0, -22), "Spine": (-4, 0, -14), "Chest": (-8, 0, -26), "Head": (4, 0, 54), "hand_L": at(1.3, -2.2, 7.3), "Fingers_L": (0, -40, 0), "Hand_L": (-70, 0, 0),
                                        "hand_R": at_r(-2.4, 1.5, 7.3), "Hand_R": (-60, 0, 0)}, UP_L, UP_R, OPEN, fly(6, 10))
    palm = add(stance(1.1, 0.45, 0.0), {"hips": (0, -0.75, 0), "foot_R": (0.2, -1.6, 0), "foot_L": (0.15, 1.35, 0.35), "Foot_L": (30, 0, 0), "Hips": (8, 0, 20), "Spine": (10, 0, 14), "Chest": (12, 0, 24), "Head": (-14, 0, -44),
                                        "hand_R": at_r(-0.7, -3.2, 6.0), "Hand_R": (-74, 0, 0), "hand_L": at(2.3, 1.7, 6.4)}, {"Fingers_L": (0, 34, 0)}, UP_R, OPEN, fly(34, 6))
    out["VoidPalm"] = (1.8, [(0, REST, "s"), (0.28, horse, "s"), (0.42, horse, "s"), (0.84, wind, "s"), (1.0, palm, "in"), (1.1, add(palm, {"hips": (0, -0.12, -0.1)}), "out"), (1.4, palm, "s"), (1.8, REST, "s")],
                       [(0.84, "windup_end"), (1.0, "impact:SlamHeavy")], None)
    # Echo Step: a sprinter's crouch, gone in a dash with the body flat, then a skid on one hand. Impact 1.0 s
    crouch = add({"hips": (0, 0.25, -1.75), "Hips": (24, 0, 0), "Spine": (16, 0, 0), "Chest": (10, 0, 0), "Head": (-40, 0, 0), "foot_L": (0.1, -0.7, 0), "foot_R": (-0.1, 1.1, 0.5), "Foot_R": (36, 0, 0)},
                 {"hand_R": at_r(-1.5, -1.9, 1.7), "Hand_R": (-80, 0, 0), "hand_L": at(1.2, -1.4, 4.7)}, OPEN)
    dash = add({"root": (0, 0, 0.25), "hips": (0, -0.4, -1.3), "Hips": (40, 0, 0), "Spine": (14, 0, 0), "Chest": (8, 0, 0), "Head": (-46, 0, 0), "foot_L": (0, 1.9, 1.1), "Foot_L": (70, 0, 0), "foot_R": (0, -1.5, 0.7), "Foot_R": (10, 0, 0)},
               {"hand_R": at_r(-1.3, -2.9, 4.9), "hand_L": at(1.9, 2.2, 6.0)}, FIST, fly(62))
    skid = add({"hips": (0, 0.2, -2.0), "Hips": (26, 0, 0), "Spine": (18, 0, 0), "Chest": (10, 0, 0), "Head": (-36, 0, 0), "foot_L": (0.55, -1.3, 0), "Foot_L": (0, 0, 12), "foot_R": (-0.55, 1.0, 0.45), "Foot_R": (34, 0, 0)},
               {"hand_R": at_r(-1.2, -2.1, 1.0), "Hand_R": (-84, 0, 0), "hand_L": at(3.1, 0.9, 5.4)}, OPEN, fly(40, 8))
    guard = add(stance(0.35, 0.35, 0.3), {"Chest": (0, 0, 14), "Head": (0, 0, -14), "hand_R": at_r(-1.2, -1.7, 6.8), "hand_L": at(1.8, -0.6, 5.2)}, FIST, fly(12))
    out["EchoStep"] = (1.8, [(0, REST, "s"), (0.36, crouch, "s"), (0.84, add(crouch, {"hips": (0, 0.12, -0.12)}), "s"), (1.0, dash, "in"), (1.2, add(dash, {"root": (0, 0, 0.15)}), "lin"), (1.34, skid, "out"),
                             (1.5, add(skid, {"hips": (0, 0, 0.12)}), "s"), (1.64, guard, "s"), (1.8, REST, "s")], [(0.84, "windup_end"), (1.0, "impact:SlamLight"), (1.34, "land:SlamLight")], None)
    # Fate Spiral: two fingers to the third eye, he rises on his breath, then sweeps the hand out and the threads fly. Impact 1.2 s
    think = add(stance(0.05, 0.2), {"Chest": (-2, 0, 0), "Head": (10, 0, 0), "hand_R": at_r(-0.85, -1.4, 8.4), "Hand_R": (0, 0, 0), **UP_R, "hand_L": at(1.9, -0.5, 5.3)}, FIST)
    draw = add(stance(-0.1, 0.25), {"Spine": (-6, 0, 0), "Chest": (-12, 0, -6), "Head": (-20, 0, 4), "hand_R": at_r(-0.9, -1.2, 8.7), "Hand_R": (0, 0, 0), **UP_R, "hand_L": at(2.6, -0.4, 6.0), "Fingers_L": (0, -40, 0)}, fly(14, 8))
    cast = add(stance(0.75, 0.6, 0.45), {"Hips": (6, 0, 8), "Spine": (10, 0, 4), "Chest": (16, 0, 10), "Head": (2, 0, -16), "hand_R": at_r(-1.9, -2.7, 7.0), "Hand_R": (-40, 0, 0), "hand_L": at(3.1, -0.9, 6.7), "Fingers_L": (0, -46, 0)}, OPEN, fly(30, 16))
    show = add(stance(0.2, 0.4), {"Chest": (-4, 0, 0), "Head": (-6, 0, 0), "hand_R": at_r(-3.2, -1.1, 6.9), "Hand_R": (0, 60, 0), "hand_L": at(3.2, -1.1, 6.9), "Hand_L": (0, -60, 0), "Fingers_L": (0, -30, 0)}, {"Fingers_R": (0, 30, 0)}, fly(10, 12))
    out["FateSpiral"] = (2.0, [(0, REST, "s"), (0.32, think, "s"), (0.62, think, "s"), (1.02, draw, "s"), (1.2, cast, "in"), (1.3, add(cast, {"hips": (0, -0.1, -0.1)}), "out"), (1.55, show, "s"), (1.68, show, "s"), (2.0, REST, "s")],
                         [(1.02, "windup_end"), (1.2, "impact:SlamLight")], None)
    # Singularity: a 3 s channel (breakable): palms pressed together, arms open under a growing black star, then both hands slam it down. Impact 3.0 s
    pray = add(stance(0.45, 0.6), {"Chest": (4, 0, 0), "Head": (8, 0, 0)}, both(hand=at(0.36, -1.6, 7.0), Hand=(0, 0, 0), Fingers=(0, -30, 0)), UP_R, UP_L)
    lift = add({"root": (0, 0, 0.9), "Spine": (-6, 0, 0), "Chest": (-8, 0, 0), "Head": (-16, 0, 0), "foot_L": (0.1, 0.1, -0.1), "Foot_L": (34, 0, 0), "foot_R": (0.1, 0.5, 0.5), "Foot_R": (48, 0, 0)},
               both(hand=at(2.9, -0.9, 7.6), Hand=(0, -70, 0), Fingers=(0, -40, 0)), fly(18, 14))
    hold = add(lift, {"root": (0, 0, 0.7), "Chest": (-6, 0, 0), "Head": (-10, 0, 0)}, both(hand=(-0.6, 0.2, 2.1)), fly(14, 10))
    haul = add({"root": (0, 0, 2.2), "Hips": (-8, 0, 0), "Spine": (-14, 0, 0), "Chest": (-16, 0, 0), "Head": (-12, 0, 0), "foot_L": (0, 0.8, 0.6), "foot_R": (0, 1.1, 0.9)}, both(Foot=(60, 0, 0), hand=at(0.8, 0.5, 10.0), Hand=(-20, 0, 0), Fingers=(0, -30, 0)), fly(26, 10))
    slam = add({"hips": (0, -0.1, -2.15), "Hips": (30, 0, 0), "Spine": (20, 0, 0), "Chest": (16, 0, 0), "Head": (-44, 0, 0), "foot_L": (0.6, -0.5, 0), "Foot_L": (0, 0, 14), "foot_R": (-0.5, 1.2, 0.5), "Foot_R": (38, 0, 0)},
               both(hand=at(1.25, -2.55, 0.95), Hand=(-86, 0, 0), Fingers=(0, -44, 0)), fly(46, 6))
    out["Singularity"] = (3.8, [(0, REST, "s"), (0.4, pray, "s"), (0.85, add(pray, {"hips": (0, 0, -0.1)}), "s"), (1.4, lift, "s"), (2.1, hold, "s"), (2.6, add(hold, {"root": (0, 0, 0.25)}), "s"), (2.82, haul, "s"), (3.0, slam, "in"),
                                (3.12, add(slam, {"hips": (0, 0, -0.12)}), "out"), (3.45, slam, "s"), (3.8, REST, "s")], [(2.82, "windup_end"), (3.0, "impact:SlamHeavy")], (2.1, 2.75, 1.5))
    # Life-cycle clips
    tear = add({"root": (0, 0.6, 0.4), "hips": (0, 0.2, -0.7), "Hips": (14, 0, 20), "Spine": (10, 0, 10), "Chest": (8, 0, 20), "Head": (-10, 0, -40), "foot_L": (0, 0.9, 0.6), "Foot_L": (30, 0, 0), "foot_R": (0.1, 0.6, 0)},
               {"hand_R": at_r(-2.4, 0.7, 7.2), "Hand_R": (0, 60, 0), "hand_L": at(1.6, 0.9, 5.5)}, OPEN, fly(30))
    stride = add(stance(0.55, 0.2), {"hips": (0, -0.3, 0), "Hips": (6, 0, -8), "Chest": (6, 0, -8), "Head": (-4, 0, 14), "foot_L": (0, -1.5, 0), "foot_R": (0, 1.3, 0.5), "Foot_R": (36, 0, 0), "hand_R": at_r(-1.5, -1.6, 5.6), "hand_L": at(1.9, 1.2, 5.6)}, FIST, fly(26))
    fold = add(stance(0.12, 0.35), {"Spine": (-3, 0, 0), "Chest": (-5, 0, 0), "Head": (-4, 0, 0), "hand_R": at_r(0.5, -1.35, 6.75), "hand_L": at(-0.45, -1.7, 6.95)}, FIST)
    out["Entrance"] = (2.0, [(0, tear, "s"), (0.2, add(tear, {"root": (0, -0.3, -0.2)}), "s"), (0.46, stride, "in"), (0.9, fold, "s"), (1.2, add(fold, {"Chest": (-4, 0, 0), "Head": (-8, 0, 0)}), "out"), (1.6, fold, "s"), (2.0, REST, "s")],
                       [(0.46, "land:SlamLight"), (1.2, "roar")], None)
    coil = add(stance(0.95, 0.55), {"Spine": (12, 0, 0), "Chest": (12, 0, 0), "Head": (12, 0, 0)}, both(hand=at(0.7, -1.5, 6.4)), FIST)
    burst = add(stance(0.7, 0.8), {"Hips": (0, 0, -16), "Chest": (-10, 0, -16), "Head": (-6, 0, 30), "hand_R": at_r(-3.0, -1.5, 7.3), "Hand_R": (-40, 0, 0), "hand_L": at(2.4, -0.9, 5.4), "Fingers_L": (0, 34, 0)}, OPEN, fly(30, 14))
    out["Phase2"] = (1.2, [(0, REST, "s"), (0.32, coil, "s"), (0.5, burst, "in"), (0.86, burst, "s"), (1.2, REST, "s")], [(0.5, "impact:SlamLight")], None)
    rise = add({"root": (0, 0, 1.5), "Spine": (-10, 0, 0), "Chest": (-14, 0, 0), "Head": (-20, 0, 0), "foot_L": (-0.2, 0.2, 0), "Foot_L": (44, 0, 0), "foot_R": (0.3, 0.6, 0.8), "Foot_R": (56, 0, 0)}, both(hand=at(3.35, -0.4, 7.6), Hand=(0, -60, 0), Fingers=(0, -44, 0)), fly(30, 26))
    out["Phase3"] = (1.5, [(0, REST, "s"), (0.4, coil, "s"), (0.62, add(coil, {"hips": (0, 0, -0.2)}), "s"), (0.76, rise, "out"), (1.15, rise, "s"), (1.5, REST, "s")], [(0.76, "roar")], (0.7, 1.2, 1.6))
    hit = add({"hips": (0, 0.8, -0.35), "Hips": (-10, 0, -10), "Spine": (-8, 0, 0), "Chest": (-12, 6, -14), "Head": (-18, 8, 10), "foot_R": (-0.2, 1.4, 0), "foot_L": (0.2, -0.1, 0.2), "Foot_L": (-16, 0, 0)},
              {"hand_L": at(2.7, -1.5, 7.2), "hand_R": at_r(-2.7, -1.2, 6.4)}, fly(-14, 8))
    clutch = add(stance(0.6, 0.4, 0.3), {"Spine": (10, 0, 0), "Chest": (12, 0, 10), "Head": (20, 8, 0), "hand_R": at_r(-0.7, -1.9, 7.6), "Hand_R": (0, 0, 0), **UP_R, "hand_L": at(2.7, -1.2, 5.6), "Fingers_L": (0, -30, 0)}, OPEN)
    out["Stagger"] = (1.0, [(0, REST, "s"), (0.14, hit, "out"), (0.32, hit, "s"), (0.58, clutch, "s"), (0.72, clutch, "s"), (1.0, REST, "s")], [], None)
    kneel = add({"hips": (0, 0.1, -2.2), "Hips": (10, 0, 0), "Spine": (14, 0, 0), "Chest": (14, 0, 0), "Head": (16, 0, 0), "foot_L": (0.2, -0.9, 0), "foot_R": (-0.1, 1.9, 0.55), "Foot_R": (74, 0, 0)}, {"hand_R": at_r(-0.7, -1.9, 5.7), "Hand_R": (0, 0, 0), **UP_R, "hand_L": at(1.7, -1.7, 3.6)}, OPEN)
    down = add({"hips": (0, -0.4, -3.75), "Hips": (48, 0, 0), "Spine": (22, 0, 0), "Chest": (14, 0, 0), "Head": (-6, 0, 14), "foot_L": (0.4, 1.9, 0.6), "Foot_L": (76, 0, 0), "foot_R": (-0.4, 2.1, 0.6), "Foot_R": (76, 0, 0)},
               both(hand=at(1.9, -3.0, 0.75), Hand=(-86, 0, 0), Fingers=(0, -30, 0)), fly(-8, 0))
    out["Death"] = (1.5, [(0, REST, "s"), (0.16, hit, "out"), (0.36, hit, "s"), (0.7, kneel, "s"), (0.84, kneel, "s"), (1.1, down, "in"), (1.2, add(down, {"hips": (0, 0, 0.12)}), "out"), (1.5, down, "s")], [(1.1, "fall:SlamHeavy:0.8")], None)
    return out


def animate(rig):
    po = Poser(rig, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
    po.write("VoidSeer_Walk", po.sample(walk, WALK_FRAMES, FPS, True), loop=1)
    for name, (dur, keys, marks, shake) in clips().items():
        fn = (lambda k: lambda t: dress(po.at(k, t)))(keys)
        if shake:
            fn = wobble(fn, *shake)
        po.write("VoidSeer_" + name, po.sample(fn, round(dur * FPS), FPS, False), marks)
    return po
