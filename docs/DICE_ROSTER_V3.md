# Dice roster V3 (design record)

The game now has 77 dice (S07 Patchwork, the Secret of World 4 Infinite, came on 2026-12-25): this list plus M05 Joker, M06 Growth and the raid update of 2026-12-24 (S06 Caldera, M09 Sevensplit, L12 Marionette and L13 Reefmaw drop only in the Shibuya raid; S05 Soulbound, M07 Nullblade, L09 Gavel and L10 Massfall only in The Culling; L11 Framelock and M08 Maelstrom are rolled; all World 4 themes). Current numbers: [DICE_CATALOG.md](DICE_CATALOG.md).

Status: design and planning only, 2026-12-15. No code, no assets, no Studio. This file is the source of truth for ids, final names, rarities, worlds, temporary art and migration. The four world drafts (`DICE_V3_W1_SoloLeveling.md`, `DICE_V3_W2_DemonSlayer.md`, `DICE_V3_W3_Dandadan.md`, `DICE_V3_W4_JujutsuKaisen.md`) stay untouched: they remain the source for each die's ability rows and numbers, but their die NAMES and PLACEHOLDER IDS are superseded by the table in section 2. The "anime reference" column is internal only and must never reach a player string, asset name or store text.

Revision 2026-12-15 (owner): World 1 changed. Sanguine (Blood Knight) is MYTHIC and takes id M01; Revenant (Shadow Sovereign, the monarch) is SECRET and takes id S03; the id E02 is a NEW Epic, Effigy (design below the tables). Epic stays 12 and Mythic 4 (the swap), Secret grows to 3. The Revenant and Sanguine rows below are the current ones; older text that says Revenant is Mythic M01 or Sanguine is Epic E02 is superseded.

Revision 2026-12-15 b (owner): Sanguine (Crimson Knight) is now a SECRET too and takes id S04 (Secrets: S01 Abductor, S02 Ruinshrine, S03 Revenant, S04 Sanguine; base 30000, same text, icon `W1_M_CrimsonKnight` kept, colour `#8A1C2B`). World 1 gets a NEW Mythic, Dreadwing (design below the tables), which takes id M01. Mythic stays 4, Secret grows to 4: 20C 16R 12E 8L 4M 4S = 64. Anything below that still calls Sanguine "M01" or "Mythic" is superseded.

Revision 2026-12-16 (owner): **S04 Sanguine is a boss-only secret drop**, not a roll die. Only World 1's **Crimson Knight** boss (the W1B3 slot, rolled ability variant `CourtJester`) can drop it: `Balance.BossDice = { CourtJester = "S04" }`, rate `Balance.BossDieDrop` (0.01% at wave 1, +0.01% per wave, capped at 1%; rolled per seat at boss spawn, paid on the wave clear if the boss was killed; World 1 normal runs only, Hard worlds and stages roll no boss dice). It is excluded from every roll pool, the Shop random-die pools and the Featured banner (`Config/Roll`, `Rules/Shop` read `Balance.BossDice`); the roll pool Secrets are S01-S03; admin can still grant it. The odds are published in `Catalog.Repeat.Drops.BossDice` (Play tab "BOSS DICE" tile). No drop cutscene yet (the die just appears in the loot log).

Counts (checked): 20 Common, 16 Rare, 12 Epic, 8 Legendary, 4 Mythic, 4 Secret = 64. Per world: W1 Rift Dungeon 17 (15 + 2 Secrets: Revenant, Sanguine), W2 Infinite Rooms 15, W3 Spiral Town 16 (15 + Secret), W4 Cursed School 16 (15 + Secret). Names: 56 one-word, 7 two-word (89% one-word, target was 75%). Longest name 11 characters ("Black Spark"), all fit the HUD (limit 12).

## 1. Rulings (reconciliation)

| # | Ruling |
|---|---|
| R1 | Ids are `<rarity letter><two digits>`, ordered by world 1 to 4, then by the world doc's order within the world. EXCEPTION: the five W1 Commons keep the starter ids C01-C05 (they are the same five starter dice with new abilities), so `Dice.Deck` and every starter-based rule stay unchanged. |
| R2 | Secrets: S01 = Dandadan's (World 3), S02 = Jujutsu Kaisen's (World 4). |
| R3 | MODEL reuse is allowed only within the SAME rarity (a model carries its rarity base: pip colour, trim, gems). ICON reuse is allowed across rarities (icons are plain objects; the UI frame shows the rarity). Each old model and each old icon is reused by at most ONE new die. Where a world doc wanted a cross-rarity model (R02, R03, R04 as Epic or Legendary, L08 as Rare, S01 and S02 as Mythic, E12/E13/E14 as Rare or Common, M02/M04/M05 as Rare or Epic) the die gets the ICON only and a TEMP model of its own rarity (section 4). |
| R4 | A model and its icon are bundled only when one new die takes both. When a die takes just one of them, the old die is treated as retired and refunded (section 5). |
| R5 | Evolutions: every Legendary 1 stage, every Mythic and Secret 2 stages. Common, Rare and Epic never evolve. All evolution stages rewrite the whole moveset (as the world docs write them). |
| R6 | Boss-only Mythics M03-M05 (Oath Chain, Trick Mask, Hex Cleaver) are retired with their merge-effect mechanic. The three boss-drop slots (`Balance.BossDice`) are emptied for this release (owner decision D1). The four new Mythics are rolled from the Standard pool. |
| R7 | Names: original homages, 1 or 2 words, unique in the whole game. Collisions found and avoided: "Sovereign" (trait name, Mythic) so W1's Mythic is "Revenant"; "Mothership" and "Calamity" and "Colossus" (enemy/boss display names "Mothership Core", "Patchwork Calamity", "Hollow Cocoon Colossus") so those dice are "Abductor", "Ruinshrine", "Gigabot". No clash with the 243 `Name` strings in `Display`, `Inventory`, `TraitDefs`, `Worlds`, `Bosses`, `Weapons` (grepped; "Bamboo" and "Twin Void" are the existing names of the dice that continue). |
| R8 | [NEW ENGINE] items are all resolved with the engine-supported fallback (section 6). No new engine work is required to ship the roster. |
| R9 | Every die keeps its world/anime tag (the `World` column; stored as `World = 1..4` on the `Display.Dice` rows, see section 7). |

