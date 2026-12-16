# Dice V3, World 2: Moonlit Mountain (Demon Slayer homage)

Status: DESIGN DRAFT, 2026-12-15. Design only: no code, no models, no publishing. 15 dice: 5 Common, 4 Rare, 3 Epic, 2 Legendary, 1 Mythic. No Secret in this world (Secrets are JJK and Dandadan).

Rules followed: names are 1-2 words, original, max 12 characters (the cell limit from DICE_NAMES_V2). The "Reference (internal)" line names the source idea for the owner only and must never reach a player string, asset name or store text. Numbers are first guesses for the simulator. Row lines are at most ~14 words and are written as the player reads them. Effects stay inside the vocabulary of MOVESET_AUTHORING.md; anything needing engine work is marked [NEW ENGINE] (none used in this doc, except where listed in the owner decisions).

Pip tiers: 1-2 base attack, 3-4 two new abilities, 5-6 a new passive plus a second ability, 7 capstone (all earlier numbers x1.5, plus a signature move). Evolution (Legendary 1 stage, Mythic 2 stages): each stage rewrites the whole moveset (Base / Pip 3-4 / Pip 5-6 / Pip 7 as they read AFTER evolving) and the look. Common, Rare and Epic do not evolve (their pip 7 is a strong finish).

## 1. Variety table (this world)

| Die | Rarity | Trigger mix | Damage shape | Status / board effect | Signature mechanic (unique in W2) |
|---|---|---|---|---|---|
| Still Water | C | Hit, Nth, Kill, Cd | Behind, Zone | slow, Pull | flowing wave plus whirlpool pull |
| Drowsy Bolt | C | Wave (once), streak, Kill, Spawn | Pierce dash, Chain | stun | the "sleeping" opener: first hit each wave is a dash |
| Wild Fang | C | Atk, Crit, Lane | Rand (2 blades), Pierce | bleed, knockback | two random blades, ambush at 25% of the lane |
| Crow Scout | C | Cd, Wave, Spawn, Ally | Weak (weakest) | Weak (mark), team buffs | scout marks, buffs on wave start and boss spawn |
| Ribbon Whip | C | Nth, Crit, Kill, Leak | Behind, Chain | Life (once per match) | long whip over many enemies, one-time life save |
| Mist Drift | R | Nth, Crit, Leak, Tap | Zone | Zone slow, Freeze, Curse-like Weak | fog zone; leak triggers a mist slow |
| Wing Sting | R | Nth, Kill, Cd | Rand | Poison stacks, Weak | stacking poison, poisoned take more |
| Gaudy Drum | R | Atk, Kill, Merge (Ally), Tap | Zone blasts | stun, meter | a 4-beat rhythm meter |
| Bamboo Bit | R | Lane, Nth, Clear, Tap | Front, Zone | Root, Burn, Emp | roots once per enemy, wave-clear recovery |
| Blazing Vow | E | Nth, Leak, Cd, Tap | Chain, Zone | Burn, Life | leak guard: a leak lights the lane and restores a life |
| Prayer Flail | E | Nth, Wave, Hit | Pierce (front + behind) | Pull, stun, Weak | heavy chain flail, drags and stuns |
| Scarred Gale | E | Nth, Crit, Tap | Rand (3 blades), Zone | Weak, Pull, Recoil | reckless: a self-cost for the biggest wind finish |
| Pale Crescent | L (evo 1) | Nth, Crit, Cd, Tap | Rand, Pierce, Behind | Weak, Bleed | extending crescent blades, fan of many |
| Dream Rail | L (evo 1) | Cd, Nth, Wave, Tap | All, Zone | Stun (sleep), Pull, Freeze | train that rushes the lane and puts it to sleep |
| Sun Dance | M (evo 2) | Atk (12-cycle), Kill, Wave, Tap | Pierce, All | Burn, Exec, CritNext, Life | a 12-step dance cycle; sun burns everything |

Shared checks across W2: no two dice share a signature; the only repeated effects are Slow and Burn (kept to different shapes). Triggers across the 15: Hit, Nth/Atk, Crit, Kill, Cd, Lane, Wave, Clear, Spawn, Leak, Merge (Ally), Passive, Tap.

## 2. Dice

Palette format: three hex. "Model": reuse id (Assets/Models/Dice folder names) or NEW MODEL. "Icon": reuse (the existing v2 icon fits) or NEW ICON.

