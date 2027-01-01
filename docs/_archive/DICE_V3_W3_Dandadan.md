# Dice V3, World 3 Spiral Town (Dandadan homage): 16 dice

Status: DESIGN ONLY, 2026-12-15. No code, no src edits. Names and player text are original homages (no licensed names). The "Reference" lines are internal only. Numbers are first guesses for the simulator. Effect vocabulary and triggers follow `docs/MOVESET_AUTHORING.md`; anything not in it is marked **[NEW ENGINE]**. Row lines are at most 14 words. Placeholder ids `W3-C1..W3-S1` are replaced when ids are assigned. "Base" = pip 1-2 (numbers are % of the die's reference hit).

Roster: 5 Common, 4 Rare, 3 Epic, 2 Legendary, 1 Mythic, 1 Secret = 16.
Evolutions (owner rule: the whole moveset changes at each stage): Legendary 1 stage (2 dice), Mythic 2 stages, Secret 2 stages. Common, Rare and Epic do not evolve, so their pip 7 is a strong finish.
Boss rule everywhere: no freeze, root, stun, link or rewind on Bosses (they take the stated slow, seal or damage alternative). Duel runs at level 1 with no evolutions, so Duel lines are the base-stage budgeted pressure only, never life damage. Co-op lines are positive only.

## 1. Variety table (this world)

| Die | Rarity | Main trigger | Damage shape | Status / signature mechanic |
|---|---|---|---|---|
| Sprint Charm | C | Hit (stacks), Nth, Kill | single bolt, Pierce | attack-speed stacks (Haste) |
| Psi Palm | C | Nth, Cd, Tap | single, Zone-less slam | Pull-back + Weak mark |
| Paper Tag | C | Hit, Kill, Spawn(Boss), Tap | single, Chain | "tag" = damage-taken mark, jumps on kill |
| Lucky Cat | C | Kill (chance), Clear, Nth | slow single | economy (MP refund, free summon) |
| Wish Skin | C | Hit (random pick), Nth, Merge(Ally) | random shape: bolt / pierce / net | random wish table |
| Silk Flip | R | Nth, Crit, Kill | Chain, Behind | Root + Link |
| Ill Gaze | R | Hit, Cd, Tap | single, Zone-free steam blast | Curse stacks, bonus vs Burning |
| Heavy Note | R | Nth, Cd, Wave, Tap | blast, Zone | gravity slow, Weak, Freeze finisher |
| Bone Brolly | R | Nth, Kill, Wave, Tap | Pierce, Zone | rain zone, shelter buff to neighbours |
| Ghost Hand | E | Nth, Cd, Ally(MergeA), Tap | single, blast | Pull, Weak, throw |
| Piano Ghosts | E | Charge meter, Crit, Spawn(Boss), Tap | 6 spirit strikes (Rand) | note meter, slow |
| Shrimp Punch | E | Nth, Kill, Tap | heavy single + shock blast | armour break, stun |
| Kaiju Mech | L | Nth, Wave, Spawn(Boss), Tap | Zone strip, lane shock | stomp, slow, quake |
| Soul Slip | L | Hit (Repeat), Cd, Crit, Tap | Repeat echo, Pierce | astral double, self Haste |
| Dash Demon | M | Hit (Haste stacks), Kill, Cd, Tap | Pierce lane dash | speed stacks to crit, Boon to mate |
| Mothership | S | Nth, Cd, Spawn(Boss), Tap | beam Zone, PctMax | abduction (Pull + Freeze), seal |

No two dice share a signature mechanic: speed stacks (Sprint, Dash), tag mark (Paper), meter of notes (Piano), random table (Wish), Curse+Burn (Gaze), gravity (Note), echo double (Soul), abduction (Mothership).

## 2. Dice

### COMMON

#### W3-C1 Sprint Charm
- Reference (internal): Turbo Granny's cursed speed, the yokai that grants running at high speed.
- Concept: a lucky charm that gets faster and faster the longer it keeps hitting.
- Palette: #FFD23F, #FF4FA3, #1B1F3B. Model: reuse `E14_Surge` bolt motif on the Common base model (NEW ICON).
- Base attack: fast yellow bolt, light zig-zag streak trail.
- Pip 1-2: Bolt 100%. Each hit +4% attack speed, max 5 stacks, 2s.
- Pip 3-4: Every 6th hit: dash through 3 enemies, 80% each. Kill: +2 speed stacks.
- Pip 5-6: Passive: +10% attack speed. Life lost: +50% attack speed for 4s.
- Pip 7: All earlier +50% buffs. Every 10s: sprint hits every enemy 90%, +20% speed 3s.
- Triggers: stacking Hit, Nth, Kill, Leak, Cd. Co-op: none. Duel: none.
- VFX: windup pink speed lines on the die; hit yellow spark streak; signature full-lane dash flash.

#### W3-C2 Psi Palm
- Reference: Momo's psychokinetic "hands" that grab and throw (aura control).
- Concept: a floating pink palm that slaps the front enemy and drags the lane back.
- Palette: #FF7AC8, #7DF3FF, #2A1F4D. Model: NEW MODEL (open palm orb) + NEW ICON.
- Base attack: pink psychic palm slap, ring on impact.
- Pip 1-2: Slap 100% on the front enemy. Every 5th hit: pull it back 4% (Boss 1%).
- Pip 3-4: First hit on each enemy: it takes +10% damage 4s. On crit: slam pair, 70% to enemy within 6 studs.
- Pip 5-6: Every 8s: grab the strongest, pull back 12% (never Bosses), hit 150%. Passive +10% damage.
- Pip 7: All earlier +50% damage. Tap (35s cd, pick enemy): throw 500%, 8 studs 150%, stun 1.5s.
- Triggers: Nth, Hit-once, Crit, Cd, Tap. Co-op: none. Duel: none.
- VFX: windup glowing palm opens; hit shockwave ring; signature huge hand closes and hurls the target.

#### W3-C3 Paper Tag
- Reference: Seiko Ayase's enchanted exorcism tools (paper talismans, spirit-medium arts).
- Concept: throws a paper talisman; tagged enemies take more from every die.
- Palette: #E8E0C8, #C0392B, #2F3E46. Model: reuse `C10_Shackle` (rope-and-seal tag), ability changes from root to tag; keep icon or NEW ICON (paper strip).
- Base attack: flung paper tag that sticks and glows red.
- Pip 1-2: Tag 80%. Tagged enemy takes +8% damage from all dice for 3s.
- Pip 3-4: Every 4th hit: tag the 2 nearest enemies too. Tagged kill: tag jumps to the nearest enemy.
- Pip 5-6: Boss spawn: seal its abilities 4s. Passive: +10% damage.
- Pip 7: All earlier +50% buffs. Tap (40s cd, auto): all enemies +30% damage taken 6s, Bosses sealed 4s.
- Triggers: Hit, Nth, Kill, Spawn(Boss), Tap. Co-op: tag bonus applies to teammate shots only if on shared lane (already true). Duel: none.
- VFX: windup tag spins; hit red seal stamp; signature rain of talismans over the lane.

#### W3-C4 Lucky Cat
- Reference: the maneki-neko doll that now holds a yokai's spirit; Dandadan's lucky and curse charms.
- Concept: a waving cat that pays out coins and calls in free summons.
- Palette: #F5C542, #FFFFFF, #D64545. Model: reuse `C08_Anvil` (lucky shoe) body, ability changed; NEW ICON (cat).
- Base attack: slow paw swipe, gold coin burst.
- Pip 1-2: Swipe 120%. Each kill: 25% chance of +0.25 summon of MP.
- Pip 3-4: Wave clear: +0.5 summon of MP. Every 5th hit: pull target back 3%.
- Pip 5-6: Passive: Power Ups 12% cheaper. Boss kill: +2 summons of MP, teammate +1.
- Pip 7: All earlier +50% buffs. Wave start: next summon free. Tap (50s cd): next 2 summons free, all dice +25% 6s.
- Triggers: Kill(chance), Clear, Nth, Wave, Tap. Co-op: Boss kill pays teammate (MP mate). Duel: none.
- VFX: windup paw lifts; hit coin ping; signature gold shower over the board.

#### W3-C5 Wish Skin
- Reference: Kinta's nanoskin (a suit that turns thoughts into reality).
- Concept: each shot takes a random wished shape.
- Palette: #39D6A5, #8A5CF6, #ECECEC. Model: reuse `C09_Wager` (charm dice), ability changed; keep icon recoloured.
- Base attack: shape-shifting green skin blob.
- Pip 1-2: Each hit random: bolt 110%, spike pierce 2 at 70%, or net slow 20% 2s.
- Pip 3-4: Every 5th hit: giant fist 300% on the strongest. Kill (20%): this die +30% damage 5s.
- Pip 5-6: Passive: +12% damage with 3 or more dice types. Teammate merges (50%): teammate +20% speed 4s.
- Pip 7: All earlier +50% damage. Every 8th hit: three wishes, 3 random shapes at 150% each.
- Triggers: Hit (random pick), Nth, Kill(chance), Ally(MergeA), Passive(when Types). Co-op: gift boost. Duel: none.
- VFX: windup skin ripples; hit varies by shape; signature three shapes at once.

### RARE

#### W3-R1 Silk Flip
- Reference: Aira Shiratori with the dancer yokai's agility and prehensile hair (Acrobatic Silky).
- Concept: hair-whip acrobat that flips over enemies and ties them up.
- Palette: #FF8FD0, #7B3FA0, #F3E9FF. Model: reuse `E12_Tether` (knot) re-skinned as a hair bow; moves Epic to Rare. Keep icon or NEW ICON.
- Base attack: hair whip that chains.
- Pip 1-2: Whip 100%, chains to 1 more enemy for 60%.
- Pip 3-4: Every 4th attack: flip kick, 3 enemies behind take 80%. Crit: root 1.2s (Boss slowed 20%).
- Pip 5-6: Kill: link next 2 enemies, share 30% for 4s. Passive: +12% attack speed.
- Pip 7: All earlier +50% damage, +1 chain. Tap (30s cd, auto): 7 strikes at random enemies, 130% each.
- Triggers: Hit chain, Nth, Crit, Kill, Tap. Co-op: none. Duel: none.
- VFX: windup hair coils; hit pink ribbon snaps; signature aerial ballet of hair strikes.

#### W3-R2 Ill Gaze
- Reference: the Evil Eye yokai that possessed Jiji (weak to hot water, revived by cold).
- Concept: a hateful eye that stacks curses and loves burning targets.
- Palette: #7A1FA2, #FFE066, #101820. Model: NEW MODEL (floating eye) + NEW ICON.
- Base attack: slow purple gaze beam.
- Pip 1-2: Gaze 130%. Curse: +8% damage taken 4s, 3 stacks.
- Pip 3-4: Burning enemies take +40% from this die. Every 6s: steam blast 8 studs 80%, burn 30%/s 3s.
- Pip 5-6: Kill: stored curse damage 30% echoes later. Passive: +12% damage.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto): strongest takes +50% damage 6s, 40% stored returns.
- Triggers: Hit, Cd, Kill, Tap, when Burning. Co-op: none. Duel: none.
- VFX: windup eyelid opens; hit purple gaze; signature giant eye opens over the target.

