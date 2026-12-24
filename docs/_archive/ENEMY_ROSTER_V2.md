# Enemy roster V2 (internal): factions per world

Replaces nothing yet; `ENEMY_ROSTER.md` stays as the old version. Research notes: `ENEMY_VARIETY_RESEARCH.md`. Nods are internal; in-game names are original. Size classes follow `Worlds.TargetHeight` (Runner 3.2, Grunt 4.0, Brute 6.0, Boss 15 studs). Slot ids stay W#N1..B3 so the code mapping (role + ability) is unchanged.

Rules checked: 10 per world (3N, 2F, 2E, 3B); 3-4 factions; at most 3 enemies per dominant hue; no repeated silhouette in a world. Colours: Dom / Accent / Glow.

## World 1 "Rift Dungeon" - mood: cold dungeon stone, gate light. 4 factions

| Faction | Dominant hue | Crack/glow motif | Slots |
|---|---|---|---|
| A Double Dungeon (kept) | violet-black | cyan hairline cracks, cyan eyes | N2, E2, B1 |
| B Frost Elves | ice blue / white | white-blue crystal shards growing off the body, frost mist, no cracks | N3, F1, B2 |
| C Orc Horde | olive green + rust iron | ember-red cracks in the iron, red war paint, coal glow | E1, B3 |
| D Hive (giant ants) | black-red chitin | maroon wet-gloss highlights, red eyes, no cracks | N1, F2 |

| ID | Role | Faction | Name | Design (one sentence) and silhouette | Dom / Accent / Glow | Materials | Rig pose | Size | Nod | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| W1N1 | Normal | D Hive | Hive Crawler | Armoured six-legged ant-beetle with mandibles; wide low dome | #14110F / #7A1620 / #FF2E3A | glossy chitin | legs splayed, head low | Grunt | giant ants | RECOLOUR of Rift Scarab (purple to black-red, cyan to red) |
| W1N2 | Normal | A Double Dungeon | Gate Wraith | Floating tattered hooded soldier, no legs; tall tapering cloak | #1B1030 / #4B2C8F / #22E5F2 | cloth mist, obsidian | arms hanging, cloak hem free | Grunt | shadow soldiers | KEEP (existing) |
| W1N3 | Normal | B Frost Elves | Frost Elf Scout | Slender hooded elf with a short ice bow and long hair; thin vertical with bow arc | #BFE3F5 / #F4FBFF / #8FD8FF | frost crystal, silver trim, thin cloth | A/T pose, bow arm out | Grunt | ice elves | NEW |
| W1F1 | Fast | B Frost Elves | Rime Hound | Lean wolf-like beast with icicle spine, forward lean; long low body | #CFE8F7 / #7FA8C9 / #BDEBFF | frost fur-plate, ice spikes | gallop pose, tail up | Runner | elf beasts | RECOLOUR of Rift Hound |
| W1F2 | Fast | D Hive | Wing Drone | Small winged ant, red-black with membrane wings; wide span, tiny body | #1A1210 / #5A1520 / #FF3B3B | chitin, dark membrane | wings spread | Runner | winged Jeju ants | RECOLOUR of Shard Bat (crystal wings to smoky red-black membrane) |
| W1E1 | Elite | C Orc Horde | Orc Brute | Hulking tusked orc with iron pauldrons and a club arm; wide shoulders, huge fist | #5E7A3A / #8C3A2A (rust iron) / #FF4B2B | green hide, riveted iron, bone | wide stance, club raised | Brute | high orcs | RECOLOUR of Rift Ogre (green hide, rust iron; add tusks only if owner wants) |
| W1E2 | Elite | A Double Dungeon | Gate Knight | Armoured knight with tower shield and upright sword; shield + blade silhouette | #17102A / #3A2A66 / #22E5F2 | black plate, cyan visor | guard stance | Brute | shadow knights | KEEP (existing) |
| W1B1 | Boss | A Double Dungeon | King Ant (owner model 2026-12-16; replaced the Rift Warden) | tall dark armoured ant-humanoid, antennae, spiked pauldrons, folded translucent wings, red eyes | #14110F / #3A2A33 / #FF2E3A | obsidian chitin | idle, wings folded | Boss | ant king | DONE (owner model, kit HiveSovereign) |
| W1B2 | Boss | B Frost Elves | Frost Matriarch (superseded 2026-12-16 by the Mage Orc, owner Mage Orc model: hooded high-orc shaman, horned skull shoulder, rune-lit forearms, kit HexWarlord) | Tall robed elf queen with an antler-like crown of floating ice shards and a long spear; tall vertical, crown spread | #D8EEF8 / #9AA8C8 (silver-lilac) / #A8E6FF | crystal, silk, silver | arms out, shards orbiting | Boss | ice elf leader | NEW (replaces Umbral Sovereign texture slot; texture parked) |
| W1B3 | Boss | C Orc Horde | Orc Warlord | Huge scarred orc with a greataxe, back banner and spiked shoulder plates; wide with tall axe and banner | #4C6B2E / #2B2B2E (black iron) + #B3222B (red cloth) / #FF5A2A | hide, black iron, red cloth, bone | axe overhead | Boss | high orc chief | NEW (replaces Rift Hydra) |

