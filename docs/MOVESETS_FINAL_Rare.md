# Rare movesets, final (R01-R07)

Data: `src/shared/Movesets/Rare.luau`. Text is generated from it (PipText). Not verified in Studio. Marker names are `"<Die>.<move>"` (framework section 12); a ground zone adds `Zn` and ends with `"<Die>.zoneEnd"`. Pip 3-4 = two new abilities, pip 5-6 = a passive plus a second ability, pip 7 = capstone (scale plus signature). Rare dice have no Evo.

Base rows (pip 1-2) are the die's Config/Dice core, unchanged (R03, R04, R05 descriptions need a number, see MOVESET_GAPS_Rare.md).

## R01 Mist Veil (frost control, Moonlit Mountain)
| Tier | Row |
|---|---|
| pip 3 | `brittle`: 3rd hit in a row, enemy takes +20% damage 4s. `rime`: on crit freeze 1s (boss slowed 20%). |
| pip 5 | `patch`: every 10s a mist zone at the front (12 studs, 5s, 30% damage/s, slow 40%). `chill`: passive +15% damage, +20% vs Bosses. |
| pip 7 | Scale +50% damage, +25% duration. `fog` Tap, 40s cd (auto): freeze all 2.5s (bosses slowed 40%), all enemies +25% damage taken 6s. |

VFX beats: `R01.brittle` cracked-ice overlay on target; `R01.rime` flash frost bloom; `R01.patch` + `Zn` pale mist pool on the lane; `R01.fog` full-lane white-blue wash with ice crystals.

## R02 Moon Slash (crescent cascade, Moonlit Mountain)
| Tier | Row |
|---|---|
| pip 3 | `split`: on crit chain 2 enemies for 100%. `fullmoon`: every 5th hit hits every enemy for 50%. |
| pip 5 | `waxing`: passive +15% damage, +10% attack speed. `spill`: on kill, 3 enemies behind take 60% of the overkill. |
| pip 7 | Scale +50% damage, targets x2 (chain 4, spill 6). `rain` every 16s: one random enemy per pip takes 180% (7 crescents). |

VFX beats: `R02.split` second crescent forks; `R02.fullmoon` huge silver arc across the lane (Ids = all hit); `R02.spill` arc continues behind the kill; `R02.rain` seven falling crescents (one per victim in `Ids`).

## R03 Gale Cut (wind volley, Moonlit Mountain)
| Tier | Row |
|---|---|
| pip 3 | `shove`: 30% of hits push the target back 4% of the lane. `cyclone`: every 5th attack hits 5 random enemies for 150%. |
| pip 5 | `tornado`: every 10s a ground tornado at the front (10 studs, 5s, 120% damage/s, slow 20%). `breeze`: passive +12% attack speed. |
| pip 7 | Scale +50% damage, targets x2 (cyclone 10). `tailwind`: on every merge adjacent dice +30% attack speed 6s. `squall` every 20s: rewind the lane 10%, hit all for 200%. |

VFX beats: `R03.shove` gust pop at target; `R03.cyclone` blades fan to each victim; `R03.tornado` + `Zn` green swirl on the lane; `R03.tailwind` wind streak over `Cl`-less neighbours; `R03.squall` lane-wide gale sweep.

## R04 Wisteria (venom, Moonlit Mountain; core and look kept)
| Tier | Row |
|---|---|
| pip 3 | `bloom`: on kill a 9-stud petal burst for 120%. `venom`: every 5th hit poison 20% damage/s for 6s. |
| pip 5 | `numb`: 4th hit in a row stuns 1.5s (not bosses). `toxin`: passive +10% damage, +30% vs Brutes. |
| pip 7 | Scale +50% damage, +25% duration. `nightbloom` every 20s: poison every enemy 30% damage/s for 8s. |

VFX beats: `R04.bloom` lime petal burst at the dead enemy; `R04.venom` bubbling dose on target; `R04.numb` violet paralysis ring; `R04.nightbloom` wisteria blossoms bloom over every enemy (Ids = all).

## R05 Lantern (support, Moonlit Mountain)
| Tier | Row |
|---|---|
| pip 3 | `kindle`: each wave start adjacent dice +25% damage 10s. `beacon`: on every summon the new die +40% attack speed 5s. |
| pip 5 | `glow`: passive +10% attack speed for the row. `guide`: each wave start teammate dice +15% attack speed 10s (Solo: your own). |
| pip 7 | Scale +50% buffs, +25% duration. `festival` Tap 40s cd (auto): all dice +40% speed, teammate +30%, 8s. `relay`: when the teammate merges all dice +20% damage 5s. |

VFX beats: `R05.kindle` warm light to `Cl` neighbours; `R05.beacon` spark onto the summoned die; `R05.guide` lantern light sent across to the teammate board; `R05.festival` all lanterns rise; `R05.relay` pulse across the board.

## R06 Rank Mark (grading and execution, Rift Dungeon)
| Tier | Row |
|---|---|
| pip 3 | `rankup`: 3rd hit in a row, 10-stud blast for 100% (the mark reaches 3 stacks). `pass`: on kill 2 enemies behind take 80% and +15% damage taken 5s. |
| pip 5 | `graded`: passive +10% damage, +30% vs Brutes and Bosses. `exam`: when a Boss spawns it takes +20% damage for 10s. |
| pip 7 | Scale +50% damage, +25% duration. `judgement` Tap 30s cd (auto): enemies under 15% health die (bosses lose 4% max hp). |

VFX beats: `R06.rankup` rank letter climbs on target then blast; `R06.pass` grade glyph hops to `Ids`; `R06.exam` big S-rank stamp on the boss; `R06.judgement` red verdict line across the lane, victims fade.

## R07 Loot Pouch (economy, Rift Dungeon)
| Tier | Row |
|---|---|
| pip 3 | `stipend`: each wave start +0.5 summon of MP. `bounty`: killing Brutes and Bosses +1 summon of MP. |
| pip 5 | `haggle`: passive +10% damage, Power Ups 15% cheaper. `freebie`: every 10th kill on the lane makes the next summon free. |
| pip 7 | Scale +50% buffs, 20% shorter cooldowns. `spoils` every 20s: +2 summons of MP for you, +1 for the teammate. `jackpot` Tap 50s cd (auto): the next 3 summons are free. |

VFX beats: `R07.stipend` coins drop onto the pouch; `R07.bounty` coin burst at the kill; `R07.freebie` chest pop with free-summon tag; `R07.spoils` coins fly to you and across to the teammate; `R07.jackpot` coin shower over the board.

## Simulator (6 seeds, frac 0.5, deck [die, C01-C04] against base [C01-C05])
Mean wave reached: hpMul 1.0 base 14.8, R01 20.3, R02 22.3, R03 21.2, R04 20.5, R05 21.0, R06 20.8, R07 19.2. hpMul 0.1 base 34.0, R01 35.3, R02 37.5, R03 37.5, R04 36.8, R05 39.3, R06 38.3, R07 35.7. No outlier (all within 1.3-1.5x of base at hpMul 1.0, R02 highest, R07 lowest). The sim bot rarely reaches pip 7, so the capstone rows are proven by `tests/luau/moveset_rare.spec.luau` (pip 7 scenario), not by the sim.
