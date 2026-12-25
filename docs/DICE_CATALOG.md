# Dice catalog

77 dice, generated 2026-12-22 and extended 2026-12-25 (L09-L13, M07-M09, S05-S07) from `src/server/Config/Dice.luau` (the source of truth; `Dice.Types`). The table shows level-1 numbers and the pip 1-2 text. What a die gains at pips 3, 5 and 7 and when evolved is in `src/shared/Movesets/<Rarity>.luau`, and the game writes the player text from that data (`src/shared/PipText.luau`). The older 43-dice roster is in [_archive](_archive/DICE_CATALOG_43_DICE.md).

## Rules in code

- A loadout holds five distinct dice (`Deck.SIZE`); summons pick from them with equal probability.
- Attacks per second = `rate x pip` (`Balance.PipRate`). Damage per hit has no pip term.
- Hit damage = `max(1, floor(base x perks x class multiplier))` plus any flat proc (`Formulas.HitDamage`, `Match.ClassMul`). The class multiplier is x1 at level 1 and x6 at the top level, times the die's trait.
- Every shot crits on 3% (`Balance.Crit`) for 2x plus the account crit damage from die levels.
- Merge: same type and same pip, 1 to 6; the new type is re-rolled from the deck. Some dice have their own merge rule (Joker, Growth, Shapeling, Mender).
- Guardrails (`Rules/Abilities.luau`): slow cap 60% (bosses 50%), bosses never freeze or rewind, procs never trigger procs.
- Duel plays every die at level 1 with no trait and no crit bonus (`Match.NewDuel`).
- `Dice.Pending` holds 22 unreleased older designs. They cannot be rolled, owned or summoned.
- C14 Lucky Cat and R02 Bounty still promise cheaper Power Ups in their pip text. Power Ups were removed, so that part does nothing.

## Common (20)

| Id | Name | Base | Shots | Attacks/s | DPS per pip | Pips 1-2 |
|---|---|---:|---:|---:|---:|---|
| C01 | Manacite | 150 | 1 | 1.00 | 150 | Hits Grunts for 5% more damage. |
| C02 | Flurry | 85 | 1 | 1.75 | 149 | Strikes 1.75 times a second. Every 6th hit adds 75 flat damage. |
| C03 | Mauler | 285 | 1 | 0.55 | 157 | Slow, heavy hits, +12% damage to armored enemies. Tap (30s cd): smash 3 front enemies for 500%, stun 1.5s. |
| C04 | Venomfang | 65 | 2 | 0.95 | 124 | Fires 2 shots: one at the front enemy, one at a random living enemy. |
| C05 | Deadeye | 210 | 1 | 0.72 | 151 | Always aims at the enemy with the most health and deals 100% damage to bosses. |
| C06 | Ripple | 135 | 1 | 1.00 | 135 | Hits slow enemies by 15% for 1.5s. |
| C07 | Voltnap | 115 | 1 | 1.15 | 132 | Every few attacks chain to more enemies for 60% of the hit. |
| C08 | Feral | 75 | 2 | 1.00 | 150 | Two slashes per attack, each at a different enemy, 100% each. |
| C09 | Corvid | 150 | 1 | 1.00 | 150 | A crow dives at the front enemy for 100% damage. |
| C10 | Ribbonlash | 110 | 1 | 1.00 | 110 | Whip hits the front enemy, and the enemy behind it for 40%. |
| C11 | Hustle | 150 | 1 | 1.00 | 150 | Bolt 100%. Each hit +4% attack speed, max 5 stacks, 2s. |
| C12 | Telekin | 150 | 1 | 1.00 | 150 | Slap 100% on the front enemy. Every 5th hit: pull it back 4% (Boss 1%). |
| C13 | Paper Tag | 130 | 1 | 1.00 | 130 | Tag 80%. Tagged enemy takes +8% damage from all dice for 3s. |
| C14 | Lucky Cat | 273 | 1 | 0.55 | 150 | Slow, heavy hits that deal 60% more damage to Brutes and Bosses. |
| C15 | Shapeling | 150 | 1 | 1.00 | 150 | Hits roll 40–260%. PvE merge copies the highest-pip neighbour's type if possible. Result gains +20% damage for 5s. |
| C16 | Echo Fist | 120 | 1 | 1.00 | 120 | Punch, then an echo punch for 25% damage 0.35 s later. |
| C17 | Hushword | 115 | 1 | 1.00 | 115 | Shout ring: enemies within 6 studs of the target take 20%. |
| C18 | Glaive | 110 | 1 | 1.00 | 110 | Thrust hits the front enemy and 2 behind for 100%, 30%, 15%. |
| C19 | Mender | 120 | 1 | 1.00 | 120 | Spark 80%. PvE merge grants a random teammate die +1 pip and their board +12% speed for 4s. Solo buffs you. |
| C20 | Poppet | 150 | 1 | 1.00 | 150 | Nail 100% to the front enemy. |

## Rare (16)