---
### COMMON

### 2.1 Still Water (Common)
- Reference (internal): Water Breathing, the calm flowing style (Giyu, Tanjiro).
- Concept: a flowing ripple blade that slows the lane and draws it together.
- Palette: #2E7FD6 #BFE8FF #17325E. Model: reuse C06_Chill (keeps the water ribbons). Icon: reuse (water swirl); ability changes.
- Base attack: ripple slash, a curved blue arc that leaves a short water trail.

| Tier | Row |
|---|---|
| Pip 1-2 | Ripple slash 100% damage, slows 15% for 1.5s |
| Pip 3-4 | Every 4th hit: wave hits 3 enemies behind for 60%, slow 25% 2s. On kill: pull the lane 25% together (10 studs) |
| Pip 5-6 | Passive: row +12% attack speed. Slowed enemies take +15% damage from this die |
| Pip 7 | All earlier: +50% damage, +50% targets. Every 10s: whirlpool 12 studs, 5s, 60% damage/s, slow 45% |

- Trigger summary: Hit, Nth (4), Kill, Passive, Cd (10s).
- Co-op: the row speed passive also covers teammate-linked dice only through the normal board rule (own board). Duel: whirlpool slow stays on your own lane (no opponent effect).
- VFX beats: windup water coils round the blade; hit = crescent water arc and ripple ring; signature = whirlpool disc on the lane that spirals enemies in.

### 2.2 Drowsy Bolt (Common)
- Reference (internal): Thunder Breathing and the sleeping swordsman (Zenitsu): a first strike so fast nobody sees it.
- Concept: a sleepy die whose first shot each wave is a lightning dash.
- Palette: #F2C318 #FFF6C2 #3A2E78. Model: reuse C07_Spark. Icon: reuse (bolt); ability changes.
- Base attack: a jagged yellow bolt, quick and thin.

| Tier | Row |
|---|---|
| Pip 1-2 | Bolt 90% damage; every 4th attack chains 1 enemy for 60% |
| Pip 3-4 | First hit each wave: flash dash pierces 3 enemies for 250%. 3rd hit in a row: stun 0.8s |
| Pip 5-6 | On kill: arc jumps to a random enemy for 80%. Passive +10% attack speed |
| Pip 7 | All earlier: +50% damage. Brute or Boss spawns: strike it 600%, stun 1.5s |

- Trigger summary: Nth, Wave (once), streak, Kill, Passive, Spawn.
- Co-op: none. Duel: Brute spawn strike only on your own lane.
- VFX beats: windup yellow static and a "Zzz" glow; hit = bolt snap; signature = a line of lightning along the lane, die flashes awake.

### 2.3 Wild Fang (Common)
- Reference (internal): Beast Breathing (Inosuke): two jagged blades, ambush instincts, charging.
- Concept: a wild paired-blade die that slashes anything, anywhere, and ambushes at the gate line.
- Palette: #5B7A8C #E6EEF2 #7A2A2A. Model: NEW MODEL (twin jagged-edged blades, boar-hide ring). Icon: NEW ICON.
- Base attack: two quick crossing slashes at two random enemies.

| Tier | Row |
|---|---|
| Pip 1-2 | Two slashes at random enemies, 60% damage each |
| Pip 3-4 | Every 3rd attack: rush the front enemy 250%, knock back 6% of the lane. On crit: bleed 40%/s for 4s |
| Pip 5-6 | At 25% of the lane (4s cooldown): ambush the crossing enemy 300%. Passive +12% damage, +40% vs Runners |
| Pip 7 | All earlier: +50% damage. Every 8th attack: frenzy, 8 slashes on random enemies, 100% each |

- Trigger summary: Atk, Crit, Lane (once per enemy), Passive.
- Co-op: none. Duel: none.
- VFX beats: windup blades crossed and head lowered; hit = twin claw marks; signature = a blurred rush with eight scattered slash marks.

### 2.4 Crow Scout (Common)
- Reference (internal): the messenger crows that scout and carry orders.
- Concept: a support die; a crow marks the toughest enemy and warns the board at wave start and boss arrival.
- Palette: #1E1E2B #8F7FD0 #F0E6D2. Model: NEW MODEL (cube with perched crow). Icon: NEW ICON.
- Base attack: the crow dives at the weakest enemy.

