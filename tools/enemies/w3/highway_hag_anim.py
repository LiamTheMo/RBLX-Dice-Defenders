"""W3B1 Highway Hag: walk and clips (reference strips: Assets/Models/Enemies/_v2/W3B1_HighwayHag/vfx_concepts). exec() after poser.py.
animate(rig) writes the actions HighwayHag_Walk and HighwayHag_<Clip>; ability impacts sit on BossAbilityLib's CastAt."""

FPS = 30
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "UpperArm", "Forearm"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Mane": ("Head", 0.1, 0.9), "Lock_L": ("Head", 0.12, 1.0), "Lock_R": ("Head", 0.12, 1.0), "SkirtB": ("Hips", 0.1, 1.2),
         "SkirtF": ("Hips", 0.12, 1.0), "Skirt_L": ("Hips", 0.12, 1.0), "Skirt_R": ("Hips", 0.12, 1.0)}
WALK_FRAMES, REACH = 48, 1.029  # planted hands and feet travel at the boss's 3 studs a second
sin, cos, tau = math.sin, math.cos, math.tau


def walk(t):
    """A diagonal crawl: left hand with right foot, then the other pair. Hands swing high and limp, the shoulder sinks on each plant."""
    p = (t * FPS / WALK_FRAMES) % 1
    pose = {}
    for side, off in (("L", 0.0), ("R", 0.5)):
        s = 1 if side == "L" else -1
        for eff, o, duty, amp, lift in (("hand", off, 0.62, REACH, 1.75), ("foot", (off + 0.5) % 1, 0.66, REACH * 1.0645, 0.75)):
            q = (p - o) % 1
            if q < duty:
                y, z, sw = lerp(-amp, amp, q / duty), 0.0, None
            else:
                sw = (q - duty) / (1 - duty)
                e = smooth(sw)
                y, z = lerp(amp, -amp, e) - 0.35 * sin(math.pi * sw) * (eff == "hand"), lift * sin(math.pi * min(1, sw * 0.94 + 0.03)) ** 0.9
            pose[f"{eff}_{side}"] = (0.25 * s * (z / lift) if eff == "hand" else 0, y, z)
            k = sin(math.pi * sw) if sw is not None else 0
            if eff == "hand":
                pose[f"Hand_{side}"] = (52 * k * (1 - 0.7 * (sw or 0)), 0, 0)
                pose[f"Fingers_{side}"] = (30 * k, 0, 0)
            else:
                pose[f"Foot_{side}"] = (34 * k * (1 - (sw or 0)), 0, 0)
    a = tau * p
    sink = 0.5 - 0.5 * cos(2 * a - 0.9)
    yaw, roll = -9 * cos(a), 6 * sin(a + 0.25)
    pose["hips"] = (0.16 * sin(a), 0, -0.1 - 0.26 * sink)
    pose["Hips"] = (2.5 * sin(2 * a - 0.6), -4 * sin(a), 5 * cos(a))
    pose["Spine"] = (0, roll * 0.4, yaw * 0.6)
    pose["Chest"] = (3 * sink, roll, yaw * 0.8)
    pose["Head"] = (-3 * sink + 1.5 * sin(2 * a), -roll * 1.1 - 3.5 * sin(a + 0.8), -(5 * cos(a) + yaw * 1.4) * 0.9)
    for s in "LR":
        pose[f"Flame_{s}"] = (6 * sin(3 * a), 0, 0)
    return pose


REST = {}
# offsets that put a raised wrist at an absolute spot
_W = (3.2, -3.05, 1.15)


def at(x, y, z):
    return (x - _W[0], y - _W[1], z - _W[2])


def wobble(keys_fn, t0, t1, amp):
    """Trembling (deg on head and chest, studs on the hips) between t0 and t1, growing over the span."""
    def f(t):
        p = dict(keys_fn(t))
        if t0 < t < t1:
            k = amp * smooth((t - t0) / (t1 - t0) * 1.6)
            p = add(p, {"Chest": (k * sin(t * 61), k * sin(t * 47), 0), "Head": (k * sin(t * 53 + 1), k * 1.4 * sin(t * 71), 0), "hips": (0.02 * k * sin(t * 57), 0, 0.02 * k * sin(t * 66))})
        return p
    return f


