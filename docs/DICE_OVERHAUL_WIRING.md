# Dice overhaul: in-game wiring (17 World 1 dice)

Dice: C01-C05, R01-R04, E01-E03, L01, L02, M01, S03, S04. Owner of `DiceWiring.luau`: the integrator. Gameplay rules are untouched.

## The flag (fallback)

`src/shared/DiceOverhaul.luau`: `Enabled = true` and the frozen `Dice` set. `Active(id)` gates everything: server model load, client ornament, wiring routes. Set `Enabled = false` (or remove one id from `Dice`) and that die uses the old `DiceAssets` rows, old profile path and old hooks. The old rows were never deleted. Regenerate asset ids with `python tools/build_dice_overhaul.py` (`--check` verifies); input is `Assets/Models/Dice/_overhaul_v3/uploads.json`; output `src/shared/DiceOverhaulAssets.luau` (`Models[id]` 7 tier ids, `Colors[id][tier]`, `Orn[id]`, `OrnColors[id]`).

## Models and ornaments

- `DiceModelService` (server) loads `DiceOverhaul.Models(id) or legacy`, repaints by part-name suffix with `DiceOverhaul.Colors(id)`, and loads `<Id>_orn` (8th job, last) with `OrnColors`. OrnGlow is Neon from Epic up.
- `Visuals.Apply` (client) attaches the ornament after the model (`attachOrnament`): `OrnamentPlayer` provides bob / spin / sway / recoil / cast / glow from `OrnamentData`. If `<Id>_orn` has not replicated yet it waits up to 60 s and attaches only if the visuals are still on that anchor.
- `OrnamentPlayer` glow matching also accepts imported names `*_orn_OrnGlow`.
- O-030: no die has a floating charm now (`DiceOverhaul.Charm` is empty; docs/DICE_CHARMS.md); `Orn()` and `Visuals` skip them.

## Beats

- `DiceMoves.luau` (pure data): `MAP[id][moveId]` = steps `{idx, at, ms, loop, boss, glow, from}` pointing at `profile.beats.ability[idx]`. `at`: die, tgt, tgtc, tgtonly, second, ground, each, lane, centre. `EACH_MAX = 6`, `EACH_GAP_MS = 30`. `TOP_FRAME = {C04, C05}` (their profiles are authored on the die top, all others on the die centre). `SKIPPED` lists beats deliberately not played.
- `DiceMovePlayer.luau`: runs the steps for one server `Mv = "<Die>.<move>"` marker; dedupes the same marker within 0.05 s; per-victim plays use `dieKey .. "#" .. i` so the 0.7 s throttle does not eat them; casts the ornament and optionally holds its glow.
- `DiceWiring.marker` routes an `Mv` marker to the player when the die is overhaul and its profile has `moveBeats`; returning true skips the old `Projectiles.Marker`. Old per-hit extras, R04 `Vo`, C04 fork, C05 reticle, R02 Payout and E01 `CopiedCell` are skipped for overhaul dice. Idle / summon use the die-centre frame (`frameCf`), Merge lowers the cf by size / 2 for centre-frame dice. `Shot` kicks the ornament recoil.

## Loop beats

Every `ability` beat with `loop = true` has a step `loop = seconds` (spec checks both ways). The play gets `ctx.holdS = seconds` (Dice clamps at 35 s) and the cancel is registered: on an enemy via `setStatus(part, "mv<idx>:<id>", cancel, endsAt)` (cleared on enemy death / `Clear`), on the die via `holdAttach` (dropped when the die is sold or merged). A new cast with the same key replaces the old one.

## S04 oath blades

`OathBlades.luau`: up to 8 neon blades behind the helm, count from marker `Mt.oath`; `oathedge` pulses "edge", `crimsonvow` pulses "vow", goes dark, then re-forms for the remaining oaths 0.4 s later. One shared Heartbeat, reaped when the anchor leaves. `SetQuality(isLow, reduced)` exists but is not yet called from anywhere (open).

## Idle budget

`Dice/init.luau`: `IDLE_CAP = 150`, `IDLE_CAP_LOW = 75` live idle particles across the board. An idle beat over budget plays with emitters dropped; the claim is released on cancel.

## Rulings

1. C01 ability index 1 is now splash_charge; the old bonus badge from `rec.Vs` is dropped (`C01.bonusText` stays unused).
2. Manacite clip key collision: moot. `ClipData/C01` keys are identical to HEAD, the new profile never references clip keys. Kept as is.
3. Clips are not played: `FxAnimPlayer` only drives pooled neon MeshParts, it cannot animate the real die or ornament. `OrnamentPlayer` covers ornament motion; baked die-track recoil is skipped (O-005).
4. `L01.brood_drop` skipped (the marker carries no cells).
5. `E01.extract` is not replayed at the picked die.
6. `M01.contagion` step 2 plays only if the fallen enemy still exists; the comet targets `Ids[1]`.
7. R02 Payout disabled for the overhaul (bounty beats replace it).
8. `Wiring.Handles` (old cue deferral) unchanged.
9. Four W1 sprite specs asserted "no upload yet"; changed to "is uploaded".

## Edge cases handled

Destroyed anchors and vanished targets draw nothing; duplicate markers; sold / merged dice forget their slots (`dropKey`); ally boards go through the same `Board` path with their own keys; `Clear` drops every loop and the player state.

## Studio verification checklist (not done)

1. FBX centering: does `Visuals` (uses `part.Position * scale`) leave each tier's body centred on the pad? Sample C02 T1: body at origin, ornament parts at (2.1, 0, 1.7) on the die.
2. Ornament pivot, hover points, glow part matching on all 16.
3. att_offset frame: centre vs top, all 17 (C04 / C05 top).
4. Front / lane directions: R01, R03, R04, C05; enemy-anchored offsets.
5. Loop stops: sell the die, kill the enemy, end the wave mid-loop (R01 exam, R04 glare, E01 extract, L01 apex, S03 muster, S04 challenge, C02 rush).
6. S04 blade placement and the vow dark / re-form.
7. Low quality, phone (844x390), reduced motion: idle counts <= 75 Low, <= 150 normal on 15 dice.
8. Ally board effects; merge lowering; duplicate markers; flag-off fallback (`Enabled = false`).
9. Console: many `ContentId ... No asset content representation` warnings exist for ids not in `src`; find the owner before ruling them out.