## 2. The roster

Columns: **Id** new id. **Name** final player-facing name. **W** world (1 Rift Dungeon, 2 Infinite Rooms, 3 Spiral Town, 4 Cursed School). **Doc name** the name in the world draft. **Anime ref** internal only. **Model** = old die whose uploaded model is reused, or `TEMP` (section 4). **Icon** = old die whose icon is reused, or `TEMP` (section 4). **Ability** = old die whose Config/Dice numbers, rule table and VFX profile seed the new die (`idea:` = only the idea carries; `-` = nothing). **Evo** = evolution stages.

### Common (20)

| Id | Name | W | Doc name | Anime ref (internal) | Model | Icon | Ability | Evo |
|---|---|---|---|---|---|---|---|---|
| C01 | Manacite | 1 | Rift Crystal | mana stones from gates | C01 | C01 | C01 | 0 |
| C02 | Flurry | 1 | Rush Blade | hero's dagger flurries, sprint | C02 | C02 | C02 | 0 |
| C03 | Mauler | 1 | Bear Maul | ice bear shadow brute | C03 | C03 | C03 | 0 |
| C04 | Venomfang | 1 | Toxic Fang | poison-fang dagger | C04 | C04 | C04 | 0 |
| C05 | Deadeye | 1 | Far Shot | long-range hunter | C05 | C05 | C05 | 0 |
| C06 | Ripple | 2 | Still Water | Water Breathing | C06 | C06 | C06 | 0 |
| C07 | Voltnap | 2 | Drowsy Bolt | Thunder Breathing, sleeping swordsman | C07 | C07 | C07 | 0 |
| C08 | Feral | 2 | Wild Fang | Beast Breathing, twin jagged blades | TEMP | TEMP | - | 0 |
| C09 | Corvid | 2 | Crow Scout | messenger crows | TEMP | TEMP | - | 0 |
| C10 | Ribbonlash | 2 | Ribbon Whip | Love Breathing whip-blade | TEMP | TEMP | - | 0 |
| C11 | Hustle | 3 | Sprint Charm | speed-granting yokai | TEMP | E14 | idea: E14 | 0 |
| C12 | Telekin | 3 | Psi Palm | psychokinetic palm | TEMP | TEMP | - | 0 |
| C13 | Paper Tag | 3 | Paper Tag | exorcism talismans | C10 | C10 | idea: C10 | 0 |
| C14 | Lucky Cat | 3 | Lucky Cat | maneki-neko doll | C08 | C08 | C08 | 0 |
| C15 | Shapeling | 3 | Wish Skin | thought-shaping suit | C09 | C09 | C09 | 0 |
| C16 | Echo Fist | 4 | Echo Fist | delayed double-impact punch | TEMP | TEMP | - | 0 |
| C17 | Hushword | 4 | Hush Word | cursed speech, throat cost | C11 | C11 | idea: C11 | 0 |
| C18 | Glaive | 4 | Cloud Spear | cursed tools, plain weapon | TEMP | TEMP | - | 0 |
| C19 | Mender | 4 | Mend Spark | reverse healing technique | TEMP | TEMP | - | 0 |
| C20 | Poppet | 4 | Nail Doll | straw doll resonance | TEMP | TEMP | - | 0 |

### Rare (16)

| Id | Name | W | Doc name | Anime ref (internal) | Model | Icon | Ability | Evo |
|---|---|---|---|---|---|---|---|---|
| R01 | Verdict | 1 | Rank Seal | hunter rank grading | R06 | R06 | R06 | 0 |
| R02 | Bounty | 1 | Quest Chest | system quests and rewards | R07 | R07 | R07 | 0 |
| R03 | Swarmer | 1 | Hive Soldier | ant soldiers swarming | TEMP | TEMP | - | 0 |
| R04 | Gate Hound | 1 | Gate Hound | three-headed gate guard | R03 | TEMP | R03 (three shots, three targets) | 0 |
| R05 | Haze | 2 | Mist Drift | Mist Breathing | R01 | R01 | R01 | 0 |
| R06 | Papilio | 2 | Wing Sting | Insect Breathing, wisteria poison | R04 | R04 | R04 | 0 |
| R07 | Taiko | 2 | Gaudy Drum | Sound Breathing | R05 | R05 | - | 0 |
| R08 | Bamboo | 2 | Bamboo Bit | the bamboo-muzzled sibling | TEMP | L08 | idea: L08 | 0 |
| R09 | Silkflip | 3 | Silk Flip | acrobat yokai, prehensile hair | TEMP | E12 | idea: E12 | 0 |
| R10 | Maleye | 3 | Ill Gaze | evil-eye yokai | TEMP | TEMP | - | 0 |
| R11 | Bassline | 3 | Heavy Note | gravity song | TEMP | TEMP | - | 0 |
| R12 | Brolly | 3 | Bone Brolly | spirit umbrella | TEMP | TEMP | - | 0 |
| R13 | Hemobow | 4 | Blood Bow | blood manipulation | TEMP | TEMP | - | 0 |
| R14 | Duskveil | 4 | Dusk Curtain | veil technique | TEMP | M02 | idea: M02 | 0 |
| R15 | Clapswap | 4 | Clap Swap | clap-swap technique | TEMP | M04 | idea: M04 | 0 |
| R16 | Vowcoin | 4 | Vow Coin | binding vows | TEMP | E13 | idea: E13 | 0 |