def clips():
    grip = both(Fingers=(14, 0, 0))
    out = {}
    # Highway Dash: sprinter crouch, hips up, launch, two gallop bounds, sideways skid. Impact 1.0 s
    crouch = add({"hips": (0, 0.5, -1.15), "Hips": (5, 0, 0), "Chest": (6, 0, 0), "Head": (-14, 0, 0)}, both(hand=(0.25, -0.7, 0), foot=(0.1, -0.5, 0)), grip)
    coil = add({"hips": (0, 1.3, 0.35), "Hips": (17, 0, 0), "Chest": (9, 0, 0), "Head": (-30, 0, 0)}, both(hand=(0.25, -0.7, 0), foot=(0.1, -0.5, 0)), grip)
    leap = add({"hips": (0, -1.7, 0.5), "Hips": (-7, 0, 0), "Spine": (-6, 0, 0), "Head": (6, 0, 0), "SkirtB": (22, 0, 0), "Mane": (16, 0, 0)},
               both(hand=(-0.4, -2.6, 2.2), Hand=(-12, 0, 0), foot=(-0.1, 1.1, 0.7), Foot=(50, 0, 0)))
    gather = add({"hips": (0, -0.6, 0.55), "Hips": (12, 0, 0), "Spine": (12, 0, 0), "Chest": (10, 0, 0), "Head": (-26, 0, 0), "SkirtB": (16, 0, 0)},
                 both(hand=(-0.3, 1.7, 0.5), Hand=(48, 0, 0), foot=(0.35, -2.2, 0.5), Foot=(-14, 0, 0)))
    skid = add({"hips": (0.3, 0.9, -1.0), "Hips": (4, -7, 24), "Chest": (4, -6, 10), "Head": (-8, 8, -34)},
               {"hand_L": (0.9, -1.0, 0), "Hand_L": (0, 0, 20), "hand_R": (-0.6, 0.4, 0), "foot_L": (0.9, 0.3, 0), "foot_R": (-0.3, -0.9, 0)}, grip)
    out["HighwayDash"] = (1.8, [(0, REST, "s"), (0.42, crouch, "s"), (0.62, crouch, "s"), (0.88, coil, "s"), (1.0, leap, "in"), (1.13, gather, "s"), (1.26, leap, "s"),
                                (1.38, gather, "s"), (1.5, skid, "out"), (1.6, skid, "s"), (1.8, REST, "s")], [(0.88, "windup_end"), (1.0, "impact:SlamHeavy:0.7")], None)
    # Hair Snare: head down, rear, whip the mane over the head. Impact 1.2 s
    duck = {"hips": (0, 0.2, -0.5), "Spine": (6, 0, 0), "Chest": (8, 0, 0), "Head": (20, 0, 0), "Mane": (22, 0, 0), "Lock_L": (0, -14, 0), "Lock_R": (0, 14, 0)}
    rear = add({"hips": (0, 1.0, -0.2), "Hips": (-15, 0, 0), "Spine": (-11, 0, 0), "Chest": (-12, 0, 0), "Head": (-20, 0, 0), "Mane": (44, 0, 0), "Lock_L": (34, -12, 0),
                "Lock_R": (34, 12, 0), "Jaw": (10, 0, 0)}, both(hand=(0.1, 0.55, 0.0), Hand=(16, 0, 0), foot=(0.2, 0, 0)))
    rear2 = add(rear, {"hips": (0, 0.25, 0.1), "Head": (-8, 0, 0), "Chest": (-4, 0, 0), "Mane": (10, 0, 0)})
    whip = add({"hips": (0, -0.9, -0.9), "Hips": (9, 0, 0), "Spine": (9, 0, 0), "Chest": (12, 0, 0), "Head": (26, 0, 0), "Mane": (-30, 0, 0), "Lock_L": (-55, 0, 0),
                "Lock_R": (-55, 0, 0), "Jaw": (18, 0, 0)}, both(hand=(0.6, -0.5, 0), foot=(0.2, 0, 0)), grip)
    out["HairSnare"] = (2.0, [(0, REST, "s"), (0.38, duck, "s"), (0.9, rear, "s"), (1.05, rear2, "s"), (1.2, whip, "in"), (1.32, add(whip, {"hips": (0, -0.1, -0.15), "Head": (5, 0, 0)}), "out"),
                              (1.58, whip, "s"), (2.0, REST, "s")], [(1.05, "windup_end"), (1.2, "impact:SlamLight")], None)
    # Ember Toll: sit back, lift the flames, join them overhead, slam. Impact 1.2 s
    sit = add({"hips": (0, 0.5, -0.9), "Hips": (-24, 0, 0), "Spine": (-12, 0, 0), "Chest": (-6, 0, 0), "Head": (30, 0, 0)},
              both(hand=at(3.0, -3.6, 6.4), Hand=(-70, 0, 0), Fingers=(-20, 0, 0), foot=(0.35, -0.9, 0)))
    top = add({"hips": (0, 0.2, -0.1), "Hips": (-34, 0, 0), "Spine": (-14, 0, 0), "Chest": (-10, 0, 0), "Head": (36, 0, 0), "Mane": (-12, 0, 0), "Jaw": (12, 0, 0)},
              both(hand=at(1.5, -1.6, 12.0), Hand=(-88, 0, 0), Fingers=(-10, 0, 0), foot=(0.35, -0.9, 0)))
    top2 = add(top, {"hips": (0, 0.3, 0.1), "Chest": (-6, 0, 0), "Head": (4, 0, 0)}, both(hand=(0, 0.5, 0.1)))
    slam = add({"hips": (0, -1.0, -1.0), "Hips": (10, 0, 0), "Spine": (6, 0, 0), "Chest": (8, 0, 0), "Head": (-10, 0, 0), "Jaw": (20, 0, 0)}, both(hand=(-0.2, -1.2, 0), foot=(0.35, -0.9, 0)))
    out["EmberToll"] = (2.0, [(0, REST, "s"), (0.42, sit, "s"), (0.86, top, "s"), (1.04, top2, "s"), (1.2, slam, "in"), (1.3, add(slam, {"hips": (0, 0, -0.25)}), "out"), (1.55, slam, "s"),
                              (2.0, REST, "s")], [(1.04, "windup_end"), (1.2, "impact:SlamHeavy")], None)
    # Tunnel Howl: a 3 s channel (breakable), then the howl. Impact 3.0 s
    brace = add({"hips": (0, 0.2, -0.45), "Spine": (9, 0, 0), "Chest": (12, 0, 0), "Head": (12, 0, 0)}, both(hand=(0.6, -0.4, 0), foot=(0.5, 0.2, 0)), grip)
    draw = add({"hips": (0, 0.8, -0.35), "Hips": (-9, 0, 0), "Spine": (-8, 0, 0), "Chest": (-10, 0, 0), "Head": (-26, 0, 0), "Jaw": (16, 0, 0), "Mane": (20, 0, 0)},
               both(hand=(0.6, -0.1, 0), foot=(0.5, 0.2, 0)), grip)
    full = add(draw, {"hips": (0, 0.35, 0.05), "Hips": (-4, 0, 0), "Chest": (-5, 0, 0), "Head": (-10, 0, 0), "Jaw": (12, 0, 0), "Mane": (14, 0, 0)})
    howl = add({"hips": (0, -1.3, -0.5), "Hips": (3, 0, 0), "Spine": (4, 0, 0), "Chest": (4, 0, 0), "Head": (-6, 0, 0), "Jaw": (34, 0, 0), "Mane": (30, 0, 0), "Lock_L": (28, -10, 0),
                "Lock_R": (28, 10, 0)}, both(hand=(0.6, -0.4, 0), foot=(0.5, 0.2, 0)), grip)
    out["TunnelHowl"] = (3.8, [(0, REST, "s"), (0.5, brace, "s"), (1.2, draw, "s"), (2.75, full, "s"), (3.0, howl, "in"), (3.45, howl, "s"), (3.8, REST, "s")],
                         [(2.75, "windup_end"), (3.0, "impact:Roar")], (0.6, 3.45, 1.3))
    # Life-cycle clips
    air = add({"hips": (0, 0, 5.5), "Hips": (6, 0, 0), "Head": (-14, 0, 0), "SkirtB": (-20, 0, 0), "Mane": (30, 0, 0)}, both(hand=(0.3, -0.3, 5.6), Hand=(30, 0, 0), foot=(0.2, -0.5, 5.2), Foot=(30, 0, 0)))
    land = add({"hips": (0, 0.1, -1.5), "Chest": (8, 0, 0), "Head": (14, 0, 0)}, both(hand=(0.5, -0.3, 0), foot=(0.3, -0.2, 0)), grip)
    glare = add({"hips": (0, 0.2, -0.7), "Chest": (4, 0, 0), "Head": (-6, 16, 0)}, both(hand=(0.4, -0.3, 0)))
    roar = add(howl, {"hips": (0, 0.9, 0.35), "Head": (-10, 0, 0)})
    out["Entrance"] = (2.0, [(0, air, "s"), (0.3, land, "in"), (0.5, add(land, {"hips": (0, 0, -0.2)}), "out"), (0.8, glare, "s"), (0.98, glare, "s"), (1.2, roar, "s"), (1.65, roar, "s"), (2.0, REST, "s")],
                       [(0.3, "land:SlamHeavy"), (1.2, "roar")], (1.15, 1.7, 1.5))
    lift = add({"hips": (-0.5, 0.6, -0.4), "Hips": (-8, 8, 0), "Chest": (-10, 10, 14), "Head": (8, -14, -10)}, {"hand_L": (0.2, 0.2, 5.6), "Hand_L": (-30, 0, 0), "Fingers_L": (-15, 0, 0)}, both(foot=(0.3, 0, 0)))
    smack = add({"hips": (0.3, -0.6, -0.9), "Hips": (6, -5, 0), "Chest": (10, -8, -12), "Head": (-8, 10, 8), "Jaw": (22, 0, 0)}, {"hand_L": (-0.4, -1.6, 0)}, both(foot=(0.3, 0, 0)))
    out["Phase2"] = (1.2, [(0, REST, "s"), (0.36, lift, "s"), (0.5, smack, "in"), (0.8, smack, "s"), (1.2, REST, "s")], [(0.5, "impact:SlamLight")], None)
    out["Phase3"] = (1.5, [(0, REST, "s"), (0.35, brace, "s"), (0.62, full, "s"), (0.76, roar, "in"), (1.15, roar, "s"), (1.5, REST, "s")], [(0.76, "roar")], (0.7, 1.2, 1.8))
    hit = add({"hips": (0.3, 1.2, -0.2), "Hips": (-10, 6, -10), "Chest": (-12, 8, -14), "Head": (-24, 16, 10), "Jaw": (20, 0, 0), "Lock_L": (22, 0, 0), "Lock_R": (22, 0, 0)}, {"hand_R": (0.8, 0.8, 2.6), "Hand_R": (55, 0, 0), "Fingers_R": (25, 0, 0)}, {"foot_L": (0.3, 0.4, 0)})
    sag = add({"hips": (0.1, 0.5, -1.0), "Chest": (10, -6, 4), "Head": (16, -12, 0)}, both(hand=(0.4, 0, 0)))
    out["Stagger"] = (1.0, [(0, REST, "s"), (0.14, hit, "out"), (0.34, hit, "s"), (0.6, sag, "s"), (1.0, REST, "s")], [], None)
    knees = add({"hips": (0.2, 0.3, -1.6), "Hips": (0, 6, 0), "Chest": (8, 8, 0), "Head": (24, 14, 0)}, both(hand=(1.0, 0.1, 0), foot=(0.6, 0.2, 0)))
    flat = add({"hips": (0.2, -0.2, -2.75), "Hips": (5, 3, 0), "Spine": (4, 0, 0), "Chest": (5, 6, 0), "Head": (-14, 22, 10), "Jaw": (14, 0, 0), "SkirtB": (18, 0, 0), "SkirtF": (-50, 0, 0),
                "Skirt_L": (0, -28, 0), "Skirt_R": (0, 28, 0), "Mane": (-6, 0, 0), "Lock_L": (-60, 0, 0), "Lock_R": (-60, 0, 0)}, both(hand=(1.7, -0.7, 0), Hand=(0, 0, 14), foot=(0.9, 0.6, 0)))
    out["Death"] = (1.5, [(0, REST, "s"), (0.16, hit, "out"), (0.4, hit, "s"), (0.8, knees, "s"), (1.1, flat, "in"), (1.2, add(flat, {"hips": (0, 0, 0.12)}), "out"), (1.5, flat, "s")],
                    [(1.1, "fall:SlamHeavy:0.8")], None)
    return out


def animate(rig):
    po = Poser(rig, LIMBS, LOOSE)
    po.write("HighwayHag_Walk", po.sample(walk, WALK_FRAMES, FPS, True), loop=1)
    for name, (dur, keys, marks, shake) in clips().items():
        fn = (lambda k: lambda t: po.at(k, t))(keys)
        if shake:
            fn = wobble(fn, *shake)
        po.write("HighwayHag_" + name, po.sample(fn, round(dur * FPS), FPS, False), marks)
    return po
