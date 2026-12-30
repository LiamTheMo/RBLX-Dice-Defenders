"""Humbaba, keeper of the cedars: Cedar Fist, Sap Heart and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Arms 3.5 long from (2.05, 0.15, 7.1), wrists rest at (3.35, -0.15, 3.9), hips at 4.3; heavy, slow, bark from head to toe."""
BLEND = "RB5_CedarKeeper/RB5_CedarKeeper.blend"
STEM, ANKLE, TOE = "../r3/cedar_keeper", 0.95, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def mane(a):
    """The needles down his back and the apron stream by a degrees; the boughs on his head shiver with them."""
    return {"Mane": (a, 0, 0), "ManeB": (a * 0.8, 0, 0), "Apron": (-a * 0.6, 0, 0), "Branch_L": (a * 0.2, -a * 0.25, 0), "Branch_R": (a * 0.2, a * 0.25, 0)}


def CLIPS():
    rest, c = {}, {}
    roar = add(body(0.5, -0.2, lean=-4, chest=-18, head=-24), wide(0.5, 0.2), hands(4.2, -1.2, 6.2), OPEN, mane(18))
    # Cedar Fist: hauls the right arm up like a felled trunk and lets the whole tree fall on them
    heft = add(body(0.8, -0.3, lean=4, chest=4, head=-6, twist=-34), wide(0.5, 0.5), hand("R", 3.4, 1.6, 4.4), hand("L", 2.6, -2.2, 5.4), FIST, mane(6))
    high = add(body(-0.1, -0.5, lean=-6, chest=-16, head=2, twist=-26), ft("L", 0.5, -0.9, 0), ft("R", 0.5, 0.7, 14), hand("R", 1.9, -0.2, 10.0, (1, 0.4, 0.2)), hand("L", 2.4, -2.4, 6.4), FIST, mane(4))
    fall = add(body(2.0, 1.0, lean=24, chest=26, head=-38, twist=22), ft("L", 0.7, -1.3), ft("R", 0.7, 0.9, 26), hand("R", 0.9, -3.4, 1.7, (1, 0.3, 0.4)), hand("L", 3.6, 0.9, 5.4), FIST, mane(36))
    c["CedarFist"] = Clip(2.2, key(0, rest, 0.4, heft, "s", 0.6, add(heft, body(0.08)), "s", 1.0, high, "s", 1.28, add(high, body(-0.04, -0.1, chest=-3)), "s", 1.4, fall, "hit", 1.5, add(fall, body(-0.14, chest=-3)), "out", 1.62, add(fall, body(0.05)), "s", 1.86, fall, "s", 2.2, rest, "s"),
                          [(1.28, "windup_end"), (1.4, "impact:SlamHeavy")])
    # Sap Heart: digs both hands into the bark over his heart and pulls it open
    dig = add(body(1.0, -0.1, lean=10, chest=18, head=-18), wide(0.5, 0.2), hands(0.55, -2.0, 6.4, (1, 0, -0.4)), OPEN, mane(4))
    strain = add(dig, body(0.3, 0, chest=6, head=-6))
    tear = add(body(0.3, 0.2, lean=-4, chest=-26, head=-24), wide(0.8, 0.3), hands(4.7, -0.9, 7.0, (0.6, 0.5, -0.4)), OPEN, mane(30))
    c["SapHeart"] = Clip(2.3, key(0, rest, 0.42, dig, "s", 0.9, strain, "s", 1.38, add(strain, body(0.1, 0, chest=3)), "s", 1.5, tear, "hit", 1.62, add(tear, body(0, 0, chest=-3)), "out", 1.96, tear, "s", 2.3, rest, "s"),
                         [(1.38, "windup_end"), (1.5, "impact:SlamLight")], shake=(0.5, 1.38, 1.6))
    # Entrance: a stump on the floor; it stands up, shakes the needles off and grins
    stump = add(body(2.6, 0.2, lean=26, chest=40, head=40), wide(0.4), hands(1.9, -2.6, 1.6, (1, 0.2, 0.4)), FIST)
    rise = add(body(1.0, 0.1, lean=8, chest=12, head=-2), wide(0.5, 0.2), hands(3.4, -1.0, 4.2))
    c["Entrance"] = Clip(2.4, key(0, stump, 0.5, stump, "s", 1.05, rise, "s", 1.3, roar, "back", 1.85, roar, "s", 2.4, rest, "s"), [(1.3, "roar:SlamLight:0.7")], shake=(0.2, 1.2, 1.2))
    low = add(body(1.2, 0, lean=12, chest=16, head=-16), wide(0.6, 0.2), hands(2.8, -1.6, 3.6), FIST, mane(4))
    c["Phase2"] = Clip(1.5, key(0, rest, 0.32, low, "s", 0.5, low, "s", 0.68, roar, "back", 1.12, roar, "s", 1.5, rest, "s"), [(0.68, "roar")], shake=(0.66, 1.15, 1.8))
    hit = add(body(0.5, -0.9, lean=-8, chest=-16, head=-20, twist=18), ft("L", 0.4, -0.2), ft("R", 0.5, 1.1), hand("L", 4.2, -1.4, 6.2), hand("R", 4.0, 0.2, 5.6), OPEN, mane(-16))
    sag = add(body(1.5, 0.3, lean=16, chest=22, head=8), wide(0.6, 0.3), hands(2.6, -1.8, 3.0), mane(6))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, sag, "s", 1.1, rest, "s"))
    # Death: down on both knees, one hand to the ground, and the lights go out: a stump again
    kneel = add(body(2.5, 0.1, lean=8, chest=16, head=-8), step("L", 0.4, 1.2, 0.2, 58), step("R", 0.4, 1.3, 0.2, 60), hand("L", 2.4, -2.2, 1.9), hand("R", 3.2, -0.8, 2.2), mane(6))
    done = add(body(2.8, 0.2, lean=20, chest=38, head=38), step("L", 0.4, 1.2, 0.2, 58), step("R", 0.4, 1.3, 0.2, 60), hands(1.8, -2.4, 1.4, (1, 0.2, 0.4)), mane(4))
    c["Death"] = Clip(1.9, key(0, rest, 0.16, hit, "out", 0.5, sag, "s", 0.85, kneel, "hit", 1.15, add(kneel, body(-0.1, 0, head=-14)), "s", 1.55, done, "s", 1.9, add(done, body(0.05)), "s"), [(0.85, "knee"), (1.55, "fall")])
    return c
