"""usage: blender -b <out>/RiftCrawler_baked.blend --python render_baked_rc3.py -- <out_dir> : unlit baked-texture hero + front/side (no lights: shows the baked colour+AO)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, ec
out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
orig = ec.render
def r(view, name, **kw):
    orig(view, os.path.join(out, name), "shade", **kw)
    sh = bpy.context.scene.display.shading

r("hero", "_tmp.png", res=(100, 80), pers=True)
sc = bpy.context.scene; sh = sc.display.shading; sh.light = 'FLAT'; sh.color_type = 'TEXTURE'; sh.show_shadows = False
for view, name, kw in (("hero", "baked_hero.png", dict(res=(1000, 760), pers=True, center=(0, 0, 0.95))), ("side", "baked_side.png", {}), ("front", "baked_front.png", {})):
    d = ec.Vector(ec.VIEWS[view][0]).normalized(); cam = sc.camera
    cam.data.type = 'PERSP' if kw.get("pers") else 'ORTHO'; cam.location = ec.Vector(kw.get("center", (0, 0, 1.0))) + d * (8 if kw.get("pers") else 9)
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); sc.render.resolution_x, sc.render.resolution_y = kw.get("res", (540, 430))
    sc.render.filepath = os.path.join(out, name); bpy.ops.render.render(write_still=True)
