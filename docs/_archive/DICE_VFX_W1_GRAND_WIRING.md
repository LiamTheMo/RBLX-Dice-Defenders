# W1 grand dice VFX: wiring requests

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](../DICE_PROPS.md). Kept as history.

Status 2026-12-17: only IDLE presence changed (beat `idle`, already wired by DiceMoves / DiceWiring). No new ability beats were added,
so no new `DiceMoves.MAP` entries are required yet. Future new beats must be listed here as: move id -> beat names, anchor.

Idle done (ruling O-031, die-body anchored, kit structure RNG-Aura / Fire-Aura / SasukeCurseAura / MageOrc_Circle recoloured, existing sprites only, no new uploads):
S04 (36 cap, 35 live: blade glyph + counter-turning oath seal, crimson column, petals, embers, red pulse), S03 (34: rune halo + seal,
violet column, shadow pool, soul motes, glow), M01 (27), L01 (19), L02 (19).

## Per-ability beats: M01, L02, L01 (2026-12-17, headless only, no rendered check)
New `DiceMoves.MAP` routes: M01 `roar` = 7 (feel M01roar), 8, 9 / boss 10, 11 (+200 ms); L02 `collapse` = 5 (feel L02collapse), 6 (+400 ms), 8 (+700 ms), 7; L01 `apex` = 8 (feel L01apex), 9, 10 (loop), 11 (+450 ms).
Ultimate Feel accents live in `Effects/Dice/UltFeel.luau` (names `M01roar`, `L02collapse`, `L01apex`), reached through the existing `moveEnv.feel` hook in DiceWiring.
Sprites (tools/gen_w1_grand_legmyth_sprites.py, uploaded to group 33284082): FlameCrown, DreadSpikeRing (M01); WarChantRing, HellPillar (L02); SwarmDisc, ShellScales (L01). Layer helpers: `Effects/Dice/W1GrandBuild.luau`.

## Epic / Rare grand pass (E01-E03, R01-R04, 2026-12-17)

Idle presence (O-031, die-body anchored): E01 12, E02 12, E03 12 live (Epic cap 12); R01 7, R02 8, R03 8, R04 7 (Rare cap 8). Every ability beat of the seven dice was
rewritten with its own role / texture recipe (spec-checked); beat INDEXES and names are unchanged, so `DiceMoves.MAP` needed no edit. Own flights per Rare (head, tail, mote all
different), rarity-scaled merge / summon stings (`W1EpicRareFx.merge / summon`, tier "E" or "R"). New builder: `Effects/Dice/W1EpicRareFx.luau`. New sprites (generator
`tools/gen_w1_grand_epicrare_sprites.py`, uploaded to group 33284082, ids in FxTextures + Assets/UI/vfx/dice/UPLOADS.json): UmbraCard, OrbitDiamonds (E01), GlyphRing, PrayHands (E02),
FrostCrown, IcicleFan (E03), VerdictScale (R01), CoinRing (R02), AntTrail (R03), FangRing (R04).
Studio capture NOT achieved (shared Play session used by other agents, stale frames): see the final report for manual steps.

## Rule: idle and loop layers must hold (2026-12-17)

Every emitter / mesh / beam / highlight layer of the `idle` beat and of any beat with `loop = true` carries `hold = true` and (emitters) a `rate > 0`; otherwise the layer dies after its window and DiceWiring.holdStart only re-runs it every 30 s. Enforced by `tests/luau/dicevfx_w1_loop_hold.spec.luau`. SUPERSEDED for the board and the lobby by the persistent idle (docs/DICE_IDLE_PERSISTENT.md): the idle is created once by `IdleRegistry`, decal-type layers are ONE steady particle, no 30 s restart; `hold` still matters for mesh / beam layers and for non-persistent plays. Ground rings must be larger than the die footprint (>= 6 studs) to be seen.
