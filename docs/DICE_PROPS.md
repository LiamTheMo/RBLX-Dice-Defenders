# Dice visuals: modelled props (all 77 dice, 2026-12-25)

Every die's idle, summon, merge, shot, hit and abilities are built from its own small textured meshes plus a few particles in
its colours. M05 and M06 were first and keep hand-timed clips (`ClipData/M05`, `M06`); the others use the builder below.

| Part | Where |
|---|---|
| Mockups | `Assets/Models/Dice/_overhaul_v3/**/vfx_concept*.png` (Rare and Common: one sheet per three dice) |
| Meshes | `tools/dice_props/<ID>.py` with `kit.py`; run `blender -b --factory-startup -P tools/gen_dice_props.py -- <IDs>` |
| Export | `Assets/Models/Dice/_props/<first ID>.fbx`, uploaded to group 33284082 |
| Mesh ids | `Effects/Dice/PropMeshes.luau`, written by `python tools/dice_props/ids.py "Name=123 ..."` |
| Motion | `Effects/Dice/PropMotion.luau` (keys, hover, pair, pop, rise, slam, spread, swing, pull, shot) |
| Die | `Effects/Dice/Profiles/<ID>.luau`, one `PropBuild.die({ ... })`; the format is documented at the top of `PropBuild.luau` |

## Rules

- The match camera is on +Z looking down at about 50 degrees. Flat props need a positive `lean` (about 0.75) or they show their edge.
- Blender (x, y, z) becomes Roblox (-x, z, y); the front is -Y in Blender.
- Every prop follows its own anchor: `ground` props stay on the floor while the others of the same beat hang at body height.
- `hover` never fades: use it only in idles and other loops.
- Layer and role caps per rarity are in `DiceVfxLogic`. A flight keeps its glow emitter first, so a shot stays visible when all
  `FxAnimPlayer.MAX_CLIPS` (48) clip slots are taken.
- The S04 oath blades (`OathBlades.luau`) use the same sword mesh, `SangSword`.
- The palette texture grows with `RAMPS` in `kit.py`: after adding a colour, upload `palette.png` again and set the new id in `ids.py`.
- The bosses use the same kit ([BOSS_VFX](BOSS_VFX.md) section 2).
- Checks: `tests/luau/dicevfx_props.spec.luau`.

## Cutscenes of the drop-only Secrets

`Play/RaidDropShow` plays S04, S05, S06 and S07 from data: `RaidDropData` (cast, acts, camera shots, set pieces, lamps, giant shadow) and `RaidDropSet` (places the pieces). Set pieces are the props of the dice and bosses plus the `Sho*` set (`tools/dice_props/SHO.py`). Storyboards came first, one per die. To watch one in Play: `RaidDropShow.Play("S04")` after about 45 s, when the map has loaded.

## Old looks

The effects before this change are saved in `Assets/Models/Dice/_removed/pre_props_2026-12-22` (profiles, clips, builders, specs),
including L08 Arbiter and R04 Direfang. Nothing in the game uses them.