Hue count W1: violet 3 (N2, E2, B1), ice blue-white 3 (N3, F1, B2), green 2 (E1, B3), black-red 2 (N1, F2). Silhouettes all distinct (dome, cloak, bow-slender, hound, wings, club-brute, shield knight, slab, crowned queen, axe+banner).

Retired: Stone Imp (W1N3 old), Gate Hydra, Umbral Sovereign (texture parked, reserve for a final "all-faction" capstone or a later stage). Optional cheap extra: Stone Imp recoloured olive-brown as a "Warren Goblin" orc-grunt alt for faction C (no new geometry).

### Recolour options for existing models (cheap variety)

| Model | Default | Alt A | Alt B |
|---|---|---|---|
| Rift Scarab | Hive Crawler black-red | Frost Beetle (ice blue, white shards) | Desert Scarab (sandy ochre + amber cracks) |
| Gate Wraith | violet-black, cyan | Red Gate Wraith (charcoal + crimson) | Snow Shade (white-blue, translucent) |
| Stone Imp | retired | Warren Goblin (olive, brown) | Golem Imp (sandstone + amber cracks) |
| Rift Hound | Rime Hound | Cinder Hound (charcoal + ember) | Dire Wolf (grey-brown, plain) |
| Shard Bat | Wing Drone | Frost Bat (ice crystal wings) | Cave Bat (violet, as original) |
| Rift Ogre | Orc Brute | Frost Troll (pale blue) | Magma Ogre (charcoal + lava) |
| Gate Knight | violet | Red Gate Knight (crimson, horned helm via texture) | Frost Knight (silver-white) |
| Rift Warden | violet | Frost Warden (glacier blue) | Ember Warden (black + orange cracks) |

## World 2 "Infinite Rooms" - mood: night blue forest, moon-white, mist. 4 factions

| Faction | Dominant hue | Crack/glow motif | Slots |
|---|---|---|---|
| A Wisteria Hollow | ash grey-teal | lilac wisteria glow petals, no cracks | N1, F1, E1 |
| B Thread Hollow (spider family) | bone white | red thread lines instead of cracks, white web | N2, F2, B3 |
| C Drum Manor | lacquer brown + amber | amber lantern light leaking through seams, drum rings glow | N3, B2 |
| D Gilded Quarter | black + gold + crimson | gold leaf seams, floating crimson sash ribbons | E2, B1 |

