"""Hollow Cocoon Colossus (W4B3, on the old dragon rig of parts): Root Bind, Saplings, Bark Armor, Bloom and its life-cycle clips. Impacts sit on BossAbilityLib's CastAt.
Hips at 2.7 over short legs, head pivot (0, -0.8, 4.7), shoulders (2.3, -0.4, 3.7) with the claws 2.8 ahead, wings from (1.5, 1, 4.6) up and out."""
BLEND = "../../Worlds/old/World2/Enemies/Boss/Ice Dragon/rig/IceDragon_Rig.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "IceDragon_Rig", "IceDragon", "Hips", "Torso", "Head", "Arm"
BONES = {"WingL": "Wing_L", "WingR": "Wing_R", "WingTipL": "Tip_L", "WingTipR": "Tip_R", "ArmL": "Arm_L", "ArmR": "Arm_R", "LegL": "Leg_L", "LegR": "Leg_R",
         "ShinL": "Shin_L", "ShinR": "Shin_R", "FootL": "Foot_L", "FootR": "Foot_R"}
LIMBS = {"Foot_L": ("Leg_L", "Shin_L"), "Foot_R": ("Leg_R", "Shin_R")}
FOLLOW = ()
LOOSE = {"TailB": ("TailA", 0.09, 0.8), "TailC": ("TailA", 0.18, 1.2), "Tip_L": ("Wing_L", 0.07, 0.45), "Tip_R": ("Wing_R", 0.07, 0.45)}


def wings(down=0, back=0, tip=0):
    """down + beats them outward and down, - folds them up over the back; back + sweeps them behind; tip bends the ends further."""
    return {"Wing_L": (0, down, back), "Wing_R": (0, -down, -back), "Tip_L": (0, tip, 0), "Tip_R": (0, -tip, 0)}


def arm(s, up=0, out=0, roll=0):
    """up + lifts the claws, out + opens the arm sideways."""
    return {f"Arm_{s}": (-up, side(s) * roll, side(s) * out)}


def arms(up=0, out=0, roll=0):
    return {**arm("L", up, out, roll), **arm("R", up, out, roll)}


def tail(lift=0, swing=0):
    return {"TailA": (lift, 0, swing)}


