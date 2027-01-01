"""King Gilga: Rampart, Royal Armory (CedarAxe), City Gate and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt. The axe is skinned to Hand_R; AIMS points it
(rest = straight up, blade 3.3 above the fist with its edge forward, foot 6.7 below; roll_Hand_R turns the blade round the shaft).
Right arm 2.7 long from (1.5, 0, 8.1), left wrist rests at (2.62, -0.25, 5.3)."""
BLEND = "RB10_Gilgamesh/RB10_Gilgamesh.blend"
STEM, ANKLE, TOE = "../r3/gilgamesh", 0.8, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
AIMS = {"Hand_R": Vector((0, 0, 1))}
FOLLOW = ("Hand_L",)


def cape(a):
    return {"Cape": (a, 0, 0), "CapeB": (a * 0.6, 0, 0)}


# The spots in CLIPS were found on a man whose legs were 1.35 shorter: hands above the knee go up with his shoulders, knees bend deeper.
_hand, _armed, _body = hand, armed, body


def fit(z):
    return z + 1.35 * min(1, max(0, (z - 1.5) / 3.85))


def hand(s, x, y, z, *e):
    return _hand(s, x, y, fit(z), *e)


def body(drop=0, fwd=0, **k):
    return _body(drop * 1.25, fwd * 1.1, **k)


def ax(x, y, z, d, e=(1.0, 0.5, -0.3), roll=90):
    """The axe: fist at an absolute spot, shaft along d (toward the blade), roll 90 = edge forward, 0 = away from him."""
    return {**_armed("R", x, y, fit(z), d, e), "roll_Hand_R": (roll - 90, 0, 0)}