| ID | Role | Faction | Name | Design and silhouette | Dom / Accent / Glow | Materials | Rig pose | Size | Nod | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| W2N1 | Normal | A | Many-Hand Lurker | Mound of grey hands with one small horned head peeking out; round lump of fingers | #5C6B6A / #8C7BC4 / #B9A6FF | cold skin, moss | crouched, hands splayed | Grunt | hand demon | NEW |
| W2N2 | Normal | B | Thread Spinnerling | Small pale spider-child with red thread loops from its hands; low round, 8 thin legs | #E6E2D4 / #C0392B (thread) / #FF3040 | pale skin, thread | crouched, arms out | Grunt | spider family | NEW |
| W2N3 | Normal | C | Lantern Drummer | Hunched drummer with a lantern pole and a small drum on its back; hunched with pole | #6B4A32 / #E8D8B0 (drum skin) / #FFB347 | wood, hide, paper | pole in hand | Grunt | drum mansion | NEW |
| W2F1 | Fast | A | Moss Stalker | Lean four-legged mountain beast with moss mane and bone mask; long low with mane | #4F6B5A / #D9D9C8 (bone) / #B9A6FF | moss, bone | pounce pose | Runner | forest demons | NEW |
| W2F2 | Fast | B | Silk Moth | Pale moth with web-pattern wings trailing thread; wide wings, tiny body | #EDE8DA / #B8B8C8 / #FF3040 | silk, powder | wings spread | Runner | spider silk | NEW |
| W2E1 | Elite | A | Horned Oni Brute | Big grey-blue oni with two horns and an iron-studded club; wide shoulders, club | #55687A / #2B2B33 (iron) / #B9A6FF | skin, iron | club raised | Brute | oni | NEW |
| W2E2 | Elite | D | Sickle Butcher | Hunched bulky demon with two long curved sickles, gold trim and black sash; hunched with long blades | #1C1A22 / #D4A83A / #B3122A | cloth, lacquer, steel | sickles crossed | Brute | entertainment district brute | NEW |
| W2B1 | Boss | D | Ribbon Queen | Tall dancer with a fan of floating crimson sashes and gold hair ornaments; tall, ribbon fan | #231B28 / #D4A83A / #E02060 | silk ribbons, lacquer | ribbons flared | Boss | entertainment district dancer | NEW |
| W2B2 | Boss | C | Drum Demon | Round giant with drums set into chest and shoulders; round torso with drum rings | #5A3C28 / #E8D8B0 / #FFB347 | wood, hide, lantern paper | arms on drums | Boss | drum mansion | NEW |
| W2B3 | Boss | B | Silk Matriarch | Huge spider body with a pale robed torso and a veil of red threads; wide legs, central torso | #E4E0D0 / #8A1C24 / #FF3040 | silk, bone, chitin | legs planted | Boss | spider mother | NEW (replaces Mountain Serpent) |

Hue count: grey-teal 3, bone-white 3, brown 2, black-gold 2. Retired: Mask Spirit, Moon Prowler, Crimson Moth, Thread Weaver (merged into Matriarch), Crescent Lord, Mountain Serpent. Optional: Dream Train carriage boss as a later fifth faction (raw flesh pink + brass).

## World 3 "Spiral Town" - mood: suburban night, teal sky, neon accents. 4 factions

| Faction | Dominant hue | Crack/glow motif | Slots |
|---|---|---|---|
| A Folk Yokai | red-orange + white | orange ghost-fire licks and spiral marks | N1, F1, B1 |
| B Grey Visitors | silver-grey | magenta underlight and tractor-beam pulse | N2, F2 |
| C Backwoods Cryptids | olive + peach | sickly yellow eyes, wet gloss | N3, E1, B3 |
| D Machine Kin | gunmetal | lime/teal power seams | E2, B2 |

