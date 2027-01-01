"""Ereshkigal (Ereshka): Key Turn, Ash Wings, Gate Lock and her life-cycle clips. Impacts sit on BossAbilityLib's CastAt. The key staff is skinned to Hand_R; AIMS points it
(rest = straight up, moon 4.6 above the fist, foot 5.6 below). Right arm 2.5 long from (1.05, 0, 6.6), left wrist rests at (2.0, -0.5, 4.6). She never hurries: still, still, and
then one hard thing."""
BLEND = "RB13_Ereshkigal/RB13_Ereshkigal.blend"
STEM, ANKLE, TOE = "../r3/ereshkigal", 0.75, 1.7
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
AIMS = {"Hand_R": Vector((0, 0, 1))}
FOLLOW = ("Hand_L",)
DEEP = -13.5


def cloak(back=0, out=0, hair=None):
    """The cloak thrown back / opened like wings by degrees; hair, keys and the front of the dress follow with less."""
    h = back * 0.4 if hair is None else hair
    p = {"Cape": (back, 0, 0), "CapeB": (back * 0.5, 0, 0), "Gown": (-back * 0.35, 0, 0), "Keys": (-back * 0.5, 0, 0)}
    for s in "LR":
        k = side(s)
        p.update({f"Side_{s}": (back, -k * out, 0), f"SideB_{s}": (back * 0.4, -k * out * 0.45, 0), f"Tail_{s}": (h, -k * out * 0.3, 0), f"TailB_{s}": (h * 0.6, -k * out * 0.2, 0)})
    return p


def staff(x, y, z, d=(0, 0, 1), e=(1.0, 0.5, -0.3), roll=0):
    return {**armed("R", x, y, z, d, e), "roll_Hand_R": (roll, 0, 0)}


