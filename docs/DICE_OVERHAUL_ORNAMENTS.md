# Ornament support in the tier build (T1)

Tooling of the dice overhaul (`docs/_archive/DICE_OVERHAUL_PLAN.md`, state in `docs/_archive/DICE_OVERHAUL_STATE.md`). Scripts live in `Assets/Models/Dice/_overhaul_v3/scripts/`; the originals in `_base_v2/` are never edited.

| File | Job |
|---|---|
| `build_die_orn.py` | copy of `_base_v2/scripts/build_die.py` (imports its helpers) + `ornaments`: builds the 7 tier models (pips 1-6 + star) = rarity base + baked ornament parts, plus the floating object model, validates, exports GLB and FBX |
| `orn_lib.py` | primitives (`crystal prism blade fin coin mask horn ring`), anchors, placement on the real Body shell, validation maths |
| `render_orn_proof.py` | headless render + `renders/measure.json` (re-imports the GLBs, bbox, tris, colours vs palette, flat-emission render colours); T2's `render_sheet.py` supersedes it for the full gate |
| `contact_sheet.py` | system python + PIL: stitches `renders/contact_sheet.png` |

## Run it for another die
```
cd Assets/Models/Dice/_overhaul_v3/W1/<Id>_<Name>
python ../../scripts/build_die_orn.py palette.json --dry          # build + validate, write nothing
python ../../scripts/build_die_orn.py palette.json                # writes model/, orn/ (refuses to overwrite existing tier files)
"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup --python ../../scripts/render_orn_proof.py -- "<abs die folder>"
python ../../scripts/contact_sheet.py "<abs die folder>"
```
`--out DIR` sends the tiers to a scratch folder (orn goes to `DIR/orn`), `--formats glb` or `glb,fbx` (default both). Headless Blender only, never the live MCP. Inputs: `palette.json` (docs/DICE_PIPELINE.md schema; optional `"ornaments": {"spec": "<Id>_ornament.json"}`) and the spec file. Outputs: `model/<Name>_01..07.glb`, `model/fbx/*.fbx`, `model/tiers.info.json`, `model/ornament.info.json` (validation result, metrics, hashes, FBX header + re-import check of tier 3 and of the orn), `orn/<Id>_orn.glb|fbx`, `orn/orn.json` (hover offset in Blender and Roblox die-local axes, bob/spin/sway, glow parts, clip keys).

Part names: `<Name>_NN_Orn` (main), `_OrnTrim` (dark), `_OrnGlow` (Neon; the integrator makes this suffix Neon for every rarity), one mesh and one material `<Name>_<Suffix>` each; vertex-identical in all 7 tiers (hash checked). Suffixes are letters only because `DiceModelService.paint` reads the colour by `_(%a+)$`. Floating object parts: `<Name>_orn_<Suffix>`, origin = hover pivot.

## Ornament spec schema (`<Id>_ornament.json`)
```
{ "schema": 1, "id": "C01", "name": "Manacite",
  "view":   { "camera_side": "+y" },                  // Blender side the board camera sits on; rear = opposite. Floating object must be on the rear side
  "limits": { "protrusion": 0.8, "tris": 450 },       // may only tighten the plan limits (0.9 stud, rarity budget)
  "colours": { "Orn": "#..", "OrnTrim": "#..", "OrnGlow": "#.." },   // one per part used (the Studio colour table key)
  "glow":    { "OrnGlow": 1.5 },                      // emission strength (Neon in Roblox)
  "baked": [ element, ... ],
  "float": { "enabled": true, "hover": [x, y, z],     // die-frame hover position of the pivot
             "elements": [ element with "at" instead of "anchor" ], "pivot_at": [..] (default bbox centre),
             "motion": { "bob": {"amp","period"}, "spin_deg_s", "sway" }, "kicks": {"fire": "<Id>_fire", "cast": "<Id>_cast"}, "scale": 1 } }
element = { "id", "prim": crystal|prism|blade|fin|coin|mask|horn|ring, "part": "Orn|OrnTrim|OrnGlow", "tip_part": (crystal with params.tip_from: the tip goes here),
            "anchor": "corner:-x-y+z" | "edge:+y+z" (+ "t": -1..1) | "face:+z" (+ "uv": [u, v] studs),
            "inset": 0.45 (anchor point = 2 - inset), "offset": [x,y,z] die frame, "grow": "+z" | [x,y,z] (default: anchor outward),
            "sink": 0.08 (studs pushed into the shell), "lean": deg, "lean_toward": [x,y,z], "spin": deg, "params": { prim parameters } }
```
Prim parameters (studs): `crystal` h, r, n, rings [[z fraction, radius multiplier]...], apex, tip_from (ring index), jitter, double (bipyramid); `prism` kind (blade/fin/coin/mask/poly with pts), t, stand, plus w/L, H, r, n, w/h; `horn` L, r, curve (deg), n, segs; `ring` R, r, major, minor. The base point is raycast onto the real `<Rarity>_Body` along -grow, so anything starts on the surface.