| ID | Role | Faction | Name | Design and silhouette | Dom / Accent / Glow | Materials | Rig pose | Size | Nod | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| W3N1 | Normal | A | Hair-Curtain Ghost | Floating pale ghost in a white dress under a curtain of black hair; tall veil | #E8E4DC / #1A1A1A / #FF7A2A | cloth, hair | floating, arms hanging | Grunt | urban legend ghost | NEW |
| W3N2 | Normal | B | Grey Scout | Small big-headed grey alien, thin body, large dark eyes; big oval head | #AEB6BF / #5E6A78 / #FF3FA8 | smooth skin, chrome belt | idle, head tilt | Grunt | grey aliens | NEW |
| W3N3 | Normal | C | Stump Imp | Squat peach-orange imp with an oversized head and yellow eyes; tiny body, big head | #E89B6B / #6B4A2E / #E8E04A | rubber skin | crouched | Grunt | small cryptid | NEW |
| W3F1 | Fast | A | Highway Hag | Crawling hag on all fours, crimson cloth, long arms; low long limbs | #B3262B / #1A1A1A / #FF7A2A | cloth, rubber skin | sprint crouch | Runner | speed yokai | NEW |
| W3F2 | Fast | B | Saucer Drone | Small chrome saucer with dangling tentacle legs; disc + legs | #C9D1D9 / #3A4654 / #FF3FA8 | chrome, glass | tilted hover | Runner | UFOs | NEW |
| W3E1 | Elite | C | Spade-Head Hood | Tall dark hooded figure with a spade-shaped glowing head; tall cone + spade | #2E3322 / #8A9A4A / #E8E04A | hood cloth, wet skin | arms hidden, tall | Brute | flat-headed cryptid | NEW |
| W3E2 | Elite | D | Tripod Walker | Gunmetal tripod with a single big dome eye; three legs, dome | #4A5560 / #1E262E / #7CFF4A | steel, glass | legs wide | Brute | alien machines | NEW |
| W3B1 | Boss | A | Highway Hag | Crawling road yokai, white mane with one dark lock, torn red dress, gold spiral coins | #B3283C / #ECE4EC / #FF9A3A | cloth, hair, gold | crawling | Boss | highway yokai | BUILT 2026-12-22 |
| W3B2 | Boss | D | Core Mothership | Floating machine core with rotating rings and a beam emitter; sphere + rings | #3B4A56 / #1E262E / #2EE6C8 | steel, energy glass | rings tilted | Boss | alien ship | NEW |
| W3B3 | Boss | C | Black Mound | Enormous black mass with dozens of pink-white eyes and rubbery limbs; huge blob | #0F0F12 / #E87FA8 / #FFE6F0 | tar, wet fur | slumped | Boss | giant black mass | NEW (replaces Spiral Idol) |

Hue count: white/grey 3 (N1, N2, F2 are different greys/whites; owner may nudge N2 to blue-grey), red-orange 2, olive/peach/black 3 distinct, gunmetal 2. Retired: Shrine Wisp, Tunnel Hag (becomes Highway Hag), Rubber Giant, Spiral Idol.

**Superseded 2026-12-22.** World 3 was built from the sheets in `Assets/Models/Enemies/_v2/References/W3_SpiralTown` instead of this table: see [ENEMY_ROSTER.md](ENEMY_ROSTER.md) for the 12 enemies in the game.

## World 4 "Cursed City" - mood: night streets, black and crimson, electric blue. 4 factions

| Faction | Dominant hue | Crack/glow motif | Slots |
|---|---|---|---|
| A Street Curses | charcoal | yellow slit eyes, red mouth glow | N1, F2, E1 |
| B Patchwork | blue-grey flesh | pink-lavender stitch lines glow | N3, B1 |
| C Seal Court | paper white + electric blue | vermilion seal glyphs, blue barrier light | N2, E2 |
| D Calamity | lava / forest / sea (one each) | lava cracks / green spore glow / teal bioluminescence | F1, B2, B3 |

