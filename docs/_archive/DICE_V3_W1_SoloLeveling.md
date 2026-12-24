# Dice V3, World 1 Rift Dungeon (dungeon-hunter anime homage)

Status: design draft for owner review, 2026-12-15. Design only: no code, no src edits. 15 dice: 5 Common, 4 Rare, 3 Epic, 2 Legendary, 1 Mythic. Player-facing names and text are original homages; the "Reference" lines are internal notes about which idea in the anime each die comes from.

Conventions
- Rows are player text: at most about 14 words per line, real numbers, no licensed names.
- Damage numbers are % of the die's reference hit unless "max hp" / "current hp" is written. Time in seconds, radius in studs.
- Rows stack: pip 7 runs every row from pips 1-7. A move's damage never triggers another move.
- Bosses are never frozen, rooted, stunned, linked or rewound; each row gives the boss alternative where it matters.
- Power rating targets (from `Config/Dice.luau` comments, owner balances later): Common ~150, Rare ~500, Epic ~2800, Legendary ~16000, Mythic ~20000. Capstone is about 3-4x the base power.
- [NEW ENGINE] marks anything the current effect vocabulary (docs/MOVESET_AUTHORING.md) does not cover. Everything unmarked uses existing triggers and effects.

---

## 1. Variety table (World 1 only)

| Die | Rarity | Triggers used | Damage shape | Status / signature mechanic |
|---|---|---|---|---|
| Rush Blade | C | Atk every N, Crit, Kill, Tap | single target, multi-stab | attack-speed stacks (sprint) |
| Far Shot | C | lane position, Nth hit, first-hit-per-wave, Tap | pierce, snipe | damage-taken mark (focus fire) |
| Bear Maul | C | Nth hit, Hit vs Brute/Boss, Tap | ground slam blast | slow, stun, Brute weakening |
| Toxic Fang | C | Hit (2nd shot), Kill, Cd | two-shot split | poison stacks |
| Rift Crystal | C | Kill, mana meter, Tap | charged blast, lane flash | mana meter (charge) |
| Rank Seal | R | streak, Kill, Boss spawn, Tap | blast + spill | mark, execute under 15% |
| Quest Chest | R | KillA every N, Wave start/end, Ally Cast | none (economy) | MP income, free summons, co-op pay |
| Hive Soldier | R | Kill, Nth hit, Summon, Cd | random swarm hits | colony speed stacks on summon |
| Gate Hound | R | Atk every N, Crit, Boss spawn, Tap | three-target triple bite | root, bleed, boss fear (weak) |
| Shade Soldier | E | Cd, Merged, MergeA, Tap | board manipulation | swap, mimic, morph (type copy) |
| Blood Knight | E | Nth hit, Kill, Leak, Boss spawn, Tap | pierce + chain blades, execute | kill-streak damage, retaliation |
| Frost Warlord | E | Nth hit, Crit, Hit vs Slowed, Boss spawn, Tap | ice-spike zones | slow, freeze, boss seal |
| Ant Sovereign | L | Atk every N, Kill, Leak, Wave start, Tap | aerial dive | devour meter, life restore, free dice |
| Orc Shaman | L | Nth hit, Wave start, Cd, Tap | gravity pull + fire pillar | pull, burn, team damage hymn |
| Shadow Sovereign | M | Nth kill, Leak, Boss spawn, Passive, Cd, Tap | shadow army hits, % hp | shadows, domain buff, pull + slam, window |

Signature-mechanic uniqueness check (no two W1 dice share one): sprint stacks (Rush Blade), mark/snipe (Far Shot), slam + Brute weakening (Bear Maul), poison (Toxic Fang), mana meter (Rift Crystal), rank execute (Rank Seal), quest economy (Quest Chest), colony swarm (Hive Soldier), triple-head bite + root (Gate Hound), swap/mimic (Shade Soldier), blade streak + retaliation (Blood Knight), freeze realm (Frost Warlord), devour + dive (Ant Sovereign), gravity + hellfire (Orc Shaman), army window + domain (Shadow Sovereign). Burn only on Orc Shaman, poison only on Toxic Fang, freeze only on Frost Warlord, root only on Gate Hound, shadows only on Shadow Sovereign.

