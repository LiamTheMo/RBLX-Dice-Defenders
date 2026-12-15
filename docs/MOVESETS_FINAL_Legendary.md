# Legendary movesets L01-L11 (final data, 2026-12-15)

Data: `src/shared/Movesets/Legendary.luau` (every number lives there). Row text is generated (`PipText`); the rows below are the generated text. Pip 1-2 is each die's own core (`Config/Dice.luau`). Markers: `<Die>.<move>` records on `out.F` (framework section 12); extras `Zn` zone, `Cl` cells, `Sw`, `Mt` meters. **Nothing here is verified in Studio.** Sim: starter deck with the die in place of C01 reaches roughly 2x the all-Common starter's wave at hpMul 0.1 (L01 71, L04 71, L05 71, L03 68, L06 70, L07 70, L08 69, L10 64, L09 63, L11 63, L02 56, starter 35); no die is an outlier among peers.

## L01 Time Seal (Cursed City) - boss rift, panic freeze, Time Stop
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Boss spawn: freeze 3s, boss slow 40%, seal boss abilities 6s. Every 8th hit: pull target back 6% of the lane | `L01.seal` blue clock opens over the boss; `L01.stutter` target blinks back |
| 5 | Life lost (30s cd): freeze all 2s, bosses slowed 30%. Passive +15% attack speed | `L01.panic` grey wash, all enemies stop |
| 7 | x1.25 buffs/duration, x1.5 pull. Tap (45s cd, auto at 8 enemies or a boss): freeze all 3s, bosses slowed 50%, all dice +40% speed 4s | `L01.stop` world desaturates, clock ring over the board |
| Evo 1 | Time Stop ends with a pull of 10% of the lane | same marker, `Ids` are the pulled |
| Evo 2 | Time Stop resets all timers; Duel: silences the opponent 2s | `Pr.Kind == "Silence"` |

## L02 Spiral Gear (Spiral Town) - merges, wildcards, pip lift, spiral turn
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Every merge: refund 0.5 summon. Every 6th summon: wildcard die | `L02.rebate` coin flick; `L02.wild` the new die spirals (`Cl`) |
| 5 | Merge (20%): result +1 pip. Passive +15% attack speed to neighbours | `L02.lift` gear ripple on the result cell |
| 7 | x1.5 buffs. Tap (40s cd, auto): rotate this row 1 cell, row +50% damage 8s | `L02.turn` row slides (`Cl` first/last cell), neon gears |
| Evo 1 | Each wave start: 1 free basic die | `L02.infinite` (`Cl`) |

## L03 Beam Line (Spiral Town) - row fire
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Every 6s: hit all enemies 60%. Crit: pierce 3 enemies 100% | `L03.beam` full-lane cyan beam; `L03.bore` pierce line |
| 5 | Every 5th hit: row +40% damage 4s. Passive +15% damage to the row (full row) | `L03.sync` row tiles flash together (`Cl`) |
| 7 | x1.5 damage, x2 targets, x1.25 duration. Full row, every 8th hit: all enemies +20% damage taken, hit all 150% | `L03.fullbeam` double-width beam |
| Evo 1 | Row Sync also gives the teammate's dice +20% speed 4s | `L03.sync` |

## L04 Sky Spire (Spiral Town) - smite
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Enemy at 50% of the lane (4s cd): 250% damage + stun 1s. At 90% (8s cd): 400% | `L04.pillar`, `L04.last` pink pillar on `Ids[1]` |
| 5 | Kill: 8-stud zone, 4s, 50% damage/s, slow 25%. Passive +30% vs Brutes and Bosses | `L04.linger` + `Zn` start, `L04.zoneEnd` |
| 7 | x1.5 damage, x1.25 duration, x1.5 radius. Every 20s: toughest enemy 800% + stun 2s | `L04.strike` large pillar |
| Evo 1 | Life lost: 300% to all, restore 1 life (max 2 per match) | `L04.save` flare over the lane |

## L05 Rune Grid (Rift Dungeon) - whole board
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Every summon: all dice +15% speed 3s. Wave start: all dice +20% damage 8s | `L05.light` rune tiles light in turn; `L05.level` |
| 5 | Every merge: refund 0.5 summon. Passive +20% damage / +10% speed to all while the board is full | `L05.refund` |
| 7 | x1.5 buffs/duration. Full board, every 10th hit (15s cd): all dice +50% damage 6s, hit all 200% | `L05.overload` board-wide flash |
| Evo 1 | Teammate summon: teammate dice +15% speed 3s | `L05.link` |

