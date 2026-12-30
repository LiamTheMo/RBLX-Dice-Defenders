"""Bull of Heaven: Hoof Quake, Star Fall, Heaven Chain and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt. Four legs: the front hooves are
hand_L / hand_R (rest at (1.68, -1.75, 1.2)), the back ones foot_L / foot_R; hips at (0, 2.2, 5.6), chest at (0, 0.2, 6.0), head from (0, -2.7, 7.2)."""
BLEND = "RB7_HeavenBull/RB7_HeavenBull.blend"
STEM, ANKLE, TOE = "../r3/heaven_bull", 0.6, 0.6
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
FOLLOW = ()


def fore(s, x=0, y=0, z=0, pitch=0):
    """A front hoof moved from its rest place (x outward, y back); + pitch tips it onto its toe."""
    return {f"hand_{s}": (side(s) * x, y, z), f"Hand_{s}": (pitch, 0, 0)}


def fores(x=0, y=0, z=0, pitch=0):
    return {**fore("L", x, y, z, pitch), **fore("R", x, y, z, pitch)}


def rear(a, up_=0.0):
    """Up on the hind legs: the whole back tips by a degrees round the hips."""
    return {"Hips": (-a, 0, 0), "hips": (0, 0.7 * a / 50, up_ - 0.9 * a / 50), "Tail": (a * 0.6, 0, 0)}


def neck(nod=0, turn=0, tilt=0, jaw=0):
    return {"Head": (nod, tilt, turn), "Jaw": (jaw, 0, 0)}


def whip(a, b=0):
    return {"Tail": (a, 0, b), "TailB": (a, 0, b)}


