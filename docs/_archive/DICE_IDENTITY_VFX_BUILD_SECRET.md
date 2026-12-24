# Secret identity VFX build: S01 Abductor, S02 Ruinshrine, S03 Revenant, S04 Sanguine (2026-12-17)

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](../DICE_PROPS.md). Kept as history.

Spec: `docs/DICE_IDENTITY_VFX.md` section 3b. Spec file: `tests/luau/dicevfx_lms_secret.spec.luau`. Builder: `Effects/Dice/LmsSecretBuild.luau`
(steady / stream / burst / flash / screen wrappers over `W1CommonsBuild.em`). Sprites: `tools/gen_lms_secret_sprites.py`.

Nothing here was seen in Studio (the owner was playtesting). Everything visual is unverified.

## Per die

| Die | Idle as built (6 emitters, live) | Flare every 8 s | Ultimate (4 beats) | Stings |
|---|---|---|---|---|
| S01 | steady UfoSaucer above the die + steady TractorCone under it + lifted ManaMote stream + DroneDot arcs (out-and-back accel) + ScanSweep and SoftGlow ground pools (pool=true). 28 live | cone widens to 14 studs + ScanSweep floor pulse + glow (0.9 s) | abduct_shadow (30-stud SaucerShadow, vignette, light, pool) / abduct_beams (cone + spinning motes per enemy) / abduct_pluck (Star12, sweep, 30 motes up; Feel S01abduct) / abduct_depart (saucer leaves, motes fall) | summon: saucer descends + cone + flash; merge: two drones dock + sweep + flash |
| S02 | steady ShrineGate behind the die (sway = steady fade) + CutLines strobe (rate 20, 0.4 s) + steady FingerTalisman on the lintel + KA_CrackNet floor web + black ash stream + red domain pool. 24 live | six CutLines radiate from the gate + CK_Burst12 + glow | shrine_rise (gate to 14 studs, floor web, ash, wash, light) / shrine_domain (110 cut sprites/s, web, wash) / shrine_cross (two crossing CK_Line, Star12, ring; Feel S02shrine) / shrine_ash | summon: gate stamps down + ash puff; merge: fingers flash + cut burst |
| S03 | stream of kneeling ShadowSoldier figures (court) + Wisp2 mist column (accel bends to the rear) + SoulWisp + steady SoftGlow haze + Mist pool + steady DiamondSigil crown. 31 live. Old halo ring + seal ring removed | "arise": soldiers rise, SoldierEyes floor flash, dark wave | unchanged 4 beats (muster, muster_army, muster_seize, muster_domain hang); Feel S03muster | summon: + two soldiers kneel in; merge: + dark wave |
| S04 | KEPT glyph ring + counter-turning oath seal; ADDED steady BladeFan behind, steady DuelBrackets 14 studs, BloodBead petals, crimson pool. Old column / embers / pulse dropped (6-emitter cap). 19 live | X flash: CounterX + CK_Burst8 + beads | crimsonvow_sigil / crimsonvow / crimsonvow_strike + NEW [12] crimsonvow_after (fan re-forms, BladeRose petals fall, vignette) at +1.6 s | merge flash is now CounterX; summon (fan opens) unchanged |

Abilities (each beat has a layer-signature no other beat of its die shares; spec checks it):
- S01: tug [1] TractorCone+StreakRev / lift [2] cone+spinning motes / beam [3] drop + [4] loop zone (held 4 s) / warden [5] cone+KA_HexDome cage+bars / tithe [6] PipCoinStar leaps up / escort [7] DroneDot darts out / armada [8] 3 DroneDot dive + zap / descent [9] SaucerShadow + rain / abduct [10-13]. hull = passive, no beat.
- S02: volley [1] 3 cuts+bleed / cleave [2] CK_Line diagonal + chunks / sweep [3] horizontal streak / scar [4] 14 cuts + web / arrow [5] ArrowStreak flame + [6] arrow_blast / twin [7] two parallel arrows (+ [6]) / finger [8] FingerTalisman drops on the lintel / feast [9] gate glow / wide [10] ThinStreak fan / ten [11] fingers flash + shiver / king [12] crossed cuts + crown / rule [13] huge cut + web + chunks / shrine [14-17].
- S03, S04: existing per-move beats unchanged (already one silhouette each).

Wiring: `DiceOverhaul.MoveRouted` gets S01, S02 (their profile `moveBeats` route through `DiceMoves.MAP`; no overhaul models needed). `DiceMoves.MAP` gets S01, S02 and S04.crimsonvow beat 12. `DiceVfxLogic.ROLE_CAP_DICE` gets S01, S02. `UltFeel.RECIPES` gets S01abduct, S02shrine (trauma 0.35, punch -3).

## Sprites (9 new, 256 px, tools/gen_lms_secret_sprites.py)
UfoSaucer, TractorCone, DroneDot, SaucerShadow, ScanSweep (S01); ShrineGate, CutLines, FingerTalisman (S02); SoldierEyes (S03).
**Not uploaded**: `open_cloud_invoke` refused (scope `asset:read` not granted in Assistant MCP Permissions). `FxTextures.luau` has them as `tex(nil, "glow")`
(fallback glow, so every beat still plays but shapes read as soft blobs). To finish: upload the 9 PNGs from `Assets/UI/vfx/dice/S0x/` to group 33284082
(Image, `DD_<die>_<name>`), put the ids in `tex(<id>, "glow")`, append to `UPLOADS.json`.

## Not done / decisions
- Idle is not pip dependent (engine: the idle sig has no pip tier), so the pip 1-7 idle escalation and the capstone growth are not built.
- No `W1PipRecipes` / `W1PipTier.ACCENT` entries for S01 / S02 (those tables are the 17 W1 overhaul dice); S03 / S04 keep theirs. S04 gained one beat (crimsonvow_after) with no recipe (baseline scaling applies).
- No `light` layer in any idle (idle light is not a steady kind); ground light is the pool glow. Lights only in the Tap beats.
- Idle cap: 6 emitters per beat forced dropping S04's column / embers / pulse; the brief's 8 drone / 10 finger counts are single steady sprites (no per-wave finger count, S01 saucer wobble is not modelled).
- Orbit is faked: drones are accel arcs, not an ellipse. Soldiers of S03 scatter by speed + drag, not on a ring.
- att_offset limit is +-6 studs, so S03's crown and S02's gate are billboard sprites sized up rather than placed 8-14 studs high.