| ID | Role | Faction | Name | Design and silhouette | Dom / Accent / Glow | Materials | Rig pose | Size | Nod | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| W4N1 | Normal | A | Many-Eye Blob | Lumpy slug with many yellow eyes; round lump | #2B2B33 / #5A3A6B / #E8E04A | slick hide | slumped | Grunt | lesser curse | NEW |
| W4N2 | Normal | C | Talisman Ghoul | Hunched figure wrapped in paper talismans; hunched strips | #EDEAE0 / #C0392B / #2D7BFF | paper, ink | arms dangling | Grunt | seals | NEW |
| W4N3 | Normal | B | Stitched Husk | Human-shaped shambler with mismatched limbs and visible seams; humanoid | #7A8A9C / #C98AB8 / #E6A8E0 | skin, suture | arms low | Grunt | transfigured humans | NEW |
| W4F1 | Fast | D | Tide Skitterer | Fish-bodied curse on lanky legs, wet teal scales; long low fish | #1F6F7A / #E0F7F4 / #3EE6D0 | scales, slime | sprint | Runner | ocean curse | NEW |
| W4F2 | Fast | A | Street Stalker | Lanky four-legged curse with a long red tongue; lean tall legs | #25252C / #6B2A4A / #FF3040 | slick hide | stalking crouch | Runner | stalker curse | NEW |
| W4E1 | Elite | A | Maw Brute | Dark crimson muscle curse with a big toothed mouth on its chest; wide trunk | #4A0F18 / #1A1A1F / #FF3040 | muscle, hide | wide stance | Brute | higher-grade curse | NEW |
| W4E2 | Elite | C | Barrier Warden | Floating shape under a translucent blue dome with white paper ring; dome + body | #DCE8F5 / #C0392B / #2D7BFF | energy glass, paper | floating | Brute | barrier | NEW |
| W4B1 | Boss | B | Patchwork Calamity | Giant stitched creature of mismatched limbs; huge asymmetric | #6E7F93 / #B07AA8 / #E6A8E0 | skin, sutures | hunched | Boss | disaster curse | NEW |
| W4B2 | Boss | D | Ember Colossus | Rock-and-lava giant with a volcano head; massive trapezoid | #1C1A1A / #E86A1E / #FFB347 | rock, lava | fists on ground | Boss | volcano curse | NEW |
| W4B3 | Boss | D | Grove Titan | Tree-bodied giant with branch arms and flower buds; tall branching | #4C5E2E / #7A4A2A / #A8E86A | bark, moss, flowers | arms out | Boss | forest curse | NEW (replaces Cocoon Colossus) |

Hue count: charcoal 2 (N1, F2) plus crimson 1 (E1), blue-grey 2, white/blue 2, lava/teal/green 1 each. Retired: Drain Slime, Curse Swarm, Four-Hand Sovereign (kept as later capstone "Maw King": crimson-black), Cocoon Colossus.

## Modelling to-do (owner, ordered by priority)

New models: W1 3, W2 10, W3 10, W4 10 = 33. Plus 5 W1 recolours (texture only: Scarab, Bat, Hound, Ogre, optional goblin alt).

1. W1 (live world, finish first): Frost Elf Scout, Frost Matriarch, Orc Warlord (3). Recolour Hound, Scarab, Bat, Ogre.
2. W2 Wisteria and Thread (6): Many-Hand Lurker, Moss Stalker, Horned Oni Brute, Thread Spinnerling, Silk Moth, Silk Matriarch.
3. W2 Drum and Gilded (4): Lantern Drummer, Drum Demon, Sickle Butcher, Ribbon Queen.
4. W4 Street and Calamity (6): Many-Eye Blob, Street Stalker, Maw Brute, Tide Skitterer, Ember Colossus, Grove Titan.
5. W4 Seal and Patchwork (4): Talisman Ghoul, Barrier Warden, Stitched Husk, Patchwork Calamity.
6. W3 (10): Folk (Ghost, Hag, Beast), Grey (Scout, Drone), Cryptid (Imp, Hood, Mound), Machine (Tripod, Core).

Possible savings: recolour reuse across worlds (Rime Hound shape as W2 Moss Stalker, Rift Ogre as W2 Horned Oni Brute and W4 Maw Brute) would cut up to 3 new models if the owner accepts a shared shape.

## Enemy selection design note (for code agents)

Goal: each wave is visually coherent, the world as a whole varied.