def CLIPS():
    rest, c = {}, {}
    # Hoof Quake: rears to his full height and brings both front hooves down together
    dip = add({"hips": (0, 0.3, -0.4), "Hips": (4, 0, 0), "Chest": (8, 0, 0)}, neck(14), fores(0.1, 0.2), whip(-6))
    tall = add(rear(48), {"Chest": (-8, 0, 0)}, neck(26, jaw=10), fore("L", -0.2, -2.0, 5.4, 60), fore("R", -0.2, -1.2, 4.2, 66), whip(20))
    slam = add({"hips": (0, -0.5, -0.5), "Hips": (9, 0, 0), "Chest": (12, 0, 0)}, neck(-16, jaw=16), fores(0.35, -0.9), whip(40))
    c["HoofQuake"] = Clip(2.1, key(0, rest, 0.32, dip, "s", 0.84, tall, "s", 1.18, add(tall, rear(3), fore("L", 0, 0, 0.4), fore("R", 0, 0, -0.3)), "s", 1.3, slam, "hit", 1.4, add(slam, {"hips": (0, 0, 0.16), "Chest": (-3, 0, 0)}), "out", 1.7, slam, "s", 2.1, rest, "s"),
                          [(1.18, "windup_end"), (1.3, "impact:SlamHeavy")])
    # Star Fall: gathers the sky between his horns, then throws his head up and lets go of it
    bow = add({"hips": (0, 0.5, -0.5), "Hips": (5, 0, 0), "Chest": (14, 0, 0)}, neck(34), fores(0.3, -0.4), whip(-8))
    toss = add({"hips": (0, -0.3, 0.1), "Hips": (-10, 0, 0), "Chest": (-20, 0, 0)}, neck(-42, jaw=30), fores(0.3, -0.3), whip(34))
    c["StarFall"] = Clip(2.2, key(0, rest, 0.4, bow, "s", 0.9, add(bow, neck(4)), "s", 1.28, add(bow, neck(7), {"hips": (0, 0.1, -0.1)}), "s", 1.4, toss, "hit", 1.54, add(toss, neck(3)), "out", 1.84, toss, "s", 2.2, rest, "s"),
                         [(1.28, "windup_end"), (1.4, "impact:SlamLight")], shake=(0.5, 1.28, 1.2))
    # Heaven Chain: swings his head round one way, the chain drags behind it, and cracks it over the board
    wind = add({"hips": (0.3, 0.3, -0.3), "Hips": (3, 6, 10), "Chest": (6, 8, 26)}, neck(12, turn=34, tilt=14), fore("L", 0.4, 0.2), fore("R", 0.4, -0.5), whip(10, -30))
    crack = add({"hips": (-0.4, -0.5, -0.4), "Hips": (5, -6, -10), "Chest": (8, -10, -30)}, neck(-12, turn=-40, tilt=-22, jaw=18), fore("L", 0.4, -0.9), fore("R", 0.6, 0.2), whip(26, 34))
    c["HeavenChain"] = Clip(2.3, key(0, rest, 0.5, wind, "s", 0.96, add(wind, neck(2, 6)), "s", 1.38, add(wind, neck(4, 10), {"Chest": (0, 0, 5)}), "s", 1.5, crack, "hit", 1.62, add(crack, {"Chest": (0, 0, -4)}), "out", 1.96, crack, "s", 2.3, rest, "s"),
                            [(1.38, "windup_end"), (1.5, "impact:SlamHeavy:0.8")])
    # Entrance: falls out of the sky like a meteor, front hooves first, and paws the ground
    drop = add(up(10), {"Hips": (12, 0, 0)}, fores(0.1, -0.8, 0.6, 20), neck(-10), whip(50))
    paw = lambda y, z: add({"hips": (0, 0.2, -0.2), "Chest": (8, 0, 0)}, neck(20, jaw=6), fore("L", 0, y, z, 20 if z else 0), whip(10, 14))
    c["Entrance"] = Clip(2.4, key(0, drop, 0.26, slam, "hit", 0.38, add(slam, {"hips": (0, 0, -0.3)}), "out", 0.8, paw(-0.8, 0.8), "s", 0.98, paw(1.0, 0), "hit", 1.24, paw(-0.8, 0.8), "s", 1.42, paw(1.0, 0), "hit", 1.8, paw(0, 0), "s", 2.4, rest, "s"), [(0.26, "land:SlamHeavy")])
    bellow = add({"hips": (0, 0.2, -0.3), "Hips": (-4, 0, 0), "Chest": (-10, 0, 0)}, neck(-24, jaw=34), fores(0.5, -0.4), whip(40))
    c["Phase2"] = Clip(1.5, key(0, rest, 0.32, bow, "s", 0.5, bow, "s", 0.68, bellow, "back", 1.14, bellow, "s", 1.5, rest, "s"), [(0.68, "roar")], shake=(0.66, 1.16, 1.8))
    c["Phase3"] = Clip(1.9, key(0, rest, 0.3, dip, "s", 0.72, tall, "s", 0.96, add(tall, neck(-20, jaw=20)), "s", 1.1, slam, "hit", 1.24, bellow, "out", 1.6, bellow, "s", 1.9, rest, "s"), [(0.72, "roar"), (1.1, "land:SlamHeavy:0.8")], shake=(1.2, 1.62, 2.0))
    hit = add({"hips": (0.3, 0.8, -0.2), "Hips": (-6, 6, 8), "Chest": (-10, 8, 14)}, neck(-18, turn=20, tilt=14, jaw=16), fore("L", 0.3, 0.3), fore("R", 0.4, 0.8), whip(10, 30))
    reel = add({"hips": (0, 0.3, -0.9), "Hips": (8, 0, 0), "Chest": (12, 0, 0)}, neck(26, jaw=10), fores(0.6, -0.5), whip(-10))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, {"hips": (0, 0.08, 0)}), "s", 0.68, reel, "s", 1.1, rest, "s"))
    # Death: the front legs give way, then the whole bull lies down like a hill
    kneel = add({"hips": (0, -0.1, -0.9), "Hips": (22, 0, 0), "Chest": (6, 0, 0)}, neck(0, jaw=14), fores(0.2, 1.4, 0.0, 80), whip(-8))
    lie = add({"hips": (0.5, 0.1, -3.4), "Hips": (3, 16, 0), "Chest": (6, 4, 0)}, neck(26, turn=12, jaw=8), fore("L", 0.8, -1.2, -0.6, -40), fore("R", 0.6, -0.6, -0.6, -40), {"foot_L": (0.9, -1.6, -0.1), "foot_R": (-0.9, -1.0, -0.1)}, whip(14, 20))
    c["Death"] = Clip(2.0, key(0, rest, 0.16, hit, "out", 0.6, kneel, "hit", 0.9, add(kneel, neck(-16)), "s", 1.35, lie, "hit", 1.5, add(lie, {"hips": (0, 0, 0.08)}), "out", 2.0, add(lie, neck(6)), "s"), [(0.6, "knee"), (1.35, "fall")])
    # Film clips (Play/DropFilms/S08), five times his size; no marks
    # A gallop: gathers under himself, throws himself out long (it loops)
    G = 0.72
    reach = add({"hips": (0, -0.5, 0.5), "Hips": (-7, 0, 0), "Chest": (-9, 0, 0)}, neck(22, jaw=8), fore("L", -0.2, -2.6, 2.0, -20), fore("R", -0.2, -1.9, 1.1, -10), step("L", 0, 1.9, 1.0, 56), step("R", 0, 2.6, 1.5, 62), whip(60))
    lands = add({"hips": (0, -0.2, -0.3), "Hips": (3, 0, 0), "Chest": (8, 0, 0)}, neck(8), fore("L", -0.1, -1.0, 0, 0), fore("R", -0.1, 0.3, 0, 20), step("L", 0, 0.7, 1.4, 60), step("R", 0, 1.3, 1.6, 66), whip(38))
    gather = add({"hips": (0, 0.4, 0.0), "Hips": (13, 0, 0), "Chest": (15, 0, 0)}, neck(-4), fore("L", 0, 1.8, 1.4, 60), fore("R", 0, 2.2, 1.9, 70), step("L", 0, -2.4, 0.4, -12), step("R", 0, -1.7, 0.9, 0), whip(14))
    shoves = add({"hips": (0, 0.1, -0.2), "Hips": (1, 0, 0), "Chest": (-4, 0, 0)}, neck(10), fore("L", -0.1, 0.0, 2.2, 50), fore("R", -0.1, 0.7, 2.3, 60), step("L", 0, -0.2, 0, 0), step("R", 0, 0.9, 0, 20), whip(34))
    c["FilmGallop"] = Clip(G, key(0, reach, G * 0.25, lands, "s", G * 0.5, gather, "s", G * 0.75, shoves, "s", G, reach, "s"))
    # Comes up behind the hills with his head down, lifts it, bellows, and lowers his horns
    deep = add({"hips": (0, 0.3, -0.5), "Hips": (5, 0, 0), "Chest": (16, 0, 0)}, neck(40), fores(0.4, -0.3), whip(-4))
    proud = add({"hips": (0, 0, 0), "Hips": (-3, 0, 0), "Chest": (-10, 0, 0)}, neck(-8), fores(0.3, -0.2), whip(20))
    horns = add({"hips": (0, 0.4, -0.5), "Hips": (4, 0, 0), "Chest": (14, 0, 0)}, neck(24, jaw=4), fore("L", 0.3, 0.2), fore("R", 0.3, -1.2, 0.0), whip(30))
    c["FilmLoom"] = Clip(3.8, key(0, deep, 0.5, deep, "s", 1.9, proud, "s", 2.3, proud, "s", 2.6, bellow, "back", 3.1, bellow, "s", 3.7, horns, "s", 3.8, horns, "s"), shake=(2.55, 3.1, 1.4))
    # The leap at the wall: horns first, and there it stays
    leap = add({"hips": (0, -1.2, 1.7), "Hips": (-16, 0, 0), "Chest": (-4, 0, 0)}, neck(40, jaw=6), fore("L", -0.2, -2.2, 2.6, 30), fore("R", -0.1, -1.2, 3.2, 60), step("L", 0, 2.2, 0.6, 50), step("R", 0, 1.5, 0.2, 40), whip(66))
    c["FilmRam"] = Clip(2.6, key(0, shoves, 0.4, leap, "out", 2.6, add(leap, neck(3), {"Chest": (2, 0, 0)}), "s"))
    return c
