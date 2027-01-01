# Dice visuals: modelled props (all 92 dice, 2026-12-30)

Every die's idle, summon, merge, shot, hit and abilities are built from its own small textured meshes plus a few particles in
its colours. M05 and M06 were first and keep hand-timed clips (`ClipData/M05`, `M06`); the others use the builder below.

| Part | Where |
|---|---|
| Mockups | `Assets/Models/Dice/_overhaul_v3/**/vfx_concept*.png` (Rare and Common: one sheet per three dice); Legends of Uruk: `_overhaul_v3/uruk/`. The mockup comes before the build, and the build is compared with it |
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
- The palette texture grows with `RAMPS` in `kit.py`; rows are only ever added at the end. After adding one: `python tools/dice_props/palette.py`, upload the image, then
  `python tools/dice_props/ids.py palette <image id>` and `python tools/film/meshes.py`. The id in use is 101372798979665.
- One tube or face takes its colours from one row. `Color` does not tint a textured mesh: a new colour is a new row, or a mesh of its own.
- Give `ids.py` the names of every mesh of each pack you changed in one call.
- Shapes the Legends of Uruk dice, bosses and films share (bricks, walls, gates, wings, beasts, the ox, silk, cloth, peaks) are in `tools/dice_props/uruk.py`.
- The bosses use the same kit ([BOSS_VFX](BOSS_VFX.md) section 2).
- Model closed solids. An open surface shows only one side in Roblox and vanishes when it turns; where a thin sheet is wanted, set `DoubleSided`.
- The engine draws a mesh for the first time only after it was on screen for a while, so the first shot of a fight came without its props.
  `FxLib` puts every mesh of a pack in front of the camera as a nearly invisible dot for 30 s, once, as soon as the pack is used (`prime`).
- An idle hangs on the die's body, measured from where the die rests on its cell (`restAt` in `BoardView`), so it also fits a die on a turning board.
- Checks: `tests/luau/dicevfx_props.spec.luau`.

## Cutscenes of the drop-only Secrets

S04 to S11 have a film each: [DROP_CUTSCENES.md](DROP_CUTSCENES.md). S02 and S03, the two Secrets of the banner, have one too. Their props (`CTY`, `JAG` for S02, `OAT`, `MOH`, `THR`, `URK`, `GTE`, `CLY`, `KUR`, `VLC` for S06, `VOW` for S05, `KNL` for S03) and the star of Ashtara's roll (`AST`) have their ids in `Play/DropFilms/Meshes.luau`, not in `PropMeshes`.

## Old looks

The effects before this change are saved in `Assets/Models/Dice/_removed/pre_props_2026-12-22` (profiles, clips, builders, specs),
including L08 Mahuragu and R04 Direfang. Nothing in the game uses them.

## Where a beat plays

`Effects/Dice/DiceMoves.luau` says where each ability beat of a move shows; its header lists every place. The rules, checked for every die by `tests/luau/ability_spots.spec.luau`:

- Every enemy a move damaged gets an effect on it (`victims`), capped at 6 to 8.
- A big effect that has a direction (a stampede, a wall, a wave) carries `along = true`: it turns so that it runs down the row the enemies stand in, also where the road bends.
- A blow that comes down from above falls on the enemies, not on the middle of the road (the Tonkuma hammers did).
- The damage number and the health bar move when the blow lands (`DiceMoves.impact`, or the step marked `hit`), and each chained enemy shows its own number.

## Ability texts

- `Effects/AbilityText.luau` turns a merge, an ultimate or a proc into chips: an icon and a short value (`1.2M`, `1.2s`, `+25%`). A merge and an ultimate say two things at most, a proc one. The amounts come from the server's record, the rest from the move's own data; `AbilityText.Look` holds each chip's icon and colour.
- A merge or ultimate with nobody on the road says `NO TARGET`. A proc whose target was already gone says nothing.
- Procs show only over your own dice: 4 s apart per ability, 10 s for the very same words, 0.8 s between any two.
- `Effects/MergeCallout.luau` draws it on a dark plate. The player can turn all of it off: Settings, Gameplay, Ability Texts (`abilityTexts`).
- `Effects/DamageText.luau` draws the numbers on the enemies: white for a hit, orange for an ability, gold with a `!` for a crit.
- Studio's `screen_capture` does not draw these (`AlwaysOnTop`); set it to false to photograph one.

## Merge abilities, bonds and Joker copies

- The `MRG` pack (`tools/dice_props/MRG.py`) holds the shared props of the merge abilities.
- The `STK` pack (`tools/dice_props/STK.py`) holds the giant die, its shards and the rings of the Merge Streak (`Effects/StreakFx`).
- `Effects/PropShow.luau` plays a short prop scene outside a die profile. `BondFx` (two bonded dice link), `DuoMergeFx` (Co-op) and the Joker copy in `BoardView` use it.