1. Add `Faction` to each variant in `Worlds.luau` and a per-world ordered `Factions` list.
2. Wave theme: split the run into blocks of 5 waves (or per stage). Theme faction of a block = hash(runId, world, block) over the world's factions; stage 1 block 1 is fixed to the signature faction (W1 Double Dungeon) so new players see the established look.
3. Look(world, role, ability, runId, seq) needs the wave: add `wave` or block id. Non-boss pick = 75% from the theme faction's pool for that role, 25% from a guest faction (also hashed), using the same Random seed. Because seq is the spawn counter, keep the pick a pure function of (runId, wave block, seq).
4. If the theme faction has no variant for that role (Hive has no Elite, Orcs have no Normal/Fast), fall back to the full role pool, preferring the nearest factions in the list order. Never return nil for a valid role.
5. Bosses stay mapped by ability (BossLook); a boss wave sets the block theme to the boss faction for the following block so the arena changes feel intentional.
6. Never mix two factions in one spawn slot across lanes (Duel lanes share seq, so they already match).
7. Test: pure unit test that all (world, role) pools are non-empty, that one block uses at most two factions, and that results are deterministic.

## Open questions for owner

1. Retire Stone Imp or keep as optional Warren Goblin (recolour)? Umbral Sovereign texture: park or make a late-world capstone?
2. Should Hive (ants) get a boss (Hive Tyrant) in place of Orc Warlord, since ants are strongly tied to the Jeju arc?
3. W3 white/grey hues (Hair-Curtain Ghost, Grey Scout, Saucer Drone) are close: nudge Grey Scout to blue-grey?
4. Faction themes by 5-wave block or by stage?
5. Accept cross-world shape reuse to save models?

## Reference image status (generated with Gemini image model, 2026-12-15)

| ID | Hero | Turnaround | Retries | Notes (reference traits used) |
|---|---|---|---|---|
| W1N3 Frost Elf Scout | done | done | 1 | owner ice_elves_ref.png (blue skin, long white hair + braid, long pointed ears, fur ruff, sly grin) + Gate Wraith render for style; palette skin #9FC8F0, hair/fur #F4F8FF, cloth #7FA8D8 |
| W1B2 Frost Matriarch | done | done | 1 | same ice elf ref + Scout hero; antler ice-shard crown, spear, fur ruff |
| W1B3 Orc Warlord | done | done | 0 | Rift Ogre render for style only; archetype text: tusked heavy jaw, hunched, spiked iron plates, red banner. WEAK: no web likeness refs collected, head smaller than anime orcs |
| all other V2 enemies | pending | pending | - | see References/_v2_prompt_queue.json (status field); web research (images per enemy into References/_research) not done |

Files: Assets/Models/Enemies/_v2/References/W1_RiftDungeon/. Gemini image quota was available (no limit hit) but work stopped at 3 of 37 enemies.

### World 2 reference status (2026-12-15)

All 10 W2 enemies: research images done (docs/ENEMY_REFERENCE_SOURCES_W2.md); hero and turnaround NOT generated: Gemini and ChatGPT image limits hit (Gemini resets 20:36, ChatGPT 21:23). Prompts: References/W2_MoonlitMountain/_w2_v2_prompts.json. Weak likeness expected: W2F1, W2F2.

### World 4 Cursed City (2026-12-15)

All 10 W4 entries: hero pending, turnaround pending. Research references collected (see docs/ENEMY_REFERENCE_SOURCES_W4.md). Blocked: Gemini usage limit reached (resets 20:16), ChatGPT out of image creations (try again 21:23). No images generated. Weak research: W4N2, W4F2, W4E1, W4E2 (no canon match).

Update 2026-12-15 (later): Gemini (edu mtroyal.ca account, /u/2) and ChatGPT both re-tested: Gemini still 'Limit reached' (resets 20:16), ChatGPT 'out of images' (try again 21:23). Still 0 of 20 W4 images generated. Prompts and the upload set (2 owner style renders + 2 likeness refs per enemy from _research/W4_CursedCity) are ready; retry after the resets.

