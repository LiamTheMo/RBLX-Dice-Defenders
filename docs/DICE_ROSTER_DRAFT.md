# Dice Roster Draft (anime reskin)

Status: **draft for owner review, 2026-12-15.** Built from the current code ([DICE_CATALOG.md](DICE_CATALOG.md), `src/server/Config/Dice.luau`). It keeps the **43 existing dice and their ids and mechanics** and gives each one an anime-world identity, so saves, balance and the starter deck stay valid. **No abilities are written or changed.** Every name is an original working title with a homage to the series; none is a licensed name.

**Names:** the Current name column is the pre-reskin name; the new names are in [DICE_NAMES_V2.md](DICE_NAMES_V2.md) and live in code.

Rules applied: pips follow the rarity (Common black, Rare coloured, Epic glowing coloured); Legendary, Mythic and Secret are the Epic die plus the four gems with an effect-defined identity and **no creatures**. Icons (`Assets/UI/icons/dice`) show a **non-creature symbol** only, so every motif below is an object, weapon, orb, seal or shape.

Which world a die is themed for is an art choice only: how dice drop or where they are sold is unchanged. The starter deck C01 to C05 sits in World 1, because it is the first thing a new player sees.

## World 1: The Rift Dungeon (Solo Leveling homage), 13 dice

| ID | Current name | Mechanic (summary) | Motif for the icon | Effect identity (Epic and up) |
|---|---|---|---|---|
| C01 | Mana Shard (was Pebble) | +5% vs Grunts | Mana stone shard | - |
| C02 | Rift Dagger (was Needle) | Every 6th hit adds flat damage | Hunter's dagger | - |
| C03 | Gate Maul (was Hammer) | +12% vs armored | Dungeon war hammer | - |
| C04 | Twin Fang (was Twinshot) | Two shots | Crossed twin daggers | - |
| C05 | Hunter Bow (was Longshot) | Targets strongest | Hunter's bow | - |
| R06 | Rank Mark (was Hex) | Marks enemies | Rank mark sigil | - |
| R07 | Loot Pouch (was Tithe) | Kills pay extra MP | Loot coin pouch | - |
| E02 | Shade Twin (was Mirror) | Copies highest pip | Shadow double (two offset cubes) | Pale violet mirror shimmer |
| E11 | Soul Scythe (was Reaper) | % current health | Scythe blade | Dark violet wisps |
| L05 | Rune Grid (was Mosaic) | Full-board bonus | Gate rune grid | Gold rune tiles lighting up |
| L07 | Rank Break (was Sunder) | % current health | Cracked rank badge | Purple cracks that glow |
| L11 | Gate Vault (was Vault) | Economy bonus | Treasure gate vault | Gold keyhole light |
| S02 | Doom Crown (was Doomsday) | Drains health every 15 attacks | Sovereign's crown (the guide allows a skull for this die) | Black-purple corona |

## World 2: Moonlit Mountain (Demon Slayer homage), 11 dice

| ID | Current name | Mechanic (summary) | Motif for the icon | Effect identity (Epic and up) |
|---|---|---|---|---|
| C06 | Tide Form (was Chill) | Slow on hit | Water swirl form | - |
| C07 | Bolt Form (was Spark) | Chain lightning | Jagged bolt form | - |
| C11 | Ember Burst (was Blast) | Splash | Ember burst | - |
| R01 | Mist Veil (was Frost) | Slow and freeze | Mist ring | - |
| R02 | Moon Slash (was Arc) | Hits cascade | Crescent slash arc | - |
| R03 | Gale Cut (was Volley) | Three bolts | Triple wind blade | - |
| R04 | Wisteria (was Venom) | Poison stacks | Wisteria flower | - |
| R05 | Lantern (was Beacon) | Neighbour speed aura | Paper lantern | - |
| E01 | Blaze Form (was Emberstorm) | Burn and detonate | Flame form swirl | Orange flame arcs around the die |
| L08 | Bamboo (was Overgrowth) | Grows each wave | Bamboo shoot | Green leaf particles |
| S01 | Dawn Form (was Wyvern) | Pierce and lane burn | Sun form disc | Gold corona with a rotating ring (no creature) |

