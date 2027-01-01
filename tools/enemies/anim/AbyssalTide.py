"""Abyssal Tide: Tidal Surge, Shoal Storm, Pearl Shell, Drowned Shore and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Broad and short-limbed: rest wrists (2.95, -0.1, 4.2), shoulders (1.95, 0.15, 6.75), arms 2.9 long, hips at 3.9 with nearly straight legs."""
BLEND = "W4B1_AbyssalTide/W4B1_AbyssalTide.blend"
STEM, ANKLE, TOE = "abyssal_tide", 1.0, 1.7
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def beard(rx, spread=0):
    """His tentacles: + streams them back / in, - throws them forward; spread fans them out."""
    return {**{f"Tent{n}{ab}": (rx * (1 if ab == "A" else 0.8), 0, 0) for n in "CLR" for ab in "AB"}, "TentLA": (rx, -spread, 0), "TentRA": (rx, spread, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Tidal Surge: scoops the sea up from behind him, heaves it over his head and throws it down the row
    scoop = add(body(1.05, -0.3, lean=14, chest=24, head=-10, twist=-44), ft("L", 0.5, -0.7), ft("R", 0.7, 0.7, 0, 14), hand("R", 2.9, 1.5, 3.0), hand("L", -0.6, -1.0, 3.4, (0.6, -0.6, 0.6)), OPEN, flats(-20), beard(10))
    heave = add(body(0.25, -0.5, lean=-6, chest=-20, head=-16, twist=-18), ft("L", 0.5, -0.9), ft("R", 0.7, 0.7, 12, 14), hand("R", 2.1, 0.2, 9.3, (1, 0.4, -0.2)), hand("L", 1.3, -0.5, 9.1, (1, 0.4, -0.2)), OPEN, flats(-40), beard(-22, 14))
    throw = add(body(1.35, 1.0, lean=18, chest=24, head=-26, twist=26), ft("L", 0.6, -1.7), ft("R", 0.6, 1.3, 34, 10), hand("R", 0.7, -3.4, 5.0), hand("L", 2.7, -1.2, 3.6), OPEN, flat("R", -50), beard(26, 6))
    c["TidalSurge"] = Clip(2.0, key(0, rest, 0.34, scoop, "s", 0.56, add(scoop, body(0.14, chest=4)), "s", 0.92, heave, "s", 1.06, add(heave, body(-0.1, -0.1, chest=-4)), "s", 1.2, throw, "hit", 1.32, add(throw, body(0.1, 0.1)), "out", 1.62, throw, "s", 2.0, rest, "s"),
                           [(1.06, "windup_end"), (1.2, "impact:SlamHeavy:0.7")])
    # Shoal Storm: his left palm draws the ring of the portal in the air, then his right arm sends the swarm through it
    ring = lambda t: {"hand_L": (0.9 * math.sin(max(0, t - 0.3) * 9) * (0.3 < t < 1.0), 0, 0.9 * (1 - math.cos(max(0, t - 0.3) * 9)) * (0.3 < t < 1.0))}
    draw = add(body(0.6, 0, chest=6, head=-4, twist=-30), wide(0.6, 0.2), hand("L", 1.4, -2.3, 6.2), hand("R", 2.7, 1.1, 6.0), OPEN, flat("L", -60), FIST, beard(-6))
    pull = add(body(1.0, -0.6, lean=4, chest=-6, twist=-46), ft("L", 0.6, -0.7), ft("R", 0.8, 0.8, 0, 18), hand("L", 1.0, -2.7, 6.6), hand("R", 2.6, 1.6, 6.9), flat("L", -60), beard(8))
    send = add(body(1.1, 0.9, lean=12, chest=12, head=-16, twist=34), ft("L", 0.7, -1.5), ft("R", 0.6, 1.2, 30), hand("R", 0.9, -3.5, 7.0), hand("L", 3.3, 0.7, 6.4), OPEN, flat("R", -60), beard(-34, 24))
    c["ShoalStorm"] = Clip(2.0, key(0, rest, 0.3, draw, "s", 0.8, add(draw, body(0.05, twist=8)), "s", 1.06, pull, "s", 1.2, send, "hit", 1.3, add(send, body(0.08, 0.1)), "out", 1.66, add(send, beard(6, -8)), "s", 2.0, rest, "s"),
                           [(1.06, "windup_end"), (1.2, "impact:SlamLight")], beat=ring, shake=(1.22, 1.62, 1.6))
    # Pearl Shell: one arm above, one below, held open like a shell; they snap shut
    low = add(body(0.9, 0, chest=6, head=-8), wide(0.75), hands(3.9, -0.9, 6.2), OPEN, beard(-10, 10))
    jaws = add(body(0.7, -0.4, lean=-4, chest=-12, head=-8, tilt=6), wide(0.8, 0.3), hand("R", 1.1, -1.4, 9.4, (1, 0.4, -0.3)), hand("L", 1.4, -1.9, 3.3, (1, 0.5, 0.2)), OPEN, flat("R", -50), flat("L", 40), beard(-22, 16))
    snap = add(body(1.3, 0.7, lean=14, chest=18, head=-14), wide(0.9, 0.3), hand("R", 0.1, -3.2, 6.0, (1, 0.2, 0.3)), hand("L", 0.1, -3.2, 5.0, (1, 0.2, -0.3)), FIST, beard(24, -4))
    c["PearlShell"] = Clip(2.0, key(0, rest, 0.32, low, "s", 0.82, jaws, "s", 1.06, add(jaws, body(-0.08, -0.15, chest=-5)), "s", 1.2, snap, "hit", 1.3, add(snap, body(0.12, chest=4)), "out", 1.62, snap, "s", 2.0, rest, "s"),
                           [(1.06, "windup_end"), (1.2, "impact:SlamHeavy:0.6")], shake=(1.24, 1.56, 1.8))
    # Drowned Shore: a 3 s channel: he drags the sea out of the floor, inch by inch, holds it over his head and brings it all down
    dip = add(body(1.45, 0.4, lean=30, chest=28, head=-24), wide(0.95), hands(2.2, -1.9, 1.7), OPEN, flats(30), beard(14))
    drag = add(body(1.1, 0.1, lean=14, chest=16, head=-10), wide(0.95), hands(2.7, -1.9, 4.2), OPEN, flats(-10), beard(4, 8))
    hoist = add(body(0.6, -0.2, chest=-8, head=-14), wide(0.95), hands(3.6, -1.0, 7.2), OPEN, flats(-50), beard(-14, 16))
    crown = add(body(0.15, -0.45, lean=-8, chest=-24, head=-24), wide(0.9), hands(2.2, 0.2, 9.5, (1, 0.4, -0.3)), OPEN, flats(-60), beard(-30, 26))
    drown = add(body(1.6, 0.8, lean=32, chest=30, head=-34), ft("L", 1.1, -0.7, 0, 12), ft("R", 0.9, 0.7, 20, 12), hands(1.5, -2.7, 1.5), OPEN, flats(-60), beard(30, 10))
    c["DrownedShore"] = Clip(3.8, key(0, rest, 0.45, dip, "s", 0.7, add(dip, body(0.06)), "s", 1.35, drag, "s", 1.55, add(drag, body(0.1, chest=5)), "s", 2.15, hoist, "s", 2.3, add(hoist, body(0.1, chest=4)), "s", 2.7, crown, "s",
                                 2.86, add(crown, body(-0.08, chest=-5)), "s", 3.0, drown, "hit", 3.12, add(drown, body(0.1)), "out", 3.45, drown, "s", 3.8, rest, "s"),
                             [(2.86, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(0.5, 2.8, 1.5))
    # Entrance: the whirlpool turns him up out of the floor, arms round himself, and he throws the water off
    under = add(up(-9.5), spin(-400), body(0.6, 0, chest=20, head=20), hands(0.5, -1.6, 6.0, (1, 0.2, 0)), FIST, beard(14))
    rise = add(up(0.5), spin(-30), body(0.3, 0, chest=12, head=14), air(), hands(0.6, -1.7, 6.6, (1, 0.2, 0)), FIST, beard(10))
    land = add(body(1.4, 0.2, lean=12, chest=18, head=4), wide(0.95), hands(1.3, -1.9, 4.4), FIST, beard(10))
    flex = add(body(0.6, -0.3, lean=-4, chest=-20, head=-22), wide(0.8), hands(3.5, -0.7, 7.8, (0.4, 0.4, -1)), FIST, beard(-30, 28))
    c["Entrance"] = Clip(2.1, key(0, under, 0.62, rise, "out", 0.8, land, "hit", 0.94, add(land, body(0.1)), "out", 1.24, flex, "back", 1.75, add(flex, body(0.04, chest=-3)), "s", 2.1, rest, "s"),
                         [(0.8, "land:SlamHeavy:0.6"), (1.24, "roar")], shake=(1.24, 1.7, 1.8))
    # Phase 2: beats his chest twice and roars the sea up behind him
    beatl = add(body(0.7, 0, chest=-6, head=-10, twist=12), wide(0.7), hand("L", 0.2, -2.0, 6.7, (1, 0, 0.3)), hand("R", 2.8, -0.9, 7.0, (0.6, 0.4, -0.8)), FIST, beard(-8))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.18, mirror(beatl), "s", 0.3, beatl, "hit", 0.42, mirror(beatl), "hit", 0.62, flex, "back", 1.02, add(flex, body(0, 0, chest=-4)), "s", 1.4, rest, "s"),
                       [(0.3, "thump"), (0.42, "thump"), (0.62, "roar")], shake=(0.62, 1.05, 2.4))
    # Phase 3: a leap, and the floor breaks under both fists
    crouch = add(body(1.45, 0.1, lean=20, chest=24, head=-18), wide(0.8), hands(2.6, 1.1, 3.6), FIST, beard(8))
    leap = add(up(2.6), body(0.2, -0.3, lean=-10, chest=-24, head=-12), air((0.3, 0.6, 0.7, 50), (0.3, 0.9, 0.9, 56)), hands(1.2, 0.2, 9.4, (1, 0.4, -0.2)), FIST, beard(-20, 20))
    pound = add(body(1.6, 0.6, lean=30, chest=32, head=-36), wide(1.1), hands(1.2, -2.6, 1.3), FIST, beard(28, 16))
    c["Phase3"] = Clip(1.7, key(0, rest, 0.3, crouch, "s", 0.52, leap, "out", 0.6, add(leap, up(0.1)), "s", 0.76, pound, "hit", 0.9, add(pound, body(0.08)), "out", 1.14, flex, "back", 1.42, flex, "s", 1.7, rest, "s"),
                       [(0.76, "impact:SlamHeavy"), (1.14, "roar")], shake=(1.12, 1.45, 2.2))
    hit = add(body(0.45, -0.7, lean=-12, chest=-20, head=-22, twist=20), ft("L", 0.3, -0.3), ft("R", 0.4, 1.0), hand("L", 3.2, -1.6, 7.0), hand("R", 3.4, -0.4, 6.0), OPEN, beard(-34, 20))
    sag = add(body(1.0, 0.2, lean=14, chest=22, head=20, tilt=8), wide(0.6, 0.3), hands(2.2, -1.7, 3.6), beard(-6))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.08, -0.1)), "s", 0.66, sag, "s", 1.1, rest, "s"))
    # Death: one hand to the sky, his knees go, and he ends on his hands like the tide going out
    reach = add(body(0.7, 0, chest=-10, head=-28, twist=-10), wide(0.5, 0.2), hand("R", 1.2, -1.6, 9.0, (1, 0.3, 0)), hand("L", 1.2, -1.9, 5.2), OPEN, beard(-10))
    knees = add(body(1.75, 0.1, lean=6, chest=20, head=20), ft("L", 0.5, 1.3, 72), ft("R", 0.5, 1.3, 72), hands(2.3, -1.2, 2.9), beard(-8))
    down = add(body(2.05, 0.5, lean=44, chest=24, head=14), ft("L", 0.6, 1.8, 78), ft("R", 0.6, 1.7, 78), hands(1.6, -3.0, 1.0, (1, 0.4, 0.2)), OPEN, flats(-60), beard(6, 10))
    c["Death"] = Clip(1.7, key(0, rest, 0.18, hit, "out", 0.5, reach, "s", 0.68, add(reach, body(-0.05)), "s", 0.92, knees, "hit", 1.08, add(knees, body(chest=5, head=5)), "s", 1.34, down, "hit", 1.44, add(down, body(-0.08)), "out", 1.7, down, "s"),
                      [(0.92, "collapse"), (1.34, "fall:SlamHeavy:0.8")])
    return c
