"""Jagu: so far only his film clips (Play/DropFilms/S06, storyboard _heroes/Jagu_film.png); fight clips come when he becomes a boss (_heroes/Jagu_poses.png).
Shoulder (2.05, 0.1, 7.1), arm 3.0 long, wrist rests at (3.72, -0.12, 4.68) with a closed fist; hips 3.9 high on very short legs."""
BLEND = "RB16_Jagu/RB16_Jagu.blend"
STEM, ANKLE, TOE = "../heroes/jagu", 1.0, 1.9
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def palm(q=1.0, sides="LR", spread=1.0):
    """The fist opens: q = 1 straight fingers, 0 closed, below 0 clenched harder."""
    out = {}
    for s in sides:
        k = side(s)
        out.update({f"Fingers_{s}": (0, -69.5 * q * k, 0), f"FingersB_{s}": (0, -100 * q * k, 0), f"Thumb_{s}": (-24 * q * spread, -34 * q * k, 0)})
    return out


def lids(close, low=None):
    """0 = wide open, 1 = shut."""
    return {"LidUp": (62 * close, 0, 0), "LidLow": (-34 * (close if low is None else low), 0, 0)}


def looks(turn=0, down=0):
    return {"Eye": (down, 0, turn)}


def jaw(a):
    return {"Jaw": (a, 0, 0)}


def tiles(l, r=None, back=0):
    """The roof tiles lifted over the shoulders, in degrees."""
    return {"Mantle_L": (0, -l, 0), "Mantle_R": (0, l if r is None else r, 0), "MantleB": (back, 0, 0)}


def beard(a, b=None, c=None):
    return {"Beard": (a, 0, 0), "BeardB": (a if b is None else b, 0, 0), "BeardC": (a if c is None else c, 0, 0)}


def facing(pose, s, fingers, inside):
    """The hand turned so its fingers and its inside point there; x counts to his left."""
    global PALM_L
    PALM_L = (-side(s), 0, 0)
    return aimed(pose, fingers, inside, s)