---

## 2. Dice

Conventions per die: Name, rarity, Reference (internal), Concept, Palette, Model, Icon, Base attack, Pip 1-2 / 3-4 / 5-6 / 7, Trigger/tap summary, Co-op/Duel, VFX beats. Evolvable dice add Evo stages as full movesets.

### COMMON

#### W1-C1 Rush Blade (rarity Common)
- Reference: the hero's fast dagger flurries and short sprint bursts.
- Concept: a fast stabbing dagger that rushes faster the more it kills.
- Palette: `#B9A7E8` `#4B3A8C` `#E8E8F5`
- Model: reuse `C02_Needle` (Rift Dagger). Icon: keep, no new icon needed (name text only).
- Base attack: single target stab, 1.75 stabs/s, white-violet afterimage slash.
- Pip 1-2: Strikes 1.75 times a second. Every 6th hit adds 75 flat damage.
- Pip 3-4: On crit: repeat the hit for 100%. Every 8th attack: 4 flurry stabs on the front, 50% each.
- Pip 5-6: On kill: +10% attack speed for 1.5s, up to 3 stacks. Passive: +10% damage.
- Pip 7: All earlier +50% buffs, +50% duration. Tap (35s cd, auto): sprint 5s, +80% attack speed.
- Trigger/tap: Atk every 8, Crit, Kill, Tap (sprint).
- Co-op/Duel: none.
- VFX beats: windup: blade blur; hit: afterimage dashes; signature: sprint streaks and speed lines on the die.

#### W1-C2 Far Shot (Common)
- Reference: the long-range hunters of the hunter guild raids who pick off the strongest monster.
- Concept: a sniper bow that marks the strongest enemy and punishes whatever crosses the lane.
- Palette: `#7FD1AE` `#2C5A4A` `#F2E9C9`
- Model: reuse `C05_Longshot` (Hunter Bow). Icon: keep.
- Base attack: arrow at the toughest enemy, long fast shaft with a green trail.
- Pip 1-2: Aims at the toughest enemy. 1 hit per second.
- Pip 3-4: Enemy at 75% of the lane (4s cd): 500% damage. Every 3rd hit: pierce 3 enemies, 100%.
- Pip 5-6: First hit each wave: enemies take +10% damage for 4s. Passive: +12% damage.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto on a boss): strongest enemy takes 1000%, +25% damage taken 5s.
- Trigger/tap: Lane at 0.75, Nth hit, Wave, Tap.
- Co-op/Duel: none.
- VFX beats: windup: scope glint on target; hit: arrow thud and red mark; signature: arrow rains down the lane.

#### W1-C3 Bear Maul (Common)
- Reference: the heavy ice bear shadow, a brute that wins by sheer weight.
- Concept: a slow, heavy slam that slows crowds and weakens big enemies.
- Palette: `#9FC5E8` `#3F4E6B` `#F4F7FB`
- Model: reuse `C03_Hammer` (Gate Maul); add a frost-fur trim in the texture only. NEW ICON (frosty).
- Base attack: slow heavy overhead slam, 285 damage at 0.55/s.
- Pip 1-2: Slow heavy hit, +12% damage vs armored.
- Pip 3-4: Every 4th hit: blast 10 studs for 45%, slow 25% for 1.5s.
- Pip 5-6: Hitting Brutes or Bosses: they take +10% damage for 4s. Passive: +15% damage.
- Pip 7: All earlier +50% damage, +25% radius. Tap (45s cd, auto): front enemy takes 1200%, non-bosses stunned 1.5s.
- Trigger/tap: Nth hit, Hit vs Brute/Boss, Tap.
- Co-op/Duel: Duel pressure, pip 7 Tap: also locks 1 opponent die for 2s (through the budget).
- VFX beats: windup: paw raised, frost mist; hit: ground ring with ice shards; signature: roar shockwave, floor crack.

