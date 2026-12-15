# Dice catalog

The source of truth is `src/server/Config/Dice.luau` (`Dice.Types`). Class scaling is in `src/server/Config/DiceClasses.luau`, rule code in `src/server/Rules/Abilities.luau` and `src/server/Rules/NewDice/`. Display names, colours and rarities for the client are in `src/shared/Display.luau`. Dice ids are stable and shared by art, config and saved profiles.

> **Names (2026-12-15):** display names follow the anime reskin ([DICE_NAMES_V2.md](DICE_NAMES_V2.md)). Table rows show the new name with the old one in brackets; the prose below still uses the old names. Ids and numbers are unchanged.

**Roster: 43 dice.** 11 Common (C01-C11), 7 Rare (R01-R07), 7 Epic (E01-E03, E11-E14), 11 Legendary (L01-L11), 5 Mythic (M01-M05) and 2 Secret (S01-S02). `Dice.Pending` is empty: every designed die is released (the `RELEASED` list in `Config/Dice.luau`). The starter deck is C01 to C05 (`Dice.Deck`). Numbers below are level-1 values from config; a die's table row is its class-1 state.

## Rules in code

- A loadout holds up to five distinct dice (`Deck.SIZE`); a match needs five equipped dice per player and summons from them with equal probability.
- Attacks per second = `rate x pip` (pips 1 to 7, `Balance.PipRate`). Damage per hit has no pip term. Each pip is its own shooter; `Balance.MaxAttacksPerTick` (8) bounds attacks per die per simulation step.
- Hit damage = `max(1, floor(base x perks x Power Up multiplier x class multiplier))` plus any flat proc (`Formulas.HitDamage`, `Match.ClassMul`). The class multiplier is the die level's `Progression.DamageMul` (x1 at level 1, x6 at the top level) times `1 + the die's trait Dmg` (see Traits). Power Up: tier 1 to 5, +10% of base per tier, costs 100 / 200 / 400 / 700 MP, match only (`Balance.PowerUp`).
- Crit: every shot crits on 3% (`Balance.Crit`) for 2x plus the account crit damage earned from die levels. A lone Astral uses its own chance and multiplier.
- Perk fields in `Dice.luau` (documented at its top): `vsKind`, `vsArmored` (Brutes only are armored), `shots`, `spread`, `targeting` ("Strongest"), `procEvery` / `procFlat`, `slow` / `slowDuration` / `slowChance`, `freezeEvery` / `freezeFor`, `chainEvery` / `chainCount` / `chainMul`, `cascade`, `poison`, `burn` / `detonate`, `mirror`, `pull`, `rift`, `forge`, `pierce`, `wyrmfire`, `aura`, `singularity`, plus the released-die rule tables `wager`, `root`, `splash`, `mark`, `killMp`, `pctHit`, `tether`, `mint`, `surge`, `growth`, `link`, `relay`, `vault`, `eclipse`, `doom`, `rowFill`, `colFill`, `boardFill`, `variety`, `gavel`, `harlequin`, `marauder`.
- Merge: same type, same pip 1 to 6, the result's type is re-rolled from the deck (Forge keeps the dragged die's type next to it); a merge that makes Gavel, Harlequin or Marauder fires its merge effect (M03-M05).
- Guardrails (`Rules/Abilities.luau`): slow cap 60% (bosses 50%), bosses never freeze or rewind, one enemy rewinds at most `maxRewinds` times, procs never trigger procs. Seconds-based timers register in `Rules/NewDice/TimerRegistry` so Prism can re-fire them.
- Per-pip DPS at level 1 (base x shots x rate): about 125-157 Common, 476-638 Rare, 2700-3220 Epic, 13000-19125 Legendary, 16000-21000 Mythic and 30000 Secret. Per-die values are in the tables.
- Duel plays every die at level 1 with no trait and no crit bonus (`Match.NewDuel`).

## Common

| ID | Name | Base | Attacks/s | DPS/pip | Perk |
|---|---|---:|---:|---:|---|
| C01 | Mana Shard (was Pebble) | 150 | 1.00 | 150 | +5% damage against Grunts |
| C02 | Rift Dagger (was Needle) | 85 | 1.75 | 149 | Every 6th hit of that die adds 75 flat damage (`procFlat`, grows with the level multiplier) |
| C03 | Gate Maul (was Hammer) | 285 | 0.55 | 157 | +12% against armored enemies |
| C04 | Twin Fang (was Twinshot) | 65 per shot | 0.95 | 124 | Two shots: one at the front enemy, one at another living enemy with 50% chance at class 1 (else the front enemy again) |
| C05 | Hunter Bow (was Longshot) | 210 | 0.72 | 151 | Always aims at the highest-HP enemy (`targeting = "Strongest"`) |
| C06 | Tide Form (was Chill) | 135 | 1.00 | 135 | Hits slow the enemy by 15% for 1.5 s |
| C07 | Bolt Form (was Spark) | 115 | 1.15 | 132 | Every 4th attack chains to 1 more enemy for 60% of the hit |
| C08 | Lucky Shoe (was Anvil) | 273 | 0.55 | 150 | 60% more damage to Brutes and Bosses |
| C09 | Fate Charm (was Wager) | 150 | 1.00 | 150 | Every hit rolls 40% to 260% of its damage (skewed low, mean 100%) |
| C10 | Spirit Rope (was Shackle) | 130 | 1.00 | 130 | 8% chance to root a Grunt or Runner for 1.5 s, once per enemy (Brutes and Bosses immune) |
| C11 | Ember Burst (was Blast) | 145 | 1.00 | 145 | Hits splash enemies within 8 studs for 50% (at most 8 victims) |

C09 is named Wager in game and Dicecoin as an asset (`Display.Dice` Name vs the model key).

## Rare

| ID | Name | Base | Attacks/s | DPS/pip | Ability |
|---|---|---:|---:|---:|---|
| R01 | Mist Veil (was Frost) | 620 | 1.00 | 620 | 20% per hit: slow 25% for 2.5 s. Every 8th hit freezes a non-boss for 0.6 s |
| R02 | Moon Slash (was Arc) | 620 | 0.90 | 558 | Every hit strikes the front enemy for 90% of its damage, the next enemy for 40% and a third for 20% |
| R03 | Gale Cut (was Volley) | 185 x 3 | 1.15 | 638 | Three bolts per attack, each at a different enemy when possible |
| R04 | Wisteria (was Venom) | 560 | 0.85 | 476 | Hits stack poison (75/s for 4 s, up to 4 stacks per die); a poisoned enemy that dies passes it to the nearest enemy |
| R05 | Lantern (was Beacon) | 710 | 0.85 | 604 | Aura: +6% attack speed to the four orthogonal neighbours, +1% per extra pip and per Power Up tier above 1; a die's total aura bonus is capped at +30% (`Balance.AuraCap`) |
| R06 | Rank Mark (was Hex) | 500 | 1.00 | 500 | Hits mark an enemy: +8% damage from every die's direct hits per stack, 3 stacks (bosses half) |
| R07 | Loot Pouch (was Tithe) | 500 | 1.00 | 500 | Enemies it kills pay 25% more MP (at most 25 extra per kill, nothing on kills worth under 4 MP) |

## Epic

| ID | Name | Base | Attacks/s | DPS/pip | Ability |
|---|---|---:|---:|---:|---|
| E01 | Blaze Form (was Emberstorm) | 3950 | 0.75 | 2963 | Hits burn (375/s for 3 s). Every 6 s all burning enemies take their remaining burn at once and ignite enemies within 10 studs |
| E02 | Shade Twin (was Mirror) | 3100 | 1.00 | 3100 | On summon or merge copies the highest pip count on the board (never fewer pips than it has) |
| E03 | Psi Orbit (was Gravity) | 4600 | 0.70 | 3220 | Every 7 s pulls up to 5 non-boss enemies back 12% of the lane; bosses are slowed 35% for 1.5 s |
| E11 | Soul Scythe (was Reaper) | 2800 | 1.00 | 2800 | Every 4th hit adds 3% of the target's current health (a quarter of that on bosses), at most 8x the hit |
| E12 | Spirit Knot (was Tether) | 2900 | 1.00 | 2900 | Marks 3 enemies; damage to one is shared 30% with the others (direct shot hits only, not splash, chain or DoT) |
| E13 | Curse Coin (was Mint) | 2900 | 1.00 | 2900 | Pays 10 MP every 10 s; only the first 3 Mints on a board pay |
| E14 | Psi Zap (was Surge) | 2700 | 1.00 | 2700 | Every 8 s a random die gets +50% attack speed for 6 s |

## Legendary

| ID | Name | Base | Attacks/s | DPS/pip | Ability |
|---|---|---:|---:|---:|---|
| L01 | Time Seal (was Chrono) | 22500 | 0.85 | 19125 | Every 10 s a Time Rift on the lead enemy slows enemies within 18 studs 60% for 4 s (bosses 30%); every 3rd rift also rewinds non-bosses 15% of the lane (max 3 per enemy) |
| L02 | Spiral Gear (was Forge) | 25500 | 0.75 | 19125 | A merge next to Forge keeps the dragged die's type (no re-roll); every 4th such merge adds a free pip-1 die (one per 5 s) |
| L03 | Beam Line (was Meridian) | 16000 | 1.00 | 16000 | While its whole row (5 cells) is full, every die in that row gets +40% damage and +15% attack speed |
| L04 | Sky Spire (was Pillar) | 16000 | 1.00 | 16000 | While its whole column (3 cells) is full, every die in it gets +15% attack speed and +100% damage to Brutes and Bosses |
| L05 | Rune Grid (was Mosaic) | 15000 | 1.00 | 15000 | While all 15 cells are full, every die you own gets +60% damage and +25% attack speed |
| L06 | Shrine Gate (was Pantheon) | 15000 | 1.00 | 15000 | Every die you own gets +10% damage and +4% attack speed for each different die type on your board (up to 5) |
| L07 | Rank Break (was Sunder) | 16000 | 1.00 | 16000 | Every 5th hit adds 2% of current health (0.5% on bosses), at most 30x the hit |
| L08 | Bamboo (was Overgrowth) | 13000 | 1.00 | 13000 | +2% damage per wave cleared this match, up to +200% |
| L09 | Orb Web (was Nexus) | 17000 | 1.00 | 17000 | Links up to 6 enemies (an enemy is in at most 2 webs), shares 15% of its damage along the web (bosses never linked, Brutes half); a web lapses 5 s after the last shot |
| L10 | Dusk Prism (was Prism) | 16000 | 1.00 | 16000 | Every 12 s re-triggers adjacent dice's timer abilities (Eclipse at most once per 10 s; it never re-fires Prism or Doomsday) |
| L11 | Gate Vault (was Vault) | 16000 | 1.00 | 16000 | +5% on the MP you earn (paid in 2 s windows), Power Up costs 15% less (the best discount wins, they do not stack) |

The board-fill bonuses (L03-L06) also grow past wave 70 by their `perWave` (Meridian +1.8%, Pillar +3.1%, Mosaic +3.1% damage; Pantheon +0.07% per type), uncapped. One source never stacks with itself; different sources add to each other. See [NEW_DICE_L03_M05.md](NEW_DICE_L03_M05.md).

## Mythic

| ID | Name | Base | Attacks/s | DPS/pip | Ability |
|---|---|---:|---:|---:|---|
| M01 | Twin Void (was Astral) | 20000 | 0.80 | 16000 | Singularity: with exactly one Astral on the board it deals 10x damage and attacks 2x as fast; 10% of its shots crit for 2x on top (20x), plus the account crit bonus |
| M02 | Dome Veil (was Eclipse) | 21000 | 1.00 | 21000 | Every 15 s, for 5 s, all enemies take +50% damage (+25% bosses) from every die's direct hits |
| M03 | Oath Chain (was Gavel) | 21000 | 1.00 | 21000 | Merge two Gavels: Duel locks 2 random opponent dice for 5 s. Solo / Co-op: every Gavel merge gives ALL dice (teammate's too) +15% damage and +7.5% attack speed for the rest of the match, up to 100 merges |
| M04 | Trick Mask (was Harlequin) | 21000 | 1.00 | 21000 | Merge two Harlequins: Duel knocks the opponent's 2 highest-pip dice down to a random lower pip. Co-op: 2 random dice on the teammate's board gain 1-2 pips (Solo: on your own board) |
| M05 | Hex Cleaver (was Marauder) | 21000 | 1.00 | 21000 | Merge two Marauders: Duel sends 6 Grunts into the opponent's lane. Solo / Co-op: pays MP worth 2 Summons |

M03-M05 are boss dice: they drop from the Cursed King, Court Jester and Goblin King (`Balance.BossDice`, `Balance.BossDieDrop`: 0.1% a boss kill up to wave 51, then +0.01% per wave, capped at 1%) and are never in the Roll pool, never featured and never in a shop, milestone or trophy-road random die.

## Secret

| ID | Name | Base | Attacks/s | DPS/pip | Ability |
|---|---|---:|---:|---:|---|
| S01 | Dawn Form (was Wyvern) | 37500 | 0.80 | 30000 | Shots pierce the next 5 enemies behind the target at full damage. Every 10 s Wyrmfire burns the whole lane for 5 s at 2% max HP per second (bosses 1%) |
| S02 | Doom Crown (was Doomsday) | 30000 | 1.00 | 30000 | Every 15th attack drains 10% of current health from every reachable enemy (2.5% on bosses), each chunk at most 50x the hit and never the last HP |

## Roll odds and featured dice

Roll odds per rarity (`Config/Roll.luau`, Standard pool, basis points): Common 58.89%, Rare 30%, Epic 10%, Legendary 1%, Mythic 0.1%, Secret 0.01%. Pity: the 1500th roll without a Mythic is a Mythic (`Pity`). Inside a rarity every grantable die has equal weight, so with the boss dice excluded a Common is 1 in 11, a Rare 1 in 7, an Epic 1 in 7, a Legendary 1 in 11, a Mythic 1 in 2 (M01, M02) and a Secret 1 in 2. The Roll menu's Featured banner rotates every 30 minutes (`Roll.FeaturedAt`: two Legendaries and, in the middle, one Mythic, seeded by the time slot, display only); `Pool.Featured` (Chrono, Astral, Forge) is the fallback. Full economy numbers are in BALANCING.md.

Saves: profile v11 / v12 retired earlier dice and moved saved copies, levels and mastery to same-rarity replacements; v13 moved Mirror to E02 and Gravity to E03 (`Rules/ProfileSchema.luau`, now version 18). Some retired ids (R06, R07, L03-L06) were later reused by the new dice; the migrations only touch saves older than those versions.

## Classes (die upgrades)

Every die levels up to class 15: class = level + the rarity's offset (Common 0, Rare 2, Epic 4, Legendary 6, Mythic 8, Secret 10), so a rarer die starts at a higher class with fewer levels (Common 15, Rare 13, Epic 11, Legendary 9, Mythic 7, Secret 5). `Config/Progression` holds the copies per step per rarity (totals 456 / 145 / 53 / 19 / 6 / 4) and the gold per class (totals 62,090 / 62,075 / 62,000 / 61,700 / 60,500 / 56,000). Hit damage grows evenly to x6 (+500%) at the top level (`Progression.DamageMul`, `DieLevel.DamageBonus`). Each level also adds account crit damage (`Progression.Crit`, summed over all owned dice, `Upgrade.CritBonus`). `Upgrade.Die` spends the copies and the gold together. A match plays each die at its owner's level (except Duel).

Per-class ability scaling (`Config/DiceClasses`, class 1 = base). Owner's class table for C01-C07, R01-R05, E01, E03, L01, L02, M01, S01; the comments mark C08-C11, E11-E14, L03-L11, M02-M05 and S02 as tune guesses (the L03-L06 / M03-M05 comment still says "not released yet", which is stale). Scaling dice: C01 Grunt bonus, C02 proc every 6/5/4/3 hits (class 5/10/15), C03 armor bonus, C04 other-enemy chance 50% to 100%, C06 slow and duration, C07 chain every 4/3/2 (class 8/15), C08-C11 perk, R01 slow chance and freeze every 8/7/6/5, R02 cascade grows to 4 chained enemies (class 9, 15), R03 3/4/5 bolts (class 10/15), R04 duration and stacks 4/5/6/7, R05 aura base, R06-R07 none (data only, shown values in Bag), E01 burn time, blast timer and radius, E03 pull timer, count and distance, E11-E14, L01 rift timer, radius, rewind cadence and cap, L02 free-die cadence and gap, L03-L06 fill bonus, L07-L11, M02 bonus, M03-M05 merge effect by step (class 12 / 15), S01 timer and burn, S02 chunk. Not scaled: C05 Longshot, E02 Mirror (damage only), M01 Astral (its Bag lines come from the config).

Note: R06 and R07 have Bag lines in `DiceClasses.shown` but no `scale` entry in the file, so they do not change with class (the Bag shows the base mark and kill bonus).

## Traits

Each owned die can hold one trait (`Dice[id].Trait`, plus a `StoredTrait` slot for swaps), rolled at the Trait NPC for 1 Trait Crystal (`Rules/Traits.Reroll`, remotes `TraitReroll` / `TraitSwap`). The trait is a permanent buff on that die type in every match except Duel. Definitions and odds are in `src/shared/TraitDefs.luau`: rarity weights Common 48.2, Rare 30, Epic 15, Legendary 4, Mythic 2.5, Secret 0.3 (percent); Common to Epic have five families (Sharp, Nimble, Siphon, Opener, Hunter) at three levels, then Executioner, Tunnel Vision, Pyre, Adrenaline (Legendary), Torment, Twin, Echo, Deathmark, Sovereign (Mythic), Overload and Fortune (Secret). Public availability: `FeatureLocks.TraitReroll` (currently unlocked).

## Asset deliverables

Each die needs UI art, a 3D breakdown sheet and a model; see [ART_PIPELINE.md](ART_PIPELINE.md). In code, per-rarity model data is in `src/client/Controllers/Dice/*ModelData.luau` (plus `New*ModelData`), models in `Shared/DiceAssets.luau`.
