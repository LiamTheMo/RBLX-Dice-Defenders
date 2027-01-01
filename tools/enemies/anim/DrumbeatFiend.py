"""Fist Demon (model DrumbeatFiend): Meridian Compass, Pulse Step, Sky Hammer, Faultline Kick and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt."""
BLEND = "W2B2_FistDemon/W2B2_DrumbeatFiend.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "DrumbeatFiendRig", "DrumbeatFiend", "Pelvis", "Chest", "Head", "Hand"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "Upper", "Lower"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Knot": ("Pelvis", 0.08, 1.2), "Tail": ("Knot", 0.12, 1.4)}
FOLLOW = ("Hand_L", "Hand_R")


def sash(a):
    return {"Knot": (-a, 0, 0), "Tail": (-a * 0.8, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Meridian Compass: one slow circle of the palms, then a stamp that presses the seal into the ground
    circle1 = add(body(1.0, 0.1, twist=-22, lean=4), wide(0.7, 0.3), hand("R", 2.6, -1.0, 7.8), hand("L", 0.6, -2.4, 4.4, (1, 0.2, -0.6)))
    circle2 = add(body(1.0, 0.1, twist=22, lean=4), wide(0.7, 0.3), hand("L", 2.6, -1.0, 7.8), hand("R", 0.6, -2.4, 4.4, (1, 0.2, -0.6)))
    lift = add(body(0.1, -0.3, chest=-12, head=8), step("L", 0.5, 0), step("R", 0.3, -1.4, 2.4, 20), hands(1.5, -1.2, 9.6, (1, 0.3, 0)), sash(16))
    press = add(body(2.2, 0.5, lean=14, chest=10, head=-20), step("L", 0.8, 0.5), step("R", 0.9, -1.1), hands(1.9, -2.6, 2.7, (1, 0.4, 0.4)), sash(-10))
    c["MeridianCompass"] = Clip(2.4, [(0, rest, "s"), (0.42, circle1, "s"), (0.9, circle2, "s"), (1.22, lift, "s"), (1.42, add(lift, body(-0.05, -0.1, chest=-4)), "s"), (1.6, press, "hit"),
                                      (1.72, add(press, body(0.2, chest=3)), "out"), (2.0, press, "s"), (2.4, rest, "s")], [(1.42, "windup_end"), (1.6, "impact")])
    # Pulse Step: he drums on the ground with both fists, faster and faster, and bursts out of it (3.0 s channel)
    crouch = lambda s: add(body(2.3, 0.6, lean=22, chest=16, head=-26, twist=-16 * side(s)), wide(0.9, 0.4), hand(s, 1.5, -2.3, 5.6, (1, 0.4, 0.4)), hand("R" if s == "L" else "L", 1.3, -2.9, 1.5, (1, 0.4, 0.6)))
    beats, keys = (0.5, 0.95, 1.33, 1.65, 1.92, 2.15, 2.35, 2.52), [(0, rest, "s"), (0.28, crouch("R"), "s")]
    for i, b in enumerate(beats):
        keys.append((b, add(crouch("LR"[i % 2]), body(0.15)), "hit"))
    coil = add(body(2.6, 0.2, lean=26, chest=20, head=-30), step("L", 0.6, -1.3), step("R", 0.5, 1.6, 0.2, 45), hand("R", 2.2, 1.6, 4.4, (0.6, 1, 0.3)), hand("L", 1.3, -2.4, 4.0))
    burst = add({"root": (0, -1.6, 0.5)}, body(0.9, 1.0, lean=24, chest=4, head=-28, twist=18), step("L", 0.2, 2.2, 0.8, 60), step("R", 0.3, -1.7, 0.9, -8), hand("R", 0.7, -4.2, 6.6, (1, 0.2, -0.2)), hand("L", 2.2, 1.7, 4.8, (0.6, 1, 0)), sash(30))
    keys += [(2.82, coil, "s"), (3.0, burst, "hit"), (3.14, add(burst, {"root": (0, -0.4, -0.5)}, body(0.4)), "s"), (3.45, add(burst, {"root": (0, 0.4, -0.5)}, body(0.6)), "s"), (3.8, rest, "s")]
    c["PulseStep"] = Clip(3.8, keys, [(2.82, "windup_end"), (3.0, "impact")])
    # Sky Hammer: calls it down with one open arm, leaps after it, and both fists fall like a hammer
    call = add(body(0.7, -0.2, lean=-4, chest=-16, head=-18, twist=-18), wide(0.6, 0.6), hand("R", 1.6, -0.7, 10.6, (1, 0.3, 0)), hand("L", 2.6, -0.6, 3.8))
    dip = add(body(1.9, 0.1, lean=14, chest=12, head=-12), wide(0.6, 0.6), hands(2.4, 0.9, 4.2, (0.7, 1, 0)))
    air = add({"root": (0, -0.4, 2.2)}, body(0, -0.3, lean=-6, chest=-26, head=-8), step("L", 0.3, 0.9, 0.7, 50), step("R", 0.3, 1.3, 1.0, 60), hands(0.35, 0.7, 10.4, (1, 0.5, 0)), sash(34))
    smash = add(body(2.5, 1.2, lean=28, chest=26, head=-38), step("L", 0.9, -1.0), step("R", 0.9, 0.9, 0.1, 30), hands(0.4, -3.6, 1.7, (1, 0.2, 0.5)), sash(-24))
    c["SkyHammer"] = Clip(2.15, [(0, rest, "s"), (0.34, call, "s"), (0.6, add(call, body(-0.1, chest=-3)), "s"), (0.84, dip, "s"), (1.14, air, "out"), (1.2, add(air, body(chest=-4)), "s"), (1.35, smash, "hit"),
                                 (1.45, add(smash, body(0.15, chest=3)), "out"), (1.8, smash, "s"), (2.15, rest, "s")], [(1.2, "windup_end"), (1.35, "impact")], shake=(0.34, 0.66, 1.2))
    # Faultline Kick: turns his back, chambers the knee and drives the heel through the ground line
    turn_ = add(body(1.1, 0, lean=6, chest=6, twist=50), step("L", 0.3, -0.3, 0, 0, 40), step("R", 0.4, 0.6, 0, 0, -10), hands(1.4, -1.9, 6.6))
    chamber = add(body(0.4, -0.5, lean=-10, chest=4, head=4, twist=-14, tilt=8), step("L", -0.3, 0.2, 0, 0, 30), step("R", 0.2, -1.2, 3.9, 25), hand("L", 1.2, -2.0, 7.0), hand("R", 1.9, -1.4, 6.0), sash(18))
    kick = add(body(0.5, 0.2, lean=-26, chest=10, head=16, twist=-26, tilt=10), step("L", -0.4, 0.1, 0, 0, 40), step("R", -0.6, -4.3, 3.5, -48), hand("L", 1.6, -1.4, 6.4), hand("R", 3.3, 1.3, 5.6, (0.6, 1, 0)), sash(-26))
    plant = add(body(1.7, 1.0, lean=16, chest=12, head=-20, twist=-20), step("L", 0.5, 0.9, 0.1, 25), step("R", 0.5, -2.2), hand("L", 1.4, -2.2, 6.2), hand("R", 2.9, 0.6, 4.0))
    c["FaultlineKick"] = Clip(2.0, [(0, rest, "s"), (0.36, turn_, "s"), (0.56, add(turn_, body(0.15, twist=5)), "s"), (0.9, chamber, "s"), (1.04, add(chamber, body(-0.05, -0.1)), "s"), (1.2, kick, "hit"),
                                   (1.32, add(kick, body(0, 0.1)), "out"), (1.52, plant, "hit"), (1.68, add(plant, body(0.1)), "s"), (2.0, rest, "s")], [(1.04, "windup_end"), (1.2, "impact")])
    # Life cycle
    knee = add(body(3.0, 0.6, lean=26, chest=18, head=-16, twist=12), step("L", 0.9, -1.4), step("R", 0.5, 1.4, 0.2, 60), hand("R", 0.9, -2.7, 0.9, (1, 0.4, 0.5)), hand("L", 3.0, 1.2, 5.4, (0.6, 1, 0.4)), sash(-14))
    fall = add({"root": (0, 0, 9)}, body(0.6, 0, lean=8, chest=-10, head=10), step("L", 0.4, -0.6, 0.8, 20), step("R", 0.2, 0.8, 0.9, 50), hand("R", 1.6, -0.2, 9.8), hand("L", 3.0, 0.8, 6.4), sash(40))
    flex = add(body(1.1, 0, lean=4, chest=-10, head=-6), wide(0.9, 0.3), hands(2.6, -1.5, 6.6, (1, 0.1, -0.9)))
    roar = add(body(0.6, -0.1, lean=-6, chest=-28, head=-28), wide(0.9, 0.3), hands(3.4, 0.2, 5.6, (0.6, 1, 0.1)), sash(16))
    cross = add(body(1.8, 0.2, lean=14, chest=18, head=6), wide(0.9, 0.3), hands(-0.5, -1.9, 6.4, (1, 0, -0.4)))
    c["Entrance"] = Clip(1.7, [(0, fall, "s"), (0.3, knee, "hit"), (0.42, add(knee, body(0.15)), "out"), (0.85, knee, "s"), (1.2, flex, "back"), (1.42, add(flex, body(0.05)), "s"), (1.7, rest, "s")], [(0.3, "land")])
    c["Phase2"] = Clip(1.3, [(0, rest, "s"), (0.28, cross, "s"), (0.46, roar, "back"), (0.95, add(roar, body(-0.05, chest=-3)), "s"), (1.3, rest, "s")], [(0.46, "roar")], shake=(0.44, 0.98, 2.4))
    stamp = add(body(0.4, 0, lean=-4, chest=4, twist=14), step("L", 0.5, 0), step("R", 1.0, -0.6, 2.4, 10), hands(2.6, -1.3, 6.8, (1, 0.1, -0.9)))
    c["Phase3"] = Clip(1.6, [(0, rest, "s"), (0.24, stamp, "s"), (0.36, add(cross, body(0.3)), "hit"), (0.6, add(cross, body(0.45, chest=4)), "s"), (0.78, roar, "back"), (1.25, add(roar, body(0.1, chest=-4)), "s"), (1.6, rest, "s")], [(0.78, "roar")],
                       shake=(0.78, 1.3, 3.2))
    hit = add(body(0.5, -1.3, lean=-12, chest=-20, head=-20, twist=-24), step("L", 0.4, 1.6), step("R", 0.4, 0.2), hand("R", 3.0, 0.6, 7.0, (0.6, 1, 0)), hand("L", 2.6, -1.4, 5.8))
    sag = add(body(1.5, -0.4, lean=14, chest=16, head=14), step("L", 0.4, 1.3), step("R", 0.4, 0.1), hands(1.8, -1.6, 3.2))
    c["Stagger"] = Clip(1.1, [(0, rest, "s"), (0.14, hit, "out"), (0.34, add(hit, body(0.1, -0.1)), "s"), (0.64, sag, "s"), (1.1, rest, "s")])
    open_ = add(body(0.5, -0.5, lean=-8, chest=-26, head=-34), wide(0.7, 0.2), hands(3.5, -0.4, 5.4, (0.4, 1, 0)))
    knees = add(body(2.6, -0.2, lean=-4, chest=-14, head=-26), step("L", 0.6, 1.1, 0.2, 60), step("R", 0.6, 1.4, 0.2, 60), hands(3.0, -0.2, 3.2, (0.4, 1, 0)))
    flat = add(body(3.6, 0.9, lean=78, chest=6, head=-14, tilt=-8), step("L", 0.4, 2.6, 0.1, 80), step("R", 0.5, 3.0, 0.1, 80), hand("L", 2.6, -3.4, 0.7, (1, 0.3, 0.6)), hand("R", 3.0, -1.0, 0.7, (1, 0.6, 0.6)))
    c["Death"] = Clip(1.7, [(0, rest, "s"), (0.18, hit, "out"), (0.5, open_, "s"), (0.7, add(open_, body(-0.05, chest=-4)), "s"), (0.98, knees, "hit"), (1.1, add(knees, body(chest=4)), "s"), (1.36, flat, "hit"), (1.46, add(flat, body(-0.15)), "out"),
                            (1.7, flat, "s")], [(1.36, "fall")])
    return c
