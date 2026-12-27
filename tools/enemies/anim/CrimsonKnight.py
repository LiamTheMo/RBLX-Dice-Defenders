"""Crimson Knight: Blade Rush, Shadow Ranks, Parry Stance (+ hold, recoil, break), Vow Mark, Crimson Fury. Impacts sit on BossAbilityLib's CastAt."""
BLEND = "W1B3_CrimsonKnight/W1B3_CrimsonKnight.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "KnightRig", "CrimsonKnightNew", "Pelvis", "Chest", "Head", "Hand"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "Upper", "Lower"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Mantle": ("Chest", 0.09, 0.8), "Hem": ("Chest", 0.16, 1.1), "Tabard": ("Pelvis", 0.1, 1.2), "Plume": ("Head", 0.09, 1.2)}
FOLLOW = ("Hand_L",)
BLADE = Vector((4.84, 4.14, 0.39)).normalized()  # rest: the sword lies over his shoulder, point to his left and back
AIMS = {"Hand_R": BLADE}


def sword(x, y, z, d, two=True, off=None):
    """Right fist at (x, y, z) in body space (+x = his left), blade pointing along d; two = the left fist closes on the grip below it."""
    d = Vector(d).normalized()
    p = {**hand("R", -x, y, z, (1, 0.5, -0.4)), "aim_Hand_R": tuple(d - BLADE)}
    if two:
        q = Vector((x, y, z)) - d * 0.75
        p.update(hand("L", q.x, q.y, q.z, (1, 0.3, -0.4)))
    return p


