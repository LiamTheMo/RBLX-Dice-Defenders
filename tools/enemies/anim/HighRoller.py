"""High Roller: Reel Drop, Token Rain, Jackpot Punch, Lucky Doors and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Rest wrists (2.2, -0.1, 4.6), shoulders (1.3, 0, 6.85), arms 2.4 long; the gauntlet with its lever sits on the right forearm."""
BLEND = "RB2_HighRoller/RB2_HighRoller.blend"
STEM, ANKLE, TOE = "../r2/high_roller", 0.75, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def coat(a, b=0):
    """The coat tails stream back by a degrees, b opens them."""
    return {"CoatB": (a, 0, 0), "Coat_L": (a * 0.4, -b, 0), "Coat_R": (a * 0.4, b, 0)}


def pull(deg):
    return {"Lever": (deg, 0, 0)}


def CLIPS():
    rest, c = {}, {}
    # the gauntlet held up before his chest, the left hand on the red ball
    aim = add(body(0.5, 0, chest=2, head=6, twist=14), wide(0.4, 0.3), hand("R", 1.5, -1.9, 5.9, (1, -0.4, -0.2)), hand("L", -0.9, -2.1, 7.0, (1, -0.4, -0.1)), grip("L", 30), coat(4))
    yank = add(body(1.0, 0.1, lean=6, chest=10, head=-4, twist=22), wide(0.5, 0.4), hand("R", 1.5, -1.9, 5.7, (1, -0.4, -0.2)), hand("L", -0.8, -2.2, 5.4, (1, -0.4, -0.1)), grip("L", 40), pull(70), coat(12, 4))
    # Reel Drop: pulls the lever, looks up, and brings the gauntlet down like a gavel on the bar
    up_ = add(body(-0.1, -0.4, lean=-4, chest=-18, head=-12, twist=-18), ft("L", 0.3, -0.4, 6), ft("R", 0.4, 0.6, 10), hand("R", 1.5, -0.2, 9.0, (1, 0.4, 0)), hand("L", 2.4, -1.2, 5.4), OPEN, FIST, coat(8, 8))
    slam = add(body(1.7, 0.9, lean=16, chest=22, head=-22, twist=18), ft("L", 0.5, 0.9, 24), ft("R", 0.6, -1.3), hand("R", 0.9, -2.5, 3.6), hand("L", 2.7, 1.0, 5.8), FIST, coat(34, 14))
    c["ReelDrop"] = Clip(2.0, key(0, rest, 0.26, aim, "s", 0.4, yank, "hit", 0.56, yank, "s", 0.9, up_, "s", 1.08, add(up_, body(-0.03, chest=-3)), "s", 1.2, slam, "hit", 1.3, add(slam, body(0.1)), "out", 1.62, slam, "s", 2.0, rest, "s"),
                         [(0.4, "lever"), (1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.7")])
    # Token Rain: digs a fistful out of his coat and throws it over his shoulder at them without looking
    dig = add(body(0.4, 0.1, chest=6, head=12, twist=-24), wide(0.3, 0.2), hand("L", 0.6, -1.3, 4.6, (1, 0.2, 0)), hand("R", 2.4, -0.3, 4.8), FIST)
    toss = add(body(0.3, -0.2, chest=2, head=6, twist=-30), wide(0.3, 0.2), hand("L", 0.8, -1.9, 5.4, (1, 0, -0.3)), hand("R", 2.4, -0.3, 4.9), FIST, coat(6))
    fling = add(body(0.4, 0.4, lean=2, chest=-14, head=-10, twist=26), ft("L", 0.5, -1.1), ft("R", 0.3, 0.6, 18), hand("L", 2.4, -1.4, 8.3), hand("R", 2.6, 0.5, 5.2), grip("L", -40), grip("R", 34), coat(24, 12))
    c["TokenRain"] = Clip(2.0, key(0, rest, 0.32, dig, "s", 0.5, dig, "s", 0.72, toss, "s", 0.86, add(toss, body(0, 0, head=-4)), "s", 1.08, add(toss, body(0.25, -0.1, twist=-10)), "s", 1.2, fling, "hit", 1.32, add(fling, body(0.05, chest=-3)), "out", 1.64, fling, "s", 2.0, rest, "s"),
                          [(1.08, "windup_end"), (1.2, "impact:SlamLight")])
    # Jackpot Punch: a 3 s channel: three pulls, the gauntlet glows and shakes, a hop and the fist goes into the floor
    stoke = add(body(1.2, -0.2, lean=6, chest=12, head=-6, twist=26), wide(0.7, 0.5), hand("R", 1.4, -1.9, 5.5, (1, -0.4, -0.2)), hand("L", -0.8, -2.1, 5.8, (1, -0.4, -0.1)), FIST, pull(40), coat(10, 6))
    cock = add(body(1.3, -0.5, lean=2, chest=4, head=-4, twist=-52), ft("L", 0.6, -1.2), ft("R", 0.7, 1.0, 0, 30), hand("R", 2.4, 1.6, 6.4, (1, 0.5, 0.3)), hand("L", 0.8, -2.2, 6.2), FIST, coat(8, 10))
    hop = add(up(1.5), body(0.1, 0.1, lean=-4, chest=-16, head=-6, twist=-36), air((0.3, -0.5, 0.5, 30), (0.4, 0.9, 0.7, 50)), hand("R", 1.9, 0.9, 8.9, (1, 0.5, 0.2)), hand("L", 1.8, -1.9, 6.6), FIST, coat(-14, 18))
    drive = add(body(2.5, 1.0, lean=30, chest=30, head=-36, twist=26), ft("L", 0.8, 1.0, 40), ft("R", 0.7, -1.4), hand("R", 0.4, -3.2, 1.7), hand("L", 2.6, 1.3, 5.6), FIST, coat(46, 18))
    c["JackpotPunch"] = Clip(3.8, key(0, rest, 0.3, aim, "s", 0.44, yank, "hit", 0.68, aim, "s", 0.82, yank, "hit", 1.06, aim, "s", 1.2, yank, "hit", 1.5, stoke, "s", 2.1, add(stoke, body(0.1, chest=3)), "s", 2.44, cock, "s", 2.62, add(cock, body(0.15, -0.1)), "s", 2.84, hop, "out", 2.88, add(hop, up(0.1)), "lin", 3.0, drive, "hit", 3.12, add(drive, body(0.12)), "out", 3.46, drive, "s", 3.8, rest, "s"),
                             [(0.44, "lever"), (0.82, "lever"), (1.2, "lever"), (2.88, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(1.3, 2.4, 1.6))
    # Lucky Doors: knocks twice on the air, turns his back on it and claps the doors shut
    knock = lambda k: add(body(0.3, 0.1, chest=4, head=10, twist=10), wide(0.3, 0.2), hand("L", 0.9, -2.0 - 0.35 * k, 7.0), hand("R", 2.0, 0.3, 4.8), FIST)
    open_ = add(body(0.4, -0.2, lean=-2, chest=-14, head=-8), wide(0.6), hands(2.9, -0.8, 6.6), OPEN, flats(-40), coat(10, 16))
    shut = add(body(1.0, 0.4, lean=8, chest=16, head=-10), wide(0.7, 0.3), hands(0.35, -2.4, 5.8, (1, -0.1, 0)), OPEN, coat(26, 6))
    c["LuckyDoors"] = Clip(2.3, key(0, rest, 0.24, knock(0), "s", 0.34, knock(1), "hit", 0.44, knock(0), "s", 0.54, knock(1), "hit", 0.68, knock(0), "s", 1.05, open_, "s", 1.38, add(open_, body(-0.03, -0.05, chest=-4)), "s", 1.5, shut, "hit", 1.6, add(shut, body(0.06)), "out", 1.94, shut, "s", 2.3, rest, "s"),
                           [(1.38, "windup_end"), (1.5, "impact:SlamHeavy:0.7")])
    # Entrance: kicks the doors open behind him, strolls out, spins on his heel and points
    kick = add(body(0.2, -0.5, lean=-14, chest=-10, head=8), step("L", 0.1, -2.6, 2.4, -20), ft("R", 0.2, 0.2), hands(2.6, 0.2, 5.8), FIST, coat(20, 10))
    drop = add(body(0.9, 0.7, lean=8, chest=6, head=-10), ft("L", 0.5, -1.2), ft("R", 0.4, 0.8, 20), hands(2.7, 0.4, 5.0), FIST, coat(26, 12))
    point = add(body(0.5, 0, lean=-2, chest=-10, head=-4, twist=-26, tilt=8), ft("L", 0.5, -0.5), ft("R", 0.5, 0.6), hand("L", 0.9, -2.6, 7.4), hand("R", 2.0, 0.5, 5.6), grip("L", -10), FIST, coat(12, 10))
    c["Entrance"] = Clip(2.2, key(0, add(kick, body(0.6, -0.4)), 0.2, kick, "hit", 0.34, kick, "s", 0.6, drop, "hit", 0.8, drop, "s", 1.2, add(point, spin(360)), "s", 1.75, add(point, spin(360), body(0, 0, chest=-3)), "s", 2.2, spin(360), "s"), [(0.2, "land:SlamLight:0.7"), (0.6, "step"), (1.2, "point")])
    # Phase 2: laughs, pulls the lever twice and the green flame goes up
    laugh = add(body(0.5, -0.2, lean=-6, chest=-22, head=-30), wide(0.6), hands(2.9, -0.6, 6.4), OPEN, coat(8, 20))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.24, aim, "s", 0.38, yank, "hit", 0.52, yank, "s", 0.68, laugh, "back", 1.06, laugh, "s", 1.4, rest, "s"), [(0.38, "lever"), (0.68, "roar")], beat=lambda t: body(0, chest=4 * math.sin(t * 22)) if 0.75 < t < 1.1 else {})
    crouch = add(body(1.5, 0, lean=10, chest=24, head=18), wide(0.7), hands(0.6, -1.8, 5.0, (1, -0.1, 0)), FIST)
    burst = add(up(1.1), body(-0.1, -0.2, lean=-6, chest=-26, head=-34), air((0.4, 0.1, 0.2, 34), (0.4, 0.5, 0.6, 46)), hands(3.0, -0.3, 8.0), FIST, coat(-10, 34))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.36, crouch, "s", 0.6, crouch, "s", 0.76, burst, "back", 1.4, add(burst, up(0.25)), "s", 1.8, rest, "s"), [(0.76, "roar")], shake=(0.2, 0.76, 2.0))
    hit = add(body(0.5, -0.9, lean=-10, chest=-18, head=-20, twist=24), ft("L", 0.3, -0.2), ft("R", 0.4, 1.1), hand("L", 2.8, -1.2, 6.8), hand("R", 2.7, -0.4, 5.6), OPEN, coat(-18, 14))
    glare = add(body(1.0, 0.1, lean=8, chest=16, head=-4, twist=10), wide(0.6, 0.4), hand("R", 0.9, -1.8, 4.4), hand("L", 2.4, -0.4, 4.4), FIST)
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.1)), "s", 0.68, glare, "s", 1.1, rest, "s"))
    # Death: pulls the lever one last time; nothing. He shrugs, grins and goes over backwards into his own tokens
    shrug = add(body(0.3, -0.1, lean=-2, chest=-4, head=10, tilt=14), wide(0.4), hands(2.5, -1.3, 6.2, (0.6, 0.6, -0.6)), OPEN, flats(-60))
    gone = add(up(0.5), body(1.0, -1.6, lean=-46, chest=-14, head=-10), step("L", 0.4, -1.4, 0.9, -30), step("R", 0.4, -1.0, 0.5, -24), hands(3.0, 0.6, 5.6), OPEN, coat(-30, 20))
    c["Death"] = Clip(1.9, key(0, rest, 0.16, hit, "out", 0.42, aim, "s", 0.54, yank, "hit", 0.8, yank, "s", 1.08, shrug, "s", 1.4, shrug, "s", 1.9, gone, "s"), [(0.54, "lever"), (1.08, "shrug"), (1.6, "fall")])
    # Film clips (Play/DropFilms/S05): acting for the camera, slow, one thing at a time; no marks
    # Flips a coin off his left thumb, watches it go up and come down, catches it, opens his fist to us and throws his arms out: jackpot
    lazy = add(body(0.25, 0, x=0.15, chest=-3, head=10, twist=-12, tilt=5), wide(0.5, 0.25), hand("L", 1.75, -1.9, 6.0, (1, 0.1, -0.5)), hand("R", 2.3, -0.2, 4.6), FIST, coat(5, 6))
    bend_ = add(lazy, body(0.12, 0, chest=3), hand("L", 1.75, -1.9, 5.6, (1, 0.1, -0.5)))
    bend_.update(hand("L", 0.75, -2.0, 5.7, (1, -0.1, -0.5)))
    flip = add(body(0.05, -0.05, x=0.1, chest=-9, head=-8, twist=-14, tilt=5), wide(0.5, 0.25), hand("L", 1.8, -1.8, 7.1, (1, 0.1, -0.5)), hand("R", 2.4, -0.2, 4.7), grip("L", -20), grip("R", 34), coat(2, 8))
    gaze = add(body(0.1, -0.1, x=0.1, chest=-13, head=-32, twist=-14, tilt=6), wide(0.5, 0.25), hand("L", 1.9, -1.7, 5.7, (1, 0.1, -0.5)), hand("R", 2.4, -0.1, 4.6), grip("L", -20), grip("R", 34), coat(6, 6))
    reach = add(body(0.1, 0, x=0.1, chest=-7, head=-14, twist=-14, tilt=6), wide(0.5, 0.25), hand("L", 1.75, -1.9, 6.8, (1, 0.1, -0.5)), hand("R", 2.4, -0.1, 4.7), grip("L", -44), grip("R", 34), coat(6, 6))
    catch = add(body(0.35, 0.05, x=0.1, chest=2, head=6, twist=-10, tilt=4), wide(0.5, 0.25), hand("L", 1.7, -1.9, 5.9, (1, 0.1, -0.5)), hand("R", 2.4, -0.1, 4.6), FIST, coat(10, 4))
    smug = add(body(0.2, 0, x=0.1, chest=-4, head=-2, twist=-20, tilt=12), wide(0.5, 0.25), hand("L", 1.75, -2.1, 6.7, (1, 0.1, -0.6)), hand("R", 2.4, 0.1, 4.8), grip("L", 20), grip("R", 34), coat(5, 8))
    wins = add(body(0.3, -0.25, lean=-6, chest=-22, head=-14, twist=-4, tilt=4), wide(0.7, 0.1), hands(2.9, -0.7, 7.7), OPEN, coat(10, 24))
    c["FilmFlip"] = Clip(5.0, key(0, lazy, 0.32, bend_, "s", 0.44, flip, "hit", 0.7, flip, "s", 1.3, gaze, "s", 2.2, gaze, "s", 2.75, reach, "s", 2.95, reach, "s", 3.05, catch, "hit", 3.3, catch, "s", 3.65, smug, "s", 3.95, smug, "s", 4.25, wins, "back", 5.0, wins, "s"),
                          beat=lambda t: body(0, chest=3.5 * math.sin(t * 21)) if t > 4.35 else {})
    c["FilmRun"] = runner(lambda s: {**hand("R", 1.5 + 0.7 * (s < 0), -0.3 - 1.7 * s, 5.9 + 0.5 * s), **hand("L", 1.5 + 0.7 * (s > 0), -0.3 + 1.7 * s, 5.9 - 0.5 * s), **FIST, **coat(46, 16)})
    fist = add(up(1.2), body(0.2, 0.7, lean=34, chest=20, head=-46, twist=34), air((0.2, -1.1, 0.8, 30), (0.2, 1.9, 1.4, 70)), hand("R", 0.7, -3.4, 6.4), hand("L", 2.2, 1.5, 5.6), FIST, coat(40, 22))
    c["FilmLeap"] = Clip(1.0, key(0, add(crouch, body(-0.5, 0, twist=-30)), 0.4, fist, "out", 1.0, add(fist, body(0, 0.1)), "s"))
    return c
