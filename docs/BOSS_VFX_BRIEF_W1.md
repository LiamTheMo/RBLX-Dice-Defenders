# World 1 boss VFX brief (rebuilt kits, 2026-12-16)

For the VFX agent. Data only: nothing client-side was touched. Kits and numbers: `docs/BOSS_ABILITIES_V2.md` 3.4 to 3.7; code: `src/shared/BossAbilityLib.luau` (Marks = `B.<id>.windup|cast|object|break|expire`), `src/server/Rules/BossPrims.luau`.

## How the client hears it
- `batch.A` records (EnemyView): `Phase = "windup"` (`Info = { Lead = CastAt, Clip, Mk, Phase, ObjectId? }`), `"cast"` (`Target`, `Info` with `Mk`, ability fields, `Also` = extra ops as `{ Op, Cells, Count, Seconds }`), `"object"` (`Info = { Op = spawn|hit|break|expire, ObjectId, Kind, Mode, Hits, MaxHits, Anchor, Dist | Cell | Socket, Seat, Arena, ExpireAt, Mk }`, handled by `BossAbilityPlayer.Object` -> `BossObjectFx`).
- NEW `Phase = "state"` records (EnemyView ignores unknown abilities, add a branch for them): `Id` = boss id (enemy id for `ward_end`), `Ability` = ability id, `Info.Op`:
  - `strike` `{ Cells = {cell}, Pips, Seat }` a Mark resolved (the die lost pips; `Cells` empty = the die was gone)
  - `clear` `{ MarkSeat }` a mark removed (object broken / boss died)
  - `reflect` `{ Cells, Seat }` Parry Stance silenced dice
  - `ward_end` `{}` an enemy's ward ended (time or object broken)
- NEW State snapshot field `BossEffects` (list, nil when none; reconnect and continuous VFX). Entries by `Kind`:
  - `mark` `{ Seat, Cell, StrikeAt, Pips, ObjectId, Boss }` (StrikeAt on the same clock as `ExpireAt`)
  - `regen` `{ Id (boss enemy id), Pct, Until, ObjectId }`
  - `ward` `{ Id (enemy id), Mul, Until, ObjectId, Reflect }`
  - `slow` `{ Seat, Cell, Mul, Until }` a slowed die
- `BossObjects` (existing) lists the standing breakable objects. Silenced dice show through the existing board lock; the cast record's `Info.Cells` / `Also[n].Cells` tells which.

## King Ant (kit HiveSovereign, look W1B1, variant GoblinKing)
| Id | Name | Cast / clip | What it looks like and carries |
|---|---|---|---|
| WingGale | Wing Gale | 1.0 / 1.8 s | wing-beat gust over the board; `Info.Cells` = silenced dice, `Also` Swap entry `{ Op = "Swap", Cells = moved cells }` (pairs trade places: draw the swap) |
| BroodSac | Brood Sac | 1.2 / 2.0 s | boss spits a pulsing egg sac onto the route 4.5 studs ahead. Object `EggSac` (Persist 9 s, Anchor Route, `Dist`, 4 hits); `ExpireAt` = hatch time (swell, crack, runners burst out: they walk out of the boss as normal S spawns); `break` = sac bursts harmlessly. Cast `Info.Count` = the instant scout |
| Chrysalis | Chrysalis | 1.5 / 2.3 s | a cocoon on the route (Object `Chrysalis`, Persist 10 s, Route `Dist`, 6 hits); while it stands a green regeneration glow / tendril beam between cocoon and boss; the glow lives while `BossEffects` has `Kind = "regen"` for that boss (`Pct` 2%/s, `Until`); `break` = cocoon shatters and the glow stops |
| Updraft | Updraft | 1.0 / 1.8 s | gust lifts every enemy of the lane: for 2 s they hover (untouchable, shots do 0), then land fast. `Info.Ids` = lifted enemy ids, `Seconds` 2; `BossEffects` `ward` entries (`Mul = 0`) per enemy; `ward_end` state record = landing (dust ring + speed trail for 3 s more, `rush`) |
| Devour | Devour | 1.0 / 1.8 s | the boss swallows its summoned ants: `Info.Ids` = eaten enemy ids (they also get a normal `R` Kill record with no loot), `Info.Count`, heal flash on the boss; `Also` Shield entry |
| HiveFrenzy | Hive Frenzy | 1.0 / 1.8 s | lunge: cast `Info = { From, Distance, Lane }` (Dive) then lane haste `Also` Haste entry |