def cape(a, hem=None):
    return {"Mantle": (a, 0, 0), "Hem": (a * 0.7 if hem is None else hem, 0, 0), "Plume": (a * 0.5, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Blade Rush: lifts the sword off his shoulder, coils to the right, one low lunging cleave from right to left
    draw = add(body(0.5, -0.4, chest=-6, twist=-20), step("L", 0.2, -0.4), step("R", 0.5, 0.7), sword(-1.4, -1.4, 6.6, (-0.4, 0.5, 1)), cape(-4))
    coil = add(body(1.3, -0.9, lean=6, chest=10, head=-10, twist=-62, tilt=-8), step("L", 0.2, -0.9), step("R", 0.7, 1.0), sword(-2.3, 0.5, 4.9, (-0.75, 0.9, 0.05)), cape(-10))
    cut = add(body(1.5, 1.7, lean=16, chest=14, head=-12, twist=16, tilt=6), step("L", 0.5, -2.4), step("R", 0.6, 1.0, 0.1, 40), sword(-0.4, -2.6, 4.2, (0.1, -1, -0.12)), cape(26))
    through = add(body(1.6, 1.9, lean=16, chest=12, head=-10, twist=62, tilt=10), step("L", 0.5, -2.4), step("R", 0.6, 1.0, 0.1, 45), sword(1.7, -1.5, 4.4, (1, 0.25, 0.2)), cape(18))
    c["BladeRush"] = Clip(1.8, [(0, rest, "s"), (0.26, draw, "s"), (0.62, coil, "s"), (0.84, add(coil, body(0.12, -0.15, twist=-6)), "s"), (1.0, cut, "hit"), (1.12, through, "out"),
                                (1.3, add(through, body(0.1, twist=4)), "s"), (1.8, rest, "s")], [(0.84, "windup_end"), (1.0, "impact")])
    # Shadow Ranks: the blade goes up to the sky, then its point is driven into the floor and the ranks answer
    up_ = add(body(-0.1, -0.4, lean=-4, chest=-14, head=-18), wide(0.35, 0.4), sword(-0.45, -0.9, 7.9, (0.05, 0.1, 1)), cape(-8))
    stab = add(body(1.9, 0.9, lean=14, chest=20, head=4), step("L", 0.5, -1.2), step("R", 0.5, 1.4, 0.15, 45), sword(-0.35, -2.3, 5.2, (0.02, -0.25, -1)), cape(16))
    order = add(body(1.7, 0.7, lean=8, chest=6, head=-18, twist=-10), step("L", 0.5, -1.2), step("R", 0.5, 1.4, 0.15, 45), sword(-0.35, -2.3, 5.2, (0.02, -0.25, -1), False), hand("L", 2.9, -2.1, 6.6, (0.6, 1, 0)), {"Hand_L": (-20, 0, 0)}, cape(6))
    c["ShadowRanks"] = Clip(1.8, [(0, rest, "s"), (0.3, draw, "s"), (0.62, up_, "s"), (0.84, add(up_, body(-0.05, -0.1, chest=-4)), "s"), (1.0, stab, "hit"), (1.1, add(stab, body(0.15, chest=3)), "out"),
                                  (1.32, order, "back"), (1.55, order, "s"), (1.8, rest, "s")], [(0.84, "windup_end"), (1.0, "impact")], shake=(1.0, 1.25, 1.6))
    # Parry Stance: whirls the sword round once and plants it, left arm up behind the shield of light
    whirl1 = add(body(0.6, -0.2, twist=-24, chest=4), wide(0.4, 0.4), sword(-1.9, -1.2, 5.6, (-1, -0.2, 0.3), False), hand("L", 2.0, -1.4, 5.0))
    whirl2 = add(whirl1, {})
    whirl2.update(sword(-1.7, -1.8, 5.9, (-0.1, -0.5, -1), False))
    whirl3 = add(whirl1, body(-0.2, 0, twist=14))
    whirl3.update(sword(-1.5, -1.6, 6.4, (1, -0.4, 0.3), False))
    whirl4 = add(body(-0.1, -0.3, chest=-12, head=-8), wide(0.5, 0.45))
    whirl4.update(add(sword(-1.5, -1.1, 7.6, (-0.1, 0.2, 1), False), hand("L", 2.0, -1.4, 5.4)))
    plant = add(body(1.1, 0.3, lean=6, chest=8, head=-10, twist=-14), step("L", 0.5, -0.9), step("R", 0.6, 0.7), sword(-2.1, -1.8, 5.0, (-0.05, -0.1, -1), False), hand("L", 0.9, -2.6, 6.1, (1, -0.2, -0.8)), cape(10))
    c["ParryStance"] = Clip(1.8, [(0, rest, "s"), (0.24, whirl1, "s"), (0.36, whirl2, "lin"), (0.48, whirl3, "lin"), (0.62, whirl4, "out"), (0.84, add(whirl4, body(-0.06, -0.1, chest=-4)), "s"), (1.0, plant, "hit"),
                                  (1.12, add(plant, body(0.2, chest=3)), "out"), (1.8, plant, "s")], [(0.84, "windup_end"), (1.0, "impact")])

    def guard(t):
        a = math.tau * t
        return add(plant, body(0.12 * math.sin(a), 0, chest=2.5 * math.sin(a - 0.5), head=2 * math.sin(a - 1)), {"hand_L": (0, 0, 0.12 * math.sin(a + 0.4))}, cape(5 * math.sin(a - 1)))
    c["ParryHold"] = Clip(1.0, [(t / 12, guard(t / 12), "lin") for t in range(13)], loop=True)
    jolt = add(plant, body(0.35, -0.8, chest=-10, head=6, twist=-10), {"hand_L": (0.2, 0.9, 0.2)}, cape(-14))
    c["ParryRecoil"] = Clip(0.4, [(0, plant, "s"), (0.08, jolt, "out"), (0.4, plant, "s")])
    reel = add(body(0.4, -1.6, lean=-14, chest=-18, head=-14, twist=30), step("L", 0.4, 0.4), step("R", 0.5, 1.9), sword(-2.2, 0.3, 6.6, (-1, 0.6, 0.5), False), hand("L", 2.9, 0.3, 6.6, (0.6, 1, 0)), cape(-24))
    knee = add(body(2.0, -0.7, lean=14, chest=22, head=22), step("L", 0.4, -0.9), step("R", 0.5, 1.7, 0.2, 55), sword(-1.5, -2.0, 3.9, (0, -0.3, -1), False), hand("L", 1.0, -1.5, 3.6), cape(6))
    c["ParryBreak"] = Clip(2.0, [(0, plant, "s"), (0.16, reel, "out"), (0.36, add(reel, body(0.2, -0.2)), "s"), (0.66, knee, "hit"), (1.45, add(knee, body(0.1, chest=4, head=4)), "s"), (2.0, rest, "s")], beat=lambda t: body(chest=2 * math.sin(t * 9) if 0.7 < t < 1.5 else 0))
    # Vow Mark: salutes with the blade before his face, then thrusts the oath at the die
    salute = add(body(0.1, -0.2, chest=-6, head=6), wide(0.15, 0.2), sword(-0.25, -1.7, 6.0, (0.02, -0.05, 1)), cape(-2))
    aim = add(body(1.0, -0.9, lean=2, chest=4, head=-6, twist=-46), step("L", 0.3, -0.9), step("R", 0.5, 0.9), sword(-2.0, 0.6, 6.5, (0.25, -1, -0.05)), cape(-8))
    thrust = add(body(1.4, 1.9, lean=16, chest=10, head=-16, twist=34), step("L", 0.4, -2.6), step("R", 0.5, 1.0, 0.1, 45), sword(-0.6, -2.7, 6.0, (0.05, -1, -0.28), False), hand("L", 2.7, 1.2, 5.4, (0.6, 1, 0)), cape(30))
    c["VowMark"] = Clip(2.0, [(0, rest, "s"), (0.32, salute, "s"), (0.64, add(salute, body(-0.05, 0, chest=-3)), "s"), (0.9, aim, "s"), (1.04, add(aim, body(0.1, -0.15, twist=-4)), "s"), (1.2, thrust, "hit"),
                              (1.32, add(thrust, body(0.1, 0.15)), "out"), (1.62, thrust, "s"), (2.0, rest, "s")], [(1.04, "windup_end"), (1.2, "impact")])
    # Crimson Fury: sinks round the blade, bursts open with it held high, then leans into the charge
    sink = add(body(1.9, 0.2, lean=18, chest=26, head=24), wide(0.5, 0.6), sword(-0.4, -1.8, 4.6, (0.1, 0.2, -1)), cape(8))
    burst = add(body(0.7, 0.2, lean=-8, chest=-28, head=-34), wide(0.75, 0.5), sword(-2.4, -0.3, 8.0, (-0.45, 0.1, 1), False), hand("L", 3.0, 0.2, 5.6, (0.6, 1, 0)), {"Hand_L": (-10, 0, 0)}, cape(34))
    rage = add(body(1.2, 1.0, lean=20, chest=14, head=-26, twist=-22), step("L", 0.5, -1.6), step("R", 0.6, 1.1, 0.1, 35), sword(-2.3, 0.4, 5.2, (-0.6, 0.8, -0.35), False), hand("L", 2.2, -1.9, 4.9), cape(30))
    c["CrimsonFury"] = Clip(1.8, [(0, rest, "s"), (0.34, sink, "s"), (0.84, add(sink, body(0.2, chest=5)), "s"), (1.0, burst, "hit"), (1.14, add(burst, body(-0.1, chest=-4)), "out"), (1.36, burst, "s"), (1.54, rage, "out"), (1.8, rest, "s")],
                              [(0.84, "windup_end"), (1.0, "impact")], shake=(0.4, 1.4, 2.4))
    # Film clips (Play/DropFilms/S04): acting for the camera, slow, one thing at a time; no marks
    # On one knee, one fist on the sword in the floor, the other arm on his knee: breathes in (0 to 1.5), then lifts his head to us
    knelt = add(body(2.1, -0.25, lean=8, chest=16, head=22), step("L", 0.35, -1.2), step("R", 0.45, 1.75, 0.2, 62), sword(-1.75, -1.55, 4.3, (0.02, 0.03, -1), False), hand("L", 1.3, -1.8, 3.2, (1, 0.3, -0.2)), {"Mantle": (26, 0, 0), "Hem": (36, 0, 0), "Plume": (6, 0, 0)})
    inhaled = add(knelt, body(-0.06, 0, chest=-4, head=-3), {"hand_L": (0, 0, 0.05), "hand_R": (0, 0, 0.05), "Mantle": (-2, 0, 0)})
    looks = add(knelt, body(0, 0, lean=-2, chest=-7, head=-24), {"Plume": (-8, 0, 0)})
    c["FilmKneel"] = Clip(3.0, [(0, knelt, "s"), (1.5, inhaled, "s"), (1.75, inhaled, "s"), (2.7, looks, "s"), (3.0, looks, "s")])
    # Gets up on the sword, one hand on it, the cape filling; draws it out of the stone; lets it hang
    up1 = add(body(0.9, 0.35, lean=12, chest=10, head=-14), step("L", 0.35, -1.2), step("R", 0.45, 1.2, 0.1, 34), sword(-1.65, -1.5, 5.0, (0.01, 0, -1), False), hand("L", 1.45, -1.5, 3.9, (1, 0.4, -0.2)), {"Mantle": (22, 0, 8), "Hem": (26, 0, 10), "Plume": (4, 0, 0)})
    stood = add(body(0.05, -0.05, chest=-6, head=2, twist=-10), step("L", 0.3, -0.45, 0, 0, 10), step("R", 0.35, 0.5, 0, 0, 18), sword(-1.5, -1.5, 5.4, (-0.02, -0.04, -1), False), hand("L", 1.75, -0.2, 3.7, (1, 0.6, -0.2)), {"Mantle": (30, 0, 26), "Hem": (24, 0, 22), "Plume": (10, 0, 6)})
    drawn = add(stood, body(-0.05, -0.05, chest=-4, head=-2, twist=-8))
    drawn.update(sword(-1.7, -1.2, 7.2, (-0.05, -0.1, -1), False))
    hangs = add(body(0.05, -0.05, chest=-4, head=6, twist=-14), step("L", 0.3, -0.45, 0, 0, 10), step("R", 0.35, 0.5, 0, 0, 18), sword(-2.3, -0.7, 4.7, (-0.5, -0.45, -0.74), False), hand("L", 1.75, -0.2, 3.6, (1, 0.6, -0.2)), {"Mantle": (24, 0, 20), "Hem": (20, 0, 18), "Plume": (8, 0, 4)})
    c["FilmRise"] = Clip(3.5, [(0, looks, "s"), (0.25, looks, "s"), (0.85, up1, "s"), (1.5, stood, "s"), (1.85, stood, "s"), (2.5, drawn, "in"), (3.1, hangs, "s"), (3.5, hangs, "s")],
                         beat=lambda t: {"Mantle": (5 * math.sin(t * 2.6), 0, 4 * math.sin(t * 2.1)), "Hem": (9 * math.sin(t * 2.6 - 0.8), 0, 6 * math.sin(t * 2.1 - 0.7)), "Plume": (5 * math.sin(t * 2.8), 0, 5 * math.sin(t * 2.2))} if t > 0.8 else {})
    # The moment after the one cut: low and wide, the blade far out at the end of its swing, the cape still flying
    through = add(body(0.95, -0.4, lean=16, chest=8, head=-16, twist=-34), step("L", 0.9, -1.7, 0, 0, 16), step("R", 0.9, 1.3, 0.1, 26, 30), sword(-3.1, -1.3, 5.0, (-0.97, -0.2, 0.12), False), hand("L", 2.6, 0.9, 5.6, (1, 0.8, 0.2)), {"Mantle": (34, 0, 48), "Hem": (26, 0, 44), "Plume": (6, 0, 40)})
    c["FilmCut"] = Clip(1.5, [(0, through, "s"), (0.7, add(through, {"Mantle": (-8, 0, -14), "Hem": (-6, 0, -10), "Plume": (0, 0, -12)}), "out"), (1.5, add(through, {"Mantle": (-14, 0, -30), "Hem": (-10, 0, -24), "Plume": (0, 0, -26)}), "s")])
    # Pushes the scabbard home over the blade: the left fist slides up it (S04.luau puts the scabbard there), stops, and the last bit clicks
    DOWN = (0.66, -0.36, -0.66)

    def home(slid, down=0.0, chest=8, head=16):
        fist = Vector((-0.75, -1.25, 5.5 - down))
        q = fist + Vector(DOWN).normalized() * slid
        return add(body(0.2 + down, 0, lean=4, chest=chest, head=head, twist=10), step("L", 0.45, -0.7, 0, 0, 14), step("R", 0.5, 0.6, 0, 0, 20), sword(*fist, DOWN, False), hand("L", q.x, q.y, q.z, (1, 0.5, -0.5)), {"Mantle": (20, 0, -16), "Hem": (18, 0, -14), "Plume": (6, 0, -4)})
    c["FilmSheath"] = Clip(4.0, [(0, home(2.1), "s"), (0.3, home(2.1), "s"), (1.35, home(0.85), "s"), (1.62, home(0.85), "s"), (1.7, home(0.5, 0.05, 10, 18), "hit"), (2.2, home(0.5, 0.03, 8, 16), "s"), (4.0, home(0.5, 0, 4, 2), "s")],
                           beat=lambda t: {"Mantle": (5 * math.sin(t * 2.4), 0, 4 * math.sin(t * 1.9)), "Hem": (9 * math.sin(t * 2.4 - 0.8), 0, 6 * math.sin(t * 1.9 - 0.7)), "Plume": (5 * math.sin(t * 2.6), 0, 5 * math.sin(t * 2.0))})
    # Goes down on one knee and holds the sword out on both hands, head bowed
    low = add(knelt, body(-0.05, 0, chest=-8, head=-10))
    low.update(add(sword(-0.9, -1.45, 3.5, (0.9, -0.1, -0.3), False), hand("L", 0.6, -1.9, 3.3, (1, 0.4, -0.6))))
    gives = add(knelt, body(-0.05, 0, chest=-6, head=8))
    gives.update(add(sword(-1.35, -1.75, 3.75, (1, -0.02, 0.02), False), hand("L", 1.35, -1.8, 3.6, (1, 0.4, -0.6))))
    c["FilmOffer"] = Clip(4.0, [(0, home(0.5, 0, 4, 2), "s"), (0.2, home(0.5, 0, 4, 2), "s"), (1.1, low, "s"), (1.35, low, "s"), (2.3, gives, "s"), (4.0, add(gives, body(0, 0, head=4)), "s")])
    return c