#### W3-R3 Heavy Note
- Reference: Rin Sawaki, whose singing controls gravity.
- Concept: a singing note that makes the lane heavy and slow.
- Palette: #9AA5FF, #FFFFFF, #3B2A6E. Model: NEW MODEL (floating note) + NEW ICON.
- Base attack: musical note shot.
- Pip 1-2: Note 90%. Every 4th shot: heavy note, 8 studs 70%, slow 25%.
- Pip 3-4: Every 8s: gravity zone 9 studs 4s, 40%/s, slow 35%. Crit: target takes +15% damage 3s.
- Pip 5-6: Wave start: all enemies slowed 15% for 4s. Passive: row +10% attack speed.
- Pip 7: All earlier +50% duration. Tap (45s cd, auto): freeze all 2s (Boss slowed 40%), then hit all 200%.
- Triggers: Nth, Cd, Crit, Wave, Tap. Co-op: row passive. Duel: none.
- VFX: windup staff lines; hit pulse rings; signature crescendo wave across the lane.

#### W3-R4 Bone Brolly
- Reference: Unji Zuma's umbrella powers from his dead brother's spirit.
- Concept: a spinning spirit umbrella that pierces, rains and shelters.
- Palette: #2D6A4F, #FFDD57, #1B263B. Model: NEW MODEL (umbrella) + NEW ICON.
- Base attack: thrown umbrella piercing 2 enemies.
- Pip 1-2: Throw 100% to the front enemy and 100% to the next.
- Pip 3-4: Every 5th hit: rain zone 10 studs 4s, 40%/s, slow 20%. Kill: umbrella returns, random enemy 70%.
- Pip 5-6: Wave start: adjacent dice +20% attack speed 6s. Passive: +15% vs Brutes.
- Pip 7: All earlier +50% damage. Tap (40s cd, auto): 4 phantom umbrellas pierce 5 enemies, 120% each.
- Triggers: Hit pierce, Nth, Kill, Wave, Tap. Co-op: none. Duel: none.
- VFX: windup umbrella spins open; hit droplets; signature ghost umbrellas sweep.

