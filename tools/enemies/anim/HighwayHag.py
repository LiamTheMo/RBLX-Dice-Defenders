"""Highway Hag: Highway Dash, Hair Snare, Ember Toll, Tunnel Howl. Impacts sit on BossAbilityLib's CastAt. Walk and life-cycle clips: tools/enemies/w3/highway_hag_anim.py.
She goes on all fours: rest wrists at (3.2, -3.05, 1.15), palms flat (Hand_* = absolute turn)."""
BLEND = "W3B1_HighwayHag/W3B1_HighwayHag.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "Armature", "HighwayHag", "Hips", "Chest", "Head", "Hand"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "UpperArm", "Forearm"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Mane": ("Head", 0.1, 0.9), "Lock_L": ("Head", 0.12, 1.0), "Lock_R": ("Head", 0.12, 1.0), "SkirtB": ("Hips", 0.1, 1.2), "SkirtF": ("Hips", 0.12, 1.0), "Skirt_L": ("Hips", 0.12, 1.0), "Skirt_R": ("Hips", 0.12, 1.0)}
FOLLOW = ()


def palm(s, x, y, z, pitch=0, yaw=0, fingers=0):
    """A palm at an absolute spot; pitch + drops the fingertips, - raises the palm to the front."""
    return {**hand(s, x, y, z, (1, 0.6, 0.2)), f"Hand_{s}": (pitch, 0, side(s) * yaw), f"Fingers_{s}": (fingers, 0, 0)}