def CLIPS():
    rest, c = {}, {}
    # Rampart: lifts the axe over his head in both hands and brings it down once: the golden chains answer
    gather = add(body(0.9, -0.1, lean=6, chest=8, head=-6, twist=-20), wide(0.6, 0.4), ax(2.6, -0.6, 4.6, (0.35, 0.45, 0.85), roll=60), hand("L", 1.4, -1.7, 4.2, (1, 0, -0.2)), cape(6))
    high = add(body(-0.15, -0.5, lean=-8, chest=-20, head=-6), ft("L", 0.5, -0.9), ft("R", 0.5, 0.9, 16), ax(0.55, -0.7, 9.3, (0.05, 0.75, 0.66), (1, 0.2, 0.2), roll=90), hand("L", 0.35, -1.1, 8.6, (1, 0.1, 0.2)), cape(-8))
    chop = add(body(2.0, 0.9, lean=30, chest=22, head=-34), ft("L", 0.8, -1.5), ft("R", 0.7, 1.1, 30), ax(0.55, -3.0, 3.1, (0.03, -0.9, -0.42), (1, 0, 0.3), roll=90), hand("L", 0.5, -2.2, 3.5, (1, 0, 0.3)), cape(40))
    c["Rampart"] = Clip(2.2, key(0, rest, 0.34, gather, "s", 0.86, high, "s", 1.24, add(high, body(-0.05, -0.12, chest=-4)), "s", 1.4, chop, "hit", 1.5, add(chop, body(-0.1)), "out", 1.8, chop, "s", 2.2, rest, "s"),
                        [(1.24, "windup_end"), (1.4, "impact:SlamHeavy")])
    # Royal Armory (id CedarAxe): he does not lift a weapon for this. Chin up, the axe stays planted, the open left hand rises beside his shoulder; then two fingers
    # of a gesture forward and everything behind him flies
    proud = add(body(-0.1, 0, lean=-3, chest=-14, head=-6, twist=-10), wide(0.5, 0.2), ax(3.0, -0.8, 5.3, (0.05, 0, 1)), cape(14))
    calls = aimed(add(proud, hand("L", 3.75, -0.7, 6.9, (0.8, 0.5, -0.8)), OPEN), (0.8, -0.5, 0.5), (0, -0.2, 1))
    sends = aimed(add(body(0.35, 0.35, lean=5, chest=-4, head=-4, twist=22), wide(0.6, 0.7), ax(3.0, -0.5, 5.1, (0.08, 0.05, 1)), hand("L", 1.7, -3.4, 6.7, (1, 0.3, -0.3)), OPEN, cape(44)), (-0.1, -1, -0.1), (0.1, 0, -1))
    c["CedarAxe"] = Clip(2.1, key(0, rest, 0.5, calls, "s", 0.9, add(calls, body(-0.05, 0, chest=-3, head=-3)), "s", 1.16, add(calls, body(0, -0.1, chest=-5, head=-4, twist=-5)), "s", 1.3, sends, "hit", 1.42, add(sends, body(-0.05)), "out", 1.76, sends, "s", 2.1, rest, "s"),
                         [(1.16, "windup_end"), (1.3, "impact:SlamHeavy:0.8")])
    # City Gate: plants the axe and raises his open left hand; what he lifts is his royal vault
    plant = add(body(0.9, 0.2, lean=10, chest=10, head=-14), wide(0.8, 0.3), ax(2.7, -1.3, 5.25, (0.05, 0, 1)), hand("L", 1.2, -2.6, 2.6, (1, 0, -0.2)), OPEN, cape(6))
    raise_ = add(body(-0.1, -0.2, lean=-6, chest=-16, head=-10), wide(0.8, 0.3), ax(2.9, -1.2, 5.6, (0.12, 0, 1)), hand("L", 2.5, -2.0, 9.0, (1, 0.2, 0)), OPEN, cape(24))
    c["CityGate"] = Clip(2.3, key(0, rest, 0.4, plant, "s", 0.9, add(plant, body(0.2)), "s", 1.36, add(plant, body(0.25)), "s", 1.5, raise_, "hit", 1.62, add(raise_, body(0.06)), "out", 1.98, raise_, "s", 2.3, rest, "s"),
                         [(1.36, "windup_end"), (1.5, "impact:SlamHeavy:0.9")])
    # Entrance: he is already standing there, both hands on the axe; looks up, sets it down once
    wait = add(body(0.15, 0, chest=8, head=24), wide(0.5), ax(0.35, -2.1, 5.3, (0, 0, 1), (1, 0.1, 0)), hand("L", 0.3, -2.15, 6.2, (1, 0.1, 0)))
    up_ = add(body(0.0, 0, chest=-8, head=-6), wide(0.5), ax(2.8, -1.4, 6.6, (0, 0, 1)), hand("L", 2.9, -0.8, 5.0), FIST)
    down = add(body(0.5, 0, chest=2, head=-6), wide(0.6, 0.1), ax(2.9, -1.4, 5.25, (0, 0, 1)), hand("L", 3.1, -0.5, 5.0), FIST, cape(28))
    c["Entrance"] = Clip(2.4, key(0, wait, 0.7, wait, "s", 1.15, up_, "s", 1.28, add(up_, body(-0.05)), "s", 1.4, down, "hit", 1.52, add(down, body(0.06)), "out", 1.95, down, "s", 2.4, rest, "s"), [(1.4, "land:SlamHeavy:0.8")])
    coil = add(body(0.7, 0, lean=6, chest=16, head=16), wide(0.6, 0.2), ax(1.8, -1.8, 5.2, (0, 0, 1)), hand("L", 1.0, -1.9, 4.6, (1, -0.1, 0)), FIST)
    roar = add(body(0.2, 0, lean=-4, chest=-20, head=-18), wide(0.8, 0.2), ax(3.3, -0.8, 8.3, (0.35, 0.05, 0.95), (1, 0.4, 0)), hand("L", 3.7, -0.8, 6.8), FIST, cape(36))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.3, coil, "s", 0.46, add(coil, body(0.08)), "s", 0.64, roar, "back", 1.08, roar, "s", 1.4, rest, "s"), [(0.64, "roar")], shake=(0.62, 1.1, 1.4))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.36, coil, "s", 0.6, add(coil, body(0.25, 0, chest=6)), "s", 0.76, add(roar, body(-0.1, 0, chest=-6)), "back", 1.4, add(roar, body(-0.1, 0, chest=-8)), "s", 1.8, rest, "s"), [(0.76, "roar")], shake=(0.2, 1.4, 1.8))
    hit = add(body(0.4, -0.7, lean=-8, chest=-14, head=-16, twist=20), ft("L", 0.3, -0.2), ft("R", 0.4, 0.9), ax(3.2, -0.4, 6.0, (0.4, 0.3, 1)), hand("L", 3.3, -1.2, 6.0), OPEN, cape(-12))
    lean_ = add(body(0.9, 0.3, lean=10, chest=18, head=6), wide(0.6, 0.3), ax(2.0, -1.9, 5.3, (0, 0, 1)), hand("L", 1.1, -1.9, 4.7, (1, -0.2, 0)), cape(4))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, lean_, "s", 1.1, rest, "s"))
    # Death: a king does not fall. One knee, the axe upright before him, the head goes down last
    kneel = add(body(2.4, 0.1, lean=2, chest=10, head=0), step("L", 0.6, -1.2), step("R", 0.5, 1.3, 0.2, 60), ax(0.35, -2.5, 5.3, (0, 0, 1), (1, 0.1, 0)), hand("L", 0.35, -2.5, 4.4, (1, 0.1, 0)), cape(6))
    c["Death"] = Clip(2.0, key(0, rest, 0.16, hit, "out", 0.5, lean_, "s", 0.95, kneel, "hit", 1.2, add(kneel, body(0, 0, head=-12)), "s", 1.62, add(kneel, body(0.06, 0, chest=12, head=30)), "s", 2.0, add(kneel, body(0.08, 0, chest=13, head=32)), "s"), [(0.95, "knee"), (1.62, "fall")])
    # Film clips (Play/DropFilms/S08 and S10): acting for the camera, slow, one thing at a time; no marks
    wind_ = lambda k: lambda t: {"Cape": (k * math.sin(t * 2.6), 0, 0.7 * k * math.sin(t * 2.1)), "CapeB": (1.6 * k * math.sin(t * 2.6 - 0.8), 0, k * math.sin(t * 2.1 - 0.7))}
    # On his throne ("The King Stands Up"): the seat is 2.4 high from where his feet stand, its arms are 4.8 high at x = 3.05. The right fist keeps the axe
    # upright beside the throne, the left hand acts
    seat = add(_body(2.3, -1.15, lean=-14, chest=4, head=-2, tilt=5), step("L", 0.55, -2.6, 0, 0, 14), step("R", 0.4, -1.5, 0, 0, 10), _armed("R", 4.35, -1.25, 5.55, (0.03, 0.02, 1), (1, 0.8, 0.2)), cape(-60))
    # the forearm lies across the arm of the throne, the hand hangs over its outer side, the cup in its fingers
    cup_ = aimed(add(seat, _hand("L", 4.3, -2.0, 6.05, (1, 0.7, -0.2)), grip("L", 20)), (0.45, -0.75, -0.5), (0, 0.35, -1))
    drop = aimed(add(seat, _hand("L", 4.35, -2.15, 6.15, (1, 0.7, -0.2)), grip("L", -40)), (0.45, -0.9, -0.1), (0, 0.1, -1))
    c["FilmSit"] = Clip(8.6, key(0, cup_, 2.2, add(cup_, body(-0.03, 0, chest=-2, head=-2)), "s", 4.4, cup_, "s", 5.6, add(cup_, body(0, 0, chest=1, head=-6, twist=6)), "s", 7.0, add(cup_, body(-0.05, 0, chest=-5, head=-9, twist=6)), "s",
                                  8.2, add(cup_, body(0.04, 0, chest=3, head=5)), "s", 8.6, add(cup_, body(0.04, 0, chest=3, head=5)), "s"), beat=wind_(0))
    c["FilmLetGo"] = Clip(3.4, key(0, add(cup_, body(0.04, 0, chest=3, head=5)), 0.25, cup_, "s", 0.6, drop, "s", 1.6, drop, "s", 3.4, add(drop, body(0, 0, chest=2, head=4)), "s"), beat=wind_(0))
    # cheek on his fist
    chin = aimed(add(_body(2.3, -1.0, lean=-8, chest=14, head=2, tilt=14, twist=8), step("L", 0.55, -2.6, 0, 0, 14), step("R", 0.4, -1.5, 0, 0, 10), _armed("R", 4.35, -1.25, 5.55, (0.03, 0.02, 1), (1, 0.8, 0.2)), cape(-60),
                     _hand("L", 1.95, -0.75, 6.15, (0.8, -0.3, -1)), grip("L", 70)), (-0.3, -0.05, 1), (-1, 0.25, -0.2))
    c["FilmBored"] = Clip(5.0, key(0, chin, 2.4, add(chin, body(0.03, 0, chest=2, head=1)), "s", 5.0, chin, "s"), beat=wind_(0))
    # one hand off his cheek, a moment, and it falls
    waits = aimed(add(seat, body(0, 0, chest=6, head=4), _hand("L", 3.35, -1.7, 7.0, (1, 0.2, -0.8)), grip("L", -40)), (0.1, -0.35, 1), (-0.1, -1, -0.35))
    falls = aimed(add(seat, body(0, 0, chest=8, head=2, twist=8), _hand("L", 2.9, -2.7, 6.0, (1, 0.3, -0.6)), grip("L", -40)), (0.0, -1, -0.12), (0, 0.1, -1))
    c["FilmFinger"] = Clip(2.2, key(0, chin, 0.2, chin, "s", 0.75, waits, "s", 1.05, add(waits, body(0, 0, chest=-1)), "s", 1.22, falls, "hit", 1.4, add(falls, body(-0.02)), "out", 2.2, falls, "s"), beat=wind_(0))
    # a fist as big as a house stops over him: he does not get up for that, he only looks
    c["FilmUnmoved"] = Clip(4.6, key(0, chin, 0.5, chin, "s", 0.62, add(chin, body(0.12, 0, chest=3, head=2)), "hit", 1.1, chin, "s", 2.4, chin, "s", 3.1, add(chin, body(0, 0, chest=-3, head=-22)), "s", 4.6, add(chin, body(0, 0, chest=-3, head=-23)), "s"), beat=wind_(3))
    # he stands up, reaches into the air beside him and draws the blade out of it
    grips = lambda pose, d, palm: aimed(add(pose, grip("L", 62)), tuple(Vector(d).cross(Vector(palm))), palm)
    out = {"root": (0, -2.9, 0)}  # he stands on the step before the seat
    stood = add(out, body(0.05, 0, chest=-4, head=2), wide(0.45, 0.25), ax(3.0, -0.9, 5.25, (0.03, 0, 1)), cape(16))
    push = add(_body(1.5, 0.55, lean=24, chest=10, head=-20), step("L", 0.5, -1.3), step("R", 0.35, -0.7), ax(3.6, -1.5, 4.9, (0.04, 0.02, 1)), _hand("L", 3.1, -1.6, 5.3, (1, 0.6, 0.2)), FIST, cape(-20))
    reach_ = grips(add(stood, body(0, 0, twist=22, head=2), hand("L", 4.1, -1.0, 6.3, (0.8, 0.7, -0.4))), (1, -0.1, 0.05), (0, -0.6, 0.8))
    drawn = grips(add(stood, body(0.05, 0, twist=6, chest=-3), hand("L", 0.9, -2.8, 4.7, (1, 0.3, -0.4))), (1, -0.12, -0.02), (0, -0.2, 1))  # low: the blade must not hide his face
    raised = grips(add(stood, body(-0.05, 0, chest=-8, head=-4), hand("L", 3.0, -1.3, 7.6, (1, 0.5, -0.4)), cape(30)), (0.12, -0.12, 1), (-0.5, -1, 0))
    c["FilmRise"] = Clip(5.2, key(0, add(chin, body(0, 0, chest=-3, head=-23)), 0.35, seat, "s", 0.95, push, "s", 1.6, stood, "s", 1.9, stood, "s", 2.4, reach_, "s", 2.75, reach_, "s", 3.45, drawn, "s", 3.6, drawn, "s", 4.25, raised, "s", 5.2, add(raised, body(-0.04, 0, chest=-2)), "s"), beat=wind_(6))
    # one breath with the blade behind him, one swing
    over = grips(add(stood, body(0.35, -0.3, lean=-6, chest=-14, head=4, twist=34), ft("L", 0.3, 0.8, 20), ft("R", 0.4, -0.7), hand("L", 2.4, 0.5, 9.4, (1, 0.1, 0.2)), cape(20)), (0.35, 0.75, 0.55), (-0.6, -0.4, 0.6))
    cut_ = grips(add(out, body(1.0, 0.7, lean=14, chest=12, head=-16, twist=-24), ft("L", 0.6, -1.5), ft("R", 0.6, 0.9, 22), ax(3.3, -0.9, 5.0, (0.1, 0.05, 1)), hand("L", 1.4, -3.5, 6.1, (1, 0.3, -0.4)), cape(50)), (-0.12, -1, 0.05), (-1, 0, 0))
    c["FilmSwing"] = Clip(3.8, key(0, raised, 0.6, over, "s", 0.95, add(over, body(0.03, 0, chest=-1)), "s", 1.08, cut_, "hit", 1.3, add(cut_, body(-0.05)), "out", 3.0, cut_, "s", 3.8, add(cut_, body(-0.1)), "s"), beat=wind_(7))
    # sits as before; the open hand waits, the cup drops into it, he looks at whoever is watching
    open_ = aimed(add(seat, _hand("L", 4.2, -2.3, 6.2, (1, 0.6, -0.2)), grip("L", -20)), (0.1, -1, 0.1), (0, 0.15, 1))
    has = aimed(add(seat, body(0.03), _hand("L", 4.2, -2.3, 6.0, (1, 0.6, -0.2)), grip("L", 34)), (0.1, -1, 0.1), (0, 0.15, 1))
    c["FilmCatch"] = Clip(5.6, key(0, open_, 1.0, open_, "s", 1.1, has, "hit", 1.3, add(has, body(-0.02)), "out", 1.7, has, "s", 2.3, add(has, body(0, 0, chest=6, head=8)), "s", 5.6, add(has, body(0, 0, chest=5, head=7)), "s"), beat=wind_(0))
    # He lifts one hand, palm out, and does not move again
    calm = add(body(0.0, 0, chest=-4, head=2), wide(0.5, 0.2), ax(3.0, -0.9, 5.25, (0.02, 0, 1)), hand("L", 2.7, -0.3, 4.3), cape(20))
    lift = aimed(add(body(0.15, 0.1, chest=-4, head=0, twist=-10), wide(0.6, 0.4), ax(3.0, -0.9, 5.2, (0.04, 0, 1)), hand("L", 2.0, -2.0, 6.2, (1, 0.4, -0.5)), OPEN, cape(30)), (-0.15, -0.5, 1), (0, -1, -0.3))
    palm_ = aimed(add(body(0.3, 0.2, lean=2, chest=-2, head=-2, twist=-14), wide(0.7, 0.6), ax(3.0, -0.8, 5.1, (0.06, 0.05, 1)), hand("L", 1.5, -3.2, 7.2, (1, 0.3, -0.4)), grip("L", -78), cape(38)), (-0.1, -0.12, 1), (0, -1, 0))
    c["FilmPalm"] = Clip(3.2, key(0, calm, 0.8, calm, "s", 1.5, lift, "s", 2.3, palm_, "s", 3.2, palm_, "s"), beat=wind_(7))
    # The blow: it pushes him back into his heels and no further
    takes = aimed(add(body(1.0, -0.5, lean=8, chest=10, head=-12, twist=-18), ft("L", 0.7, -1.4), ft("R", 0.8, 1.6, 24, 16), ax(3.2, -0.3, 4.9, (0.16, 0.1, 1)), hand("L", 1.4, -2.7, 6.3, (1, 0.4, -0.3)), grip("L", -78), cape(64)), (-0.1, -0.1, 1), (0, -1, 0))
    c["FilmHold"] = Clip(4.2, key(0, palm_, 0.6, palm_, "s", 0.68, takes, "hit", 0.95, add(takes, body(-0.1, 0.1)), "out", 1.7, add(takes, body(-0.05, 0.1)), "s", 2.7, add(palm_, body(0, 0, head=-8)), "s", 4.2, add(palm_, body(0, 0, head=-14)), "s"), beat=wind_(7))
    return c
