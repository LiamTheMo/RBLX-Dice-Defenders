"""Grand Magistrate: Gavel Fall, Verdict Seal, Scales, Iron Dock and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
The great gavel is skinned to Hand_R; AIMS points it (rest = straight up, head at the top, 5.6 below the fist to its foot). Right arm 2.3 long
from (1.25, 0, 6.7), left wrist rests at (2.1, -0.1, 4.5)."""
BLEND = "RB3_GrandMagistrate/RB3_GrandMagistrate.blend"
STEM, ANKLE, TOE = "../r2/grand_magistrate", 0.75, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
AIMS = {"Hand_R": Vector((0, 0, 1))}
FOLLOW = ("Hand_L",)


def robe(a):
    """Robe and sleeves stream back by a degrees."""
    return {"RobeB": (a, 0, 0), "Tab": (-a * 0.5, 0, 0), "Sleeve_L": (a, 0, 0), "Sleeve_R": (a, 0, 0)}


def gavel(x, y, z, d, pole=(1.0, 0.5, -0.3)):
    return armed("R", x, y, z, d, pole)


def CLIPS():
    rest, c = {}, {}
    stand = gavel(2.28, -0.7, 5.6, (0, 0, 1))  # its foot on the floor
    # Gavel Fall: shoulders the gavel, both hands, and lets it drop out of the sky on them
    heft = add(body(0.7, -0.2, lean=2, chest=-2, head=0, twist=-30), wide(0.5, 0.4), gavel(1.8, 0.3, 5.2, (0.35, 0.75, 0.6)), hand("L", -0.6, -1.6, 5.2, (1, -0.3, 0)), robe(6))
    high = add(body(-0.1, -0.5, lean=-6, chest=-20, head=-6, twist=-10), ft("L", 0.4, -0.7, 4), ft("R", 0.4, 0.6, 14), gavel(0.6, -0.3, 8.8, (-0.05, 0.75, 0.75), (1, 0.3, 0.2)), hand("L", 0.3, -0.7, 8.2, (1, 0.2, 0)), robe(4))
    fall = add(body(1.9, 0.9, lean=20, chest=26, head=-34, twist=6), ft("L", 0.6, 1.0, 28), ft("R", 0.6, -1.2), gavel(0.5, -2.2, 3.4, (0.0, -1, -0.28), (1, 0.4, 0.2)), hand("L", 0.4, -1.3, 3.9, (1, 0.3, 0)), robe(34))
    c["GavelFall"] = Clip(2.0, key(0, rest, 0.34, heft, "s", 0.5, heft, "s", 0.88, high, "s", 1.08, add(high, body(-0.03, -0.08, chest=-3)), "s", 1.2, fall, "hit", 1.29, add(fall, body(-0.12, chest=-3)), "out", 1.4, add(fall, body(0.05)), "s", 1.62, fall, "s", 2.0, rest, "s"),
                          [(1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.8")])
    # Verdict Seal: reads the charge off his open palm, then stamps it on the air
    read = add(body(0.1, 0, chest=6, head=18, twist=-10), stand, hand("L", 0.5, -1.9, 6.0, (1, 0, -0.5)), grip("L", -20), flat("L", -50))
    lift = add(body(0.1, -0.3, lean=-2, chest=-8, head=2, twist=20), ft("L", 0.3, 0.3), ft("R", 0.2, -0.1), stand, hand("L", 1.7, -0.5, 8.6, (1, 0.4, 0)), grip("L", 60), robe(6))
    stamp = add(body(0.7, 0.6, lean=6, chest=8, head=-8, twist=-24), ft("L", 0.4, -1.1), ft("R", 0.3, 0.3, 10), stand, hand("L", 0.4, -2.6, 5.6), grip("L", 60), flat("L", -60), robe(24))
    c["VerdictSeal"] = Clip(2.0, key(0, rest, 0.32, read, "s", 0.7, add(read, body(0, 0, head=4)), "s", 0.96, lift, "s", 1.08, lift, "s", 1.2, stamp, "hit", 1.3, add(stamp, body(0.05)), "out", 1.6, stamp, "s", 2.0, rest, "s"),
                            [(1.08, "windup_end"), (1.2, "impact:SlamLight")])
    # Scales: a 3 s channel: the gavel laid level across his hands like a balance; it tips one way, then the other, and drops
    level = add(body(0.4, 0, chest=2, head=8), wide(0.5), gavel(0.3, -2.0, 6.0, (-1, 0, 0), (1, -0.1, -0.3)), hand("L", 1.4, -1.9, 5.7), grip("L", -20), flat("L", -70), robe(4))
    tip = lambda k: add(level, body(0, 0, tilt=7 * k), {"aim_Hand_R": (0, 0, 0.32 * k), "hand_L": (0, 0, 0.5 * k)})
    rule = add(body(1.4, 0.4, lean=10, chest=14, head=-18), wide(0.7, 0.3), gavel(1.9, -1.5, 5.6, (0, 0, 1)), hand("L", 2.4, -1.4, 3.6), grip("L", -30), flat("L", 10), robe(30))
    c["ScalesOfLaw"] = Clip(3.8, key(0, rest, 0.45, level, "s", 0.8, level, "s", 1.35, tip(1), "s", 1.95, tip(-1), "s", 2.45, tip(0.7), "s", 2.7, level, "s", 2.88, add(level, body(-0.2, 0, chest=-6), {"hand_R": (0, 0, 0.6), "hand_L": (0, 0, 0.6)}), "s", 3.0, rule, "hit", 3.12, add(rule, body(0.08)), "out", 3.46, rule, "s", 3.8, rest, "s"),
                            [(2.88, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(1.9, 2.8, 0.9))
    # Iron Dock: three raps of the gavel's foot on the floor, and the fourth is the bars coming up
    raise_ = lambda h: add(body(0.0, 0, chest=-2, head=2), gavel(2.2, -0.9, 5.6 + h, (0, 0, 1)), hand("L", 1.7, 0.7, 4.7), grip("L", 40))
    rap = add(body(0.15, 0, chest=4, head=-2), gavel(2.2, -0.9, 5.6, (0, 0, 1)), hand("L", 1.7, 0.7, 4.7), grip("L", 40))
    big = add(body(-0.1, -0.2, chest=-12, head=-4), ft("L", 0.3, -0.2, 6), ft("R", 0.3, 0.2, 6), gavel(1.7, -1.1, 7.7, (0, 0, 1)), hand("L", 2.2, -0.6, 6.4), OPEN, robe(6))
    dock = add(body(1.0, 0.2, lean=6, chest=10, head=-12), wide(0.7, 0.2), gavel(1.9, -1.3, 5.6, (0, 0, 1)), hand("L", 2.6, -1.0, 6.9), grip("L", -40), flat("L", -40), robe(26))
    c["IronDock"] = Clip(2.3, key(0, rest, 0.18, raise_(0.7), "s", 0.28, rap, "hit", 0.46, raise_(0.7), "s", 0.56, rap, "hit", 0.74, raise_(0.8), "s", 0.84, rap, "hit", 1.24, big, "s", 1.38, add(big, body(-0.03)), "s", 1.5, dock, "hit", 1.6, add(dock, body(0.06)), "out", 1.94, dock, "s", 2.3, rest, "s"),
                         [(0.28, "rap"), (0.56, "rap"), (0.84, "rap"), (1.38, "windup_end"), (1.5, "impact:SlamHeavy:0.8")])
    # Entrance: walks into the light with his eyes shut, brings the gavel down once, and looks at them
    bow = add(body(0.2, 0, chest=8, head=22), stand, hand("L", 0.4, -1.4, 5.2, (1, -0.2, 0)))
    c["Entrance"] = Clip(2.2, key(0, add(bow, up(0.0)), 0.5, bow, "s", 0.9, big, "s", 1.02, big, "s", 1.14, dock, "hit", 1.26, add(dock, body(0.06)), "out", 1.7, dock, "s", 2.2, rest, "s"), [(1.14, "land:SlamHeavy:0.7")])
    turn = add(body(0.3, -0.2, chest=-10, head=-10, twist=-14), wide(0.4), gavel(2.1, -0.9, 7.2, (0.2, 0.1, 1)), hand("L", 2.6, -1.0, 6.2), OPEN, robe(20))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.3, bow, "s", 0.48, bow, "s", 0.64, turn, "back", 1.06, turn, "s", 1.4, rest, "s"), [(0.64, "roar")])
    preach = add(up(0.6), body(-0.1, -0.2, lean=-4, chest=-20, head=-24), air((0.2, 0.0, 0.1, 30), (0.2, 0.2, 0.2, 36)), gavel(2.0, -0.6, 8.2, (0.25, 0.15, 1)), hand("L", 2.6, -0.8, 7.8), OPEN, robe(16))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.34, add(bow, body(0.6, 0, chest=8)), "s", 0.58, add(bow, body(0.7, 0, chest=10)), "s", 0.74, preach, "back", 1.4, add(preach, up(0.25)), "s", 1.8, rest, "s"), [(0.74, "roar")], shake=(0.2, 0.74, 1.8))
    hit = add(body(0.4, -0.7, lean=-8, chest=-14, head=-18, twist=22), ft("L", 0.2, -0.2), ft("R", 0.3, 0.9), gavel(2.4, -0.4, 6.4, (0.5, 0.3, 1)), hand("L", 2.4, -1.2, 6.2), OPEN, robe(-16))
    lean = add(body(1.0, 0.3, lean=8, chest=18, head=4, twist=-6), wide(0.4, 0.3), gavel(1.7, -1.5, 5.6, (0, 0, 1)), hand("L", 0.9, -1.7, 5.4, (1, -0.2, 0)))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, lean, "s", 1.1, rest, "s"))
    # Death: leans on the gavel, sinks to one knee, nods: the verdict stands
    kneel = add(body(2.3, 0.1, lean=4, chest=14, head=12), step("L", 0.4, -1.1), step("R", 0.4, 1.3, 0.2, 60), gavel(1.6, -1.7, 5.6, (0, 0, 1)), hand("L", 1.2, -1.5, 3.4, (1, 0.2, 0)))
    c["Death"] = Clip(1.9, key(0, rest, 0.16, hit, "out", 0.5, lean, "s", 0.9, kneel, "s", 1.15, add(kneel, body(0, 0, head=-20)), "s", 1.45, add(kneel, body(0.05, 0, chest=6, head=16)), "s", 1.9, add(kneel, body(0.1, 0, chest=8, head=18)), "s"), [(0.9, "knee"), (1.45, "fall")])
    # Film clips (Play/DropFilms/S05): acting for the camera, slow, one thing at a time; no marks
    # Head bowed over the gavel; lifts it over his head in both hands; holds it; lets it fall; looks up at us
    waits = add(body(0.1, 0, chest=8, head=26), wide(0.35), stand, hand("L", 1.9, -0.4, 4.6), robe(2))
    takes = add(body(0.5, 0, lean=2, chest=6, head=8, twist=-16), wide(0.5, 0.2), gavel(1.5, -1.2, 5.2, (0.1, 0.1, 1)), hand("L", -0.2, -1.5, 4.4, (1, -0.2, 0)), robe(4))
    aloft = add(body(-0.15, -0.35, lean=-4, chest=-22, head=-8, twist=-4), wide(0.5, 0.3), gavel(0.55, -0.4, 9.0, (-0.02, 0.45, 0.9), (1, 0.3, 0.2)), hand("L", 0.35, -0.8, 8.3, (1, 0.2, 0)), robe(6))
    breath = add(aloft, body(-0.05, -0.1, chest=-4, head=-3))
    down_ = add(body(1.7, 0.8, lean=18, chest=26, head=-30, twist=4), ft("L", 0.6, 0.7, 24), ft("R", 0.6, -1.1), gavel(0.4, -2.2, 3.3, (0.0, -1, -0.26), (1, 0.4, 0.2)), hand("L", 0.35, -1.4, 3.8, (1, 0.3, 0)), robe(40))
    c["FilmKnock"] = Clip(4.2, key(0, waits, 0.5, waits, "s", 0.95, takes, "s", 1.75, aloft, "s", 2.4, breath, "s", 2.56, down_, "hit", 2.66, add(down_, body(-0.14, chest=-3)), "out", 2.8, add(down_, body(0.05), robe(-26)), "s", 3.3, add(down_, robe(-34)), "s", 4.2, add(down_, body(-0.1, 0, chest=-5, head=-4), robe(-36)), "s"))
    c["FilmRun"] = runner(lambda s: {**gavel(1.9, -0.5 - 0.5 * s, 6.0, (0.3, 0.8, 0.55)), **hand("L", 1.5 + 0.7 * (s > 0), -0.3 + 1.6 * s, 5.8 - 0.5 * s), **robe(44)}, lean=16)
    swing = add(up(2.2), body(0.1, 0.2, lean=6, chest=-12, head=-16, twist=-6), air((0.4, -0.7, 1.2, 36), (0.4, 0.8, 1.4, 60)), gavel(0.6, -0.7, 9.0, (-0.02, 0.5, 0.86), (1, 0.3, 0.2)), hand("L", 0.35, -1.0, 8.2, (1, 0.2, 0)), robe(-20))
    smash = add(up(2.0), body(0.3, 0.4, lean=22, chest=22, head=-34), air((0.4, 0.4, 1.3, 50), (0.4, 1.2, 1.5, 66)), gavel(0.4, -2.6, 5.4, (0, -0.8, -0.6), (1, 0.4, 0.2)), hand("L", 0.35, -1.8, 5.9, (1, 0.3, 0)), robe(36))
    c["FilmLeap"] = Clip(1.0, key(0, add(takes, body(0.8, 0, lean=10)), 0.34, swing, "out", 0.5, smash, "hit", 1.0, add(smash, body(0.05)), "s"))
    return c
