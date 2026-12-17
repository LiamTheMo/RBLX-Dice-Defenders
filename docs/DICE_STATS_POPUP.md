# Die stats popup (in-match)

The in-match MP upgrade ("Lv N / NNN MP" under each deck die, remote `PowerUp`) was removed on 2026-12-16. The five bottom tiles are now
info buttons: each shows the die, its trait, its pip tier dots and a top-left `Pips N` tag (total pips across the board, the lobby card's `Lvl N` style; `-` when off the board). The cast button sits at the tile's bottom right. Tapping a tile opens a small
card above it. MP still pays Summons and shows in the status bar.

## What the card shows (top to bottom, one scroll)
- STATS: pips of the highest copy, total pips (all copies), trait, evolution stage.
- ABILITIES: the lobby's rows (`PipAbilities.rows`: Pip 1-2, 3-4, 5-6, 7, EVO), lit when the highest copy has unlocked them, dim otherwise.
- BUFFS and DEBUFFS: one row per modifier with its number and, when timed, a countdown. Status flags (Locked, Silenced, Marked) sit with the debuffs.
- TOTALS: damage bonus, attack speed bonus, damage per hit, attacks per second, crit chance and multiplier, DPS.
- RUN BONUSES: the gem bonus total and its sources (`State.GemBonus`), when there is one.

Closes on the red X, a tap outside the card, tapping the same tile again, the Roblox menu or the match ending. It refreshes every 0.25 s and on
every State push (the server pushes at least once a second while playing). The card sits above the tile, clamped to the screen and kept below
the phone top bar (66 real px); width 440 real px on desktop, 300 on phones; text is at least 13.5 real px, the X 48 real px.

## Data flow
`Rules/DiceStats.Of(state, seat, typeId)` (server, pure, read-only) builds one row per deck die from the same reads the attack loop uses:
`Match.ClassMul` (level x trait x MP bank x mastery) times `1 + Moveset.Bonus` damage, and the speed sum `Match.Auras + Abilities.Speed + trait +
Jackpot + Decree + Moveset.Speed + Moveset.Bonus - boss slow`, through `Formulas.Period` / `Formulas.HitDamage`. DPS is `hit x shots / period` on a
plain Grunt, before crits and ability procs. `MatchService.snapshot` ships the rows as `State.DiceStats` while Playing. The client turns a row
into sections in `DiceStatsLogic.build` (pure, headless-tested) and `DiceStatsPopup` draws them; `Hud` owns the tiles and opens the popup.

## Adding a modifier row
1. In `Rules/DiceStats.modsOf` add `row(rows, "MyKey", "dmg" | "spd" | "crit", "buff" | "debuff", value, untilAt?)`, using the same expression the
   attack loop applies (`Value` is a fraction, or crit percentage points; `untilAt` is sim time).
2. In `DiceStatsLogic.LABELS` add `MyKey = "Label"`.
3. If the loop uses a new damage factor, include it in `DiceStats.Of`'s `dmgMul`, and extend `tests/luau/dicestats.spec.luau`.

## Not covered
Board dice taps still select / merge (unchanged); per-enemy modifiers (Hex, Weak) and per-shot rolls (crit, Jackpot, Echo) have no row.