### EPIC

#### W3-E1 Ghost Hand
- Reference: Momo's psychokinesis at full strength (aura grab and throw), awakened by the abduction.
- Concept: a giant psychic hand that grabs, pulls and throws.
- Palette: #FF5FB8, #5DF2FF, #231942. Model: reuse `E03_Gravity` (ringed orb), moveset changes; NEW ICON optional.
- Base attack: psychic hand strike.
- Pip 1-2: Strike 110%. Every 4th hit: grab target, pull back 10% (Boss 2%).
- Pip 3-4: First hit on a Brute or Boss: +20% damage taken 5s. Lead enemy at 85% of lane: pull 20% (6s cd).
- Pip 5-6: Every 10s: gravity well 7 studs 3s, 30%/s, slow 40%. Teammate merges: your row +20% damage 5s.
- Pip 7: All earlier +50% damage. Tap (45s cd, pick enemy): throw to start (Boss 20%), 300%, blast 150%.
- Triggers: Nth, Cd, Lane, Spawn, Ally(MergeA), Tap. Co-op: row buff. Duel: pull only on own lane.
- VFX: windup glow hands; hit palm crush; signature hand hurls the enemy.

#### W3-E2 Piano Ghosts
- Reference: the Music Room portraits, six tulpas that attack bad piano playing at 2 a.m.
- Concept: each hit plays a note; six notes summon six portraits to strike.
- Palette: #D9C7A0, #5B3A29, #8E8E9A. Model: NEW MODEL (piano key and frame) + NEW ICON.
- Base attack: wrong-note blast.
- Pip 1-2: Hit 100%, +1 note (max 6). At 6 notes: six portraits strike random enemies 90%, notes reset.
- Pip 3-4: Crit: +2 notes. Portrait strikes slow 25% for 2s.
- Pip 5-6: Portrait kill: +1 note. Boss spawn: instantly 6 notes. Passive: +10% damage.
- Pip 7: All earlier +50% damage. Tap (40s cd): release all notes, 150% each to every enemy.
- Triggers: Charge meter, Crit, Kill, Spawn(Boss), Tap. Co-op: none. Duel: none.
- VFX: windup piano keys glow; hit portraits fly out; signature huge chord shockwave.

