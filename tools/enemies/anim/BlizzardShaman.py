"""Four-Hand Sovereign (W4B2, on the old shaman rig of parts): Magma Vent, Molten Stride, Eruption and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Short legs under a long coat, one-piece arms: the staff hand rests at (3.4, -2.1, 4.0), the free one at (2.87, 0, 3.1), shoulders at 4.55; arms reach 1.7 to 3.1 (staff) and 1.2 to 2.1 (free)."""
BLEND = "../../Worlds/old/World2/Enemies/Boss/Blizzard Shaman/rig/BlizzardShaman_Rig.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "BlizzardShaman_Rig", "BlizzardShaman", "Hips", "Torso", "Head", "Hand"
BONES = {"ArmS": "Arm_R", "HandS": "Hand_R", "ArmF": "Arm_L", "HandF": "Hand_L", "LegL": "Leg_L", "LegR": "Leg_R", "FootL": "Foot_L", "FootR": "Foot_R"}
LIMBS = {"Hand_R": ("Arm_R", 0.25), "Hand_L": ("Arm_L", 0.3), "Foot_L": ("Leg_L", 0.6), "Foot_R": ("Leg_R", 0.6)}
LOOSE = {"Cape": ("Torso", 0.08, 0.8), "CapeTail": ("Torso", 0.16, 1.2), "Pom": ("Head", 0.12, 1.4), "TasselL": ("Torso", 0.1, 1.5), "TasselR": ("Torso", 0.12, 1.5)}
FOLLOW = ("Hand_L",)
AIMS = {"Hand_R": Vector((-0.28, -0.29, 0.91)).normalized()}  # the staff


def cape(a, tail=None):
    """+ blows the cloak out behind him."""
    return {"Cape": (a, 0, 0), "CapeTail": (a * 0.7 if tail is None else tail, 0, 0)}


def staff(x, y, z, dx=0.28, dy=-0.29, dz=0.91):
    return armed("R", x, y, z, (dx, dy, dz))


