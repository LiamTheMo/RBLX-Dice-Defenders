"""Ishtar (Ashtara): Veil Dance, Falling Stars, Morning Star and her life-cycle clips. Impacts sit on BossAbilityLib's CastAt. The star mace is skinned to Hand_R; AIMS points it
(rest = straight up, star 2.5 above the fist). Right arm 2.25 long from (1.12, 0, 6.6), left wrist rests at (1.98, -0.2, 4.7). She dances: toes, turns, ribbons a beat behind."""
BLEND = "RB11_Ishtar/RB11_Ishtar.blend"
STEM, ANKLE, TOE = "../r3/ishtar", 0.75, 1.7
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
AIMS = {"Hand_R": Vector((0, 0, 1))}
FOLLOW = ("Hand_L",)


def silk(back=0, out=0, hair=None):
    """Ribbons thrown back / apart by degrees; the tails of hair follow with less unless told."""
    h, p = (back * 0.5, out * 0.6) if hair is None else hair, {}
    for s in "LR":
        k = side(s)
        p.update({f"Veil_{s}": (back, -k * out, 0), f"VeilB_{s}": (back * 0.5, -k * out * 0.5, 0), f"Tail_{s}": (h[0], -k * h[1], 0), f"TailB_{s}": (h[0] * 0.6, -k * h[1] * 0.6, 0), f"TailC_{s}": (h[0] * 0.5, -k * h[1] * 0.5, 0)})
    return p


def mace(x, y, z, d, e=(1.0, 0.5, -0.3)):
    return armed("R", x, y, z, d, e)


def tip(s, x=-0.3, y=0.0, pitch=38):
    """The standing foot on its toes."""
    return ft(s, x, y, pitch)