W2 retry 2026-12-15 17:54 ADT: Gemini (default account, /u/1 shows first-run terms dialog I did not accept, /u/2 also Limit Reached) and ChatGPT (out until 9:23 PM) still limited. 0 of 10 W2 heroes/turnarounds generated.

### World 3 Spiral Town reference status (2026-12-15, evening run)

Blocked: Gemini limit reached on both signed-in accounts (default and edu u/2; resets 20:16) and ChatGPT out of images (resets 21:23). Only W3F1 Highway Hag hero exists (W3F1_HighwayHag.png, generated earlier; checked OK: white mane, crimson cloth, orange fire at hands, all fours; turnaround pending). Other 9 W3 entries: hero and turnaround pending. Research images (2-4 each) exist in References/_research/W3_SpiralTown/ for all except W3B2 (none yet). Old V1 images (GrudgeSpirit, GreyVisitor, ShrineWisp) are retired designs except N1/N2 loosely match; write new ones with _v2 suffix once quota returns. Prompts: References/_v2_prompt_queue.json (elf/humanoid rewrite not needed for W3).


## W1 owner decision (2026-12-15): three factions only
World 1 is built only from ICE ELVES, GIANT ANTS and HIGH ORCS; the Double Dungeon faction is ignored (old purple models being replaced). Bosses resemble the anime's ice-elf lord, ant king and orc lord in chunky low-poly form, with original names. Reference notes: `ENEMY_REFERENCE_SOURCES_W1.md`.

| ID | Role | Faction | Name | Look | Palette dom / accent / glow | Image status |
|---|---|---|---|---|---|---|
| W1N1 | Normal | Ants | Hive Soldier | crimson-black segmented carapace, helm head, long antennae, narrow eyes, thin clawed limbs | #1A1210 / #7A1620 / #FF2E3A | NOT generated (limit) |
| W1N2 | Normal | Orcs | High Orc Raider | red or green-grey striped hide, tusks, white wraps, fur collar, cleaver | #5E7A3A / #8C3A2A / #FF4B2B | NOT generated |
| W1N3 | Normal | Elves | Frost Elf Scout | existing hero (done earlier) | #BFE3F5 / #F4FBFF / #8FD8FF | done earlier, keep |
| W1F1 | Fast | Elves | Frost Elf Skirmisher | slim runner, twin ice daggers, long hair streaming | #CFE8F7 / #7FA8C9 / #BDEBFF | NOT generated |
| W1F2 | Fast | Ants | Wing Drone | small winged ant, membrane wings | #1A1210 / #5A1520 / #FF3B3B | NOT generated |
| W1E1 | Elite | Orcs | High Orc Brute | huge, iron pauldrons, skull trophy, club/axe | #5E7A3A / #8C3A2A / #FF4B2B | NOT generated |
| W1E2 | Elite | Ants | Hive Knight | big spiked pauldrons, thick armour plates, helm head | #14110F / #7A1620 / #FF2E3A | NOT generated |
| W1B1 | Boss | Ants | King Ant (ant-king look) | tall dark armoured ant-humanoid, antennae, spiked pauldrons, 4 long translucent wings, red glow | #14110F / #3A2A33 / #FF2E3A | NOT generated |
| W1B2 | Boss | Elves | Frost Regent (ice-elf-lord look) | wild white hair, long ears, grin, fur parka ruff, diamond-panel tunic, ochre cuff, curved ice dagger | #9FC8F0 / #F4F8FF / #A8E6FF | NOT generated (Frost Matriarch exists as an extra) |
| W1B3 | Boss | Orcs | Skull Warlord (orc-lord look) | huge hooded orc, horned skull shoulder, skull-and-rib necklace, red plate armour, rune-lit forearms, tusks, glowing red eyes | #3A2A2A / #B3222B / #FF4B2B | NOT generated (old Orc Warlord was weak) |

Old rows above for W1 (Double Dungeon, recolour notes) are superseded by this section.

### W1 status rows (2026-12-15)
All W1 reference images blocked: Gemini u/0 and u/2 and ChatGPT report image limit reached; research done (see sources file, 17 images collected).
