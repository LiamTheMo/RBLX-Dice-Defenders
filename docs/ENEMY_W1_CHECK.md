# World 1 (Rift Dungeon) enemy models: check, optimisation, wiring

Source: `Assets/Models/Enemies/_v2/<ID>/` (owner's hand-modelled Blender files, never edited). Work copies, renders, walk data and FBX
live in `<ID>/optimized/` (gitignored). Pipeline scripts: `tools/enemies/w1/` (`check.py`, `w1lib.py`, `gen_walk_luau.py`).
W1B2 Umbral Sovereign had only a colour texture (no mesh, rig or action) and was skipped; its slot now holds the Mage Orc (below).

Update 2026-12-16: **W1B3 Crimson Knight** (owner model, replaces the Gate Hydra slot): `Assets/Models/Enemies/_v2/W1B3_CrimsonKnight/`, 4318 tris (under the 7000 boss budget: no cull or decimation, so no hole risk), 25 bones, one mesh, 2345 verts, rigid weights (226 two-bone), 2048x2048 colour map, walk `W1B3_CrimsonKnight_Walk` 36 frames at 30 fps (loop frame dropped), height 9.05 m (scaled to the 10.4-stud boss target). Pipeline: `w1lib.process` (now also drops the `Sweep` floor plane), `gen_walk_luau.py CrimsonKnight`. Uploaded (group 33284082): Model 80286772210025 (`Enemy_CrimsonKnight`), colour map PNG direct as Image 74853703776076 (`EnemyTex_CrimsonKnight`), portraits 71800775554211 (256) and 94628078387814 (64). Cycle 1.5 s (walk stride 3.001). Eyes are painted in the texture. Not run in Studio.

Update 2026-12-16 (2): **W1B1 King Ant** (owner King Ant model, replaces the Rift Warden: the old `RiftWarden` template, walk data and registry row are gone) and **W1B2 Mage Orc** (owner Mage Orc model, replaces the unbuilt Umbral Sovereign slot), same pipeline as the Crimson Knight (`w1lib.process`, `gen_walk_luau.py KingAnt MageOrc`).
- King Ant (`W1B1_KingAnt/`): 4154 tris (3786 body + 368 wings; under the 7000 boss budget: no cull, no decimation), 32 bones, rigid weights, walk 40 frames at 30 fps (loop frame dropped), height 9.04 m, arm span 5.5 m. The owner file has TWO meshes (`KingAnt` body, `Obsidian Chitin` 2048 map; `KingAnt_Wings`, four thin wing shells, `Glasswing`, a 512x1024 RGBA map with real alpha 27 to 156). 2026-12-16 (3) correction: the wings are a SEPARATE skinned MeshPart. The earlier joined atlas (`KingAnt_Atlas.png`) baked the wing alpha over an opaque dark lilac, so the wings were an opaque dark sheet that read fully black in the dark lit scene, and the atlas Image was still in moderation review when uploaded (an unreviewed image can render black too); both causes are gone. `tools/enemies/w1/split_kingant.py` exports `Enemy_KingAnt_Body.fbx` (3786 tris) and `Enemy_KingAnt_Wings.fbx` (368 tris), same armature and origin. `EnemyAssets.KingAnt.Wings = { AssetId, Texture, Transparency }` -> `EnemyModelService.AddWings` adds a `Wings` MeshPart (own TextureID = the owner's `W1B1_KingAnt_Wings.png` uploaded directly with its alpha, Transparency 0.3, light colour); `EnemyRig` drives the bones of both meshes by name (`rig.twins`). Uploaded (group 33284082): body Model 137643890858936, wings Model 86180237132791, body colour Image 91064606827465 (`EnemyTex_KingAnt_Body`, the unchanged colour PNG), wings Image 110737495709968 (`EnemyTex_KingAnt_Wings`). Superseded: Model 98075049466171, atlas 129800268932105. Not run in Studio (only the owner's main place was open). Wings fold at the sides in the walk and stay inside the arm span, so the boss is 10.5 studs wide at the 17-stud boss height (Scale 1).
- Mage Orc (`W1B2_MageOrc/`): 5552 tris, 28 bones, one mesh, 2048 colour map (the owner's PNG uploaded directly), walk 44 frames at 30 fps, height 8.9 m, width 6.0 m (horn and bone shoulder); 2 inverted shells fixed by `fix_flipped`. At the 17-stud boss height it is about 11.4 studs wide (the 0.92 width fudge was removed 2026-12-16: bosses may overlap neighbouring lanes).
- Both: cycle 1.5 s (walk stride 3.001). Uploaded (group 33284082): King Ant Model 98075049466171 (`Enemy_KingAnt`), atlas Image 129800268932105 (`EnemyTex_KingAnt`), portraits 76731164124186 (256) and 109786858433887 (64); Mage Orc Model 86622263742624 (`Enemy_MageOrc`), colour map Image 128130703184593 (`EnemyTex_MageOrc`), portraits 95538982543516 (256) and 120237694916450 (64). Portraits cropped from the owners' `_Preview.png` into `Assets/UI/icons/portraits` (+ `small`). Not run in Studio; the images were still in moderation review when uploaded (models Approved).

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
- Sizes: `Worlds.TargetHeight` per role (Grunt 4.0, Runner 3.2, Brute 6.0, Boss 52 studs (was 10.4 until 2026-12-16: the owner wanted much bigger bosses), board cell = 6): a look with its own model is scaled to `TargetHeight[role] / measured Height` times its optional fine-tune `Scale` (default 1, spec keeps own-model fine-tunes within 0.9-1.1), so every world's fast < normal < elite < boss. Models that fall back to the old role model keep height x `Scale`. Lineup: `snapshots/revamp/w1_enemies_size_lineup.png`; spec in `tests/luau/enemy_w1.spec.luau`.
- Extras: `Effects/EnemyFx.luau` + data table `Effects/EnemyFxData.luau` (per variant id: ambient motes, ground shadow). EnemyView calls Attach (after the
  pop-in) and Remove (0.35 s fade instead of a cut). The Neon hit flash was removed 2026-12-23: it made the white 52-stud bosses flash. Reduced motion keeps only the shadow.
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

## Boss darkness (2026-12-16)

Cause: the **textures**, not lighting or code. Colour-map mean luma (0-255): King Ant 26.6, Mage Orc 55.8, Crimson Knight 49.1 (King Ant p99 only 76), against a neutral lit scene (see Brightness above: MeshPart.Color ignored, lighting neutral; no boss tint/material code found). The owner PNGs are simply very dark and bosses fill 52 studs of screen, so it shows.
Fix: `<Name>_ColorBright.png` (originals kept), linear-light gain fading out for bright pixels (eyes/cracks kept), hue-preserving clamp, to mean luma 72 / 90 / 90 (gains 6.1 / 2.9 / 4.9; tool: scratch script). Uploaded directly to group 33284082 (Approved): King Ant 72741194641709 (was 91064606827465), Mage Orc 105803514657745 (was 128130703184593), Crimson Knight 97362348506657 (was 74853703776076). Not verified in Studio.

## New hand-modelled roster (2026-12-18)

World 1 now has twelve looks (three per role); World 4 uses Flower Curse for W4B1, preserving its existing gameplay kit. The three existing World 1 bosses are unchanged. Source blends and textures are preserved; `tools/enemies/w1/prepare_new_models.py` exports working FBX and baked walk JSON to each source directory's `optimized/` folder. The source geometry is preserved rather than decimated, pending visual/performance tuning.

| Look | Model asset | Colour image | Tris |
|---|---:|---:|---:|
| W1N1 Ant | 86957775141446 | 125199106560041 | 2512 |
| W1N2 Orc | 121095255501165 | 117614256809254 | 6814 |
| W1N3 Knight | 72073114789118 | 131013063148843 | 3536 |
| W1F1 Scout Ant | 112018575788762 | 82819495035468 | 2636 |
| W1F2 Goblin | 90952805121230 | 85407007549081 | 3428 |
| W1F3 Mage | 109233048748545 | 136791905595034 | 4162 |
| W1E1 Queen Ant | 107082023805659 | 106858553127454 | 2688 |
| W1E2 High Orc | 109754805218814 | 95051255865842 | 6576 |
| W1E3 Heavy Knight | 93206433698321 | 123036420887768 | 4208 |
| W4B1 Flower Curse | 75245383883713 | 138924480059964 | 9090 |

Scout Ant wings: model 135035461470778 and texture 92362783317406. Flower Curse portrait: 128376729813460. All 23 uploads approved by Roblox for group 33284082. Studio InsertService loaded the eleven skinned model assets into temporary unparented containers; each had exactly one MeshPart and valid bones. Live match visuals, texture brightness, wing alignment/alpha, and crowd performance still need playtesting. Several models exceed the old project-specific performance targets (but not the platform mesh limit).