def CLIPS():
    rest, c = {}, {}
    # Veil Dance: winds up, one and a half turns on her toes with the ribbons flying, stops with both arms thrown open: the veils leave her
    wrap = add(body(0.7, 0, lean=4, chest=10, head=6, twist=34), ft("L", -0.1, 0.4, 24), ft("R", 0.1, -0.5), mace(0.0, -1.9, 6.0, (-0.5, -0.1, 0.85), (1, 0.1, -0.2)), hand("L", 0.0, -1.7, 5.2, (1, 0, -0.2)), silk(6, 4))
    whirl = add(up(0.25), body(-0.1, 0, chest=-6, head=-4), tip("L"), step("R", -0.5, -0.5, 1.6, 40), mace(1.5, -0.6, 8.4, (0.5, 0.1, 0.85)), hand("L", 2.7, -0.7, 7.6), OPEN, silk(34, 40))
    open_ = add(body(0.7, 0.2, lean=-2, chest=-14, head=-10, twist=-14), ft("L", 0.7, -0.9), ft("R", 0.6, 0.8, 26), mace(2.9, -0.9, 7.4, (0.8, -0.35, 0.5)), hand("L", 2.95, -1.0, 7.3), OPEN, silk(56, 30))
    c["VeilDance"] = Clip(2.2, key(0, rest, 0.42, wrap, "s", 0.62, add(wrap, body(0.12, 0, twist=6)), "s", 0.86, add(whirl, spin(150)), "s", 1.08, add(whirl, spin(330)), "s", 1.28, add(whirl, spin(500)), "s", 1.4, add(open_, spin(720)), "hit",
                                   1.52, add(open_, body(-0.05), spin(720), silk(-10)), "out", 1.86, add(open_, spin(720), silk(-20, -8)), "s", 2.2, spin(720), "s"),
                          [(0.62, "windup_end"), (1.4, "impact:SlamLight")])
    # Falling Stars: lifts the mace to the sky on her toes, draws a circle there, and points at who shall have them
    call = add(body(-0.15, -0.1, lean=-3, chest=-18, head=-22), tip("L", -0.1, 0.1, 30), tip("R", -0.1, -0.2, 30), mace(1.0, -0.6, 8.7, (0.05, -0.05, 1), (1, 0.2, 0.1)), hand("L", 2.7, 0.1, 6.6), OPEN, silk(10, 14))
    aim = add(body(0.8, 0.7, lean=10, chest=8, head=-16, twist=26), ft("L", 0.6, 0.8, 26), ft("R", 0.4, -1.3), mace(0.7, -2.2, 6.7, (-0.05, -0.97, -0.05), (1, 0.3, -0.1)), hand("L", 2.6, 0.9, 5.6), silk(36, 12))
    c["FallingStars"] = Clip(2.1, key(0, rest, 0.3, add(rest, body(0.6, 0, chest=8, head=6), mace(1.8, -1.4, 5.1, (0.1, -0.2, 1)), silk(6)), "s", 0.62, call, "s", 0.8, add(call, {"aim_Hand_R": (-0.5, -0.3, 0)}), "s", 0.98, add(call, {"aim_Hand_R": (0.5, 0.3, 0)}), "s",
                                      1.16, add(call, body(-0.05, -0.1, chest=-4)), "s", 1.3, aim, "hit", 1.42, add(aim, body(-0.05), silk(-6)), "out", 1.74, aim, "s", 2.1, rest, "s"),
                             [(1.16, "windup_end"), (1.3, "impact:SlamLight")])
    # Morning Star: closes herself round the light like a bud, and rises open with it burning behind her
    bud = add(body(1.5, 0, lean=10, chest=20, head=8), wide(0.3, 0.2), mace(0.3, -1.9, 4.9, (0, -0.15, 1), (1, 0.1, 0)), hand("L", 0.3, -1.9, 5.4, (1, 0.1, 0)), silk(-6, -4))
    dawn = add(up(1.2), body(-0.1, 0, lean=-6, chest=-22, head=-14), air((-0.3, 0.1, -0.1, 50), (-0.4, 0.6, 1.0, 60)), mace(2.0, -0.4, 8.5, (0.35, 0, 0.95)), hand("L", 2.8, -0.5, 7.9), OPEN, silk(44, 46))
    c["MorningStar"] = Clip(2.3, key(0, rest, 0.45, bud, "s", 1.0, add(bud, body(0.12, 0, chest=3)), "s", 1.36, add(bud, body(0.2, 0, chest=5)), "s", 1.5, dawn, "hit", 1.64, add(dawn, up(0.25), silk(6, 6)), "out", 1.94, add(dawn, up(0.1), silk(-14, -14)), "s", 2.3, rest, "s"),
                            [(1.36, "windup_end"), (1.5, "impact:SlamHeavy:0.8")])
    # Entrance: comes down out of the sky on one toe, legs crossed as if on a throne, and curtsies to nobody
    ride = add(body(0.2, 0, lean=-4, chest=-6, head=8), step("L", -0.35, -0.1, 0.0, 55), step("R", -0.75, -1.2, 1.3, 30), mace(2.1, -0.5, 7.0, (0.25, 0, 0.97)), hand("L", 1.7, 0.7, 5.6, (1, 0.6, 0)), silk(-10, 8, (-26, 14)))
    touch = add(body(0.7, 0, lean=2, chest=4, head=-8), ft("L", -0.1, -0.5), ft("R", 0.1, 0.8, 34), mace(2.6, -1.0, 6.4, (0.4, -0.1, 0.9)), hand("L", 2.7, -0.5, 6.0), OPEN, silk(26, 26, (20, 14)))
    proud = add(body(0.0, 0, lean=-2, chest=-10, head=-8, twist=-10, tilt=5), ft("L", 0.3, -0.5), ft("R", 0.2, 0.3), mace(1.9, -1.1, 6.3, (0.35, 0.1, 0.95)), hand("L", 1.75, 0.4, 5.5, (1, 0.7, 0)), FIST, silk(8, 4))
    c["Entrance"] = Clip(2.4, key(0, add(up(13), spin(-300), ride), 0.5, add(up(8), spin(-160), ride), "s", 1.0, add(up(2.4), spin(-24), ride), "s", 1.32, touch, "hit", 1.46, add(touch, body(0.1), silk(-8)), "out", 1.78, proud, "s", 2.06, add(proud, body(0, 0, head=-3)), "s", 2.4, rest, "s"),
                         [(1.32, "land:SlamHeavy:0.7")])
    # Phase 2: insulted. Stamps her foot and shows them the star; phase 3: takes off the smile and rises
    huff = add(body(0.3, 0, lean=8, chest=18, head=14, twist=10), ft("L", 0.2, 0.2), step("R", 0.1, -0.7, 1.4, -10), mace(1.5, -1.5, 5.2, (0.1, -0.1, 1)), hand("L", 1.5, -1.3, 5.0), FIST, silk(4))
    stamp = add(body(0.7, 0.3, lean=4, chest=-8, head=-14, twist=20), ft("L", 0.5, 0.7, 14), ft("R", 0.5, -1.0), mace(1.3, -2.0, 7.4, (0.0, -0.75, 0.66), (1, 0.3, -0.1)), hand("L", 2.4, 0.5, 5.0), FIST, silk(40, 24))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.34, huff, "s", 0.52, add(huff, body(0, 0, chest=4), {"foot_R": (0, 0, 0.3)}), "s", 0.64, stamp, "hit", 1.06, add(stamp, silk(-12, -6)), "s", 1.4, rest, "s"), [(0.64, "roar")], shake=(0.62, 1.0, 1.4))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.38, bud, "s", 0.62, add(bud, body(0.2, 0, chest=5)), "s", 0.76, add(dawn, up(1.0)), "back", 1.36, add(dawn, up(1.3), silk(-6, 6)), "s", 1.8, rest, "s"), [(0.76, "roar")], shake=(0.2, 0.76, 1.8))
    hit = add(body(0.4, -0.7, lean=-8, chest=-14, head=-18, twist=22), ft("L", 0.3, -0.2), ft("R", 0.4, 0.9), mace(2.6, 0.1, 6.4, (0.7, 0.3, 0.7)), hand("L", 2.4, -1.4, 6.4), OPEN, silk(-14, 6, (-26, 8)))
    lean_ = add(body(0.9, 0.3, lean=10, chest=16, head=4), wide(0.4, 0.3), mace(1.7, -1.5, 5.4, (0.1, -0.1, 1)), hand("L", 0.6, -1.7, 5.3, (1, -0.2, 0)), silk(6))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, lean_, "s", 1.1, rest, "s"))
    # Death: one last slow turn, sinks into her ribbons, and the head goes down like a star behind the hills
    fade = add(body(0.3, 0, lean=-2, chest=-12, head=-20), ft("L", -0.1, -0.2, 16), ft("R", 0.0, 0.5, 30), mace(1.3, -0.7, 8.3, (0.2, 0.1, 1)), hand("L", 2.4, -0.4, 5.6), OPEN, silk(14, 24))
    knees = add(body(2.75, -0.2, lean=4, chest=8, head=-6), step("L", 0.2, 1.2, 0.2, 62), step("R", 0.2, 1.2, 0.2, 62), mace(0.5, -2.0, 4.9, (0, -0.05, 1), (1, 0.1, 0)), hand("L", 0.4, -1.9, 5.6, (1, 0.1, 0)), silk(16, 22))
    c["Death"] = Clip(2.0, key(0, rest, 0.16, hit, "out", 0.5, lean_, "s", 0.82, add(fade, spin(140)), "s", 1.08, add(knees, spin(360)), "hit", 1.3, add(knees, spin(360), body(0, 0, head=-10)), "s", 1.66, add(knees, spin(360), body(0.1, 0, chest=12, head=26), silk(0, 0, (-34, -12))), "s", 2.0, add(knees, spin(360), body(0.12, 0, chest=13, head=28), silk(0, 0, (-38, -14))), "s"),
                      [(1.08, "knee"), (1.66, "fall")])
    # Her film (Play/DropFilms/S09): waits above the stair; gives one star to a gate; lets the last one go; stands in the dark and finds the light; rises
    low_ = lambda x=2.0, z=5.2: mace(x, -1.0, z, (0.3, -0.12, 0.95))
    cup = lambda x, y, z: hand("L", x, y, z, (0.8, 0.5, -0.5))
    calm = add(body(0.05, 0, chest=-4, head=2), wide(0.1, 0.1), low_(), hand("L", 1.95, -0.5, 4.75))
    look_ = add(body(0.0, 0, lean=-2, chest=-10, head=12, twist=-8, tilt=4), ft("L", 0.25, -0.4), ft("R", 0.2, 0.3), mace(1.9, -1.1, 6.3, (0.35, 0.1, 0.95)), hand("L", 1.75, 0.4, 5.5, (1, 0.7, 0)), FIST)
    c["FilmWait"] = Clip(3.0, key(0, add(look_, silk(16, 8)), 1.0, add(look_, body(-0.05, 0, chest=-2), silk(30, 14)), "s", 2.0, add(look_, silk(18, 10)), "s", 3.0, add(calm, silk(26, 12)), "s"))
    offer = aimed(add(body(0.15, 0.1, lean=2, chest=2, head=8, twist=6), wide(0.15, 0.2), low_(), cup(0.9, -2.1, 5.9), OPEN, silk(4)), (-0.35, -1, 0.1), (0, 0, 1))
    sends = aimed(add(body(0.3, 0.45, lean=5, chest=0, head=-6, twist=16), ft("L", 0.1, -0.9), ft("R", 0.2, 0.5, 14), low_(2.1), cup(1.15, -2.55, 6.0), OPEN, silk(14, 4)), (-0.1, -1, 0.35), (0, -0.4, 1))
    after = add(sends, body(-0.05, -0.05, chest=-3, head=-4), silk(-6))
    c["FilmGive"] = Clip(4.2, key(0, calm, 0.4, calm, "s", 1.2, offer, "s", 1.75, add(offer, body(0.05)), "s", 2.3, sends, "s", 2.9, after, "s", 3.5, add(calm, body(0, 0, head=-6)), "s", 4.2, calm, "s"))
    hold_ = aimed(add(body(0.25, 0, lean=3, chest=10, head=20), wide(0.1, 0.1), mace(1.5, -1.3, 5.1, (0.25, -0.1, 0.97)), cup(0.55, -1.9, 5.6), OPEN, silk(-2)), (-0.6, -1, 0.05), (0, 0, 1))
    frees = aimed(add(body(0.0, 0, lean=-3, chest=-10, head=-18), wide(0.1, 0.1), low_(), cup(1.75, -1.7, 7.5), OPEN, silk(8, 4)), (-0.15, -0.8, 0.6), (0, -0.3, 1))
    c["FilmLast"] = Clip(3.4, key(0, hold_, 0.9, add(hold_, body(0.06, 0, chest=2, head=3)), "s", 1.6, frees, "s", 2.3, add(frees, body(0.03, 0, head=-2), silk(4)), "s", 3.0, calm, "s", 3.4, calm, "s"))
    bow = add(body(0.35, 0, lean=4, chest=14, head=26), wide(0.05, 0.05), mace(0.55, -1.75, 5.0, (0.05, -0.1, 1), (1, 0.2, -0.1)), hand("L", 0.35, -1.85, 5.9, (1, 0.2, -0.2)), silk(-4, -3))
    finds = add(body(0.1, 0, lean=-1, chest=-2, head=-2), wide(0.1, 0.05), mace(1.2, -1.6, 5.4, (0.25, -0.05, 1), (1, 0.2, -0.1)), hand("L", 1.05, -1.8, 6.2, (1, 0.1, -0.3)), OPEN, silk(10, 10))
    shines = add(body(-0.1, 0, lean=-5, chest=-16, head=-10), tip("L", -0.1, 0.0, 22), tip("R", -0.1, 0.1, 22), mace(2.3, -0.9, 6.4, (0.5, 0, 0.9)), hand("L", 2.5, -1.1, 6.7), OPEN, silk(34, 34))
    c["FilmDark"] = Clip(4.0, key(0, bow, 1.0, add(bow, body(0.05, 0, chest=1)), "s", 1.9, bow, "s", 2.9, finds, "s", 3.3, add(finds, silk(6, 6)), "s", 4.0, shines, "s"))
    drift = add(body(0.0, 0, lean=-6, chest=-20, head=-8), air((-0.3, 0.1, -0.1, 50), (-0.4, 0.6, 1.0, 60)), mace(2.0, -0.4, 8.3, (0.35, 0, 0.95)), hand("L", 2.8, -0.5, 7.7), OPEN)
    curl = add(bud, air((-0.4, -0.1, 0.4, 40), (-0.5, 0.4, 1.2, 60)))
    c["FilmRise"] = Clip(4.2, key(0, curl, 0.9, add(curl, body(0.1), silk(-12, -6)), "s", 1.7, add(drift, up(0.3), silk(52, 50)), "out", 2.6, add(drift, silk(30, 30)), "s", 3.4, add(drift, up(0.25), silk(44, 40)), "s", 4.2, add(drift, silk(32, 32)), "s"))
    # Her roll (Roll/Cutscene/EventRoll): a star over her palm; one turn and she throws it up; opens her arms to what comes out of the floor; kneels under a Secret
    palm = lambda pose, f=(0.7, -0.7, 0.1): aimed(pose, f, (0, 0, 1))
    holds = palm(add(body(0.05, 0, lean=-2, chest=-8, head=-4, twist=-12, tilt=5), ft("L", 0.2, -0.5), ft("R", 0.2, 0.4, 16), mace(2.3, -0.5, 5.0, (0.75, -0.1, 0.6)), hand("L", 2.7, -1.3, 7.0), OPEN, silk(24, 26)))
    c["RollHold"] = Clip(3.0, key(0, holds, 1.0, add(holds, body(-0.06, 0, chest=-2, tilt=-2), silk(12, -8)), "s", 2.0, add(holds, body(0.03), silk(-6, 10)), "s", 3.0, holds, "s"), loop=True)
    winds = palm(add(body(0.8, 0, lean=6, chest=10, head=4, twist=-30), ft("L", 0.2, -0.2, 20), ft("R", 0.2, 0.3), mace(1.6, -1.4, 5.0, (0.3, -0.2, 0.9)), hand("L", 1.7, -1.7, 5.2), OPEN, silk(10, 10)))
    turns = palm(add(up(0.2), body(0.0, 0, chest=-6, head=-14), tip("L"), step("R", -0.4, -0.4, 1.5, 40), mace(2.6, -0.4, 5.8, (0.8, 0.1, 0.5)), hand("L", 2.8, -0.8, 7.8), OPEN, silk(56, 50)))
    flings = palm(add(up(0.25), body(-0.2, 0, lean=-6, chest=-20, head=-26, twist=10), tip("L", -0.1, 0.0, 30), tip("R", 0.1, 0.5, 34), mace(2.5, 0.2, 5.2, (0.85, 0.3, 0.3)), hand("L", 3.2, -0.5, 8.9), OPEN, silk(40, 46)), (0.6, -0.5, 0.7))
    c["RollThrow"] = Clip(1.2, key(0, holds, 0.2, winds, "s", 0.36, add(turns, spin(-150)), "s", 0.52, add(flings, spin(-360)), "hit", 0.8, add(flings, spin(-360), body(-0.05), silk(-14, -10)), "out",
                                   1.2, add(flings, spin(-360), silk(-20, -18)), "s"), [(0.5, "throw")])
    gives = palm(add(body(0.0, 0, lean=-4, chest=-14, head=-6), wide(0.25, 0.1), mace(2.75, -0.8, 7.0, (0.8, -0.1, 0.6)), hand("L", 2.85, -1.0, 7.2), OPEN, silk(30, 40)), (0.9, -0.4, 0.2))
    c["RollGive"] = Clip(2.4, key(0, add(gives, body(0.5, 0, lean=8, chest=16, head=8)), 0.35, gives, "back", 1.2, add(gives, body(-0.05, 0, chest=-2), silk(14, 6)), "s", 2.4, add(gives, silk(4, 14)), "s"))
    kneels = palm(add(body(2.5, 0.1, lean=-2, chest=-10, head=-24), ft("L", 0.3, -1.5), step("R", 0.2, 1.3, 0.2, 62), mace(2.9, 0.2, 3.4, (0.8, 0.5, 0.3)), hand("L", 2.3, -2.6, 4.3), OPEN, silk(26, 26)), (0.1, -1, 0.35))
    c["RollKneel"] = Clip(3.0, key(0, add(kneels, body(-1.2, 0, chest=6, head=16)), 0.6, kneels, "s", 1.8, add(kneels, body(0.05, 0, chest=-2), silk(12, 8)), "s", 3.0, add(kneels, silk(0, 10)), "s"))
    return c
