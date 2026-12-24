# Evolution materials, Challenges and Ranger

Source of truth: `src/server/Config/EvoMats.luau` (items, recipes, relic drops), `Config/Challenges.luau` (tiers, drops), `Config/Ranger.luau`.
Universal materials are seven essence stones: ONE icon (a jagged glowing crystal shard), recoloured. Only the colour changes.

## Essence stones (icon list)
| Id | Name | Rarity | Colour |
|---|---|---|---|
| EssenceViolet | Violet Essence | Epic | violet purple |
| EssenceAmber | Amber Essence | Legendary | bright orange |
| EssenceAzure | Azure Essence | Legendary | sky blue |
| EssenceJade | Jade Essence | Legendary | emerald green |
| EssenceCrimson | Crimson Essence | Legendary | blood red |
| EssencePearl | Pearl Essence | Legendary | silver white |
| EssencePrismatic | Prismatic Essence | Mythic | rainbow, shifting through every colour |

## Die items (Ranger drops)
| Id | Name | For | Rarity | Flavour | Colour scheme |
|---|---|---|---|---|---|
| RelicL01 | Ant King's Jaw | Carapax | Legendary | A pincer torn from the king of the ants | jade green + bronze |
| RelicL02 | Orc Shaman Tusk | Warchant | Legendary | A war shaman's tusk, still warm with fire | blood red + iron grey |
| RelicL03 | Six-Eyed Moon | Lunaris | Legendary | A crescent blade shard that watches back | silver + pale violet |
| RelicL04 | Dream Ticket | Dream Rail | Legendary | A punched ticket for the train nobody wakes from | indigo + soft cyan |
| RelicL05 | Kaiju Reactor | Gigabot | Legendary | The power core of a giant kaiju suit | steel blue + orange glow |
| RelicL06 | Stray Soul | Phantom | Legendary | A spirit that slipped out of its body | smoke grey + ghost white |
| RelicL07 | Prison Eye | Sealcube | Legendary | The eye of a cube that seals anyone it sees | gold + deep blue |
| RelicL08 | Adapting Wheel | Arbiter | Legendary | An eight-spoke wheel that turns after every hit | emerald + white |
| RelicL09 | Judge's Gavel | Gavel | Legendary | A gavel that has never let the guilty walk | walnut brown + brass |
| RelicL10 | Star Core | Massfall | Legendary | A pebble that weighs as much as a star | rose pink + white glow |
| RelicL11 | Last Film Reel | Framelock | Legendary | A reel where every second has the same number of frames | cyan + film black |
| RelicM01 | Dragon's Wrath | Dreadwing | Mythic | A fang from the dragon that burned nations | black + ember orange |
| RelicM02 | Sun Earrings | Solstice | Mythic | Rising-sun earrings passed down with the first dance | sun gold + white flare |
| RelicM03 | Turbo Mask | Hellrush | Mythic | A cursed mask for those who outrun ghosts | magma red + black |
| RelicM04 | Void Blindfold | Twin Void | Mythic | It hides eyes that see the infinite | violet + black, two-tone |
| RelicM05 | Wild Card | Joker | Mythic | A card that shows whatever face you need | hot pink + black, gold star |
| RelicM06 | World Seed | Growth | Mythic | A seed that never stops growing | leaf green + warm gold glow |
| RelicM07 | Broken Chain Link | Nullblade | Mythic | A link of the endless chain that bound a hunter's spear | dark steel + jade green |
| RelicM08 | Spirit Orb | Maelstrom | Mythic | A black orb that tastes of everything it swallowed | indigo + black swirl |
| RelicS01 | Saucer Beacon | Abductor | Secret | It calls the mothership down | toxic teal + lilac |
| RelicS02 | Cursed Finger | Ruinshrine | Secret | A finger of the king of curses | ruby + cracked stone grey |
| RelicS03 | Shadow Crown | Revenant | Secret | The crown of the monarch of shadows | black + purple flame |
| RelicS04 | Knight's Plume | Sanguine | Secret | The red plume of the blood-red commander | crimson + gold trim |
| RelicS05 | Promise Ring | Soulbound | Secret | A silver ring that still holds its promise | silver + soft violet glow |

## Economy
- Every evolution = Violet + Legendary essence (2 colours for Legendary dice, 3 for Mythic / Secret) + Prismatic (Mythic / Secret) + the die's own item + gold. Two Legendary dice may share a pair of Legendary colours; their own item tells them apart.
- Challenges drop the essence; Ranger drops the die items, so a die can never be evolved from Challenges alone.
- Each challenge picks its own random map, modifier and essence. Half-hourly: Violet 20% (1), 2-3 Legendary kinds at 80% (1-2 each), Prismatic 10% (1), 1 trait reroll, 500 gems. Daily (x3/day): Violet 6-8 (sure), 2-3 Legendary kinds (sure, 1-4 each), Prismatic 80% (1-2), 5 trait rerolls, 2,500 gems. Weekly (25 trait rerolls, 10,000 gems): Violet 28-36, every Legendary 5-7, Prismatic 1-2 (all sure).
- Cheapest evolution (Legendary: 18 Violet, 5 + 5 Legendary) is about 3-4 dailies on average and never a single one (`challenges.spec` enforces it).
- The raid drops one evolution material: the Emperor's Heart (`EmperorHeart`, 3 on the week's first clear, 1 after). Ruinshrine's SECOND evolution needs 12 of them (`EvoMats.Raid`).
- Die items drop at every Ranger level of the world the die is themed on (`HOME` in EvoMats). A locked world's items cannot be earned until it opens.
- Die item chance per Ranger clear at level 1 / 2 / 3: Legendary 25 / 30 / 35%, Mythic 10 / 12 / 14%, Secret 3 / 4 / 5%. Needed: Legendary 3, Mythic 4 / 8, Secret 5 / 8.
