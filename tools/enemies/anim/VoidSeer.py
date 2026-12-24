"""Void Seer: Void Palm, Echo Step, Fate Spiral, Singularity. Impacts sit on BossAbilityLib's CastAt. Walk and life-cycle clips: tools/enemies/w3/void_seer_anim.py.
Rest wrists (1.9, -0.08, 5.1), shoulders at 7.6, the eye on his brow at 9.2."""
BLEND = "W3B3_VoidSeer/W3B3_VoidSeer.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "Armature.002", "VoidSeer", "Hips", "Chest", "Head", "Hand"
FOLLOW = ("Hand_L", "Hand_R")
_w3 = {**globals()}  # cape, sash and boot helpers live beside his walk
exec(open(os.path.join(HERE, "..", "w3", "void_seer_anim.py"), encoding="utf-8").read(), _w3)
LIMBS, LOOSE, heel, fly, dress, FIST = (_w3[k] for k in ("LIMBS", "LOOSE", "heel", "fly", "dress", "FIST"))


class Dressed(Clip):
    def pose(self, t):
        return dress(super().pose(t))


def flat(s, rx=0, ry=0, rz=0):
    """Open hand: turned over its forearm."""
    return {f"Hand_{s}": (rx, side(s) * ry, side(s) * rz)}


