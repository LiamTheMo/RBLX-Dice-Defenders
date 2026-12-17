#!/usr/bin/env python3
"""Author the 'die' (body) tween tracks of the W1 overhaul dice (docs/DICE_BODY_ANIM.md).

Rewrites only tracks.die of <Id>_<Name>/vfx/anim/{idle,fire,cast}.json (the 'orn' track and markers stay), keeping each
clip's duration. C01 writes C01B_Manacite (key prefix C01B) because the C01 ClipData holds other clips that must not change.
Rarity sets the personality. Units: studs on the 4-stud die (FxAnimPlayer / DiceBodyAnim scale by size / 4), Euler degrees.
The bottom of the die stays on the pad: any squash / stretch re-centres y by (sy - 1) * 2.
    python tools/author_dice_body_clips.py            # write
    python tools/author_dice_body_clips.py --check    # exit 1 when a file would change
"""
import glob, json, math, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "Assets", "Models", "Dice", "_overhaul_v3", "W1")
HALF = 2.0
# bob (studs, lift only), sway/tilt deg, breath (scale), yaw deg, squash (fire), hop (fire, studs), rise (cast, studs), pulse (cast scale), twist (cast yaw deg)
P = {
    "C": dict(bob=0.05, sway=0.0, tilt=0.0, breath=0.0, yaw=0.0, squash=0.05, hop=0.05, rise=0.14, pulse=0.04, twist=0.0),
    "R": dict(bob=0.07, sway=1.2, tilt=0.0, breath=0.0, yaw=0.0, squash=0.06, hop=0.06, rise=0.18, pulse=0.05, twist=0.0),
    "E": dict(bob=0.07, sway=0.0, tilt=0.0, breath=0.025, yaw=0.0, squash=0.07, hop=0.07, rise=0.22, pulse=0.07, twist=0.0),
    "L": dict(bob=0.13, sway=0.0, tilt=2.0, breath=0.0, yaw=0.0, squash=0.08, hop=0.09, rise=0.30, pulse=0.08, twist=5.0),
    "M": dict(bob=0.15, sway=0.0, tilt=2.4, breath=0.03, yaw=2.5, squash=0.09, hop=0.10, rise=0.36, pulse=0.10, twist=7.0),
    "S": dict(bob=0.16, sway=0.0, tilt=2.6, breath=0.035, yaw=3.0, squash=0.10, hop=0.11, rise=0.40, pulse=0.11, twist=8.0),
}
EASE = "sineInOut"


def key(t, v, ease=None):
    k = {"t": round(t, 5), "v": [round(x, 5) for x in v] if isinstance(v, list) else v}
    if ease:
        k["ease"] = ease
    return k


def planted(sx, sy, sz, y=0.0):
    """pos for a scale about the die centre that keeps the bottom on the pad"""
    return [0, round(y + (sy - 1) * HALF, 5), 0]


def idle(p, d):
    pos, rot, scale = [], [], []
    n = 4
    for i in range(n + 1):
        t = d * i / n
        ph = i / n
        lift = p["bob"] * (0.5 - 0.5 * math.cos(2 * math.pi * ph))
        s = 1 + p["breath"] * (0.5 - 0.5 * math.cos(2 * math.pi * ph))
        sin = math.sin(2 * math.pi * ph)
        pos.append(key(t, planted(s, s, s, lift), EASE if i < n else None))
        rot.append(key(t, [p["tilt"] * sin, p["yaw"] * sin, p["sway"] * sin + p["tilt"] * 0.6 * math.cos(2 * math.pi * ph)], EASE if i < n else None))
        scale.append(key(t, [s, s, s], EASE if i < n else None))
    tr = {"pos": pos}
    if p["tilt"] or p["sway"] or p["yaw"]:
        # end key equals the first key (looping clip)
        rot[-1] = dict(rot[0], t=rot[-1]["t"])
        rot[-1].pop("ease", None)
        tr["rot"] = rot
    if p["breath"]:
        tr["scale"] = scale
    return tr


def fire(p, d):
    q, h = p["squash"], p["hop"]
    sq = [1 + q * 0.6, 1 - q, 1 + q * 0.6]
    st = [1 - q * 0.25, 1 + q * 0.4, 1 - q * 0.25]
    return {
        "pos": [
            key(0, planted(1, 1, 1), "quadOut"),
            key(d * 0.25, planted(*sq), "sineInOut"),
            key(d * 0.55, planted(*st, y=h), "sineInOut"),
            key(d, planted(1, 1, 1)),
        ],
        "rot": [key(0, [0, 0, 0], "quadOut"), key(d * 0.25, [-q * 30, 0, 0], "sineInOut"), key(d * 0.55, [q * 15, 0, 0], "sineInOut"), key(d, [0, 0, 0])],
        "scale": [key(0, [1, 1, 1], "quadOut"), key(d * 0.25, sq, "sineInOut"), key(d * 0.55, st, "sineInOut"), key(d, [1, 1, 1])],
    }


def cast(p, d):
    u, r, tw = p["pulse"], p["rise"], p["twist"]
    big = [1 + u, 1 + u, 1 + u]
    return {
        "pos": [key(0, planted(1, 1, 1), "quadOut"), key(d * 0.4, planted(*big, y=r), "sineInOut"), key(d * 0.65, planted(*big, y=r * 0.9), "sineInOut"), key(d, planted(1, 1, 1))],
        "rot": [key(0, [0, 0, 0], "sineInOut"), key(d * 0.5, [0, tw, 0], "sineInOut"), key(d, [0, 0, 0])],
        "scale": [key(0, [1, 1, 1], "quadOut"), key(d * 0.4, big, "sineInOut"), key(d * 0.65, big, "sineInOut"), key(d, [1, 1, 1])],
    }


def main():
    check = "--check" in sys.argv
    bad = 0
    for folder in sorted(glob.glob(os.path.join(SRC, "*_*"))):
        name = os.path.basename(folder)
        die = name.split("_")[0]
        if die.endswith("B"):
            continue
        src_dir = os.path.join(folder, "vfx", "anim")
        # C01: its own die / crack clips stay; the body clips go to C01B (own key prefix)
        out_id, out_dir = (die, src_dir) if die != "C01" else ("C01B", os.path.join(SRC, "C01B_" + name.split("_", 1)[1], "vfx", "anim"))
        os.makedirs(out_dir, exist_ok=True)
        for beat, fn in (("idle", idle), ("fire", fire), ("cast", cast)):
            src = os.path.join(src_dir, beat + ".json")
            if os.path.exists(src):
                d = json.load(open(src))
            else:
                d = {"schema": 2, "beat": beat, "fps": 30, "duration_s": 3.0 if beat == "idle" else 0.3, "loop": beat == "idle"}
            if out_id == "C01B":
                d["tracks"] = {}
            d["die"] = out_id
            d.setdefault("tracks", {})["die"] = fn(P[die[0]], d["duration_s"])
            path = os.path.join(out_dir, beat + ".json")
            text = json.dumps(d, indent=1) + "\n"
            old = open(path, newline="").read() if os.path.exists(path) else None
            if old != text:
                bad += 1
                if not check:
                    open(path, "w", newline="").write(text)
                print(("DIFF " if check else "wrote ") + os.path.relpath(path, ROOT))
    return 1 if (check and bad) else 0


if __name__ == "__main__":
    sys.exit(main())