| Tier | Row |
|---|---|
| Pip 1-2 | Crow dives at the weakest enemy for 80% damage |
| Pip 3-4 | Every 6s: crow marks the toughest, +15% damage taken for 5s. Wave start: all dice +10% damage for 8s |
| Pip 5-6 | Boss spawn: all dice +20% attack speed for 6s. Wave start: teammate dice +15% damage 8s (Solo: yours) |
| Pip 7 | All earlier: +50% buffs. Tap (40s cooldown, auto): 8 crows hit 8 enemies for 150%, marked +20% damage taken 6s |

- Trigger summary: Cd (6s), Wave, Spawn (Boss), Tap.
- Co-op: wave-start buff goes to the teammate board (positive only). Duel: none.
- VFX beats: windup crow caws and spreads wings; hit = feathers and a purple mark glyph on the target; signature = flock sweeps the lane.

### 2.5 Ribbon Whip (Common)
- Reference (internal): Love Breathing (Mitsuri): a long flexible whip-blade with big sweeping arcs and a big heart.
- Concept: a pink whip die that reaches many enemies and can save a life once per match.
- Palette: #E8789A #FFD9E6 #6B2748. Model: NEW MODEL (coiled ribbon blade on the die). Icon: NEW ICON.
- Base attack: a whip lash hitting the front enemy and one behind it.

| Tier | Row |
|---|---|
| Pip 1-2 | Lash hits the front enemy 70% and one enemy behind 50% |
| Pip 3-4 | Every 3rd hit: sweeping lash hits 4 enemies for 70%. On crit: bounce chains 3 enemies for 90% |
| Pip 5-6 | On kill: whip carries on, 3 enemies behind take 50% of overkill. Passive: row +10% attack speed |
| Pip 7 | All earlier: +50% damage, +50% targets. First leak each match: restore 1 life, lash all 150% |

- Trigger summary: Hit, Nth, Crit, Kill, Passive, Leak (once per match).
- Co-op: the life restore helps the shared lives. Duel: restores your own life once.
- VFX beats: windup ribbon uncoils with petals; hit = pink ribbon trail across the lane; signature = a heart-shaped spin sweep.

---
### RARE

### 2.6 Mist Drift (Rare)
- Reference (internal): Mist Breathing (Muichiro) and the fog of the Swordsmith Village.
- Concept: a drifting fog that slows, hides and freezes; leaks cause it to roll in.
- Palette: #9FC6D9 #E9F4F8 #3C5A6E. Model: reuse R01_Frost (ice cloud ring). Icon: reuse.
- Base attack: a drifting mist bolt.

| Tier | Row |
|---|---|
| Pip 1-2 | Mist bolt 110% damage, slows 20% for 2s |
| Pip 3-4 | Every 6th hit: fog zone 10 studs, 5s, 40% damage/s, slow 30%. On crit: lone cut 200%, freeze 1s (Bosses slowed 20%) |
| Pip 5-6 | Passive +15% damage, +20% vs Bosses. When an enemy leaks (20s cooldown): slow all 40% for 3s |
| Pip 7 | All earlier: +50% damage, +25% duration. Tap (40s cooldown, auto): freeze all 2s (Bosses slowed 40%), all take +25% damage for 6s |

- Trigger summary: Nth, Crit, Passive, Leak, Tap.
- Co-op: leak slow covers the shared lane. Duel: none.
- VFX beats: windup mist gathers at the blade; hit = pale slash through a cloud; signature = a full-lane white veil, enemies freeze in place.

### 2.7 Wing Sting (Rare)
- Reference (internal): Insect Breathing (Shinobu) and wisteria poison.
- Concept: a butterfly-needle die that stacks poison and makes poisoned enemies weaker.
- Palette: #8E5CC8 #F3E3FF #2D1B4E. Model: reuse R04_Venom (wisteria look). Icon: reuse; ability changes.
- Base attack: a needle jab with a poison dose.

| Tier | Row |
|---|---|
| Pip 1-2 | Needle 100% damage, poison 15% damage/s for 4s |
| Pip 3-4 | Every 3rd hit: 3 stings at random enemies, poison 20%/s 5s. Poisoned enemies take +10% damage from all dice |
| Pip 5-6 | Poisoned kill: petal burst 9 studs 120%. Passive +10% damage, +30% vs Brutes |
| Pip 7 | All earlier: +50% damage, +25% duration. Every 20s: poison all 30%/s for 8s (Bosses 0.5% max health/s) |