#### W1-C4 Toxic Fang (Common)
- Reference: the poison-fang dagger carried by a poison-using gate boss.
- Concept: two venom fangs; the second always goes for a different enemy.
- Palette: `#7BD34A` `#2F4A1A` `#E8F5C9`
- Model: reuse `C04_Twinshot` (Twin Fang), green venom tint on the blades. NEW ICON (green).
- Base attack: two shots, the second at a random enemy, green dripping bolts.
- Pip 1-2: Fires two shots, the second at a random enemy.
- Pip 3-4: 2nd shot: poison 40% damage/s for 4s, up to 3 stacks. Every 6th shot: second poison dose to all targets hit.
- Pip 5-6: On kill: other fang's next shot crits. Passive: +12% damage.
- Pip 7: All earlier +50% damage, +25% duration. Every 10s: poison every enemy 40%/s for 5s.
- Trigger/tap: Hit (2nd shot), Kill, Cd every 10s.
- Co-op/Duel: none.
- VFX beats: windup: fangs drip; hit: green splash on the target; signature: purple-green mist over the whole lane.

#### W1-C5 Rift Crystal (Common)
- Reference: the mana stones dropped by gate monsters.
- Concept: a crystal that fills with mana from kills and releases it in a charged shot.
- Palette: `#B46BFF` `#3A1B6B` `#F1E3FF`
- Model: reuse `C01_Pebble` (Mana Shard). Icon: keep (crystal).
- Base attack: glowing shard bolt, hits Grunts for 5% more.
- Pip 1-2: Hits Grunts for 5% more damage.
- Pip 3-4: Grunt kills: +1 mana. 5 mana: charged shot, 8-stud blast, 120%.
- Pip 5-6: Brute or Boss kills: +3 mana. Passive: +10% damage.
- Pip 7: All earlier +50% damage, +25% radius. Tap (6s cd, auto at 8 enemies / Boss / full mana): every enemy 45%, +20% per mana.
- Trigger/tap: Kill, meter threshold, Tap.
- Co-op/Duel: none.
- VFX beats: windup: crystal pulses brighter per mana; hit: ring burst; signature: lane-wide purple flash.

### RARE

#### W1-R1 Rank Seal (Rare)
- Reference: the hunter rank system, E to S, judging a monster's grade.
- Concept: a seal that marks enemies and executes the weakest-ranked ones.
- Palette: `#FFD166` `#6B3FB5` `#FFFFFF`
- Model: reuse `R06_Hex` (Rank Mark). Icon: keep.
- Base attack: stamps a rank mark, hex stacks on the target.
- Pip 1-2: Marks enemies; each mark makes them take more damage (max 3 stacks).
- Pip 3-4: 3rd hit in a row: blast 10 studs, 100%. On kill: 2 enemies behind take 80%, +15% damage taken 5s.
- Pip 5-6: Passive: +10% damage, +30% vs Brutes and Bosses. Boss spawn: it takes +20% damage for 10s.
- Pip 7: All earlier +50% damage, +25% duration. Tap (30s cd, auto): enemies under 15% health die, bosses lose 4% max hp.
- Trigger/tap: streak, Kill, Boss spawn, Tap.
- Co-op/Duel: none.
- VFX beats: windup: rank letter hovers on target; hit: letter climbs, blast; signature: red verdict line sweeps the lane.

#### W1-R2 Quest Chest (Rare)
- Reference: the system's quests and rewards that pay out for objectives.
- Concept: an economy die: every few kills a quest completes and pays.
- Palette: `#FFC94D` `#3B2A7A` `#FFF3C4`
- Model: reuse `R07_Tithe` (Loot Pouch); add a chest lid to the model if the owner wants. NEW ICON (chest).
- Base attack: weak gold coin shot (low damage, economy role).
- Pip 1-2: Weak coin shot. Kills on this lane pay +5% MP.
- Pip 3-4: Every 8th kill on the lane: +1 summon of MP. Wave clear: +0.5 summon.
- Pip 5-6: Passive: Power Ups 15% cheaper, +10% damage. Boss kill: +2 summons.
- Pip 7: All earlier +50%. Tap (50s cd, auto): next 3 summons are free; teammate gets +1 summon.
- Trigger/tap: KillA every 8, Wave clear, Boss kill, Tap.
- Co-op/Duel: Co-op: pip 7 Tap pays the teammate 1 summon of MP. Duel: none.
- VFX beats: windup: quest scroll flashes; hit: coin burst at the kill; signature: gold coin shower over the board.
- [NEW ENGINE] optional: a timed quest ("kill 12 in 20s") needs a countdown and a pass/fail state; the draft above avoids it.