## Validation (every failure prints `VALIDATE FAIL ...`, exit 1, nothing written)
Baked ornament triangles <= rarity budget (C 450, R 600, E 700, L/M/S 800; floating C 300 ... 800); protrusion past any cube face <= 0.9 (spec may tighten); no ornament vertex within 0.3 of a face plane inside that face's central 2.6 x 2.6 (covers every pip and the top-face centre); suffixes known and coloured; every part closed (0 non-manifold edges, 0 zero-area tris, 0 n-gons), one material, transforms applied, origin at the cube centre; base cube bbox exactly +-2; core hash of Body+Pips equals the rarity base; ornament vertices identical across the 7 tiers; floating object <= 1.2 stud longest side, hover x/y within 1.7, 0.8-2.2 above the top face, on the rear side, not above the top-face centre, box clear of the baked ornament. Tier totals above the brief's 3000 only warn (plain v2 tier 5/6 are already 3124 / 3640; the ornament delta is what is budgeted).

## Axes and export
Source frame: Blender studs, cube +-2, front -Y, up +Z. FBX = the skill's "official" preset (Z forward, Y up, FBX unit scale, `use_selection`, plain context, objects already in studs so scale 1); the importer maps Blender (x,y,z) -> Roblox (-x, z, y), front -Y -> -Z (`roblox-fbx-import-axes` note). GLB = the existing `upload_tiers.py` format (O-007). Header, size and a vertex-for-vertex re-import are recorded in `ornament.info.json`; Studio's own import is NOT verified by this tool.

## Camera convention (AUTHORITATIVE; replaces the old "open point" and "CAMERA SIDE" notes)
Derivation: the importer maps Blender (x,y,z) -> Roblox (-x, z, y), so the model's front (Blender -Y) is Roblox -Z. `BoardView` pads are `CFrame.Angles(0, Layout.DiceYaw, 0)` with `DiceYaw` = pi (Solo, and world 1 every seat), which turns that front to Roblox +Z, where `Layout.Camera` sits (position z +24 from the board centre). So the board camera sees the die's Blender **-Y** face. `DiceModelService` adds no rotation of its own (`PivotTo(pad * CFrame.new(0, h, 0))`). Looking toward Blender +Y with Z up, the viewer's right is Y x Z = +X.

| Viewer sees | Blender axis |
|---|---|
| camera-facing (front) | -Y |
| rear (away from camera; floating objects go here) | +Y |
| viewer-left | -X |
| viewer-right | +X |
| up | +Z |

Spec: `view.camera_side = "-y"` (rear = +Y). Older notes that say "rear = -Y", "viewer-left = +X", "viewer-right = -X" or "camera sees +Y" are wrong (they came from skipping the DiceYaw half turn); the table above wins.

Status of the Studio proof: PROVEN 2026-12-17 in the main place (real game camera, synthetic board). The board camera sees Blender -Y, rear +Y, viewer-left -X, viewer-right +X: on C03 Mauler (`boards/studio/board_C01_C02_C03.png`, bottom row) the baked ice lumps sit on the viewer-left edge of the top face, the floating hammer hovers upper-right (rear, +X) of each die and the baked hammer top texture reads upright, exactly as in `W1/C03_Mauler/renders/contact_sheet.png` (board camera view, camera side -Y). The spec convention in the table above is correct; no spec needs the +y flip.