## World 3: Spiral Town (Dandadan homage), 10 dice

| ID | Current name | Mechanic (summary) | Motif for the icon | Effect identity (Epic and up) |
|---|---|---|---|---|
| C08 | Lucky Shoe (was Anvil) | Bonus vs Brutes and Bosses | Lucky horseshoe | - |
| C09 | Fate Charm (was Wager) | Random damage | Charm dice pair | - |
| C10 | Spirit Rope (was Shackle) | Roots small enemies | Spirit rope seal | - |
| E03 | Psi Orbit (was Gravity) | Pulls enemies back | Psychic orb | Cyan-pink orb orbiting the die |
| E12 | Spirit Knot (was Tether) | Shares damage | Spirit thread knot | Glowing thread links |
| E14 | Psi Zap (was Surge) | Random speed boost | Energy bolt | Pink sparks |
| L02 | Spiral Gear (was Forge) | Keeps merge type | Alien gear | Neon green gear ring |
| L03 | Beam Line (was Meridian) | Row bonus | Beam line | Cyan beam across the die |
| L04 | Sky Spire (was Pillar) | Column bonus | Light pillar | Vertical beam column |
| L09 | Orb Web (was Nexus) | Links enemies | Web of orbs | Orbs joined by light lines |

## Event world: Cursed City (Jujutsu Kaisen homage), 9 dice

| ID | Current name | Mechanic (summary) | Motif for the icon | Effect identity (Epic and up) |
|---|---|---|---|---|
| E13 | Curse Coin (was Mint) | Pays MP | Cursed coin | Dim red glow |
| L01 | Time Seal (was Chrono) | Time rift | Cursed clock seal | Blue rotating ring |
| L06 | Shrine Gate (was Pantheon) | Variety bonus | Shrine gate | Red and white sigils orbiting |
| L10 | Dusk Prism (was Prism) | Re-triggers timers | Prism shard | Split red and blue light |
| M01 | Twin Void (was Astral) | Singularity | Red and blue orbs (the owner's Hollow Purple idea) | **A red orb and a blue orb orbiting the die, flashy** |
| M02 | Dome Veil (was Eclipse) | Damage window | Barrier dome | Translucent dome shell |
| M03 | Oath Chain (was Gavel) | Merge effect | Binding seal | Black chains of light |
| M04 | Trick Mask (was Harlequin) | Merge effect | Trickster mask (an object, not a creature) | Violet-black flash |
| M05 | Hex Cleaver (was Marauder) | Merge effect | Curse cleaver | Dark red slash trail |

The three boss dice (M03 to M05) currently drop from existing bosses, which the revamp replaces; where they drop from is a decision for the owner.

## Counts and next steps

| World | Dice | Common | Rare | Epic | Legendary | Mythic | Secret |
|---|---:|---:|---:|---:|---:|---:|---:|
| Rift Dungeon | 13 | 5 | 2 | 2 | 3 | 0 | 1 |
| Moonlit Mountain | 11 | 3 | 5 | 1 | 1 | 0 | 1 |
| Spiral Town | 10 | 3 | 0 | 3 | 4 | 0 | 0 |
| Cursed City | 9 | 0 | 0 | 1 | 3 | 5 | 0 |

Pipeline per die: ChatGPT reference sheet, study, Blender model from the rarity base in `Assets/Models/Dice/_base_v2/`, upload, wire, and VFX in Studio (Epic and up). Icons follow the same list. The pilot dice are M01 (a Mythic with the flashiest effect) and C01 (the simplest), to test both ends.

## Open questions

1. Is this keep-the-43 mapping what you want, or should the roster include entirely new dice?
2. Rare and below have no effect identity, only their pip colour and body colour: confirm bodies stay the rarity colours (white, blue, purple).
3. Event world: is Cursed City a limited-time world with its own stages?
