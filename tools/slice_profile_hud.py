"""Cut the profile HUD art (top-left Lv / XP / DR block) and the 9 rank emblems into upload-ready PNGs.

Usage: python tools/slice_profile_hud.py -> Assets/UI/new/lobby hud/profile/export/HUD_<Name>.png + manifest.json
Sheets: lobby hud/profile/profile-hud-sprites.png (seeded components) and rank-emblems-sprites.png (the 9 largest
components, read row by row: Bronze I-III, Silver I-III, Gold I-III). Same cleaning as slice_lobby_hud.py.
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import slice_common as sc  # noqa: E402

PROFILE = sc.UI / "lobby hud" / "profile"
OUT = PROFILE / "export"
HUD_SHEET = PROFILE / "profile-hud-sprites.png"
RANK_SHEET = PROFILE / "rank-emblems-sprites.png"
PAD = 8

# name: a point inside the sprite's own alpha (cut from the mockup's sheet)
HUD = {
    "ProfileRing": (58, 155),  # avatar ring
    "ProfileBarLv": (900, 120),  # wide top bar, angled right end (Lv + XP)
    "ProfileBarDR": (300, 365),  # short bar, angled right end (DR)
    "ProfileXpTrack": (840, 365),  # XP track pill
    "ProfileXpFill": (1300, 365),  # purple XP fill pill
}
RANK_NAMES = [f"Rank{t}{i}" for t in ("Bronze", "Silver", "Gold") for i in (1, 2, 3)]


def cut(arr, lab, comp, name, opening=sc.OPEN):
    ys, xs = np.where(comp)
    x0, y0, x1, y1 = max(xs.min() - 20, 0), max(ys.min() - 20, 0), xs.max() + 21, ys.max() + 21
    crop = arr[y0:y1, x0:x1].copy()
    keep = sc.dilate(comp, PAD)[y0:y1, x0:x1]
    crop[..., 3] = np.where(keep, crop[..., 3], 0)
    out = sc.clean(crop, opening)
    sc.save_png(OUT / f"HUD_{name}.png", out)
    print(name, out.shape[1], out.shape[0])
    return sc.entry(out, "", (x0, y0, x1, y1))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    manifest = {}
    arr = sc.load_rgba(HUD_SHEET)
    lab = sc.label8(arr[..., 3] >= 128)
    for name, (px_, py_) in HUD.items():
        assert lab[py_, px_] > 0, name
        manifest[name] = cut(arr, lab, lab == lab[py_, px_], name)
    arr = sc.load_rgba(RANK_SHEET)
    lab = sc.label8(arr[..., 3] >= 128)
    ids, counts = np.unique(lab[lab > 0], return_counts=True)
    big = sorted(ids[np.argsort(-counts)][:9].tolist())
    boxes = []
    for i in big:
        ys, xs = np.where(lab == i)
        boxes.append((ys.mean(), xs.mean(), i))
    # row-major: three rows of three, by centre y, then centre x within a row
    boxes.sort(key=lambda b: b[0])
    boxes = [b for r in range(3) for b in sorted(boxes[r * 3 : r * 3 + 3], key=lambda b: b[1])]
    assert len(boxes) == 9, len(boxes)
    for name, (_, _, i) in zip(RANK_NAMES, boxes):
        manifest[name] = cut(arr, lab, lab == i, name, 0)
    sc.write_manifest(OUT, manifest)


if __name__ == "__main__":
    main()
