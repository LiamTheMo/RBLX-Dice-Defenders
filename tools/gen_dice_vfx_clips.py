#!/usr/bin/env python3
"""Bake per-die clip authoring JSON into ClipData Luau (dense per-frame clips for FxAnimLogic).

  python tools/gen_dice_vfx_clips.py [--die C01 ...] [--all] [--src DIR] [--out DIR] [--check]

Reads  <src>/<Rarity>/<ID>_<Name>/vfx/anim/*.json   (default src Assets/Models/Dice)
Writes <out>/<ID>.luau = { ["<ID>_<stem>"] = clip }  (default out src/client/Controllers/Effects/Dice/ClipData)
--check writes nothing and exits 1 when a file differs (regression / CI use).
Format and rulings: docs/DICE_VFX_KIT.md section "Clip authoring". Two input schemas:
  schema 1  dense: tracks.<t>.{pos,rot,scale,alpha} already per frame (Blender export, C01).
  schema 2  tween: keyframes with easing, markers in seconds; baked here (no Blender needed).
Pos/Rot/Scale/Alpha are written as flat arrays (3/4/3/1 per frame), rounded to 5 decimals.
"""
import argparse, glob, json, math, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STRIDE = {"pos": 3, "rot": 4, "scale": 3, "alpha": 1}
FIELD = {"pos": "Pos", "rot": "Rot", "scale": "Scale", "alpha": "Alpha"}
DEFAULT = {"pos": [0, 0, 0], "rot": [0, 0, 0], "scale": [1, 1, 1], "alpha": [1]}  # euler deg for rot in tween keys
MAX_COL = 120  # inline an array when its line fits (tab = 4 cols), else one number per line


def _bounce(t):
    n, d = 7.5625, 2.75
    if t < 1 / d: return n * t * t
    if t < 2 / d: t -= 1.5 / d; return n * t * t + 0.75
    if t < 2.5 / d: t -= 2.25 / d; return n * t * t + 0.9375
    t -= 2.625 / d; return n * t * t + 0.984375


def _back(t, c=1.70158): return 1 + (c + 1) * (t - 1) ** 3 + c * (t - 1) ** 2


def _elastic(t):
    if t in (0, 1): return t
    return 2 ** (-10 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi) / 3) + 1


_OUT = {"linear": lambda t: t, "sine": lambda t: math.sin(t * math.pi / 2), "quad": lambda t: 1 - (1 - t) ** 2,
        "cubic": lambda t: 1 - (1 - t) ** 3, "quart": lambda t: 1 - (1 - t) ** 4, "back": _back,
        "elastic": _elastic, "bounce": _bounce, "hold": lambda t: 0.0}


def ease(name, t):
    """Easing names: linear, hold (step), <sine|quad|cubic|quart|back|elastic|bounce>(In|Out|InOut)."""
    if name in ("linear", "hold"): return _OUT[name](t)
    for base in _OUT:
        if name.startswith(base):
            mode = name[len(base):]
            f = _OUT[base]
            if mode == "Out": return f(t)
            if mode == "In": return 1 - f(1 - t)
            if mode == "InOut": return f(2 * t) / 2 if t < 0.5 else 1 - f(2 - 2 * t) / 2
    raise ValueError("unknown easing " + name)


def euler_quat(rx, ry, rz):
    """CFrame.Angles(rx, ry, rz) (= Rx*Ry*Rz), degrees in, quaternion x,y,z,w out."""
    def q(a, ax):
        h = math.radians(a) / 2
        v = [0, 0, 0, math.cos(h)]; v[ax] = math.sin(h); return v
    def mul(a, b):
        ax, ay, az, aw = a; bx, by, bz, bw = b
        return [aw*bx + ax*bw + ay*bz - az*by, aw*by - ax*bz + ay*bw + az*bx,
                aw*bz + ax*by - ay*bx + az*bw, aw*bw - ax*bx - ay*by - az*bz]
    r = mul(mul(q(rx, 0), q(ry, 1)), q(rz, 2))
    if r[3] < 0: r = [-c for c in r]
    return r


def sample_channel(keys, t, loop, dur):
    """keys: [{t, v, ease?}] sorted. The ease on a key shapes the segment to the next key."""
    if t <= keys[0]["t"]: return keys[0]["v"]
    if t >= keys[-1]["t"]: return keys[-1]["v"]
    for a, b in zip(keys, keys[1:]):
        if a["t"] <= t <= b["t"]:
            span = b["t"] - a["t"]
            k = ease(a.get("ease", "linear"), (t - a["t"]) / span) if span > 0 else 1
            return [x + (y - x) * k for x, y in zip(a["v"], b["v"])]
    return keys[-1]["v"]


