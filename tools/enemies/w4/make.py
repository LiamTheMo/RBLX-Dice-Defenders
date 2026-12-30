"""Headless builder for the World 4 enemies; reuses the World 3 kit, pose solver and leg cycles.
  blender -b --factory-startup -P tools/enemies/w4/make.py -- <stem> view <folder>      front / side / back / three-quarter stills
  ... <stem> head <folder>                                                                the portrait shot from six sides
  ... <stem> walk <folder>                                                                contact sheet of the walk
  ... <stem> clips <folder>                                                               contact sheet, one row per boss clip
  ... <stem> finish                                                                       bake, export, stills, .blend, walk data, clips
A model script defines NAME, ID, PAL, BONES, build(), PORTRAIT and HERO (eye, at, lens); <stem>_anim.py defines animate(rig) and WALK_FRAMES."""
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
D = os.path.join(os.path.dirname(HERE), "w3")
stem, mode, *rest = sys.argv[sys.argv.index("--") + 1:]


def run(*files):
    for f in files:
        exec(compile(open(f, encoding="utf8").read(), f, "exec"), globals())


run(os.path.join(D, "kit.py"), os.path.join(D, "poser.py"), os.path.join(D, "gait.py"), os.path.join(HERE, "parts.py"), os.path.join(HERE, "moves.py"), os.path.join(HERE, stem + ".py"))
if os.path.exists(os.path.join(HERE, stem + "_anim.py")):
    run(os.path.join(HERE, stem + "_anim.py"))


def pixels(path, res):
    im = bpy.data.images.load(path, check_existing=False)
    x = np.empty(res[0] * res[1] * 4, np.float32)
    im.pixels.foreach_get(x)
    bpy.data.images.remove(im)
    return x.reshape(res[1], res[0], 4)


def sheet(shots, path, res, cols, samples=8):
    """shots: functions that pose the scene, each with (eye, at, lens) -> one PNG."""
    ims = []
    for pose, eye, at, lens in shots:
        if pose:
            pose()
        shoot(sc, path + ".tmp.png", eye, at, res=res, lens=lens, samples=samples)
        ims.append(pixels(path + ".tmp.png", res))
    os.remove(path + ".tmp.png")
    while len(ims) % cols:
        ims.append(np.zeros_like(ims[0]))
    sh = np.vstack([np.hstack(ims[i:i + cols]) for i in range(0, len(ims), cols)][::-1])
    im = bpy.data.images.new("sheet", sh.shape[1], sh.shape[0])
    im.pixels.foreach_set(sh.ravel())
    im.filepath_raw, im.file_format = path, "PNG"
    im.save()


def around(hero, angles):
    e, a, lens = hero
    q = math.hypot(e[0] - a[0], e[1] - a[1])
    return [(None, (a[0] + q * math.sin(k), a[1] - q * math.cos(k), e[2]), a, lens) for k in angles]


sc, rig, body, glow = build()
rig.hide_render = True
print("TOPO", NAME, topology(body), glow and topology(glow), [round(x, 2) for x in body.dimensions])

if mode == "view":
    out = os.path.join(rest[0], NAME)
    wide = 1000 if body.dimensions.x < 8.5 and body.dimensions.y < 8.5 else 1200
    tall = max(1.0, body.dimensions.z / 10.8)  # a figure with a tall crown still fits the picture
    shoot(sc, out + "_t.png", (-8.5, -20.8, 6.5), (0, 0, 4.9 * tall), res=(900, 1000), lens=(62 if wide == 1000 else 50) / tall, samples=8)
    shoot(sc, out + "_u.png", (11, 19.5, 7), (0, 0, 4.9 * tall), res=(900, 1000), lens=(62 if wide == 1000 else 50) / tall, samples=8)
    cam = sc.objects["Shot"].data
    cam.type, cam.ortho_scale = "ORTHO", wide / 1000 * 11 * tall
    for k, eye in (("f", (0, -30, 5)), ("s", (30, 0, 5)), ("r", (-30, 0, 5)), ("b", (0, 30, 5))):
        shoot(sc, f"{out}_{k}.png", (*eye[:2], 5 * tall), (0, 0, 5 * tall), res=(wide, 1000), samples=8)