- Trigger summary: Nth, Kill, Passive, Cd (20s).
- Co-op: none. Duel: none.
- VFX beats: windup butterfly wings open; hit = violet sting and wisteria petal; signature = petals drift over every enemy.

### 2.8 Gaudy Drum (Rare)
- Reference (internal): Sound Breathing (Tengen): explosions timed like a musical score, flashy.
- Concept: a drum die with a four-beat meter; every fourth beat is a blast.
- Palette: #D8332E #F6C85F #2B1A1A. Model: NEW MODEL (drum with jewelled sticks). Icon: NEW ICON.
- Base attack: a lobbed drum bomb with a small splash.

| Tier | Row |
|---|---|
| Pip 1-2 | Drum bomb 60% splash, 6 studs |
| Pip 3-4 | Every 4th attack: finale blast 12 studs 150%, stun 0.5s. Kill: +1 beat (max 4) |
| Pip 5-6 | At 4 beats: next hit blasts 14 studs for 300%, then resets. When any die merges: row +20% speed 6s |
| Pip 7 | All earlier: +50% damage, +25% radius. Tap (45s, needs 4 beats): 3 chained blasts 400%, stun 1.5s |

- Trigger summary: Atk (4), Kill, meter, Merge (any), Tap.
- Co-op: merge buff applies on your row; teammate merges also trigger it. Duel: none.
- VFX beats: windup drum glows, notes appear; hit = beat ring; signature = three staggered fireworks on the lane.

### 2.9 Bamboo Bit (Rare)
- Reference (internal): Nezuko: the bamboo muzzle, sleeping in the box, and her blood fire.
- Concept: a quiet bamboo-gagged die that roots enemies, burns them with pink fire, and recovers after each wave.
- Palette: #E56B9A #7DB05A #2F4A22. Model: reuse L08_Overgrowth (bamboo look). Icon: reuse; ability changes. (Moves down from Legendary.)
- Base attack: a kicking claw swipe with a pink spark.

| Tier | Row |
|---|---|
| Pip 1-2 | Claw swipe 120% damage, slows 10% |
| Pip 3-4 | At 50% of the lane (5s cooldown): bite roots an enemy 1.5s, 80% damage. Every 4th hit: pink fire 6 studs, burn 50%/s 3s |
| Pip 5-6 | Wave clear: this die +30% damage for next wave. Passive +12% damage |
| Pip 7 | All earlier: +50% damage. Tap (45s cooldown, auto): 10s rage, +60% damage, burn every enemy 40%/s |

- Trigger summary: Lane, Nth, Clear, Passive, Tap.
- Co-op: none. Duel: none.
- VFX beats: windup eyes glow pink; hit = claw arcs and pink embers; signature = pink flames flare over the lane.

---
### EPIC

### 2.10 Blazing Vow (Epic)
- Reference (internal): Flame Breathing (Rengoku): burning will, protecting the train passengers.
- Concept: a flame die that refuses to let anything through: a leak sets the lane ablaze and restores a life.
- Palette: #F26A1B #FFD35A #6E1F0B. Model: reuse E01_Emberstorm. Icon: reuse; ability changes.
- Base attack: a flame arc slash with a burning trail.

| Tier | Row |
|---|---|
| Pip 1-2 | Flame arc 140% damage, burn 30%/s for 3s |
| Pip 3-4 | Every 4th hit: tiger spiral chains 3 enemies 120%, burn 40%/s 3s. On leak (30s cooldown): burn all 60%/s 4s, restore 1 life (max 2 a match) |
| Pip 5-6 | Every 10s: flame tiger runs the lane, zone 8 studs, 5s, 80%/s. Passive +20% damage |
| Pip 7 | All earlier: +50% damage, +25% duration. Tap (45s, auto): 350% to all, burn all 100%/s 6s, teammate dice +25% damage 8s |

- Trigger summary: Hit, Nth, Leak, Cd, Passive, Tap.
- Co-op: life restore and teammate damage buff. Duel: restores own life only.
- VFX beats: windup flame ring and fierce eyes; hit = orange spiral arc; signature = a vast flame beast across the lane, fire rain at the finish.