def CLIPS():
    rest, c = {}, {}
    # Key Turn: she lays the staff level, slides it into a lock nobody sees, waits, and turns it
    level = add(body(0.3, -0.3, chest=-4, head=2, twist=-30), wide(0.3, 0.3), staff(1.6, 0.3, 5.7, (-0.1, -1, 0.04), (1, 0.6, 0)), hand("L", 0.5, -2.0, 5.6, (1, -0.2, 0)), cloak(8, 4))
    slide = add(body(0.35, 0.5, lean=6, chest=6, head=-10, twist=16), ft("L", 0.4, 0.7, 18), ft("R", 0.4, -1.1), staff(0.9, -2.1, 5.9, (-0.1, -1, 0.04), (1, 0.4, 0)), hand("L", 2.2, 0.0, 4.9, (1, 0.5, 0)), OPEN, cloak(26, 12))
    turn = {"roll_Hand_R": (-175, 0, 0)}
    c["KeyTurn"] = Clip(2.1, key(0, rest, 0.42, level, "s", 0.78, add(level, body(0.04, -0.08)), "s", 0.92, slide, "hit", 1.04, add(slide, body(-0.04)), "out", 1.18, add(slide, {"roll_Hand_R": (12, 0, 0)}), "s", 1.3, add(slide, turn, body(0.12), cloak(8, 10)), "hit", 1.64, add(slide, turn), "s", 1.86, add(level, turn, body(-0.1, 0.2, twist=16)), "s", 2.1, rest, "s"),
                        [(0.92, "stab"), (1.18, "windup_end"), (1.3, "impact:SlamHeavy:0.8")])
    # Ash Wings: draws the cloak shut over her face like a roosting owl, and opens it: the owls were under it
    roost = add(body(0.42, 0, lean=4, chest=22, head=28), wide(0.1, 0.1), staff(1.35, -1.5, 5.6, (-0.12, 0.02, 1)), hand("L", 0.1, -1.9, 6.7, (1, -0.1, 0.1)), cloak(-6, -16))
    fly = add(up(0.35), body(-0.1, 0, lean=-3, chest=-20, head=-16), air((0.1, 0.0, 0.1, 40), (0.1, 0.3, 0.2, 46)), staff(2.6, -0.4, 7.3, (0.42, 0.02, 0.92)), hand("L", 2.9, -0.5, 8.0), OPEN, cloak(38, 58))
    c["AshWings"] = Clip(2.2, key(0, rest, 0.45, roost, "s", 1.0, add(roost, body(0.08, 0, chest=3)), "s", 1.28, add(roost, body(0.14, 0, chest=5)), "s", 1.4, fly, "hit", 1.55, add(fly, cloak(-8, -14)), "out", 1.72, add(fly, cloak(4, 8)), "s", 1.9, add(fly, up(-0.1), cloak(-8, -14)), "s", 2.2, rest, "s"),
                         [(1.28, "windup_end"), (1.4, "impact:SlamLight")])
    # Gate Lock: lifts the key off the ground, holds it there so that everybody sees it, and sets it down
    lift = add(body(-0.1, -0.1, lean=-2, chest=-12, head=2), wide(0.3, 0.1), staff(0.6, -1.4, 8.0, (0, 0.04, 1), (1, 0.2, 0)), hand("L", 0.5, -1.5, 7.1, (1, 0.2, 0)), cloak(4, 6))
    plant = add(body(0.45, 0.2, lean=6, chest=14, head=-16), wide(0.4, 0.2), staff(0.5, -2.0, 5.6, (0, -0.03, 1), (1, 0.1, 0.2)), hand("L", 0.5, -2.0, 4.8, (1, 0.1, 0.2)), cloak(22, 40))
    c["GateLock"] = Clip(2.3, key(0, rest, 0.45, add(lift, body(0.4, 0)), "s", 0.95, lift, "s", 1.38, add(lift, body(-0.03, 0, chest=-2)), "s", 1.5, plant, "hit", 1.6, add(plant, body(0.06)), "out", 1.96, plant, "s", 2.3, rest, "s"),
                         [(1.38, "windup_end"), (1.5, "impact:SlamHeavy")])
    # Entrance: a moon comes up out of the floor, then the lamp, then she, eyes shut; one knock of the staff and she looks up
    asleep = add(body(0, 0, chest=6, head=22), staff(1.5, -1.5, 6.3), hand("L", 1.2, -1.7, 5.6, (1, 0, -0.1)), cloak(-2, -4))
    knock = add(body(0.35, 0.05, chest=2, head=-10), wide(0.2, 0.1), staff(1.7, -1.5, 5.6), hand("L", 2.2, -0.7, 4.8), OPEN, cloak(24, 26))
    c["Entrance"] = Clip(2.4, key(0, add(up(DEEP), asleep), 0.55, add(up(DEEP * 0.52), asleep), "s", 1.02, asleep, "s", 1.2, add(asleep, body(-0.05, 0, head=2), {"hand_R": (0, 0, 0.35)}), "s", 1.32, knock, "hit", 1.44, add(knock, body(0.05), cloak(-6)), "out", 1.9, add(knock, cloak(-12, -14)), "s", 2.4, rest, "s"),
                         [(1.32, "land:SlamHeavy:0.8")])
    # Phase 2: the first gate is behind her: one short knock, and she points at whoever did that; phase 3: the cloak is wings
    point = add(body(0.3, 0.2, lean=2, chest=-4, head=-8, twist=-24), ft("L", 0.3, -0.8), ft("R", 0.3, 0.6, 16), staff(2.2, -0.6, 5.6), hand("L", 1.0, -2.4, 6.7, (1, 0.1, -0.2)), cloak(26, 20))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.34, add(asleep, body(0.2)), "s", 0.52, add(asleep, body(0.22), {"hand_R": (0, 0, 0.4)}), "s", 0.64, point, "hit", 1.06, add(point, cloak(-8, -6)), "s", 1.4, rest, "s"), [(0.64, "roar")], shake=(0.62, 1.0, 1.4))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.36, roost, "s", 0.6, add(roost, body(0.12, 0, chest=4)), "s", 0.76, add(fly, up(0.9)), "back", 1.06, add(fly, up(1.1), cloak(-10, -18)), "s", 1.36, add(fly, up(1.2), cloak(4, 8)), "s", 1.8, rest, "s"), [(0.76, "roar")], shake=(0.2, 0.76, 1.8))
    hit = add(body(0.3, -0.6, lean=-7, chest=-12, head=-16, twist=20), ft("L", 0.2, -0.2), ft("R", 0.3, 0.8), staff(2.3, -0.3, 6.1, (0.4, 0.25, 1)), hand("L", 2.4, -1.3, 6.2), OPEN, cloak(-12, 8, -20))
    lean_ = add(body(0.4, 0.3, lean=8, chest=16, head=8), wide(0.3, 0.2), staff(1.2, -1.7, 5.55), hand("L", 0.9, -1.8, 5.1, (1, -0.2, 0)), cloak(4, 2))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, lean_, "s", 1.1, rest, "s"))
    # Death: down on one knee behind her own key, head bowed, and the floor takes her back; the moon goes under last
    kneel = add(body(1.1, 0.1, lean=4, chest=12, head=10), wide(0.2, 0.2), staff(0.5, -2.1, 5.6), hand("L", 0.5, -2.1, 4.8, (1, 0.1, 0)), cloak(12, 12), {"Gown": (-14, 0, 0)})
    bowed = add(kneel, body(0.05, 0, chest=8, head=24))
    c["Death"] = Clip(2.0, key(0, rest, 0.16, hit, "out", 0.46, lean_, "s", 0.78, kneel, "hit", 1.02, bowed, "s", 1.24, bowed, "s", 1.66, add(bowed, up(DEEP * 0.45)), "s", 2.0, add(bowed, up(DEEP)), "s"), [(0.78, "knee"), (1.4, "fall")])
    # Her film (Play/DropFilms/S11): slow, no marks. The cloak and the hair breathe all the time; the left hand is the one that feels
    air_ = lambda k: lambda t: {**{n: (k * w * math.sin(1.9 * t - d), 0, 0) for n, w, d in (("Cape", 1, 0), ("CapeB", 1.4, 0.8), ("Gown", -0.5, 0.4))},
                                **{n + "_" + q: (k * w * math.sin(1.9 * t - d + (q == "R") * 0.5), side(q) * 0.6 * k * w * math.sin(1.4 * t - d), 0) for q in "LR" for n, w, d in (("Side", 0.8, 0.2), ("SideB", 1.1, 0.9), ("Tail", 1.2, 0.5), ("TailB", 1.8, 1.2))}}
    calm = add(body(0, 0, chest=2, head=8), staff(1.9, -1.0, 5.6), hand("L", 2.0, -0.6, 4.7), cloak(2, 2))
    # Every night: lifts the staff, knocks once, and stands with her head bowed until the last gate has shut
    raised = add(body(-0.05, 0, chest=-6, head=-4), staff(1.5, -1.6, 7.0), hand("L", 1.4, -1.6, 5.4, (1, 0, -0.1)), cloak(0, 4))
    knocked = add(body(0.3, 0.05, chest=5, head=4), wide(0.2, 0.1), staff(1.5, -1.6, 5.6), hand("L", 1.4, -1.6, 4.9, (1, 0, -0.1)), OPEN, cloak(18, 20))
    c["FilmKnock"] = Clip(4.6, key(0, calm, 0.3, calm, "s", 0.8, raised, "s", 0.95, knocked, "hit", 1.25, add(knocked, cloak(-8, -8)), "s", 2.2, add(calm, body(0.05, 0, chest=3, head=8)), "s", 4.6, add(calm, body(0.08, 0, chest=5, head=16)), "s"), beat=air_(2.5))
    # Alone: something falls through the light. She looks up, holds out her hand as if she had forgotten how, and it lies in it
    alone = add(calm, body(0.08, 0, chest=5, head=16))
    up_ = add(body(-0.05, 0, lean=-2, chest=-10, head=-24), staff(2.1, -0.8, 5.6), hand("L", 1.9, -0.9, 4.9), cloak(2, 2))
    holds = add(body(0, 0.05, chest=-4, head=-12, twist=6), {HEAD: (0, 0, 16)}, staff(2.1, -0.8, 5.6), hand("L", 2.3, -2.6, 5.9, (1, -0.2, -0.4)), OPEN, cloak(4, 4))
    sees = add(body(0.04, 0.05, chest=4, head=21, twist=5), {HEAD: (0, 0, 17)}, staff(2.0, -0.9, 5.6), hand("L", 2.2, -2.5, 5.9, (1, -0.2, -0.4)), OPEN, cloak(4, 4))
    c["FilmPetal"] = Clip(4.8, key(0, alone, 0.8, alone, "s", 1.7, up_, "s", 2.3, add(up_, body(-0.02, 0, head=-2)), "s", 3.0, holds, "s", 3.4, add(holds, body(0, 0, head=6)), "s", 4.0, sees, "s", 4.8, add(sees, body(0.03, 0, head=2)), "s"), beat=air_(2.5))
    # She hears it first: her head comes up; she looks over her shoulder; the hand closes and goes to her heart
    listens = add(sees, body(-0.05, 0, chest=-6, head=-16))
    behind = add(body(0.1, 0, chest=-4, head=-6, twist=52), {HEAD: (0, 0, 40)}, staff(1.8, -0.7, 5.6), hand("L", 0.6, -1.7, 5.7, (1, -0.2, -0.2)), cloak(10, 8))
    c["FilmHears"] = Clip(3.6, key(0, sees, 0.7, sees, "s", 1.0, listens, "out", 1.6, add(listens, body(0.02)), "s", 2.3, behind, "s", 3.0, add(behind, body(0.05, 0, chest=-3)), "s", 3.6, add(behind, body(0.15, 0, chest=2), cloak(6, 6)), "s"), beat=air_(4))
    # The hand with the petal stays at her heart, the other one lifts the staff and plants it: the cloak is wings
    guard = add(body(0.2, 0, chest=2, head=-4), wide(0.3, 0.2), staff(1.9, -1.0, 5.7), hand("L", 0.6, -1.8, 5.5, (1, -0.2, -0.2)), cloak(10, 8))
    high = add(body(-0.1, -0.1, lean=-3, chest=-12, head=-8), wide(0.3, 0.2), staff(1.5, -1.2, 8.5, (0, 0.04, 1)), hand("L", 0.6, -1.8, 5.5, (1, -0.2, -0.2)), cloak(4, 2))
    stands = add(body(0.5, 0.2, lean=5, chest=10, head=-14), wide(0.5, 0.3), staff(1.5, -2.0, 5.6, (0, -0.03, 1)), hand("L", 0.6, -1.9, 5.3, (1, -0.2, -0.2)), cloak(46, 66, 20))
    c["FilmWings"] = Clip(3.8, key(0, guard, 0.4, guard, "s", 1.1, high, "s", 1.55, add(high, body(-0.03, 0, chest=-2)), "s", 1.7, stands, "hit", 1.85, add(stands, body(0.06), cloak(-10, -14)), "out", 2.3, add(stands, cloak(2, 4)), "s", 3.0, add(stands, cloak(-8, -10)), "s", 3.8, add(stands, cloak(0, 2)), "s"), beat=air_(5))
    # It comes down on the gates and she holds them; the keys go; she turns the staff in a lock nobody sees
    braced = add(body(0.9, 0.6, lean=14, chest=14, head=-22), ft("L", 0.5, -1.4), ft("R", 0.4, 1.5, 22), staff(1.0, -2.5, 5.4, (0, -0.1, 1)), hand("L", 0.4, -2.4, 6.4, (1, 0.1, -0.2)), cloak(2, 40, 6))
    pushed = add(braced, body(0.25, -0.7, chest=6, head=-4), cloak(5, 8))
    sends = add(body(0.5, 0.1, lean=4, chest=-6, head=-10, twist=20), ft("L", 0.5, -1.0), ft("R", 0.4, 1.2, 16), staff(1.4, -1.9, 5.6, (0, -0.05, 1)), hand("L", 3.2, -1.7, 7.4, (1, 0.3, -0.3)), OPEN, cloak(34, 50))
    turned_ = add(body(0.35, 0.3, lean=6, chest=8, head=-10, twist=6), ft("L", 0.5, -1.0), ft("R", 0.4, 1.1, 14), staff(1.0, -2.3, 5.6, (0, -0.03, 1), roll=-150), hand("L", 1.6, -2.4, 6.2, (1, 0.2, -0.2)), OPEN, cloak(24, 30))
    c["FilmHolds"] = Clip(4.4, key(0, add(stands, cloak(-28, -16, -10)), 0.35, add(stands, body(0.1), cloak(-28, -16, -10)), "s", 0.5, pushed, "hit", 0.9, braced, "s", 1.3, pushed, "s", 1.6, braced, "s", 1.95, sends, "out", 3.0, add(sends, cloak(-10, -14)), "s", 3.2, turned_, "hit", 3.6, add(turned_, body(-0.05), cloak(-10, -12)), "s", 4.4, add(turned_, body(-0.2, 0, chest=-6), cloak(-18, -24)), "s"), beat=air_(5))
    # Is it still there? Opens the hand, watches it fly off, follows it a step
    looks = add(body(0.05, 0.05, chest=6, head=12), {HEAD: (0, 0, 12)}, staff(2.1, -0.7, 5.6), hand("L", 1.4, -2.2, 5.7, (1, -0.2, -0.3)), cloak(4, 4))
    shows = add(body(0.05, 0.05, chest=5, head=8), {HEAD: (0, 0, 22)}, staff(2.1, -0.7, 5.6), hand("L", 2.3, -2.6, 6.0, (1, -0.2, -0.4)), OPEN, cloak(4, 4))
    after = add(body(0.02, 0.1, lean=2, chest=-6, head=-12), ft("L", 0.1, -0.8), ft("R", 0.1, 0.5, 12), staff(2.2, -0.5, 5.6), hand("L", 2.4, -3.0, 6.5, (1, -0.2, -0.5)), OPEN, cloak(6, 4))
    c["FilmGoes"] = Clip(4.2, key(0, looks, 0.5, looks, "s", 1.0, shows, "s", 1.6, add(shows, body(0.02, 0, head=2)), "s", 2.3, add(shows, body(-0.03, 0, chest=-6, head=-14)), "s", 3.2, after, "s", 4.2, add(after, body(-0.02, 0, head=-2)), "s"), beat=air_(2.5))
    # Light: she has to shade her eyes, looks again, and lowers the hand
    shade = add(body(0.12, -0.1, lean=-3, chest=-4, head=6, twist=-10), staff(2.2, -0.5, 5.6), hand("L", 0.5, -2.3, 9.0, (1, -0.3, -0.2)), OPEN, cloak(12, 8))
    asks = add(body(0, 0.1, lean=2, chest=-8, head=-8), ft("L", 0.1, -0.7), ft("R", 0.1, 0.5, 10), staff(2.2, -0.5, 5.6), hand("L", 1.4, -3.3, 6.6, (1, -0.1, -0.5)), OPEN, cloak(8, 6))
    c["FilmLight"] = Clip(3.8, key(0, add(after, body(0.02, 0, head=2)), 0.35, after, "s", 0.9, shade, "s", 1.5, add(shade, body(0.02, 0, head=2)), "s", 2.3, add(body(0, 0, chest=-6, head=-8), staff(2.2, -0.5, 5.6), hand("L", 1.6, -2.0, 6.0), OPEN, cloak(8, 6)), "s", 3.1, asks, "s", 3.8, add(asks, body(-0.02, 0, head=-2)), "s"), beat=air_(4))
    return c