## L06 Shrine Gate (Cursed City) - variety
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Summon with 3 types: refund 0.5. Every 4th hit: 8-stud blast 120% + bleed 30%/s 4s | `L06.offer`; `L06.cut` red-white slash rain |
| 5 | Every merge: 2 random dice +25% damage 4s. Passive +10% damage with 4 types | `L06.bless` (`Cl`) |
| 7 | x1.5 damage, x1.25 duration/buffs. Every 12th hit (25s cd): lane-wide zone 70 studs, 6s, 80%/s, slow 20% | `L06.shrine` torii gate + barrier (`Zn`) |
| Evo 1 | The domain silences a Duel opponent 2s and gives the teammate +20% speed 6s | `Pr.Kind == "Silence"` |

## L07 Rank Break (Rift Dungeon) - armour breaker
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | 3rd hit in a row: +15% damage taken 4s. Crit: curse 5s, +10% per stack (3), echoes 50% | `L07.crack` purple crack web grows; `L07.scar` |
| 5 | Kill: 8-stud blast 150%. Passive +15% damage, +10% speed | `L07.shock` |
| 7 | x1.5 damage/radius, x1.25 buffs. Tap (45s cd, auto): toughest enemy +30% damage taken 6s, then hit 800% | `L07.collapse` shatter burst on the toughest |
| Evo 1 | The streak curse lasts 30s and stacks 3 times | `L07.crack` |

## L08 Bamboo (Moonlit Mountain) - growth
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Enemy at 50% (5s cd): bamboo patch 10 studs, 5s, slow 30%, 30%/s. Every 6th hit: pierce 2 enemies 80% | `L08.grove` + `Zn`; `L08.shard` |
| 5 | Wave clear: refund 1 summon. Passive +10% speed | `L08.harvest` leaves |
| 7 | x1.5 damage/duration/radius. Every 15s: root every enemy 2s (once per enemy, never bosses), hit all 150% | `L08.forest` bamboo grows across the lane |
| Evo 1 | Wave clear: teammate dice +15% damage 30s | `L08.ancient` |

## L09 Orb Web (Spiral Town) - links
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Every 4th hit: linked enemies 80% + slow 20% 2s. Every 4th spawn: link 3 enemies at 20% for 6s | `L09.pulse` orb network pulses; `L09.snare` |
| 5 | Any kill: linked enemies 200%. Passive +10% speed to the row | `L09.burst` |
| 7 | x1.5 damage, x1.5 links, x1.25 pull/duration. Every 12s: pull together 60%, link 6 at 30% for 8s, all 150% | `L09.reel` strands reel in (`Gt`) |
| Evo 1 | The reel also detonates: all enemies 200% | `L09.reel` |

## L10 Dusk Prism (Cursed City) - reset
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Every 3rd attack: 2 random enemies 80%. Crit: neighbours +15% speed 3s | `L10.split` red/blue rays; `L10.flash` |
| 5 | Every 10s: repeat a neighbour's last move. Passive +12% speed to neighbours | `L10.echo` mirrors the copied move's marker |
| 7 | x1.5 damage/buffs, x2 targets. Tap (40s cd, auto): reset all timers, all dice +40% damage 5s | `L10.reset` flash ring, board-wide |
| Evo 1 | Also resets the teammate's timers | `L10.reset` |

## L11 Gate Vault (Rift Dungeon) - economy (meter `bank`, max 20)
| Tier | Rows (numbers) | VFX beats (Mv) |
|---|---|---|
| 3 | Wave clear: refund 1 summon. Boss kill: refund 2 summons | `L11.loot`, `L11.bounty` gold coins |
| 5 | Every Power Up: +2 bank. Passive: Power Ups cost 25% less | `L11.bank` (`Mt.bank`) |
| 7 | x1.5 damage. Tap (30s cd, needs 6 bank, auto at 8 enemies, a boss or a full bank): all enemies 200% +50% per bank, bank spent | `L11.vault` door opens, gold beam |
| Evo 1 | Teammate Power Ups add +1 bank | `L11.shared` |

Markers that carry the sim damage: Zone ticks log as `<Die>.zone` in `mvStats` (not a marker).
