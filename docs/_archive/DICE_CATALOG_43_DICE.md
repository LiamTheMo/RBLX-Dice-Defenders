# Dice catalog

The source of truth is `src/server/Config/Dice.luau` (`Dice.Types`). Class scaling is in `src/server/Config/DiceClasses.luau`, rule code in `src/server/Rules/Abilities.luau` and `src/server/Rules/NewDice/`. Display names, colours and rarities for the client are in `src/shared/Display.luau`. Dice ids are stable and shared by art, config and saved profiles.

> **Names (2026-12-15):** display names follow the anime reskin ([DICE_NAMES_V2.md](DICE_NAMES_V2.md)). Table rows show the new name with the old one in brackets; the prose below still uses the old names. Ids and numbers are unchanged.

**Roster: 43 dice.** 11 Common (C01-C11), 7 Rare (R01-R07), 7 Epic (E01-E03, E11-E14), 11 Legendary (L01-L11), 5 Mythic (M01-M05) and 2 Secret (S01-S02). `Dice.Pending` is empty: every designed die is released (the `RELEASED` list in `Config/Dice.luau`). The starter deck is C01 to C05 (`Dice.Deck`). Numbers below are level-1 values from config; a die's table row is its class-1 state.

## Rules in code

- A loadout holds up to five distinct dice (`Deck.SIZE`); a match needs five equipped dice per player and summons from them with equal probability.
- Attacks per second = `rate x pip` (pips 1 to 7, `Balance.PipRate`). Damage per hit has no pip term. Each pip is its own shooter; `Balance.MaxAttacksPerTick` (8) bounds attacks per die per simulation step.
- Hit damage = `max(1, floor(base x perks x class multiplier))` plus any flat proc (`Formulas.HitDamage`, `Match.ClassMul`). The class multiplier is the die level's `Progression.DamageMul` (x1 at level 1, x6 at the top level) times `1 + the die's trait Dmg` (see Traits). The in-match Power Up was removed; dice whose rows discount or bank Power Ups (Vault family) have no effect from that part of their text.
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

Each die needs UI art, a 3D breakdown sheet and a model; see [ART_PIPELINE.md](../ART_PIPELINE.md). In code, per-rarity model data is in `src/client/Controllers/Dice/*ModelData.luau` (plus `New*ModelData`), models in `Shared/DiceAssets.luau`.

## World 1 movesets (2026-12-16, current roster ids)

The tables above are the retired 43-die roster (ids and names changed with the v3 roster, `DICE_ROSTER_V3.md`). The seven World 1 dice below have real movesets now (`src/shared/Movesets`, spec `tests/luau/moveset_w1_new.spec.luau`); design, numbers and deviations: [DICE_MOVESETS_W1_NEW.md](../DICE_MOVESETS_W1_NEW.md). Core = pip 1-2 (`Config/Dice.luau`).

| Id | Die | Base x rate | Core (pip 1-2) | Pip 3 | Pip 5 | Pip 7 |
|---|---|---|---|---|---|---|
| R03 | Swarmer | 500 x 1.00 | every 3rd attack a second ant bites another enemy for 60% | kill: 2 ants 70%; every 5th hit bites 2 behind 90% | summon: +25% speed 4s; +12% speed | colony every 10s: 8 ants 120% |
| E02 | Effigy | 3700 x 0.75 | +25% vs armored | every 6s smash front 150%, freeze 1.5s, +25% taken; lane 80%: freeze 1s | held kill pays 0.1 summon MP; every 9s smash 2 front; +15% dmg | every 5th kill: root all 1.5s, +20% taken 4s |
| E03 | Rimelord | 2800 x 1.00 | arrow slows 20% 1.5s | every 4th hit ice spikes; crit freeze 1.2s | +60% hit on slowed; boss spawn seal 5s +15%; +10% speed | every 6th hit chain 4; Tap: freeze all 2s, 150%, +20% taken |
| L01 | Carapax | 16000 x 1.00 | hits the strongest; every 5th attack dive +200%, stun 1s (not bosses) | kill +1 devour (Brute +2); molt: a life back (max 2) | wave: free die; +5% per devour; wing slash; +15% dmg +5% speed | second free die; Tap (3 devour): 600% +80% per devour, +40% dmg 8s |
| L02 | Warchant | 15000 x 1.00 | target 100%, enemies within 8 studs 30% | every 6th hit pull together + 120% blast; wave: all dice +15% 10s | every 12s fire column + burn; +15% dmg | Tap: pull the lane, 250% all, slow 40% |
| M01 | Dreadwing | 21000 x 1.00 | breath: front 100%, 2 behind 50%, all get Dread +15% taken 4s (bosses +7.5%) | Dread kill chains 2 at 60% and spreads Dread | Dread enemies 15% slower; +15% dmg | every 8th hit: all +30% taken 5s and 100%; Evo 1 / 2: Dread 20% / 25% |
| S03 | Revenant | 30000 x 1.00 | every 15th hit: 10% current health from all (bosses 2.5%) | every 5th kill a shadow ally (max 3); life lost: 4% current from all | all dice +10% dmg +6% speed; boss spawn +20% taken 8s, sealed 4s | Tap: 11s surge, each kill sends a shadow 11% of the fallen's max health |

## World 1 leftovers and World 2 movesets (2026-12-16, current roster ids)

R04 Gate Hound (rewritten, the old wind kit is gone), S04 Sanguine and nine World 2 dice have real movesets now (`src/shared/Movesets`, specs `tests/luau/moveset_w1_extra.spec.luau` and `tests/luau/moveset_w2_new.spec.luau`); design, numbers and deviations: [DICE_MOVESETS_W1_EXTRA.md](../DICE_MOVESETS_W1_EXTRA.md) and [DICE_MOVESETS_W2_NEW.md](../DICE_MOVESETS_W2_NEW.md) (section "Implementation notes" of each). L04 Dream Rail also swaps its old Beam Line rows (`beam`, `bore`) for a train and a doze. Core = pip 1-2 (`Config/Dice.luau`).

| Id | Die | Base x shots x rate | Core (pip 1-2) | Pip 3 | Pip 5 | Pip 7 |
|---|---|---|---|---|---|---|
| R04 | Gate Hound | 185 x 3 x 1.15 | three bites on three different enemies | every 3rd attack: front, strongest, weakest bitten 110% and bleed; crit roots 1.5s | boss spawn: +15% taken 8s; kill: +15% speed (2 stacks); +12% dmg | every 8th attack 6 fangs 90%; Tap: three bites 400%, bleed |
| S04 | Sanguine | 30000 x 1.00 | slash pierces 2 more for 40% | kill: +1 oath (max 8); every 6th hit chain 3 | +4% dmg per oath; boss spawn: +20% taken, 20% slower; life lost: all 300%; +10% dmg +5% speed | every 9s 6 blades 75% +6% per oath; Tap: all oath 900% +40% each, weak foes fall |
| C08 | Feral | 75 x 2 x 1.00 | two slashes at two enemies | every 5th hit toughest + weakest 80%; ambush at 25% of the lane 200% (6s cd) | crit bleed; +12% dmg, +40% vs Runners | every 6th attack rush front 250%, bleed, knock back |
| C09 | Corvid | 150 x 1.00 | crow dives at the front enemy | every 6s mark the toughest +12% taken; every 3rd hit peck the weakest | wave: all dice +10% dmg (teammates +15%); boss spawn: all +20% speed | Tap: 4 crows, all enemies +20% taken, dice +20% speed |
| C10 | Ribbonlash | 110 x 1.00 | front 100%, the enemy behind 40% | every 3rd hit lash 4 behind 60%; crit chain 3 | kill: 3 behind take half the overkill; +10% dmg +5% speed | life lost: all 150% and a life back (once a match) |
| R07 | Taiko | 710 x 0.85 | drum splash 35% within 6 studs | every 4th hit 12-stud blast 150%, stun 0.5s; kill: +1 beat (max 4) | splash +10% per beat; merge: row +20% speed 6s; +12% dmg | Tap (4 beats): three blasts 200% on all, stun 1.5s |
| R08 | Bamboo | 500 x 1.00 | claw slows 10% for 1.5s | lane 50%: bite 80% + root (5s cd); every 4th hit burning blast | burning kill bursts 60% in 8 studs; wave clear: +20% dmg 40s | Tap: this die +50% 10s, all enemies burn |
| E05 | Penance | 2800 x 1.00 | front 100%, behind 30% | 3rd hit in a row on one enemy: curse (stacks 3, stores 30%); every 4th hit drag back | every 9s boulder strip; Brute/Boss spawn: curse; +15% dmg | Tap: front 1000%, long slowing strip |
| E06 | Scargale | 1000 x 3 x 1.00 | three blades at three enemies | crit: +20% taken, slow 20%; every 3rd attack toughest 500% | hits on weakened enemies repeat 80%; +10% dmg +15% speed | Tap: all 400%, +25% taken, own dice -15% speed 3s |
| L03 | Lunaris | 16000 x 1.00 | splits to 2 more for 20% | every 4th attack 4 crescents 40%; crit pierces 4 for 60% | every 12s toughest +25% taken (boss half); +20% dmg +10% speed | Tap: 9 crescents 200%, marks; Evo 1: bleed all, Tap finishes the weak |
| L04 | Dream Rail | 16000 x 1.00 | row fill (unchanged) | every 8s a train hits all 60% and pulls back; every 5th hit doze: stun 1.5s | row sync, line (unchanged) | full-row double beam (unchanged) |
| M02 | Solstice | 20000 x 1.00 | slash pierces 2 for 15%, burns what it hits | every 3rd attack 4 front slashes 20% + burn; kill: +8% speed | every 12th attack all 120%; +15% dmg +5% speed | Tap: stun all, -8% max health, burn; Evo 1 eightfold dance + a life; Evo 2 clear sight, execute |

## World 3 and World 4 movesets (2026-12-16, current roster ids)

Twenty-eight dice have real movesets now, plus the rewritten E11 Soulmold and L07 Sealcube (`src/shared/Movesets`, specs `tests/luau/moveset_w3_new.spec.luau` and `tests/luau/moveset_w4_new.spec.luau`); design, numbers and deviations: [DICE_MOVESETS_W3_NEW.md](../DICE_MOVESETS_W3_NEW.md) section 8 and [DICE_MOVESETS_W4_NEW.md](../DICE_MOVESETS_W4_NEW.md) sections 1a and 9. Per-die rows are generated in game from the data; the Config description is the core.

| World | Dice |
|---|---|
| 3 | C11 Hustle, C12 Telekin, C13 Paper Tag, R09 Silkflip, R10 Maleye, R11 Bassline, R12 Brolly, E08 Dissonance, E09 Snapfist (7280 x 0.40), L05 Gigabot, L06 Phantom, M03 Hellrush, S01 Abductor |
| 4 | C16 Echo Fist, C17 Hushword, C18 Glaive, C19 Mender, C20 Poppet, R13 Hemobow, R14 Duskveil, R15 Clapswap, R16 Vowcoin, E10 Shadowpack, E11 Soulmold (new palm-touch kit), E12 Black Spark, L07 Sealcube (new sealing-cube kit), L08 Arbiter, S02 Ruinshrine |

Open: R15 Clapswap scores low in the solo sim (-8 waves; the bot cannot use a board-shuffling die); C12, E10 and E11 are the highest in the sim (+5).
