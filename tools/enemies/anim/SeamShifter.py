"""Seam Shifter: Soul Twist, Soul Surge, Stitched Idol, True Form and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Loose and playful: rest wrists (1.92, -0.05, 4.35), shoulders (1.1, 0, 7.1), arms 2.9 long, hips at 4.5."""
BLEND = "W4B3_SeamShifter/W4B3_SeamShifter.blend"
STEM, ANKLE, TOE = "seam_shifter", 1.0, 1.75
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def fly(d):
    """Hair and sash stream back by d degrees."""
    return {"HairB": (d * 0.7, 0, 0), "HairC": (d * 0.5, 0, 0), "Braid": (d, 0, 0), "LockR": (d, 0, 0), "SashA": (-d * 0.3, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Soul Twist: wiggles his fingers, reaches over the board like a claw machine, presses down and turns it like a doorknob
    show = add(body(0.3, -0.2, chest=-6, head=-4, tilt=-10, twist=-24), ft("L", 0.3, -0.5), ft("R", 0.3, 0.4), hand("R", 1.7, -1.2, 8.4, (1, 0.3, -0.6)), hand("L", 1.4, 0.7, 5.0), OPEN, flat("R", -50))
    over = add(body(0.0, 0.3, lean=4, chest=4, head=6, twist=14), ft("L", 0.3, -0.9, 0), ft("R", 0.3, 0.8, 26), hand("R", 0.5, -2.6, 9.0, (1, 0.3, 0)), hand("L", 2.4, 0.9, 6.0), OPEN, flat("R", -20))
    press = add(body(1.6, 1.0, lean=18, chest=22, head=-22, twist=26), ft("L", 0.4, -1.6), ft("R", 0.5, 1.4, 40), hand("R", 0.0, -3.2, 3.6, (1, 0.2, 0.5)), hand("L", 2.9, 1.5, 7.0), OPEN, flat("R", -30))
    turned = add(press, body(0.1, twist=-10), flat("R", 0, 0, 110), grip("R", 70))
    c["SoulTwist"] = Clip(2.0, key(0, rest, 0.3, show, "s", 0.62, add(show, body(0.05, head=4, tilt=-4)), "s", 0.94, over, "s", 1.06, add(over, body(-0.06)), "s", 1.2, press, "hit", 1.3, press, "s", 1.46, turned, "hit", 1.66, turned, "s", 2.0, rest, "s"),
                          [(1.06, "windup_end"), (1.2, "impact:SlamLight"), (1.46, "twist")], beat=lambda t: grip("R", 26 * math.sin(t * 26) if 0.25 < t < 0.75 else 0))
    # Soul Surge: gathers a handful to his cheek, coils on one leg and goes with it, body flat behind the hand
    gather = add(body(1.0, -0.2, chest=16, head=10, twist=-40), ft("L", 0.4, -0.6), ft("R", 0.5, 0.6, 0, 16), hand("R", 0.8, 0.4, 7.0), hand("L", -0.4, -1.6, 7.0, (0.7, -0.4, 0.4)), grip("R", 40), OPEN)
    coil = add(body(1.4, -0.9, lean=8, chest=14, head=-10, twist=-56), step("L", 0.2, -0.4, 1.3, -10), ft("R", 0.4, 0.5, 0, 20), hand("R", 1.0, 1.3, 6.4), hand("L", 0.2, -2.6, 7.2), OPEN, fly(6))
    surge = add(up(0.7), body(0.9, 1.7, lean=44, chest=12, head=-46, twist=20), step("L", 0.2, 1.9, 1.2, 64), step("R", 0.2, 2.6, 1.5, 70), hand("R", 0.3, -4.8, 7.0), hand("L", 1.9, 1.6, 6.8), OPEN, flat("R", -60), fly(58))
    slide = add(body(1.9, 0.4, lean=12, chest=8, head=-16, twist=34), ft("L", 0.6, -1.6), ft("R", 0.8, 1.6, 30, 20), hand("R", 0.7, -3.6, 5.4), hand("L", 2.9, 1.5, 6.4), OPEN, fly(24))
    c["SoulSurge"] = Clip(1.8, key(0, rest, 0.3, gather, "s", 0.62, add(gather, body(0.1, chest=4)), "s", 0.88, coil, "s", 1.0, surge, "hit", 1.24, add(surge, up(0.2)), "lin", 1.38, slide, "out", 1.54, slide, "s", 1.8, rest, "s"),
                          [(0.88, "windup_end"), (1.0, "impact:SlamLight"), (1.38, "land:SlamLight:0.7")], shake=(0.34, 0.86, 1.2))
    # Stitched Idol: kneads something between his palms, faster and faster, and slaps it down: there you are
    knead = add(body(0.7, 0, chest=12, head=18), wide(0.4, 0.2), hands(0.42, -2.1, 6.0, (1, 0.1, 0)), OPEN)
    proud = add(body(0.2, -0.3, chest=-14, head=-12), wide(0.4, 0.3), hands(0.6, -1.0, 9.6, (1, 0.3, 0)), OPEN, fly(8))
    slap = add(body(1.9, 0.8, lean=24, chest=24, head=-20), ft("L", 0.6, -1.1), ft("R", 0.6, 1.2, 34), hands(0.7, -3.1, 1.9), OPEN, flats(-50), fly(34))
    tada = add(body(0.5, -0.2, chest=-10, head=-6, tilt=14), ft("L", 0.5, -0.6), ft("R", 0.5, 0.5), hands(2.9, -1.1, 7.4), OPEN, flats(-50))
    roll = lambda t: add({"hand_L": (0, 0.45 * math.sin(t * t * 24), 0.45 * math.cos(t * t * 24)), "hand_R": (0, -0.45 * math.sin(t * t * 24), -0.45 * math.cos(t * t * 24))}, {HEAD: (0, 8 * math.sin(t * 9), 0)}) if 0.2 < t < 0.8 else {}
    c["StitchedIdol"] = Clip(2.0, key(0, rest, 0.24, knead, "s", 0.78, add(knead, body(0.12, chest=5)), "s", 1.02, proud, "s", 1.08, add(proud, body(-0.05)), "s", 1.2, slap, "hit", 1.32, add(slap, body(0.08)), "out", 1.56, tada, "back", 1.7, tada, "s", 2.0, rest, "s"),
                             [(1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.6")], beat=roll)
    # True Form: a 3 s channel: he hugs himself smaller and smaller, something moves under the skin, and he bursts out of it
    hug = add(body(0.8, 0, chest=16, head=20), wide(0.3), hands(-0.5, -1.4, 6.4, (1, -0.4, 0.2)), grip("L", 40), grip("R", 40))
    ball = add(body(2.3, 0.1, lean=22, chest=34, head=34), ft("L", 0.3, -0.5), ft("R", 0.3, 0.7, 34), hands(-0.5, -1.9, 4.6, (1, -0.4, 0.2)), FIST)
    split = add(body(1.9, -0.2, lean=0, chest=-6, head=-34), ft("L", 0.6, -0.7), ft("R", 0.6, 0.8, 24), hands(1.6, -1.7, 5.6), FIST)
    burst = add(up(1.2), body(0.1, 0.2, lean=-10, chest=-26, head=-30), air((0.3, 0.2, 0.0, 44), (0.3, 0.8, 0.4, 54)), hands(3.3, 0.7, 8.2, (0.6, 0.8, 0)), OPEN, fly(30))
    c["TrueForm"] = Clip(3.8, key(0, rest, 0.45, hug, "s", 1.1, add(hug, body(0.4, chest=6, head=5)), "s", 1.8, ball, "s", 2.5, add(ball, body(0.12, chest=5)), "s", 2.8, split, "s", 2.88, split, "s", 3.0, burst, "hit", 3.12, add(burst, up(0.2)), "out", 3.4, burst, "s", 3.8, rest, "s"),
                         [(2.88, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(0.5, 2.85, 2.4))
    # Entrance: his fingers come through the seam, he pulls it open like a curtain, steps out and bows
    pry = add({"root": (0, 1.4, 0)}, body(0.8, 0, chest=14, head=8), wide(0.2), hands(0.25, -2.4, 6.6, (1, 0.2, 0)), grip("L", -30), grip("R", -30))
    pull = add({"root": (0, 1.0, 0)}, body(0.7, 0.2, chest=-8, head=-10), ft("L", 0.3, -0.8), ft("R", 0.3, 0.6), hands(3.3, -1.0, 7.0), OPEN)
    out = add(body(0.6, 0.2, chest=2, head=-6, tilt=10), ft("L", 0.3, -1.1), ft("R", 0.3, 0.9, 28), hands(2.6, 0.2, 5.8), OPEN, fly(16))
    bow = add(body(0.6, -0.3, lean=22, chest=26, head=4), ft("L", 0.2, -0.9), ft("R", 0.3, 0.7), hand("R", -0.4, -1.8, 5.2, (0.8, -0.4, 0.3)), hand("L", 2.7, 1.3, 6.6), OPEN)
    c["Entrance"] = Clip(2.1, key(0, pry, 0.3, add(pry, body(0.1)), "s", 0.5, pull, "back", 0.8, pull, "s", 1.1, out, "s", 1.45, bow, "s", 1.7, add(bow, body(0, chest=2)), "s", 2.1, rest, "s"), [(0.5, "tear"), (1.1, "land:SlamLight:0.6")], shake=(0.04, 0.3, 1.6))
    # Phase 2: laughs with his whole body, head back
    laugh = add(body(0.5, -0.3, lean=-4, chest=-16, head=-28, tilt=10), wide(0.5, 0.2), hand("R", 0.2, -1.4, 5.4, (1, -0.2, 0.3)), hand("L", 2.9, -0.3, 7.0), OPEN, fly(6))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.3, hug, "s", 0.5, laugh, "back", 1.08, add(laugh, body(0.06)), "s", 1.4, rest, "s"), [(0.5, "roar")], beat=lambda t: body(0.1 * abs(math.sin(t * 19)), chest=6 * math.sin(t * 19)) if 0.55 < t < 1.1 else {})
    # Phase 3: folds over, and the wings go off behind him
    c["Phase3"] = Clip(1.7, key(0, rest, 0.34, ball, "s", 0.62, add(ball, body(0.1)), "s", 0.78, burst, "back", 1.26, add(burst, up(0.25)), "s", 1.44, slide, "s", 1.7, rest, "s"), [(0.78, "roar"), (1.44, "land:SlamLight")], shake=(0.2, 1.26, 2.4))
    hit = add(body(0.5, -0.8, lean=-14, chest=-16, head=-24, twist=24, tilt=8), ft("L", 0.3, -0.2), ft("R", 0.4, 1.1), hand("L", 2.6, -1.8, 7.2), hand("R", 2.8, -0.4, 6.2), OPEN, fly(-20))
    dizzy = add(body(0.8, 0.1, lean=4, chest=12, head=10, tilt=-16), wide(0.6, 0.3), hand("R", 0.5, -1.2, 8.4, (1, 0.1, 0)), hand("L", 2.3, -0.8, 4.4))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.1)), "s", 0.68, dizzy, "s", 1.1, rest, "s"))
    # Death: still amused; he opens his arms and runs down into the floor like wet clay
    shrug = add(body(0.4, -0.2, chest=-10, head=-20, tilt=10), wide(0.3), hands(2.6, -1.2, 5.6), OPEN, flats(-40))
    melt = add(up(-1.6), body(1.8, 0, lean=6, chest=4, head=-16, tilt=-10), wide(0.4), hands(2.8, -1.0, 4.2), OPEN)
    pool = add(up(-6.5), body(2.2, 0.2, lean=10, chest=10, head=-20), wide(0.5), hands(2.9, -0.8, 5.4), OPEN)
    c["Death"] = Clip(1.7, key(0, rest, 0.18, hit, "out", 0.5, shrug, "s", 0.78, add(shrug, body(0.06, chest=-3)), "s", 1.16, melt, "s", 1.7, pool, "in"), [(1.1, "collapse"), (1.5, "fall")], beat=lambda t: {"Root": (0, 4 * math.sin(t * 11), 0)} if t > 0.8 else {})
    # The drop film of his die (Play/DropFilms/S07). He sits in a cinema seat, boots on the row in front of him
    sit = add(body(1.9, 0.1, lean=-16, chest=6, head=4), step("L", 0.1, -3.0, 2.95, -58), step("R", -0.55, -3.05, 3.6, -58), hand("R", 3.2, 0.7, 5.1, (0.4, 0.8, -0.4)), hand("L", 1.5, -1.0, 3.9, (1, 0.5, 0)), OPEN)
    neck = lambda a, tilt=0: {HEAD: (0, tilt, a)}
    c["FilmSeat"] = Clip(2.4, key(0, sit, 0.8, add(sit, neck(5, 5)), "s", 1.6, add(sit, neck(-5, -5)), "s", 2.4, sit, "s"), beat=lambda t: {"Foot_R": (9 * max(0, math.sin(t * math.tau / 0.8)), 0, 0)})
    # his boot stops; the head comes round, too far, and he finds us funny
    late, back = add(sit, neck(74, 4)), add(sit, body(-0.1, chest=-4), neck(180, 0))
    glad = add(back, body(-0.1), {HEAD: (0, 20, 0)})
    c["FilmTurn"] = Clip(3.8, key(0, sit, 0.7, sit, "s", 1.75, late, "s", 2.05, late, "s", 2.2, add(back, neck(6)), "hit", 2.4, back, "s", 2.75, back, "s", 3.05, glad, "back", 3.8, glad, "s"), shake=(0.9, 2.05, 1.6),
                         beat=lambda t: body(0.07 * abs(math.sin(t * 17)), chest=3 * math.sin(t * 17)) if t > 3.15 else {})
    # one hand flat on the wall, eyes on us
    lean_ = add(body(0.2, 0, chest=-4, head=0, twist=30, tilt=-10), ft("L", 0.3, -0.5), ft("R", 0.3, 0.5), hand("L", 2.3, -0.4, 3.9), hand("R", 2.2, -1.5, 7.0, (1, 0.2, -0.8)), OPEN)
    touch = add(body(0.35, 0.1, x=-0.5, chest=-2, head=-2, twist=36, tilt=-18), ft("L", 0.3, -0.5), ft("R", 0.3, 0.5), hand("L", 2.4, 0.2, 4.2), hand("R", 4.1, -1.0, 7.4, (0.2, 0.9, -0.6)), OPEN, flat("R", -84))
    c["FilmTouch"] = Clip(1.6, key(0, lean_, 0.45, lean_, "s", 0.6, touch, "hit", 1.6, add(touch, body(0.05, chest=3)), "s"))
    # bent over what he kneads; his own hands stay below the picture
    bent = add(body(0.4, 0.1, chest=14, head=20), wide(0.4, 0.2), hands(1.9, -1.4, 3.3, (1, 0.4, 0)), OPEN)
    c["FilmKnead"] = Clip(4.0, key(0, bent, 2.6, add(bent, body(0.1, chest=4, head=4)), "s", 3.3, add(bent, body(-0.1, chest=-10, head=-22, tilt=12)), "s", 4.0, add(bent, body(-0.1, chest=-10, head=-22, tilt=14)), "s"),
                          beat=lambda t: {HEAD: (0, 7 * math.sin(t * math.tau / 1.6), 6 * math.sin(t * math.tau / 1.6)), "hips": (0.12 * math.sin(t * math.tau / 1.6), 0, 0)} if t < 2.6 else {})
    # holds it out on his palm, tilts his head, turns the hand over
    offer = add(body(0.3, 0.1, lean=4, chest=4, head=2, twist=16), ft("L", 0.3, 0.5), ft("R", 0.3, -0.7), hand("R", 1.5, -3.2, 6.3, (1, 0.3, -0.6)), hand("L", 1.6, 1.4, 5.0), OPEN, flat("R", 0, 0, 90))
    drop = add(body(0.3, 0.1, lean=4, chest=2, head=4, twist=16, tilt=22), ft("L", 0.3, 0.5), ft("R", 0.3, -0.7), hand("R", 1.7, -3.2, 6.5, (1, 0.3, 0.4)), hand("L", 1.6, 1.4, 5.0), OPEN, flat("R", 0, 0, -80))
    c["FilmGive"] = Clip(2.8, key(0, offer, 0.7, offer, "s", 1.05, add(offer, body(0, tilt=22)), "s", 1.35, add(offer, body(0, tilt=22)), "s", 1.55, drop, "out", 1.9, drop, "s", 2.3, add(drop, body(0.5, 0.2, lean=10, chest=8, head=-12)), "s", 2.8, add(drop, body(0.5, 0.2, lean=10, chest=8, head=-12)), "s"),
                         beat=lambda t: body(0.06 * abs(math.sin(t * 17)), chest=2.5 * math.sin(t * 17)) if t > 2.2 else {})
    return c
