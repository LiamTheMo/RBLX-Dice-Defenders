# Dice body animation

`src/client/Controllers/Effects/Dice/DiceBodyAnim.luau` moves the die's MeshParts under `anchor.Visuals` using the idle, fire and cast tracks. All 64 dice use this shared player. `FxAnimPlayer` still controls pooled effect meshes, including Twin Void's orbiting spheres. `OrnamentPlayer` owns floating ornaments.

## Behaviour
- `<Id>_idle` loops with a random phase per die (a board does not breathe in sync). `<Id>_fire` plays on each shot, `<Id>_cast` on a Tap / ultimate cast. C01 uses key prefix `C01B` (`CLIP_ID`), because `ClipData/C01` holds other clips (crack, chips) that stay as they are.
- Pose is always `anchor.CFrame * offset * rest`: the rest pose (position / rotation / size) of every mesh is cached once, normalised by the anchor edge, so it never drifts and follows `PivotTo` (drag) and `ScaleTo` (merge shrink). Squash / stretch scales mesh positions and sizes per anchor axis. Meshes arrive after `Visuals.Apply`, so the loop captures them as soon as they exist and re-captures when the `Visuals` folder is replaced (tier swap).
- Kick over idle: the idle is weighted `1 - 0.7 * w`, the kick is added (positions add, scales multiply, rotations multiply), `w` ramps in 0.03 s and out 0.08 s. A new shot is ignored until half of the running kick is done (no pop back to the start in rapid fire); a cast always replaces a recoil.
- One shared Heartbeat, connected only while a die is attached. Per die: update interval 1/60 s (Full) or 1/30 (Low), a third of that beyond 70 studs, frozen beyond 160. `BulkMoveTo` moves all meshes of a die at once. Anchors that leave the game are reaped by the loop.
- Quality: Full amp 1; Low (phone) amp 0.7 at 30 Hz; Reduced motion (either flag): no idle, kicks at amp 0.4; the meshes are put back on the exact rest pose when idle stops. Mode is re-read every 2 s from `Quality.current`; `SetQuality` forces it.
- `DiceOverhaul.Routes(id)` enables body animation for the 17 dice with overhauled models and the 47 using their original models. Disabling the overhaul disables body animation.

## Hooks
- `Visuals.Apply`: `DiceBodyAnim.Attach(anchor, typeId)` right after the `Visuals` folder is created (two lines + require).
- `DiceWiring` calls `body.Fire(part)` on recoil and `body.Cast(part)` on a move marker. Motion uses local die axes. Projectiles and beams follow the target independently.
- API: `Attach`, `Detach`, `Fire`, `Cast`, `SetQuality`, `Has`, `Count`, `Clear`; pure: `mode`, `weight`, `compose`, `poseAt`, `interval`, `axisScale`.

## Generated tracks for the 47 original models

`BodyClips.luau` defines a motion style, loop period, lean, twist and reach for each die. Each set is sampled once on first use and cached. The idle loops through 24 frames with no mesh resizing. Fire uses 9 frames and cast uses 17. Rarity controls the lift, compression and cast duration. Echo Fist adds a second forward strike at 350 ms to match its delayed damage.

## Baked tracks for the 17 overhauled models
The generator rewrites only `tracks.die` of `<Id>_<Name>/vfx/anim/{idle,fire,cast}.json` under `Assets/Models/Dice/_overhaul_v3/W1` (durations / markers / `orn` kept; before, every die idle track was all zeros); C01 writes `C01B_Manacite`. Then `python tools/gen_dice_vfx_clips.py --die <Id> --src Assets/Models/Dice/_overhaul_v3 --all` (all 17 dice incl. `--die C01B`), `--check` verifies. The bottom of the die stays on the pad (squash re-centres y).

| Rarity | Idle | Fire | Cast |
|---|---|---|---|
| Common (C01-C05) | lift bob 0.05 | squash 5 %, hop 0.05 | rise 0.14, pulse 4 % |
| Rare (R01-R04) | bob 0.07 + roll sway 1.2 deg | 6 %, 0.06 | 0.18, 5 % |
| Epic (E01-E03) | bob 0.07 + breathing 2.5 % | 7 %, 0.07 | 0.22, 7 % |
| Legendary (L01, L02) | slow float 0.13 + tilt 2 deg | 8 %, 0.09 | 0.30, 8 %, twist 5 deg |
| Mythic (M01) | float 0.15 + pulse 3 % + tilt 2.4 + yaw 2.5 | 9 %, 0.10 | 0.36, 10 %, twist 7 |
| Secret (S03, S04) | float 0.16 + pulse 3.5 % + tilt 2.6 + yaw 3 | 10 %, 0.11 | 0.40, 11 %, twist 8 |

Studs are for the 4-stud die (scaled by size / 4). Pitch 6, cube 4: worst lift about 0.62 stud and scale 1.11, so no neighbour is reached; the lift is away from the pad and the pips are on the top face.

## Verification and limits
- `tests/luau/dicebodyanim.spec.luau` checks 64 dice × 3 clips for motion, validity and bounds of 0.7 stud, 12 degrees and scale 0.85–1.15. It also covers loop closure, return to the rest pose, blending, drift, quality settings and distance limits.
- Studio (main place, Edit mode, nothing saved): a mock die probed through the real module: idle, fire, cast, anchor moved, Reduced settles at 0, removal reaps (`Assets/Models/Dice/_overhaul_v3/boards/studio/body_anim_edit_probe.txt`). A subsequent Play test on the real Stage 1 board cleared all 10 waves with the model and effect changes active. A live-client smoke test resolved and cancelled the 1,019 visual beats. Still outstanding: measured animation poses on the real models, phone profiles, ally boards and merge shrink on a posed die.
- Risk: dice with very many MeshParts cost one `BulkMoveTo` per die per frame (Low 30 Hz); watch the MicroProfiler on a full 30-die board. Mesh rotation under non-uniform squash is approximated per axis (exact for axis-aligned parts).
