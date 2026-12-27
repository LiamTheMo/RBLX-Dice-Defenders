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

S04, S05, S06 and S07 have a film each: [DROP_CUTSCENES.md](DROP_CUTSCENES.md). Their props (`JAG`, `CTY`, `OAT`, `YOT`, `MOH`) have their ids in `Play/DropFilms/Meshes.luau`, not in `PropMeshes`.

## Old looks

The effects before this change are saved in `Assets/Models/Dice/_removed/pre_props_2026-12-22` (profiles, clips, builders, specs),
including L08 Mahuragu and R04 Direfang. Nothing in the game uses them.

## Where a beat plays

`Effects/Dice/DiceMoves.luau` says where each ability beat of a move shows; its header lists every place. The rules, checked for every die by `tests/luau/ability_spots.spec.luau`:

- Every enemy a move damaged gets an effect on it (`victims`), capped at 6 to 8.
- A blow that comes down from above falls on the enemies, not on the middle of the road (the Tonkuma hammers did).
- The damage number and the health bar move when the blow lands (`DiceMoves.impact`, or the step marked `hit`), and each chained enemy shows its own number.

## Ability texts

- `Effects/AbilityText.luau` writes one line for a merge, an ultimate or a proc: `2.7K DAMAGE · 7 HIT · POISON 5s`. The amounts come from the server's record, the rest from the move's own data.
- A merge or ultimate with nobody on the road says `NO ENEMIES TO HIT`. A proc whose target was already gone says nothing.
- Procs show only over your own dice: 2.5 s apart per ability, 8 s for the very same words.
- `Effects/MergeCallout.luau` draws it. The player can turn all of it off: Settings, Gameplay, Ability Texts (`abilityTexts`).
- Studio's `screen_capture` does not draw these (`AlwaysOnTop`); set it to false to photograph one.

## Merge abilities, bonds and Joker copies

- The `MRG` pack (`tools/dice_props/MRG.py`) holds the shared props of the merge abilities.
- `Effects/PropShow.luau` plays a short prop scene outside a die profile. `BondFx` (two bonded dice link), `DuoMergeFx` (Co-op) and the Joker copy in `BoardView` use it.
