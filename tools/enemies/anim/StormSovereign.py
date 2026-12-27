"""Storm Sovereign: Sky Spear, Charge Marks, Thunder Beast, Storm Anchor and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
The crooked staff is skinned to Hand_R; AIMS points it (rest = straight up, prongs at the top, 5.5 below the fist to its foot). Right arm 2.2 long
from (1.15, 0, 6.55), left wrist rests at (2.1, -0.1, 4.2)."""
BLEND = "RB4_StormSovereign/RB4_StormSovereign.blend"
STEM, ANKLE, TOE = "../r2/storm_sovereign", 0.6, 1.3
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
AIMS = {"Hand_R": Vector((0, 0, 1))}
FOLLOW = ("Hand_L",)


def cloth(a, b=0):
    return {"CoatB": (a, 0, 0), "Coat_L": (a * 0.4, -b, 0), "Coat_R": (a * 0.4, b, 0), "SashA": (-a * 0.7, 0, 0), "HairB": (a * 0.5, 0, 0)}


def staff(x, y, z, d, pole=(1.0, 0.5, -0.3)):
    return armed("R", x, y, z, d, pole)


def CLIPS():
    rest, c = {}, {}
    # Sky Spear: twirls the staff, points it at the clouds, and drags the bolt down
    twirl = lambda q: add(body(0.6, 0, chest=2, head=-4, twist=-16), wide(0.6, 0.3), staff(2.2, -1.1, 6.4, (0.25, -math.sin(q), math.cos(q))), hand("L", 2.3, -0.8, 4.6), cloth(8, 4))
    call = add(body(-0.1, -0.3, lean=-4, chest=-20, head=-26, twist=-8), ft("L", 0.4, -0.4, 6), ft("R", 0.4, 0.5, 14), staff(0.9, -0.2, 8.6, (0.02, 0.1, 1), (1, 0.3, 0)), hand("L", 2.6, -0.4, 5.2), OPEN, cloth(6, 10))
    drag = add(body(1.8, 0.8, lean=16, chest=22, head=-26, twist=22), ft("L", 0.6, 0.9, 26), ft("R", 0.6, -1.2), staff(1.0, -2.1, 4.4, (-0.1, -1, 0.05), (1, 0.4, 0)), hand("L", 2.6, 1.0, 5.6), FIST, cloth(36, 14))
    c["SkySpear"] = Clip(2.0, key(0, rest, 0.16, twirl(0.4), "s", 0.28, twirl(2.0), "lin", 0.4, twirl(3.6), "lin", 0.52, twirl(5.2), "lin", 0.62, twirl(6.28), "lin", 0.88, call, "s", 1.08, add(call, body(-0.04, chest=-3)), "s", 1.2, drag, "hit", 1.3, add(drag, body(0.1)), "out", 1.62, drag, "s", 2.0, rest, "s"),
                         [(1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.8")])
    # Charge Marks: blows on two fingers till they spark and flicks the sparks at them
    blow = add(body(0.4, 0, chest=6, head=8, twist=12, tilt=6), wide(0.3, 0.2), staff(2.2, -0.6, 5.5, (0, 0, 1)), hand("L", 0.35, -1.7, 7.0, (1, -0.2, -0.2)), grip("L", 10), flat("L", -20))
    draw = add(body(0.6, -0.3, chest=-4, head=0, twist=36), wide(0.4, 0.4), staff(2.1, -0.9, 5.6, (0, 0, 1)), hand("L", 1.8, 0.8, 6.9, (1, 0.5, 0.2)), grip("L", 40), cloth(4))
    flick = add(body(0.8, 0.5, lean=6, chest=6, head=-8, twist=-30), ft("L", 0.5, -1.1), ft("R", 0.4, 0.6, 14), staff(2.0, -0.2, 5.6, (0.1, 0.1, 1)), hand("L", 0.9, -2.5, 6.4), grip("L", -40), cloth(26, 10))
    c["ChargeMarks"] = Clip(2.0, key(0, rest, 0.3, blow, "s", 0.68, add(blow, body(0.05, head=3)), "s", 0.98, draw, "s", 1.08, add(draw, body(0, 0, twist=4)), "s", 1.2, flick, "hit", 1.3, add(flick, body(0.05)), "out", 1.62, flick, "s", 2.0, rest, "s"),
                            [(1.08, "windup_end"), (1.2, "impact:SlamLight")])
    # Thunder Beast: a 3 s channel: drops onto all fours like the thing he is calling, the charge climbs, and he howls it out
    crouch = add(body(2.2, 0.4, lean=34, chest=16, head=-44), wide(0.8, 0.5), staff(2.0, -2.0, 3.0, (0.85, 0.5, 0.25), (1, 0.4, 0.4)), hand("L", 1.6, -2.7, 1.5), grip("L", -30), flat("L", -60), cloth(10, 12))
    coil = add(crouch, body(0.35, -0.6, lean=6, chest=6, head=-6), cloth(6))
    howl = add(up(0.7), body(-0.1, 0.2, lean=-8, chest=-28, head=-38), air((0.5, 0.2, 0.2, 34), (0.5, 0.5, 0.5, 44)), staff(2.4, 0.5, 7.2, (0.7, 0.4, 0.8)), hand("L", 2.8, -0.6, 7.6), OPEN, cloth(-14, 26))
    land = add(body(1.5, 0.7, lean=14, chest=8, head=-26), wide(0.9, 0.4), staff(2.4, -0.4, 5.6, (0.5, 0.3, 1)), hand("L", 1.4, -2.7, 5.8), OPEN, cloth(30, 16))
    c["ThunderBeast"] = Clip(3.8, key(0, rest, 0.45, crouch, "s", 1.1, add(crouch, body(0.08, chest=3)), "s", 1.7, crouch, "s", 2.3, coil, "s", 2.7, add(coil, body(0.1, -0.1)), "s", 2.88, howl, "out", 3.0, land, "hit", 3.12, add(land, body(0.1)), "out", 3.46, land, "s", 3.8, rest, "s"),
                             [(2.88, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(0.8, 2.7, 1.6))
    # Storm Anchor: leaps, both hands on the staff, and stabs it upright into the ground
    dip = add(body(1.4, -0.1, lean=8, chest=12, head=-10), wide(0.5, 0.2), staff(1.6, -1.4, 5.6, (0.1, 0.2, 1)), hand("L", 0.4, -1.8, 5.2, (1, -0.2, 0)), cloth(6))
    leap = add(up(2.2), body(0.1, 0, lean=0, chest=-16, head=0), air((0.3, 0.2, 0.7, 40), (0.4, 0.8, 0.9, 56)), staff(0.5, -1.0, 8.5, (0, 0.25, 1), (1, 0.2, 0.2)), hand("L", 0.4, -1.1, 7.6, (1, 0.2, 0)), cloth(-20, 22))
    stab = add(body(2.0, 0.5, lean=16, chest=16, head=-26), wide(0.9, 0.3), staff(0.35, -1.9, 5.0, (0, -0.06, 1), (1, 0.1, 0.2)), hand("L", 0.35, -1.9, 4.2, (1, 0.1, 0.2)), cloth(34, 18))
    c["StormAnchor"] = Clip(2.3, key(0, rest, 0.4, dip, "s", 0.8, add(dip, body(0.2, chest=3)), "s", 1.16, leap, "out", 1.38, add(leap, up(0.1)), "s", 1.5, stab, "hit", 1.6, add(stab, body(0.1)), "out", 1.94, stab, "s", 2.3, rest, "s"),
                            [(1.38, "windup_end"), (1.5, "impact:SlamHeavy")])
    # Entrance: comes down with the bolt on one knee, gets up slowly, rolls his neck
    knee = add(body(2.4, 0.3, lean=18, chest=16, head=10), step("L", 0.5, -1.0), step("R", 0.5, 1.2, 0.2, 60), staff(2.3, -0.6, 3.4, (0.8, 0.5, 0.35)), hand("L", 1.3, -2.4, 1.3), grip("L", 50), cloth(20, 14))
    neck = add(body(0.3, 0, chest=2, head=6, tilt=22), wide(0.3), staff(2.2, -0.7, 5.5, (0, 0, 1)), hand("L", 2.0, -0.2, 4.4), FIST)
    c["Entrance"] = Clip(2.2, key(0, add(knee, up(9)), 0.24, knee, "hit", 0.34, add(knee, body(0.15)), "out", 0.8, knee, "s", 1.3, neck, "s", 1.6, add(mirror({k: v for k, v in neck.items() if "R" not in k}), staff(2.2, -0.7, 5.5, (0, 0, 1))), "s", 2.2, rest, "s"), [(0.24, "land:SlamHeavy")])
    grin = add(body(0.7, 0.2, chest=-10, head=-10, twist=-10), wide(0.7, 0.2), staff(2.4, -0.4, 7.0, (0.4, 0.2, 1)), hand("L", 2.6, -0.9, 6.4), grip("L", -40), cloth(16, 16))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.26, dip, "s", 0.44, dip, "s", 0.6, grin, "back", 1.06, grin, "s", 1.4, rest, "s"), [(0.6, "roar")], shake=(0.6, 1.1, 1.6))
    king = add(up(1.6), body(-0.1, -0.1, lean=-6, chest=-24, head=-30), air((0.4, 0.1, 0.2, 40), (0.4, 0.5, 0.6, 50)), staff(1.4, -0.4, 8.5, (0.15, 0.05, 1), (1, 0.3, 0)), hand("L", 2.9, -0.4, 7.4), OPEN, cloth(-16, 30))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.36, crouch, "s", 0.58, coil, "s", 0.76, king, "back", 1.4, add(king, up(0.3)), "s", 1.8, rest, "s"), [(0.76, "roar")], shake=(0.2, 0.76, 2.0))
    hit = add(body(0.5, -0.8, lean=-10, chest=-16, head=-18, twist=22), ft("L", 0.3, -0.2), ft("R", 0.4, 1.0), staff(2.5, -0.2, 6.2, (0.6, 0.3, 1)), hand("L", 2.6, -1.2, 6.4), OPEN, cloth(-18, 12))
    pant = add(body(1.4, 0.3, lean=16, chest=16, head=-14), wide(0.6, 0.4), staff(1.9, -1.4, 5.5, (0, 0, 1)), hand("L", 1.7, -1.4, 3.3))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.1)), "s", 0.68, pant, "s", 1.1, rest, "s"))
    # Death: laughs on his knees, throws his arms up and goes back to the sky as light
    low = add(body(2.4, 0, lean=4, chest=10, head=14), step("L", 0.5, 0.9, 0.2, 56), step("R", 0.5, 1.2, 0.2, 60), staff(1.8, -1.6, 5.5, (0, 0, 1)), hand("L", 2.0, -0.8, 3.0))
    sky = add(low, body(-0.2, -0.2, lean=-6, chest=-30, head=-46))
    sky.update({**staff(2.2, -0.4, 6.6, (0.5, 0.2, 1)), **hand("L", 2.5, -0.6, 6.4)})
    c["Death"] = Clip(1.9, key(0, rest, 0.16, hit, "out", 0.55, low, "s", 0.8, low, "s", 1.1, sky, "s", 1.45, add(sky, body(0, chest=-3)), "s", 1.9, add(sky, up(1.2)), "s"), [(1.1, "laugh"), (1.45, "fall")], beat=lambda t: body(0, chest=4 * math.sin(t * 22)) if 1.1 < t < 1.5 else {})
    # Film clips (Play/DropFilms/S05): acting for the camera, slow, one thing at a time; no marks
    # Head bowed, waiting; his skin crackles; the bolt goes through him; he lifts his face, grins and laughs
    planted = staff(2.25, -0.8, 5.6, (0.04, 0, 1))
    waits = add(body(0.3, 0, chest=12, head=30, twist=4), wide(0.5, 0.1), planted, hand("L", 2.1, -0.2, 4.2), FIST, cloth(4))
    feels = add(body(0.15, 0, chest=4, head=20), wide(0.55, 0.1), planted, hand("L", 2.5, -0.5, 4.7), grip("L", -30), cloth(8, 12), {"HairB": (-26, 0, 0)})
    struck = add(body(0.35, -0.35, lean=-8, chest=-26, head=-34), wide(0.75, 0.1), staff(2.9, -0.2, 7.4, (0.45, 0.05, 1)), hand("L", 3.0, -0.1, 7.2), OPEN, cloth(12, 34), {"HairB": (-40, 0, 0)})
    face = add(body(0.5, 0.1, lean=2, chest=6, head=2), wide(0.7, 0.15), staff(2.5, -0.7, 6.0, (0.25, 0.05, 1)), hand("L", 2.6, -0.6, 5.2), FIST, cloth(10, 14), {"HairB": (-24, 0, 0)})
    laughs = add(body(0.35, -0.2, lean=-4, chest=-18, head=-20, tilt=4), wide(0.75, 0.15), staff(2.7, -0.5, 6.8, (0.4, 0.05, 1)), hand("L", 2.9, -0.8, 6.6), OPEN, cloth(12, 26), {"HairB": (-30, 0, 0)})
    c["FilmStorm"] = Clip(4.2, key(0, waits, 0.5, waits, "s", 1.25, feels, "s", 1.38, struck, "hit", 2.0, add(struck, body(-0.04, chest=-2)), "s", 2.5, face, "s", 2.95, face, "s", 3.2, laughs, "back", 4.2, laughs, "s"),
                           shake=(1.38, 2.05, 2.6), beat=lambda t: body(0, chest=5 * math.sin(t * 20)) if t > 3.25 else {})
    c["FilmRun"] = runner(lambda s: {**staff(2.3, 0.3 - 0.4 * s, 5.0, (0.35, 0.92, 0.3)), **hand("L", 1.4 + 0.8 * (s > 0), -0.3 + 1.8 * s, 5.8 - 0.5 * s), **grip("L", 20), **cloth(48, 14)}, seconds=0.48, stride=2.1, lean=26)
    spear = add(up(1.5), body(0.2, 0.7, lean=36, chest=16, head=-46, twist=30), air((0.2, -1.0, 0.9, 30), (0.2, 2.0, 1.5, 72)), staff(0.7, -3.0, 6.3, (-0.04, -1, -0.02), (1, 0.4, 0)), hand("L", 2.4, 1.5, 6.0), OPEN, cloth(44, 18))
    c["FilmLeap"] = Clip(1.0, key(0, add(crouch, body(-0.4, 0, twist=-20)), 0.4, spear, "out", 1.0, add(spear, body(0, 0.1)), "s"))
    return c
