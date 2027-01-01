"""Scythe Demon (model CrescentLord): Twin Reap, Venom Bloom, Reaping Guard, Crimson Gyre and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt."""
BLEND = "W2B1_ScytheDemon/W2B1_CrescentLord_Redesign.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "CrescentRig", "CrescentLord", "Pelvis", "Chest", "Head", "Hand"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "Upper", "Lower"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Flap": ("Pelvis", 0.1, 1.5), "Tail": ("Pelvis", 0.12, 1.5), "Tie_L": ("Chest", 0.1, 1.2), "Tie_R": ("Chest", 0.1, 1.2)}
FOLLOW = {}
AIMS = {"Hand_R": Vector((0.13, -0.51, -2.84)).normalized(), "Hand_L": Vector((-0.13, -0.51, -2.84)).normalized()}


def skirt(a):
    return {"Flap": (-a, 0, 0), "Tail": (a, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Twin Reap: uncoils tall with both sickles behind his head, leaps, and lands in one crossing cut
    prowl = add(body(1.4, -0.5, lean=10, chest=16, head=-16, twist=-14), wide(0.5, 0.6), both_armed(2.9, 0.6, 4.6, (0.5, 0.9, -0.5)), skirt(-6))
    raise_ = add(body(0.1, -0.7, lean=-8, chest=-24, head=-4), wide(0.4, 0.6), both_armed(2.9, 1.0, 9.0, (0.45, 0.9, 0.55), (1, 0.4, 0.2)), skirt(-10))
    leap = add({"root": (0, -0.4, 1.9)}, body(0.2, -0.2, lean=-4, chest=-26, head=-10), step("L", 0.4, 0.5, 0.9, 40), step("R", 0.4, 0.9, 0.4, 55), both_armed(2.7, 1.2, 9.2, (0.4, 0.95, 0.4), (1, 0.4, 0.2)), skirt(24))
    reap = add(body(2.1, 1.4, lean=24, chest=26, head=-34), step("L", 0.7, -1.7), step("R", 0.7, 1.1, 0.1, 35), both_armed(-1.3, -3.2, 4.2, (-1, -0.45, -0.35), (1, 0.4, 0.7)), skirt(-22))
    spread = add(body(1.9, 1.5, lean=20, chest=8, head=-26), step("L", 0.7, -1.7), step("R", 0.7, 1.1, 0.1, 35), both_armed(3.5, 0.2, 5.0, (0.8, 0.7, 0.3)), skirt(-6))
    c["TwinReap"] = Clip(2.2, [(0, rest, "s"), (0.34, prowl, "s"), (0.52, prowl, "s"), (0.86, raise_, "s"), (1.02, add(raise_, body(0.1, -0.1, chest=-4)), "s"), (1.22, leap, "out"), (1.4, reap, "hit"),
                               (1.5, add(reap, body(0.2, chest=3)), "out"), (1.68, spread, "back"), (1.85, spread, "s"), (2.2, rest, "s")], [(1.22, "windup_end"), (1.4, "impact")])
    # Venom Bloom: stabs both sickles into the ground, strains against the roots, and rips them out
    stab_up = add(body(0.4, -0.4, chest=-14, head=-12), wide(0.6, 0.3), both_armed(1.7, -1.0, 8.6, (0.1, -0.35, -1), (1, 0.3, 0)))
    stab = add(body(2.7, 0.8, lean=30, chest=30, head=-34), wide(0.9, 0.3), both_armed(1.6, -2.7, 2.7, (-0.1, -0.2, -1), (1, 0.5, 0.6)), skirt(-10))
    strain = add(stab, body(-0.35, -0.7, lean=-6, chest=-8, head=10))
    strain.update(both_armed(1.55, -2.3, 3.0, (-0.1, -0.35, -1), (1, 0.5, 0.6)))
    rip = add(body(0.3, -0.6, lean=-12, chest=-30, head=-22), wide(0.9, 0.3), both_armed(3.2, -1.2, 8.6, (0.55, 0.1, 1), (1, 0.4, -0.5)), skirt(20))
    grin = add(body(1.1, 0.1, lean=4, chest=4, head=-10, tilt=10), wide(0.8, 0.3), both_armed(3.5, -0.8, 5.0, (0.7, -0.5, 0.2)))
    c["VenomBloom"] = Clip(2.4, [(0, rest, "s"), (0.3, stab_up, "s"), (0.46, stab, "hit"), (0.8, strain, "s"), (1.0, stab, "s"), (1.38, add(strain, body(-0.1, -0.15, chest=-3)), "s"), (1.6, rip, "hit"),
                                 (1.74, add(rip, body(-0.1, chest=-4)), "out"), (2.05, grin, "s"), (2.4, rest, "s")], [(1.38, "windup_end"), (1.6, "impact")], shake=(0.55, 1.42, 2))
    # Reaping Guard: rolls the sickles round his wrists one after the other, then locks them crossed before his chest
    r1 = add(body(0.7, -0.1, twist=-26, chest=4), wide(0.5, 0.4), armed("R", 2.8, -1.4, 6.6, (0.3, 0.2, 1)), armed("L", 2.4, -0.2, 4.6, (0.6, 0.6, -0.5)))
    r2 = add(body(0.8, 0, twist=-10, chest=4), wide(0.5, 0.4), armed("R", 2.7, -1.9, 6.0, (1, -0.4, -0.1)), armed("L", 2.6, -0.8, 5.4, (0.6, 0.3, 0.6)))
    r3 = add(body(0.7, -0.1, twist=26, chest=4), wide(0.5, 0.4), armed("R", 2.6, -1.0, 5.0, (0.3, -0.6, -1)), armed("L", 2.8, -1.4, 6.8, (0.3, 0.2, 1)))
    open_ = add(body(0.2, -0.5, chest=-16, head=-10), wide(0.5, 0.4), both_armed(3.7, -0.6, 7.6, (0.5, 0.2, 1)), skirt(-8))
    lock = add(body(1.5, 0.2, lean=8, chest=14, head=-14), wide(0.7, 0.5), both_armed(-0.35, -2.7, 6.0, (-0.75, -0.25, 1), (1, 0.1, -0.3)), skirt(10))
    c["ReapingGuard"] = Clip(2.1, [(0, rest, "s"), (0.26, r1, "s"), (0.44, r2, "lin"), (0.62, r3, "lin"), (0.92, open_, "s"), (1.12, add(open_, body(-0.05, -0.1, chest=-3)), "s"), (1.3, lock, "hit"),
                                   (1.4, add(lock, body(0.2, chest=3)), "out"), (1.8, lock, "s"), (2.1, rest, "s")], [(1.12, "windup_end"), (1.3, "impact")], shake=(1.3, 1.5, 1.5))
    # Crimson Gyre: a whirl that starts slow, lifts him off the floor and ends in both blades driven down (3.5 s channel)
    wind = add(body(1.5, 0, lean=6, chest=10, twist=-40), wide(0.5, 0.2), armed("R", 3.2, 1.0, 5.2, (1, 0.4, 0)), armed("L", 1.4, -2.6, 5.4, (-0.9, -0.6, 0)))
    whirl = add(body(0.9, 0, lean=8, chest=4, head=-8, tilt=8), step("L", 0.5, -0.4, 0.1), step("R", 0.2, 0.6, 0.1, 25), both_armed(4.0, 0, 6.4, (1, 0.25, 0.05), (0.2, 1, 0)), skirt(30))
    fly = add({"root": (0, 0, 1.6)}, body(0.2, 0, lean=10, chest=-4, head=-10, tilt=-8), step("L", 0.0, -0.2, 0.2, 40), step("R", 0.0, 0.7, 0.9, 60), both_armed(4.0, 0, 7.2, (1, 0.35, 0.2), (0.2, 1, 0)), skirt(46))
    top = add({"root": (0, 0, 2.6)}, body(0, -0.2, lean=-6, chest=-26, head=-16), step("L", 0.4, 0.5, 0.9, 45), step("R", 0.4, 0.9, 0.5, 55), both_armed(2.3, 0.6, 9.6, (0.2, 0.8, 0.8), (1, 0.4, 0)), skirt(20))
    slam = add(body(2.8, 1.0, lean=30, chest=30, head=-36), wide(1.0, 0.4), both_armed(1.9, -3.3, 2.6, (0.2, -0.8, -0.7), (1, 0.4, 0.7)), skirt(-24))
    turn = lambda t: spin(360 * 7 * (min(t, 3.12) - 0.5) ** 2 / 2.62 ** 2 if t > 0.5 else 0)
    c["CrimsonGyre"] = Clip(4.3, [(0, rest, "s"), (0.5, wind, "s"), (1.0, whirl, "s"), (2.1, add(whirl, body(-0.2)), "s"), (2.7, fly, "s"), (3.12, add(fly, {"root": (0, 0, 0.5)}), "s"), (3.32, top, "out"), (3.5, slam, "hit"),
                                  (3.62, add(slam, body(0.2, chest=3)), "out"), (3.95, slam, "s"), (4.3, rest, "s")], [(3.32, "windup_end"), (3.5, "impact")], beat=turn)
    # Life cycle: drops out of the sky onto his blades; shows his teeth; loses himself in the roar; reels; falls
    air = add({"root": (0, 0, 9)}, fly)
    land = add(slam, body(0.1))
    rise = add(body(0.9, 0.2, lean=6, chest=-4, head=-14, tilt=12), wide(0.7, 0.4), armed("R", 2.6, -1.4, 7.4, (-0.3, -0.4, 1)), armed("L", 3.3, 0.2, 4.6, (0.6, 0.4, -0.7)))
    roar = add(body(0.7, 0, lean=-8, chest=-28, head=-26), wide(0.8, 0.4), both_armed(3.7, 0.5, 7.4, (0.8, 0.5, 0.6), (0.4, 1, -0.4)), skirt(18))
    c["Entrance"] = Clip(1.7, [(0, air, "s"), (0.3, land, "hit"), (0.42, add(land, body(0.2)), "out"), (0.8, land, "s"), (1.15, rise, "s"), (1.42, rise, "s"), (1.7, rest, "s")], [(0.3, "land")])
    c["Phase2"] = Clip(1.3, [(0, rest, "s"), (0.3, prowl, "s"), (0.46, roar, "back"), (0.95, add(roar, body(-0.05, chest=-3)), "s"), (1.3, rest, "s")], [(0.46, "roar")], shake=(0.44, 0.98, 2.4))
    c["Phase3"] = Clip(1.6, [(0, rest, "s"), (0.3, add(lock, body(0.6)), "s"), (0.5, add(lock, body(0.7, chest=6)), "s"), (0.66, add(roar, {"root": (0, 0, 0.8)}, step("L", 0, 0, -0.6, 25), step("R", 0, 0, -0.6, 25)), "out"), (0.84, roar, "hit"), (1.25, add(roar, body(0.1, chest=-4)), "s"), (1.6, rest, "s")],
                       [(0.66, "roar")], shake=(0.84, 1.3, 3.2))
    hit = add(body(0.4, -1.5, lean=-14, chest=-20, head=-18, twist=26), step("L", 0.4, 0.2), step("R", 0.4, 1.8), both_armed(3.6, -0.6, 7.2, (0.7, -0.4, 0.6)), skirt(-20))
    sag = add(body(1.4, -0.6, lean=12, chest=18, head=16), step("L", 0.4, 0.1), step("R", 0.4, 1.4), both_armed(2.4, -1.2, 3.8, (0.1, -0.3, -1)))
    c["Stagger"] = Clip(1.1, [(0, rest, "s"), (0.14, hit, "out"), (0.34, add(hit, body(0.1, -0.1)), "s"), (0.64, sag, "s"), (1.1, rest, "s")])
    knees = add(body(2.7, -0.2, lean=8, chest=14, head=26), step("L", 0.6, 1.0, 0.2, 60), step("R", 0.6, 1.3, 0.2, 60), both_armed(2.7, -1.0, 3.3, (0.4, -0.7, -0.5)))
    flat = add(body(3.55, 0.8, lean=76, chest=8, head=-20, tilt=6), step("L", 0.5, 2.6, 0.1, 80), step("R", 0.5, 2.9, 0.1, 80), both_armed(2.9, -3.2, 0.9, (0.6, -1, 0), (1, 0.3, 0.6)), skirt(10))
    c["Death"] = Clip(1.7, [(0, rest, "s"), (0.18, hit, "out"), (0.42, add(hit, body(0.1, -0.1, chest=-4)), "s"), (0.82, knees, "hit"), (1.05, add(knees, body(chest=5, head=4)), "s"), (1.32, flat, "hit"), (1.42, add(flat, body(-0.15)), "out"), (1.7, flat, "s")], [(1.32, "fall")])
    return c