### Epic (12)

| Id | Name | W | Doc name | Anime ref (internal) | Model | Icon | Ability | Evo |
|---|---|---|---|---|---|---|---|---|
| E01 | Umbra | 1 | Shade Soldier | shadow exchange, mimic | E02 | E02 | E02 | 0 |
| E02 | Effigy | 1 | Stone Statue | the living stone statues that force everyone to kneel | TEMP | owner icon `W1_E_Effigy` | - | 0 |
| E03 | Rimelord | 1 | Frost Warlord | ice elf commander | TEMP | TEMP | - | 0 |
| E04 | Ardent | 2 | Blazing Vow | Flame Breathing, protecting passengers | E01 | E01 | E01 | 0 |
| E05 | Penance | 2 | Prayer Flail | Stone Breathing, flail and axe | TEMP | TEMP | - | 0 |
| E06 | Scargale | 2 | Scarred Gale | Wind Breathing | TEMP | R03 | idea: R03 | 0 |
| E07 | Grasp | 3 | Ghost Hand | psychic hand awakened | E03 | E03 | E03 | 0 |
| E08 | Dissonance | 3 | Piano Ghosts | music-room portraits | TEMP | TEMP | - | 0 |
| E09 | Snapfist | 3 | Shrimp Punch | tiny mantis-shrimp mercenary | TEMP | TEMP | - | 0 |
| E10 | Shadowpack | 4 | Shadow Pack | ten-shadows summons | TEMP | TEMP | - | 0 |
| E11 | Soulmold | 4 | Soul Mold | idle transfiguration, soul reshaping | E11 | E11 | E11 (percent of current health) | 0 |
| E12 | Black Spark | 4 | Black Spark | perfectly timed black impact | E14 | M05 | idea: M05, E14 | 0 |

### Legendary (8)

| Id | Name | W | Doc name | Anime ref (internal) | Model | Icon | Ability | Evo |
|---|---|---|---|---|---|---|---|---|
| L01 | Carapax | 1 | Ant Sovereign | ant king, devour, regeneration | L11 | L11 | idea: L11 (free dice) | 1 |
| L02 | Warchant | 1 | Orc Shaman | high orc shaman, gravity, army song | L05 | L05 | idea: L05 (team buff) | 1 |
| L03 | Lunaris | 2 | Pale Crescent | Moon Breathing, extending crescents | L10 | R02 | idea: R02 | 1 |
| L04 | Dream Rail | 2 | Dream Rail | the train demon, dream sleep | L03 | L03 | L03 (lane line) | 1 |
| L05 | Gigabot | 3 | Kaiju Mech | stomping alien mech | L07 | L07 | idea: L07 | 1 |
| L06 | Phantom | 3 | Soul Slip | astral projection, ghost double | L09 | L09 | idea: L09 (links) | 1 |
| L07 | Sealcube | 4 | Prison Cube | sealed prison realm | L01 | L01 | L01 (time rift becomes seal) | 1 |
| L08 | Arbiter | 4 | Wheel Judge | eight-handled adapting general | L02 | L02 | idea: L02 | 1 |

### Mythic (4)

| Id | Name | W | Doc name | Anime ref (internal) | Model | Icon | Ability | Evo |
|---|---|---|---|---|---|---|---|---|
| M01 | Dreadwing | 1 | Dragon King | the dragon king's paralysing fear, dragon breath | TEMP (Mythic base, orange) | TEMP (new icon needed, see icon prompt pack) | - | 2 |
| M02 | Solstice | 2 | Sun Dance | Sun Breathing, twelve-step dance | TEMP | S01 | idea: S01 (lane burn) | 2 |
| M03 | Hellrush | 3 | Dash Demon | full cursed sprint form | M05 | TEMP | - | 2 |
| M04 | Twin Void | 4 | Twin Void | infinity, blue and red, purple | M01 | M01 | M01 | 2 |

### Secret (4)

| Id | Name | W | Doc name | Anime ref (internal) | Model | Icon | Ability | Evo |
|---|---|---|---|---|---|---|---|---|
| S01 | Abductor | 3 | Mothership | alien abduction fleet | S01 | TEMP | idea: L03 (beam style) | 2 |
| S02 | Ruinshrine | 4 | Ruin Shrine | malevolent shrine, fingers | S02 | L06 | idea: L06 (variety, shrine) | 2 |
| S03 | Revenant | 1 | Shadow Sovereign | shadow army, domain, fear aura | TEMP (Secret base) | owner icon `W1_S_Monarch` | idea: old S02 (doom), M02 (dome window) | 2 |
| S04 | Sanguine | 1 | Blood Knight | blood-red swordsman, floating blades | TEMP (Secret base, crimson) | owner icon `W1_M_CrimsonKnight` | - | 2 |

### M01 Dreadwing (World 1, Mythic, new 2026-12-15)

