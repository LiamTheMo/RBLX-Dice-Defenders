# Dice overhaul: Studio verification log (2026-12-17)

Main place, Rojo-synced (checked: DiceWiring Source length equals disk). Stage = a temporary client LocalScript in PlayerScripts (removed by Play stop) that fires synthetic `NetClient.State` snapshots (Board) and synthetic `NetClient.Enemies` batches (S spawn, F Id=0 `Mv` markers) through the game's real client path. Nothing saved, nothing left in the place.

## Defects fixed

| Where | Before | After |
|---|---|---|
| `DiceWiring.luau` `moveEnv()` | `holdAttach` was a `local function` declared ~40 lines after `moveEnv`, so `env.holdAttach` was a nil global: every die-attached loop beat (C02.rush, R03.frenzy, E01.extract, L01.apex, S03.muster, ... any `loop` step with no enemy part) threw `DiceMovePlayer:93 attempt to call a nil value` | forward-declared `local holdAttach` before `moveEnv`, definition now assigns it; full 85-move sweep (every `DiceMoves.MAP` move of the 17 dice) runs with 0 errors |

## Results

- Camera side: proven -Y (see DICE_OVERHAUL_ORNAMENTS.md).
- Model + ornament: all 17 dice render at tiers 1,3,5,6,7 with the same cube size, centred on the pad, pips readable, colours as built, floating ornaments on the rear/upper side; no neighbour clipping seen at board scale. Stills: `Assets/Models/Dice/_overhaul_v3/boards/studio/board_*.png`.
- Beats: every move marker plays without a script error. Impact stills are weak (capture lags about 1 s), one sample saved. Loop stops (sell, enemy kill, clear) leave no extra live emitters for the 10 loop moves, but the emitter count barely moves during the loops, so this is weak evidence.
- Not done: phone 844x390, Low quality and Reduced Motion captures; per-die close-ups; flag-off fallback; ally board.
- Console warnings `No asset content representation` (ids 120714222145504, 118838531062001, 71572556959792, 123546988135300, 95232310198749, 118276048495192): all in `Effects/FxTextures.luau` (R01 RankSigil, R04 ThreeEyes, L01 WingRibbon, S04 CrossSwords, M01 DreadMark, CK Chain); sprites uploaded 2026-12-17 and not yet processed/approved by Roblox. Recheck later; they should clear by themselves.

## Grand pass (2026-12-17, serial single Play session, main place)

Stage: a temporary client LocalScript (removed with Play) fires `_stage` State snapshots through the real BoardView / DiceWiring path, blocks the server's own State while it runs, spawns stationary enemies on the top lane and fires Id = 0 `Mv` markers for the 17 dice. Real board camera (Layout.Camera) plus close-up camera positions. Stills: `Assets/Models/Dice/_overhaul_v3/boards/studio/grand/` (`<Id>_idle.png`, `<Id>_sheet.png` before/after, overview sheets, quality / daylight stills).

### Defects fixed

| Where | Before | After |
|---|---|---|
| All 17 profiles, idle + loop beats | idle layers without `hold = true` stopped after their 2 s window; DiceWiring re-ran them only every 30 s | every holdable layer of an idle / loop beat carries `hold = true` (spec `dicevfx_w1_loop_hold.spec.luau`, rate > 0 also required) |
| `DiceVfxLogic.oldLayer` | VelocityPerpendicular / VelocityParallel layers with no speed had zero velocity, so no facing | such layers get speed 0.01 unless one is authored |
| C01 C02 C04 C05 idle | ground ring 5 studs = die footprint, hidden under the die; faint | ring / pool 6.2-6.8 studs, stronger alpha |
| S03 S04 idle | only ground glyphs showed; column / petals / embers / souls invisible against the die | taller, bigger, more opaque column (speed 3.4, size 5), petals / souls 1.2 studs, embers 0.65, glow alpha 0.5: crimson / violet aura now wraps the die |
| L01 L02 M01 idle | dust / ember sprites 0.25-0.3 studs (invisible), flame tongues 0.8-0.9 | 0.65 studs, flames 1.5-1.7, glow alpha 0.5 |

### Observed (after)

- Idle persists across 5 s+ (hold respawn), 15 dice idle = 86 enabled emitters; sold / merged dice return to the baseline 20 (no leak); 5 loop beats (S04.challenge, S03.muster, E01.extract, L02.pyre, M01.terror) live 56 then back to 20 after enemy kill + sell.
- Textures uploaded today (HellPillar, SwarmDisc, SoulWisp ...) failed with "No asset content representation" in a first session and loaded after a restart (Approved/Active, fetch Success): re-check on the first live session.
- Daylight stress (bright floor + ClockTime 13): additive (neon) rings vanish on a white floor; only coins (R02) and a few sprites read. World 1's palace floor is dark so this is not a shipping defect, but World 2 (snow) needs non-additive ground rings.
- Low keeps glyph + glow, Reduced Motion keeps the full idle: both readable.
- Not done: per-move stills for all ~85 moves (capture lags ~1 s, most beats are shorter), 844x390 phone framing (no viewport emulation for the 3D camera).
