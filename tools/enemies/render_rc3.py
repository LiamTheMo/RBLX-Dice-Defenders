"""usage: blender -b <blend> --python render_rc3.py -- <work_dir> <out_dir> : 4 views + hero + IoU json"""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, ec
work, out = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.context.scene.render.engine = 'BLENDER_WORKBENCH'
res = {}
sh = bpy.context.scene.display.shading
for vw in ["front", "side", "back", "tq"]:
    ec.render(vw, f"{out}/mask_{vw}.png", "mask", pers=(vw == "tq")); ec.render(vw, f"{out}/shade_{vw}.png", "shade", pers=(vw == "tq"))
    if vw != "tq":
        i_, asp = ec.iou(ec.load_mask(f"{out}/mask_{vw}.png"), ec.load_mask(f"{work}/mask_{vw}.png")); res[vw] = [round(float(i_), 3), round(float(asp), 3)]
ec.render("hero", f"{out}/shade_hero.png", "shade", res=(1000, 760), pers=True, center=(0, 0, 0.95))
json.dump(res, open(f"{out}/metrics.json", "w")); print("METRICS", res)