Source (internal only): the dragon king's fear, the aura that paralyses everyone who meets it, and its fire breath. Mechanic: Dread, a damage-taken mark that SPREADS when a marked enemy dies. No other W1 die marks enemies for the whole team (Verdict executes by rank, Gate Hound roots, Effigy roots and pays gold) and no W1 die spreads a status on death. The dragon-horn look in Revenant's old Evo 2 note is dropped: Revenant stays a crown.
- Palette: ember orange body `#F26B1D`, pale cream pips `#FFE8C4`, dark charcoal trim `#2A2024`, gold accent `#E8B84A` on the Mythic gems. `Display.Color` = `#F26B1D`. Name check: "Dreadwing" appears nowhere else in the game (dice, enemies, bosses, traits, worlds).
- Icon (new, needed): a swept dragon wing of three bone-ribs with a membrane, a fire burst behind it and a thick orange ring cut by two gaps; no creature. Prompt in `Assets/UI/icons/dice/_v2/DICE_ICON_PROMPTS.md` section "New icon needed: M01 Dreadwing". Model: TEMP orange Mythic base with cream pips and gems.
- Base attack: dragonfire breath (rate 1.00, base 21000 in `Config/Dice`; the generic placeholder pip rows apply until the moveset work lands).
- Pip 1-2 Breath: a breath hits the 3 front enemies for 100% each and marks them Dread for 4s: Dread enemies take +15% damage from every die (bosses +8%).
- Pip 3-4 Contagion: when a Dread enemy dies, Dread jumps to the 2 nearest enemies (4s fresh) and each takes 20% of the dead enemy's max health (bosses never take the burst).
- Pip 5-6 Terror: Dread enemies walk 20% slower (bosses 10%); the breath hits 4 enemies.
- Pip 7 Dragon King: every 8th breath is a Roar: Dread on every enemy for 5s and Dread's bonus is doubled for that window; all earlier +50% damage.
- Trigger: attack, Kill. Dread is a mark, never a stun: no enemy is ever frozen in place.
- Evo 1 Wyrmlord (full moveset): Base breath hits 5 enemies for 130%, Dread 5s +20% (bosses +10%). Pip 3-4: Dread jumps to 3 enemies, burst 25%. Pip 5-6: Dread enemies slowed 25% (bosses 12%); every 6th breath is a Roar. Pip 7: all earlier +50% damage; Roar window 6s.
- Evo 2 Dread Sovereign (full moveset): Base breath hits 6 enemies for 160%, Dread 6s +25% (bosses +12%), 10% pierce past the last target. Pip 3-4: Dread jumps to 4 enemies, burst 30%, and a jumped enemy spreads once more. Pip 5-6: slow 30% (bosses 15%); every 5th breath is a Roar that also marks the boss lane for 8s. Pip 7: all earlier +50% damage; Roar doubles Dread's bonus for 8s.
- Co-op: Dread's damage bonus applies to the teammate's dice too (it is on the enemy). Duel ignores evolutions (level 1, no traits).
- Not implemented: config carries the generic placeholder pip rows like the other placeholder dice. VFX profile `Profiles/M01` is a TEMP copy of the old M05/Marauder profile.

### E02 Effigy (World 1, Epic, new 2026-12-15)

Source (internal only): the living stone statues of the double dungeon that force everyone to kneel. Mechanic: a lane-control root with a payout, different from every other W1 die (Gate Hound roots only as a three-head bite; no W1 die pays gold on a root kill).
- Palette: cracked grey stone body `#8A8F98`, glowing pale-gold pips `#F2E3A1` (Epic: glowing pips, no gems), black outline, dull gold accent `#B8963E`. `Display.Color` = `#8A8F98`.
- Icon: faceted stone hands pressed together in prayer with a crack through them (a symbol, no person). Owner file `W1_E_Effigy.png`. Model: TEMP grey Epic base with gold pips.
- Base attack: slow heavy stone bolt (rate 0.75, base 3700 in `Config/Dice`; the placeholder pip rows apply until the moveset work lands).
- Pip 1-2: slow single-target strong hit.
- Pip 3-4 Kneel: every 6s the enemy furthest along its lane is rooted 1.5s and takes +25% damage while rooted.
- Pip 5-6 Worship: a rooted enemy that dies pays +20% gold; Kneel hits the two furthest enemies.
- Pip 7 Judgement: Kneel cooldown 4s and rooted enemies are also silenced; every 5th kill by this die roots every enemy in its lane for 1s.
- Bosses are never rooted (damage bonus only). Trigger: timer (Kneel), Kill. Not implemented: config carries the generic placeholder pip rows like the other placeholder dice.

### Name mapping and length

One-word names (56): Manacite, Flurry, Mauler, Venomfang, Deadeye, Ripple, Voltnap, Feral, Corvid, Ribbonlash, Hustle, Telekin, Shapeling, Hushword, Glaive, Mender, Poppet, Verdict, Bounty, Swarmer, Haze, Papilio, Taiko, Bamboo, Silkflip, Maleye, Bassline, Brolly, Hemobow, Duskveil, Clapswap, Vowcoin, Umbra, Dreadwing, Rimelord, Ardent, Penance, Scargale, Grasp, Dissonance, Snapfist, Shadowpack, Soulmold, Carapax, Warchant, Lunaris, Gigabot, Phantom, Sealcube, Arbiter, Revenant, Sanguine, Solstice, Hellrush, Abductor, Ruinshrine.
Two-word names kept (7, clearer than any coined word): Gate Hound, Paper Tag, Lucky Cat, Echo Fist, Dream Rail, Black Spark, Twin Void.
Doc name to final name is the "Doc name" column above (e.g. Rift Crystal to Manacite, Quest Chest to Bounty, Sun Dance to Solstice).
Hex colours for each die: use the palette line of the die's world doc (`DICE_V3_W*.md`); `Display.Color` = the first listed colour.

## 3. What happens to the 43 old dice

Carried over (28, the same visible die: same rarity, model AND icon reused by one new die). Old id to new id:

| Old | New | | Old | New | | Old | New |
|---|---|---|---|---|---|---|---|
| C01 Mana Shard | C01 Manacite | | R06 Rank Mark | R01 Verdict | | L01 Time Seal | L07 Sealcube |
| C02 Rift Dagger | C02 Flurry | | R07 Loot Pouch | R02 Bounty | | L02 Spiral Gear | L08 Arbiter |
| C03 Gate Maul | C03 Mauler | | R01 Mist Veil | R05 Haze | | L03 Beam Line | L04 Dream Rail |
| C04 Twin Fang | C04 Venomfang | | R04 Wisteria | R06 Papilio | | L05 Rune Grid | L02 Warchant |
| C05 Hunter Bow | C05 Deadeye | | R05 Lantern | R07 Taiko | | L07 Rank Break | L05 Gigabot |
| C06 Tide Form | C06 Ripple | | E02 Shade Twin | E01 Umbra | | L09 Orb Web | L06 Phantom |
| C07 Bolt Form | C07 Voltnap | | E01 Blaze Form | E04 Ardent | | L11 Gate Vault | L01 Carapax |
| C08 Lucky Shoe | C14 Lucky Cat | | E03 Psi Orbit | E07 Grasp | | M01 Twin Void | M04 Twin Void |
| C09 Fate Charm | C15 Shapeling | | E11 Soul Scythe | E11 Soulmold | | | |
| C10 Spirit Rope | C13 Paper Tag | | | | | | |
| C11 Ember Burst | C17 Hushword | | | | | | |

Retired (15, owners are refunded, their data is removed): R02 Moon Slash, R03 Gale Cut, E12 Spirit Knot, E13 Curse Coin, E14 Psi Zap, L04 Sky Spire, L06 Shrine Gate, L08 Bamboo, L10 Dusk Prism, M02 Dome Veil, M03 Oath Chain, M04 Trick Mask, M05 Hex Cleaver, S01 Dawn Form, S02 Doom Crown. Their model or icon may still be reused by a different new die (the table above), but the old die identity ends. Fully unused after this: model and icon of L04 and M03, icon of L10, models of R02, E12, E13, L06, L08, M04 (kept as spare same-rarity aliases for section 4).

Same-id traps (an old id now names a DIFFERENT die): C08-C11, R01-R07, E01-E03, E11-E14, L01-L08, M01-M04, S01-S02. Only the 28 carry-overs are mapped; every migration step must remap from a snapshot of the old table, never in place.

## 4. Temporary art plan

### Models
- 35 dice reuse an existing model (the Model column). Their rows in `src/shared/DiceAssets.luau` (7 uploaded Model ids per tier, plus `Colors`) are copied under the NEW id. No upload.
- 27 dice are `TEMP`: C08, C09, C10, C11, C12, C16, C18, C19, C20 (9 Common); R03, R08, R09, R10, R11, R12, R13, R14, R15, R16 (10 Rare); E02, E03, E05, E06, E08, E09, E10 (7 Epic); M02 (1 Mythic). L and S have none.
- TEMP model = the generic rarity base die from `Assets/Models/Dice/_base_v2` (`Common|Rare|Epic|Mythic.blend`), tinted by the die's own palette, built by the existing pipeline: write `Assets/Models/Dice/_v2/<NEWID>_<Name>/palette.json` (schema in `docs/DICE_PIPELINE.md`; no `top`, so no engraving), run `python _base_v2/scripts/build_die.py <palette.json>`, then `upload_tiers.py <NEWID>` (group 33284082, 7 tiers). Palette mapping from the world doc's 3 hex: darkest = `trim`, lightest = `pips` (and `gem` for Mythic), middle = `body`; Common also `accent` = the body hue. Pip colours still follow the rarity rules (black Common pips, glow from Epic, gems from Legendary), the pipeline already enforces them.
- Fast fallback if Blender or uploads are unavailable: alias a TEMP die to a spare same-rarity model (Rare: R02; Epic: E12, E13; Mythic: M03, M04). Common has no spare, so the tinted build is the plan; alias only as an emergency per die.
- Cross-rarity doc claims that lose their model: Bamboo (L08 icon only), Silkflip (E12 icon), Duskveil (M02 icon), Clapswap (M04 icon), Vowcoin (E13 icon), Scargale (R03 icon), Black Spark (M05 icon; model is E14 Epic), Lunaris (R02 icon, L10 model), Revenant (S02 icon, M02 model), Solstice (S01 icon), Abductor (S01 model), Ruinshrine (S02 model, L06 icon), Hustle (E14 icon).
- Known cosmetic mismatches until the real art pass: a reused model keeps its baked top engraving (e.g. Gate Hound wears Gale Cut's wind-blade top, Black Spark wears Psi Zap's bolt top, Hellrush wears Hex Cleaver's cleaver top, Revenant wears Dome Veil's dome top). The real icon batch replaces these.

### Icons
- 40 dice reuse an old icon: `Sprites.DieArt[<newId>] = <old art key>` (the art keys in `Sprites.Dice` stay as they are: Pebble, Needle, ...). Zero uploads.
- 22 dice are `TEMP`: C08, C09, C10, C12, C16, C18, C19, C20; R03, R04, R10, R11, R12, R13; E02, E03, E05, E08, E09, E10; M03; S01. They get NO `DieArt` row: the UI already draws the tinted Roll glyph (`Sprites.Icon.Roll`, `Dice.Fallback` in Bag, `Display.Dice[id].Color` as tint) for a die without art. Set `Display.Dice[id].Color` to the die's primary palette colour so each placeholder is a distinct colour. Spare real icons if the owner prefers a picture: L04 (Sky Spire), L10 (Dusk Prism), M03 (Oath Chain), none Common or Rare.
- Real icons: the owner's ChatGPT batch (`Assets/UI/icons/dice/_v2/`, prompts in the icon-prompt markdown); each upload adds `Sprites.Dice[<ArtKey>]` and one `DieArt[<newId>]` line.