### 2.11 Prayer Flail (Epic)
- Reference (internal): Stone Breathing (Gyomei): a chain, an axe and a spiked flail, calm and immense.
- Concept: a slow brute that drags and crushes; the heaviest hitter of the world.
- Palette: #7C7F86 #D9D2C4 #3A2D2B. Model: NEW MODEL (a stone die with a hanging chain flail). Icon: NEW ICON.
- Base attack: a heavy flail strike through the front and the enemy behind.

| Tier | Row |
|---|---|
| Pip 1-2 | Flail 200% to the front enemy, 100% to the one behind |
| Pip 3-4 | Every 3rd hit: axe throw drags the target back 10% of the lane (Bosses not), stun 1s. Hitting Brutes or Bosses: +15% damage taken 4s |
| Pip 5-6 | Passive +25% vs Brutes, +10% attack speed. Wave start: this die's row +20% damage for 10s |
| Pip 7 | All earlier: +50% damage. Tap (50s cooldown, auto): front enemy 1000%; boulder zone 12 studs, 6s, 100%/s, slow 40% |

- Trigger summary: Hit, Nth, Passive, Wave, Tap.
- Co-op: none. Duel: none.
- VFX beats: windup chain swings in a circle; hit = stone crack and dust ring; signature = a boulder drops and rolls down the lane.

### 2.12 Scarred Gale (Epic)
- Reference (internal): Wind Breathing (Sanemi): scarred, reckless, and the rare blood that intoxicates demons.
- Concept: three wind blades, a dizzying scent, and a reckless finale that tires the whole board.
- Palette: #4FD0A8 #E8FFF6 #1F4D45. Model: reuse R03_Volley. Icon: reuse; moves up from Rare.
- Base attack: three wind blades at three random enemies.

| Tier | Row |
|---|---|
| Pip 1-2 | Three wind blades at random enemies, 50% damage each |
| Pip 3-4 | Every 5th attack: tornado zone at the front, 10 studs, 5s, 100%/s, slow 20%. 30% of hits shove the target back 4% of the lane |
| Pip 5-6 | On crit: dizzying scent, target takes +25% damage 5s, slowed 20%. Passive +15% attack speed |
| Pip 7 | All earlier: +50% damage, +50% targets. Tap (40s, auto): rewind lane 12%, hit all 220%; your dice 15% slower for 3s |

- Trigger summary: Atk, Hit (chance), Crit, Passive, Tap (with a self-cost).
- Co-op: none. Duel: none.
- VFX beats: windup green wind spirals up the blade; hit = three crescent winds; signature = a gale wipes down the lane and pulls enemies back.

---
### LEGENDARY (1 evolution stage each)

### 2.13 Pale Crescent (Legendary)
- Reference (internal): Moon Breathing (Kokushibo): crescent blades that extend beyond the swing.
- Concept: a pale-moon slash whose cuts grow outwards; the highest elegance and reach.
- Palette: #C9B8FF #F4F0FF #2A1E5C (evolved: #C0283C #F4F0FF #2A1E5C). Model: reuse R02_Arc crescent (build up with a moon halo and a light ring). Icon: reuse; new frame for rarity.
- Base attack: a pale crescent that splits to a second enemy.

| Tier | Row |
|---|---|
| Pip 1-2 | Crescent 150% to the front, splits to 2 more at 80% |
| Pip 3-4 | Every 4th hit: 8 blades fan out, 5 random enemies take 100%. On crit: blades extend, pierce 4 for 120% |
| Pip 5-6 | Passive +20% damage, +10% speed. Kill: 4 enemies behind take 80% of overkill. Every 12s: mark the toughest, +30% damage taken 6s |
| Pip 7 | All earlier: +50% damage, +50% targets. Tap (45s, auto): 9 crescents on random enemies, 260% each, marked +15% damage taken 5s |

- Trigger summary: Hit, Nth, Crit, Kill, Passive, Cd, Tap.
- Co-op: none. Duel: none (pure damage die).
- VFX beats: windup a crescent forms over the die; hit = pale moon cut with extending edge; signature = a ring of crescents rains on the lane.

**Evo 1: Waning Eye (Upper Moon)** look: blades turn crimson, six small crescents orbit, red eyes in the halo.

