"""King Ant: Wing Gale, Brood Sac, Chrysalis (+ hold), Updraft, Devour, Hive Frenzy. The impact marks sit on BossAbilityLib's CastAt."""
BLEND = "W1B1_KingAnt/W1B1_KingAnt.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "KingAnt", "KingAntNew", "Pelvis", "Thorax", "Head", "Claw"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Claw", "Upper", "Forearm"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Feeler_L": ("Head", 0.1, 0.9), "Feeler_R": ("Head", 0.1, 0.9), "Wing_L": ("Thorax", 0.07, 0.5), "Wing_R": ("Thorax", 0.07, 0.5),
         "Pinion_L": ("Thorax", 0.1, 0.6), "Pinion_R": ("Thorax", 0.1, 0.6)}
FOLLOW = ("Claw_L", "Claw_R")


def wing(up=0, fwd=0, fan=18, flap=0):
    """up: degrees each wing lifts out to the side; fwd sweeps the tips forward; fan spreads the second pair behind the first."""
    return both(Wing=(flap, -up, -fwd), Pinion=(flap, -(up + fan), -fwd * 0.8))


def buzz(t0, t1, amp, rate=52):
    def f(t):
        if not t0 < t < t1:
            return {}
        k = amp * min(1, (t - t0) / 0.15, (t1 - t) / 0.15)
        return both(Wing=(0, k * math.sin(t * rate), 0), Pinion=(0, k * math.sin(t * rate + 1.8), 0))
    return f


