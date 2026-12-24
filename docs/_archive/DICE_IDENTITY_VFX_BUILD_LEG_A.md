# LEG_A build: L01 Carapax, L02 Warchant, L03 Lunaris, L04 Dream Rail (2026-12-17)

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](../DICE_PROPS.md). Kept as history.

Spec: `docs/DICE_IDENTITY_VFX.md` (sections for these four). Spec file: `tests/luau/dicevfx_lms_lega.spec.luau`. Sprites: `tools/gen_lms_lega_sprites.py`.
Nothing was verified in Studio (the owner was playtesting): every visual below is headless-validated only.

## Per die

| Die | Idle (steady signature + streams) | Abilities -> beat (kit effect copied) | Ultimate | Stings |
|---|---|---|---|---|
| L01 | jaws: steady MandibleCrescent crown above/front, DevourOrb inward funnel (5/s), ShellScales seam glint, gold halo, dust. 3 roles, live ~13 | existing 11 beats kept: dive [1] (Darkness ball), gorge [2], gorgebrute [3] (Mana charge), molt [4] (HealAoe), brood [5]/[6], wingslash [7] (Tornado ribbons), apex [8-11] | apex: 4 beats, Feel L01apex (unchanged) | summon: Star4 pop + chips; merge: shingle ripple + jaw snap |
| L02 | banner and coal: steady Pennant on the rear-right staff, steady FlamePuff coal at its top, Ember inflow into it, slow WarChantRing, flame tongues. 3 roles, live ~11 | existing beats kept: crush [1] (Gravity), chant [2], pyre [3]/[4] (FlameStream), collapse [5-8] | collapse, Feel L02collapse (unchanged) | summon: banner unfurls + embers; merge: embers pulled in + pop |
| L03 | waxing crescents: steady CK_Crescent in front, two sparse crescent trains that slide outward and grow 2.5 -> 6.5 studs, ManaMote trail, moon glow. 3 roles, live ~12 | split [1] two thin crescents through the lane; fan [2] four crescents + streaks; reach [3] one 18 stud thin crescent (Slashes ribbon); moonmark [4] brand + ring; crimson [5] red crescents drifting + wash; crimson_bleed [6] red drips; eclipse_exec [9] (Evo, not routed: no evo flag in the marker) | eclipse: 2 beats (gather + dark disc 0.55 s, rain 0.7 s), Feel L03eclipse (0.26, -2) | summon: crescent sweep; merge: crescents fuse into a larger one |
| L04 | ghost rails: steady RailTrack strip 10 studs forward on the floor, GhostTrain (lit windows) passes ~6 s (rate 0.17), Bubble + DreamZz rise, violet glow. 3 roles, live ~10 | line (passive, board-derived by DiceWiring.l03Rows): line_open [1] beam, line_cell [2], line_held [3] loop, line_break [4]; train [5]/[6] full ghost train + pass-through; doze [7] bubble + z glyphs; sync [8] rails light + riders | fullbeam [9]/[10]: 2 beats, 0.75 s, Feel L04beam (0.2, -1) | summon: rails fade in + whistle puff; merge: rails flash + bubbles |

Idle is not pip dependent (IdleRegistry idles are built once), so the brief's pip-tier idle escalation (extra jaw pair, second pennant tier, fourth crescent, faster train)
is NOT built; ability-beat pip escalation is `W1PipRecipes` (L03 accent `MoonPhase`, L04 `DreamZz`, a recipe per beat, distinct inside the die).

## Wiring changes

- `DiceOverhaul.MoveRouted` / `DiceOverhaul.Routes(id)` (new): L03 and L04 route Mv markers through `DiceMoves` and are authored on the die centre WITHOUT an overhaul model
  (`DiceWiring.overhaul` now calls `Routes`). `Active` is unchanged (still false for them: no model assets).
- `DiceMoves.MAP` L03, L04; `SKIPPED` L03 [9] (evo flag), L04 [1]-[4] (board-derived rows).
- `DiceVfxLogic.ROLE_CAP_DICE` += L03, L04. `UltFeel.RECIPES` += L03eclipse, L04beam. `W1PipTier.ACCENT` / `W1PipRecipes.DATA` += L03, L04.
- Old L03 Prism / L04 Meridian profiles replaced (backups not kept; git has them). Old `DiceWiring.l03Rows` hook for L04 keeps working on ability indexes 1-4.

## Sprites (group 33284082, `UPLOADS.json`, `FxTextures.luau`)

Pennant 138216079146635, MoonPhase 126755033302264, RailTrack 112140567154616, GhostTrain 85317039093827, DreamZz 95525694098515 (moderation Reviewing at upload time).

## Unverified / risks (all Studio)

- RailTrack is a flat steady decal whose long axis is assumed to follow the die's -Z; rotation may be off by 90 degrees. GhostTrain is a camera-facing side silhouette: it may read oddly at the board camera.
- Steady particles cannot animate, so the jaws do not open and close in idle (only in beats); the fan / slide motion is carried by the crescent streams.
- `att_offset` is capped at 6 studs: the L02 pennant reaches about 6 studs above the die centre instead of the brief's 7.
- Sphere inward funnels (L01 / L02 idle) depend on the shape radius; the lobby label zone (3 studs above the die) holds the L01 jaw crown (y 2.8) and the L03 moon glow: check legibility.
- L04 has no overhaul model: the board-derived row beats and the new MAP run through `Routes`; `DiceWiring` ability index 5 (old boost_shot) now maps to `train`, but the server never sets `Bm` for L04.
- Flat Legendary ultimates carry a regular-beat Low rule: eclipse_gather keeps 2 low layers; recheck on a device.
