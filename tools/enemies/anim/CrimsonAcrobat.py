"""Crimson Acrobat: Crimson Pirouette, Trapeze Vault, Hat Trick, Grand Finale. Impacts sit on BossAbilityLib's CastAt. Walk and life-cycle clips: tools/enemies/w3/crimson_acrobat_anim.py.
Rest wrists (1.92, 0, 4.92), shoulders at 7.65, hat brim at 9.5."""
BLEND = "W3B2_CrimsonAcrobat/W3B2_CrimsonAcrobat.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "Armature.001", "CrimsonAcrobat", "Hips", "Chest", "Head", "Hand"
FOLLOW = ("Hand_L", "Hand_R")
_w3 = {**globals()}  # the skirt, toe and spin helpers live beside her walk
exec(open(os.path.join(HERE, "..", "w3", "crimson_acrobat_anim.py"), encoding="utf-8").read(), _w3)
LIMBS, LOOSE, toe, dress, tiptoe, turns = (_w3[k] for k in ("LIMBS", "LOOSE", "toe", "dress", "tiptoe", "spin"))


def flare(d, hair=0.0):
    return _w3["flare"](0.5 * d, hair)  # the skirt stays a bell


class Dressed(Clip):
    def pose(self, t):
        p = super().pose(t)
        q = dress(p)
        for s in "LR":  # bent knees push the front out, the sides only half as much
            a, b = p.get(f"Skirt_{s}", (0, 0, 0)), q[f"Skirt_{s}"]
            q[f"Skirt_{s}"] = tuple(x + 0.4 * (y - x) for x, y in zip(a, b))
        return q


def leg(s, x, y, z, pitch=60, turn=0):
    """A free leg: offset of the ankle (x outward), toes pointed."""
    return {f"foot_{s}": (side(s) * x, y, z), f"Foot_{s}": (pitch, 0, side(s) * turn)}


def stand(s, a=50):
    """Balanced on the toes of one foot."""
    return {f"foot_{s}": (-side(s) * 0.3, 0, toe(a)), f"Foot_{s}": (a, 0, 0), "hips": (0, 0, toe(a) - 0.06)}