def CLIPS():
    rest = {}
    c = {}
    # Wing Gale: drops low, wings climb behind him, hangs on his toes, then one whole-body flap forward
    coil = add(body(1.5, -0.4, lean=16, chest=20, head=-22), wide(0.55, 0.5), hands(1.5, 0.9, 4.2, (1, 1, 0.4)), wing(34, -20))
    tall = add(body(-0.25, -0.9, lean=-10, chest=-22, head=8), wide(0.55, 0.6), hands(3.6, 0.9, 8.6, (0.6, 1, -0.2)), wrist(-35), wing(128, -34, 26))
    clap = add(body(1.3, 1.6, lean=18, chest=26, head=-34), wide(0.6, 0.9), hands(1.3, -4.2, 5.4, (1, 0, 0.6)), wrist(40), wing(78, 74, 14))
    c["WingGale"] = Clip(1.8, [(0, rest, "s"), (0.3, coil, "out"), (0.42, coil, "s"), (0.76, tall, "s"), (0.88, add(tall, wing(8, -8, 0), body(-0.1)), "s"), (1.0, clap, "hit"),
                               (1.14, add(clap, body(0.25, 0.3), wing(-20, 10, 0)), "out"), (1.42, add(body(0.7, 0.6, chest=8, head=-12), wide(0.55, 0.5), hands(2.6, -0.8, 3.9), wing(40, 10)), "s"), (1.8, rest, "s")],
                         [(0.88, "windup_end"), (1.0, "impact")], beat=buzz(0.45, 0.87, 6))
    # Brood Sac: digs both claws in, strains, heaves the sac up and drives it down in front of him
    dig = add(body(2.1, 0.7, lean=26, chest=30, head=-26), wide(0.75, 0.35), hands(0.95, -2.9, 1.1, (1, 0.4, 0.6)), wrist(20), wing(24, -10))
    pull = add(dig, body(-0.25, -0.45, chest=-6, head=8), hands(0.0, 0, 0), {})
    pull.update(hands(1.05, -2.5, 1.9, (1, 0.6, 0.5)))
    lift = add(body(-0.1, -0.5, lean=-10, chest=-18, head=-6), wide(0.75, 0.35), hands(1.15, -1.5, 9.6, (1, 0.2, 0)), wrist(-25), wing(70, -20))
    plant = add(body(2.3, 1.5, lean=30, chest=34, head=-30), wide(0.75, 0.7), hands(1.2, -4.4, 1.9, (1, 0.1, 0.8)), wrist(35), wing(96, 20))
    c["BroodSac"] = Clip(2.0, [(0, rest, "s"), (0.32, dig, "out"), (0.62, pull, "s"), (0.94, lift, "s"), (1.05, add(lift, body(-0.05, -0.2, chest=-5)), "s"), (1.2, plant, "hit"),
                               (1.32, add(plant, body(0.2)), "out"), (1.6, plant, "s"), (2.0, rest, "s")], [(1.05, "windup_end"), (1.2, "impact")], shake=(0.36, 0.64, 1.6))
    # Chrysalis: folds in on himself with the wings shut round him, then tears open and pours the light out in front
    wrap = add(body(2.2, -0.2, lean=14, chest=30, head=30), step("L", 0.45, -0.9), step("R", 0.3, 0.9, 0.1, 25), hands(0.35, -1.4, 6.0, (1, -0.5, -0.6)), wing(26, 88, -8))
    tight = add(wrap, body(0.25, -0.1, chest=6, head=6), wing(-4, 12, 0))
    burst = add(body(0.9, 0.9, lean=6, chest=-16, head=-24), step("L", 0.45, -0.9), step("R", 0.3, 0.9), hands(3.3, -2.2, 6.6, (0.5, 1, -0.4)), wrist(-50), wing(118, -10, 24))
    feed = add(body(1.9, 0.9, lean=16, chest=16, head=-20), step("L", 0.45, -0.9), step("R", 0.3, 0.9, 0.05, 15), hands(1.5, -3.6, 4.7, (1, 0.2, -0.4)), wrist(-55), wing(52, 6, 20))
    c["Chrysalis"] = Clip(2.3, [(0, rest, "s"), (0.5, wrap, "s"), (1.2, tight, "s"), (1.34, add(tight, body(0.2)), "s"), (1.5, burst, "hit"), (1.66, add(burst, body(-0.15, chest=-5), wing(8, -8, 0)), "out"), (2.3, feed, "s")],
                          [(1.34, "windup_end"), (1.5, "impact")], shake=(0.7, 1.42, 2.4))
    pour = lambda t: add(feed, body(0.22 * math.sin(math.tau * t), 0, chest=4 * math.sin(math.tau * t - 0.6), head=5 * math.sin(math.tau * t - 1.2)),
                         both(Wing=(0, 7 * math.sin(math.tau * t * 3), 0), Pinion=(0, 7 * math.sin(math.tau * t * 3 + 2), 0), claw=(0.12 * math.sin(math.tau * t), 0, 0.25 * math.sin(math.tau * t + 0.8))))
    c["ChrysalisHold"] = Clip(1.0, [(t / 12, pour(t / 12), "lin") for t in range(13)], loop=True)
    # Updraft: scoops the air off the floor and throws it over his head, leaving the ground for a moment
    scoop = add(body(2.2, 0.4, lean=24, chest=28, head=-8), wide(0.8, 0.2), hands(2.2, -1.6, 1.2, (1, 0.8, 0.3)), wrist(-30), wing(30, -26))
    soar = add({"root": (0, 0, 1.5)}, body(-0.2, 0, lean=-10, chest=-22, head=-22), step("L", 0.1, -0.2, 0.0, 42), step("R", 0.1, 0.5, 0.0, 58), hands(2.3, -0.5, 10.4, (1, 0.2, -0.2)), wrist(-40), wing(132, 0, 22))
    hang = add(soar, {"root": (0, 0, 0.35)}, wing(-46, 10, 0))
    land = add(body(1.4, 0.2, lean=10, chest=12, head=-16), wide(0.6, 0.2), hands(3.4, -0.6, 5.4, (0.6, 1, 0)), wing(66, -10))
    c["Updraft"] = Clip(1.8, [(0, rest, "s"), (0.42, scoop, "out"), (0.74, add(scoop, body(0.25, chest=4)), "s"), (1.0, soar, "hit"), (1.18, hang, "out"), (1.4, land, "hit"), (1.8, rest, "s")],
                        [(0.74, "windup_end"), (1.0, "impact")], beat=buzz(0.45, 1.35, 9))
    # Devour: throws his arms wide, snaps them shut on the prey, bites, then tips his head back and swallows
    gape = add(body(0.7, -1.2, lean=-6, chest=-20, head=-16), step("L", 0.4, -0.7), step("R", 0.4, 0.8), hands(3.9, -0.9, 6.8, (0.5, 1, 0)), wrist(-45), wing(86, -24))
    snatch = add(body(1.5, 2.0, lean=24, chest=26, head=-34), step("L", 0.4, -1.7), step("R", 0.4, 0.9, 0.1, 30), hands(0.7, -4.0, 5.3, (1, 0, 0.2)), wrist(20), wing(48, -30))
    bite = add(body(1.0, 1.1, lean=14, chest=22, head=26), step("L", 0.4, -1.7), step("R", 0.4, 0.9, 0.1, 30), hands(0.55, -2.5, 6.4, (1, 0.2, -0.4)), wrist(20), wing(60, -20))
    gulp = add(body(0.2, -0.3, lean=-8, chest=-22, head=-42), wide(0.5, 0.6), hands(2.9, 0.2, 5.2, (1, 1, 0)), wing(104, -20))
    c["Devour"] = Clip(1.8, [(0, rest, "s"), (0.46, gape, "out"), (0.82, add(gape, body(0, -0.2, chest=-5, head=-5)), "s"), (1.0, snatch, "hit"), (1.14, bite, "out"), (1.22, add(bite, body(head=-14)), "s"), (1.29, bite, "s"),
                             (1.55, gulp, "s"), (1.8, rest, "s")], [(0.82, "windup_end"), (1.0, "impact")])
    # Hive Frenzy: a roar that shakes him, then a low flying charge down the road
    cower = add(body(1.7, -0.6, lean=20, chest=28, head=20), wide(0.6, 0.4), hands(0.9, -1.5, 5.0, (1, 0.6, 0)), wing(30, 30))
    roar = add(body(0.5, -0.3, lean=-8, chest=-28, head=-34), wide(0.7, 0.4), hands(3.7, 0.4, 7.6, (0.3, 1, -0.6)), wrist(-30), wing(112, -26, 26))
    charge = add({"root": (0, 0, 0.9)}, body(0.9, 0.6, lean=44, chest=18, head=-48), step("L", 0.1, 2.2, 0.9, 70), step("R", 0.1, 2.9, 0.4, 80), hands(1.9, 1.3, 4.6, (1, 0.6, 0.6)), wing(64, -58, 14))
    brake = add(body(1.6, -0.6, lean=-4, chest=12, head=-18), step("L", 0.5, -1.5, 0, -14), step("R", 0.6, 0.5), hands(3.3, -1.2, 4.2, (0.6, 1, 0.2)), wing(100, 30))
    c["HiveFrenzy"] = Clip(1.8, [(0, rest, "s"), (0.3, cower, "out"), (0.46, roar, "back"), (0.84, add(roar, body(0, -0.2, chest=-4)), "s"), (1.0, charge, "hit"), (1.3, add(charge, body(0.2)), "s"), (1.48, brake, "out"), (1.8, rest, "s")],
                           [(0.84, "windup_end"), (1.0, "impact")], shake=(0.42, 0.88, 3), beat=buzz(0.42, 1.4, 11, 62))
    return c