def CLIPS():
    c = {}
    stand = add(body(0.1, 0, lean=2, chest=4, head=-4), wide(0.35, 0.1), hands(3.75, -0.6, 4.6))
    # sleeps with his chin on his chest; the eye opens a finger wide, finds us, opens all the way
    nap = add(body(0.6, 0, lean=6, chest=8, head=6), wide(0.3), hands(3.3, -1.2, 4.0))
    c["FilmSleep"] = Clip(4.4, key(0, add(nap, lids(1)), 1.0, add(nap, lids(1), body(-0.04, 0, chest=-1)), "s", 2.0, add(nap, lids(1), body(0.02)), "s", 2.12, add(nap, lids(0.62, 0.5), looks(-14, 2)), "out", 2.5, add(nap, lids(0.55, 0.4), looks(-14, 3)), "s",
                                   2.66, add(nap, lids(0.5, 0.35), looks(8, 0)), "out", 3.0, add(nap, lids(0.5, 0.35), looks(8, 0)), "s", 3.22, add(nap, lids(0.0), looks(2, 0), body(0, 0, head=-6)), "back", 4.4, add(nap, lids(0.1), looks(2, 0), body(0, 0, head=-8)), "s"))
    # out of the snow: trembles, breaks through with both arms, shakes it off like a dog, lets the fists hang and bares his teeth
    under = add(body(2.1, 0, lean=20, chest=26, head=10), wide(0.5), hands(2.6, -2.2, 3.6), lids(0.35))
    bursts = add(body(-0.35, 0.1, lean=-8, chest=-22, head=-24), ft("L", 0.5, 0.0, 10), ft("R", 0.5, 0.0, 10), hands(4.4, -0.4, 8.4, (1, 0.6, -0.6)), jaw(24), lids(0.1), tiles(38), beard(-20))
    drops = add(body(0.5, 0.1, lean=6, chest=10, head=4), wide(0.5), hands(4.3, -0.9, 5.2), lids(0.3), jaw(6), tiles(16), beard(16))
    shake_ = lambda k: add(drops, body(0.1, 0, chest=6, head=14, twist=12 * k, tilt=16 * k), {"Head": (0, 12 * k, 26 * k)}, tiles(14 - 16 * k, 14 + 16 * k), lids(0.8), {"BeardB": (0, -20 * k, 0), "BeardC": (0, -34 * k, 0)})
    looms = add(body(0.05, 0.1, lean=3, chest=-6, head=8), wide(0.5), hands(4.15, -1.0, 4.7), lids(0.28, 0.1), tiles(8), looks(0, 2))
    c["FilmRise"] = Clip(5.0, key(0, under, 0.7, add(under, body(0.3, 0, chest=6)), "s", 0.92, bursts, "hit", 1.15, add(bursts, body(-0.1, 0, chest=-3), tiles(10)), "out", 1.5, drops, "s", 1.78, shake_(1), "s", 2.02, shake_(-1), "s", 2.24, shake_(0.8), "s",
                                  2.46, shake_(-0.6), "s", 2.8, looms, "s", 3.6, add(looms, body(-0.12, 0, chest=-6, head=-4), tiles(6)), "s", 4.3, add(looms, body(0.08, 0, chest=3, head=2), jaw(5)), "s", 5.0, looms, "s"), shake=(0.05, 0.9, 1.6))
    # both hands on the ground: he leans his whole weight on them and pushes his fire into the land
    lifts_ = facing(facing(add(body(0.0, 0, lean=-4, chest=-14, head=-8), wide(0.7), hands(3.3, -1.9, 9.0, (1, 0.4, -0.5)), palm(), tiles(40), jaw(12)), "L", (0.1, -0.5, 1), (0, -1, -0.4)), "R", (-0.1, -0.5, 1), (0, -1, -0.4))
    presses = add(body(2.05, 0.2, lean=34, chest=30, head=-26), step("L", 1.0, 0.3, 0.0, 0, 34), step("R", 1.0, 0.3, 0.0, 0, 34), hands(3.05, -3.7, 0.75, (1, 0.7, 0.3)), palm(), tiles(18, back=26), beard(-30, -14, -10))
    presses = facing(facing(presses, "L", (0.35, -1, -0.06), (0, 0, -1)), "R", (-0.35, -1, -0.06), (0, 0, -1))
    c["FilmHands"] = Clip(4.8, key(0, stand, 0.5, lifts_, "s", 0.66, add(lifts_, body(-0.1, 0, chest=-3)), "s", 0.86, presses, "hit", 1.02, add(presses, body(0.12, 0, chest=3), tiles(16, back=14)), "out", 1.5, presses, "s", 2.6, add(presses, body(0.1, 0, chest=4, head=6), jaw(10)), "s",
                                   3.6, add(presses, body(-0.05, 0, chest=-4, head=-10), jaw(16)), "s", 4.8, add(presses, body(0, 0, chest=-2, head=-12), jaw(8), lids(0.3)), "s"), shake=(1.0, 4.8, 0.7))
    # gets up slowly with both arms, and the mountains get up with him; closes his fists
    draws = lambda x, y, z, up_: facing(facing(add(hands(x, y, z, (1, 0.6, -0.5)), palm(0.75)), "L", (0.5, -0.8, up_), (0, -0.25, 1)), "R", (-0.5, -0.8, up_), (0, -0.25, 1))
    c["FilmLifts"] = Clip(4.6, key(0, add(body(1.5, 0.1, lean=22, chest=22, head=-22), wide(0.8), draws(3.3, -3.0, 2.6, 0)), 0.6, add(body(1.3, 0.1, lean=18, chest=16, head=-20), wide(0.8), draws(3.5, -2.8, 3.2, 0.1), jaw(6)), "s",
                                   1.9, add(body(0.2, 0, lean=0, chest=-6, head=-8), wide(0.8), draws(4.4, -1.8, 6.6, 0.3), tiles(26), jaw(16)), "s", 2.3, add(body(0.1, 0, lean=-3, chest=-12, head=-10), wide(0.8), draws(4.6, -1.4, 7.2, 0.4), tiles(32), jaw(20)), "s",
                                   2.6, add(body(0.45, 0, lean=4, chest=8, head=2), wide(0.8), hands(4.1, -0.9, 4.7), palm(-0.05), tiles(-4), lids(0.2)), "hit", 2.8, add(body(0.35, 0, lean=3, chest=4, head=2), wide(0.8), hands(4.1, -0.9, 4.75), tiles(10), lids(0.25)), "out",
                                   3.7, add(body(0.25, 0, lean=1, chest=-4, head=4), wide(0.8), hands(4.1, -0.8, 4.7), tiles(4), lids(0.2)), "s", 4.6, add(body(0.35, 0, lean=2, chest=2, head=2), wide(0.8), hands(4.1, -0.8, 4.6), tiles(0), lids(0.25)), "s"))
    # seen from behind: one open hand goes up, holds the sky, closes and pulls it down
    base = add(body(0.2, 0, lean=0, chest=-4, head=-10, twist=8), ft("L", 0.6, -0.4), ft("R", 0.7, 0.5), hand("L", 4.0, -0.6, 4.6))
    calls = lambda x, z, q=1.0: facing(add(hand("R", x, -0.7, z, (1, 0.4, -0.3)), palm(q, "R")), "R", (-0.1, -0.15, 1), (0, -1, 0.1))
    high = add(base, body(-0.15, 0, lean=-6, chest=-12, head=-26, tilt=9), calls(3.4, 9.6), tiles(4, 34))
    pulls = add(body(0.9, 0.3, lean=16, chest=26, head=2, twist=-16), ft("L", 0.6, -0.9), ft("R", 0.7, 0.8, 18), hand("L", 4.2, 0.4, 5.2), hand("R", 2.9, -2.6, 3.4), palm(-0.05, "R"), tiles(18, -6, 16), jaw(20))
    c["FilmCalls"] = Clip(5.4, key(0, add(base, calls(4.0, 5.0, 0.2)), 0.5, add(base, calls(4.0, 5.2, 0.5)), "s", 1.7, high, "s", 2.6, add(high, body(-0.06, 0, chest=-2, head=-4)), "s", 3.6, add(high, body(0.06, 0, head=-4), palm(-0.15, "R")), "s",
                                   4.3, add(high, body(-0.12, 0, chest=-4, head=-4), palm(0.05, "R")), "s", 4.56, pulls, "hit", 5.4, add(pulls, body(0.06, 0, chest=2)), "s"), shake=(1.8, 4.4, 0.8))
    # the gift: crouches beside the ball with a hand on it, squeezes, lifts the hand off, looks at the die, then at us, and grins
    crouch = add(body(1.55, 0.35, lean=22, chest=20, head=-26, twist=-6), step("L", 1.0, 0.2, 0, 0, 30), step("R", 0.9, 0.5, 0, 0, 30), hand("L", 3.3, -3.2, 1.3, (1, 0.5, 0.3)), tiles(12, 18, 14), beard(-24, -10, -6))
    over = lambda x, y, z, q, tip=-0.25: facing(add(hand("R", x, y, z, (1, 0.5, 0.4)), palm(q, "R")), "R", (-0.35, -1, tip), (-0.1, -0.25, -1))
    has = add(crouch, over(4.0, -2.4, 5.5, 0.72), looks(-20, 8), lids(0.3, 0.1))
    squeeze = add(crouch, body(0.1, 0, chest=4), over(4.0, -2.4, 5.35, 0.5), looks(-20, 8), lids(0.4, 0.2), jaw(4))
    away = add(crouch, body(-0.1, 0, chest=-4, head=-2), over(3.7, -1.9, 7.0, 0.85, 0.1), looks(-20, 8), lids(0.05), jaw(9), tiles(0, 18))
    grin = add(crouch, body(-0.1, 0, chest=-2, head=0, tilt=6), over(3.7, -1.9, 6.95, 0.8, 0.05), looks(4, 2), lids(0.28, 0.3), jaw(3), tiles(0, 16))
    c["FilmGift"] = Clip(7.0, key(0, has, 0.7, add(has, body(-0.03, 0, chest=-1)), "s", 1.1, squeeze, "s", 1.3, add(squeeze, body(0.05)), "s", 1.55, away, "hit", 1.9, add(away, body(-0.03)), "out", 3.2, add(away, body(0, 0, head=2)), "s", 3.6, add(grin, lids(0.7, 0.4)), "s",
                                  3.76, grin, "out", 5.4, add(grin, body(-0.05, 0, chest=-2)), "s", 7.0, grin, "s"))
    return c