#### W1-R3 Hive Soldier (Rare)
- Reference: the ant soldiers of the island raid, many small fast attackers swarming at once.
- Concept: a swarm die: kills burst into ants, summons make the colony faster.
- Palette: `#8C3A3A` `#2A1A2E` `#E85D5D`
- Model: NEW MODEL (ant-head die, mandible pips). NEW ICON.
- Base attack: bites the front for 100%; every 3rd attack a second ant hits a random enemy for 60%.
- Pip 1-2: Bites the front enemy. Every 3rd attack: a second ant hits another enemy for 60%.
- Pip 3-4: On kill: 2 ants hit 2 random enemies for 70% each. Every 5th hit: pierce 2 enemies, 90%.
- Pip 5-6: Each summon: +25% attack speed for this die for 4s. Passive: +12% attack speed.
- Pip 7: All earlier +50% damage, targets x2. Every 12s: 8 ants hit random enemies for 110% each.
- Trigger/tap: Atk every 3, Kill, Nth hit, Summon, Cd.
- Co-op/Duel: none.
- VFX beats: windup: mandibles snap; hit: small crimson shock; signature: a swarm of ant silhouettes sweeps the lane.

#### W1-R4 Gate Hound (Rare)
- Reference: the three-headed guard hound at a gate.
- Concept: three heads bite three different targets, and the boss fears its glare.
- Palette: `#2E4A7A` `#9AD0FF` `#E8F3FF`
- Model: NEW MODEL (three-headed die face, fangs as pips). NEW ICON.
- Base attack: triple bite: front, strongest, weakest each 60%.
- Pip 1-2: Three heads bite the front, the strongest and the weakest enemy for 60% each.
- Pip 3-4: Every 4th attack: all three bite for 110%, bleed 40%/s for 3s. On crit: root 1.5s (not bosses).
- Pip 5-6: Boss spawn: it takes +15% damage for 8s. Passive: +12% damage.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto on a boss): three bites 400% each, bleed 100%/s for 4s.
- Trigger/tap: Atk every 4, Crit, Boss spawn, Tap.
- Co-op/Duel: none.
- VFX beats: windup: three eyes glow; hit: three claw slashes; signature: a ghost hound leaps across the lane.

### EPIC

#### W1-E1 Shade Soldier (Epic)
- Reference: the shadow soldier who swaps places with the hero at any distance, and the shadow's ability to copy and mimic.
- Concept: a shadow die that swaps, mimics and copies other dice on the board.
- Palette: `#2B1B4A` `#7B3FE4` `#D7C2FF`
- Model: reuse `E02_Mirror` (Shade Twin). Icon: keep.
- Base attack: shadow bolt at the front, copies the top pip of the board.
- Pip 1-2: Shadow bolt, 100%. Copies the highest pip of the other dice on your board.
- Pip 3-4: Every 10s: swap with a random die; both +25% damage for 4s. Merged into: copy an adjacent die type for 6s.
- Pip 5-6: Every 8s: repeat the last move of an adjacent die. Passive: +10% attack speed.
- Pip 7: All earlier +50% buffs, +50% duration. Tap (45s cd, pick a die): copy its type for 20s.
- Trigger/tap: Cd every 10s, Merged, Cd every 8s, Tap pick Cell.
- Co-op/Duel: Co-op: pip 7 Tap can copy the teammate's die type (positive only). Duel: none.
- VFX beats: windup: violet silhouette peels off; hit: shadow wipe along the target; signature: shadow pours across to the picked die.