def bake_tween(d):
    fps, dur, loop = d["fps"], d["duration_s"], bool(d.get("loop"))
    n = round(dur * fps)
    frames = n if loop else n + 1  # a looping clip drops the end frame (it equals frame 0)
    tracks = {}
    for name, tr in d["tracks"].items():
        out = {}
        for ch in ("pos", "rot", "scale", "alpha"):
            keys = tr.get(ch)
            if not keys: continue
            keys = sorted(({"t": k["t"], "v": [k["v"]] if ch == "alpha" and not isinstance(k["v"], list) else k["v"],
                            "ease": k.get("ease", "linear")} for k in keys), key=lambda k: k["t"])
            flat = []
            for i in range(frames):
                v = sample_channel(keys, i / fps, loop, dur)
                flat += euler_quat(*v) if ch == "rot" else v
            out[ch] = flat
        tracks[name] = out
    ev = {k: min(max(round(t * fps), 0), frames - 1) for k, t in d.get("markers", {}).items()}
    return fps, frames, dur, loop, ev, tracks


def load_clip(path):
    d = json.load(open(path))
    sch = d.get("schema", 1)
    if sch == 2: return bake_tween(d)
    if sch != 1: raise ValueError(f"{path}: unknown schema {sch}")
    tracks = {}
    for name, tr in d["tracks"].items():
        tracks[name] = {c: [x for row in tr[c] for x in (row if isinstance(row, list) else [row])] for c in STRIDE if c in tr}
    return d["fps"], d["frames"], d["duration_s"], bool(d.get("loop")), d.get("events", {}), tracks


def num(x):
    r = round(x, 5)
    if r == 0: return "0"
    return f"{r:.5f}".rstrip("0").rstrip(".")


def arr(indent, field, nums, frames, stride):
    if len(nums) != frames * stride: raise ValueError(f"{field}: {len(nums)} numbers, need {frames * stride}")
    body = [num(x) for x in nums]
    pad = "\t" * indent
    line = f"{pad}{field} = {{ {', '.join(body)} }},"
    if len(line.replace("\t", "    ")) <= MAX_COL: return [line]
    return [f"{pad}{field} = {{"] + [f"{pad}\t{b}," for b in body] + [f"{pad}}},"]


def luau_ident(name): return name if name.replace("_", "a").isalnum() and not name[0].isdigit() else f'["{name}"]'


def render(die, src_label, clips):
    L = ["--!strict",
         f"-- GENERATED by tools\\gen_dice_vfx_clips.py from {src_label}/*.json. Do not edit by hand.",
         "-- { [clip key] = dense clip } for FxAnimLogic: flat per-frame arrays (Pos 3, Rot 4, Scale 3, Alpha 1).",
         "return {"]
    for stem, (fps, frames, dur, loop, ev, tracks) in sorted(clips.items()):
        L += [f'\t["{die}_{stem}"] = {{', f"\t\tFps = {fps},", f"\t\tFrames = {frames},", f"\t\tDuration = {num(dur)},"]
        if loop: L.append("\t\tLoop = true,")
        if ev: L.append("\t\tEvents = { " + ", ".join(f'["{k}"] = {v}' for k, v in sorted(ev.items())) + " },")
        L.append("\t\tTracks = {")
        for tn, tr in sorted(tracks.items()):
            L.append(f"\t\t\t{luau_ident(tn)} = {{")
            for c in ("pos", "rot", "scale", "alpha"):
                if c in tr: L += arr(4, FIELD[c], tr[c], frames, STRIDE[c])
            L.append("\t\t\t},")
        L += ["\t\t},", "\t},"]
    L.append("}")
    return "\n".join(L) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(ROOT, "Assets", "Models", "Dice"))
    ap.add_argument("--out", default=os.path.join(ROOT, "src", "client", "Controllers", "Effects", "Dice", "ClipData"))
    ap.add_argument("--die", action="append", help="die id (default: every die with vfx/anim/*.json)")
    ap.add_argument("--all", action="store_true", help="every die with anim json, not just those with an existing ClipData file")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    dirs = {}
    for p in sorted(glob.glob(os.path.join(a.src, "*", "*_*", "vfx", "anim"))):  # sorted: with two folders for one id (old and overhaul name) the later name wins
        folder = os.path.basename(os.path.dirname(os.path.dirname(p)))
        dirs[folder.split("_")[0]] = p
    bad = 0
    for die, p in sorted(dirs.items()):
        if a.die and die not in a.die: continue
        if not a.die and not a.all and not os.path.exists(os.path.join(a.out, die + ".luau")): continue
        files = sorted(glob.glob(os.path.join(p, "*.json")))
        if not files: continue
        clips = {os.path.splitext(os.path.basename(f))[0]: load_clip(f) for f in files}
        label = os.path.basename(os.path.dirname(os.path.dirname(p))) + "/vfx/anim"
        text = render(die, label, clips)
        dest = os.path.join(a.out, die + ".luau")
        old = open(dest, newline="").read() if os.path.exists(dest) else None
        if a.check:
            if old != text: bad += 1; print("DIFF", dest)
            else: print("ok  ", dest)
        else:
            os.makedirs(a.out, exist_ok=True)
            open(dest, "w", newline="").write(text); print("wrote", dest)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