def jaw(a):
    return {"Jaw": (a, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Root Bind: rears up, buries both claws in the ground, and heaves until the roots come out on the board
    rear = add(body(-0.02, -0.4, lean=-14, chest=-14, head=-8), wide(0.3, 0.3), arms(70, 20), wings(-14, 6), tail(-10), jaw(14))
    dig = add(body(0.6, 0.6, lean=22, chest=20, head=-20), wide(0.35, 0.4), arms(-34, -8), wings(34, 14, 10), tail(26), jaw(4))
    strain = add(dig, body(0.12, -0.25, lean=4, chest=4, head=16), arms(-6, 4), wings(-16), tail(-10))
    heave = add(body(0.1, -0.45, lean=-8, chest=-16, head=-26), wide(0.35, 0.4), arms(44, 34), wings(24, -4, 14), tail(-6), jaw(34))
    c["RootBind"] = Clip(2.0, [(0, rest, "s"), (0.3, rear, "s"), (0.46, dig, "hit"), (0.56, add(dig, body(0.06)), "out"), (1.02, strain, "s"), (1.2, heave, "hit"), (1.34, add(heave, body(0, -0.06, chest=-4)), "out"), (1.62, heave, "s"), (2.0, rest, "s")],
                             [(1.02, "windup_end"), (1.2, "impact")], shake=(0.5, 1.04, 2.2))
    # Saplings: gathers its wings, spins half round to load them, and one great beat sows the road
    fold = add(body(0.35, -0.2, lean=6, chest=8, head=10, twist=-26), wide(0.25, 0.2), arms(10, -20), wings(-30, -26, -10), tail(6, 24))
    high = add(body(0.1, -0.3, lean=-6, chest=-10, head=-6, twist=-12), wide(0.25, 0.2), arms(24, 16), wings(-38, 10, -14), tail(-4, 14))
    sow = add(body(0.4, 0.5, lean=12, chest=12, head=-18, twist=14), wide(0.35, 0.35), arms(6, 40), wings(66, -20, 24), tail(20, -20), jaw(30))
    c["Saplings"] = Clip(1.8, [(0, rest, "s"), (0.36, fold, "s"), (0.7, high, "s"), (0.86, add(high, body(-0.03, -0.05), wings(-6)), "s"), (1.0, sow, "hit"), (1.14, add(sow, wings(12), body(0.05)), "out"), (1.42, add(sow, wings(-10)), "s"), (1.8, rest, "s")],
                             [(0.86, "windup_end"), (1.0, "impact")])
    # Bark Armor: draws in its head, arms and wings like a seed in its shell; the bark shuts, and it stands up inside it
    shut = add(body(0.7, -0.1, lean=14, chest=20, head=26), wide(0.1, 0.1), arms(20, -34), wings(-26, -44, -20), tail(34, 30))
    tight = add(shut, body(0.12, 0, chest=6, head=6), wings(-4, -8))
    proud = add(body(0.08, -0.25, lean=-6, chest=-14, head=-14), wide(0.4, 0.25), arms(18, 44), wings(30, 0, 10), tail(-4), jaw(26))
    c["BarkArmor"] = Clip(1.8, [(0, rest, "s"), (0.38, shut, "s"), (0.84, tight, "s"), (1.0, add(tight, body(0.06)), "hit"), (1.24, proud, "back"), (1.5, add(proud, body(0, 0, chest=-2)), "s"), (1.8, rest, "s")],
                              [(0.84, "windup_end"), (1.0, "impact")], shake=(0.4, 1.02, 2.0))
    # Bloom: lies down round the bud, breathes with it, rises a little with every breath, and opens with it (3 s channel)
    lie = add(body(1.15, 0.1, lean=10, chest=10, head=20), wide(0.45, 0.2), arms(-10, 30), wings(48, -10, 16), tail(18, 34))
    breath = add(body(0.85, -0.1, lean=0, chest=-6, head=-6), wide(0.45, 0.2), arms(8, 36), wings(24, -4, 8), tail(8, 20), jaw(10))
    lie2 = add(body(0.95, 0.1, lean=8, chest=10, head=14), wide(0.45, 0.2), arms(-2, 26), wings(40, -8, 12), tail(12, -20))
    breath2 = add(body(0.45, -0.2, lean=-4, chest=-12, head=-16), wide(0.45, 0.2), arms(24, 40), wings(6, 2, 0), tail(0, -14), jaw(18))
    gather = add(body(0.7, 0, lean=10, chest=18, head=20), wide(0.4, 0.2), arms(4, -24), wings(-32, -20, -12), tail(16))
    open_ = add({"root": (0, 0, 1.1)}, body(-0.05, -0.3, lean=-10, chest=-22, head=-30), both(foot=(0.1, 0.3, -0.1), Foot=(30, 0, 0)), arms(56, 50), wings(48, 0, 20), tail(-12), jaw(44))
    c["Bloom"] = Clip(3.8, [(0, rest, "s"), (0.45, lie, "s"), (1.0, breath, "s"), (1.5, lie2, "s"), (2.05, breath2, "s"), (2.6, gather, "s"), (2.84, add(gather, body(0.06, chest=3)), "s"), (3.0, open_, "hit"), (3.18, add(open_, {"root": (0, 0, 0.2)}, wings(8)), "out"), (3.4, add(sow, wings(-20)), "hit"), (3.8, rest, "s")],
                          [(2.84, "windup_end"), (3.0, "impact")])
    # Entrance: dives in, wings out, lands on all fours hard enough to break the floor, and bellows
    dive = add({"root": (0, 0, 14)}, body(0, 0, lean=30, chest=10, head=-30), both(foot=(0, 0.8, 0.2), Foot=(50, 0, 0)), arms(-20, 20), wings(24, 30), tail(-16))
    flare = add({"root": (0, 0, 3.4)}, body(0, -0.2, lean=-14, chest=-10, head=-6), both(foot=(0.1, -0.5, -0.1), Foot=(-10, 0, 0)), arms(30, 30), wings(-30, 6, -10), tail(20))
    land = add(body(0.95, 0.4, lean=20, chest=18, head=-22), wide(0.5, 0.35), arms(-26, 14), wings(62, 6, 20), tail(34))
    bellow = add(body(0.15, 0.1, lean=-6, chest=-18, head=-24), wide(0.4, 0.3), arms(36, 40), wings(10, 0, 0), tail(-8), jaw(46))
    c["Entrance"] = Clip(1.7, [(0, dive, "s"), (0.18, flare, "lin"), (0.34, land, "hit"), (0.46, add(land, body(0.08)), "out"), (0.8, land, "s"), (1.1, bellow, "back"), (1.42, add(bellow, wings(16), body(0, 0, chest=-3)), "s"), (1.7, rest, "s")], [(0.34, "land"), (1.1, "roar")], shake=(1.08, 1.44, 2.4))
    c["Phase2"] = Clip(1.3, [(0, rest, "s"), (0.3, shut, "s"), (0.48, add(bellow, wings(34)), "back"), (0.95, add(bellow, wings(24), body(0, 0, chest=-3)), "s"), (1.3, rest, "s")], [(0.48, "roar")], shake=(0.46, 1.0, 2.4))
    c["Phase3"] = Clip(1.6, [(0, rest, "s"), (0.22, rear, "s"), (0.36, dig, "hit"), (0.48, add(dig, body(0.06)), "out"), (0.72, add(shut, body(-0.1)), "s"), (0.94, add(open_, {"root": (0, 0, 0.5)}), "back"), (1.26, add(open_, wings(-26)), "s"), (1.42, add(land, body(-0.2)), "hit"), (1.6, rest, "s")],
                           [(0.36, "stomp"), (0.94, "roar")], shake=(0.92, 1.28, 2.4))
    hit = add(body(0.25, -0.55, lean=-12, chest=-10, head=-14, twist=22), step("L", 0.2, 0.6), step("R", 0.2, -0.1), arms(40, 30), wings(40, 14, 10), tail(20, -26), jaw(30))
    sag = add(body(0.75, 0.2, lean=12, chest=14, head=26, tilt=8), wide(0.35, 0.3), arms(-22, 6), wings(44, 10, 20), tail(14), jaw(8))
    c["Stagger"] = Clip(1.1, [(0, rest, "s"), (0.14, hit, "out"), (0.34, add(hit, body(0.05, -0.08)), "s"), (0.64, sag, "s"), (1.1, rest, "s")])
    # Death: one last beat of the wings that does not carry, then it rolls down on its side of the road
    beat = add({"root": (0, 0, 0.9)}, body(0, -0.2, lean=-10, chest=-14, head=-24), both(foot=(0, 0.3, -0.1), Foot=(26, 0, 0)), arms(40, 30), wings(50, 0, 20), tail(-6), jaw(36))
    knees = add(body(1.1, 0.3, lean=14, chest=12, head=10, tilt=-10), wide(0.5, 0.4), arms(-26, 10), wings(30, 10, 10), tail(26))
    down = add(body(1.75, 0.5, lean=18, chest=10, head=22, tilt=-26), step("L", 0.7, -0.2, 0.1, 0, 30), step("R", 0.8, 0.5, 0.1, 0, 40), arms(-14, 34), wings(78, 16, 26), tail(4, 26), jaw(14))
    c["Death"] = Clip(1.7, [(0, rest, "s"), (0.18, hit, "out"), (0.42, add(hit, wings(-60)), "s"), (0.62, beat, "s"), (0.9, knees, "hit"), (1.05, add(knees, body(-0.08, chest=-4, head=-10)), "s"), (1.36, down, "hit"), (1.46, add(down, body(-0.07)), "out"), (1.7, down, "s")], [(0.9, "collapse"), (1.36, "fall")])
    return c