#### W1-E2 Blood Knight (Epic)
- Reference: the blood-red commander shadow, master swordsman with telekinetic blade control.
- Concept: a duelling knight: kills feed a damage streak, blades fly on their own.
- Palette: `#8A1C2B` `#1B1B2A` `#F2D2D6`
- Model: NEW MODEL (red helm die, sword pips). NEW ICON.
- Base attack: crimson blade slash, front 130%, pierce 2 enemies for 60%.
- Pip 1-2: Slash hits the front for 130% and pierces 2 more for 60%.
- Pip 3-4: Every 4th hit: flying blade chains 3 enemies for 120%. Boss spawn: it takes +25% damage 8s, slowed 20%.
- Pip 5-6: On kill: +20% damage for 4s, up to 3 stacks. Life lost (30s cd): all enemies take 300%.
- Pip 7: All earlier +50% damage. Tap (45s cd, auto): strongest enemy 900%, non-bosses under 10% health die.
- Trigger/tap: Nth hit, Boss spawn, Kill, Leak, Tap.
- Co-op/Duel: Co-op: none. Duel: none.
- VFX beats: windup: sword drawn, crimson trail; hit: cross-slash flash; signature: dozens of floating blades converge.

#### W1-E3 Frost Warlord (Epic)
- Reference: the ice elf commander of the ice red gate, ice arrows and spikes.
- Concept: a frost archer-commander: spikes, freezes and a final frozen realm.
- Palette: `#9FE0FF` `#1F4E7A` `#FFFFFF`
- Model: NEW MODEL (ice crown die, spear pips). NEW ICON.
- Base attack: ice arrow, 100%, slows 20% for 1.5s.
- Pip 1-2: Ice arrow hits for 100%, slows 20% for 1.5s.
- Pip 3-4: Every 4th hit: ice spike zone 8 studs, 4s, 40%/s, slow 30%. On crit: freeze 1.2s, boss slowed 25%.
- Pip 5-6: Hits on slowed enemies: extra 40% damage. Boss spawn: seal its abilities for 5s.
- Pip 7: All earlier +50% damage, +25% duration. Tap (45s cd, auto): freeze all 2.5s, bosses slowed 40%, +25% damage taken 6s.
- Trigger/tap: Nth hit, Crit, Hit vs Slowed, Boss spawn, Tap.
- Co-op/Duel: none.
- VFX beats: windup: frost gathers at the bow; hit: ice shards; signature: a frozen realm washes the whole lane.

### LEGENDARY

#### W1-L1 Ant Sovereign (Legendary, evolves 1 stage)
- Reference: the ant king: flight, fast regeneration, and absorbing powers by devouring.
- Concept: a flying devourer that grows from kills, heals the team and dives on the strongest.
- Palette: `#D6B45A` `#5A1F2A` `#2B2B2B`
- Model: NEW MODEL (carapace die, wing pips). NEW ICON. Evo 1 look: golden carapace, four-armed silhouette, dark halo.
- Base attack: aerial dive on the strongest, 200%.
- Pip 1-2: Hits the strongest for 200%. Every 5th attack: dive, 450%, stun 1s (not bosses).
- Pip 3-4: Kill: +1 devour (max 10). Life lost (30s cd): restore 1 life (max 2 per match).
- Pip 5-6: Wave start: 2 free basic dice appear. Passive: +15% damage, +10% attack speed.
- Pip 7: All earlier +50% damage. Tap (45s cd, auto on a boss): front enemy 500% +80% per devour; devour spent, this die +40% damage 8s.
- Trigger/tap: Atk every 5, Kill, Leak, Wave start, Tap with meter.
- Co-op/Duel: Co-op: teammate dice +15% damage for 8s at every Tap. Duel: none.
- VFX beats: windup: wings flare; hit: impact crater; signature: gold-black burst as devour is spent.
- [NEW ENGINE] optional: a passive that reads the devour meter (+2% damage per charge). The draft uses the Tap `need` spend, which exists.