| Tier | Row |
|---|---|
| Base | Three crescents per hit, 110% each, each hits a different enemy |
| Pip 3-4 | Every 3rd hit: 8 blades hit 8 enemies 110%, bleed 40%/s 4s. On crit: chain 6 for 130% |
| Pip 5-6 | Passive +30% damage, +15% speed. Kill: 6 enemies behind take 100% of overkill. Every 10s: mark toughest, +40% damage taken 6s (Boss +20%) |
| Pip 7 | All earlier: +50%. Tap (40s, auto): 16 crescents 300% each; non-bosses under 12% health die |

### 2.14 Dream Rail (Legendary)
- Reference (internal): Mugen Train: the train that is a demon, and the dream demon Enmu with his sleep-inducing power.
- Concept: a train of dreams that crashes through the lane and lulls everything to sleep.
- Palette: #7A58D6 #F1E8FF #1B1440 (evolved: #B33A6E #FFD9E6 #2B0F2A). Model: NEW MODEL (legendary: effect-defined; a small rail loop and lamp glow around the die, no creature). Icon: NEW ICON.
- Base attack: a dream bolt that may put a non-boss to sleep.

| Tier | Row |
|---|---|
| Pip 1-2 | Dream bolt 140% damage; 15% chance to sleep (stun 1s, non-boss) |
| Pip 3-4 | Every 8s: train rushes the lane, all enemies 120%, pulled back 15% (Bosses not). Every 5th hit: sleep target 2s (Bosses slowed 25%) |
| Pip 5-6 | Sleeping enemies take +30% damage. Passive +15% damage. Wave start: row +20% speed 10s, teammate +15% |
| Pip 7 | All earlier: +50% damage, +25% duration. Tap (50s, auto): freeze all 3s (Bosses slowed 40%), all take 400% |

- Trigger summary: Hit (chance), Cd (8s), Nth, Passive, Wave, Tap.
- Co-op: teammate gets the wave-start speed buff. Duel: none.
- VFX beats: windup lamp and rails glow; hit = a flash of dream mist; signature = a ghostly train crosses the whole lane, enemies dozing in its wake.

**Evo 1: Fused Express** look: the train becomes fleshy, glowing red tracks, many small eyes on the glow.

| Tier | Row |
|---|---|
| Base | Tendril bolt pierces 3 enemies for 130%; 20% chance to sleep (stun 1.2s) |
| Pip 3-4 | Every 6s: train rushes, all enemies 160%, pulled back 20%. Every 4th hit: sleep target 3s (Bosses slowed 35%) |
| Pip 5-6 | Sleeping enemies take +40% damage. Passive +25% damage. Wave start: all dice +15% speed 10s, teammate +25% |
| Pip 7 | All earlier: +50%. Tap (45s, auto): freeze all 4s (Bosses slowed 50%), all take 500%; Duel: opponent silenced 3s |

---
### MYTHIC (2 evolution stages)

### 2.15 Sun Dance (Mythic)
- Reference (internal): Hinokami Kagura / Sun Breathing: a twelve-step dance that repeats; the sun's brightness that burns demons; later the Mark and the transparent world.
- Concept: a dance of twelve steps; each step stronger; at dawn nothing survives.
- Palette: #FFB300 #FFF1B8 #B3261E (Evo 1: #FF5A1F #FFE08A #5A0F0A, Evo 2: #FFD54A #FFFFFF #C62828). Model: reuse S01_Dawn Form (the sun disc). Icon: reuse; moves down from Secret.
- Base attack: sunfire slash that pierces and sets enemies alight.

| Tier | Row |
|---|---|
| Pip 1-2 | Sun slash 200%, pierces 3 enemies, burn 2% max health/s 5s (Bosses 1%) |
| Pip 3-4 | Every 3rd attack: 4 slashes at the front, 120% each, burn 50%/s 4s. On kill: +25% attack speed 4s |
| Pip 5-6 | Passive +25% damage, +10% speed. Every 12th attack: twelve-fold dance hits every enemy 200% |
| Pip 7 | All earlier: +50% damage, +25% duration. Tap (45s, auto): stun all non-bosses 2s, all lose 8% max health (Bosses 1%), burn 80%/s 5s |

- Trigger summary: Atk (3 and 12), Kill, Passive, Tap.
- Co-op: none at base. Duel: none at base.
- VFX beats: windup the die turns to a gold ring; hit = sweep of orange flame; signature = a dawn flare across the lane.

