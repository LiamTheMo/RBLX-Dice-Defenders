"""Hex Emperor: Severing Line, Weighing Cut, Bone Shrine, Cinder Arrow and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Never in a hurry: rest wrists (1.78, -0.1, 4.55), shoulders (1.05, 0, 6.85), arms only 2.4 long, hips at 4.6 under wide robes."""
BLEND = "RB1_HexEmperor/RB1_HexEmperor.blend"
STEM, ANKLE, TOE = "hex_emperor", 0.75, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def sleeves(a, b=0):
    """The sleeves and the belt ends stream by a degrees (b spreads the sleeves)."""
    return {"Sleeve_L": (a, -b, 0), "Sleeve_R": (a, b, 0), "ObiB": (a * 0.5, 0, 0), "Hem_L": (a * 0.2, 0, 0), "Hem_R": (a * 0.2, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Severing Line: arms crossed over his chest, fingers out; two flicks, one line across and one down the board
    cross = add(body(0.5, -0.2, chest=4, head=2, twist=-10), ft("L", 0.3, -0.5), ft("R", 0.4, 0.4), hand("R", -0.9, -1.5, 7.2, (0.8, -0.5, 0.4)), hand("L", -0.7, -1.8, 6.4, (0.8, -0.5, 0.4)), sleeves(6))
    deep = add(cross, body(0.4, -0.2, chest=6, twist=-10), {HEAD: (-6, 0, 12)})
    first = add(body(0.8, 0.5, lean=4, chest=2, head=-8, twist=-30), ft("L", 0.4, 0.4), ft("R", 0.5, -1.1), hand("R", 2.9, -1.9, 7.4), hand("L", -0.7, -1.9, 6.2, (0.8, -0.5, 0.4)), sleeves(26, 10))
    second = add(body(1.0, 0.7, lean=6, chest=2, head=-10, twist=16), ft("L", 0.5, 0.6, 14), ft("R", 0.5, -1.2), hand("R", 3.1, -0.8, 6.2), hand("L", 2.8, -1.7, 4.2), sleeves(30, 16))
    c["SeveringLine"] = Clip(1.8, key(0, rest, 0.32, cross, "s", 0.7, deep, "s", 0.84, deep, "s", 0.94, first, "hit", 1.02, first, "lin", 1.14, second, "hit", 1.26, add(second, body(0.05)), "out", 1.46, second, "s", 1.8, rest, "s"),
                             [(0.84, "windup_end"), (1.0, "impact:SlamLight"), (1.14, "second")])
    # Weighing Cut: he lifts one hand as if to show how little it takes, looks down on them, and lets it fall
    offer = add(body(0.1, 0, chest=-2, head=8, twist=-8), hand("R", 1.0, -1.9, 6.4), hand("L", 1.5, 0.8, 5.0), OPEN, flat("R", -40), grip("L", 60))
    raise_ = add(body(-0.1, -0.3, lean=-3, chest=-10, head=4, twist=-14), ft("L", 0.1, 0, 6), ft("R", 0.1, 0.1, 6), hand("R", 1.3, -0.4, 9.2, (1, 0.4, 0)), hand("L", 1.4, 0.9, 5.0), OPEN, flat("R", -30), grip("L", 60), sleeves(4, 14))
    fall = add(body(1.4, 0.8, lean=14, chest=18, head=-14, twist=20), ft("L", 0.4, 0.9, 26), ft("R", 0.5, -1.3), hand("R", 0.7, -2.6, 3.4), hand("L", 1.9, 1.4, 6.0), OPEN, grip("L", 60), flat("R", 20), sleeves(40, 8))
    c["WeighingCut"] = Clip(2.0, key(0, rest, 0.28, offer, "s", 0.46, offer, "s", 0.84, raise_, "s", 1.08, add(raise_, body(-0.03, chest=-3, head=4)), "s", 1.2, fall, "hit", 1.3, add(fall, body(0.08)), "out", 1.62, fall, "s", 2.0, rest, "s"),
                            [(1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.7")])
    # Bone Shrine: the sign before his chest; it holds, the air shakes, and his palms open downward: the domain stands
    sign = add(body(0.4, 0, chest=6, head=10), wide(0.35), hands(0.12, -1.9, 6.3, (1, 0.1, -0.2)), flats(-50), OPEN)
    close = add(sign, body(0.25, 0, chest=5, head=6), sleeves(6, 8))
    spread = add(body(0.7, 0.1, chest=-10, head=-14), wide(0.6), hands(2.9, -1.0, 6.0), OPEN, flats(-50), sleeves(18, 26))
    c["BoneShrine"] = Clip(2.3, key(0, rest, 0.36, sign, "s", 0.8, close, "s", 1.36, add(close, body(0.08, chest=3)), "s", 1.5, spread, "hit", 1.62, add(spread, body(0.05, chest=-3)), "out", 1.96, spread, "s", 2.3, rest, "s"),
                           [(1.36, "windup_end"), (1.5, "impact:SlamHeavy:0.8")], shake=(0.5, 1.34, 1.2))
    # Cinder Arrow: a 3 s channel: he opens his palm on a flame, stretches it into a bow, draws it slowly to his cheek and lets go
    palm = add(body(0.2, 0, chest=6, head=12), wide(0.2), hand("R", 0.4, -1.9, 6.2), hand("L", 1.3, -0.6, 4.9), OPEN, flat("R", -50))
    side_on = add(body(0.9, 0, chest=0, head=0, twist=-64), ft("L", 0.5, -1.3), ft("R", 0.7, 1.1, 0, 30), sleeves(6, 6))
    nock = add(side_on, hand("L", 0.4, -3.2, 7.0), hand("R", 0.0, -2.6, 7.0), grip("L", 30), grip("R", 40), {HEAD: (0, 0, 34)})
    draw = add(side_on, body(0.3, -0.35, chest=-4), hand("L", 0.4, -3.4, 7.2), hand("R", 0.9, 0.7, 7.3, (1, 0.6, 0.3)), grip("L", 30), grip("R", 50), {HEAD: (0, 0, 34)}, sleeves(6, 10))
    loose = add(side_on, body(0.2, 0.25, chest=-8, twist=-14), hand("L", 0.4, -3.4, 7.0), hand("R", 2.5, 2.0, 7.4), grip("L", 30), grip("R", -40), {HEAD: (0, 0, 40)}, sleeves(30, 20))
    c["CinderArrow"] = Clip(3.8, key(0, rest, 0.4, palm, "s", 0.75, palm, "s", 1.15, nock, "s", 1.35, nock, "s", 2.2, draw, "s", 2.88, add(draw, body(0.06, -0.08)), "s", 3.0, loose, "hit", 3.14, add(loose, body(0.05)), "out", 3.46, loose, "s", 3.8, rest, "s"),
                            [(2.88, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(1.6, 2.9, 1.0))
    # Entrance: on his throne with his cheek on his fist; he looks up, stands and shakes out a sleeve
    sit = add(body(1.75, -0.4, lean=2, chest=8, head=10, tilt=-10), step("L", 0.5, -1.7), step("R", 0.4, -1.3), hand("R", 0.7, -1.1, 6.3, (1, -0.2, -0.5)), hand("L", 1.4, -1.9, 4.0), FIST)
    see = add(sit, body(0, 0, head=-20, tilt=6))
    stand = add(body(0.3, 0.3, lean=2, chest=-4, head=-4), ft("L", 0.3, -0.8), ft("R", 0.2, 0.5, 14), hand("R", 2.5, -1.0, 5.6), hand("L", 1.6, 0.4, 4.9), OPEN, sleeves(24, 16))
    c["Entrance"] = Clip(2.2, key(0, sit, 0.5, sit, "s", 0.78, see, "s", 1.0, see, "s", 1.45, stand, "s", 1.8, add(stand, body(0, chest=-3)), "s", 2.2, rest, "s"), [(1.45, "land:SlamLight:0.7")])
    # Phase 2: rolls his neck, smiles, and flicks both sleeves open
    neck = add(body(0.3, 0, chest=6, head=14, tilt=20), wide(0.25), hand("R", 0.6, -1.2, 7.6, (1, -0.1, 0)), hand("L", 1.8, 0, 4.9), FIST)
    grin = add(body(0.6, 0.2, chest=-8, head=-10), wide(0.6), hands(2.8, -0.9, 5.4), OPEN, sleeves(26, 26))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.26, neck, "s", 0.46, add(mirror(neck), body(0, 0)), "s", 0.62, grin, "back", 1.05, grin, "s", 1.4, rest, "s"), [(0.62, "roar")])
    # Phase 3: he laughs at the ceiling with his arms out, and four more come out behind him
    draw_in = add(body(1.0, 0, lean=8, chest=20, head=20), wide(0.5), hands(0.4, -1.6, 5.6, (1, -0.2, 0)), FIST)
    laugh = add(up(0.5), body(0.0, -0.3, lean=-6, chest=-22, head=-34), air((0.2, 0.0, 0.1, 30), (0.2, 0.3, 0.2, 36)), hands(2.9, -0.5, 7.8), OPEN, sleeves(20, 30))
    c["Phase3"] = Clip(1.8, key(0, rest, 0.36, draw_in, "s", 0.58, draw_in, "s", 0.74, laugh, "back", 1.4, add(laugh, up(0.2)), "s", 1.8, rest, "s"), [(0.74, "roar")], beat=lambda t: body(0, chest=4 * math.sin(t * 20)) if 0.8 < t < 1.4 else {}, shake=(0.2, 0.74, 1.8))
    hit = add(body(0.4, -0.7, lean=-8, chest=-14, head=-18, twist=22), ft("L", 0.2, -0.2), ft("R", 0.3, 0.9), hand("L", 2.4, -1.3, 6.4), hand("R", 2.4, -0.2, 5.6), OPEN, sleeves(-16, 10))
    glare = add(body(0.7, 0.1, lean=6, chest=14, head=-2, twist=14), wide(0.4, 0.3), hand("R", 0.2, -1.4, 5.6, (1, -0.2, 0.3)), hand("L", 1.9, -0.4, 4.4))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, glare, "s", 1.1, rest, "s"))
    # Death: he looks at his hand coming apart, laughs, and leans back into it
    look = add(body(0.4, 0, chest=8, head=16), wide(0.25), hand("R", 0.4, -1.8, 6.4), hand("L", 1.8, -0.2, 4.6), OPEN, flat("R", -50))
    last = add(body(0.6, -0.5, lean=-10, chest=-20, head=-32), wide(0.4, 0.2), hands(2.7, -0.9, 6.6), OPEN, flats(-40), sleeves(14, 26))
    gone = add(up(1.4), body(0.5, -0.8, lean=-18, chest=-22, head=-32), air((0.1, -0.3, 0.1, 34), (0.1, 0.1, 0.2, 40)), hands(2.9, -0.4, 7.4), OPEN, sleeves(10, 30))
    c["Death"] = Clip(1.8, key(0, rest, 0.18, hit, "out", 0.5, look, "s", 0.74, look, "s", 1.02, last, "s", 1.3, add(last, body(0.05, chest=-4)), "s", 1.8, gone, "s"), [(1.02, "laugh"), (1.4, "fall")], beat=lambda t: body(0, chest=4 * math.sin(t * 20)) if 1.0 < t < 1.6 else {})
    # Film clips (Play/DropFilms/S06): acting for the camera, slow, one thing at a time; no marks
    lazy = add(body(0.05, -0.05, chest=-3, head=-3, twist=6), ft("L", 0.12, -0.15, 0, 8), ft("R", 0.16, 0.2, 0, 14), hand("L", 1.35, -0.2, 4.7), hand("R", 1.5, -0.1, 4.7), sleeves(2, 2))
    lift_ = add(body(0.05, -0.08, chest=-5, head=-1, twist=-4, tilt=4), ft("L", 0.12, -0.15, 0, 8), ft("R", 0.16, 0.2, 0, 14), hand("L", 1.35, -0.2, 4.7), grip("R", 34), sleeves(3, 8))
    lift = add(lift_, hand("R", 1.35, -1.55, 7.5, (1, 0.2, -0.7)), flat("R", -12))
    cock = add(lift_, body(0, -0.05, chest=-3, head=3, twist=6), hand("R", 1.45, -1.25, 7.8, (1, 0.3, -0.7)), flat("R", -34))
    flick = add(lift_, body(0.04, 0.08, chest=8, head=-5, twist=18), hand("R", 1.75, -2.15, 7.0, (1, 0.1, -0.6)), flat("R", 30), sleeves(12, 12))
    rest_f = add(flick, body(0, 0, chest=-3, head=-2, tilt=5), sleeves(-6, -4))
    c["FilmFlick"] = Clip(3.6, key(0, lazy, 0.95, lift, "s", 1.1, cock, "s", 1.17, flick, "hit", 1.6, rest_f, "s", 3.6, add(rest_f, body(0, 0, chest=-2, tilt=2)), "s"))
    signed = add(body(0.1, 0, chest=4), wide(0.25), OPEN, flats(-90), sleeves(4, 5))  # the pressed palms of the close-up are a prop (JagPalms) over these hands
    low = add(signed, body(0, 0, chest=3, head=22), hands(0.75, -1.8, 4.3, (1, 0.1, -0.5)))
    meet = add(signed, body(0, 0, head=18), hands(0.5, -2.0, 5.5, (1, 0.1, -0.5)))
    c["FilmSign"] = Clip(3.0, key(0, low, 1.1, meet, "s", 1.6, meet, "s", 2.3, add(meet, body(0, 0, chest=-1, head=-13)), "s", 3.0, add(meet, body(0.02, 0, chest=-2, head=-15)), "s"))
    ready = add(side_on, hand("L", 0.4, -3.3, 6.6), hand("R", 0.05, -2.5, 6.6), grip("L", 30), grip("R", 40), {HEAD: (6, 0, 30)})
    pull = add(side_on, body(0.25, -0.3, chest=-4), hand("L", 0.4, -3.4, 6.65), hand("R", 1.3, 1.6, 6.2, (0.4, 1, -0.3)), grip("L", 30), grip("R", 50), {HEAD: (-4, 0, 38)}, sleeves(6, -10))
    gone_ = add(side_on, body(0.18, 0.12, chest=-7, twist=-12), hand("L", 0.4, -3.45, 6.6), hand("R", 2.3, 1.9, 7.1), grip("L", 30), grip("R", -40), {HEAD: (-2, 0, 40)}, sleeves(26, 18))
    c["FilmDraw"] = Clip(5.0, key(0, ready, 0.9, ready, "s", 2.7, pull, "s", 3.36, add(pull, body(0.05, -0.05)), "s", 3.44, gone_, "hit", 3.9, add(gone_, body(0.03), sleeves(-14, -10)), "s", 5.0, add(gone_, sleeves(-20, -14)), "s"), shake=(2.5, 3.36, 0.5))
    watch = add(body(0.05, -0.05, chest=-4, head=-2, twist=-8), ft("L", 0.2, -0.3, 0, 8), ft("R", 0.25, 0.4, 0, 20), hand("L", 1.4, -0.5, 4.8), hand("R", 1.5, 0.1, 4.7), sleeves(2, 2))
    gust = add(watch, body(0.12, -0.12, chest=5, head=6), sleeves(-34, 20), {"Hem_L": (-10, 0, 0), "Hem_R": (-10, 0, 0), "ObiB": (28, 0, 0)})
    c["FilmWatch"] = Clip(3.0, key(0, watch, 1.55, add(watch, body(0, 0, tilt=3)), "s", 1.75, gust, "out", 2.2, add(gust, sleeves(10, -4)), "s", 2.5, add(gust, sleeves(-4, 4)), "s", 3.0, watch, "s"))
    return c