| Id | Name | Base | Shots | Attacks/s | DPS per pip | Pips 1-2 |
|---|---|---:|---:|---:|---:|---|
| R01 | Verdict | 500 | 1 | 1.00 | 500 | Hits mark an enemy: it takes +8% damage from every die per stack, up to 3 stacks (bosses half). |
| R02 | Bounty | 500 | 1 | 1.00 | 500 | Enemies it kills pay 25% more MP. |
| R03 | Swarmer | 500 | 1 | 1.00 | 500 | Bites the front enemy. Every 3rd attack: a second ant hits another enemy for 60%. |
| R04 | Gate Hound | 185 | 3 | 1.15 | 638 | Three heads bite three different enemies when possible, 100% each. |
| R05 | Haze | 620 | 1 | 1.00 | 620 | Hits can slow enemies, and every few hits freeze a normal enemy for 0.6s. |
| R06 | Papilio | 560 | 1 | 0.85 | 476 | Hits stack poison (up to 4 stacks, 4s). A poisoned enemy that dies passes it on. |
| R07 | Taiko | 710 | 1 | 0.85 | 604 | Drum bomb: the target takes 100%, enemies within 6 studs take 35%. |
| R08 | Bamboo | 500 | 1 | 1.00 | 500 | Claw swipe slows the target 10% for 1.5s. |
| R09 | Silkflip | 500 | 1 | 1.00 | 500 | Whip 100%, chains to 1 more enemy for 60%. |
| R10 | Maleye | 500 | 1 | 1.00 | 500 | Gaze 100%. Curse: +8% damage taken 4s, 3 stacks. |
| R11 | Bassline | 500 | 1 | 1.00 | 500 | Note 100%. Every 4th shot: heavy note, 8 studs 70%, slow 25%. |
| R12 | Brolly | 500 | 1 | 1.00 | 500 | Throw 100% to the front enemy and 55% to the next. |
| R13 | Hemobow | 280 | 1 | 1.00 | 280 | Beam pierces 3 enemies behind for 30%, all bleed 10%/s for 3s. |
| R14 | Duskveil | 250 | 1 | 1.00 | 250 | Curtain zone: 8 studs, 3s, 40%/s, slow 15%, every 3s. |
| R15 | Clapswap | 340 | 1 | 1.00 | 340 | Clap hits the target and the next enemy for 70%. |
| R16 | Vowcoin | 700 | 1 | 0.80 | 560 | Heavy coin: 40% more damage, 20% slower. |

## Epic (12)

| Id | Name | Base | Shots | Attacks/s | DPS per pip | Pips 1-2 |
|---|---|---:|---:|---:|---:|---|
| E01 | Umbra | 3100 | 1 | 1.00 | 3100 | On summon or merge, copies the highest pip count on the board, minus 2. |
| E02 | Effigy | 3700 | 1 | 0.75 | 2775 | Slow stone bolt. +25% damage to armored enemies. |
| E03 | Rimelord | 2800 | 1 | 1.00 | 2800 | Ice arrow hits for 100%, slows 20% for 1.5s. |
| E04 | Ardent | 3950 | 1 | 0.75 | 2962 | Hits burn 3s. Detonate burns within 10 studs every 6s. PvE merge blasts all in reach for 300% plus 35%/s burn for 3s. |
| E05 | Penance | 2800 | 1 | 1.00 | 2800 | Flail hits the front enemy, and the enemy behind it for 30%. |
| E06 | Scargale | 1000 | 3 | 1.00 | 3000 | Three wind blades per attack, each at a different enemy, 100% each. |
| E07 | Grasp | 4600 | 1 | 0.70 | 3220 | Every 7s pulls 5 enemies back 12% of the lane. Bosses are slowed 35% instead. |
| E08 | Dissonance | 2800 | 1 | 1.00 | 2800 | Hit 100%, +1 note (max 6). At 6 notes: six ghosts strike random enemies for 50%, notes reset. |
| E09 | Snapfist | 7280 | 1 | 0.40 | 2912 | Slow heavy punch, then a bubble hits enemies within 5 studs for 20%. |
| E10 | Shadowpack | 2600 | 1 | 1.00 | 2600 | Two hounds bite alternately; each bite gives 4% speed for 4s, up to 3. |
| E11 | Soulmold | 2800 | 1 | 1.00 | 2800 | Every 4th hit deals 3% of the enemy's current health (a quarter of that on bosses). |
| E12 | Black Spark | 2000 | 1 | 1.00 | 2000 | Hits have a 20% chance of a flash for +200% damage. |

## Legendary (13)

