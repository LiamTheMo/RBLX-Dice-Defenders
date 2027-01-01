# Dice V3, World 4 "Cursed City" (Jujutsu Kaisen homage)

Status: DESIGN DRAFT, 2026-12-15. Design only: no code, no Studio, nothing built. 16 dice: 5 Common, 4 Rare, 3 Epic, 2 Legendary, 1 Mythic, 1 Secret (the Secret is this anime's share of the 2 game-wide Secrets).

Rules followed: names are 1 to 2 words and original homages. The "Ref" line of each die names the inspiration and is **internal only**; player-facing text (names, rows, icons) never carries licensed names. Numbers are "% of the die's own hit damage" unless a time or count is shown; they are first-pass values for the simulator. Pip tiers: pips 1-2 base, 3-4 new ability, 5-6 new passive or second ability plus upgrade, 7 capstone (all earlier numbers x1.5 and a signature move). Evolutions (Legendary 1 stage, Mythic 2, Secret 2) rewrite the whole moveset per stage. Duel ignores evolution (level 1, no traits) and only uses the pressure effects inside the budget of MOVESET_FRAMEWORK 5.3 (lock, pip knock-down, Grunts, silence, MP drain, speed pressure, swap; never life damage). Co-op effects on the teammate are positive only.

IDs are placeholders: `J-C1..C5`, `J-R1..R4`, `J-E1..E3`, `J-L1..L2`, `J-M1`, `J-S1`.

---

## 1. Variety table (this world)

| Die | Rarity | Base attack kind | Main triggers | Damage shape | Status / signature |
|---|---|---|---|---|---|
| Echo Fist | C | punch + delayed ghost punch | Nth, Crit | Front + Behind | delayed second hit |
| Hush Word | C | sound ring pulse | Cd, Wave, Tap | Zone burst | stun, self-slowdown cost |
| Cloud Spear | C | thrust | Nth, Kill, Cd | Pierce (3) | kill momentum |
| Mend Spark | C | green spark shot | Cd, Leak, Tap | Front | lock cleanse, life restore |
| Nail Doll | C | nail shot | Nth, Kill, Tap | Front | curse with echoed damage |
| Blood Bow | R | red piercing beam | Nth, Cd (charge), Kill | Pierce (4) | bleed, blood pool zone |
| Dusk Curtain | R | dropped curtain zone | Cd, Spawn (boss), Wave | Zone | vulnerable + slow + seal |
| Clap Swap | R | clap chain | Merged, Cd, Crit, Tap | Chain (2) | die swaps, enemy swaps |
| Vow Coin | R | coin shot | Cd (wind-up), Wave, spend | Front (burst) | pay-for-power, MP spend |
| Shadow Pack | E | summoned hound bites | Atk, Cd, KillA | Front x2 hounds | shadow allies, pull, lane flood |
| Soul Mold | E | palm touch | Nth, Cd, Kill | PctCur + Chain | morph into neighbour, execute |
| Black Spark | E | quick slash | Crit, streak | Front | crit chains, speed stacks |
| Prison Cube | L | sealing bolt | Cd, Spawn (boss), Leak, Tap | Front | freeze, boss seal |
| Wheel Judge | L | wheel slash | Hit (adapt), Leak, Nth | Front | per-kind adaptation |
| Twin Void | M | blue/red alternating orbs | Nth, Cd, Tap | Gather + Front + Zone | infinity slow, pull, purple blast |
| Ruin Shrine | S | multi-slash volley | Nth, Cd, Wave, Tap | Pierce + PctCur + Zone | fingers (permanent stacks), domain |

Trigger spread: Nth 9, Cd 9, Tap 8, Crit 3, Kill 4, Wave 3, Leak 3, Spawn (boss) 2, Merged 1, KillA 1, Atk 1, streak 1, spend 1.
Damage shapes: front, pierce, chain, behind, zone, % current hp, % max hp, execute, gather. Statuses: stun, freeze, root-free, slow, bleed, burn, curse, weak/vulnerable, seal, morph, swap, shadow allies, haste, lock cleanse, life restore.
No two dice share a signature mechanic (checked above: curse = Nail Doll only, bleed = Blood Bow plus Ruin Shrine opening only for the Secret's slashes, freeze = Prison Cube only, swap = Clap Swap only, morph = Soul Mold only, adaptation = Wheel Judge only).

---

## 2. Dice

Format per die: Ref (internal) / concept / palette / model / base attack / rows / trigger summary / co-op and duel / VFX beats. Rows are player text, no licensed names.

### COMMON

#### J-C1 Echo Fist (Common)
- Ref (internal): Yuji's delayed double-impact punch (the "Divergent Fist" feel: a second hit lands a beat after the first).
- Concept: a fist whose force arrives late; every punch has a ghost punch behind it.
- Palette: `#E8E3D6` `#E0592A` `#2A2438`. Model: NEW MODEL. Icon: NEW ICON (fist with a pale afterimage).
- Base attack: Punch burst, front enemy 90%, 1.1 s. A pale ghost punch repeats 0.35 s later at 60%.
- Pip 1-2: Punch 90%, then an echo punch 60% 0.35 s later.
- Pip 3-4: Every 4th hit: the echo also hits the enemy behind for 100%.
- Pip 5-6: Crit: the echo crits too. Passive +10% damage.
- Pip 7: All earlier x1.5. Every 10th hit: 5 echoes of 45% on the front enemy.
- Trigger summary: Nth (4th, 10th), Crit, Hit. No tap.
- Co-op/duel: solo behaviour in all modes; no teammate effect; no duel pressure.
- VFX: windup = fist cocks back with orange rim; hit = white impact ring, then a second smaller ring 0.35 s later; signature (pip 7) = five ghost fists in a fan.

#### J-C2 Hush Word (Common)
- Ref: Toge Inumaki's spoken commands and the throat strain they cost.
- Concept: a die that shouts a one-word command; the lane obeys, and the die pays with a sore throat.
- Palette: `#F2F0E8` `#7A4FD6` `#3B2A57`. Model: NEW MODEL. Icon: NEW ICON (open mouth glyph with sound arcs).
- Base attack: Sound ring pulse around the front enemy, 6 studs, 70%, 1.3 s.
- Pip 1-2: Ring burst 6 studs, 70% to everything inside.
- Pip 3-4: Every 8 s a shout: stun the front non-boss 1.5 s (boss slowed 30% 2 s).
- Pip 5-6: Wave start: stun all non-bosses 1 s. After a shout this die is 20% slower for 2 s.
- Pip 7: All earlier x1.5. Tap (40 s): shout 250% to all within 20 studs, stun 2 s, die 25% slower 5 s.
- Trigger summary: Cd, Wave, Tap. Self-cost (Recoil) is the signature.
- Co-op/duel: duel stun is lane-only; no pressure on the opponent.
- VFX: windup = die opens a mouth glyph, floor rune flickers; hit = expanding concentric rings tinting enemies lilac; signature = full-lane shout wave, text-glyph sparks.

#### J-C3 Cloud Spear (Common)
- Ref: Maki Zenin's cursed tools (the three-section staff and spear style), raw strength without cursed energy.
- Concept: a long plain weapon; no tricks, just reach and momentum.
- Palette: `#8A9097` `#2F7A4E` `#EDE9DC`. Model: NEW MODEL. Icon: NEW ICON (spear with green wrap).
- Base attack: Thrust, pierces 3 enemies at 100% / 70% / 50%, 1.2 s.
- Pip 1-2: Thrust pierces 3 enemies: 100%, 70%, 50%.
- Pip 3-4: Every 5th hit: long throw pierces the whole lane for 120%.
- Pip 5-6: Kill: next shot +50% damage. Passive +15% damage vs Brutes.
- Pip 7: All earlier x1.5. Every 12 s a spin hits enemies within 10 studs for 200%.
- Trigger summary: Nth, Kill, Cd. Pierce shape.
- Co-op/duel: no teammate or duel effect.
- VFX: windup = spear pulled back, green cloth trails; hit = a long white line through `Ids`; signature = a full spin ring with trails.

#### J-C4 Mend Spark (Common)
- Ref: Reverse cursed technique (healing with positive energy) as used by Shoko and by Yuji's allies.
- Concept: the support die; it patches your board and your lives, and scolds locks and silences off.
- Palette: `#6FD6A0` `#F4FFF8` `#2E5A46`. Model: NEW MODEL. Icon: NEW ICON (green plus spark).
- Base attack: Green spark shot, front enemy 80%, 1.0 s.
- Pip 1-2: Spark 80% to the front enemy.
- Pip 3-4: Every 12 s: remove locks from your dice, that die +30% speed 4 s.
- Pip 5-6: Life lost (once per match): restore 1 life. Passive: Power Ups 10% cheaper.
- Pip 7: All earlier x1.5. Tap (45 s): all dice +30% damage 6 s, restore 1 life (cap 2 per match).
- Trigger summary: Cd, Leak, Tap.
- Co-op: the Tap gives the teammate's dice +30% damage too (positive only). Duel: cleansing own locks only; no life restore in Duel (rule: lives are never moved in Duel).
- VFX: windup = green motes gather; hit = soft green ring over the die; signature = green wave across the whole board and a heart glow at the life counter.

#### J-C5 Nail Doll (Common)
- Ref: Nobara Kugisaki's straw doll technique (resonance: hurting a doll hurts the target).
- Concept: a die that hammers nails; the nail's pain returns later.
- Palette: `#B8864A` `#E9E3D0` `#6B1E2A`. Model: NEW MODEL. Icon: NEW ICON (hammer and nail over a straw doll).
- Base attack: Nail shot, front enemy 90%, 1.1 s.
- Pip 1-2: Nail 90% to the front enemy.
- Pip 3-4: Every 3rd hit: nail curse, target takes +15% damage and 30% is echoed after 5 s.
- Pip 5-6: Kill on a cursed enemy: the curse jumps to the 2 nearest. Passive +10% vs cursed.
- Pip 7: All earlier x1.5. Tap (40 s): curse all enemies +25% damage taken, 50% echoed, 6 s.
- Trigger summary: Nth, Kill, Tap. Curse is its own mechanic.
- Co-op/duel: duel unchanged.
- VFX: windup = small hammer swing; hit = a nail sticks and glows red, a doll glyph appears over the target; end of curse = nail vibrates and repeats the damage number; signature = nails rain over the lane.

### RARE

#### J-R1 Blood Bow (Rare)
- Ref: Choso's Piercing Blood and Kamo's blood manipulation (arrows, convergence, red scale).
- Concept: a bow fed by its own blood; every beam is a controlled bleed.
- Palette: `#B01E2B` `#2A0E14` `#E7C9C4`. Model: NEW MODEL (red lacquer bow; could reuse C05_Hunter Bow shape if cheaper, owner decision). Icon: NEW ICON.
- Base attack: Thin red beam pierces 4 enemies at 85% each, 1.3 s.
- Pip 1-2: Beam pierces 4 enemies for 85% and bleeds them 20%/s 3 s.
- Pip 3-4: Every 12 s the next shot is charged: 400% pierce, bleed 60%/s 4 s.
- Pip 5-6: Kill on a bleeding enemy: blood pool 8 studs, 3 s, 60%/s. Bleed +25%.
- Pip 7: All earlier x1.5. Tap (45 s): meteor 600% on strongest, 100% to all, bleed all 100%/s 5 s.
- Trigger summary: Nth/Cd (charge), Kill, Tap. Bleed + zone.
- Co-op/duel: no teammate effect; duel none.
- VFX: windup = the string draws dark red, drops fall; hit = a thin crimson line through `Ids`, small blood splash; signature = a huge crimson comet from above.

#### J-R2 Dusk Curtain (Rare)
- Ref: the Veil (curtains) technique: a dark curtain dropped over an area that hides and holds things inside.
- Concept: a curtain of dusk drops over the lane and makes everything inside vulnerable.
- Palette: `#2A2347` `#6E5BD4` `#0E0B1E`. Model: reuse `M02_Dome Veil` (shrink the dome into a hanging curtain; note the old die's ability is replaced). Icon: NEW ICON (dark curtain with a moon).
- Base attack: Drops a curtain zone on the front enemy: 8 studs, 3 s, 40%/s, slow 15%, recast every 3 s.
- Pip 1-2: Curtain zone 8 studs, 3 s, 40%/s, slow 15%.
- Pip 3-4: Boss spawn: curtain on the boss: sealed 3 s, takes +20% damage 6 s.
- Pip 5-6: Wave start: enemies take +15% damage 4 s. Passive: row dice +8% damage.
- Pip 7: All earlier x1.5. Tap (45 s): all enemies take +50% damage 8 s, bosses sealed 3 s.
- Trigger summary: Cd (base recast), Spawn (boss), Wave, Tap. Zone + vulnerable.
- Co-op: the wave-start vulnerability also applies on the teammate's lane (positive). Duel: lane only.
- VFX: windup = dark cloth falls with a hiss; hit = the cloth settles, violet shimmer, enemies dim; signature = the curtain becomes a huge dome shell.

#### J-R3 Clap Swap (Rare)
- Ref: Todo's "Boogie Woogie": a clap that swaps places of two things (his bro-fist ally Yuji too), plus his heavy punches.
- Concept: one clap and two dice change cells; a second clap swaps two enemies.
- Palette: `#E0C14A` `#2E2A24` `#C94D2D`. Model: reuse `M04_Trick Mask` (recolour and add clapping hands; old swap behaviour simplified). Icon: NEW ICON (two hands clapping with arrows).
- Base attack: Clap shockwave chains 2 enemies at 90% / 70%, 1.2 s.
- Pip 1-2: Clap hits 2 enemies in a chain: 90%, 70%.
- Pip 3-4: Merged: swaps places with a random die, both +30% damage 5 s. Every 10 s: swap this die with a random die, the new neighbour +25% speed 4 s.
- Pip 5-6: Crit: the target and the enemy behind swap lane places [NEW ENGINE]. Passive: dice adjacent +10% damage.
- Pip 7: All earlier x1.5. Tap (45 s, pick 2 cells): swap them, both +50% damage 6 s.
- Trigger summary: Merged, Cd, Crit, Tap. Swap is its own mechanic.
- Co-op: neither of my cells is ever the teammate's. Duel: the Tap swaps 2 of the opponent's dice through the budget (once, 20 s immunity).
- VFX: windup = clap flash; hit = two cells flash gold and slide past each other; signature = a golden hand print and a board-wide shuffle ripple.

#### J-R4 Vow Coin (Rare)
- Ref: Binding vows: gain power by accepting a restriction or paying a cost (Nanami's overtime, Nanami's ratio, the Culling Game rules).
- Concept: a coin that always asks for a price and pays you back in force.
- Palette: `#C9A24A` `#6B1E2A` `#1B1B22`. Model: reuse `E13_Curse Coin` (moves from Epic to Rare; the old heads/tails ability is dropped). Icon: reuse E13 icon art, recoloured.
- Base attack: Coin shot 100%, 1.1 s; every shot this die is 20% slower but deals +40% damage.
- Pip 1-2: Coin 100%, +40% damage but 20% slower.
- Pip 3-4: Every 10 s: a 3 s vow, this die cannot attack, then 3 hits at 300%.
- Pip 5-6: Wave start: pay 1 summon of MP, all dice +20% damage this wave. Power Ups 10% cheaper.
- Pip 7: All earlier x1.5. Tap (40 s): pay 2 summons of MP, strongest enemy takes 1200% (boss 600%).
- Trigger summary: Cd (wind-up), Wave (spend), Tap (spend). Costs are the signature.
- Co-op/duel: the wave-start boost also gives the teammate +10% damage; Duel: the MP price is real in Duel but the boost is level-1 fair.
- VFX: windup = coin spins red, a seal glyph rings the die; hit = a gold line; wave pay = coin burst at the MP counter; signature = giant coin falls, shockwave.

### EPIC

#### J-E1 Shadow Pack (Epic)
- Ref: Megumi's Ten Shadows technique (Divine Dogs, Toad, Nue, Max Elephant) and the fact that every shikigami must be tamed.
- Concept: a die that pours its pack out of its own shadow; each pip unlocks a new beast.
- Palette: `#14121C` `#5B4BB0` `#D8D2F0`. Model: NEW MODEL. Icon: NEW ICON (two wolf-heads in shadow).
- Base attack: Two hounds alternately bite the front enemy, 100% each, 1.0 s.
- Pip 1-2: Two hounds bite alternately for 100%; each bite gives 4% speed (stacks 3).
- Pip 3-4: Every 6th hit: a toad tongue pulls the strongest enemy back 8% and holds it 1 s.
- Pip 5-6: Every 10 s: a bird dives at 3 random enemies for 140%, stun 1 s. Kill: a shadow ally (cap 2).
- Pip 7: All earlier x1.5. Tap (45 s): a flood zone fills the lane 5 s, slow 40%, 120%/s.
- Trigger summary: Atk, Nth (6th), Cd, KillA/Kill, Tap. Allies + pull + flood.
- Co-op: the shadow ally follows the teammate's lane on a teammate kill (positive). Duel: the toad pull is lane-only.
- VFX: windup = a shadow pool opens under the die; hit = hounds snap and fade; signature = a wave of black water floods the lane, a silhouette elephant rises.

#### J-E2 Soul Mold (Epic)
- Ref: Mahito's Idle Transfiguration (reshaping souls, self-body transformation, Soul Multiplicity).
- Concept: the die changes the shape of what it touches, including itself.
- Palette: `#6F8F6A` `#D9C7A0` `#3A1F3A`. Model: NEW MODEL. Icon: NEW ICON (palm print on a stitched shape).
- Base attack: Palm touch: 70% damage plus 3% of the target's current health (bosses 0.75%), 1.2 s.
- Pip 1-2: Palm touch 70% plus 3% current hp (bosses 0.75%).
- Pip 3-4: Every 12 s: copies a neighbour's die type for 6 s. Every 5th hit: target takes +25% damage 5 s.
- Pip 5-6: Kill: split strike, 2 nearby enemies 80% each. Passive +15% damage.
- Pip 7: All earlier x1.5. Tap (pick an enemy, 45 s): non-bosses below 30% hp die; a boss loses 3% max hp.
- Trigger summary: Nth, Cd (morph), Kill, Tap. Percent hp + morph.
- Co-op/duel: none.
- VFX: windup = the palm glows pale green; hit = a flesh-coloured ripple that bends the target model; morph = a quick board die dissolve; signature = target twists and collapses.

#### J-E3 Black Spark (Epic)
- Ref: Black Flash: a perfectly timed hit that lets the user enter a zone of improved output.
- Concept: crits chain into speed; the die lives for the perfect rhythm.
- Palette: `#0C0C0F` `#E62B3F` `#F3F3F3`. Model: reuse `M05_Hex Cleaver` (moves from Mythic to Epic; keeps crit-slash look, number scale reduced). Icon: reuse M05 art.
- Base attack: Quick slash 100%, crit chance 15% (crit 2.5x), 0.9 s.
- Pip 1-2: Slash 100%, 15% crit chance, crits deal 2.5x.
- Pip 3-4: Second crit within 2 s: a black shockwave, 600% on the target.
- Pip 5-6: Each crit: +25% speed 4 s (stacks 3). Passive: crit chance +10%.
- Pip 7: All earlier x1.5. Tap (40 s): next 5 shots always crit, then 3 s calm.
- Trigger summary: Crit, streak, Tap. Streak = signature.
- Co-op/duel: no teammate effect; duel level-1 numbers unchanged.
- VFX: windup = red-black hairline cracks; hit = white-black flash ring with sparks; zone = a dark vignette; signature = five slashes with black-red lightning.

### LEGENDARY

#### J-L1 Prison Cube (Legendary) - EVOLVES (1 stage)
- Ref: Sealed Prison Realm (a cube that traps a target), plus the Culling Game rule imposition.
- Concept: a die that boxes up the most dangerous enemy.
- Palette: `#4D8FE6` `#EAF2FF` `#12203B`. Model: reuse `L01_Time Seal` (change the clock face into a cube lattice, old time-stop ability is replaced). Icon: reuse L01 icon, recoloured.
- Base attack: Sealing bolt 110%, 1.1 s. Every 15 s the strongest enemy is encased: non-boss frozen 4 s, boss slowed 40% and sealed 5 s.
- Pip 1-2: Bolt 110%. Every 15 s: freeze the strongest 4 s (boss sealed 5 s).
- Pip 3-4: Boss spawn: sealed 6 s and takes +20% damage 6 s. Every 8th hit: +10% taken 6 s.
- Pip 5-6: Life lost: freeze all non-bosses 2 s, bosses slowed 30%. Passive +15% speed.
- Pip 7: All earlier x1.5. Tap (50 s): all non-bosses frozen 3 s, bosses slowed 50% and sealed 8 s, 1 free summon.
- Trigger summary: Cd, Spawn (boss), Leak, Tap. Freeze and seal.
- Co-op: Leak-freeze also holds the teammate's lane 1 s. Duel: Tap silences the opponent's strongest die 2 s (budget).
- VFX: windup = a cube lattice draws in; hit = cube snaps shut around the target, frost lines; signature = the cube grows to the lane with a dull bell.
- **Evo 1 "Sealed Realm" (new look: black-blue cube with white runes, chain ring)**
  - Base: Sealing bolt 130%, now chains to 2 enemies at 60%. Every 12 s freeze the strongest 4 s and its 2 nearest 2 s.
  - Pip 3-4: Boss spawn: sealed 8 s, +30% taken. Every 6th hit: weak 15% on the target 6 s.
  - Pip 5-6: Life lost: all non-bosses frozen 3 s, teammate lane 1 s too. Frozen enemies take +30% damage. Passive +20% speed.
  - Pip 7: All earlier x1.5. Tap (50 s): everything frozen 4 s, bosses sealed 10 s, 2 free summons.

#### J-L2 Wheel Judge (Legendary) - EVOLVES (1 stage)
- Ref: Mahoraga, the eight-handled divine general, which adapts to every attack that harms it (the wheel turns).
- Concept: a die that learns the enemy kind it fights and eventually becomes immune to losing to it.
- Palette: `#F2F1E6` `#D6A83B` `#4A3B2A`. Model: NEW MODEL. Icon: NEW ICON (eight-spoke wheel).
- Base attack: Wheel slash 130%, 1.1 s. Each hit on a kind gives +4% damage vs that kind (cap +60%, resets each wave).
- Pip 1-2: Slash 130%. Hits give +4% damage vs that enemy kind (cap +60%).
- Pip 3-4: Life lost: all dice +20% damage vs the leaking kind for 20 s [NEW ENGINE: Leak payload carries kind].
- Pip 5-6: Every 8th hit the wheel turns: next shot 300%. Passive +15% damage.
- Pip 7: All earlier x1.5. Tap (50 s): adaptations max for 8 s, strongest takes 600%.
- Trigger summary: Hit (adapt), Leak, Nth (8th), Tap.
- Co-op: the Leak adaptation also applies to the teammate's dice (positive). Duel: kind-based adaptation does not apply; uses the plain 130% slash.
- VFX: windup = a halo wheel above the die glows; hit = slash with a gold ring; each adapt = one more spoke lights; signature = a giant halo drops, the die turns full gold.
- **Evo 1 "Judgment" (new look: armoured gold shell, nine-spoke wheel)**
  - Base: Wheel slash 150% that now also chips adjacent enemies for 40%. Adapt +5% per hit (cap +75%), carries across waves.
  - Pip 3-4: Life lost: all dice +30% vs the leaking kind for 30 s. Boss spawn: adapt jumps to cap vs the boss.
  - Pip 5-6: Every 6th hit: the wheel turns for 350%. Passive +20% damage.
  - Pip 7: All earlier x1.5. Tap (50 s): everything adapts, 8 s, strongest takes 900%, all others 120%.

### MYTHIC

#### J-M1 Twin Void (Mythic) - EVOLVES (2 stages)
- Ref: Limitless: Infinity (nothing reaches the user), Blue (pull), Red (repel), Purple (the fusion), and the Six Eyes (perfect control).
- Concept: red and blue orbs; where they meet, the world deletes.
- Palette: `#2F6BFF` `#E02D3C` `#7A2FD6`. Model: reuse `M01_Twin Void` (keep, add an infinity ring). Icon: reuse M01 icon.
- Base attack: Alternating shots: blue (pulls 8 studs together 20%) then red (blast 350% on the target), 1.1 s.
- Pip 1-2: Blue shot gathers enemies 20%; red shot hits for 350%.
- Pip 3-4: Every 10 s: an infinity bubble 12 studs, 4 s, slows enemies inside 60% (boss 40%).
- Pip 5-6: Red within 2 s of blue: purple blast 10 studs, 600%. Passive +20% damage.
- Pip 7: All earlier x1.5. Tap (45 s): beam down the lane, every enemy loses 4% max hp (boss 0.4%).
- Trigger summary: Nth (alternate), Cd, Tap.
- Co-op: the infinity bubble also slows 20% on the teammate lane (positive). Duel: the Tap adds +10% enemy speed on their lane 1.5 s (budget).
- VFX: windup = blue and red orbs orbit; hit = red detonation / blue suck-in; purple = violet ring; signature = a full-lane violet beam, camera shake.
- **Evo 1 "Hollow Orbit" (new look: orbs permanently orbit as a pair, ring of glyphs)**
  - Base: orbit pair fires both orbs together every 1.1 s: blue 200% pull and red 400% on the target.
  - Pip 3-4: Infinity bubble every 8 s, 6 s long, 70% slow (boss 50%), also +20% damage on enemies inside.
  - Pip 5-6: Every 12th hit: a 10-stud ground zone 4 s, 100%/s, enemies inside pulled slowly. Passive +25% damage.
  - Pip 7: All earlier x1.5. Tap (45 s): the beam first gathers the lane to 100%, then 6% max hp (boss 0.6%).
- **Evo 2 "Perfect Eye" (new look: white eyes on the die, six floating orbs)**
  - Base: three void bolts per attack: 200% each on 3 targets, 1.0 s.
  - Pip 3-4: Passive: all your dice cooldowns are 15% shorter; infinity bubble 8 s, 80% slow.
  - Pip 5-6: Zone every 10th hit, 12 studs, 6 s, 150%/s, slow 30%. Passive +30% damage.
  - Pip 7: All earlier x1.5. Tap (45 s): domain-like void: all enemies 4 s stunned (bosses slowed 50%), then 8% max hp (boss 0.8%). Duel: their lane +10% speed 1.5 s.

### SECRET

#### J-S1 Ruin Shrine (Secret) - EVOLVES (2 stages) - the most spectacular idea of the series
- Ref: the King of Curses' malevolent shrine (domain with endless Cleave and Dismantle slashes), his finger power-up (20 fingers), the fire arrow, and Heian-era dominance.
- Concept: a shrine of cuts. The die grows a finger each wave and eventually the world becomes the shrine.
- Palette: `#B01E1E` `#F4EBD9` `#0B0B10`. Model: NEW MODEL (start from the `L06_Shrine Gate` shape: torii-like gate, with a red-white sigil, and a skull-free altar). Icon: NEW ICON (torii gate with slash marks).
- Base attack: Multi-slash volley, 5 slashes: 3 enemies at 80% each, 1.2 s, bleed 25%/s 3 s.
- Pip 1-2: A slash volley hits 3 enemies for 80% and bleeds them 25%/s 3 s.
- Pip 3-4: Every 4th hit: a heavy cut for 8% of current hp (boss 2%).
- Pip 5-6: Every 12 s: a flame arrow on the strongest: 500%, burn 150%/s 5 s, 10-stud blast. Wave clear: +4% damage this match (cap +80%, stacks "fingers").
- Pip 7: All earlier x1.5. Tap (60 s): shrine opens for 8 s: lane-wide zone 150%/s, every enemy loses 4% max hp (boss 0.4%).
- Trigger summary: Nth, Cd, Clear (fingers), Tap. Fingers + domain.
- Co-op: the Tap also gives the teammate's dice +25% damage 8 s. Duel: the Tap sends no grunts; instead silences the opponent's highest die 3 s (budget) once per match.
- VFX: windup = red torii gate, lines of cuts across the screen; hit = three diagonal slash lines; arrow = a long red flame arrow; signature = a giant shrine outline over the board, a barrage of cuts.
- **Evo 1 "Full Fingers" (new look: ten red finger markers circle the gate)**
  - Base: volley of 7 slashes: 5 enemies at 90% each, 1.1 s, bleed 40%/s 3 s.
  - Pip 3-4: Every 3rd hit: heavy cut 10% of current hp (boss 2.5%). Kill: +10% speed 4 s.
  - Pip 5-6: Flame arrow every 10 s: 700%, burn 200%/s 5 s. Fingers cap +120%, +6% per wave clear.
  - Pip 7: All earlier x1.5. Tap (60 s): the shrine lasts 10 s, zone 200%/s, loses 5% max hp (boss 0.5%).
- **Evo 2 "King" (new look: four-armed silhouette, a full black-red shrine)**
  - Base: volley of 9 slashes across the entire lane: 6 targets at 100% each, 1.0 s, bleed 60%/s.
  - Pip 3-4: Every 2nd hit a heavy cut 12% current hp (boss 3%). Boss spawn: first slash hits it for 10% max.
  - Pip 5-6: Two flame arrows every 10 s: 800% each, burn 250%/s 5 s. Fingers +8% per wave clear, cap +160%.
  - Pip 7: All earlier x1.5. Tap (60 s): the shrine fills the world 12 s: 300%/s lane-wide, 6% max hp (boss 0.6%) at the start and the end.

---

## 3. Summary table (this world)

| Id | Name | Rarity | Reference (internal) | Trigger types | Model |
|---|---|---|---|---|---|
| J-C1 | Echo Fist | C | Divergent Fist (Yuji) | Nth, Crit | NEW MODEL |
| J-C2 | Hush Word | C | Cursed Speech (Toge) | Cd, Wave, Tap | NEW MODEL |
| J-C3 | Cloud Spear | C | Maki's cursed tools | Nth, Kill, Cd | NEW MODEL |
| J-C4 | Mend Spark | C | Reverse cursed technique | Cd, Leak, Tap | NEW MODEL |
| J-C5 | Nail Doll | C | Straw Doll (Nobara) | Nth, Kill, Tap | NEW MODEL |
| J-R1 | Blood Bow | R | Blood Manipulation (Choso, Kamo) | Nth/Cd, Kill, Tap | NEW MODEL |
| J-R2 | Dusk Curtain | R | Veil technique | Cd, Spawn, Wave, Tap | reuse M02_Dome Veil |
| J-R3 | Clap Swap | R | Boogie Woogie (Todo) | Merged, Cd, Crit, Tap | reuse M04_Trick Mask |
| J-R4 | Vow Coin | R | Binding vows | Cd, Wave, Tap | reuse E13_Curse Coin |
| J-E1 | Shadow Pack | E | Ten Shadows (Megumi) | Atk, Nth, Cd, KillA, Tap | NEW MODEL |
| J-E2 | Soul Mold | E | Idle Transfiguration (Mahito) | Nth, Cd, Kill, Tap | NEW MODEL |
| J-E3 | Black Spark | E | Black Flash | Crit, streak, Tap | reuse M05_Hex Cleaver |
| J-L1 | Prison Cube | L (evo 1) | Prison Realm | Cd, Spawn, Leak, Tap | reuse L01_Time Seal |
| J-L2 | Wheel Judge | L (evo 1) | Mahoraga adaptation | Hit, Leak, Nth, Tap | NEW MODEL |
| J-M1 | Twin Void | M (evo 2) | Limitless: Blue, Red, Purple | Nth, Cd, Tap | reuse M01_Twin Void |
| J-S1 | Ruin Shrine | S (evo 2) | Malevolent Shrine, 20 Fingers | Nth, Cd, Clear, Tap | NEW MODEL (L06 shape) |

Icons: NEW ICON for every die except the reuses listed (J-R4, J-E3, J-L1, J-M1 reuse the source icon with a new palette).

## 4. Existing dice: reused, moved, retired

| Existing | Action |
|---|---|
| E13 Curse Coin | Becomes J-R4 Vow Coin (moves Epic to Rare, new ability) |
| L01 Time Seal | Becomes J-L1 Prison Cube (stays Legendary; ability replaced: time stop -> seal) |
| L06 Shrine Gate | Retired as a die; its model shape is the base for J-S1 Ruin Shrine |
| L10 Dusk Prism | Retired (red/blue prism concept is covered by Twin Void); model free for other worlds |
| M01 Twin Void | Stays Mythic, reworked (J-M1) |
| M02 Dome Veil | Moves Mythic to Rare as J-R2 Dusk Curtain (ability replaced) |
| M03 Oath Chain | Retired from this world (binding vows are covered by Vow Coin); model free for other worlds |
| M04 Trick Mask | Moves Mythic to Rare as J-R3 Clap Swap |
| M05 Hex Cleaver | Moves Mythic to Epic as J-E3 Black Spark |

Net: 9 existing Cursed City dice mapped (7 reused/moved, 2 retired); 9 NEW MODEL dice (J-C1..C5, J-R1, J-E1, J-E2, J-L2) plus J-S1 (new model based on L06). Reuse counts for the global roster: J-R2, J-R3, J-R4, J-E3, J-L1, J-M1.

## 5. Research notes

Searches this session (Fandom wikis not fetched, summaries are my own):
- Cursed techniques overview and tier lists: https://otakucorner.app/guides/jujutsu-kaisen-cursed-techniques-explained/ ; https://animevault.co.uk/blog/jjk-cursed-techniques-ranked ; https://respawnguide.com/blog/jujutsu-kaisen-cursed-techniques-tier-list/ ; https://listofsuperpowers.com/works/jujutsu-kaisen/
- Series overview: https://en.wikipedia.org/wiki/Jujutsu_Kaisen ; Sukuna: https://en.wikipedia.org/wiki/Ryomen_Sukuna
- Technique list: https://jujutsu-kaisen.fandom.com/wiki/Cursed_Technique (may be unavailable).
Mapped ideas: Ten Shadows (summons that must be tamed), Idle Transfiguration (soul reshaping), Cursed Speech (command at a throat cost), Boogie Woogie (swap on clap), Blood Manipulation (piercing and convergence), Straw Doll (resonance), plus Limitless, Black Flash, Prison Realm, Mahoraga adaptation, Veil, binding vows, Malevolent Shrine and the finger mechanic from general knowledge of the series.

## 6. Owner decisions (ruled by default here, change as you like)

1. Twin Void keeps its current name (it is an original homage already); rename it only if you want all W4 names new.
2. Black Spark is a moved-down Mythic (M05); if you prefer it stronger, raise it to Legendary and make Wheel Judge Epic.
3. Prison Cube and Wheel Judge each have 1 evolution stage; Twin Void and Ruin Shrine 2 stages (as the default eligibility rule). Common, Rare and Epic have no evolutions.
4. Clap Swap's enemy-position swap on crit needs a small new engine effect [NEW ENGINE]; fallback is a pull of 6% instead.
5. Wheel Judge's per-leak adaptation needs the Leak hook to carry the enemy kind [NEW ENGINE]; fallback is a plain +20% damage for 20 s.
6. Duel: Mend Spark never restores lives in Duel; Ruin Shrine and Clap Swap pressure uses the standard budget.
7. Blood Bow may reuse the C05 Hunter Bow shape to save modelling work.
8. J-R4 Vow Coin's MP price is real in Solo and Co-op; the owner may swap the price for a speed penalty if MP economy testing says so.
9. Mai (Construction) was cut for space; "Forged Round" (free basic dice on empty cells) is the reserve Rare if one of the four drops out.
