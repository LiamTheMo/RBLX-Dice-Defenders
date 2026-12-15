"""Derive landmarks.json for one creature from its sheet masks + hand-read landmark points.
Everything in SHEET PIXELS of the cropped views (y down), converted to studs by the builders.
usage: python landmarks.py <work_dir>   (needs mask_side.png / mask_front.png from refmask.py)
Hand-read part = pixel coordinates read off a 3x grid overlay of the crops (see grid.py)."""
import sys, json, numpy as np
from PIL import Image
work = sys.argv[1]
side = np.asarray(Image.open(f"{work}/mask_side.png")) > 127
front = np.asarray(Image.open(f"{work}/mask_front.png")) > 127
ys, xs = np.where(side)
x0, x1 = xs.min(), xs.max()
# AUTO: top silhouette of the side view every 10 px (crest line), ground line, extents
top = [[int(x), int(np.where(side[:, x])[0].min())] for x in range(x0, x1 + 1, 10) if side[:, x].any()]
ground = int(ys.max())
fy, fx = np.where(front)
# AUTO: half-width of the front silhouette every 10 px of height
fc = float((fx.min() + fx.max()) / 2)
halfw = [[int(y), float((np.where(front[y])[0].max() - np.where(front[y])[0].min()) / 2)] for y in range(fy.min(), fy.max() + 1, 10)]
HAND = {
  "scale_studs_per_px": 3.0 / (x1 - x0 + 1),      # 3 stud long creature
  "side_x0": int(x0), "front_xc": fc, "ground_y": ground,
  # legs: side-view (x,y) hip->foot, front-view dx from centre at hip/foot, one entry per leg (left side)
  "legs": [
    {"hip": [102, 124], "knee": None, "foot": [84, 200], "dx_hip": 66, "dx_foot": 76, "w": 50, "d": 52},
    {"hip": [170, 126], "knee": None, "foot": [178, 200], "dx_hip": 88, "dx_foot": 106, "w": 50, "d": 54},
    {"hip": [232, 124], "knee": [256, 160], "foot": [262, 200], "dx_hip": 96, "dx_foot": 120, "w": 48, "d": 50}],
  "fangs": {"base": [30, 160], "tip": [22, 190], "dx": 18, "r": 7},
  "eyes": {"side_xy": [46, 138], "dx": 26, "size": [32, 36]},
  # belly: side x range, y top/bottom, half width
  "belly": {"x": [30, 268], "ytop": 105, "ybot": 178, "halfw": 84},
  # carapace skirt line (y) and max half width
  "shell": {"ybot": 108, "halfw": 90},
  # hood (head shield): station x, halfwidth, ytop, ybot
  "hood": [[16, 34, None, 182], [34, 62, None, 176], [62, 86, None, 160], [98, 92, None, 134]],
  "horns": [{"x": 92, "dx": 70, "y": 82, "tip": [84, 62, 0]}],
  # crack ribbons: polylines in (front_dx, side_x, ) are placed by raycast: (x_px_side, dx_px)
  "cracks": [[[120, 22], [140, 10], [160, 30], [190, 35]], [[110, -40], [130, -22], [150, -30], [175, -50]],
             [[200, 5], [215, 25], [235, 20]], [[60, 8], [78, -4]]],
  "spikes": [{"x": 208, "top_extra_px": 12}, {"x": 150, "top_extra_px": 6}],
}
out = {"top_profile": top, "halfwidth_by_y": halfw, **HAND}
json.dump(out, open(f"{work}/landmarks.json", "w"), indent=1)
print("ok", len(top), "profile pts; ground", ground, "front center", fc, "scale", HAND["scale_studs_per_px"])
