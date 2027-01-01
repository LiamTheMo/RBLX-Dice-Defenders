#!/usr/bin/env python3
"""Bake named Blender actions of a boss armature into src/client/Controllers/BossClipData/<Boss>.luau (BossClips format,
docs/BOSS_CLIPS.md). Same bone transform as the walks (w1lib.bake_action: Bone.Transform = Blender basis conjugated by
diag(-1,1,-1)), so clips layer straight onto BossWalkData poses.

Run inside Blender with the boss's rigged .blend open (the one the walk came from):

    blender -b <Boss>.blend --python tools/enemies/w1/gen_clip_luau.py -- --boss KingAnt [--actions KingAnt_Slam KingAnt_Roar]
            [--out src/client/Controllers/BossClipData] [--overlay KingAnt_Wink ...] [--no-walk-bones] [--fps 30]

or from the Blender MCP:  import sys; sys.argv = ["x", "--", "--boss", "KingAnt"]; exec(open(PATH).read(), {"__name__": "__main__", "__file__": PATH})

Which actions: every action named `<Boss>_<Ability>` (no walk/idle ones), or the --actions list. Marker events: pose markers of the
action (Dope Sheet / Action Editor, Shift+M) else the scene timeline markers inside the action's frame range; marker name syntax
`event[:FeelPreset[:scale]]` e.g. `impact:SlamHeavy` or `impact:SlamLight:0.7` or just `windup_end`. Event time = (frame - first frame) / fps.
Per-action custom properties: `hold` (0/1, default 1: the boss stops walking; every bone the walk moves is written, identity where
the clip does not move it) and `loop` (0/1, default 0). `--overlay` forces hold = 0 for the named actions.
Only bones that move in the clip (plus the walk's bones for a hold clip) are written; EnemyRig drives them even if the walk never did.

Pure helpers (parse_marker, emit_luau, validate) run without Blender: `python gen_clip_luau.py --selftest`.
"""
import math
import re
import sys
from pathlib import Path

# exec(open(...).read()) from the Blender MCP has no __file__: fall back to the repo path
ROOT = Path(globals().get("__file__") or r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\tools\enemies\w1\gen_clip_luau.py").resolve().parents[3]
OUT = ROOT / "src" / "client" / "Controllers" / "BossClipData"
WALK = ROOT / "src" / "client" / "Controllers" / "BossWalkData"
EPS = 5e-4
IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*$")
CLIP_NAME = re.compile(r"[A-Za-z0-9]+_[A-Za-z0-9_]+$")


def num(v):
    s = f"{round(v, 4):.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def parse_marker(name):
    """`impact`, `impact:SlamHeavy`, `impact:SlamLight:0.7` -> (event, preset or None, scale or None)."""
    parts = name.strip().split(":")
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", parts[0]) or len(parts) > 3:
        raise ValueError(f"bad marker name {name!r}: expected event[:Preset[:scale]]")
    feel = parts[1] or None if len(parts) > 1 else None
    if feel is not None and not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", feel):
        raise ValueError(f"bad Feel preset in marker {name!r}")
    scale = float(parts[2]) if len(parts) > 2 else None
    return parts[0], feel, scale


def conjugate(vals):
    """Blender (tx,ty,tz,qx,qy,qz,qw) x frames -> Roblox Bone.Transform (same as the walk bake), quaternion normalised."""
    out = []
    for i in range(0, len(vals), 7):
        tx, ty, tz, qx, qy, qz, qw = vals[i:i + 7]
        q = [-qx, qy, -qz, qw]
        n = math.sqrt(sum(c * c for c in q)) or 1.0
        out += [-tx, ty, -tz] + [c / n for c in q]
    return out


def motor(vals):
    """The same for a rig of parts: Motor6D.Transform in model axes, Blender (x, y, z) -> Roblox (-x, z, y)."""
    out = []
    for i in range(0, len(vals), 7):
        tx, ty, tz, qx, qy, qz, qw = vals[i:i + 7]
        n = math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw) or 1.0
        out += [-tx, tz, ty] + [c / n for c in (-qx, qz, qy, qw)]
    return out


def moves(vals):
    return any(abs(vals[i + k]) > EPS for i in range(0, len(vals), 7) for k in range(3)) or any(
        abs(abs(vals[i + 6]) - 1) > 1e-5 for i in range(0, len(vals), 7))