def CLIPS():
    rest = {}
    c = {}
    # Void Palm: both hands draw one slow circle, everything is pulled back to the hip, then a long step and the palm
    ready = add(body(0.9, 0, chest=3, head=-3), wide(0.7), hands(1.7, -2.0, 6.6), flat("L", -50), flat("R", -50))
    top = add(body(0.6, 0, chest=-4, head=-8), wide(0.7), hand("L", 0.6, -1.7, 9.6), hand("R", 0.7, -1.7, 4.9), flat("L", -40), flat("R", 40))
    around = add(body(0.9, -0.2, chest=2, twist=-18), wide(0.7), hand("L", 0.2, -2.2, 6.2), hand("R", 3.4, -1.2, 7.4), flat("R", -40, 0, -30))
    chamber = add(body(1.5, -1.0, lean=4, chest=4, head=-6, twist=-46), step("L", 0.4, -0.7), step("R", 0.7, 1.3, heel(12), 12, 20), hand("L", 0.4, -3.2, 7.6), hand("R", 1.7, 1.3, 5.9), flat("L", -60), fly(8))
    palm = add(body(1.4, 1.5, lean=8, chest=6, head=-10, twist=38), step("L", 0.5, -2.2), step("R", 0.6, 1.6, heel(30), 30, 16), hand("R", -0.4, -4.2, 7.7), hand("L", 2.4, 1.6, 6.0), flat("R", -80), fly(34, 24))
    c["VoidPalm"] = Dressed(1.8, [(0, rest, "s"), (0.2, ready, "s"), (0.36, top, "s"), (0.52, around, "s"), (0.82, chamber, "s"), (0.88, add(chamber, body(0.08, -0.1)), "s"), (1.0, palm, "hit"), (1.12, add(palm, body(0.1, 0.12)), "out"), (1.42, palm, "s"), (1.8, rest, "s")],
                            [(0.88, "windup_end"), (1.0, "impact:SlamHeavy:0.7")])
    # Echo Step: a seal before the face, he tips forward until he must fall, and is gone; the skid ends with his back half turned
    seal = add(body(0.3, 0, chest=2, head=10), wide(0.2), hands(0.25, -1.5, 8.0, (1, 0, -0.5)), flat("L", -60), flat("R", -60))
    tip = add(body(1.3, 1.5, lean=24, chest=14, head=-24), step("L", 0.3, -0.6), step("R", 0.4, 1.3, heel(34), 34), hands(0.3, -2.8, 7.0, (1, 0, -0.5)), fly(10))
    gone = add({"root": (0, 0, 0.4)}, body(1.0, 2.0, lean=38, chest=12, head=-34), step("L", 0.2, -1.6, 0.6, -10), step("R", 0.2, 2.6, 1.2, 60), hands(1.5, 2.7, 6.9, (1, -0.4, 0.5)), FIST, fly(64, 10))
    stride2 = add({"root": (0, 0, 0.4)}, body(0.9, 1.9, lean=36, chest=12, head=-32), step("R", 0.2, -1.6, 0.6, -10), step("L", 0.2, 2.6, 1.2, 60), hands(1.5, 2.7, 6.9, (1, -0.4, 0.5)), FIST, fly(70, 14))
    stop = add(body(2.0, -0.9, lean=2, chest=8, head=-10, twist=44), step("L", 1.2, 0.9, 0, 0, 30), step("R", 0.9, -1.7, 0, 0, -16), hand("R", 1.5, -3.2, 3.9), hand("L", 3.4, 1.4, 8.4), flat("L", 0, 0, 40), fly(-20, 40))
    c["EchoStep"] = Dressed(1.8, [(0, rest, "s"), (0.28, seal, "s"), (0.56, add(seal, body(0.12)), "s"), (0.9, tip, "s"), (1.0, gone, "hit"), (1.13, stride2, "lin"), (1.26, gone, "lin"), (1.42, stop, "out"), (1.56, stop, "s"), (1.8, rest, "s")],
                            [(0.9, "windup_end"), (1.0, "impact:SlamLight")])
    # Fate Spiral: two fingers to the eye on his brow, he draws its light out to arm's length and holds it up, then brings it down on them
    brow = add(body(0.2, 0, chest=6, head=16, twist=10), hand("R", 0.55, -1.6, 9.0, (1, 0, -0.6)), hand("L", 1.4, 0.9, 5.7), flat("R", -120, 0, 0))
    drawn = add(body(0.4, -0.5, lean=-4, chest=-12, head=-16, twist=-14), step("L", 0.3, -0.6), step("R", 0.4, 0.8), hand("R", 1.6, -2.3, 10.9, (1, 0.3, 0)), hand("L", 1.4, -1.8, 6.6), flat("R", -50), flat("L", -70), fly(6, 20))
    over = add(drawn, body(-0.12, -0.2, chest=-6, head=-4), {"foot_R": (0, 0, heel(14)), "Foot_R": (14, 0, 0), "foot_L": (0, 0, heel(14)), "Foot_L": (14, 0, 0)})
    judge = add(body(1.2, 0.9, lean=10, chest=14, head=-8, twist=20), step("L", 0.6, -1.4), step("R", 0.6, 1.1, heel(24), 24), hand("R", 0.4, -4.0, 5.6), hand("L", 2.9, 1.2, 5.6), flat("R", 30), fly(26, 20))
    c["FateSpiral"] = Dressed(2.0, [(0, rest, "s"), (0.3, brow, "s"), (0.52, add(brow, body(0.05, head=3)), "s"), (0.86, drawn, "s"), (1.05, over, "s"), (1.2, judge, "hit"), (1.32, add(judge, body(0.1, 0.05)), "out"), (1.6, judge, "s"), (2.0, rest, "s")],
                              [(1.05, "windup_end"), (1.2, "impact:SlamLight")])
    # Singularity: he catches the air between spread arms and crushes it, fighting every inch, lifts what is left overhead and throws it down (3.0 s channel)
    wide_ = add(body(0.9, 0, chest=-10, head=-10), wide(0.9), hands(4.0, -1.2, 7.4), flat("L", 0, 0, 50), flat("R", 0, 0, 50), fly(10, 20))
    half = add(body(1.4, 0.2, lean=6, chest=8, head=2), wide(1.0), hands(2.3, -2.5, 7.0), flat("L", -30, 0, 40), flat("R", -30, 0, 40), fly(16, 10))
    crush = add(body(1.9, 0.3, lean=10, chest=14, head=10), wide(1.1), hands(1.05, -2.7, 6.6), flat("L", -30, 0, 40), flat("R", -30, 0, 40), fly(24, 10))
    rise = add({"root": (0, 0, 1.5)}, body(0.1, -0.2, lean=-6, chest=-18, head=-22), both(foot=(0, 0.4, -0.2), Foot=(40, 0, 0)), hands(1.2, -0.7, 11.0, (1, 0.2, 0)), flat("L", -60), flat("R", -60), fly(40, 34))
    hurl = add(body(2.2, 1.2, lean=20, chest=20, head=-16), step("L", 0.9, -1.4), step("R", 0.8, 1.2, heel(20), 20), hands(1.0, -3.8, 3.6), flat("L", 30), flat("R", 30), fly(50, 30))
    c["Singularity"] = Dressed(3.8, [(0, rest, "s"), (0.4, wide_, "s"), (0.62, add(wide_, body(-0.05, chest=-3)), "s"), (1.2, half, "s"), (1.38, add(half, body(-0.15, chest=-4)), "s"), (1.95, crush, "s"), (2.2, add(crush, body(0.12, chest=4)), "s"),
                                     (2.62, rise, "s"), (2.84, add(rise, {"root": (0, 0, 0.35)}, body(0, 0, chest=-5)), "s"), (3.0, hurl, "hit"), (3.4, add(hurl, body(0.08)), "s"), (3.8, rest, "s")],
                               [(2.84, "windup_end"), (3.0, "impact:SlamHeavy")], shake=(0.7, 2.3, 1.4))
    return c
