"""Briar Sentinel: Root Lash, Thorn Orbs, Leech Buds, Lotus Cannon and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Rest wrists (2.45, -0.05, 4.35), shoulders (1.7, 0.1, 7.05), arms 2.9 long, hips at 4.6; the root arm and the lotus are his LEFT."""
BLEND = "W4B2_BriarSentinel/W4B2_BriarSentinel.blend"
STEM, ANKLE, TOE = "briar_sentinel", 0.95, 1.6
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def CLIPS():
    rest = {}
    c = {}
    # Root Lash: the root arm goes up behind his head and is driven into the floor to the wrist
    wind = add(body(0.7, -0.4, chest=-4, head=-6, twist=30), ft("L", 0.6, 0.6, 0, 16), ft("R", 0.6, -0.6), hand("L", 2.9, 1.3, 6.8), hand("R", 1.3, -2.2, 6.4), flat("R", -50), grip("L", 34))
    high = add(body(0.2, -0.6, lean=-8, chest=-16, head=-14, twist=34), ft("L", 0.6, 0.6, 16, 16), ft("R", 0.6, -0.7), hand("L", 1.9, 0.8, 9.6, (1, 0.5, 0)), hand("R", 1.0, -2.4, 6.2), flat("R", -50), grip("L", 34))
    drive = add(body(2.1, 0.8, lean=26, chest=24, head=-34, twist=-26), ft("L", 0.6, -1.4), ft("R", 0.7, 1.6, 44, 6), hand("L", 0.7, -2.9, 1.2), hand("R", 2.8, 1.3, 5.6), OPEN, grip("L", 60))
    c["RootLash"] = Clip(2.0, key(0, rest, 0.34, wind, "s", 0.56, wind, "s", 0.92, high, "s", 1.06, add(high, body(-0.08, -0.1, chest=-4)), "s", 1.2, drive, "hit", 1.32, add(drive, body(0.1)), "out", 1.66, add(drive, body(0.04, twist=6)), "s", 2.0, rest, "s"),
                         [(1.06, "windup_end"), (1.2, "impact:SlamHeavy:0.8")], shake=(1.26, 1.62, 1.6))
    # Thorn Orbs: both palms lift something very heavy out of the ground, let it hang, and turn over
    under = add(body(1.7, 0.3, lean=18, chest=20, head=-10), wide(0.8), hands(1.9, -2.2, 2.6), OPEN, flats(-50, 0, 30))
    carry = add(body(0.6, -0.2, lean=-2, chest=-8, head=-12), wide(0.8), hands(2.9, -1.4, 7.4), OPEN, flats(-60, 0, 30))
    aloft = add(body(0.1, -0.4, lean=-6, chest=-18, head=-20), wide(0.7), hands(2.5, -0.5, 9.4, (1, 0.4, -0.3)), OPEN, flats(-60))
    let = add(body(1.4, 0.8, lean=16, chest=20, head=-18), ft("L", 0.8, -0.9), ft("R", 0.8, 0.9, 20), hands(2.0, -2.9, 4.0), OPEN, flats(40))
    c["ThornOrbs"] = Clip(2.0, key(0, rest, 0.3, under, "s", 0.44, add(under, body(0.08)), "s", 0.78, carry, "s", 1.02, aloft, "s", 1.08, add(aloft, body(-0.05)), "s", 1.2, let, "hit", 1.3, add(let, body(0.1)), "out", 1.64, let, "s", 2.0, rest, "s"),
                          [(1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.7")], shake=(0.4, 0.98, 1.8))
    # Leech Buds: his good hand takes seeds out of the lotus on his shoulder, he looks at them, and sows them in one wide sweep
    pick = add(body(0.4, 0, chest=6, head=8, twist=22), wide(0.4, 0.2), hand("R", -1.5, -1.0, 7.7, (0.7, -0.6, 0.6)), hand("L", 2.6, 0.4, 5.0), grip("R", 40))
    look = add(body(0.6, 0, chest=8, head=16, twist=6), wide(0.5, 0.2), hand("R", 0.3, -2.2, 6.7), hand("L", 2.5, 0.2, 4.8), grip("R", 30), flat("R", -30))
    cock = add(body(0.9, -0.2, chest=4, head=-4, twist=44), ft("L", 0.6, 0.6, 0, 14), ft("R", 0.5, -0.9), hand("R", -1.6, -1.8, 6.3, (0.6, -0.6, 0.6)), hand("L", 3.0, 0.9, 5.4), grip("R", 40))
    sow = add(body(1.3, 0.5, lean=8, chest=10, head=-10, twist=-40), ft("L", 0.6, 0.9, 24), ft("R", 0.7, -1.5, 0, 14), hand("R", 3.2, -2.0, 5.8), hand("L", 1.6, -1.7, 5.0), OPEN, flat("R", 0, 40))
    c["LeechBuds"] = Clip(2.0, key(0, rest, 0.3, pick, "s", 0.44, add(pick, body(0.04, head=3)), "s", 0.72, look, "s", 0.84, look, "s", 1.06, cock, "s", 1.2, sow, "hit", 1.34, add(sow, body(0.08, twist=-8)), "out", 1.64, sow, "s", 2.0, rest, "s"),
                          [(1.06, "windup_end"), (1.2, "impact:SlamLight")])
    # Lotus Cannon: a 3 s channel: side on, the root arm braced with the other hand, everything shakes harder until it goes off and throws him back
    plant = add(body(1.3, 0, lean=6, chest=6, head=-6, twist=-40), ft("L", 0.9, -1.3), ft("R", 1.0, 1.2, 0, 26), hand("L", 0.9, -3.0, 5.4), hand("R", 0.6, -1.5, 5.6), OPEN)
    brace = add(body(1.5, 0.2, lean=6, chest=4, head=-8, twist=-48), ft("L", 0.9, -1.5), ft("R", 1.0, 1.3, 0, 26), hand("L", 0.5, -3.9, 7.2), hand("R", -0.5, -2.3, 6.8), OPEN, flat("L", -60))
    strain = add(body(1.75, 0.5, lean=10, chest=8, head=-12, twist=-48), ft("L", 0.9, -1.5), ft("R", 1.0, 1.3, 0, 26), hand("L", 0.5, -4.0, 7.0), hand("R", -0.5, -2.5, 6.6), OPEN, flat("L", -60))
    kick = add(body(1.2, -0.9, lean=-10, chest=-14, head=-6, twist=-36), ft("L", 0.9, -1.2, 0), ft("R", 1.0, 1.5, 0, 26), hand("L", 0.9, -3.3, 8.6), hand("R", 0.2, -2.0, 7.4), OPEN, flat("L", -30))
    c["LotusCannon"] = Clip(3.8, key(0, rest, 0.45, plant, "s", 0.9, brace, "s", 1.5, add(brace, body(0.1)), "s", 2.2, strain, "s", 2.86, add(strain, body(0.12, 0.1)), "s", 3.0, kick, "hit", 3.12, add(kick, body(0.06, -0.15)), "out", 3.5, add(kick, body(0.1, 0.2, chest=6)), "s", 3.8, rest, "s"),
                            [(2.86, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(0.9, 2.9, 2.0))
    # Entrance: folded up inside the lotus, he unfolds with it and takes one step
    seed = add(body(2.4, 0.1, lean=30, chest=34, head=30), ft("L", 0.1, -0.2, 20), ft("R", 0.1, 0.6, 40), hands(0.4, -2.2, 3.6, (1, -0.2, 0)), FIST)
    open_ = add(body(0.3, -0.2, lean=-4, chest=-18, head=-22), wide(0.3), hands(3.3, -0.6, 7.6), OPEN, flats(-40))
    pace = add(body(1.0, 0.3, lean=6, chest=10, head=-10), ft("L", 0.5, -1.5), ft("R", 0.5, 1.1, 30), hands(2.7, -1.0, 4.4), FIST)
    c["Entrance"] = Clip(2.1, key(0, seed, 0.35, add(seed, body(0.06)), "s", 0.8, open_, "back", 1.15, add(open_, body(0, 0, chest=-4)), "s", 1.45, pace, "hit", 1.7, pace, "s", 2.1, rest, "s"), [(0.8, "bloom"), (1.45, "land:SlamHeavy:0.6")])
    # Phase 2: grips the root shoulder and tears the growth loose
    clutch = add(body(1.0, 0.2, lean=10, chest=24, head=22, twist=14), wide(0.5), hand("R", -1.2, -1.2, 6.9, (0.7, -0.6, 0.6)), hand("L", 2.0, -1.6, 4.4), grip("R", 50))
    rip = add(body(0.6, -0.3, lean=-6, chest=-20, head=-26, twist=-26), wide(0.8), hand("R", 3.2, -0.8, 7.4), hand("L", 3.3, 0.3, 7.0), OPEN)
    c["Phase2"] = Clip(1.4, key(0, rest, 0.4, clutch, "s", 0.56, rip, "back", 1.0, add(rip, body(0.05, chest=-4)), "s", 1.4, rest, "s"), [(0.56, "roar")], shake=(0.12, 1.05, 2.0))
    # Phase 3: both hands into the ground and the tree comes up behind him with his arms
    bury = add(body(2.3, 0.5, lean=30, chest=30, head=-14), wide(1.0), hands(1.4, -2.4, 0.9), FIST)
    tree = add(body(0.1, -0.4, lean=-6, chest=-22, head=-26), wide(0.8), hands(2.6, 0.2, 9.5, (1, 0.5, 0)), OPEN)
    c["Phase3"] = Clip(1.7, key(0, rest, 0.32, bury, "hit", 0.6, add(bury, body(0.08)), "s", 0.8, tree, "back", 1.3, add(tree, body(0, 0, chest=-3)), "s", 1.7, rest, "s"), [(0.32, "impact:SlamHeavy:0.6"), (0.8, "roar")], shake=(0.34, 1.3, 2.0))
    hit = add(body(0.4, -0.8, lean=-12, chest=-18, head=-20, twist=-20), ft("L", 0.3, 1.0), ft("R", 0.4, -0.3), hand("R", 3.0, -1.5, 7.0), hand("L", 3.0, 0.2, 5.8), OPEN)
    sag = add(body(1.0, 0.2, lean=14, chest=22, head=18, tilt=-8), wide(0.5, 0.3), hand("R", 0.4, -1.7, 6.0), hand("L", 2.5, -1.2, 3.4))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.06, -0.1)), "s", 0.66, sag, "s", 1.1, rest, "s"))
    # Death: he sinks to one knee, looks at his own hand and stays there: wood
    knee = add(body(2.0, 0.1, lean=4, chest=10, head=10), ft("L", 0.4, -1.0), ft("R", 0.2, 1.9, 70), hand("R", 1.4, -2.0, 5.0), hand("L", 2.0, -1.7, 3.6))
    gaze = add(body(2.1, 0.15, lean=6, chest=16, head=22, twist=6), ft("L", 0.4, -1.0), ft("R", 0.2, 1.9, 70), hand("R", 0.5, -2.1, 5.4), hand("L", 1.7, -1.9, 3.2), OPEN, flat("R", -50))
    c["Death"] = Clip(1.7, key(0, rest, 0.18, hit, "out", 0.4, hit, "s", 0.76, knee, "hit", 0.88, add(knee, body(0.08, chest=5)), "out", 1.3, gaze, "s", 1.7, gaze, "s"), [(0.76, "collapse"), (1.3, "still")])
    return c
