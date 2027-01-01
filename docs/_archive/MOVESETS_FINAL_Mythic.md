# Mythic movesets, final (M01-M05)

Data: `src/shared/Movesets/Mythic.luau`. Row text is generated (PipText); the numbers below are the data's. Base rows are the `Config/Dice` descriptions (unchanged). Nothing is verified in Studio. Marker names: `Mv = "<Die>.<move>"` (framework section 12).

Sim (frac 0.5, deck = the die + C02-C05, 4 seeds, waves reached; starter deck C01-C05 for reference): hpMul 1.0 starter 14.8; M01 55, M02 44, M03 71, M04 37, M05 44. hpMul 0.1 starter 34.5; M01 78, M02 69, M03 93, M04 59, M05 63.

## M01 Twin Void (red/blue/purple orbs, Jujutsu Kaisen homage). Pilot: behaviour kept, text now has numbers
| Tier | Row |
|---|---|
| Base | Singularity (lone die 10x damage, 2x speed, 10% hits 20x), unchanged |
| Pip 3 | Every 2nd hit (blue): pull enemies 35% together in 8 studs. Every 2nd hit (red): 500% damage on the target |
| Pip 5 | Red within 2s of blue: purple blast 10 studs, 500%. Passive +20% damage, +10% attack speed |
| Pip 7 | All earlier +50% damage, +25% radius. Tap (45s cd, auto at 8 enemies or a boss): every enemy loses 4% max hp (boss 0.4%) |
| Evo 1 | Collapse gathers 100% first; every 12th hit a 10-stud ground zone for 4s, 100%/s |
| Evo 2 | Collapse leaves a 12-stud zone 6s, 150%/s, slow 30%; Duel: their lane +10% speed 1.5s |

VFX beats: `M01.gather` blue suck-in line (`Gt`), `M01.red` red orb detonation on `Tg`, `M01.purple` purple ring (`Ids`), `M01.collapse` full-lane purple beam (`Gt` for Evo 1, `Zn` scar Evo 2, `Pr.Kind=="Haste"` Duel), `M01.rift` (Evo 1) a dark tear on the front enemy with a zone (`Zn`).

## M02 Dome Veil (domain trap)
| Tier | Row |
|---|---|
| Base | Every 15s all enemies take 1.5x (bosses 1.25x) for 5s, unchanged |
| Pip 3 | Every 15s: slow 30% for 5s. Boss spawn (20s cd): enemies take +40% for 6s |
| Pip 5 | Each wave start: enemies take +30% for 4s. Passive: row +10% damage |
| Pip 7 | All earlier +50% damage. Tap (45s cd, auto): enemies +60% damage for 9s, bosses sealed 4s |
| Evo 1 | Every 15s: teammate dice +25% damage 5s |
| Evo 2 | Every 15s: curse 5s, +15% damage taken, 25% echoed later. Duel: silence opponent 3s on the Tap |

VFX beats: `M02.veil` purple dome pulse + floor sigil ring; `M02.snare` dome slams shut on a boss (`Tg`); `M02.opening` brief dome flicker per wave; `M02.closed` large dome, long, with seal glyph on bosses (`Pr.Kind=="Silence"` Duel); `M02.share` dome ring spreads to the teammate lane; `M02.echo` curse marks pulse once more at the end.

## M03 Oath Chain (binding vows)
| Tier | Row |
|---|---|
| Base | Gavel merge: Duel locks 2 dice 5s; Solo/Co-op stacking +15% damage, +7.5% speed to all (cap 100), unchanged |
| Pip 3 | Every 3rd hit: link 3 enemies sharing 30% for 5s. Merged into: that die +30% speed 6s |
| Pip 5 | Passive: row +10% damage, Power Ups 10% cheaper. Every merge: 0.5 summon back; Duel locks 1 die 2s |
| Pip 7 | All earlier +50% damage. Every merge: all dice +20% speed 8s. Tap (45s cd, auto): front enemy 800%, link 6, share 40% for 8s |
| Evo 1 | Every merge (20s cd): one pip to a teammate die |

VFX beats: `M03.bind` black chains between `Tg` and `Ids`; `M03.keep` chain wraps the merged die; `M03.payback` coin glint; `M03.sworn` ring + hammer thud, haste glow on all dice; `M03.verdict` giant chain strike on the front enemy then all links glow; `M03.share` a chain of light to the teammate board.

## M04 Trick Mask (trickster)
| Tier | Row |
|---|---|
| Base | Harlequin merge: Duel pips knocked down; Co-op/Solo raise 2 random dice 1-2 pips, unchanged |
| Pip 3 | Merged: swap places, +30% damage 5s. Every 5th hit (12s cd): copy a neighbour's die type for 6s |
| Pip 5 | Summon (20% chance): a wildcard. Passive: adjacent dice +15% speed |
| Pip 7 | All earlier +50% damage. Tap (45s cd, pick 2 dice): swap them, 1 free summon; Duel swaps theirs |
| Evo 1 | Teammate summon (15% chance): a wildcard |

VFX beats: `M04.trade` mask flash and two dice sliding past each other (`Sw`); `M04.disguise` mask swirl, die model swaps for 6s (`Mo`); `M04.wild` rainbow shimmer on the new die (`Cl`); `M04.swap` big purple mask and two-board shuffle (`Sw`, `Pr.Kind=="Swap"`); `M04.gift` shimmer on the teammate cell.

## M05 Hex Cleaver (perfect strike, black-flash style)
| Tier | Row |
|---|---|
| Base | Marauder merge: Duel sends 6 Grunts; Co-op pays 2 summons of MP, unchanged |
| Pip 3 | Crit: bleed 100%/s for 4s. Second crit within 2s: 800% perfect strike |
| Pip 5 | Kill: 50% of the overkill hits 3 enemies behind. Passive +15% damage |
| Pip 7 | All earlier +50% damage. Tap (45s cd, auto): 7 random slashes at 120% |
| Evo 1 | Tap: next shot crits; Duel: 3 half-health Grunts walk into their lane |

VFX beats: `M05.wound` red crack on `Tg`; `M05.perfect` black-red shockwave ring plus spark burst (the black flash); `M05.cleave` slash trails to `Ids`; `M05.dismantle` seven fast slashes, one per entry in `Ids`.

## Notes
Evo and tap rows are covered by `tests/luau/moveset_mythic.spec.luau` (deterministic smoke); the sim bot rarely reaches pip 7 so tap/evo counters there stay near zero.