def CLIPS():
    rest = {}
    c = {}
    # Crimson Pirouette: a long lunge to wind up, three whipped turns on one foot, the free leg folding and opening, then she sinks and cuts low
    lunge = add(body(1.1, 0.2, lean=6, chest=4, head=-6, twist=-34), step("L", 0.2, -1.6, 0, 0, 0), step("R", 0.3, 1.5, 0.4, 40), hand("L", 1.2, -3.0, 7.2), hand("R", 3.4, 0.6, 7.6), flare(8))
    fold = add(stand("R"), leg("L", -0.2, -0.5, 2.5, 74, 20), body(0, 0, chest=-6, head=4), hands(1.0, -1.7, 7.4, (1.0, 0.2, -0.6)), flare(34, 40))
    whip = add(stand("R"), leg("L", 1.2, -0.5, 1.5, 70, 10), body(0, 0, chest=-6, head=4), hands(3.4, -0.4, 8.0), flare(50, 66))
    cut = add(body(1.7, 0.6, lean=12, chest=12, head=-22, twist=30), step("L", 0.9, 0.9, 0.25, 36), step("R", 0.4, -1.5, 0), hand("R", -0.6, -3.2, 5.2), hand("L", 3.0, 1.6, 9.0), {"Hand_R": (-50, 0, 0)}, flare(20, 26))
    c["CrimsonPirouette"] = Dressed(2.0, [(0, rest, "s"), (0.3, lunge, "s"), (0.42, add(lunge, body(0.1, twist=-6)), "s"), (0.6, add(fold, turns(0.45)), "in"), (0.72, add(whip, turns(1.0)), "lin"), (0.84, add(fold, turns(1.6)), "lin"),
                                          (0.95, add(whip, turns(2.2)), "lin"), (1.07, add(fold, turns(2.8)), "lin"), (1.2, add(cut, turns(3)), "out"), (1.32, add(cut, body(0.12, 0.1), turns(3)), "out"), (1.58, add(cut, turns(3)), "s"), (2.0, turns(3), "s")],
                                    [(1.08, "windup_end"), (1.2, "impact:SlamLight")])
    # Trapeze Vault: she jumps to the bar, swings back, swings through and lets go into a twisting layout
    dip = add(body(1.3, 0, lean=10, chest=4, head=-24), hands(2.0, 1.4, 5.4), both(foot=(0.1, 0, 0)), flare(6))
    bar = lambda z, y: {"root": (0, y, z), **hands(1.15, -0.4, 10.9, (1, 0.2, 0)), **both(foot=(-0.1, 0.1, -0.2), Foot=(66, 0, 0))}
    hang = add(bar(1.6, 0), body(0, 0, chest=-6, head=-14), flare(10, 10))
    backswing = add(bar(2.4, 1.6), body(0, 0, lean=24, chest=8, head=-30), both(foot=(0, 1.9, 0.9)), flare(4, 20))
    through = add(bar(3.2, -1.2), body(0, 0, lean=-26, chest=-12, head=-10), both(foot=(0, -1.7, 0.9)), flare(6, 40))
    lay = add({"root": (0, 0, 5.2)}, body(0, 0, lean=-6, chest=-14, head=-16), hands(3.5, 0.2, 7.8), both(foot=(-0.14, 0.2, -0.1), Foot=(70, 0, 0)), flare(-4, 50))
    ball = add({"root": (0, 0, 5.0)}, body(0, 0, lean=22, chest=20, head=20), hands(1.0, -2.0, 4.8), both(foot=(0, -1.2, 1.9), Foot=(50, 0, 0)), flare(-6, 60))
    stick = add(body(1.4, 0, lean=8, chest=2, head=-10), hands(3.3, -0.5, 8.6), step("L", 0.5, 0, 0, 0, 14), step("R", 0.5, 0, 0, 0, 14), flare(24, 40))
    flip = lambda d: {"flip": (d, 0, 0)}
    c["TrapezeVault"] = Dressed(1.8, [(0, rest, "s"), (0.2, dip, "s"), (0.38, hang, "out"), (0.66, backswing, "s"), (0.74, backswing, "s"), (1.0, through, "hit"), (1.14, add(ball, flip(-120)), "lin"), (1.26, add(lay, flip(-270)), "lin"),
                                      (1.36, add(lay, {"root": (0, 0, -2.0)}, flip(-360)), "out"), (1.46, add(stick, flip(-360)), "in"), (1.6, add(stick, body(-0.3), flip(-360)), "s"), (1.8, flip(-360), "s")],
                                [(0.9, "windup_end"), (1.0, "impact:SlamLight"), (1.46, "land:SlamHeavy:0.7")])
    # Hat Trick: shows both empty hands, stirs the air as if over a hat, reaches in to the elbow and whips the prize out overhead
    show = add(tiptoe(24), body(0.1, 0, chest=-4, head=8, tilt=8), hands(2.5, -1.7, 8.2), {"Hand_L": (0, 0, 60), "Hand_R": (0, 0, -60)}, flare(4))
    def stir(a):
        return add(body(0.7, 0.4, lean=12, chest=10, head=14, twist=10 * math.sin(a)), hand("L", 2.6, -1.0, 6.9), hand("R", 0.1 + 1.3 * math.cos(a), -2.7 + 0.8 * math.sin(a), 6.4), step("R", 0.2, 0.9, 0.3, 36), flare(8))
    dig = add(body(1.5, 0.9, lean=22, chest=18, head=8, twist=14), hand("L", 1.5, -2.6, 4.6), hand("R", 0.0, -3.0, 3.1), step("R", 0.2, 1.1, 0.4, 42), flare(10))
    tada = add(stand("L", 46), leg("R", 0.1, 1.5, 0.9, 76), body(0, 0.3, lean=4, chest=-16, head=-18, twist=-16), hand("R", 0.7, -1.0, 11.0, (1, 0, 0)), hand("L", 3.5, -0.2, 7.0), {"Hat": (-10, 0, 0)}, flare(22, 34))
    c["HatTrick"] = Dressed(2.0, [(0, rest, "s"), (0.28, show, "s"), (0.42, show, "s"), (0.54, stir(0), "s"), (0.62, stir(math.pi / 2), "lin"), (0.7, stir(math.pi), "lin"), (0.78, stir(math.pi * 1.5), "lin"), (0.86, stir(math.pi * 2), "lin"),
                                  (1.04, dig, "s"), (1.2, tada, "hit"), (1.32, add(tada, body(-0.06, chest=-3)), "out"), (1.62, tada, "s"), (2.0, rest, "s")], [(1.04, "windup_end"), (1.2, "impact:SlamLight")])
    # Grand Finale: three held poses in the spotlight, each reached with a snap, then she gathers everything and sinks into the great bow (3.0 s channel)
    hide = add(tiptoe(40), body(0, 0, chest=6, head=22), hands(0.5, -1.7, 8.7, (1, 0, -0.4)), flare(4))
    one = add(stand("R"), leg("L", 0.2, 2.0, 1.2, 80), body(0, 0.6, lean=20, chest=-20, head=-20, twist=8), hand("R", 1.4, -3.0, 9.4), hand("L", 3.4, 0.8, 8.4), flare(18, 26))
    two = add(stand("L"), leg("R", -0.3, -0.5, 2.1, 72, 20), body(0, -0.3, lean=-14, chest=-10, head=-4, twist=-18), hand("L", 1.0, -0.5, 11.0, (1, 0, 0)), hand("R", 3.5, 0.2, 7.4), flare(28, 34))
    three = add(tiptoe(54), body(0, 0, chest=-18, head=-24), hands(2.4, -0.3, 10.7, (1, 0.2, 0)), flare(40, 60))
    breath = {**three, "root": (0, 0, 1.1)}
    bow = add(body(2.0, 0.4, lean=20, chest=30, head=26), step("L", 0.1, -0.9, 0), step("R", 0.6, 1.9, 0.6, 50), hand("L", 3.4, 0.6, 5.4), hand("R", 0.2, -2.6, 4.2), {"Hand_R": (-20, 0, 0)}, flare(28, 34))
    c["GrandFinale"] = Dressed(3.8, [(0, rest, "s"), (0.32, hide, "s"), (0.5, hide, "s"), (0.68, add(one, turns(1)), "out"), (1.12, add(one, body(0, 0, chest=-3), turns(1)), "s"), (1.3, add(two, turns(2)), "out"), (1.76, add(two, body(0, 0, chest=-3), turns(2)), "s"),
                                     (2.0, add(three, turns(3)), "out"), (2.55, add(three, turns(4)), "s"), (2.82, add(breath, turns(5)), "s"), (3.0, add(bow, turns(5)), "hit"), (3.4, add(bow, body(0.1), turns(5)), "s"), (3.8, turns(5), "s")],
                               [(2.82, "windup_end"), (3.0, "impact:SlamHeavy")])
    return c