Evo 1 (full moveset):
- Base: aerial strikes hit the front for 220% and 2 enemies behind for 110%.
- Pip 3-4: Kill: +1 devour (max 15), Brute kills +2. Life lost (30s cd): restore 1 life (max 3 per match).
- Pip 5-6: Wave start: 3 free basic dice. Wave start: teammate dice +20% speed 10s. Passive: +20% damage, +10% speed.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto): front 700% +100% per devour, devour spent, all dice +25% speed 6s.
- New look: golden carapace, dark halo, four-armed silhouette, red eyes.

#### W1-L2 Orc Shaman (Legendary, evolves 1 stage)
- Reference: the high orc shaman general: gravity, giant-growth song, fire blasts, buffs for the army.
- Concept: a shaman who crushes with gravity, sings to the team, and calls hellfire pillars.
- Palette: `#8A3B1C` `#2B3F2B` `#FFB347`
- Model: NEW MODEL (tusked mask die, staff pips). NEW ICON. Evo 1 look: horned crown, green-gold war paint, floating fire sigils.
- Base attack: fire blast at the target, 8-stud splash, 120%.
- Pip 1-2: Fire blast, 8 studs, 120%.
- Pip 3-4: Every 5th hit: gravity crush, pull enemies 40% together, then 150%. Wave start: song, all dice +15% damage 10s.
- Pip 5-6: Every 12s: hellfire pillar, 9 studs, 5s, 90%/s, burn 40%/s. Passive: +15% damage.
- Pip 7: All earlier +50% damage. Tap (50s cd, auto at 8 enemies or a boss): pull lane 60%, all enemies 250%, bosses slowed 40%.
- Trigger/tap: Nth hit, Wave start, Cd, Tap.
- Co-op/Duel: Co-op: teammate dice +10% damage 10s at wave start. Duel: pip 7 Tap: opponent lane enemies +10% speed 1.5s (budgeted).
- VFX beats: windup: staff fire gathers; hit: red-orange burst; signature: a gravity well collapses the lane inward.

Evo 1 (full moveset):
- Base: hellfire bolt hits for 150%, splash 9 studs, burn 40%/s for 3s.
- Pip 3-4: Every 4th hit: gravity crush pulls 50%, roots the front 2s, then 180%. Wave start: song, all dice +20% damage 12s, teammate too.
- Pip 5-6: Every 10s: two hellfire pillars, 9 studs, 5s, 90%/s. Passive: +20% damage, +10% speed.
- Pip 7: All earlier +50% damage. Tap (45s cd, auto): double slam, pull 60% then 250%, 2s later 250% again.
- New look: horned crown, green-gold war paint, floating fire sigils.

### MYTHIC

#### W1-M1 Shadow Sovereign (Mythic, evolves 2 stages)
- Reference: the hero's shadow army, domain, telekinetic grip and the fear aura of the final dragon king.
- Concept: a ruler whose fallen foes rise as a shadow army, with a domain that buffs every die.
- Palette: `#1B1030` `#7A3FE4` `#D8C3FF`
- Model: reuse `S02_Doomsday` (Doom Crown), moved from Secret to Mythic (rating decision below). Icon: keep. Evo 1 look: crown grows a violet halo, shadow soldiers kneel around the die. Evo 2 look: crown splits into dragon horns, black-gold flames.
- Base attack: shadow bolt 300% on the front, every 15th hit 10% current hp to every enemy (boss 2.5%).
- Pip 1-2: Shadow bolt 300%. Every 15th hit: 10% current health to all, boss 2.5%.
- Pip 3-4: Every 5th kill: raise a shadow (cap 3, 25% damage, till wave end). Life lost (30s cd): every enemy loses 4% current hp.
- Pip 5-6: Domain passive: all dice +10% damage, +10% speed. Boss spawn: it takes +20% damage 8s, sealed 4s.
- Pip 7: All earlier +50% damage. Tap (45s cd, auto): 9s window, each kill sends a shadow for 7.5% of the fallen's max hp.
- Trigger/tap: Nth kill, Leak, Passive (Row/All), Boss spawn, Tap.
- Co-op/Duel: Co-op: pip 5 domain also gives the teammate +5% damage. Duel ignores evolutions (level 1, no traits).
- VFX beats: windup: crown glows violet; hit: shadow soldier slashes; signature: the whole lane fills with shadows rising from the floor.

