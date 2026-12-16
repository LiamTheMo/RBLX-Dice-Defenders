# World 1 (Rift Dungeon) enemy models: check, optimisation, wiring

Source: `Assets/Models/Enemies/_v2/<ID>/` (owner's hand-modelled Blender files, never edited). Work copies, renders, walk data and FBX
live in `<ID>/optimized/` (gitignored). Pipeline scripts: `tools/enemies/w1/` (`check.py`, `w1lib.py`, `gen_walk_luau.py`).
W1B2 Umbral Sovereign has only a colour texture (no mesh, rig or action): skipped, nothing uploaded, no look wired.

## Check (original files)

| ID / model | tris | bones | action (frames, 24 fps) | height m | rigid parts | problems |
|---|---|---|---|---|---|---|
| W1N1 RiftScarab | 3028 | 15 | Scarab_Walk 1-25 | 2.95 | 26 | none; file names say RiftScarab |
| W1N2 GateWraith | 6932 | 32 (12 Wisp) | W1N2_GateWraith_Hover.002 1-49 | 7.48 | 101 | 4 inverted closed shells (vambrace spikes) |
| W1N3 StoneImp | 5664 | 24 | W1N3_StoneImp_Walk.001 1-27 | 6.62 | 89 | none |
| W1F1 RiftHound | 6680 | 24 | W1F1_RiftHound_Trot 1-25 | 4.32 (7.3 long) | 129 | 2 inverted shells (head, tips) |
| W1F2 ShardBat | 6204 | 19 | W1F2_ShardBat_Flight 1-21 | 5.39 (span 11) | 94 | bottom 0.5 above ground (flier); some 2-3 bone weights |
| W1E1 RiftOgre | 7026 | 16 | RiftOgre_Walk 1-33 | 6.41 | 127 | none |
| W1E2 GateKnight | 7592 | 17 (Tabard) | W1E2_GateKnight_Walk.002 1-33 | 7.22 | 124 | none |
| W1B1 RiftWarden | 9244 | 16 | W1B1_RiftWarden_Walk.001 1-37 | 6.86 | 171 | none |

All: one mesh + one armature, one UV map inside 0..1, 1024x1024 colour map on a Principled material, rigid weights (one bone per
vertex, Bat excepted), no non-manifold edges, no loose geometry, no shape keys, scale 1 / identity transforms, Z-up, front -Y, origin
on the ground, loop frame duplicated at the end of each action. Each .blend also holds studio props (Backdrop, Key/Fill/Rim lights,
camera): removed in the work copies. The glow (eyes, cracks) is painted into the colour map (a Green-channel emission in Blender), not
a separate mesh or material slot: it cannot be a separate Neon part without altering the texture. The owner's walks are subtle (about 7 degrees).

## Optimisation (copies; texture and rig kept)

Pass 1 (earlier): inverted shells fixed, planar dissolve + collapse decimation. Pass 2 (2026-12-15, owner rule: remove what can never be seen, in any
direction and any pose, only then decimate gently): from the owner's source copy, inverted shells fixed, then hidden-face removal with
`tools/enemies/cull_hidden.py` (600 ray directions x 8 sampled walk poses + rest pose; a triangle stays if a ray from any of its 4 sample points escapes
in its front hemisphere, so faces that only show during the walk, from below or from above stay), then planar dissolve + collapse decimation only where
still above the role budget (normal/fast 2500, elite 4000, boss 7000). Run: `blender -b --python tools/enemies/w1/run_cull.py -- all 600 8 budget`.

| model | tris original | hidden removed | after cull | decimation removed | final tris | asset id (group 33284082, Approved) |
|---|---|---|---|---|---|---|
| RiftScarab | 3028 | 826 | 2202 | 12 | 2190 | 75245339398065 |
| GateWraith | 6932 | 2350 | 4582 | 2082 | 2500 | 99324369842657 |
| StoneImp | 5664 | 2265 | 3399 | 900 | 2499 | 96148809130905 |
| RiftHound | 6680 | 2681 | 3999 | 1500 | 2499 | 102776590127790 |
| ShardBat | 6204 | 1998 | 4206 | 1707 | 2499 | 128106144406516 |
| RiftOgre | 7026 | 2788 | 4238 | 238 | 4000 | 116648033233046 |
| GateKnight | 7592 | 3427 | 4165 | 165 | 4000 | 109446873726396 |
| RiftWarden | 9244 | 3967 | 5277 | 68 | 5209 | 131505191257791 |

Before the cull the shipped counts were 3028 / 3500 / 3500 / 3200 / 3000 / 5500 / 5500 / 9244 (old ids in git history of `EnemyAssets`). Total 52,370 -> 25,396 tris (-52%): hidden-face removal 20,302, decimation 6,672.
Verification: `tools/enemies/w1/compare_angles.py` renders original vs result from 8 angles (front, right, back, left, 3/4, top, bottom, low rear) at the first and the
middle walk frame; `diff_angles.py` counts differing object pixels (>24/255): mean 0.6-4.2 %, worst single view 5.7 % (Wraith, side; shading of the decimated facets),
contact sheets `snapshots/revamp/w1_enemies_cull_compare_<ID>.png` (top row original, bottom result) show no holes or missing parts. Closeup in Studio:
`snapshots/revamp/w1_enemies_all8_final_models_closeup.jpg`. The Blender "flipped components" counter reads > 0 after the cull only because cut-open shells have no
signed volume: normals were fixed before the cull.
Old pass-1 ids (still in the group, unused): 78792832322008, 126406508612218, 122882167082135, 118163151534848, 103180391627707, 122796000317028, 90534970469910, 110889369721434.

Export rules (verified): FBX, `apply_unit_scale=True`, `FBX_SCALE_UNITS`, `global_scale=1`, `-Z` forward, `Y` up, rest pose, no animation,
selected mesh + armature (`temp_override`). Blender (x,y,z) becomes Roblox (-x,z,y). The importer gives one skinned MeshPart + Bones.

## Walk

Baked from the Blender action into `src/client/Controllers/BossWalkData/<Name>.luau` (same format as the bosses). Roblox `Bone.Transform` =
Blender `matrix_basis` conjugated by diag(-1,1,-1): translation (x,y,z) -> (-x,y,-z), quaternion (x,y,z,w) -> (-x,y,-z,w) (checked numerically).
Stride = server speed x cycle seconds (Cycle in `EnemyAssets`): Scarab 1.0 s, Wraith 1.2, Imp 1.0, Hound 0.6, Bat 0.5, Ogre 1.3, Knight 1.3, Warden 1.5.

## Wiring

- `src/shared/EnemyAssets.luau`: registry (asset id, colour map id, variant, cycle).
- `src/server/Services/EnemyModelService.luau`: loads each asset at start into `ReplicatedStorage.EnemyModels` (InsertService, 4 retries). The
  SurfaceAppearance is dropped and the colour map set as `MeshPart.TextureID` instead (Studio's PBR TexturePack upload for it fails). `Texture` is the owner's PNG uploaded directly (see Brightness).
  A look whose model has not loaded keeps the role's old model.
- `EnemyRig.resolve/New`: uses the variant's own walk clip and its Bones. `BossWalk.Data` has the 8 new tables.
- Sizes: `Worlds.TargetHeight` per role (Grunt 4.0, Runner 3.2, Brute 6.0, Boss 10.4 studs, board cell = 6): a look with its own model is scaled to `TargetHeight[role] / measured Height` times its optional fine-tune `Scale` (default 1, spec keeps own-model fine-tunes within 0.9-1.1), so every world's fast < normal < elite < boss. Models that fall back to the old role model keep height x `Scale`. Lineup: `snapshots/revamp/w1_enemies_size_lineup.png`; spec in `tests/luau/enemy_w1.spec.luau`.
- Extras: `Effects/EnemyFx.luau` + data table `Effects/EnemyFxData.luau` (per variant id: ambient motes, ground shadow). EnemyView calls Attach (after the
  pop-in), Hit (landed shot: 0.09 s Neon flash, at most every 0.3 s), Step, Remove (0.35 s fade instead of a cut). Reduced motion keeps only the shadow.
- Spec: `tests/luau/enemy_w1.spec.luau`.

## Brightness: root cause (2026-12-15)

The enemies looked bright saturated purple in Studio but deep dark in Blender. Tested one variable at a time on clones in the game: `MeshPart.Color` has no effect on
a MeshPart with a TextureID (1, 0.5, 0.25, 0.1 identical), Material/Reflectance were default SmoothPlastic/0, Lighting.Brightness 3 -> 1 and ColorCorrection+Bloom off
changed the look only slightly, untextured grey rendered at its own value (lighting is neutral). The cause is the **texture asset itself**: reading the Image the
FBX importer made (`EnemyAssets.Texture`, e.g. 102548069646734) with an EditableImage gives pixels about 1.6-1.8x brighter than the owner's PNG (pixel (100,100):
99,52,132 in the PNG vs 162,85,216 in the asset; mean 121,107,162 vs 77,73,107). The same PNG uploaded directly as an Image asset reads back identical (99,52,132) and renders
dark. Fix: upload each `<ID>_Color.png` directly (group 33284082, `EnemyTex_<Name>`) and point `Texture` at it (no texture file changed, no code compensation).
New Texture ids: Scarab 87054786788184, Wraith 78044592457936, Imp 95127923805706, Hound 94085570262687, Bat 99240906540077, Ogre 95554129789977,
Knight 105227353902053, Warden 112128343542085. Captures: before `snapshots/revamp/w1_enemies_before_bright_fixed_ref.jpg` (and the old `row_a_staged`), old vs new on
all 8 `w1_enemies_before_vs_after_fixed.jpg` (top old, bottom new), after `w1_enemies_all8_fixed.jpg`, cracks still read bright cyan against the dark body.

## Verified in Studio (game instance)

Stage and live Solo match, World 1 stage 1: textures show, models upright and facing along the lane, walk poses move the limbs (imp in 4 phases:
`snapshots/revamp/w1_enemies_walk_imp_phases.jpg`; all 8 staged: `w1_enemies_row_a_staged.jpg`, `w1_enemies_row_b_staged.jpg`; in a match:
`w1_enemies_match_lane.jpg`, `w1_enemies_match_fx.jpg`). Console clean of new errors.

## Open

- Warden uses the GoblinKing ability: its ability poses name the old rig's joints and do not play on the new bones (it just walks).
- Glow Neon on eyes/cracks not done (texture-painted); sizes are first guesses from one camera, tune `Scale` in Worlds.
- Death fade and hit flash were tested on a cloned live enemy, not on a real kill.
- Not tested: phone framerate with a full wave, Co-op/Duel layouts, Bone.Transform translations under ScaleTo (rotations dominate).