**Evo 1: Marked Dance** look: crimson marks across the disc, orange-red flames, a ring of 12 steps.

| Tier | Row |
|---|---|
| Base | Twin sun waves, each pierces 5 enemies for 150%, burn 60%/s 4s |
| Pip 3-4 | Every 2nd attack: 5 slashes 140%, burn 60%/s. On kill: +35% speed 5s. On crit: enemy takes +20% damage 5s |
| Pip 5-6 | Passive +35% damage. Every 8th attack: eightfold dance hits all 250%. Wave start: all dice +15% speed, this die +30% damage 15s, then your dice 10% slower 5s |
| Pip 7 | All earlier: +50%. Tap (40s, auto): stun all 2.5s, all lose 10% max health, restore 1 life once a match, teammate +25% speed 8s |

**Evo 2: Clear Dance** look: white-gold flames inside a glass-like outline, thin rings that pass through the board.

| Tier | Row |
|---|---|
| Base | Each hit sees the weak point: every 3rd hit is a guaranteed critical, pierce 6 for 200% |
| Pip 3-4 | Every 3rd attack: next 3 hits are critical, burn 100%/s 4s. Non-bosses under 12% health die |
| Pip 5-6 | Passive +45% damage, +15% speed. Every 6th attack: twelve-fold dance 300% to all, burn 100%/s 5s |
| Pip 7 | All earlier: +50%. Tap (35s, auto): lane 600%, non-bosses under 20% die (Bosses lose 5%); all dice +30% damage 10s (teammate too). Duel: silence opponent 3s |

---

## 3. Summary table (placeholder ids)

| Id | Name | Rarity | Reference (internal) | Trigger types | Model |
|---|---|---|---|---|---|
| W2-C1 | Still Water | C | Water Breathing | Hit, Nth, Kill, Cd | reuse C06_Chill |
| W2-C2 | Drowsy Bolt | C | Thunder, sleeping swordsman | Wave, streak, Spawn | reuse C07_Spark |
| W2-C3 | Wild Fang | C | Beast Breathing | Atk, Crit, Lane | NEW MODEL |
| W2-C4 | Crow Scout | C | Messenger crows | Cd, Wave, Spawn | NEW MODEL |
| W2-C5 | Ribbon Whip | C | Love Breathing | Nth, Crit, Leak | NEW MODEL |
| W2-R1 | Mist Drift | R | Mist Breathing / Swordsmith Village | Nth, Crit, Leak, Tap | reuse R01_Frost |
| W2-R2 | Wing Sting | R | Insect Breathing | Nth, Kill, Cd | reuse R04_Venom |
| W2-R3 | Gaudy Drum | R | Sound Breathing | Atk, Kill, Merge, Tap | NEW MODEL |
| W2-R4 | Bamboo Bit | R | Nezuko | Lane, Nth, Clear, Tap | reuse L08_Overgrowth |
| W2-E1 | Blazing Vow | E | Flame Breathing, train passengers | Nth, Leak, Cd, Tap | reuse E01_Emberstorm |
| W2-E2 | Prayer Flail | E | Stone Breathing | Nth, Wave, Tap | NEW MODEL |
| W2-E3 | Scarred Gale | E | Wind Breathing, rare blood | Atk, Crit, Tap | reuse R03_Volley |
| W2-L1 | Pale Crescent | L | Moon Breathing, Upper Moon One | Nth, Crit, Cd, Tap | reuse R02_Arc |
| W2-L2 | Dream Rail | L | Mugen Train, dream demon | Cd, Nth, Wave, Tap | NEW MODEL |
| W2-M1 | Sun Dance | M | Sun Breathing, Mark, transparent world | Atk, Kill, Wave, Tap | reuse S01_Dawn Form |

Totals: 15 dice (5 C, 4 R, 3 E, 2 L, 1 M). Reuse: 8 existing models (C06, C07, R01, R04, L08, E01, R03, R02, S01 = 9 model reuses counting S01; 9 reused, 6 NEW MODEL: Wild Fang, Crow Scout, Ribbon Whip, Gaudy Drum, Prayer Flail, Dream Rail). Evolutions: Pale Crescent 1 stage, Dream Rail 1 stage, Sun Dance 2 stages. NEW ICON: the 6 new models; all reused-model dice keep their icons (new frame where the rarity changed).