Evo 1 (full moveset):
- Base: shadow bolt chains 3 enemies for 200% each.
- Pip 3-4: Every 4th kill: raise a shadow (cap 6, 30% damage, lasts 3 waves). Wave start: raise 1 shadow.
- Pip 5-6: Domain passive: +15% damage, +12% speed. Every 10s: grab the strongest, pull 40% (boss none), slam 400%.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto): 12s window, each kill sends a shadow for 10% max hp.
- New look: violet halo, shadow soldiers kneel around the die.

Evo 2 (full moveset):
- Base: shadow bolt chains 4 enemies for 250% each, 10% pierce.
- Pip 3-4: Every 3rd kill: raise a shadow (cap 8, 35% damage, lasts 4 waves). Life lost (30s cd): all enemies lose 6% current hp.
- Pip 5-6: Domain passive: +20% damage, +15% speed, teammate +10% damage. Every 8s: grab, pull 50%, slam 500%.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto): terror, freeze all 3s (bosses slowed 50%), 15s window, each kill 12.5% max hp.
- New look: dragon horns on the crown, black-gold flames.

---

## 3. Summary table

| ID (placeholder) | Name | Rarity | Reference | Trigger types | Model |
|---|---|---|---|---|---|
| W1-C1 | Rush Blade | Common | dagger flurry, sprint | Atk, Crit, Kill, Tap | reuse C02_Needle |
| W1-C2 | Far Shot | Common | long-range hunter | lane pos, Nth, Wave, Tap | reuse C05_Longshot |
| W1-C3 | Bear Maul | Common | ice bear shadow | Nth, Hit vs Brute, Tap | reuse C03_Hammer |
| W1-C4 | Toxic Fang | Common | poison fang dagger | Hit, Kill, Cd | reuse C04_Twinshot |
| W1-C5 | Rift Crystal | Common | mana stones | Kill, meter, Tap | reuse C01_Pebble |
| W1-R1 | Rank Seal | Rare | rank grading | streak, Kill, Boss, Tap | reuse R06_Hex |
| W1-R2 | Quest Chest | Rare | system quests | KillA, Wave, Tap | reuse R07_Tithe |
| W1-R3 | Hive Soldier | Rare | ant soldiers | Kill, Nth, Summon, Cd | NEW MODEL |
| W1-R4 | Gate Hound | Rare | three-headed hound | Atk, Crit, Boss, Tap | NEW MODEL |
| W1-E1 | Shade Soldier | Epic | shadow exchange, mimic | Cd, Merged, Tap | reuse E02_Mirror |
| W1-E2 | Blood Knight | Epic | blood-red swordsman | Nth, Kill, Leak, Boss, Tap | NEW MODEL |
| W1-E3 | Frost Warlord | Epic | ice elf commander | Nth, Crit, Hit vs Slowed, Boss, Tap | NEW MODEL |
| W1-L1 | Ant Sovereign | Legendary | ant king | Atk, Kill, Leak, Wave, Tap | NEW MODEL |
| W1-L2 | Orc Shaman | Legendary | high orc shaman | Nth, Wave, Cd, Tap | NEW MODEL |
| W1-M1 | Shadow Sovereign | Mythic | shadow army, domain | Nth kill, Leak, Passive, Boss, Cd, Tap | reuse S02_Doomsday |

Total 15 dice (5 C, 4 R, 3 E, 2 L, 1 M). 6 NEW MODEL, 9 reuse.

---

## 4. Existing dice: reused, retired, moved

