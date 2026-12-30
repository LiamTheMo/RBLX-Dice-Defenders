"""Black Ferryman: Black Wave, Drowned Lantern and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt. The pole is skinned to Hand_R; AIMS points it
(rest = straight up, the lamp at the top, 5.5 below the fist to its foot). Right arm 2.2 long from (1.15, 0, 6.65), left wrist rests at (1.95, -0.15, 4.2)."""
BLEND = "RB8_BlackFerryman/RB8_BlackFerryman.blend"
STEM, ANKLE, TOE = "../r3/black_ferryman", 0.65, 1.2
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
AIMS = {"Hand_R": Vector((0, 0, 1))}
FOLLOW = ("Hand_L",)


def cloth(a, b=0):
    return {"CoatB": (a, 0, 0), "Coat_L": (a * 0.4, -b, 0), "Coat_R": (a * 0.4, b, 0), "SashA": (-a * 0.6, 0, 0), "Cape": (a * 0.4, 0, 0), "CapeB": (a * 0.6, 0, 0)}


def pole(x, y, z, d, e=(1.0, 0.5, -0.3)):
    return armed("R", x, y, z, d, e)


def CLIPS():
    rest, c = {}, {}
    still = pole(2.15, -1.0, 5.6, (0, 0, 1))
    # Black Wave: leans the pole far back like a man about to push off, and shoves the whole river at them
    reach = add(body(0.6, -0.5, lean=-2, chest=-6, head=-4, twist=-34), wide(0.5, 0.5), pole(2.3, 0.6, 6.2, (0.5, 0.55, 0.7)), hand("L", 0.2, -1.6, 6.0, (1, -0.2, 0)), cloth(4, 4))
    heave = add(reach, body(0.3, -0.2, twist=-8))
    shove = add(body(1.7, 0.9, lean=18, chest=16, head=-26, twist=32), ft("R", 0.6, -1.3), ft("L", 0.6, 1.0, 26), pole(0.2, -2.3, 4.9, (-0.95, -0.4, 0.1), (1, 0.4, 0.2)), hand("L", 2.5, -0.2, 5.4), OPEN, cloth(40, 14))
    c["BlackWave"] = Clip(2.2, key(0, rest, 0.45, reach, "s", 0.95, heave, "s", 1.28, add(heave, body(0.05, -0.08)), "s", 1.4, shove, "hit", 1.52, add(shove, body(0.08)), "out", 1.84, shove, "s", 2.2, rest, "s"),
                          [(1.28, "windup_end"), (1.4, "impact:SlamHeavy:0.8")])
    # Drowned Lantern: lifts the lamp high, breathes on it, and lets it down over the water
    raise_ = add(body(-0.1, -0.1, chest=-10, head=-22), wide(0.3, 0.1), pole(1.4, -1.0, 8.0, (0.05, -0.05, 1), (1, 0.4, 0)), hand("L", 1.9, -0.6, 4.8), cloth(4, 6))
    pray = add(raise_, body(0.05, 0, head=6), hand("L", 0.5, -1.7, 7.0, (1, -0.1, -0.2)))
    lower = add(body(0.9, 0.5, lean=10, chest=12, head=-8), ft("L", 0.4, -1.0), ft("R", 0.4, 0.6, 14), pole(1.0, -1.9, 5.6, (-0.05, -0.75, 0.66), (1, 0.4, 0.1)), hand("L", 2.3, -1.4, 6.4), OPEN, cloth(24, 10))
    c["DrownedLantern"] = Clip(2.2, key(0, rest, 0.4, raise_, "s", 0.75, pray, "s", 1.28, add(pray, body(0, 0, chest=-3)), "s", 1.4, lower, "hit", 1.54, add(lower, body(0.05)), "out", 1.84, lower, "s", 2.2, rest, "s"),
                               [(1.28, "windup_end"), (1.4, "impact:SlamLight")])
    # Entrance: rises out of the water, hat first, and lifts his head
    under = add(up(-7.5), body(0.3, 0, chest=10, head=30), still)
    bow = add(body(0.3, 0, chest=10, head=30), still, hand("L", 1.6, -0.6, 4.0))
    look = add(body(0.1, 0, lean=-2, chest=-6, head=-14), wide(0.3), still, hand("L", 2.4, -0.8, 5.0), OPEN, cloth(10, 10))
    c["Entrance"] = Clip(2.4, key(0, under, 0.2, under, "s", 1.05, bow, "s", 1.3, bow, "s", 1.6, look, "back", 1.95, look, "s", 2.4, rest, "s"), [(1.6, "roar")])
    call = add(body(0.2, 0, lean=-4, chest=-20, head=-24), wide(0.6, 0.2), pole(1.9, -0.5, 7.8, (0.3, 0.1, 1), (1, 0.3, 0)), hand("L", 2.8, -0.7, 7.4), OPEN, cloth(18, 20))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.3, bow, "s", 0.48, bow, "s", 0.64, call, "back", 1.08, call, "s", 1.4, rest, "s"), [(0.64, "roar")], shake=(0.62, 1.1, 1.4))
    hit = add(body(0.4, -0.7, lean=-8, chest=-14, head=-18, twist=22), ft("L", 0.2, -0.2), ft("R", 0.3, 0.9), pole(2.4, -0.3, 6.2, (0.5, 0.3, 1)), hand("L", 2.4, -1.1, 6.0), OPEN, cloth(-14, 10))
    lean_ = add(body(1.0, 0.3, lean=10, chest=18, head=6), wide(0.4, 0.3), pole(1.6, -1.6, 5.6, (0, 0, 1)), hand("L", 1.0, -1.6, 5.2, (1, -0.2, 0)), cloth(4))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, lean_, "s", 1.1, rest, "s"))
    # Death: bows, tips his head once, and the water takes him back
    c["Death"] = Clip(2.0, key(0, rest, 0.16, hit, "out", 0.5, lean_, "s", 0.8, bow, "s", 1.0, add(bow, body(0, 0, head=6)), "s", 1.7, add(up(-7.8), bow), "in", 2.0, add(up(-9), bow), "s"), [(0.8, "knee"), (1.6, "fall")])
    return c
