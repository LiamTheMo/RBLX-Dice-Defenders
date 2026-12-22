# Evolution materials, Challenges and Ranger

Source of truth: `src/server/Config/EvoMats.luau` (items, recipes, relic drops), `Config/Challenges.luau` (tiers, drops), `Config/Ranger.luau`.
Theme: colour-forged "sunsteel" (blades take the colour of whoever wields them).

## Items (icon list)
| Id | Name | Rarity | Colour scheme |
|---|---|---|---|
| OreCrimson | Crimson Ore | Epic | red, glowing ember veins |
| OreAzure | Azure Ore | Epic | deep blue, cool water-light veins |
| OreJade | Jade Ore | Epic | green, wind-swirl veins |
| OreAmber | Amber Ore | Epic | yellow-gold, crackling spark veins |
| CoreSolar | Solar Core | Legendary | orange-gold sphere, white-hot centre |
| CoreLunar | Lunar Core | Legendary | silver sphere, pale violet glow |
| CoreTempest | Tempest Core | Legendary | teal-white sphere, swirling cloud |
| CoreAbyss | Abyss Core | Legendary | purple-black sphere, magenta rim light |
| HeartDawn | Dawn Heart | Mythic | rainbow prism heart, white-gold halo |
| HeartEclipse | Eclipse Heart | Mythic | black heart, crimson corona |
| Relic<die> | <Die> Sigil | die rarity | one per evolvable die, see EvoMats RELIC_LOOK (16 relics) |

## Economy
- Every evolution = 2 ores + 2 cores (+ 1 heart for Mythic/Secret dice) + the die's own relic.
- Challenges drop ores, cores, hearts. Ranger drops relics. A die can therefore never be evolved from Challenges alone.
- Daily (x3/day): every ore 3-4, every core 1-2 (sure), one heart 10%. Half-hourly: ore 10%, core 3%, heart 0.3%, 1 copy. Weekly: ore 14-18, core 5-7, hearts 50% x1-2.
- Cheapest evolution (Legendary stage 1: 9+9 ore, 5+5 core) is about 3 dailies on average and can never be done in fewer than 3 even with perfect rolls (spec `challenges.spec` enforces this for ores and cores).
- Relic chance per Ranger clear: Legendary dice 25% (level 1), Mythic 12% (level 2), Secret 5% (level 3). Relics per evolution: Legendary 3, Mythic 4 / 8, Secret 5 / 8.