def validate(clip):
    """Raise ValueError when a clip dict would be rejected by BossClipLogic.Validate."""
    if not CLIP_NAME.match(clip["name"]):
        raise ValueError(f"{clip['name']}: name must be <Boss>_<Ability>")
    if clip["frames"] < 2:
        raise ValueError(f"{clip['name']}: needs at least 2 frames")
    if not clip["joints"]:
        raise ValueError(f"{clip['name']}: no bone moves")
    for b, v in clip["joints"].items():
        if not IDENT.match(b):
            raise ValueError(f"{clip['name']}: bone name {b!r} is not a Luau identifier")
        if len(v) != clip["frames"] * 7:
            raise ValueError(f"{clip['name']}: bone {b} has {len(v)} numbers, want {clip['frames'] * 7}")
    last = -1
    for ev in clip["events"]:
        if ev["t"] < last or ev["t"] < 0 or ev["t"] > (clip["frames"] - 1) / clip["fps"] + 1e-3:
            raise ValueError(f"{clip['name']}: event {ev['name']} outside the clip or unsorted")
        last = ev["t"]


def emit_luau(boss, clips, source="the rigged .blend"):
    """clips: list of {name, fps, frames, loop, hold, events: [{t,name,feel?,scale?}], joints: {bone: flat list}}."""
    lines = [f"-- Generated by tools/enemies/w1/gen_clip_luau.py from {source} (Bone.Transform per frame); do not edit.",
             f'return {{\n\tBoss = "{boss}",\n\tClips = {{']
    for c in sorted(clips, key=lambda c: c["name"]):
        validate(c)
        dur = (c["frames"] - 1) / c["fps"]
        evs = []
        for e in c["events"]:
            f = f', feel = "{e["feel"]}"' if e.get("feel") else ""
            s = f', scale = {num(e["scale"])}' if e.get("scale") is not None else ""
            evs.append(f'{{ t = {num(e["t"])}, name = "{e["name"]}"{f}{s} }}')
        lines.append(f'\t\t{c["name"]} = {{\n\t\t\tName = "{c["name"]}",\n\t\t\tFps = {c["fps"]},\n\t\t\tFrames = {c["frames"]},')
        lines.append(f'\t\t\tDuration = {num(dur)},\n\t\t\tLoop = {str(c["loop"]).lower()},\n\t\t\tHold = {str(c["hold"]).lower()},')
        lines.append(f'\t\t\tEvents = {{ {", ".join(evs)} }},\n\t\t\tJoints = {{')
        for b, v in sorted(c["joints"].items()):
            lines.append(f'\t\t\t\t{b} = {{ {", ".join(num(x) for x in v)} }},')
        lines.append("\t\t\t},\n\t\t},")
    lines.append("\t},\n}\n")
    return "\n".join(lines)


def walk_bones(boss):
    f = next((p for p in (WALK / f"{boss}New.luau", WALK / f"{boss}.luau") if p.exists()), None)  # the World 1 bosses use the New rig
    if f is None:
        return []
    return re.findall(r"^\t\t([A-Za-z_][A-Za-z0-9_]*) = \{", f.read_text(encoding="utf-8"), re.M)


def bake(rig, action, scene, fps):
    """{frames, joints: {bone: flat roblox transforms}} for the action's whole frame range (inclusive)."""
    rig.animation_data_create().action = action
    for pb in rig.pose.bones:  # a bone this action never keys would keep the previous action's pose: start from rest
        pb.location, pb.rotation_quaternion, pb.rotation_euler, pb.scale = (0, 0, 0), (1, 0, 0, 0), (0, 0, 0), (1, 1, 1)
    a0, a1 = int(action.frame_range[0]), int(action.frame_range[1])
    raw = {pb.name: [] for pb in rig.pose.bones}
    for f in range(a0, a1 + 1):
        scene.frame_set(f)
        for pb in rig.pose.bones:
            m = pb.matrix_basis
            t, q = m.to_translation(), m.to_quaternion()
            raw[pb.name] += [t.x, t.y, t.z, q.x, q.y, q.z, q.w]
    return a0, a1, {k: conjugate(v) for k, v in raw.items()}


