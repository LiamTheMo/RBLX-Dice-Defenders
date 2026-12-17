# Dice charms (floating objects), O-030

Owner rule 2026-12-17: a floating charm exists only if the moveset needs a readable object (meter, counter, held resource, weapon that fires). Default REMOVE. Data: `DiceOverhaul.Charm` in `src/shared/DiceOverhaul.luau` (empty set); dice outside it load and attach no `<Id>_orn` (`DiceOverhaul.Orn` returns nil, `Visuals.attachOrnament` returns). The `<Id>_orn` assets, `OrnamentData.DATA` entries and OrnamentPlayer stay so a die can get a charm back by adding its id to `Charm`. Baked ornaments on the die body are unaffected.

| Die | Floating object | Ruling |
|---|---|---|
| C01 | none (baked only) | - |
| C02 | Flurry dagger | REMOVE: pure cosmetic; flurry hits read from VFX and the die's own recoil |
| C03 | Mauler frost hammer | REMOVE: the slam is a die animation + VFX, no meter |
| C04 | Venomfang drop cluster | REMOVE: poison is shown on the enemy, no die counter |
| C05 | Deadeye arrow | REMOVE: the reticle / mark is VFX on the target, the arrow holds no state |
| R01 | Verdict hex seal | REMOVE: hex marks live on enemies; the seal only glowed |
| R02 | Bounty coin trio | REMOVE: payout reads from the coin VFX / gold popups |
| R03 | Swarmer ant drone (ORN 1.6,3.4,1.69) | REMOVE: brood spawns are VFX, no counter |
| R04 | keystone (ORN -1.6,3.3,1.69) | REMOVE: glare is a VFX beam, no held resource |
| E01 | Umbra card pair | REMOVE: copy is a die-side flash, no stored count |
| E02 | Effigy praying hands | REMOVE: kneel / hold is on the enemy |
| E03 | Rimelord crown shards | REMOVE: chill aura is VFX, no count |
| L01 | Carapax wing pair | REMOVE: the devour counter is already the devour lights on the die seams (VFX), not the wings |
| L02 | Warchant staff + orb | REMOVE: chant buff is a board-wide VFX pulse, the staff holds no state |
| M01 | Dreadwing flame shard | REMOVE: Dread is a mark on enemies, not a die meter |
| S03 | Revenant halo | REMOVE: shadows are separate VFX allies; the halo is decor |
| S04 | Sanguine plumed helm | REMOVE the helm: the live mechanic, the oath blades, is the separate OathBlades VFX (stays, count from marker Mt.oath) |

Beats that anchor to the old charm hover point (`att_offset`) live in `Profiles/*.luau` and still need a die-body anchor: C01 ORN (baked outcrop, stays valid), C02 DAG, C03 HAM, C04 cluster (0,1.6,1.69), C05 arrow (1.6,0.95,1.5 top frame), E01 CARD, E02 HANDS, E03 SHARDS, L01 WINGS, L02 ORB, M01 SHARD, R01 ORN, R02 ORN, plus R03 ORN, R04 ORN and EYES, and any S03 / S04 constants. `DiceMoves.MAP` has no charm anchors; its `glow` steps (R01 pair, E01 extract, L01 apex, S03 muster, S04 oathedge / crimsonvow) are no-ops without a charm.