- Reused with a new name and anime-based ability: C01 Mana Shard to Rift Crystal, C02 Rift Dagger to Rush Blade, C03 Gate Maul to Bear Maul, C04 Twin Fang to Toxic Fang, C05 Hunter Bow to Far Shot, R06 Rank Mark to Rank Seal, R07 Loot Pouch to Quest Chest, E02 Shade Twin to Shade Soldier.
- Moved rarity: S02 Doom Crown moves from Secret to Mythic as Shadow Sovereign (Secrets in this plan are only JJK and Dandadan).
- Retired from World 1 (suggest moving to another world's pool if a concept fits): E11 Soul Scythe (only Epic slot filled by other concepts), L05 Rune Grid (board-wide buff, may fit W3 or W4), L07 Rank Break (armour breaker, may fit W2 or W4), L11 Gate Vault (economy, may fit W3).
- Count change: 13 existing World 1 dice become 9 reused, 4 retired, 6 new.

---

## 5. Research notes

Sources used for the anime ideas (summarised in my own words only):
- Shadow army and elite shadows: [Fandomwire shadow army](https://fandomwire.com/solo-leveling-shadow-army-every-named-shadow-powers-explained/), [Fandomwire elite shadows](https://fandomwire.com/solo-leveling-every-elite-shadow-soldier-of-jinwoo-ranked-by-intelligence/), [Igris wiki](https://solo-leveling.fandom.com/wiki/Igris), [TV Tropes shadow legion](https://tvtropes.org/pmwiki/pmwiki.php/Characters/SoloLevelingShadowLegion). Ideas used: swordsman commander with telekinetic blades, ice bear heavy, shadow swapping.
- Hero skills: [CBR major abilities](https://www.cbr.com/solo-leveling-anime-manhwa-sung-jinwoo-major-abilities-skills-explained/), [Gamerant ability guide](https://gamerant.com/solo-leveling-a-complete-guide-to-all-the-abilities-of-jinwoos-system/), [Screenrant abilities](https://screenrant.com/solo-leveling-jinwoo-all-abilities-shadow-monarch-powers-explained/). Ideas used: dash and sprint, fear aura, shadow exchange, monarch domain, telekinetic grip.
- Monsters, gates, villains: [TV Tropes invaders](https://tvtropes.org/pmwiki/pmwiki.php/Characters/SoloLevelingInvaders), [Crunchyroll monster guide](https://www.crunchyroll.com/news/guides/2024/3/30/solo-leveling-monsters-magic-beasts), [CBR dungeons](https://www.cbr.com/solo-leveling-every-dungeon-jinwoo-enters/). Ideas used: ice elf commander, three-headed gate hound, ant swarm king with regeneration and absorption, orc shaman with gravity.
- Source caveat: wiki sites partly disagree on names and roles; this doc only uses the broad ideas.

Not used (flavour only): double dungeon statues and the architect, dragon king (folded into Shadow Sovereign Evo 2).

---

## 6. Owner decisions (ruled by me, change if you disagree)

1. Mythic rating: Shadow Sovereign is rated ~20000 (above Legendary 16000); old S02 rating 19000 as Secret. Rule: treat as Mythic.
2. Evolutions: Legendary 1 stage (Ant Sovereign, Orc Shaman), Mythic 2 stages. Common, Rare and Epic do not evolve, pip 7 is their finish.
3. Duel ignores evolutions (current engine rule), so Shadow Sovereign Evo 2's Duel lines are Solo/Co-op only.
4. Quest Chest ships the simple economy version; a timed quest with pass/fail needs [NEW ENGINE].
5. Ant Sovereign uses Tap `need` for devour; a passive that reads a meter is a gap listed in MOVESET_AUTHORING.md.
6. Retired dice E11, L05, L07, L11 are offered to other worlds, owner decides.
7. Reference naming: the internal Reference lines paraphrase ideas from the anime; player-facing names and text are original.
8. NEW MODEL count: 6 (Hive Soldier, Gate Hound, Blood Knight, Frost Warlord, Ant Sovereign, Orc Shaman).
9. Models shared across worlds: check C02/C04/R06/R07 are not also claimed by another world's doc.