def CLIPS():
    rest = {}
    c = {}
    # Magma Vent: swings the staff back and up, drives it into the ground, then rips it upward and the vents answer
    back_ = add(body(0.3, -0.35, lean=-4, chest=-4, head=-4, twist=-38), wide(0.3, 0.35), staff(3.9, 0.9, 5.2, 0.5, 0.6, 0.7), hand("L", 2.4, -1.7, 4.4), cape(-6))
    aloft = add(body(-0.12, -0.35, lean=-6, chest=-14, head=-12, twist=-12), wide(0.3, 0.35), staff(2.2, -0.8, 7.4, 0.2, 0.75, 0.6), hand("L", 1.4, -1.0, 6.2), cape(-10))
    slam = add(body(0.55, 0.75, lean=16, chest=22, head=-22, twist=16), wide(0.45, 0.5), staff(1.6, -2.7, 2.9, -0.1, -0.75, -0.6), hand("L", 2.7, -0.4, 4.2), cape(26))
    rip = add(body(0.05, -0.3, lean=-6, chest=-20, head=-22), wide(0.45, 0.5), staff(3.6, -1.0, 6.8, 0.35, 0.1, 0.9), hand("L", 3.3, -0.7, 5.9, (1, 0, 0)), cape(18))
    c["MagmaVent"] = Clip(2.0, [(0, rest, "s"), (0.4, back_, "s"), (0.78, aloft, "s"), (1.04, add(aloft, body(-0.04, -0.08, chest=-4)), "s"), (1.2, slam, "hit"), (1.3, add(slam, body(0.06, chest=3)), "out"), (1.5, rip, "back"), (1.7, add(rip, body(0, 0, chest=-3)), "s"), (2.0, rest, "s")],
                              [(1.04, "windup_end"), (1.2, "impact")], shake=(1.46, 1.8, 1.8))
    # Molten Stride: paws the ground, crouches behind the staff, then runs him down in three burning strides and brakes on his heels
    paw = add(body(0.2, -0.3, x=-0.25, lean=6, chest=8, head=-10, tilt=6), step("L", 0.1, 0.9, 0.35, 34), step("R", 0.2, -0.2), staff(3.4, -1.4, 4.8), hand("L", 2.7, -0.9, 3.9), cape(4))
    crouch = add(body(0.6, 0.15, lean=20, chest=16, head=-30), step("L", 0.3, 0.5, 0.1, 18), step("R", 0.25, -0.4), staff(3.0, 0.5, 3.7, 0.15, -0.95, 0.25), hand("L", 2.6, -0.7, 3.0), cape(8))
    run1 = add({"root": (0, 0, 0.5)}, body(0.15, 0.9, lean=24, chest=14, head=-34, twist=20), step("L", 0, -1.1, 0.55, -24), step("R", 0, 1.1, 0.5, 60), staff(2.8, 0.9, 4.0, 0.1, -0.98, 0.1), hand("L", 2.5, -1.5, 4.0), cape(56, 30))
    run2 = add({"root": (0, 0, 0.5)}, body(0.15, 0.9, lean=24, chest=14, head=-34, twist=-20), step("R", 0, -1.1, 0.55, -24), step("L", 0, 1.1, 0.5, 60), staff(3.0, -1.2, 4.2, 0.1, -0.98, 0.1), hand("L", 2.5, 1.3, 3.8), cape(60, 30))
    brake = add(body(0.4, -0.8, lean=-14, chest=2, head=4, twist=-24), step("L", 0.3, -1.0, 0.12, -20), step("R", 0.4, -0.2, 0, 0), staff(3.6, -1.6, 5.4, 0.4, -0.3, 0.86), hand("L", 3.3, 0.2, 5.0), cape(-34, -20))
    c["MoltenStride"] = Clip(1.8, [(0, rest, "s"), (0.2, paw, "s"), (0.34, add(paw, body(0.1), step("L", 0, -0.7, -0.3, -30)), "hit"), (0.62, crouch, "s"), (0.88, add(crouch, body(0.08, -0.15, chest=4)), "s"), (1.0, run1, "hit"), (1.14, run2, "lin"), (1.28, run1, "lin"), (1.42, brake, "out"), (1.58, brake, "s"), (1.8, rest, "s")],
                                 [(0.88, "windup_end"), (1.0, "impact")])
    # Eruption: plants the staff and hangs on it while the mountain swells behind him, hauls it up by inches, then throws the lid off (4 s channel)
    plant = add(body(0.35, 0.3, lean=10, chest=12, head=10), wide(0.4, 0.3), staff(1.3, -2.9, 4.4, -0.1, -0.05, 1), hand("L", 1.5, -1.7, 4.8), cape(-8))
    press = add(plant, body(0.3, 0.1, lean=4, chest=10, head=10), cape(-6))
    heave1 = add(body(0.35, -0.1, lean=0, chest=-4, head=-8), wide(0.5, 0.3), staff(3.0, -1.9, 5.6, 0.2, -0.15, 0.96), hand("L", 2.9, -1.2, 4.4, (1, 0, 0)), cape(10))
    heave2 = add(body(0.1, -0.3, lean=-4, chest=-14, head=-22), wide(0.5, 0.3), staff(3.3, -1.0, 6.6, 0.25, 0, 0.95), hand("L", 3.1, -0.9, 5.8, (1, 0, 0)), cape(20))
    coil = add(body(0.6, 0.1, lean=14, chest=20, head=6, twist=-18), wide(0.5, 0.3), staff(3.4, 0.2, 4.4, 0.5, 0.3, 0.8), hand("L", 1.9, -1.7, 3.7), cape(-14))
    blow = add({"root": (0, 0, 0.9)}, body(-0.1, -0.2, lean=-8, chest=-26, head=-30), both(foot=(0.1, 0.4, -0.1), Foot=(36, 0, 0)), staff(2.4, -0.6, 7.7, 0.15, -0.1, 0.98), hand("L", 2.9, -0.4, 6.4, (1, 0, 0)), cape(50, 30))
    c["Eruption"] = Clip(4.8, [(0, rest, "s"), (0.4, plant, "hit"), (1.0, press, "s"), (1.5, add(plant, body(0.1)), "s"), (2.0, add(press, body(0.05, chest=4)), "s"), (2.5, heave1, "s"), (2.75, add(heave1, body(0.16, 0.05, chest=5)), "s"), (3.25, heave2, "s"), (3.62, add(coil, body(-0.05)), "s"),
                               (3.84, add(coil, body(0.08, chest=3)), "s"), (4.0, blow, "hit"), (4.22, add(blow, {"root": (0, 0, 0.25)}), "out"), (4.42, add(crouch, body(-0.1)), "hit"), (4.8, rest, "s")],
                             [(3.84, "windup_end"), (4.0, "impact")], shake=(0.8, 3.84, 1.7))
    # Entrance: falls out of the sky curled behind the staff, lands on it, and raises it to the ring of pillars
    fall = add({"root": (0, 0, 13)}, body(0.2, 0, lean=16, chest=16, head=-24), both(foot=(0, 0.3, 0.2), Foot=(30, 0, 0)), staff(2.0, -2.0, 4.0, 0, -0.5, -0.85), hand("L", 2.6, -0.4, 5.4), cape(80, 40))
    land = add(body(0.7, 0.4, lean=18, chest=22, head=-20), wide(0.5, 0.4), staff(1.9, -2.6, 3.0, 0, -0.45, -0.9), hand("L", 2.9, -0.2, 3.9), cape(40, 20))
    rise_ = add(body(-0.05, -0.25, chest=-16, head=-18), wide(0.3, 0.2), staff(2.9, -0.8, 7.2, 0.2, 0.05, 0.97), hand("L", 3.1, -0.6, 5.0, (1, 0, 0)), cape(18))
    c["Entrance"] = Clip(1.7, [(0, fall, "s"), (0.3, land, "hit"), (0.42, add(land, body(0.08)), "out"), (0.8, land, "s"), (1.12, rise_, "back"), (1.4, add(rise_, body(0, 0, chest=-3)), "s"), (1.7, rest, "s")], [(0.3, "land"), (1.12, "roar")], shake=(1.1, 1.42, 1.8))
    hug = add(body(0.5, 0.1, lean=12, chest=24, head=16), wide(0.3, 0.3), staff(1.7, -1.9, 3.6), hand("L", 1.2, -1.6, 4.2), cape(-12))
    roar = add(body(0.1, -0.35, lean=-6, chest=-24, head=-30), wide(0.45, 0.35), staff(3.9, -0.4, 6.0, 0.7, 0, 0.7), hand("L", 3.6, -0.2, 5.4, (1, 0, 0)), cape(40, 24))
    c["Phase2"] = Clip(1.3, [(0, rest, "s"), (0.3, hug, "s"), (0.48, roar, "back"), (0.95, add(roar, body(0, -0.05, chest=-3)), "s"), (1.3, rest, "s")], [(0.48, "roar")], shake=(0.46, 1.0, 2.2))
    c["Phase3"] = Clip(1.6, [(0, rest, "s"), (0.26, aloft, "s"), (0.4, slam, "hit"), (0.52, add(slam, body(0.05)), "out"), (0.76, add(hug, body(0.1)), "s"), (1.0, add(blow, {"root": (0, 0, 0.4)}), "back"), (1.3, blow, "s"), (1.44, add(crouch, body(-0.2)), "hit"), (1.6, rest, "s")],
                           [(0.4, "stomp"), (1.0, "roar")], shake=(0.98, 1.34, 2.4))
    hit = add(body(0.2, -0.5, lean=-10, chest=-18, head=-20, twist=-20), step("L", 0.1, -0.2), step("R", 0.2, 0.6), staff(3.8, -0.6, 5.2, 0.7, 0, 0.7), hand("L", 3.0, -1.0, 4.9), cape(-24))
    sag = add(body(0.55, 0.3, lean=14, chest=20, head=22, tilt=-6), wide(0.3, 0.3), staff(2.2, -2.5, 4.0, 0, 0, 1), hand("L", 2.3, -1.2, 3.0), cape(8))
    c["Stagger"] = Clip(1.1, [(0, rest, "s"), (0.14, hit, "out"), (0.34, add(hit, body(0.05, -0.08)), "s"), (0.64, sag, "s"), (1.1, rest, "s")])
    # Death: leans on the staff, it slides away under him and he goes down on his face
    lean_ = add(body(0.5, 0.2, lean=8, chest=16, head=20), wide(0.3, 0.3), staff(1.5, -2.7, 4.4, 0, 0, 1), hand("L", 1.6, -1.7, 4.4), cape(-6))
    slip = add(body(0.7, 0.4, lean=24, chest=16, head=-20, tilt=-10), step("L", 0.2, 0.5, 0.1, 40), step("R", 0.2, 0.7, 0.1, 40), staff(3.2, -2.2, 2.9, 0.8, -0.4, 0.4), hand("L", 2.9, -1.2, 3.4), cape(10))
    down = add({"root": (0, 0, -0.2)}, body(0.95, 0.9, lean=66, chest=16, head=-4), step("L", 0.2, 1.9, 0.15, 80), step("R", 0.2, 2.0, 0.15, 80), staff(4.2, -2.6, 0.8, 0.9, -0.4, 0.02), hand("L", 3.0, -2.4, 0.8), cape(20))
    c["Death"] = Clip(1.7, [(0, rest, "s"), (0.18, hit, "out"), (0.5, lean_, "s"), (0.78, add(lean_, body(0.06, chest=4)), "s"), (1.0, slip, "s"), (1.3, down, "hit"), (1.42, add(down, {"root": (0, 0, 0.12)}), "out"), (1.7, down, "s")], [(1.3, "fall")])
    return c
