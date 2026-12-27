# Die stats popup (in-match)

The in-match MP upgrade ("Lv N / NNN MP" under each deck die, remote `PowerUp`) was removed on 2026-12-16. The five bottom tiles are now
info buttons: each shows the die, its trait, its pip tier dots and a top-left `Pips N` tag (total pips across the board, the lobby card's `Lvl N` style; `-` when off the board). The cast button sits at the tile's bottom right. Tapping a tile opens a small
card above it. MP still pays Summons and shows in the status bar.

## What the card shows
- Left: the die in the Bag's rarity cell, its name, rarity and trait, and three figures with an icon (`Sprites.Stat`) and a green value: damage
  per hit, attacks per second, pips.
- Right: its abilities, one short line each (`AbilityRows`, the same rows the Bag shows): HIT, SKILL, MERGE, ULT, BOND, EVO, with an orange AOE
  tag when it can hit more than one enemy. A row that does not work yet is dim and says what is missing.
- Under them: only the timed buffs and debuffs running right now: a dark plate with the status icon (`SharedSprites.Buff`), the value (green or
  red) and a countdown. Lasting bonuses are already inside the figures.

It is drawn 1:1 on a 900 px high screen and shrinks with the screen (text never under 13.6 real px), so the board stays in view. It closes on
the red X, a press outside, the same tile again (another tile switches the card to that die), the Roblox menu or the match ending, and refreshes every 0.25 s and on every State push.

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
Board dice are only dragged; per-enemy modifiers (Hex, Weak) and per-shot rolls (crit, Jackpot, Echo) have no row.