| Id | Name | Base | Shots | Attacks/s | DPS per pip | Pips 1-2 |
|---|---|---:|---:|---:|---:|---|
| L01 | Carapax | 16000 | 1 | 1.00 | 16000 | Hits the strongest enemy. Every 5th attack: dive for 200% extra, stun 1s (not bosses). |
| L02 | Warchant | 15000 | 1 | 1.00 | 15000 | Fire blast: the target takes 100%, enemies within 8 studs take 30%. |
| L03 | Lunaris | 16000 | 1 | 1.00 | 16000 | Crescent hits the front enemy and splits to 2 more for 20%. |
| L04 | Dream Rail | 16000 | 1 | 1.00 | 16000 | While its whole row is full, every die in that row deals +40% damage and attacks 15% faster. |
| L05 | Gigabot | 16000 | 1 | 1.00 | 16000 | Stomp: the target takes 100%, enemies within 10 studs take 30%. |
| L06 | Phantom | 17000 | 1 | 1.00 | 17000 | Shot 100%. Ghost echo repeats every shot at 40%. |
| L07 | Sealcube | 22500 | 1 | 0.85 | 19125 | Every 10s a sealing field slows nearby enemies 60% for 4s (bosses 30%); every 3rd field also pushes them back 15%. |
| L08 | Arbiter | 22000 | 1 | 0.75 | 16500 | Hits teach it: +3% damage per hit on a kind, up to +30%. |
| L09 | Gavel | 21000 | 1 | 0.90 | 18900 | Gavel 100%. Every 5th hit: a verdict stuns 1s (not bosses), +12% damage taken for 4s. |
| L10 | Massfall | 22000 | 1 | 0.85 | 18700 | Falling star: the target takes 100%, enemies within 8 studs take 35%. |
| L11 | Framelock | 18000 | 1 | 1.20 | 21600 | Fast strikes 100%. Every 6th hit freezes the target 0.8s. Bosses are slowed 20% instead. |
| L12 | Marionette | 20000 | 1 | 1.00 | 20000 | Palm shot 100%. Every hit saves 1 energy, max 15: the cannon spends it. |
| L13 | Reefmaw | 19000 | 1 | 1.10 | 20900 | Biting fish 100%. Every 3rd attack the target is bitten again for 75%. |

## Mythic (9)

| Id | Name | Base | Shots | Attacks/s | DPS per pip | Pips 1-2 |
|---|---|---:|---:|---:|---:|---|
| M01 | Dreadwing | 28000 | 1 | 1.00 | 28000 | Breath hits the front enemy and 2 behind for 50%. Hit enemies get Dread: +15% damage taken 4s (bosses +7.5%). |
| M02 | Solstice | 30000 | 1 | 1.00 | 30000 | Sun slash pierces 2 more enemies for 15% and burns all it hits 5s. |
| M03 | Hellrush | 26000 | 1 | 1.00 | 26000 | Slash 100%. Each hit +5% attack speed, max 12 stacks. Every 12th hit: next shot crits. |
| M04 | Twin Void | 26000 | 1 | 0.80 | 20800 | Singularity: With exactly one Twin Void on your board, it deals 10× damage and attacks 2× as fast. 10% of those hits deal 20× damage. |
| M05 | Joker | 24000 | 1 | 1.00 | 24000 | Drag it onto any die with the same pips: Joker turns into that die and both stay. Joker on Joker merges for +1 pip. |
| M06 | Growth | 24000 | 1 | 1.00 | 24000 | Every 30s: +1 pip and it turns into a random die from your deck, even another Growth. Stops at pip 7. |
| M07 | Nullblade | 30000 | 1 | 1.00 | 30000 | Spear hits the strongest enemy. +40% damage to bosses. |
| M08 | Maelstrom | 27000 | 1 | 1.00 | 27000 | Spirit stream 100%. Every kill on your lane stores a spirit, max 20: each adds 2% damage. |
| M09 | Sevensplit | 28000 | 1 | 1.05 | 29400 | Blunt cut 100%. Every 3rd hit measures the target: +20% damage taken for 4s. |

## Secret (6)

| Id | Name | Base | Shots | Attacks/s | DPS per pip | Pips 1-2 |
|---|---|---:|---:|---:|---:|---|
| S01 | Abductor | 48000 | 1 | 0.80 | 38400 | Beam 100%, pulls target back 5% every 3s (Boss 1%). Every 12th hit: lift, pull 30% (never Boss), +200%. |
| S02 | Ruinshrine | 38000 | 1 | 1.00 | 38000 | Slash volley: the target takes 100% and 2 behind 25%, all bleed 8%/s for 3s. |
| S03 | Revenant | 45000 | 1 | 1.00 | 45000 | Shadow bolt. Every 15th hit: 10% current health from all enemies (bosses 2.5%). |
| S04 | Sanguine | 45000 | 1 | 1.00 | 45000 | Slash hits the front enemy and pierces 2 more for 40%. |
| S05 | Soulbound | 46000 | 1 | 1.00 | 46000 | Sworn blade 100%. Tap (45s cd): the queen arrives, all dice +80% damage 10s, strongest enemy takes 800%. |
| S06 | Caldera | 44000 | 1 | 1.00 | 44000 | Lava bomb 100%. Every hit burns the target for 25% per second for 5s. |