## 4. Existing dice: reused, moved, retired

| Existing | Becomes | Note |
|---|---|---|
| C06 Tide Form (C) | Still Water (C) | same rarity, new ability |
| C07 Bolt Form (C) | Drowsy Bolt (C) | same rarity, new ability |
| R01 Mist Veil (R) | Mist Drift (R) | same rarity, new ability |
| R04 Wisteria (R) | Wing Sting (R) | same rarity, new ability, look kept |
| L08 Bamboo (L) | Bamboo Bit (R) | moves down Legendary to Rare |
| R03 Gale Cut (R) | Scarred Gale (E) | moves up Rare to Epic |
| R02 Moon Slash (R) | Pale Crescent (L) | moves up Rare to Legendary |
| E01 Blaze Form (E) | Blazing Vow (E) | same rarity |
| S01 Dawn Form (S) | Sun Dance (M) | moves down Secret to Mythic (the Secret slot goes to a new Secret in the JJK/Dandadan docs) |
| C11 Ember Burst (C) | retired from W2 | model free: another world may reuse it |
| R05 Lantern (R) | retired from W2 | model free; the lantern can become a lobby or map prop |

## 5. Research notes (sources, own-words summaries)

- Breathing styles all descend from one original Sun style; 14 styles in the series, with five core derived styles (Water, Thunder, Flame, Stone, Wind), then Mist, Love, Serpent, Beast, Sound, Flower, Insect, Moon, Sun. Water = flowing calm (Giyu), Flame = burning will (Rengoku), Stone = a flail and axe (Gyomei), Wind = reckless slashes (Sanemi), Insect = poison needle (Shinobu), Mist (Muichiro), Moon = crescent blades with extending reach (Kokushibo, many forms). https://www.destructoid.com/all-demon-slayer-breathing-styles-ranked/ , https://comicbook.com/uncategorized/list/all-14-demon-slayer-breathing-styles-ranked , https://www.themarysue.com/all-breathing-styles-in-demon-slayer-explained/
- Arcs: Mugen Train (the train is itself a demon, dream attacks, protecting passengers), Entertainment District (a Sound Hashira joins the squad), Swordsmith Village (two Upper Moons attack the village). https://destructoid.com/?p=488799 , https://en.wikipedia.org/wiki/Demon_Slayer:_Kimetsu_no_Yaiba_(season_2) , https://tvtropes.org/pmwiki/pmwiki.php/Recap/DemonSlayerKimetsuNoYaibaSwordsmithVillageArc
- Other mined ideas from the owner brief: Nichirin blades, crow messengers, Zenitsu sleeping, Inosuke beast, Nezuko muzzle and blood fire, regeneration, sun weakness, wisteria, mark and transparent world. Fandom wikis not fetched (possible HTTP 402); the search summaries above only confirm broad facts, details beyond them come from general knowledge of the series and should be spot-checked by the owner.

## 6. Owner decisions (ruled by me, change freely)

1. Name length kept to 12 characters (Pale Crescent, Prayer Flail, Scarred Gale are at the limit).
2. Muzan and the Lower and Upper Moon cast beyond Kokushibo and Enmu are not given a die (15 slots). Swap candidates: a Muzan-style Legendary (blood and regeneration denial) in place of Dream Rail; Daki and Gyutaro (sash and sickles) in place of Ribbon Whip; Final Selection in place of Crow Scout.
3. S01 Dawn Form is moved Secret to Mythic as Sun Dance (reuses its model); needs the JJK and Dandadan Secret docs to supply the real Secrets.
4. L08 (Legendary) is moved down to Rare (Bamboo Bit) and R02/R03 are moved up; confirm these rarity moves (they change drop odds and refunds for current owners; see REVAMP_REFUND.md).
5. Evolution only for Legendary (1), Mythic (2), per default; Common, Rare, Epic do not evolve.
6. Duel pressure is only used in Fused Express and Clear Dance (silence 3s, within the griefing budget); every other die is pure own-board.
7. Life restores (Ribbon Whip once, Blazing Vow max 2, Sun Dance Evo 1 once) must be checked against the lives cap in sim.
8. No [NEW ENGINE] work is required; if the owner wants a real "no kill in 5 s" sleep trigger for Drowsy Bolt it would need a new idle trigger.
