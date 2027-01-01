# Dice identity VFX build: Mythic (M01 Dreadwing, M02 Solstice, M03 Hellrush, M04 Twin Void), 2026-12-17

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](../DICE_PROPS.md). Kept as history.

Spec: `docs/DICE_IDENTITY_VFX.md` section 3. Code: `Effects/Dice/Profiles/M01..M04.luau`, `Effects/Dice/MythicBuild.luau` (idle / windup / flight builders, `fit`),
`ClipData/M04.luau` (figure-8), `DiceMoves.MAP` (M02, M03, M04 blocks appended), `UltFeel.RECIPES` (M02dawn, M03overdrive, M04collapse), `DiceVfxLogic.ROLE_CAP_DICE`
(M02..M04 added), sprites `tools/gen_lms_mythic_sprites.py`, spec `tests/luau/dicevfx_lms_mythic.spec.luau` (38 cases).

## Idles (no ring, no chevron; steady element + gentle streams + pool + flare)

| Die | Signature | Emitters (live) | Flare |
|---|---|---|---|
| M01 | FlameCrown on the die top, DreadMark above, rising Mist haze, sinking dark Smoke2 curtains, embers, 9 stud pool | 6 (23) | 14 s BreathCone puff |
| M02 | HalfSun behind the die, wheeling RayFan, TwelveTicks arc, S01_FlameStreak ribbon stream, embers, pool | 6 (25) | 14 s M02_CoronaRing2 flash |
| M03 | two die-shaped ghosts (built-in square, red) lagging behind, SpeedChevron lines backward, flame, ClawMark flicker, StreakRev smear pool | 6 (21) | 14 s StreakRev fan |
| M04 | blue + red Fx_Orb on a figure-8 clip, InfinityLoop plate, blue inflow / red outflow, KA_HexDome shell, pool | 5 + 2 orbs (21) | 8 s violet star (the Mythic minimum is 8, the brief said 6) |

## Abilities -> beat -> kit effect copied

M01 (existing 11 beats kept, BreathCone added to breath [1], roar_howl [11], merge, new summon: tongue-by-tongue crown): breath lick / contagion Darkness ball + Fireball jutsu / terror Chain aura / wyrm Fire vortex / roar Fire ground + Pull (3 beats + mark + howl).
M02: slash crescent pierce [1] (Slash Example) | step X-quad of four crescents [2] | kindle ember pull + tick [3] | twelve ticks + corona ring [4], twelve_cut four rotating crescents on each enemy [5] | eight second ribbon lap [6] (Slashes ribbon) | clear thin white cross [7] | dawn (Tap, 3 beats) sun climbs [8], corona + rays down the lane [9], ember rain + burn pulse [10] (Fire-Aura-01, Fireball jutsu).
M03: rush ghost + streak [1] | peak crit flare [2] | lane three ghosts shot down the lane + trail [3] | feed flame pulled in [4] | leash side threads [5] (SasukeCurseAura) | rake claw rakes [6] | cross X cut [7] | overdrive (Tap, 3 beats) compress [8], claw blur x4 on each enemy [9], scatter + flame burst [10].
M04: gather inward Streak + GravitySpoke plate [1] (Gravity) | red detonation shards [2] | purple_cross blue and red orbs collide [3], purple_burst violet star + shock [4] | rift 2 s loop tear (CK_CrackLine, held 4 s) [5] | collapse (Tap, 3 beats) fuse [6], violet beam [7], crush + KA_CrackNet scar decal [8] (Pull burst).
Stings: M01 summon crown ignites, merge breath puff + crown; M02 summon sunrise, merge ribbon lap + ticks; M03 summon streak-in with ghosts, merge two ghosts blur in; M04 summon orbs spiral out, merge orbs swap + violet flash.

## Sprites (procedural, white on alpha) and upload status

BreathCone (M01), HalfSun, RayFan, TwelveTicks (M02), ClawMark (M03), InfinityLoop (M04): PNGs in `Assets/UI/vfx/dice/<die>/`. **NOT UPLOADED**: the Studio MCP
Open Cloud grant lapsed (`asset:read` / `asset:write` refused). Keys are registered in `FxTextures.luau` as `tex(nil, "glow")` (they draw as the engine glow until the id is set),
so everything validates and plays. To finish: upload the six files to group 33284082 (Image, poll the operation), put each id into its `tex(<id>, "glow")` line (marked PENDING UPLOAD)
and add the rows to `UPLOADS.json`.

## Not done / notes

* Pip-tier idle escalation and the capstone idle growth: the idle is created once per die and does not depend on pips (`DICE_IDLE_PERSISTENT.md`), so these are not built.
* W1PipRecipes / W1PipTier ACCENT only cover the 17 World 1 dice (their spec pins exactly that list); M02-M04 get no per-pip recipes. M01 keeps its recipes.
* `DiceOverhaul.Dice` / `DiceOverhaulAssets.Models` gate the move-marker routing (`DiceWiring.overhaul`) and are World 1 only: until M02-M04 are admitted there, their ability beats and `MAP` entries are data that is not played (idle, summon, merge, fire, flight, hit go through the registry path). Needs an owner decision (it also switches the die model path).
* `dicevfxprofiles.spec` lost its pinned M04 study rows, the M02 / M03 temp mappings and the old M04 idle tests (replaced by this spec).