### Files that change for the art
`src/shared/DiceAssets.luau` (generated: do not hand-edit), `tools/build_dice_assets.py` (new `reuse` map, below), `Assets/Models/Dice/dice_assets_overrides.json` (`reuse` map, `row_comment` and `previous` rekeyed or cleared), `Assets/Models/Dice/_v2/<NEWID>_<Name>/palette.json` for the 27 TEMP dice, `src/client/Controllers/Sprites.luau` (`DieArt` rewritten for 62 ids; `DicePrevious` can stay or be deleted, nothing reads it), `src/shared/Display.luau` (62 rows).
Generator change (about 30 lines): `build_dice_assets.py` scans `_v2/<ID>_<Name>` folders and currently keys rows by the folder's id. Old and new ids collide (C08 old vs C08 new), so move the 43 old folders to `Assets/Models/Dice/_v2/_legacy/<OLDID>_<Name>` (git mv) and add `"reuse": {"C13": "C10", ...}` (new id to old id) to the overrides JSON; the generator emits `Models[new]` and `Colors[new]` from the legacy folder's rows and reads TEMP dice from normal `_v2/<NEWID>_<Name>` folders. `--check` must stay green.

## 5. Migration and refund

Rule: since the revamp refund resets inventory (`Balance.RevampRefund` with `Enabled = true` and `ResetInventory = true`, flipped together at publish), the cleanest design is:
1. The starters C01-C05 keep their ids and are the same dice; no remap needed for them (reset gives everyone `{Level = 1, Copies = 0}` for C01-C05 and `Dice.Deck`).
2. All other old dice data is refunded by rarity (expected Gems and Gold, unchanged formula) and then removed by the reset. No per-die remap, no stale ids. Do NOT ship the roster with the refund off.
3. Required fix: `Refund.Compute` reads `Dice.Types[id].rarity`, which will not know old ids once `Config/Dice` holds the new roster, so old non-starter dice would be skipped (refunded nothing). Add a frozen `LegacyRarity` table (old id to rarity, 43 entries, e.g. `Config/LegacyDice.luau`) and make `Compute` use `Dice.Types[id] or LegacyRarity[id]`. Also `dieTotals` uses `Progression` by rarity only (fine).
4. Safety net if the refund is not enabled for some profiles (a profile that already has a `Refund` record, a Studio profile, tests): add ProfileSchema migration v21 to v22 (bump `ProfileSchema.VERSION`): apply the 28 carry-over remaps above with the existing `convertRetired(data, retired)` helper (it merges Dice, Mastery entries and handles clashes; pattern already used for `RETIRED_V11/V12`, `EPIC_IDS_V13`); run it from a snapshot of the old tables so the same-id traps (section 3) cannot overwrite. Remap `Dice[id]` (Level, Copies, Evo, Mas, trait), `Mastery[id]`, `Deck`, `Teams`, any favourite or last-used list keyed by die id. Then for every non-carried old id: credit it through the refund record (add its copies to the pending `Refund` record using `LegacyRarity`) and delete the entry. `cleanDice` already drops ids not in `Dice.Types`, so un-migrated entries vanish safely, but never silently: the legacy-rarity refund must run first.
5. Evolution stage `Dice[id].Evo` carries with the die only for carry-over dice whose stage count is unchanged (L: 1, M01 to M04: 2); clamp to `Evolution.MaxStage(newId)`.
6. Traits: `Traits` are stored per die id inside `Dice[id]`; they carry with the remap. Traits whose effect depends on a die mechanic that is gone (`MergeTwice` for the boss Mythics) are dropped with the retired die.
7. Per-die Mythic odds, Roll pool: counts change (Common 11 to 20, Rare 7 to 16, Epic 7 to 12, Legendary 11 to 8, Mythic pool 2 to 4, Secret 2 to 2). Rarity odds are unchanged; the chance of one specific die changes. Refund is per rarity and unaffected.

## 6. [NEW ENGINE] items resolved (use the engine as built)

| Die | Item | Decision |
|---|---|---|
| Bounty (Quest Chest) | timed quest with pass/fail | Ship the simple economy version (kills pay MP, free summons). |
| Carapax (Ant Sovereign) | passive reading the devour meter | Use Tap `need` / `spend` (exists). |
| Abductor (Mothership) | real lane abduction | Pull + Freeze on non-bosses, slow + seal on bosses (as the doc's fallback). Engine to-do (later, optional): `Abduct` effect. |
| Clapswap | enemy-position swap on crit | Pull 6% back on the target (doc fallback). Engine to-do (optional): a `SwapEnemies` effect. |
| Arbiter (Wheel Judge) | Leak payload carrying the enemy kind | Plain `+20% damage for 20s` (30s on evo) on Leak. Engine to-do (optional): Leak event carries `kind`. |
| Voltnap (Drowsy Bolt) | idle ("no kill in 5s") trigger | Not used; the wave-start dash row stays. |
| Lunaris, Phantom, others | "Duel evolution" / opponent-lane slow | Not used: duel lines follow the Duel budget as in each doc (no evolution in Duel). |
Everything else in the four docs is unmarked, so it is covered by the vocabulary in `docs/MOVESET_AUTHORING.md` and `docs/MOVESET_FRAMEWORK.md` section 13. Life restores (Ribbonlash once, Ardent max 2, Mender cap 2, Carapax max 3, Solstice evo) must be checked against the lives cap in the sim.

## 7. Work breakdown for implementers

Order: 1) data and ids, 2) art registries, 3) movesets, 4) VFX, 5) migration and refund, 6) roll, shop and quests, 7) tests and sim, 8) update log. Parallel by rarity file where possible (each rarity has its own Moveset, PipAbilities, ModelData file).