elif mode == "head":
    sheet(around(PORTRAIT, (0, 0.6, 1.57, 2.5, 3.14, -0.9)), os.path.join(rest[0], NAME + "_head.png"), (620, 620), 3)
elif mode in ("walk", "clips"):
    animate(rig)
    names = [NAME + "_Walk"] if mode == "walk" else sorted(a.name for a in bpy.data.actions if a.name != NAME + "_Walk")
    n, shots = 8, []
    for clip in names:
        end = int(bpy.data.actions[clip].frame_range[1])
        for view in (((17, -25, 9), (0, 0, 4.9), 72),) + ((((30, 0, 5), (0, 0, 4.9), 72),) if mode == "walk" else ()):
            for i in range(n):
                f = 1 + round(end * i / n) if mode == "walk" else 1 + round((end - 1) * i / (n - 1))
                shots.append((lambda c=clip, f=f: (setattr(rig.animation_data, "action", bpy.data.actions[c]), sc.frame_set(f)), *view))
    print("ROWS", names)
    sheet(shots, os.path.join(rest[0], f"{NAME}_{mode}.png"), (300, 330), n, 2)
elif mode == "finish":
    out = os.path.join(ROOT, "Assets", "Models", "Enemies", "_v2", f"{ID}_{NAME}")
    os.makedirs(out, exist_ok=True)
    P = os.path.join(out, f"{ID}_{NAME}")
    bake(sc, body, P + "_Color.png", ao=0.42, reach=1.3)
    animate(rig)
    boss = any(a.name not in (NAME + "_Walk",) for a in bpy.data.actions)
    if not globals().get("KIN"):  # KIN = the figure whose walk and clips this one plays
        walk_luau(sc, rig, NAME + "_Walk", os.path.join(ROOT, "src", "client", "Controllers", "BossWalkData", NAME + ".luau"), WALK_FRAMES / 30, 3)
    if boss and not globals().get("KIN"):
        g = os.path.join(ROOT, "tools", "enemies", "w1", "gen_clip_luau.py")
        sys.argv = ["x", "--", "--boss", NAME]
        exec(compile(open(g, encoding="utf8").read(), g, "exec"), {"__name__": "__main__", "__file__": g})
    export(sc, rig, body, P + ".fbx")
    if glow:
        export(sc, rig, glow, P + "_Glow.fbx")
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)
    floor = next(o for o in sc.objects if o.name.startswith("Floor"))
    floor.hide_render, sc.render.film_transparent = True, True
    sc.render.image_settings.color_mode = "RGBA"
    shoot(sc, P + "_Portrait.png", *PORTRAIT[:2], res=(512, 512), lens=PORTRAIT[2], samples=48)
    floor.hide_render, sc.render.film_transparent = False, False
    shoot(sc, P + "_Preview.png", *HERO[:2], res=(1000, 1000), lens=HERO[2], samples=48)
    sheet(around(HERO, (0, 0.79, 1.57, 2.36, 3.14, 4.71)), P + "_Turnaround.png", (560, 560), 3, 16)
    rig.animation_data.action = bpy.data.actions[NAME + "_Walk"]
    sc.frame_start, sc.frame_end = 1, WALK_FRAMES
    os.makedirs(os.path.join(out, "walk_frames"), exist_ok=True)
    for i, f in enumerate(range(1, WALK_FRAMES + 1, 2)):
        sc.frame_set(f)
        shoot(sc, os.path.join(out, "walk_frames", "%03d.png" % i), *HERO[:2], res=(640, 560), lens=HERO[2] * 0.85, samples=4)
    bpy.ops.wm.save_as_mainfile(filepath=P + ".blend", copy=True)
    print("DONE", NAME, topology(body), glow and topology(glow), [round(x, 2) for x in body.dimensions], "bones a vertex", max(len(v.groups) for v in body.data.vertices))