def events_of(action, scene, a0, a1, fps):
    marks = list(action.pose_markers) or [m for m in scene.timeline_markers if a0 <= m.frame <= a1]
    out = []
    for m in sorted(marks, key=lambda m: m.frame):
        name, feel, scale = parse_marker(m.name)
        ev = {"t": (m.frame - a0) / fps, "name": name}
        if feel:
            ev["feel"] = feel
        if scale is not None:
            ev["scale"] = scale
        out.append(ev)
    return out


def main(argv):
    import argparse
    import bpy  # Blender only
    ap = argparse.ArgumentParser()
    ap.add_argument("--boss", required=True, help="boss key = the model / BossWalkData name, e.g. KingAnt")
    ap.add_argument("--actions", nargs="*", help="action names (default: every <Boss>_<Ability> action)")
    ap.add_argument("--overlay", nargs="*", default=[], help="actions baked with Hold = false")
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--no-walk-bones", action="store_true", help="do not write the walk's bones into hold clips")
    ap.add_argument("--fps", type=int, default=0, help="override the scene fps")
    args = ap.parse_args(argv)
    sc = bpy.context.scene
    fps = args.fps or sc.render.fps
    rig = next((o for o in sc.objects if o.type == "ARMATURE"), None)
    if rig is None:
        raise SystemExit("no armature in the current scene")
    names = args.actions or [a.name for a in bpy.data.actions
                             if a.name.startswith(args.boss + "_") and not re.search(r"walk|idle", a.name, re.I)]
    if not names:
        raise SystemExit(f"no actions named {args.boss}_<Ability> (use --actions to list them)")
    rig.data.pose_position = "POSE"
    walk = [] if args.no_walk_bones else walk_bones(args.boss)
    clips = []
    for n in names:
        act = bpy.data.actions[n]
        a0, a1, bones = bake(rig, act, sc, fps)
        frames = a1 - a0 + 1
        hold = bool(act.get("hold", 1)) and n not in args.overlay
        loop = bool(act.get("loop", 0))
        joints = {b: v for b, v in bones.items() if moves(v)}
        if not joints:  # wrong rig or unbound action: the boss would freeze in its rest pose
            raise SystemExit(f"{n}: no bone moves")
        if hold:
            ident = [0, 0, 0, 0, 0, 0, 1] * frames
            for b in walk:
                joints.setdefault(b, ident)
        clips.append({"name": n, "fps": fps, "frames": frames, "loop": loop, "hold": hold,
                      "events": events_of(act, sc, a0, a1, fps), "joints": joints})
        print(n, "frames", frames, "bones", len(joints), "events", len(clips[-1]["events"]), "hold", hold, "loop", loop)
    rig.animation_data.action = None
    out = Path(args.out) / f"{args.boss}.luau"
    out.parent.mkdir(parents=True, exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as fh:  # LF on Windows too
        fh.write(emit_luau(args.boss, clips, f"{Path(bpy.data.filepath).name} ({', '.join(names)})"))
    print("wrote", out, out.stat().st_size, "bytes")


def selftest():
    assert parse_marker("impact") == ("impact", None, None)
    assert parse_marker("impact:SlamHeavy") == ("impact", "SlamHeavy", None)
    assert parse_marker("impact:SlamLight:0.7") == ("impact", "SlamLight", 0.7)
    for bad in ("", "1x", "a:b:c:d", "a b"):
        try:
            parse_marker(bad)
        except ValueError:
            continue
        raise AssertionError(bad)
    ident = [0, 0, 0, 0, 0, 0, 1] * 3
    assert not moves(ident) and moves([0.1, 0, 0, 0, 0, 0, 1] * 3)
    assert conjugate([1, 2, 3, 0.1, 0.2, 0.3, 0.9])[:3] == [-1, 2, -3]
    text = emit_luau("Test", [{"name": "Test_Hit", "fps": 30, "frames": 3, "loop": False, "hold": True,
                               "events": [{"t": 0.0333, "name": "impact", "feel": "SlamLight", "scale": 0.7}],
                               "joints": {"Head": ident}}])
    assert 'Test_Hit = {' in text and 'feel = "SlamLight", scale = 0.7' in text and "Duration = 0.0667" in text, text
    print("selftest ok")


if __name__ == "__main__":
    if "--selftest" in sys.argv:
        selftest()
    else:
        main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