### Server (data and rules)
| File | Change |
|---|---|
| `src/server/Config/Dice.luau` | Rewrite `Types` with 62 entries (name, rarity, base, rate, targeting/shots/rule table, description = the base row). Remove `Pending`, the `RELEASED` block and its clone loop (all 62 are live). Keep `Dice.Deck = C01-C05`. Seed numbers from the carried old entry; TEMP dice take rarity power ratings from the file header (Common ~150, Rare ~500, Epic ~2800, Legendary ~16000, Mythic ~20000). Add `World = 1..4`. |
| `src/server/Config/DiceClasses.luau` | One class-scale function per die that has scaling rules (110 id mentions today); delete retired ids. |
| `src/shared/Movesets/<Rarity>.luau` (6 files) | Author each die's moves from its world doc, keyed by new id; evo rows in the Legendary, Mythic, Secret files. |
| `src/shared/PipAbilities/<Rarity>.luau` (6 files) | New `base` row text per die; evo and pip texts are generated by `PipText`. A spec keeps `base` equal to the Config/Dice description. |
| `src/shared/PipTiers.luau` | `SecondEvo` becomes `M01, M02, M03, M04, S01, S02` (no L die has a second evolution). |
| `src/server/Rules/NewDice/*.luau` (Commons, Rares, Epics, Legendaries, Ascended, MythicSecret, init, TimerRegistry) | Hard-coded legacy mechanics (C08 Brute bonus, C09 roll, C10 root, C11 splash, L03-L06 board-fill, boss merge effects M03-M05, S02 doom, R05 support cells, L11 discount, M01 singularity). Delete what the new movesets replace; keep what a carried die still uses, rekeyed to the new id. Biggest rewrite. |
| `src/server/Rules/Match.luau` | The id allow-list at lines 41-72 (`R01 = true, ...`), and hot id checks: `L11` (line 368), `C04` twinshot (1653), `R05` support cells (1727), `M01` singularity (1797), `R03` volley flag (1798), `R04` poison spread (2055). Rekey or move to data flags. |
| `src/server/Rules/Formulas.luau` | `M01` singularity check (line 157), `L11` discount comment. |
| `src/server/Rules/Catalog.luau`, `src/server/Config/Balance.luau` | `Balance.BossDice` (M03-M05) emptied; Catalog `Bosses` drop table (line 331), Quests/Shop/Match boss-drop code paths (`Match.luau` 844, `Quests.luau` 264, `Shop.luau` 13, client `PlayLogic.luau` 428/485) must accept an empty table. |
| `src/server/Config/Roll.luau` | Pools build themselves from `Dice.Types` (drawn uniformly per rarity): verify the `assert` that every weighted rarity has dice; update `Featured = { "L01", "M01", "L02" }` to new ids (default: L07 Sealcube, M04 Twin Void, L01 Carapax). |
| `src/server/Config/Milestones.luau` | Milestone P10 grants `R01 = 1` (Mist Veil): grant a Rare that exists and is on theme (default R01 Verdict, same id, different die: check the guide text; or R05 Haze to keep the same visible die). Grep other Gifts, Codes, Daily for dice ids (none found). |
| `src/server/Rules/ProfileSchema.luau`, `Refund.luau`, `Config/LegacyDice.luau` (new) | Section 5. |
| `src/server/Rules/Bot.luau`, `Config/Bots.luau`, `tools/sim/*.py` (`lib.py`, `search.py`, `search.spec.luau`) | Bot decks and sim presets name old ids; rebuild the three sim bots with new ids. |

### Shared and client
| File | Change |
|---|---|
| `src/shared/Display.luau` | 62 rows `{ Name, Rarity, Color, World }`; `Display.Dice` ordering = roster order. |
| `src/client/Controllers/Sprites.luau` | `DieArt` rewritten (new id to old art key; TEMP icon dice have no row). |
| `src/shared/DiceAssets.luau` | Regenerated by `tools/build_dice_assets.py` (do not edit by hand). |
| `src/client/Controllers/Dice/*ModelData.luau` (Common, NewCommon, Rare, NewRare, Epic, NewEpic, Legendary, Mythic, Secret) | Styles are keyed by old id and generated by `tools/merge_rarity_modeldata.py` and friends. `Visuals.Apply` works without a style (the style is optional), so TEMP dice need no entry; for reused dice rekey the Styles to the new id. |
| `src/client/Controllers/Effects/Dice/Profiles/*.luau` (43 files named by id) | `git mv` the carried profiles to the new id (28), delete the retired 15, rewrite with new triggers for the new abilities. TEMP dice with no profile fall back to the old projectile path (`DiceWiring` returns false, check `RarityStyles` / `ProjectileStyles` default per rarity, add a generic profile per rarity if the fallback is blank). `Effects/Dice/init.luau` (44 id mentions) and `DiceWiring.luau` (300 id mentions) hold per-id wiring: update. |
| `src/client/Controllers/Effects/NewDice/Styles*.luau`, `LegendaryFx`, `MythicSecretFx`, `EpicCues`, `Effects/RarityStyles`, `ProjectileStyles`, `NewDiceStyles` | Style tables keyed by id: rekey and trim. |
| `src/client/Controllers/Play/DropCutscene/*`, `Roll/Cutscene/*` (RollCutsceneData, RollAdminLogic) | Per-id cutscene data; rekey (Mythic, Secret). `tools/make_cutscene_sfx.py` names ids (45 mentions). |
| `src/client/Controllers/UpdateLog/UpdateLogData.luau` | Dice list in the BETA RELEASE entry: 62 dice, the four worlds, rarity counts. |
| UI that lists dice by world | Optional: show a small world badge from `Display.Dice[id].World`. |