Built dice: C05 Deadeye is correct (`-y`). C01 Manacite, C02 Flurry, C03 Mauler and C04 Venomfang were built to the wrong side (`camera_side: "+y"`): their rear stuff sits on the camera side. The correction is a 180 degree turn about Z, not a single-axis mirror: negate x AND y of every anchor corner/edge/face, `offset`, `grow`, `lean_toward`, `float.hover`, `float.at`/`pivot_at` and the hover, and set `view.camera_side = "-y"`, then re-run `build_die_orn.py` (it re-validates the rear-side rule). A y-only mirror would flip left/right handedness. Not done yet, per the owner's instruction not to rebuild.


## T2: `render_board.py`, the G1 silhouette-uniqueness board
`Assets/Models/Dice/_overhaul_v3/scripts/render_board.py`, system python (PIL + numpy), starts headless Blender 5.2 itself (never the live MCP).
```
python Assets/Models/Dice/_overhaul_v3/scripts/render_board.py [<die folder> ...] [--tier 3] [--out DIR] [--name board] [--threshold 0.8] [--res 3200] [--no-float]
```
Default dice = every `_overhaul_v3/W*/<Id>_<Name>/` that has `model/<Name>_03.glb` (the orn GLB + `orn/orn.json` hover are added when present; folders without a model are skipped with a message). 15 dice per page (more -> `_02`, ...). Output (default `_overhaul_v3/boards/`, `_work_<name>/` scratch is deleted by hand): `board_iso_NN.png` (5x3 board, cell pitch 6, true `Layout.Camera`: position (0,50,24), look (0,3.2,-3), vertical FOV 55 = 60 deg elevation, even sun light without shadows, grey floor, lighter pads, labels), `board_top_NN.png` (straight top-down, orthographic, front at the bottom), `board_masks_NN.png` (the ornament masks the check uses: white = visible ornament, grey = the cube), `board_report.json`. Sample: `Assets/Models/Dice/_overhaul_v3/boards/board_iso_01.png` (C01, C03, C04, C05 at the time of writing). Runtime about 15 s for 4 dice.

Check: each die is rendered alone at the centre cell through the same camera as flat white on transparent (alpha > 0.5): `all` (cube + baked + floating), `orn` (only the VISIBLE ornament pixels, baked + floating; the cube is a holdout occluder), `baked`, `float`. The literal full-silhouette IoU is ~0.95-1.0 for every pair because the 4-stud cube is identical, so it is only reported (`iou_full`). The gate is on the ornament masks: `iou_inplace` (same pixels) and `iou_aligned` (both masks moved so their bounding-box centres coincide = same shape family wherever it sits), plus `iou_baked_aligned` and `iou_float_aligned`. A pair is FLAGGED (`flagged`, `flag` lists the metrics, printed as `FLAG a b`) when `iou_aligned`, `iou_baked_aligned` or `iou_float_aligned` > threshold (0.8); the reviewer must then tell the pair apart on the board image, otherwise it is a G1 defect (plan 3.5). Proven: C05 vs a renamed copy of itself gives 1.0 on every metric and is flagged; the four real dice give a worst `iou_aligned` of 0.06.

Limitations: (1) masks are bbox-aligned, scale is not normalised, so a big and a small version of one shape do not match (the matrix of plan 4.2 still covers "family"); thin shapes a pixel or two wide at 32 px/stud are noisy; (2) it does not look at colour, only at shape: two dice differing only by palette are flagged on purpose; (3) occlusion by the cube is exact but occlusion by neighbouring dice is not modelled (each die is alone); (4) the floating object is shown at rest (hover pivot, no bob/kick), the envelope extremes are not rendered; (5) the Roblox cell yaw (`Layout.DiceYaw`) is emulated by a camera on Blender -Y (see the camera convention above).
