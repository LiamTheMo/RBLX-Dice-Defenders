"""Rainbow Demon (model MountainSerpent, kit LotusOracle): Frost Fans, Frozen Lotus, Rime Needles, Winter Mirror, Pale Garden and his life-cycle clips."""
BLEND = "W2B3_RainbowDemon/W2B3_MountainSerpent.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "MoonlitRig", "MountainSerpent", "Pelvis", "Chest", "Head", "Hand"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "Upper", "Lower"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Hem": ("Pelvis", 0.12, 0.6), "Scarf": ("Chest", 0.09, 1.0), "Tip": ("Scarf", 0.12, 1.2)}
FOLLOW = ("Hand_L", "Hand_R")


def cape(a, b=0.0):
    """Cloak swung out behind him (+) by a degrees, its hem by b more."""
    return {"Mantle": (a, 0, 0), "Hem": (b or a * 0.6, 0, 0)}


def scarf(a):
    return {"Scarf": (-a, 0, 0), "Tip": (-a * 0.8, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Frost Fans: folds both fans over his chest, turns away, and sweeps them open in one long stroke
    fold = add(body(0.7, -0.1, lean=4, chest=10, head=4, twist=-34), wide(0.4, 0.4), hand("R", -0.5, -1.7, 6.6, (1, 0.1, -0.2)), hand("L", -0.4, -1.9, 5.8, (1, 0.1, -0.4)), cape(6))
    sweep = add(body(1.0, 0.7, lean=12, chest=-4, head=-8, twist=30), step("L", 0.5, 0.9, 0.1, 25), step("R", 0.4, -1.1), hand("R", 2.3, -2.2, 6.6), hand("L", 2.9, 0.4, 6.2, (0.7, 1, 0)), cape(26, 14), scarf(18))
    glide = add(sweep, body(0.1, 0.1, twist=8), hand("R", 0.4, -0.3, 0.4))
    glide.update(hand("R", 2.0, -2.7, 7.4))
    c["FrostFans"] = Clip(1.9, [(0, rest, "s"), (0.42, fold, "s"), (0.86, add(fold, body(0.15, twist=-8)), "s"), (1.1, sweep, "hit"), (1.4, glide, "out"), (1.9, rest, "s")], [(0.86, "windup_end"), (1.1, "impact")])
    # Frozen Lotus: cups his palms low, lifts them like a flower that opens, and lets it go with one hand
    cup = add(body(1.1, 0.2, lean=12, chest=16, head=6), wide(0.3, 0.4), hands(0.42, -2.1, 4.2, (1, 0.2, -0.5)), cape(4))
    bloom = add(body(0.1, -0.1, chest=-10, head=-12), wide(0.3, 0.3), hands(0.5, -1.9, 8.0, (1, 0.1, -0.7)), cape(10))
    offer = add(body(0.6, 0.6, lean=8, chest=2, head=-6, twist=26), step("L", 0.3, 0.6, 0.1, 20), step("R", 0.2, -0.9), hand("R", 0.9, -3.1, 6.8, (1, 0.2, -0.4)), hand("L", 2.6, 0.6, 5.0, (0.6, 1, 0)), cape(22, 12), scarf(12))
    c["FrozenLotus"] = Clip(2.05, [(0, rest, "s"), (0.4, cup, "s"), (0.95, bloom, "s"), (1.08, add(bloom, body(-0.05, -0.1)), "s"), (1.25, offer, "hit"), (1.6, add(offer, body(0.05, 0.1)), "s"), (2.05, rest, "s")], [(1.08, "windup_end"), (1.25, "impact")])
    # Rime Needles: one hand calls them up over his head, holds them there, and cuts down
    call = add(body(0.2, -0.2, chest=-10, head=-20, twist=-16), wide(0.3, 0.4), hand("R", 1.1, -0.5, 9.5, (1, 0.4, 0)), hand("L", 0.7, -1.8, 5.4, (1, 0.1, -0.6)), cape(12))
    tense = add(call, body(-0.05, -0.1, chest=-4, twist=-6))
    drop = add(body(1.2, 0.8, lean=16, chest=18, head=-14, twist=20), step("L", 0.3, 0.8, 0.1, 25), step("R", 0.4, -1.0), hand("R", 0.7, -3.0, 3.6, (1, 0.2, 0.3)), hand("L", 2.4, 1.0, 5.2, (0.6, 1, 0)), cape(24, 12), scarf(-12))
    c["RimeNeedles"] = Clip(2.2, [(0, rest, "s"), (0.45, call, "s"), (0.9, tense, "s"), (1.2, add(tense, body(-0.05, 0, chest=-3)), "s"), (1.4, drop, "hit"), (1.52, add(drop, body(0.15)), "out"), (1.85, drop, "s"), (2.2, rest, "s")],
                              [(1.2, "windup_end"), (1.4, "impact")], shake=(0.5, 1.24, 1.0))
    # Winter Mirror: draws the frame in the air with both hands and sets the glass with a flat palm
    low_ = add(body(0.8, 0, lean=6, chest=8, head=4), wide(0.4, 0.2), hands(0.7, -2.0, 4.0), cape(4))
    wide_ = add(body(0.3, -0.1, chest=-6, head=-6), wide(0.4, 0.2), hands(2.7, -1.3, 7.4, (1, 0.4, -0.4)), cape(14))
    set_ = add(body(0.7, 0.3, lean=4, chest=4, head=-8), wide(0.5, 0.4), hands(0.5, -2.7, 6.7, (1, 0.1, -0.6)), cape(18, 10), scarf(10))
    c["WinterMirror"] = Clip(1.8, [(0, rest, "s"), (0.32, low_, "s"), (0.66, wide_, "s"), (0.84, add(wide_, body(-0.05, -0.05)), "s"), (1.0, set_, "hit"), (1.4, add(set_, body(0.05)), "s"), (1.8, rest, "s")], [(0.84, "windup_end"), (1.0, "impact")])
    # Pale Garden: rises off the floor with folded legs, palms together, and opens like the garden (3.5 s channel)
    pray = add(body(0.4, 0, chest=6, head=16), hands(0.22, -1.8, 6.4, (1, 0.1, -0.5)), cape(4))
    sit = add({"root": (0, 0, 2.4)}, body(1.9, 0, chest=2, head=12), step("L", -0.5, -1.0, 1.9, 40, 40), step("R", -0.5, -1.5, 1.6, 40, 40), hands(0.22, -1.8, 5.0, (1, 0.1, -0.5)), cape(18, 14), scarf(8))
    spread = add({"root": (0, 0, 0.5)}, sit)
    spread.update(hands(2.6, -1.0, 6.2, (0.8, 0.6, -0.6)))
    arch = add({"root": (0, 0, 0.9)}, sit, body(0, -0.1, chest=-14, head=-34))
    arch.update(hands(1.6, -0.8, 9.0, (1, 0.4, -0.2)))
    release = add(body(1.3, 0.4, lean=8, chest=4, head=-12), wide(0.6, 0.3), hands(3.0, -1.2, 4.6, (0.6, 1, 0.1)), cape(30, 18), scarf(20))
    bob = lambda t: {"root": (0, 0, 0.16 * math.sin(max(0, min(t, 3.2) - 0.9) * 4.2))}
    c["PaleGarden"] = Clip(4.3, [(0, rest, "s"), (0.45, pray, "s"), (1.1, sit, "s"), (1.8, sit, "s"), (2.4, spread, "s"), (3.0, arch, "s"), (3.28, add(arch, {"root": (0, 0, 0.2)}), "s"), (3.5, release, "hit"), (3.62, add(release, body(0.2)), "out"), (3.95, release, "s"), (4.3, rest, "s")],
                             [(3.28, "windup_end"), (3.5, "impact")], beat=bob)
    # Life cycle: comes down as slowly as a petal, bows; laughs; lifts off in rage; reels; sinks down
    drift = add({"root": (0, 0, 8)}, body(0, 0, chest=-6, head=10), step("L", -0.2, 0, 0, 40), step("R", -0.1, 0.4, 0.5, 50), hands(2.8, -0.2, 6.6, (0.6, 1, 0)), cape(44, 26), scarf(30))
    touch = add(body(0.8, 0, lean=2, chest=2, head=4), wide(0.2, 0.2), hands(2.7, -0.4, 5.6, (0.6, 1, 0)), cape(26, 16), scarf(16))
    bow = add(body(0.7, 0, lean=18, chest=20, head=16, twist=14), step("L", 0.2, 0.7, 0.05, 15), step("R", 0.1, -0.3), hand("R", 0.2, -1.5, 5.6, (1, 0.2, 0.2)), hand("L", 2.7, 0.6, 5.4, (0.6, 1, 0)), cape(6))
    c["Entrance"] = Clip(1.7, [(0, drift, "s"), (0.62, touch, "out"), (0.82, add(touch, body(0.1)), "s"), (1.15, bow, "s"), (1.4, bow, "s"), (1.7, rest, "s")], [(0.62, "land")])
    laugh = add(body(0.3, -0.3, lean=-4, chest=-20, head=-24, tilt=8), wide(0.4, 0.3), hands(2.8, -0.8, 5.4, (0.6, 1, -0.2)), cape(16, 8))
    hide = add(body(0.6, 0, lean=6, chest=14, head=14, twist=-14), wide(0.3, 0.2), hand("R", 0.2, -1.9, 7.6, (1, 0, -0.6)), hand("L", 1.4, 0.6, 5.0, (0.8, 1, 0)))
    c["Phase2"] = Clip(1.3, [(0, rest, "s"), (0.3, hide, "s"), (0.48, laugh, "back"), (0.95, add(laugh, body(-0.05, chest=-3)), "s"), (1.3, rest, "s")], [(0.48, "roar")], shake=(0.46, 0.98, 1.8))
    curl = add({"root": (0, 0, 0.3)}, body(0.9, 0, lean=14, chest=20, head=20), wide(0.2, 0.2), hands(0.1, -1.6, 5.8, (1, 0.1, -0.4)), cape(2))
    burst = add({"root": (0, 0, 1.8)}, body(0, -0.2, lean=-6, chest=-22, head=-26), step("L", 0, 0.3, 0.1, 45), step("R", -0.1, 0.7, 0.5, 50), hands(3.0, -0.3, 7.6, (0.6, 1, 0)), cape(46, 24), scarf(26))
    c["Phase3"] = Clip(1.6, [(0, rest, "s"), (0.4, curl, "s"), (0.56, add(curl, body(0.1)), "s"), (0.76, burst, "back"), (1.2, add(burst, {"root": (0, 0, 0.2)}), "s"), (1.6, rest, "s")], [(0.76, "roar")], shake=(0.76, 1.24, 2.4))
    hit = add(body(0.4, -1.2, lean=-12, chest=-16, head=-20, twist=22), step("L", 0.3, 0.2), step("R", 0.3, 1.6), hands(2.4, -1.4, 7.0), cape(-4), scarf(20))
    sag = add(body(1.1, -0.4, lean=12, chest=16, head=16), step("L", 0.3, 0.1), step("R", 0.3, 1.2), hand("R", 0.3, -1.5, 5.6), hand("L", 1.9, -0.4, 3.8), cape(4))
    c["Stagger"] = Clip(1.1, [(0, rest, "s"), (0.14, hit, "out"), (0.34, add(hit, body(0.1, -0.1)), "s"), (0.64, sag, "s"), (1.1, rest, "s")])
    reach = add(body(0.2, -0.4, lean=-6, chest=-16, head=-26), wide(0.3, 0.3), hand("R", 1.4, -1.5, 9.0, (1, 0.4, 0)), hand("L", 2.4, 0, 4.2), cape(10))
    knees = add(body(2.75, -0.2, lean=2, chest=4, head=10), step("L", 0.3, 1.1, 0.2, 60), step("R", 0.3, 1.4, 0.2, 60), hands(1.9, -1.0, 2.7), cape(18, 34))
    flat = add(body(3.95, 0.8, lean=78, chest=4, head=-10, tilt=10), step("L", 0.2, 2.8, 0.1, 80), step("R", 0.3, 3.1, 0.1, 80), hand("R", 1.4, -4.2, 0.6, (1, 0.3, 0.6)), hand("L", 2.5, -1.6, 0.6, (1, 0.5, 0.6)), cape(2, -6))
    c["Death"] = Clip(1.7, [(0, rest, "s"), (0.18, hit, "out"), (0.52, reach, "s"), (0.7, add(reach, body(-0.05)), "s"), (1.0, knees, "hit"), (1.14, add(knees, body(chest=5, head=4)), "s"), (1.42, flat, "hit"), (1.5, add(flat, body(-0.1)), "out"), (1.7, flat, "s")], [(1.42, "fall")])
    return c