#### W3-E3 Shrimp Punch
- Reference: Peeny-Weeny, the tiny Serpoian mercenary with a mantis-shrimp punch.
- Concept: a slow, tiny, enormous punch with a bubble shockwave.
- Palette: #FF6B35, #2EC4B6, #FDFCDC. Model: NEW MODEL (tiny boxing glove) + NEW ICON.
- Base attack: slow punch with a bubble burst.
- Pip 1-2: Punch 260% single target, then bubble 5 studs 40%.
- Pip 3-4: Every 3rd punch: bubble 8 studs 120%, stun 0.8s. Brute kill: next punch crits.
- Pip 5-6: Passive: +20% vs Brutes and Bosses. Punched enemy takes +15% damage 4s.
- Pip 7: All earlier +50% damage. Tap (35s cd, auto): front enemy 1000%, zone 10 studs 4s 80%/s.
- Triggers: Nth, Kill, Hit, Tap. Co-op: none. Duel: none.
- VFX: windup glove cocks back; hit white flash and bubble ring; signature quake and crater zone.

### LEGENDARY

#### W3-L1 Kaiju Mech
- Reference: Vamola's kaiju-like mech (alien pilot), stomping around town.
- Concept: a stomping giant machine that shakes the lane.
- Palette: #3E8E7E, #C8B560, #1D2B3A. Model: NEW MODEL (retires `L04_Pillar` slot) + NEW ICON.
- Base attack: stomp shockwave around the front enemy.
- Pip 1-2: Stomp 130% to everything within 10 studs of the front enemy.
- Pip 3-4: Every 5th hit: shockwave runs the lane, 100% to all, knock back 4%. Boss spawn: slowed 30% for 6s.
- Pip 5-6: Kill: quake 8 studs 150%. Wave start: all enemies take 60%. Passive: +25% vs Bosses.
- Pip 7: All earlier +50% damage. Tap (45s cd, auto): all enemies 400%, stun 2s, Bosses +25% damage 6s.
- Triggers: Nth, Spawn, Kill, Wave, Tap. Co-op: none. Duel: none (L: no Duel pressure).
- VFX: windup foot rises; hit ground ring and dust; signature roar and screen shake.
- Evo 1 (Armed Mech):
  - Base: three missiles 90% each, 5-stud splash. (Replaces the stomp.)
  - Pip 3-4: Every 5th volley: lane shockwave leaves cracks 4s, 40%/s. Boss spawn: slow 40%, sealed 4s.
  - Pip 5-6: Kill: quake 8 studs 200%. Wave start: stomp 90% and teammate +15% damage 8s.
  - Pip 7: Tap (40s cd, auto): chest laser 600% to all, stun 2s, Bosses +30% damage.
  - Look: gold armour plates, shoulder missile pods, orange glow (#E8A33D).

#### W3-L2 Soul Slip
- Reference: Okarun's astral projection (soul leaves the body).
- Concept: a pale ghost double that echoes every shot and strikes ahead.
- Palette: #BFE9FF, #6C5CE7, #FFFFFF. Model: NEW MODEL (die with ghost twin) + NEW ICON.
- Base attack: shot plus a ghost echo.
- Pip 1-2: Shot 100%. Ghost echo repeats every shot at 40%.
- Pip 3-4: Every 6s: soul leaves, +60% attack speed and pierce 2 for 3s. Crit: spirit strike 200% on a random enemy.
- Pip 5-6: Each wave start: teammate dice +20% attack speed 6s. Passive: +15% damage.
- Pip 7: All earlier +50% buffs. Tap (40s cd, auto): 8s out of body, every hit repeats 100% and chains 3.
- Triggers: Hit (Repeat), Cd, Crit, Wave, Tap. Co-op: teammate buff each wave. Duel: none.
- VFX: windup body goes pale; hit blue echo; signature ghost splits off and rushes the lane.
- Evo 1 (Free Spirit):
  - Base: ghost twin fires its own shot at the strongest, 70%, with the body shot 100%.
  - Pip 3-4: Soul leaves every 5s: +80% speed, pierce 3, 4s. Crit: spirit strike 300%, slows 25% 2s.
  - Pip 5-6: Wave start: teammate +25% speed 8s and you +15% damage 8s. Passive: +20% damage.
  - Pip 7: Tap (35s cd, auto): 9s out of body, every hit repeats 120%, chains 4, ghost shots pierce.
  - Look: second ghost silhouette, violet aura, longer ghost tail (#8A7CFF).

### MYTHIC

#### W3-M1 Dash Demon
- Reference: Okarun's full cursed transformation, with Momo steadying it by psychic control.
- Concept: a demonic sprinter whose speed turns into guaranteed crits.
- Palette: #FF3B30, #FFD23F, #14141F. Model: NEW MODEL (die with claws and flame trail) + NEW ICON.
- Base attack: claw slash, afterimage streak.
- Pip 1-2: Slash 100%. Each hit +5% attack speed, max 12 stacks. At max: next shot crits.
- Pip 3-4: At 10 stacks: dash through lane, 100% to all, stacks drop to 5. Kill: +2 stacks.
- Pip 5-6: Every 12s: leash, teammate +20% speed 8s and you +30% damage 5s. Passive: +20% damage, +10% speed.
- Pip 7: All earlier +50% buffs. Tap (45s cd, auto): 8s transform, attacks 3x faster, every 5th hit 7-hit barrage 120%.
- Triggers: Hit (Haste stacks), Kill, Cd, Tap. Co-op: leash buff. Duel: none.
- VFX: windup red aura flares; hit claw arcs; signature flame-trailed lane dash.
- Evo 1 (Cursed Full Form):
  - Base: claw rake pierces 3 enemies at 110%; each hit +6% speed, max 12 stacks.
  - Pip 3-4: At 8 stacks: dash 150% to all, stacks drop to 4. Kill: +3 stacks and 0.5s of free crit.
  - Pip 5-6: Every 10s: leash, teammate +25% speed 8s and you +40% damage 5s. Passive: +25% damage.
  - Pip 7: Tap (40s cd, auto): 9s transform, 3x speed, every 4th hit 9-hit barrage 130%.
  - Look: horned mask, longer flame tail, white-hot eyes (#FF7043).
- Evo 2 (Spirit Overdrive):
  - Base: twin-claw cross slash, 2 hits at 100% each, pierce 4. Each hit +7% speed, max 15 stacks.
  - Pip 3-4: At 10 stacks: lane dash 200% to all, slow 30% 3s, stacks drop to 5. Kill: +3 stacks.
  - Pip 5-6: Wave start: teammate +30% speed 10s, you +50% damage 6s. Passive: +30% damage, +15% speed.
  - Pip 7: Tap (35s cd, auto): 10s overdrive, 4x speed, every 4th hit 12-hit barrage 140%, bosses lose 1% max hp per barrage.
  - Look: flame turns violet-white, psychic pink ribbons trailing, cracked mask (#C04BFF).

### SECRET

#### W3-S1 Mothership
- Reference: the Serpoian abduction fleet (UFO tractor beams, the abductions that start the story).
- Concept: a saucer fleet hangs above the lane, beaming enemies up.
- Palette: #7CFFB2, #B14DFF, #0B1026. Model: NEW MODEL (saucer die) + NEW ICON; reuse the `L03_Meridian` beam VFX style.
- Base attack: green tractor beam.
- Pip 1-2: Beam 120%, pulls target back 5% (Boss 1%). Every 12th hit: lift, pull 30% (never Boss), 300%.
- Pip 3-4: Every 6s: saucer beam zone 10 studs 4s, 60%/s, slow 30%, pulls in 15%. Boss spawn: sealed 5s, +25% damage taken.
- Pip 5-6: Kill: +1 summon of MP. Passive: +20% damage, +10% speed. While beam is active, teammate +15% damage.
- Pip 7: All earlier +50% damage. Tap (50s cd, auto): all non-Bosses lifted 3s, take 4% max hp +200%, Bosses 2%, slowed 50%.
- True abduction (remove enemies from the lane for 3s) would be **[NEW ENGINE]**; fallback is Pull + Freeze as written.
- Triggers: Nth, Cd, Spawn(Boss), Kill, Tap, Passive. Co-op: beam buff to teammate. Duel: Tap lowers opponent lane speed (DHaste inverse not allowed): none, Duel is clean.
- VFX: windup saucer lights spin; hit green beam; signature fleet descends, all enemies rise.
- Evo 1 (Armada):
  - Base: three saucers fire beams, 3 x 80%, each pulls its target back 4%.
  - Pip 3-4: Every 5s: beam zone 12 studs 5s, 70%/s, slow 35%. Boss spawn: sealed 6s, +30% damage taken.
  - Pip 5-6: Kill: +1 summon of MP and 25% chance +1. Passive: +30% damage, +15% speed. Teammate +20% damage while beam is active.
  - Pip 7: Tap (45s cd, auto): lift all 4s, 5% max hp +300%, Bosses 2.5% and slowed 50%.
  - Look: three smaller saucers orbiting, purple underlight (#9F6BFF).
- Evo 2 (Descent):
  - Base: a hull overhead beams the whole lane: all enemies 60% per shot, pull 3%.
  - Pip 3-4: Every 4s: tractor wave pulls lane in 20% and slows 40% for 3s. Boss spawn: sealed 8s, +40% damage taken.
  - Pip 5-6: Kill: +1.5 summons of MP. Passive: +40% damage, +20% speed. Teammate +25% damage and speed while active.
  - Pip 7: Tap (40s cd, auto): lift all 5s, 8% max hp +400%, Bosses 4%, slowed 60%; then the hull fires a 800% lane laser.
  - Look: giant hull covers the lane, fog and green searchlights, glowing core (#C3FFE0).

## 3. Summary

| Id | Name | Rarity | Reference | Trigger types | Model |
|---|---|---|---|---|---|
| W3-C1 | Sprint Charm | C | Turbo Granny speed | Hit stacks, Nth, Kill, Leak, Cd | reuse E14 motif |
| W3-C2 | Psi Palm | C | Momo psychokinesis | Nth, Crit, Cd, Tap | NEW MODEL |
| W3-C3 | Paper Tag | C | Seiko exorcism tools | Hit, Nth, Kill, Spawn, Tap | reuse C10 |
| W3-C4 | Lucky Cat | C | maneki-neko doll | Kill chance, Clear, Wave, Tap | reuse C08 |
| W3-C5 | Wish Skin | C | Kinta nanoskin | random Hit, Nth, Ally | reuse C09 |
| W3-R1 | Silk Flip | R | Aira / Acrobatic Silky | Nth, Crit, Kill, Tap | reuse E12 |
| W3-R2 | Ill Gaze | R | Evil Eye / Jiji | Hit, Cd, Kill, Tap | NEW MODEL |
| W3-R3 | Heavy Note | R | Rin's gravity song | Nth, Cd, Wave, Tap | NEW MODEL |
| W3-R4 | Bone Brolly | R | Unji's umbrella spirit | Nth, Kill, Wave, Tap | NEW MODEL |
| W3-E1 | Ghost Hand | E | Momo awakened | Nth, Cd, Lane, Ally, Tap | reuse E03 |
| W3-E2 | Piano Ghosts | E | Music Room portraits | meter, Crit, Spawn, Tap | NEW MODEL |
| W3-E3 | Shrimp Punch | E | Peeny-Weeny | Nth, Kill, Tap | NEW MODEL |
| W3-L1 | Kaiju Mech | L | Vamola's mech | Nth, Spawn, Kill, Wave, Tap | NEW MODEL (evo 1) |
| W3-L2 | Soul Slip | L | Okarun's astral projection | Hit repeat, Cd, Crit, Wave, Tap | NEW MODEL (evo 1) |
| W3-M1 | Dash Demon | M | Okarun's cursed form | Hit stacks, Kill, Cd, Tap | NEW MODEL (evo 2) |
| W3-S1 | Mothership | S | Serpoian abductions | Nth, Cd, Spawn, Kill, Tap | NEW MODEL (evo 2) |

## 4. Existing dice reused, retired or moved

- Reused with new ability: C08 Lucky Shoe to Lucky Cat, C09 Fate Charm to Wish Skin, C10 Spirit Rope to Paper Tag, E03 Psi Orbit to Ghost Hand.
- Moved rarity: E12 Spirit Knot (Epic) to Silk Flip (Rare); E14 Psi Zap (Epic) to Sprint Charm (Common, model motif only).
- Retired from this world (to the cross-world pool, or deleted): L02 Spiral Gear, L03 Beam Line (its beam style goes to Mothership), L04 Sky Spire, L09 Orb Web. The four Legendaries can fill other worlds' Legendary slots if the concept fits.
- New models needed: 9 (Psi Palm, Ill Gaze, Heavy Note, Bone Brolly, Piano Ghosts, Shrimp Punch, Kaiju Mech, Soul Slip, Dash Demon, Mothership = 10). New icons: all 16.

## 5. Research notes

Wikipedia list of Dandadan characters (powers of Momo, Okarun, Seiko, Kinta, Aira, Jiji, Rin, Unji, Vamola, Peeny-Weeny, Serpo, music-room portraits): https://en.wikipedia.org/wiki/List_of_Dandadan_characters
Okarun and Turbo Granny powers: https://www.sportskeeda.com/anime/what-okarun-s-powers-dandadan-his-abilities-explained
Momo's powers: https://beebom.com/dandadan-momo-ayase-powers-abilities-explained/
Spiritual power overview: https://dandadan.fandom.com/wiki/Spiritual_Power (fandom pages may be blocked; not fetched).
Details were summarised from the above and general knowledge of the series; fine-grained ability numbers are game inventions.

## 6. Owner decisions (ruled by me, change freely)

1. Common/Rare/Epic do not evolve; Legendary 1 stage, Mythic and Secret 2 stages (done as above).
2. Names kept free of licensed words ("Turbo" avoided, Dash Demon instead; Kaiju Mech uses a generic word).
3. Secret = the abduction fleet (most spectacular, matches the series opening). True lane abduction needs [NEW ENGINE]; fallback Pull + Freeze.
4. E12 and E14 were demoted (Epic to Rare / Common); decide whether keep their old rarity and write a new Epic instead.
5. Retired Legendaries L02, L03, L04, L09: pool for other worlds or delete.
6. Duel has no special behaviour for this world's dice (none gives opponent pressure) to stay within the griefing budget; add DHaste or DSilence on Mothership Tap if wanted.
7. Co-op positive buffs are limited to Boon / Emp / MP mate effects already supported.

## Joker (M05) and Growth (M06) visuals, 2026-12-22

- Tops: engraved jester hat and sprout, `src/shared/DiceBodyTextures.luau`.
- Mockups: `Assets/Models/Dice/_overhaul_v3/W3/M05_Joker/vfx_concept*.png`, `M06_Growth/vfx_concept*.png`; in-game captures next to them (`*ingame*.jpg`).
- Props: 20 textured meshes from `tools/gen_joker_growth_props.py` (ids in `FxMeshes.luau`), floor seals and light column from `tools/gen_joker_growth_sprites.py`.
- Motion: `Effects/Dice/ClipData/M05.luau` and `M06.luau`, pose functions baked by `Effects/Dice/PropMotion.luau`. Clip length must equal the beat's `dur_ms` (checked in `dicevfx_lms_mythic.spec.luau`).
- Facing: write a motion with the viewer on -Z; the baker turns it to the match camera (+Z). Beats placed at "lane" pass `"lane"` and stay unturned.
- `FxAnimPlayer.MAX_CLIPS` is 48; basic shots drop their prop when fewer than 6 slots are left, so abilities keep theirs on a full board.