## Mage Orc (kit HexWarlord, look W1B2, variant CursedKing)
| Id | Name | Cast / clip | What it looks like and carries |
|---|---|---|---|
| GravityHymn | Gravity Hymn | 1.2 / 2.0 s | chanted purple gravity wells on 4 dice. Cast `Info.Cells` (4 cells), `Info.Seconds` 8, `Info.Mul` 0.5; object `GravityRune` (Persist 8 s, Cell = first slowed die, 3 hits). `BossEffects` `slow` entries (one per die, `Until`) drive a persistent heavy-weight aura on each slowed die; breaking the rune ends them |
| RaiderCall | Raider Call | 1.0 / 1.8 s | orc raiders step out of a green smoke; cast `Info.Count`, `Distance` |
| HellfireMeteor | Hellfire Meteor | 1.5 / 2.3 s | the sky reddens: 4 marked cells get a burning rune marker for 2.5 s (cast `Info.Cells`, `Info.Delay`, `Info.StrikeAt`; `BossEffects` `mark` entries `{ Cell, StrikeAt }`); at StrikeAt a meteor hits each marked cell (`Phase = "state"`, `Op = "strike"`, `Cells`, `Pips` lost) with a pip-loss flash. Object `MeteorCore` (Persist 2.5 s, Route `Dist`, 5 hits) = the falling core, `break` = meteors fizzle and every marker vanishes (`clear` records) |
| WarChant | War Chant | 1.5 / 2.3 s | a chanting totem on a socket (Object `RitualTotem`, Persist 8 s, `Socket`, 4 hits); while it stands every lane enemy gets a blue armour aura and speed lines: `BossEffects` `ward` entries (`Mul` 0.6, `Until`, `ObjectId` = the totem) and the cast `Info.Ids`; `break` / `ward_end` ends the auras |
| HexBarrier | Hex Barrier | 1.0 / 1.8 s | existing shield shell on the boss (`Phase = "state"`, `Ability = "GlacialArmor"` Shield fraction) plus lane shields |

## Crimson Knight (kit CrimsonKnight, look W1B3, variant CourtJester)
| Id | Name | Cast / clip | What it looks like and carries |
|---|---|---|---|
| BladeRush | Blade Rush | 1.0 / 1.8 s | the boss streaks forward 12% of the route (cast `Target` / `Info = { From, Distance, Lane }`) leaving a red slash trail, and one whole board row is cut: `Info.Also[1] = { Op = "Slash", Cells (5 cells of one row, row-major, 5 per row), Seconds 4 }`. Draw a horizontal slash across those cells |
| ShadowRanks | Shadow Ranks | 1.0 / 1.8 s | a shadow armoured knight (a `Brute` enemy, S record `Kind = "Brute"`) rises from the boss; cast `Info.Count` 1 |
| ParryStance | Parry Stance | 1.0 / 1.8 s | boss raises a golden guard (6 s): cast `Info.Ids` = boss, `Info.Mul` 0.25; `BossEffects` `ward` with `Reflect = true`. Hits that land flash off a parry spark. Object `ParrySword` (Persist 6 s, `Socket`, 4 hits). Each reflect = state record `Op = "reflect"`, `Cells` = silenced dice (a counter-slash lands on that die). `break` / `ward_end` = guard shatters, boss staggers (stun 2 s) |
| VowMark | Vow Mark | 1.2 / 2.0 s | an oath sigil brands the strongest die: cast `Info.Cells = {cell}`, `Info.Delay` 7, `Info.StrikeAt`; object `OathSeal` (Persist 7 s, Cell, 4 hits) over the die as a chain / seal; `BossEffects` `mark` entry for the cell; at StrikeAt a blade falls on it (`strike`, `Pips` 2); `break` / `clear` removes the brand |
| CrimsonFury | Crimson Fury | 1.0 / 1.8 s | red enrage aura on the boss and lane; `Also` Haste entry, Shield state |

## Object kinds (new, shape suggestions for `BossObjectFx`)
EggSac (pulsing translucent sac), Chrysalis (large cocoon), GravityRune (violet floor rune on a dice cell), RitualTotem (carved totem with floating glyphs), MeteorCore (glowing red core in the sky above the route), ParrySword (planted golden greatsword), OathSeal (red chained sigil on a cell). All are `Mk`-tagged `B.<id>.object|break|expire`; the placeholder ball renders until a hook exists.

## Timings and conventions
Cast times are windup seconds (the boss stands still); durations are server seconds (Duel: dice debuff / object lifetimes and mark delays x0.7). `ExpireAt`, `StrikeAt`, `Until` are on the batch clock (`+ state.paused`). Not replicated: nothing hidden; all new effects are in `A` records or `BossEffects`.
