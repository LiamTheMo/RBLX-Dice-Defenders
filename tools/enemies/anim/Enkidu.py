"""Enkidu (Enkiru): Twin Fists, Wild Herd, Waking Mountain and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt. Both hands are free: boulders of clay
whose knuckles end 2.1 below the wrist. Arms 2.75 long from (1.1, 0, 6.62), wrists rest at (2.5, -0.2, 4.3). Slow hands, quick feet; the hair falls a beat behind."""
BLEND = "RB12_Enkidu/RB12_Enkidu.blend"
STEM, ANKLE, TOE = "../r3/enkidu", 0.95, 1.7
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def hair(back=0, out=0, front=0):
    """The mane thrown back / apart by degrees, the two front locks forward."""
    p = {}
    for s in "LR":
        k = side(s)
        p.update({f"Mane_{s}": (back, -k * out, 0), f"ManeB_{s}": (back * 0.6, -k * out * 0.6, 0), f"ManeC_{s}": (back * 0.5, -k * out * 0.5, 0), f"Lock_{s}": (-front, -k * out * 0.3, 0)})
    return p


def fists(x, y, z, e=(1.0, 0.5, -0.2)):
    return {**hand("L", x, y, z, e), **hand("R", x, y, z, e)}


def CLIPS():
    rest, c = {}, {}
    # Twin Fists: coils down, one bound into the air with both boulders over his head, and down with them: one for a row, one for a column
    coil = add(body(1.6, -0.2, lean=16, chest=16, head=-14), wide(0.4, 0.3), fists(2.3, 1.7, 4.2, (0.6, 1, 0.2)), hair(-4, 4))
    leap = add(up(2.6), body(-0.1, -0.2, lean=-10, chest=-22, head=-8), air((0.1, 0.3, 0.9, 50), (0.2, 0.9, 1.5, 65)), fists(1.35, -0.3, 9.1, (1, 0.5, 0.3)), hair(-20, 8))
    pound = add(body(2.1, 0.8, lean=32, chest=20, head=-60), ft("L", 0.9, -0.6), ft("R", 0.9, 1.4, 34), fists(2.1, -3.0, 2.1, (1, 0.2, 0.6)), hair(70, 26, 20))
    c["TwinFists"] = Clip(2.2, key(0, rest, 0.4, coil, "s", 0.72, add(coil, body(0.15)), "s", 1.02, leap, "out", 1.24, add(leap, up(0.15), body(0, 0, chest=-5)), "s", 1.4, pound, "hit", 1.5, add(pound, body(-0.12), hair(-10)), "out", 1.8, add(pound, hair(-40, -14, -10)), "s", 2.2, rest, "s"),
                          [(1.24, "windup_end"), (1.4, "impact:SlamHeavy")])
    # Wild Herd: kneels and lays both hands on the earth as if on an animal's back, listens, and lets them run
    lay = add(body(2.3, 0.3, lean=22, chest=18, head=10), ft("L", 0.5, -1.2), step("R", 0.3, 1.3, 0.3, 62), fists(1.2, -2.5, 2.3, (1, 0.3, 0.4)), hair(-12, 6, 10))
    free = add(body(0.6, 0.6, lean=8, chest=-12, head=-16), ft("L", 0.6, -1.2), ft("R", 0.5, 1.0, 26), hand("L", 2.7, -1.9, 7.4, (1, 0.2, -0.3)), hand("R", 2.7, -1.9, 7.4, (1, 0.2, -0.3)), hair(44, 22))
    c["WildHerd"] = Clip(2.1, key(0, rest, 0.44, lay, "s", 0.8, add(lay, body(0.1, 0, head=8)), "s", 1.12, add(lay, body(0.16, 0, chest=5, head=2)), "s", 1.3, free, "hit", 1.42, add(free, body(-0.05), hair(-8)), "out", 1.74, add(free, hair(-24, -8)), "s", 2.1, rest, "s"),
                         [(1.12, "windup_end"), (1.3, "impact:SlamLight")])
    # Waking Mountain: digs both arms into the ground, strains, and lifts the land by its shoulders
    dig = add(body(2.2, 0.5, lean=32, chest=20, head=-40), wide(0.7, 0.2), fists(2.0, -2.6, 1.7, (1, 0.2, 0.5)), hair(-4, 14, 16))
    heave = add(body(-0.1, -0.3, lean=-8, chest=-22, head=-24), wide(0.7, 0.2), fists(2.7, -1.0, 8.2, (1, 0.3, -0.3)), hair(-14, 30))
    c["WakingMountain"] = Clip(2.3, key(0, rest, 0.4, dig, "s", 0.7, add(dig, body(-0.25, -0.1, chest=-4)), "s", 0.96, add(dig, body(0.1)), "s", 1.3, add(dig, body(-0.5, -0.2, chest=-8, head=-6)), "s", 1.5, heave, "hit", 1.62, add(heave, body(-0.05), hair(10, 4)), "out", 1.96, add(heave, body(0.1), hair(18, -12)), "s", 2.3, rest, "s"),
                               [(1.3, "windup_end"), (1.5, "impact:SlamHeavy:0.8")])
    # Entrance: a fist breaks out of the ground, takes hold of the land, and he pulls himself up into the light
    reach = add(body(0.2, 0, chest=-8, head=-26), air((-0.1, 0.2, 0.0, 40), (-0.1, 0.4, 0.2, 50)), hand("R", 0.9, -0.3, 9.4, (1, 0.4, 0.2)), hand("L", 2.3, 0.4, 4.4), hair(-6))
    pull = add(body(0.6, 0.2, lean=10, chest=14, head=6), air((0.1, 0.5, 0.6, 50), (0.1, 0.8, 0.8, 60)), fists(2.5, -1.7, 6.0, (1, 0.6, 0.2)), hair(-20))
    risen = add(body(1.9, 0.4, lean=26, chest=18, head=-40), wide(0.6, 0.2), fists(2.2, -2.4, 2.4, (1, 0.3, 0.5)), hair(54, 20, 14))
    calm = add(body(-0.05, 0, lean=-3, chest=-10, head=-16), fists(2.6, -0.5, 4.5), hair(4, 6))
    c["Entrance"] = Clip(2.4, key(0, add(up(-13), reach), 0.26, add(up(-10.2), reach), "out", 0.62, add(up(-10.0), reach, body(0, 0, tilt=3)), "s", 0.86, add(up(-7.4), pull), "s", 1.12, add(up(1.2), pull), "out", 1.32, risen, "hit", 1.46, add(risen, body(-0.1), hair(-14)), "out", 1.84, calm, "s", 2.08, add(calm, body(0, 0, head=-3)), "s", 2.4, rest, "s"),
                         [(1.32, "land:SlamHeavy:0.8")])
    # Phase 2: knocks the two boulders together; phase 3: beats the ground and the hair stands up round him
    apart = add(body(0.7, 0, lean=6, chest=-8, head=-6), wide(0.4, 0.2), fists(3.2, -0.9, 6.3, (1, 0.8, 0)), hair(6, 8))
    clash = add(body(0.6, 0.2, lean=8, chest=12, head=-12), wide(0.4, 0.2), fists(1.5, -1.9, 6.0, (1, 0.7, 0)), hair(24, 20))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.38, apart, "s", 0.52, add(apart, fists(3.4, -0.7, 6.5, (1, 0.8, 0))), "s", 0.64, clash, "hit", 0.76, add(clash, body(-0.05), hair(-4, 6)), "out", 1.06, add(clash, hair(-10, -8)), "s", 1.4, rest, "s"), [(0.64, "roar")], shake=(0.62, 1.0, 1.4))
    wrath = add(body(1.4, 0.2, lean=14, chest=-6, head=-30), wide(0.9, 0.3), fists(3.1, -1.5, 3.2, (1, 0.4, 0.3)), hair(66, 44, 30))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.4, add(leap, up(-1.6)), "s", 0.62, add(leap, up(-1.5), body(0, 0, chest=-5)), "s", 0.76, pound, "hit", 1.06, wrath, "back", 1.42, add(wrath, hair(8, 6)), "s", 1.8, rest, "s"), [(0.76, "roar")], shake=(0.2, 0.76, 1.8))
    hit = add(body(0.5, -0.8, lean=-10, chest=-14, head=-16, twist=-20), ft("L", 0.3, 0.8), ft("R", 0.4, -0.2), hand("L", 3.1, -1.2, 5.6), hand("R", 2.9, 0.6, 5.0), hair(-26, 10))
    bow = add(body(1.4, 0.4, lean=16, chest=18, head=6), wide(0.4, 0.3), hand("L", 1.7, -2.2, 3.4), hand("R", 2.4, -1.5, 3.2), hair(14, 4, 8))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, bow, "s", 1.1, rest, "s"))
    # Death: goes down on his knees, takes the earth in both arms and lays his head on it. Clay again.
    kneel = add(body(2.6, 0.2, lean=14, chest=14, head=8), step("L", 0.2, 1.3, 0.3, 62), step("R", 0.2, 1.3, 0.3, 62), fists(1.9, -2.1, 2.6, (1, 0.4, 0.4)), hair(-6, 10, 8))
    earth = add(body(2.9, 0.5, lean=38, chest=26, head=18), step("L", 0.2, 1.3, 0.3, 62), step("R", 0.2, 1.3, 0.3, 62), fists(1.3, -3.2, 1.9, (1, 0.2, 0.5)), hair(-18, 26, -20))
    c["Death"] = Clip(2.0, key(0, rest, 0.16, hit, "out", 0.52, bow, "s", 0.8, add(rest, body(0.3, 0, chest=-8, head=-24), fists(2.6, -0.8, 5.0), hair(4, 4)), "s", 1.08, kneel, "hit", 1.32, add(kneel, body(0, 0, head=-8)), "s", 1.66, earth, "s", 2.0, add(earth, body(0.1, 0, head=4)), "s"),
                      [(1.08, "knee"), (1.66, "fall")])
    # His film (Play/DropFilms/S10): acting for the camera, slow, one thing at a time; no marks. The hair never stands still
    air_ = lambda k: lambda t: {n + "_" + q: (k * w * math.sin(2.3 * t - d + (q == "R") * 0.6), 0.6 * k * w * math.sin(1.7 * t - d), 0) for q in "LR" for n, w, d in (("Mane", 1, 0), ("ManeB", 1.5, 0.7), ("ManeC", 2, 1.4), ("Lock", -1.4, 0.4))}
    # Pushes himself up out of the earth with both fists, stands with his head bowed, turns his face up to the rain, looks at the hands he has
    under = lambda z, lean, head: add(up(z), body(0.4 + 0.25 * (z + 5.5), 0.2, lean=lean, chest=16, head=head), wide(0.3, 0.2), fists(2.6, -1.5, 1.7 - z, (1, 0.7, 0.2)), hair(-6, 8, 6))
    crouch = add(body(1.9, 0.4, lean=26, chest=18, head=16), wide(0.4, 0.3), fists(2.4, -1.8, 2.4, (1, 0.5, 0.3)), hair(-8, 12, 16))
    bowed = add(body(-0.02, 0, lean=3, chest=8, head=24), wide(0.2, 0.1), fists(2.55, -0.5, 4.35), hair(-4, 6, 14))
    rain = add(body(-0.05, 0, lean=-3, chest=-12, head=-26), wide(0.2, 0.1), fists(2.65, -0.2, 4.5, (1, 0.6, 0)), hair(24, 8, -22))
    looks = add(body(0.05, 0, lean=2, chest=6, head=20), wide(0.2, 0.1), fists(1.75, -2.3, 5.5, (1, 0.3, -0.5)), hair(-2, 6, 8))
    c["FilmWake"] = Clip(4.6, key(0, under(-5.5, 10, 20), 0.35, under(-5.5, 12, 22), "s", 1.15, under(-2.6, 18, 18), "s", 1.75, crouch, "s", 2.05, add(crouch, body(0.05, 0, head=4)), "s", 2.8, bowed, "s", 3.05, bowed, "s", 3.7, rain, "s", 4.6, add(rain, body(-0.02, 0, chest=-2, head=-3)), "s"), beat=air_(2.5))
    # Kneels, lays both hands on the earth, listens; it answers, he looks up and stands with open arms
    c["FilmTouch"] = Clip(4.6, key(0, looks, 0.4, looks, "s", 1.5, lay, "s", 2.0, add(lay, body(0.08, 0, head=8)), "s", 2.5, add(lay, body(0.08, 0, head=6)), "s", 3.0, add(lay, body(0.02, 0, chest=-6, head=-26)), "s", 3.9, add(free, hair(-20, -8)), "s", 4.6, add(free, body(-0.05, 0, head=-4), hair(-24, -10)), "s"), beat=air_(4))
    # Runs with them: low, long steps, the fists swing, the hair flies
    c["FilmRun"] = runner(lambda q: {**hand("R", 2.5, 0.2 - 2.2 * q, 5.3 + 0.5 * abs(q), (1, 0.7, 0)), **hand("L", 2.5, 0.2 + 2.2 * q, 5.3 + 0.5 * abs(q), (1, 0.7, 0)), **hair(52 + 6 * q, 8, -20)}, 0.6, 1.8, 20)
    # Stands before the king, breathes, draws his fist back
    meets = add(body(0.05, 0, lean=0, chest=-4, head=2), wide(0.35, 0.1), fists(2.7, -0.5, 4.5, (1, 0.6, 0)), hair(16, 6))
    draws = add(body(1.2, 0.1, lean=14, chest=10, head=-14, twist=-26), ft("L", 0.5, -1.3), ft("R", 0.5, 1.4, 26), hand("R", 2.5, 1.6, 5.0, (1, 1, 0.2)), hand("L", 1.9, -2.2, 5.4, (1, 0.3, -0.2)), hair(20, 6))
    c["FilmMeet"] = Clip(3.4, key(0, meets, 1.0, add(meets, body(-0.06, 0, chest=-3)), "s", 1.9, meets, "s", 2.7, draws, "s", 3.4, add(draws, body(0.12, 0, twist=-4)), "s"), beat=air_(6))
    # One bound, one blow; it is caught, and he does not give way either
    flies = add(up(1.6), body(0.0, -0.1, lean=20, chest=-8, head=-20, twist=-30), air((0.2, -0.9, 0.7, 20), (0.2, 1.7, 1.2, 62)), hand("R", 2.3, 1.5, 7.2, (1, 1, 0.2)), hand("L", 2.0, -2.2, 6.0, (1, 0.3, 0)), hair(58, 14))
    blow = add(body(0.9, -0.5, lean=20, chest=8, head=-26, twist=34), ft("L", 0.5, 1.5, 34), ft("R", 0.5, -1.7), hand("R", 0.7, -3.3, 8.2, (1, 0.5, -0.4)), hand("L", 2.8, 1.5, 4.7, (1, 0.8, 0)), hair(-8, 24, 10))
    push = add(blow, body(0.1, -0.15, lean=2), hair(44, 6, -12))
    c["FilmBlow"] = Clip(3.8, key(0, draws, 0.12, add(draws, body(0.2)), "s", 0.45, flies, "out", 0.62, add(flies, up(-0.3)), "s", 0.76, blow, "hit", 1.0, push, "out", 2.2, add(push, body(0.04, -0.05)), "s", 3.8, add(push, body(0.04, -0.05, head=-2)), "s"), beat=air_(5))
    # Nobody wins: he looks at the flower, then at the king, and lets the fist sink
    eased = add(body(0.3, 0, lean=4, chest=2, head=-6, twist=14), ft("L", 0.4, 0.8, 8), ft("R", 0.4, -0.8), hand("R", 1.3, -2.7, 6.0, (1, 0.5, -0.2)), hand("L", 2.6, 0.2, 4.6), hair(8, 6))
    look = lambda right, down: {HEAD: (down, 0, -right), "Lock_R": (-10, 0, 0)}
    c["FilmPeace"] = Clip(3.4, key(0, push, 0.4, push, "s", 1.0, add(push, body(-0.4, 0.2, lean=-6), look(38, 8)), "s", 1.8, add(push, body(-0.45, 0.2, lean=-8), look(40, 4)), "s", 2.7, add(eased, look(22, 2)), "s", 3.4, add(eased, body(-0.03, 0), look(24, -2)), "s"), beat=air_(3))
    return c
