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

Inverted shells fixed, then planar dissolve + collapse decimation (UVs preserved), weights cleaned/limited to 4 and normalised.

| model | tris before | tris after | budget | asset id (group 33284082, Approved) | colour map Image id |
|---|---|---|---|---|---|
| RiftScarab | 3028 | 3028 | normal | 78792832322008 | 113378505145098 |
| GateWraith | 6932 | 3500 | normal | 126406508612218 | 97527748899747 |
| StoneImp | 5664 | 3500 | normal | 122882167082135 | 102548069646734 |
| RiftHound | 6680 | 3200 | fast | 118163151534848 | 128301425414327 |
| ShardBat | 6204 | 3000 | fast | 103180391627707 | 128549830082179 |
| RiftOgre | 7026 | 5500 | elite | 122796000317028 | 89345143235310 |
| GateKnight | 7592 | 5500 | elite | 90534970469910 | 114746737800573 |
| RiftWarden | 9244 | 9244 | boss | 110889369721434 | 92824748826444 |

Before/after renders look identical: `snapshots/revamp/w1_enemies_before_after.png`. Uploaded as `Enemy_<Name>`; two test probes remain in
the group (`Enemy_RiftScarab_probe` 104384157998368, `Enemy_RiftScarab_probe2` 91720107902425). Import sizes in Studio match Blender exactly.

Export rules (verified): FBX, `apply_unit_scale=True`, `FBX_SCALE_UNITS`, `global_scale=1`, `-Z` forward, `Y` up, rest pose, no animation,
selected mesh + armature (`temp_override`). Blender (x,y,z) becomes Roblox (-x,z,y). The importer gives one skinned MeshPart + Bones.

## Walk

Baked from the Blender action into `src/client/Controllers/BossWalkData/<Name>.luau` (same format as the bosses). Roblox `Bone.Transform` =
Blender `matrix_basis` conjugated by diag(-1,1,-1): translation (x,y,z) -> (-x,y,-z), quaternion (x,y,z,w) -> (-x,y,-z,w) (checked numerically).
Stride = server speed x cycle seconds (Cycle in `EnemyAssets`): Scarab 1.0 s, Wraith 1.2, Imp 1.0, Hound 0.6, Bat 0.5, Ogre 1.3, Knight 1.3, Warden 1.5.

## Wiring

- `src/shared/EnemyAssets.luau`: registry (asset id, colour map id, variant, cycle).
- `src/server/Services/EnemyModelService.luau`: loads each asset at start into `ReplicatedStorage.EnemyModels` (InsertService, 4 retries). The
  SurfaceAppearance is dropped and the colour map set as `MeshPart.TextureID` instead: Studio's PBR TexturePack upload for it fails and the map did not render.
  A look whose model has not loaded keeps the role's old model.
- `EnemyRig.resolve/New`: uses the variant's own walk clip and its Bones. `BossWalk.Data` has the 8 new tables.
- `src/shared/Worlds.luau` scales: Scarab 0.85, Wraith 0.65, Imp 0.7, Hound 0.6, Bat 0.5, Ogre 0.85, Knight 0.8, Warden 1.2.
- Extras: `Effects/EnemyFx.luau` + data table `Effects/EnemyFxData.luau` (per variant id: ambient motes, ground shadow). EnemyView calls Attach (after the
  pop-in), Hit (landed shot: 0.09 s Neon flash, at most every 0.3 s), Step, Remove (0.35 s fade instead of a cut). Reduced motion keeps only the shadow.
- Spec: `tests/luau/enemy_w1.spec.luau`.

## Verified in Studio (game instance)

Stage and live Solo match, World 1 stage 1: textures show, models upright and facing along the lane, walk poses move the limbs (imp in 4 phases:
`snapshots/revamp/w1_enemies_walk_imp_phases.jpg`; all 8 staged: `w1_enemies_row_a_staged.jpg`, `w1_enemies_row_b_staged.jpg`; in a match:
`w1_enemies_match_lane.jpg`, `w1_enemies_match_fx.jpg`). Console clean of new errors.

## Open

- Warden uses the GoblinKing ability: its ability poses name the old rig's joints and do not play on the new bones (it just walks).
- Glow Neon on eyes/cracks not done (texture-painted); sizes are first guesses from one camera, tune `Scale` in Worlds.
- Death fade and hit flash were tested on a cloned live enemy, not on a real kill.
- Not tested: phone framerate with a full wave, Co-op/Duel layouts, Bone.Transform translations under ScaleTo (rotations dominate).
