# Dice names v2 (anime reskin)

Status: applied in code 2026-12-15. Display names only; ids (C01..S02), numbers and abilities are unchanged. Names are original homages to the world's reference (system/rank/gate hunters, moonlit blade forms, occult spirits, curses), none is a licensed name. Max 12 characters, unique across the roster. Icons: `Assets/UI/icons/dice/_v2/<ID>.png`, uploaded to group 33284082 and switched in `Sprites.Dice` (old ids kept in `Sprites.DicePrevious`).

| ID | Old name | New name | World | Why it echoes the reference | Icon motif |
|---|---|---|---|---|---|
| C01 | Pebble | Mana Shard | Rift Dungeon | Glowing mana stone, the loot of dungeon gates | purple crystal shard |
| C02 | Needle | Rift Dagger | Rift Dungeon | Hunter's blade carried into a rift | dagger |
| C03 | Hammer | Gate Maul | Rift Dungeon | Heavy gate-breaking hammer | war hammer |
| C04 | Twinshot | Twin Fang | Rift Dungeon | Paired daggers, one per strike | crossed daggers |
| C05 | Longshot | Hunter Bow | Rift Dungeon | The hunter's ranged weapon, aims at the strongest | bow and arrow |
| E02 | Mirror | Shade Twin | Rift Dungeon | A shadow copy of the die; copies the top pip | two offset purple cubes |
| E11 | Reaper | Soul Scythe | Rift Dungeon | Soul-harvesting scythe; takes % of current health | scythe |
| L05 | Mosaic | Rune Grid | Rift Dungeon | Glowing gate rune tiles, full board lights up | 3x3 rune tile grid |
| L07 | Sunder | Rank Break | Rift Dungeon | A shattered rank badge; breaks health | cracked shield with chevrons |
| L11 | Vault | Gate Vault | Rift Dungeon | Sealed gate vault; economy bonus | gold keyhole vault |
| R06 | Hex | Rank Mark | Rift Dungeon | Hunter rank chevron; marks enemies | hexagon rank chevrons |
| R07 | Tithe | Loot Pouch | Rift Dungeon | Dungeon loot bag; kills pay MP | coin pouch |
| S02 | Doomsday | Doom Crown | Rift Dungeon | Crown of a fallen ruler; drains health on a timer | jewelled crown |
| C06 | Chill | Tide Form | Moonlit Mountain | Flowing water form, slows | water swirl wave |
| C07 | Spark | Bolt Form | Moonlit Mountain | Lightning form, chains | lightning bolt |
| C11 | Blast | Ember Burst | Moonlit Mountain | Ember burst of a flame form, splash | bomb with fire burst |
| E01 | Emberstorm | Blaze Form | Moonlit Mountain | Swirling flame form; burn and detonate | flame swirl |
| L08 | Overgrowth | Bamboo | Moonlit Mountain | Bamboo that grows every wave | bamboo shoot |
| R01 | Frost | Mist Veil | Moonlit Mountain | Moonlit mist ring; slows and freezes | ice cloud ring with snowflakes |
| R02 | Arc | Moon Slash | Moonlit Mountain | A moon crescent slash cascades | crescent slash |
| R03 | Volley | Gale Cut | Moonlit Mountain | Three wind blades, three bolts | three green wind blades |
| R04 | Venom | Wisteria | Moonlit Mountain | Wisteria, the flower that poisons demons | wisteria flowers |
| R05 | Beacon | Lantern | Moonlit Mountain | Paper lantern lighting the night; aura | red paper lantern |
| S01 | Wyvern | Dawn Form | Moonlit Mountain | Rising sun form; pierce and lane burn | sun disc |
| C08 | Anvil | Lucky Shoe | Spiral Town | Lucky horseshoe charm, bonus vs big foes | horseshoe |
| C09 | Wager | Fate Charm | Spiral Town | Charm dice pair, random damage | two charm dice |
| C10 | Shackle | Spirit Rope | Spiral Town | Sacred spirit rope seal; roots | rope wreath with seal tag |
| E03 | Gravity | Psi Orbit | Spiral Town | Psychic ringed orb; pulls enemies | ringed planet orb |
| E12 | Tether | Spirit Knot | Spiral Town | Spirit thread knot; shares damage | pink knot |
| E14 | Surge | Psi Zap | Spiral Town | Psychic energy bolt with sparks; speed boost | yellow bolt with sparkles |
| L02 | Forge | Spiral Gear | Spiral Town | Alien gear tied to the spiral; keeps merge type | green-ringed gear |
| L03 | Meridian | Beam Line | Spiral Town | A beam across a row | cyan beam bar |
| L04 | Pillar | Sky Spire | Spiral Town | A light spire up a column | pink crystal pillar |
| L09 | Nexus | Orb Web | Spiral Town | Web of linked orbs; links enemies | four orbs joined by lines |
| E13 | Mint | Curse Coin | Cursed City | Cracked cursed coin; pays MP | cracked red-rimmed coin |
| L01 | Chrono | Time Seal | Cursed City | Cursed clock sealed shut; time rift | cracked blue clock |
| L06 | Pantheon | Shrine Gate | Cursed City | Shrine gate with red-white sigils; variety bonus | red torii gate |
| L10 | Prism | Dusk Prism | Cursed City | Prism splitting red and blue light; re-triggers | prism with red and blue rays |
| M01 | Astral | Twin Void | Cursed City | Red and blue orbs merging (owner's purple-technique idea) | red and blue orbs in swirls |
| M02 | Eclipse | Dome Veil | Cursed City | Barrier dome; damage window | purple dome |
| M03 | Gavel | Oath Chain | Cursed City | Chains and a hammer; binding merge effect | hammer inside chain ring |
| M04 | Harlequin | Trick Mask | Cursed City | Trickster mask; merge effect | purple trickster mask |
| M05 | Marauder | Hex Cleaver | Cursed City | Red-slashed cleaver; merge effect | red cleaver with slash trails |

Notes: world is an art choice only, drops are unchanged. Wording that stays in code under old names (not shown to players): Studio model names in `Controllers/Dice/*ModelData`, projectile style keys, Sprites art keys, stat labels in `DiceClasses` (Chill Chance, Blast Every, ...).

Icon asset ids: see `Sprites.Dice` in `src/client/Controllers/Sprites.luau`.

Update: R05 is "Lantern", L08 "Bamboo" and R03 "Gale Cut" (shortened so names fit narrow cells; old longest was 10 characters). Player-visible stat labels reworded: Chill Chance/Time to Slow Chance/Time, Blast Every/Radius to Burst Every/Radius, Surge Every to Zap Every, Tethered to Linked; status "Tether" shows as "Spirit Knot".