def hair(mane=0, locks=0, spread=0):
    return {"Mane": (mane, 0, 0), "Lock_L": (locks, -spread, 0), "Lock_R": (locks, spread, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Highway Dash: head low, she paws the road twice like a bull, bursts off all fours and slides round to a stop
    low = add(body(1.0, -0.6, lean=8, chest=4, head=-16), palm("L", 3.7, -3.6, 1.15), both(foot=(0.3, -0.6, 0)), hair(10))
    paw1 = add(low, body(0, 0, x=0.35, twist=-6), palm("R", 2.8, -4.3, 2.7, 40, 0, 20))
    paw2 = add(low, body(0.1, -0.3, x=0.35, twist=6), palm("R", 3.0, -0.6, 1.3, 8, 0, 34))
    coil = add(body(1.4, -1.5, lean=16, chest=6, head=-30), palm("L", 3.6, -3.4, 1.15), palm("R", 3.5, -3.2, 1.15), both(foot=(0.35, -0.9, 0)), hair(4))
    fly = add({"root": (0, 0, 0.7)}, body(-0.2, 1.8, lean=-10, chest=-4, head=2), palm("L", 2.3, -6.4, 3.4, -10), palm("R", 2.7, -5.8, 4.1, -14), both(foot=(-0.1, 1.5, 0.9), Foot=(60, 0, 0)), hair(34, 30, 8), {"SkirtB": (30, 0, 0)})
    tuck = add(body(0.2, 0.6, lean=16, chest=14, head=-30), palm("L", 2.8, -1.0, 1.5, 40), palm("R", 2.9, -1.5, 1.2, 30), both(foot=(0.4, -2.3, 0.4), Foot=(-12, 0, 0)), hair(16))
    slide = add(body(1.3, -0.8, x=-0.4, lean=2, chest=2, head=-6, twist=36, tilt=12), palm("L", 4.2, -3.0, 1.15, 0, 20), palm("R", 2.0, -3.6, 1.15, 0, 20), step("L", 1.2, 0.2), step("R", -0.4, -1.0), hair(-8, 20))
    c["HighwayDash"] = Clip(1.8, [(0, rest, "s"), (0.2, paw1, "s"), (0.34, paw2, "hit"), (0.5, paw1, "s"), (0.64, paw2, "hit"), (0.86, coil, "s"), (1.0, fly, "hit"), (1.16, tuck, "s"), (1.3, fly, "s"), (1.46, slide, "out"), (1.58, slide, "s"), (1.8, rest, "s")],
                            [(0.88, "windup_end"), (1.0, "impact:SlamHeavy:0.7")])
    # Hair Snare: rears onto her haunches, swings the whole mane round once and casts it
    haunch = add(body(0.7, -1.2, lean=-34, chest=-16, head=14), palm("L", 3.4, -2.6, 5.4, 60, 0, 20), palm("R", 3.4, -2.6, 5.4, 60, 0, 20), both(foot=(0.5, -1.4, 0)))
    ring = [add(haunch, {HEAD: (22 * math.cos(a), 26 * math.sin(a), -20 * math.sin(a)), CHEST: (8 * math.cos(a), 12 * math.sin(a), 0), "Mane": (26 * math.cos(a), 0, 30 * math.sin(a)), "Lock_L": (30 * math.cos(a), 34 * math.sin(a), 0), "Lock_R": (30 * math.cos(a), 34 * math.sin(a), 0)})
            for a in (math.pi * 1.5, math.pi, math.pi * 0.5, 0.0, -math.pi * 0.5, -math.pi)]
    cast = add(body(1.0, 1.2, lean=8, chest=16, head=30), palm("L", 4.0, -4.0, 1.15), palm("R", 4.0, -4.0, 1.15), both(foot=(0.5, -0.9, 0)), hair(-34, -62), {"Jaw": (20, 0, 0)})
    c["HairSnare"] = Clip(2.0, [(0, rest, "s"), (0.34, haunch, "s"), (0.46, ring[0], "s"), (0.57, ring[1], "lin"), (0.68, ring[2], "lin"), (0.79, ring[3], "lin"), (0.9, ring[4], "lin"), (1.03, ring[5], "out"), (1.2, cast, "hit"),
                                (1.32, add(cast, body(0.2, head=5)), "out"), (1.6, cast, "s"), (2.0, rest, "s")], [(1.05, "windup_end"), (1.2, "impact:SlamLight")])
    # Ember Toll: holds out an open hand for the fare, waits, closes the fist on it and hammers it down
    beg = add(body(0.9, -0.5, lean=-16, chest=-6, head=8, twist=22, tilt=10), palm("L", 3.6, -2.8, 1.15), palm("R", 1.6, -6.2, 5.4, -60, 0, -20), both(foot=(0.4, -0.7, 0)))
    insist = add(beg, body(0, 0.4, head=-10), hand("R", 0, -0.5, 0.4))
    insist.update(palm("R", 1.4, -6.8, 5.9, -66, 0, -26))
    clench = add(body(0.4, -1.0, lean=-26, chest=-12, head=16, twist=-26), palm("L", 3.8, -2.8, 1.15), palm("R", 2.6, -1.6, 10.2, -80, 0, 84), both(foot=(0.4, -0.9, 0)), {"Jaw": (10, 0, 0)})
    pound = add(body(1.2, 0.7, lean=8, chest=8, head=-14, twist=20), palm("L", 3.9, -3.2, 1.15), palm("R", 2.4, -5.2, 1.3, 6, 0, 70), both(foot=(0.4, -0.9, 0)), {"Jaw": (22, 0, 0)}, hair(20, 14))
    c["EmberToll"] = Clip(2.0, [(0, rest, "s"), (0.34, beg, "s"), (0.56, insist, "s"), (0.66, insist, "s"), (0.96, clench, "s"), (1.05, add(clench, body(-0.1, -0.1)), "s"), (1.2, pound, "hit"), (1.3, add(pound, body(0.25)), "out"), (1.6, pound, "s"), (2.0, rest, "s")],
                                [(1.05, "windup_end"), (1.2, "impact:SlamHeavy")])
    # Tunnel Howl: digs at the road hand over hand, faster and faster, then throws her head back and howls down the hole (3.0 s channel)
    def dig(s, deep):
        o = "R" if s == "L" else "L"
        return add(body(1.0 + deep, 0.5, lean=10, chest=10, head=-4, twist=-14 * side(s), tilt=6 * side(s)), palm(s, 1.9, -5.0, 4.2, 30, 0, 30), palm(o, 2.1, -3.0, 0.9, 26, 0, 50), both(foot=(0.6, -0.2, 0)), hair(12, 10))
    keys = [(0, rest, "s"), (0.32, dig("L", 0), "s")]
    for i, t in enumerate((0.6, 0.86, 1.1, 1.32, 1.52, 1.7, 1.87, 2.03)):
        keys.append((t, dig("RL"[i % 2], 0.05 * i), "hit"))
    breathe = add(body(0.3, -1.4, lean=-24, chest=-18, head=-24), palm("L", 4.0, -2.4, 1.15), palm("R", 4.0, -2.4, 1.15), both(foot=(0.6, -0.6, 0)), hair(20, 16, 6), {"Jaw": (14, 0, 0)})
    howl = add(body(0.9, 1.5, lean=2, chest=6, head=4), palm("L", 4.2, -3.6, 1.15), palm("R", 4.2, -3.6, 1.15), both(foot=(0.6, -0.2, 0)), hair(40, 36, 12), {"Jaw": (40, 0, 0)})
    keys += [(2.42, breathe, "s"), (2.78, add(breathe, body(-0.1, -0.3, chest=-5, head=-6)), "s"), (3.0, howl, "hit"), (3.5, add(howl, body(0.1, 0.1)), "s"), (3.8, rest, "s")]
    c["TunnelHowl"] = Clip(3.8, keys, [(2.78, "windup_end"), (3.0, "impact:Roar")], shake=(2.95, 3.55, 2.0))
    return c
