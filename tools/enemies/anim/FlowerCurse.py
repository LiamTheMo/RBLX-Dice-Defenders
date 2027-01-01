"""Flower Curse: Cursed Mend, Domain Barrier, Stitch Swap and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Small rig (8 tall): rest wrists (2.12, -0.34, 2.86), shoulders at 4.7, arms 2 long, legs nearly straight: he has to sink before he can step wide."""
BLEND = "W4B1_FlowerCurse/W4B1_FlowerCurse.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "WildbloomRig", "FlowerCurse", "Hips", "Spine", "Head", "Fist"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Fist", "UpperArm", "LowerArm"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Silk": ("Hips", 0.12, 1.3), "Knot": ("Hips", 0.1, 1.2), "Whorl_L": ("Spine", 0.12, 1.4), "Whorl_R": ("Spine", 0.12, 1.4)}
FOLLOW = ("Fist_L", "Fist_R")


def crown(a, r=0):
    """The leaf loops on his shoulders: + lays them back, r spreads them outward."""
    return {"Whorl_L": (-a, r, 0), "Whorl_R": (-a, -r, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Cursed Mend: digs both fists into the ground, drinks from it, and grows upright with everything in bloom
    dig = add(body(0.85, 0.5, lean=30, chest=30, head=-12), wide(0.35, 0.3), hands(1.35, -2.1, 1.2, (1, 0.4, 0.3)), crown(-24, 8))
    drink = add(dig, body(0.1, 0, chest=6, head=16))
    bloom = add(body(-0.02, -0.25, lean=-8, chest=-26, head=-26), wide(0.1, 0.12), hands(2.75, -0.5, 6.2, (1, 0.3, -1)), wrist(-30), crown(36, 34))
    c["CursedMend"] = Clip(1.8, [(0, rest, "s"), (0.34, dig, "hit"), (0.46, add(dig, body(0.06)), "out"), (0.84, drink, "s"), (1.0, bloom, "hit"), (1.16, add(bloom, body(0, 0, chest=-5, head=-4)), "out"), (1.44, bloom, "s"), (1.8, rest, "s")],
                               [(0.84, "windup_end"), (1.0, "impact")], shake=(0.4, 0.86, 2.4))
    # Domain Barrier: palms together like a prayer, the chant shakes him, then he tears the air open to both sides and slams it shut round the board
    pray = add(body(0.25, 0, lean=2, chest=12, head=16), wide(0.15, 0.1), hands(0.28, -1.95, 4.5, (1, 0.1, -0.7)), wrist(-60), crown(-14))
    chant = add(pray, body(0.3, 0, chest=6, head=8), wide(0.1, 0.05), crown(-12))
    tear = add(body(0.35, -0.3, lean=-6, chest=-20, head=-16), wide(0.35, 0.25), hands(3.0, -0.5, 5.3, (0.6, 0.6, -0.8)), wrist(-50), crown(22, 24))
    seal = add(body(0.95, 0.45, lean=22, chest=24, head=-22), wide(0.45, 0.3), hands(1.0, -2.45, 2.2, (1, 0.3, 0.2)), crown(26, 10))
    c["DomainBarrier"] = Clip(2.3, [(0, rest, "s"), (0.32, pray, "s"), (0.84, chant, "s"), (1.1, tear, "back"), (1.33, add(tear, body(-0.03, -0.08, chest=-4)), "s"), (1.5, seal, "hit"), (1.62, add(seal, body(0.08, chest=3)), "out"), (1.95, seal, "s"), (2.3, rest, "s")],
                                  [(1.33, "windup_end"), (1.5, "impact")], shake=(0.4, 0.86, 1.8))
    # Stitch Swap: pinches a needle, draws the thread high, crosses it over and pulls the knot tight against his chest
    pinch = add(body(0.35, 0, chest=8, head=12, twist=-14), wide(0.2, 0.15), hand("L", 0.5, -1.9, 3.7, (1, 0.3, -0.4)), hand("R", 0.7, -1.85, 4.2, (1, 0.3, -0.4)))
    draw = add(body(0.1, -0.15, x=-0.15, chest=-10, head=-12, twist=-26), wide(0.2, 0.15), hand("L", 0.4, -1.95, 3.6, (1, 0.3, -0.4)), hand("R", 2.5, -0.7, 6.3, (1, 0.4, -0.4)), crown(16))
    cross = add(body(0.4, 0.15, chest=10, twist=16), wide(0.3, 0.2), hand("L", -0.5, -2.0, 4.7, (1, 0.2, -0.4)), hand("R", -0.7, -2.0, 4.0, (1, 0.2, -0.2)), crown(-10))
    knot = add(body(0.7, -0.2, lean=4, chest=-12, head=8), wide(0.45, 0.25), hands(3.1, -0.9, 4.4, (0.5, 1, 0)), crown(18, 14))
    c["StitchSwap"] = Clip(1.8, [(0, rest, "s"), (0.22, pinch, "s"), (0.46, draw, "s"), (0.7, cross, "s"), (0.86, add(cross, body(0.12, chest=5)), "s"), (1.0, knot, "hit"), (1.12, add(knot, body(0.05, chest=-4)), "out"), (1.42, knot, "s"), (1.8, rest, "s")],
                               [(0.86, "windup_end"), (1.0, "impact")], shake=(1.0, 1.4, 1.5))
    # Entrance: climbs out of the ground, one fist after the other, and stands up into a stretch
    under = add({"root": (0, 0, -7.6)}, body(0.5, 0, chest=20, head=30), hands(1.5, -0.8, 6.4), crown(-20))
    claw = add({"root": (0, 0, -3.6)}, body(0.6, 0.3, lean=16, chest=26, head=-24, tilt=8), hand("R", 1.7, -2.0, 4.2, (1, 0.5, 0.6)), hand("L", 1.7, -0.7, 6.4), crown(-20))
    haul = add({"root": (0, 0, -1.4)}, body(0.9, 0.5, lean=26, chest=26, head=-26, tilt=-8), hands(1.75, -2.0, 2.4, (1, 0.5, 0.6)), wide(0.2, 0.5), crown(10))
    crouch = add(body(0.95, 0.3, lean=22, chest=24, head=-14), wide(0.4, 0.3), hands(1.9, -1.7, 1.7, (1, 0.6, 0.4)), crown(16))
    stretch = add(body(0.05, -0.3, lean=-6, chest=-24, head=-28), wide(0.15, 0.15), hands(2.95, -0.2, 5.7, (1, 0.3, -1)), crown(34, 30))
    c["Entrance"] = Clip(1.7, [(0, under, "s"), (0.2, claw, "out"), (0.4, haul, "s"), (0.56, crouch, "hit"), (0.7, add(crouch, body(0.08)), "out"), (1.05, stretch, "back"), (1.38, add(stretch, body(0, 0, chest=-3)), "s"), (1.7, rest, "s")],
                             [(0.56, "land"), (1.05, "roar")], shake=(1.03, 1.4, 2))
    # Phase 2: curls over a pain in his chest and it bursts out as branches
    curl = add(body(0.7, 0.1, lean=16, chest=34, head=26), wide(0.3, 0.2), hands(0.45, -1.7, 4.2, (1, 0.2, 0.2)), crown(-26))
    burst = add(body(0.3, -0.3, lean=-8, chest=-30, head=-34), wide(0.35, 0.25), hands(2.9, 0.2, 4.5, (1, 0.8, 0)), crown(40, 36))
    c["Phase2"] = Clip(1.3, [(0, rest, "s"), (0.32, curl, "s"), (0.48, burst, "back"), (0.95, add(burst, body(0, -0.05, chest=-4)), "s"), (1.3, rest, "s")], [(0.48, "roar")], shake=(0.1, 1.0, 2))
    # Phase 3: stamps left and right, beats the ground with both fists, rises roaring
    lift = add(body(0.5, 0, x=-0.45, tilt=14, chest=8), step("L", 0.4, -0.3, 1.0, -8), step("R", 0.25, 0.1), hands(2.3, -0.9, 4.9))
    lift2 = add(body(0.4, -0.3, chest=-22, head=-18), wide(0.35, 0.2), hands(1.2, -0.3, 6.6, (1, 0.3, 0)), crown(20))
    pound = add(body(0.95, 0.55, lean=28, chest=30, head=-20), wide(0.4, 0.3), hands(1.2, -2.2, 1.0, (1, 0.3, 0.4)), crown(24, 10))
    c["Phase3"] = Clip(1.6, [(0, rest, "s"), (0.2, lift, "s"), (0.32, add(crouch, body(-0.3)), "hit"), (0.52, lift2, "s"), (0.66, pound, "hit"), (0.78, add(pound, body(0.06)), "out"), (1.0, burst, "back"), (1.3, add(burst, body(0, 0, chest=-3)), "s"), (1.6, rest, "s")],
                           [(0.32, "stomp"), (0.66, "impact"), (1.0, "roar")], shake=(0.98, 1.34, 2.4))
    hit = add(body(0.35, -0.55, lean=-10, chest=-22, head=-20, twist=18), step("L", 0.15, -0.1), step("R", 0.3, 0.75), hand("L", 2.7, -1.2, 5.2), hand("R", 2.6, -0.6, 4.3), crown(-22))
    sag = add(body(0.75, 0.3, lean=16, chest=26, head=24, tilt=8), wide(0.35, 0.3), hands(1.6, -1.5, 2.2), crown(-10))
    c["Stagger"] = Clip(1.1, [(0, rest, "s"), (0.14, hit, "out"), (0.34, add(hit, body(0.06, -0.08)), "s"), (0.64, sag, "s"), (1.1, rest, "s")])
    # Death: reaches for the light once more, his knees go, and he stays on them as a dead tree
    reach = add(body(0.3, 0.1, chest=-18, head=-24, twist=-12), wide(0.25, 0.3), hand("R", 0.9, -1.2, 6.6, (1, 0.2, 0)), hand("L", 1.9, -0.8, 3.0), crown(12))
    knees = add(body(1.42, 0.2, lean=6, chest=16, head=20), step("L", 0.4, 1.3, 0.25, 74), step("R", 0.4, 1.2, 0.25, 74), hands(2.0, -1.0, 2.4), crown(-20))
    down = add(body(1.75, 0.55, lean=34, chest=36, head=22), step("L", 0.5, 1.5, 0.25, 78), step("R", 0.5, 1.4, 0.25, 78), hands(1.7, -2.0, 0.55, (1, 0.6, 0.5)), crown(-44, 20))
    c["Death"] = Clip(1.7, [(0, rest, "s"), (0.18, hit, "out"), (0.52, reach, "s"), (0.7, add(reach, body(-0.04)), "s"), (0.94, knees, "hit"), (1.1, add(knees, body(chest=5, head=4)), "s"), (1.36, down, "hit"), (1.46, add(down, body(-0.06)), "out"), (1.7, down, "s")],
                          [(0.94, "collapse"), (1.36, "fall")])
    return c