### Tests (hard-coded ids; rewrite with the new ids or loops over `Dice.Types`)
Largest: `dice_wiring_events.spec` (718 mentions), `profile_schema.spec` (169), `moveset.spec` (132), `dicevfxprofiles.spec` (102), `moveset2.spec` (86), `dice_wiring.spec` (66), `ascended.spec` (65), `powerup.spec` (63), `dice_effects_framework.spec` (60), `net_guard.spec` (59), `baglogic.spec` (59), `dice_fields.spec` (49), `legendarydice.spec` (43), `traits.spec` (42), `evolution.spec` (40), `moveset_common/rare/epic/legendary/mythic/secret`, `moveset3.spec`, `dice_classes.spec`, `match.spec`, `claims.spec`, `deck.spec`, `eventfields.spec`, `board.spec`, `epicdice.spec`, `mythicsecretdice.spec`, `abilities.spec`, `dropcutscene.spec`, `vfx_budget.spec`, `upgrade.spec`, `mastery.spec`, `rewards.spec`, `commondice.spec`, `roll_rules.spec`, `evolvelogic.spec`, `dice_models.spec` (its `rarities` table lists ids per ModelData module, and `STUBS`), `die_icons.spec` (asserts 43 dice have art and distinct ids: change to 62 dice, 40 with art, TEMP icon dice exempt), `display_parity.spec`, `piptext.spec`, `pipabilities.spec`, `refund.spec` (add legacy-rarity cases), `tests/luau/support/LegacyC06.luau`. New specs: roster counts (20/16/12/8/4/2), unique names, name length at most 12, every id has Display + Config + Movesets + PipAbilities entry, `SecondEvo` list, migration v21 to v22 remap table, refund of retired ids. `src/snapshots/flight_fix12/R07_before_r12b.luau` is a stale snapshot: ignore or delete.

### Docs
`docs/DICE_CATALOG.md`, `docs/MOVESET_AUTHORING.md` (rarity file id ranges in section 2, the evo-2 id list), `docs/_archive/DICE_NAMES_V2.md` (superseded note), `docs/REVAMP_REFUND.md` (legacy-rarity rule), the icon-prompt markdown (62 dice).

### Hot spots found by grepping `\b[CRELMS][0-9]{2}\b` outside tests
`src/client/Controllers/Effects/DiceWiring.luau` (300), `src/shared/DiceAssets.luau` (151, generated), `NewDice/StylesLegendaries.luau` (135), `Config/DiceClasses.luau` (110), `Sprites.luau` (87), `NewDice/StylesEpics.luau` (75), `Config/Dice.luau` (72), `NewDice/StylesCommons.luau` (63), `NewDice/LegendaryFx.luau` (45), `Effects/Dice/init.luau` (44), `Display.luau` (43), `Rules/Match.luau` (39), `Movesets/Common.luau` (23), `Movesets/Legendary.luau` (22), `RarityStyles.luau` (26), `ProjectileStyles.luau` (21), `LegendaryModelData.luau` (21), `EpicCues.luau` (16), `tools/make_cutscene_sfx.py` (45), `Config/Balance.luau` (BossDice), `Config/Roll.luau` (Featured), `Config/Milestones.luau` (R01 grant), `Rules/Catalog.luau` (boss drop table), `Rules/Formulas.luau` (M01, L11).

## 8. Owner decisions (ruled here, change freely)

| # | Decision | Ruled default |
|---|---|---|
| D1 | Boss-only Mythics M03-M05 are gone; the boss die-drop mechanic is switched off | `Balance.BossDice = {}`; the four Mythics roll from the pool. Alternative: boss drops give a Mythic from the four. |
| D2 | The refund must be enabled with the roster release | Yes (Enabled and ResetInventory together); otherwise the v22 remap runs. |
| D3 | Model reuse is same-rarity only; cross-rarity doc claims get the icon only | Yes (keeps rarity looks honest). |
| D4 | TEMP models are tinted rarity bases built by `build_die.py`; 27 builds and uploads | Yes; emergency alias only for single dice. |
| D5 | TEMP icons use the existing tinted Roll glyph fallback, no new upload | Yes. |
| D6 | Starters stay C01-C05 with new abilities (Manacite, Flurry, Mauler, Venomfang, Deadeye) | Yes; changes what a brand-new player sees on day one. |
| D7 | Secrets: S01 Abductor (Dandadan), S02 Ruinshrine (Jujutsu Kaisen); both evolve twice | Yes. |
| D8 | Lives restoring dice (Ribbonlash, Ardent, Mender, Carapax, Solstice) need a sim check against the lives cap | Sim before release. |
| D9 | Featured banner default | L07 Sealcube, M04 Twin Void, L01 Carapax. |
| D10 | Milestone P10 reward Rare | Verdict (R01) keeps the id; change to Haze (R05) if the player-visible die must stay Mist Veil. |
| D11 | Two-word names are kept where clearer (7); the owner may coin one-word versions (Echofist, Gatehound, Dreamrail) | Kept as is. |
| D12 | Optional engine work (abduct, swap enemies, Leak kind payload) after launch | Deferred. |
| D13 | Retired spare assets (L04, M03, L10 icon; R02, E12, E13, L06, L08, M04 models) | Keep in `_v2/_legacy`, delete after the real art pass. |
