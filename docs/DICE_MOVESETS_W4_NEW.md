# World 4 new movesets: C16, C17, C18, C19, C20, R13, R14, R15, R16, E10, E12, L08, S02

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

Status: IMPLEMENTED 2026-12-16 (see section 9 for the deviations; section 1a is the E11 / L07 redesign). Original status: DESIGN ONLY. No `src` edits were made; every Lua block below is paste-ready for `src/shared/Movesets/<Rarity>.luau` but has NOT been run through `Moveset.Validate()` or any spec. Written under the owner's 2026-12-16 authorisation to invent missing movesets from research of the related anime. Anime names appear only in this design note (internal); every player line and move name is an original homage and says "shards", never "tablets".

Format and vocabulary: [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md) (pip 3 / 5 / 7 tiers, `capstone`, effects), [MOVESET_FRAMEWORK.md](MOVESET_FRAMEWORK.md) section 13 and the sibling note [DICE_MOVESETS_W1_NEW.md](DICE_MOVESETS_W1_NEW.md) (balance method, primitives N1 / N2 / N3, which this note reuses). Dice stats: `src/server/Config/Dice.luau`. World draft (abilities as first imagined): [DICE_V3_W4_JujutsuKaisen.md](_archive/DICE_V3_W4_JujutsuKaisen.md). Icons: `Assets/UI/icons/dice/_v2/<Id>_<Name>.png` (all 13 viewed).

---

## 1. Which W4 dice have real movesets (confirmed from `src/shared/Movesets/*.luau`)

World 4 has 16 dice. Real entries: **E11 Soulmold, L07 Sealcube, M04 Twin Void** (3 of 16). `Secret.luau` is empty. The 13 requested dice have NO entry and run the generic `PipTiers` placeholder (+6/+8/+10% rows).

| Rarity | Missing (this task) | Has an entry |
|---|---|---|
| Common | C16 Echo Fist, C17 Hushword, C18 Glaive, C19 Mender, C20 Poppet | none (all five are W4) |
| Rare | R13 Hemobow, R14 Duskveil, R15 Clapswap, R16 Vowcoin | none |
| Epic | E10 Shadowpack, E12 Black Spark | E11 Soulmold |
| Legendary | L08 Arbiter | L07 Sealcube |
| Mythic | none | M04 Twin Void |
| Secret | S02 Ruinshrine | none |

Wrong or mismatched entries on W4 dice (not fixed, no src edits):

| Die | What runs now | Why it is wrong | Suggested next batch |
|---|---|---|---|
| **E11 Soulmold** | the "Soul Scythe" entry (`Epic.luau` 125-177): `souls` meter, sweep pierce, reap kills, feast, harvest Tap | a reaping die; Soulmold is the palm-touch / reshape die (percent-health palm, morph into a neighbour, execute). Only the core `pctHit` fits | rewrite around `Morph` (copy a neighbour for 6 s), `PctCur`, `Exec`; do not use `souls` |
| **L07 Sealcube** | the "Time Seal" entry (`Legendary.luau` 8-56): boss-spawn freeze + seal, `Pull` stutter, panic freeze, Time Stop Tap with haste | clock theme and Config `rift` description; the die is a sealing cube. Seal and freeze rows fit, `stutter`, `flow` and "Time Stop" do not (the Config description still says Time Rift) | keep `seal`/`panic`, replace `stutter` with a cube-lattice hold, rename `stop` to a "Sealed Realm" Tap, rewrite the Config `rift` field |
| M04 Twin Void | gather (blue), red 500%, purple blast, focus passive, rift Evo, collapse Tap | fits (orbs, purple payoff). Only the Evo 2 zone is generic | none |

### 1a. The two mismatched entries, redesigned (2026-12-16, written before the code)

E11 and L07 ran another die's kit (Soul Scythe, Time Seal). Both are replaced; the Config core (`pctHit` for E11, `rift` for L07) is unchanged.

**E11 Soulmold (Epic, palm-touch and reshape).** Icon: a green pocked stone with a stitched seam and a purple spiral. It reshapes flesh: percent health cuts, a mark, then an unmaking.

| Row | Pip | Trigger | Effect |
|---|---|---|---|
| touch | 3 | every 6th hit | cut 4% of current health (boss 1%), target takes +12% damage 4s (the mark, `Weakened`) |
| stitch | 3 | kill | this die +25% damage 4s |
| unmake | 5 | hit on a `Weakened` target | unmake it under 10% health (boss 2%) |
| graft | 5 | passive | +10% damage |
| remold (Tap, pick an enemy, 40s) | 7 | Tap | pick takes +25% 6s, 300% damage, unmade under 20% health (boss 6%); capstone scale on dmg, pct, dur |

**L07 Sealcube (Legendary, a sealing cube).** Icon: a blue lattice cube with a chain and a padlock. No clocks: it locks enemies in place; the Config sealing field stays.

| Row | Pip | Trigger | Effect |
|---|---|---|---|
| seal | 3 | boss spawn | boss slowed 40% (never frozen) 3s and its abilities sealed 6s |
| lattice | 3 | every 8th hit | freeze the target 1.5s, a boss slowed 20% |
| panic | 5 | life lost (30s cd) | lock all enemies 2s, bosses slowed 30% |
| chain | 5 | passive | +15% attack speed |
| realm (Tap, 45s) | 7 | Tap | freeze all 3s (boss slowed 50%), all dice +40% speed 4s; Evo 1 also pulls everything back 10%; Evo 2 also resets every timer and silences the opponent 2s in a Duel |

---

## 2. Research (internal; sources)

Fandom wikis return HTTP 402 to automated fetches (checked), so the mechanics below come from search summaries of fan explainers plus the links already recorded in section 5 of [DICE_V3_W4_JujutsuKaisen.md](_archive/DICE_V3_W4_JujutsuKaisen.md) (which this session did NOT re-fetch). Explainers disagree on small facts; only the broad idea of each ability was used. Nothing was copied word for word.

| Die | What the source shows | Mechanic taken | Sources |
|---|---|---|---|
| C16 Echo Fist | A strike whose force lands a beat late; the consecutive-perfect-hit "black flash" lineage; fist-fighter with no tool. | a delayed second hit, echoes on consecutive hits | [JJK characters](https://en.wikipedia.org/wiki/List_of_Jujutsu_Kaisen_characters), [Black Flash explainer](https://www.pinkvilla.com/entertainment/anime/jujutsu-kaisen-what-is-a-binding-vow-heres-how-they-work-1311186) (same page also covers vows) |
| C17 Hushword | Spoken commands that compel; stronger commands cost the user's throat (coughing blood, throat spray). | a ring shout, a self-slowdown cost, commands on fast enemies | [Cursed Speech explained](https://fandomwire.com/jujutsu-kaisen-what-is-toge-inumakis-cursed-speech-ability-powers-and-weaknesses-explained/), [throat drawbacks](https://sportskeeda.com/anime/jujutsu-kaisen-why-toge-inumaki-cough-blood-his-cursed-technique-drawbacks-explained) |
| C18 Glaive | Reach weapons and raw strength, no special technique. | pierce along the lane, kill momentum, a spin | [JJK characters](https://en.wikipedia.org/wiki/List_of_Jujutsu_Kaisen_characters) |
| C19 Mender | Healing with reversed energy; patching allies; a medic. | neighbour speed patches, pain turned into team power, a timer reset | [JJK characters](https://en.wikipedia.org/wiki/List_of_Jujutsu_Kaisen_characters), [technique overview](https://otakucorner.app/guides/jujutsu-kaisen-cursed-techniques-explained/) |
| C20 Poppet | Hammer, nails, straw doll; damage dealt to the doll echoes onto the target; nails can be detonated. | a curse that returns stored damage, spreads on a kill | [Nobara's technique](https://sportskeeda.com/anime/jujutsu-kaisen-how-did-nobara-injure-mahito-her-cursed-technique-explained) |
| R13 Hemobow | Blood as weapon: thin piercing blood shots, convergence, blood armour; lethal because of bleeding. | pierce + bleed, a charged shot, blood pool | [technique overview](https://animevault.co.uk/blog/jjk-cursed-techniques-ranked) |
| R14 Duskveil | A dark curtain dropped over an area; what is inside is hidden and held. | stacked ground zones, boss mark, a lane-wide Tap | [technique overview](https://otakucorner.app/guides/jujutsu-kaisen-cursed-techniques-explained/) |
| R15 Clapswap | One clap swaps the places of two things; fighters use it to reposition allies and break guard. | swap the die's cell, rotate a row, swap two picked cells | [Todo and the clap](https://www.distractify.com/p/what-happened-to-todo-jjk) |
| R16 Vowcoin | Binding vows: sacrifice or restriction in exchange for power; the contract is the cost. | pay-for-power rows (slow now, hit hard later; MP for a team boost) | [Binding vows](https://www.pinkvilla.com/entertainment/anime/jujutsu-kaisen-what-is-a-binding-vow-heres-how-they-work-1311186), [Sukuna's vow](https://sportskeeda.com/anime/what-binding-vow-jujutsu-kaisen-sukuna-s-vow-yuji-explained) |
| E10 Shadowpack | Beasts summoned from shadow: paired hounds, a flying beast, a toad that grabs, a water elephant; each new beast must be won. | hounds that build speed, toad pull-and-stun, bird dive, flood | [shikigami ranked](https://www.cbr.com/jujutsu-kaisen-megumi-fushiguro-shikigami-ranked-by-strength/), [Ten Shadows explained](https://beebom.com/jujutsu-kaisen-megumi-ten-shadows-technique-explained/amp/) |
| E12 Black Spark | A perfectly timed hit warps space and multiplies output; consecutive ones chain into a zone of improved output. | chance flash, a second flash within a window, speed stacks | [JJK Black Flash overview](https://www.pinkvilla.com/entertainment/anime/jujutsu-kaisen-what-is-a-binding-vow-heres-how-they-work-1311186), [technique overview](https://animevault.co.uk/blog/jjk-cursed-techniques-ranked) |
| L08 Arbiter | A general whose wheel turns when an attack is analysed; after that the same attack no longer works. | per-kind adaptation meters, a turn shot, a Tap that maxes them | [Mahoraga powers](https://beebom.com/mahoraga-jujutsu-kaisen-powers-abilities-explained/amp/), [Mahoraga wiki page (search hit)](https://jujutsu-kaisen.fandom.com/wiki/Eight-Handled_Sword_Divergent_Sila_Divine_General_Mahoraga) |
| S02 Ruinshrine | A king of cuts: endless slashes in a shrine of his own, a fire arrow, power returned finger by finger. | slash volley + bleed, percent cut, fingers meter, fire arrow, shrine Tap | [Sukuna](https://en.wikipedia.org/wiki/Ryomen_Sukuna), [technique overview](https://respawnguide.com/blog/jujutsu-kaisen-cursed-techniques-tier-list/) |

Caveats: the Fandom pages for Cursed Speech, Straw Doll, Blood Manipulation and Ten Shadows could not be read; Rabbit Escape / toad abilities are thinly covered in the search results, so the toad and bird here are my own invention built on "grabs" and "flies".

---

## 3. Balance method

Same as [W1](DICE_MOVESETS_W1_NEW.md) section 3: **EDPS multiple** = expected damage per attack of the whole kit as a multiple of the anchor (`base x shots x rate` of the die at pip 1-2), ignoring crit and Power Ups. `EDPS = (1 + sum over moves of [mul x targets x procs-per-attack]) x (1 + passive dmg) x (1 + passive spd)`. Assumptions: 1 attack per second, 0.3 own kills per attack, 2.5 enemies inside any 8-stud blast (1.5 others), a Zone ticks for `dps x secs x 2.5` per placement, a bleed refreshes (one dot per move id, `FX.Bleed` keys by move), team buffs and control are NOT counted (listed as "team value").

**Anchor-neutral cores.** Dice whose pip 1-2 text hits more than one enemy or adds a second hit are NOT given a bigger anchor: their Config `base` is lowered so `base x core multiple` equals the rarity anchor (150 Common, 500-620 Rare, 2800-3950 Epic, 15000-25500 Legendary, 30000 Secret). EDPS below is therefore "1.00 at pip 1-2" and the extras are scaled to the anchor. Support and control dice sit 20-30% under the pure-damage budget (same rule as W1).

Budgets (computed the same way from the existing entries: C14/C15 Common about 1.5 / 2.0 / 3.0, R04/R06 Rare about 1.9 / 2.5 / 4.5, E04/E07 Epic about 2.0 / 3.0 / 5, L04/L07 Legendary about 1.7 / 2.4 / 4, S03 W1 deliberately low):

| Die | Pip 1-2 | Pip 3 | Pip 5 | Pip 7 | Pip-7 budget | Team value (not in EDPS) |
|---|---|---|---|---|---|---|
| C16 Echo Fist | 1.00 | 1.45 | 1.98 | 2.8 | 3.0 | none |
| C17 Hushword | 1.00 | 1.34 | 1.54 | 2.3 | 3.0 (control -25%) | stuns Runners (35%), Tap stun all 2 s, costs the board 15-25% speed for 2-5 s |
| C18 Glaive | 1.00 | 1.42 | 1.86 | 2.65 | 3.0 | none |
| C19 Mender | 0.80 | 0.80 | 0.80 | 0.85 | support | neighbour +25% speed about 50% uptime, +25% team dmg 10 s on a life loss, 1 life per 10 waves, Tap Reset |
| C20 Poppet | 1.00 | 1.43 | 1.87 | 2.45 | 3.0 | whole board +14% on the cursed front enemy, Tap +5% board dmg average |
| R13 Hemobow | 1.00 | 1.50 | 2.0 | 3.1 | 4.5 | none (bleed is slow: first hit after the beam is low) |
| R14 Duskveil | 1.00 | 1.30 | 1.50 | 2.3 | 4.5 (control -30%) | +15% dmg taken 5 s every 20 s, boss mark, lane slow |
| R15 Clapswap | 1.00 | 1.02 | 1.20 | 1.5 | support | neighbours +10% dmg, swaps push +25-50% to chosen dice |
| R16 Vowcoin | 1.00 | 1.75 | 1.90 | 2.6 | 4.5 | pays MP / board slow for +20% board dmg 30 s |
| E10 Shadowpack | 1.00 | 1.60 | 2.40 | 3.6 | 5.0 | strongest enemy pulled and stunned, Tap lane slow 40% |
| E12 Black Spark | 1.00 | 1.59 | 2.10 | 3.1 | 5.0 | none |
| L08 Arbiter | 1.00 | 1.90 | 2.30 | 3.0 | 4.0 | +20% team dmg 12 s on a life loss |
| S02 Ruinshrine | 1.00 | 1.90 | 3.15 | 5.4 | 5.5 (pure damage Secret) | none, the one W4 die that scales with waves cleared |

Reading it: C19 and R15 sit far under on purpose; S02, R13 and L08 sit at the top edge of their budgets, tune those first in `tools/sim`. E10 pip 5 is the next highest (2.40 vs 2.15-2.45 Epic).

---

## 4. Engine primitives (keep minimal)

**Reused from W1** (not re-added): N1 `Weak.bossMul` (R14 Duskveil uses it for the lane-wide mark). N2 and N3 are not used here.

**New: none required.** Every move below uses vocabulary that already exists (`docs/MOVESET_AUTHORING.md`, checked against `Rules/Moveset.luau` and `Rules/MovesetFx.luau`: `Repeat`, `Curse`, `Bleed`, `Zone`, `Swap`, `Rotate`, `Recoil`, `Reset`, `Haste`, `Emp`, `Life`, `MP`, `PctCur`, `Charge`, `after =`, `chance`, `streak`, `kinds`).

One **optional** primitive, listed separately and namespaced:

| # | Primitive | Where | Why | Fallback if refused |
|---|---|---|---|---|
| W4-N1 | `MP` effect aborts the rest of the move when `TryChange` fails (cost negative = pay) | `FX.MP` (return false) and `Moveset.run` | R16 Vowcoin's tithe and forfeit pay MP; today `FX.MP` ignores the failure (`Economy.TryChange` returns `false, "Insufficient"`) and the following effects still run, so a player with 0 MP gets the boost free | replace both MP payments by a `Recoil` of the same fiction (`amount` 0.15, `secs` 20); the die keeps its identity, the price is board speed instead of MP |

Verify-in-spec assumptions (existing behaviour I rely on, not new code): (a) `Pierce` and `Dmg` fill `victims` so a following `Bleed to = "victims"` / `Stun to = "victims"` works (R13, E10); (b) `Cd` moves run with no shot target, so any `Cd` move uses only target-free shapes (`Strong`, `Rand`, `All`, `Front`, `Zone` effect, `Stun to = "front"`) and `Pierce` / `Dmg Zone` / `Dmg Behind` live on `Nth` / `Hit` triggers (as W1 did); (c) `Dmg Front` with `count > 1` picks a fresh front each time and so hits the same enemy (C16); (d) two moves on the same `Hit` run in list order and `after = { id, within }` sees a move that fired in the same tick (E12 `flash` then `rush` then `deep`); (e) `Haste who = "Self"` needs `stacks` (it reads `e.stacks`); (f) capstone `scale` multiplies `mul`, `secs`, `radius`, `count`, `amount` (tag `buff`) and `every` as W1 assumes, and does NOT multiply `perMul`, `store`, `frac` unless its key is listed; (g) `PctCur` is checked against hp scaling (the cap `Config` uses for E11 `pctHit.cap` is not on the effect; S02 `cleave` uses `pct = 0.04` on purpose so no cap is needed, re-check with the sim); (h) `Reset` also re-arms `nextAt` timers and every Cd move of every die, so it also fires Tap-less Cd moves only (never a Tap); (i) `Emp who = "Trig"` resolves to the picked cells of a `pick = "Cells"` Tap (Clapswap; fallback `who = "Rand", n = 2`); (j) `Haste` boons on other dice use the strongest-wins rule (Mender and Clapswap overlap); (k) `Recoil` slows EVERY die of the seat, not only the caster (the cost is board-wide by design, kept small).

Config patches needed (data only, `src/server/Config/Dice.luau`), the core rows. Every `description` must equal the generated pip 1-2 row (`piptext.spec`).

| Die | Patch |
|---|---|
| C16 | `base = 120`; description "Punch, then an echo punch for 25% damage 0.35 s later." (move `echo`, pip 1) |
| C17 | `base = 115`; description "Shout ring: enemies within 6 studs of the target take 20%." (move `ring`, pip 1) |
| C18 | `base = 110`, add `cascade = { front = 1, second = 0.3, third = 0.15 }`; description "Thrust hits the front enemy and 2 behind for 100%, 30%, 15%." |
| C19 | `base = 120` (the printed 80%); description "Green spark at the front enemy." |
| C20 | `base = 150` unchanged; description "Nail at the front enemy." |
| R13 | `base = 280`; description "Beam pierces 3 enemies behind for 30%, all bleed 10%/s for 3s." (move `beam`, pip 1) |
| R14 | `base = 250`; description "Curtain zone: 8 studs, 3s, 40%/s, slow 15%, every 3s." (move `drop`, pip 1) |
| R15 | `base = 340`; description "Clap hits the target and the next enemy for 70%." (move `clap`, pip 1) |
| R16 | `base = 700, rate = 0.80`; description "Heavy coin: 40% more damage, 20% slower." |
| E10 | `base = 2600`; description "Two hounds bite alternately; each bite gives 4% speed for 4s, up to 3." (move `bite`, pip 1) |
| E12 | `base = 2000`; description "Hits have a 20% chance of a flash for +200% damage." (move `flash`, pip 1) |
| L08 | `base = 22000`; description "Hits teach it: +3% damage per hit on a kind, up to +30%." (moves `learnG` / `learnB` / `learnK`, pip 1) |
| S02 | `base = 13000`; description "Slash volley: the target and 2 behind, 50%, all bleed 15%/s for 3s." (move `volley`, pip 1) |

---

## 5. The dice

Notation: tiers follow the engine (pip 1-2 core, 3-4 `pip3`, 5-6 `pip5`, 7 `capstone`). `Evo` rows carry `evo = 1 | 2`. Player lines are at most 14 words, original names, only the generic words "curse" / "vow" (not names). Beat markers are `"<DieId>.<move id>"` (framework section 12). The only new art references are the die icons (all 13 are existing `_v2` files; the die model and VFX colours below follow them).

### 5.1 C16 Echo Fist (Common, base 120, rate 1.0)

- Read: bone-white brass knuckles over a grey ghost copy, black outline, no accent colour. Theme: every punch has a late twin. Mechanic kept for this die only: the delayed second hit (`Repeat`) and echo volleys. No status, no board effect.
- Role: single-target cleanup that likes a lone front enemy.
- Synergies: Poppet (a curse is applied by the first hit, echoes land inside the window), Blood or Glaive kills (kill haste), any crit source.
- Weaknesses: a spread-out lane resets the streak; no AoE; echoes never trigger other moves.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | echo (pip 1) | every hit | late second hit on the target | 25% |
| 3 | ghost | every 4th hit | echo also hits the enemy behind | 90% |
| 3 | drum | 3rd hit in a row on one enemy | 3 fast echoes on the front enemy | 30% each |
| 5 | afterglow | Kill | this die attacks faster | +25% 2.5s, stacks 1 |
| 5 | weight | passive | +damage | 15% |
| 7 | scale | all earlier | +damage | x1.5 |
| 7 | chorus | every 8th hit | 5 echoes on the front enemy | 50% each |

```lua
C16 = {
	moves = {
		{ id = "echo", pip = 1, on = "Hit", effects = { { fx = "Repeat", mul = 0.25 } } },
		{ id = "ghost", pip = 3, on = "Nth", every = 4, effects = { { fx = "Dmg", shape = "Behind", count = 1, mul = 0.9 } } },
		{ id = "drum", pip = 3, on = "Hit", streak = 3, effects = { { fx = "Dmg", shape = "Front", count = 3, mul = 0.3 } } },
		{ id = "afterglow", pip = 5, on = "Kill", effects = { { fx = "Haste", who = "Self", add = 0.25, secs = 2.5, stacks = 1 } } },
		{ id = "weight", pip = 5, on = "Passive", dmg = 0.15 },
	},
	capstone = {
		scale = { dmg = 1.5 },
		moves = {
			{ id = "chorus", on = "Nth", every = 8, effects = { { fx = "Dmg", shape = "Front", count = 5, mul = 0.5 } } },
		},
	},
},
```

Player lines: pip 1 (Config line above). Pip 3 "Every 4th hit: the echo also hits the enemy behind for 90%." / "3rd hit in a row: 3 fast echoes for 30%." Pip 5 "On kill: +25% attack speed for 2.5s." / "Passive: +15% damage." Pip 7 "All earlier effects: +50% damage." / "Every 8th hit: 5 echoes of 50% on the front enemy."

Evo: none (Common).

Beats: attack `C16.windup` (fist cocks back, orange rim on the knuckles), `C16.punch` (white ring), `C16.echo` (smaller pale ring 0.35 s later, ghost copy of the knuckles flashes); ability `C16.ghost` (second pale knuckle strikes the enemy behind), `C16.drum` (three fast thumps, number pops), `C16.afterglow` (soft white pulse + speed chevron 2.5 s), `C16.weight` (none, static), `C16.chorus` (five ghost knuckles in a fan, 0.4 s).

### 5.2 C17 Hushword (Common, base 115, rate 1.0)

- Read: white megaphone with a violet rim and three violet spikes in its bell, three white sound arcs. Theme: a command that stops the lane, with a sore throat as the price. Unique cost on W4: `Recoil` (the whole board is a little slower after a shout).
- Role: control and wave cleanup near the fast enemies; the weakest raw damage of the five Commons.
- Synergies: Glaive and Echo Fist (stunned enemies stay in the line), Duskveil (zones tick while held), Mender (the speed patch offsets the cost).
- Weaknesses: every shout slows all your dice; stuns skip bosses (boss gets a 30% slow); nothing for a lone Brute.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | ring (pip 1) | every hit | shout ring splashes the target's neighbours | 20%, 6 studs |
| 3 | shout | every 8s | stun the front enemy, boss slowed; all dice slower for a moment | 1.5s, boss -30% 2s, cost -15% 2s |
| 3 | reverb | every 4th hit | echo burst around the target | 90%, 6 studs |
| 5 | heel | hit on a Runner (35% chance) | stun it | 1s |
| 5 | crescendo | passive | +damage | 15% |
| 7 | scale | all earlier | +damage, +duration, +radius | x1.5, x1.25, x1.25 |
| 7 | bellow | Tap, 40s cd, auto at 6 enemies or a boss | hit all, stun all, board slower | 300%, 2s, cost -25% 5s |

```lua
C17 = {
	moves = {
		{ id = "ring", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.2 } } },
		{
			id = "shout",
			pip = 3,
			on = "Cd",
			every = 8,
			effects = {
				{ fx = "Stun", to = "front", secs = 1.5 },
				{ fx = "Slow", to = "front", amount = 0.3, secs = 2 },
				{ fx = "Recoil", amount = 0.15, secs = 2 },
			},
		},
		{ id = "reverb", pip = 3, on = "Nth", every = 4, effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.9 } } },
		{ id = "heel", pip = 5, on = "Hit", kinds = { Runner = true }, chance = 0.35, effects = { { fx = "Stun", secs = 1 } } },
		{ id = "crescendo", pip = 5, on = "Passive", dmg = 0.15 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
		moves = {
			{
				id = "bellow",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 3 },
					{ fx = "Stun", to = "all", secs = 2 },
					{ fx = "Recoil", amount = 0.25, secs = 5 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 8s: stun the front enemy 1.5s, all your dice 15% slower 2s." / "Every 4th hit: burst for 90% around the target, 6 studs." Pip 5 "Hits on Runners (35% chance): stun 1s." / "Passive: +15% damage." Pip 7 "All earlier effects: +50% damage, +25% duration and radius." / "Tap (40s cd): hit all for 300%, stun all 2s, dice 25% slower 5s." Boss line: "Bosses are slowed 30% instead of stunned."

Evo: none.

Beats: attack `C17.windup` (bell opens, floor rune flickers), `C17.ring` (two lilac rings from the bell), `C17.impact` (soft pulse on the target); ability `C17.shout` (spike flare in the bell, lilac wave along the lane, stun stars over the target), `C17.reverb` (single wide ring), `C17.heel` (small "hush" glyph over a Runner), `C17.crescendo` (none), `C17.bellow` (full-lane wave with glyph sparks, the die dims 5 s for the cost).

### 5.3 C18 Glaive (Common, base 110, cascade 1 / 0.3 / 0.15, rate 1.0)

- Read: grey spear with a green wrap, a white cloud tail. Theme: plain reach and momentum: nothing magical, every effect is a longer line or a faster die.
- Role: lane-line damage; best with a Brute behind the front.
- Synergies: Echo Fist, Poppet (both reward a lone front, the spear thins the rest), Hushword (held enemies stay in line).
- Weaknesses: needs a queue (extras need enemies behind); no status; spin is on a 12-hit counter.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | thrust hits the front and 2 behind | 100%, 30%, 15% |
| 3 | throw | every 5th hit | long throw pierces 5 enemies behind | 70% |
| 5 | momentum | Kill | this die +damage | +35% 2.5s |
| 5 | brutebane | passive | +damage vs Brutes | 25% |
| 7 | scale | all earlier | +damage, +targets | x1.5, x1.5 |
| 7 | spin | every 12th hit | spin around the target | 240%, 10 studs, includes the target |

```lua
C18 = {
	moves = {
		{ id = "throw", pip = 3, on = "Nth", every = 5, effects = { { fx = "Pierce", count = 5, mul = 0.7 } } },
		{ id = "momentum", pip = 5, on = "Kill", effects = { { fx = "Emp", who = "Self", add = 0.35, secs = 2.5 } } },
		{ id = "brutebane", pip = 5, on = "Passive", vs = { Brute = 0.25 } },
	},
	capstone = {
		scale = { dmg = 1.5, count = 1.5, radius = 1.25 },
		moves = {
			{ id = "spin", on = "Nth", every = 12, effects = { { fx = "Dmg", shape = "Zone", radius = 10, mul = 2.4, self = true } } },
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 5th hit: pierce 5 enemies behind for 70%." Pip 5 "On kill: +35% damage for 2.5s." / "Passive: +25% damage against Brutes." Pip 7 "All earlier effects: +50% damage, +50% targets." / "Every 12th hit: spin for 240% within 10 studs."

Evo: none.

Beats: attack `C18.windup` (spear pulled back, green cloth trails), `C18.thrust` (white line through three enemies), `C18.impact` (small chips); ability `C18.throw` (long streak down the lane), `C18.momentum` (green flare, speed lines 2.5 s), `C18.brutebane` (none), `C18.spin` (full ring with trails, cloud puff).

### 5.4 C19 Mender (Common, base 120, rate 1.0)

- Read: a mint-green stone plus with two white sparkles, dark green outline. Theme: support, not damage. It patches neighbours, turns a lost life into board power, restores a life now and then, and can rewind everyone's timers. Distinct from Carapax (Legendary, W1): its life is a once-per-ten-waves heal, not a reaction.
- Role: support slot; the only Common that gives teammates a Tap (via Reset).
- Synergies: any Cd-heavy die (Duskveil, Shadowpack, Hushword), Vowcoin (its price), Clapswap.
- Weaknesses: 80% printed damage and no growth in its own damage; Reset only helps Cd moves; one life per 10 clears.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | green spark | 80% (base 120) |
| 3 | patch | every 8s | neighbour dice faster | +25% 4s |
| 3 | reverse | life lost (20s cd) | every die stronger | +25% 10s |
| 5 | mend | every 10th wave clear | restore a life | 1, max 2 per match |
| 5 | warm | passive | neighbours +damage | 12% |
| 7 | scale | all earlier | +buffs, +duration | x1.5, x1.25 |
| 7 | reversal | Tap, 60s cd, auto at 8 enemies | all timers fire now, all dice stronger | +20% 4s, teammate +20% 4s |

```lua
C19 = {
	moves = {
		{ id = "patch", pip = 3, on = "Cd", every = 8, effects = { { fx = "Haste", who = "Nei", add = 0.25, secs = 4 } } },
		{ id = "reverse", pip = 3, on = "Leak", cooldown = 20, effects = { { fx = "Emp", who = "All", add = 0.25, secs = 10 } } },
		{ id = "mend", pip = 5, on = "Clear", every = 10, effects = { { fx = "Life", n = 1, cap = 2 } } },
		{ id = "warm", pip = 5, on = "Passive", who = "Nei", dmg = 0.12 },
	},
	capstone = {
		scale = { buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "reversal",
				on = "Tap",
				cooldown = 60,
				auto = { enemies = 8 },
				effects = {
					{ fx = "Reset", who = "All" },
					{ fx = "Emp", who = "All", add = 0.2, secs = 4 },
					{ fx = "Emp", who = "Mate", add = 0.2, secs = 4 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 8s: neighbour dice +25% attack speed for 4s." / "Life lost (20s cd): all dice +25% damage 10s." Pip 5 "Every 10th wave clear: restore 1 life, max 2." / "Passive: neighbours +12% damage." Pip 7 "All earlier effects: +50% strength, +25% duration." / "Tap (60s cd): all timers fire now, all dice +20% damage 4s."

Evo: none.

Beats: attack `C19.windup` (green motes gather), `C19.spark` (green bolt), `C19.impact` (soft green ring); ability `C19.patch` (green plus pulses on the four neighbours), `C19.reverse` (green wave across the board), `C19.mend` (heart-shaped glow at the life counter), `C19.warm` (none), `C19.reversal` (wave across the whole board, every die flashes once, timer rings reset).

### 5.5 C20 Poppet (Common, base 150, rate 1.0)

- Read: iron nail and white claw-hammer over a straw doll bound with a crimson cord. Theme: a curse that pays back. Only Common that uses `Curse` (the crimson cord is the store). Distinct from W1: nothing in W1 stores damage.
- Role: a damage amplifier on the front enemy; weak alone, strong with a board.
- Synergies: Echo Fist (many small hits inside the curse window), Hemobow (bleed ticks count as taken damage), every die on the lane; Duskveil (Weak does not stack with Curse, the two multiply).
- Weaknesses: curse is single-target until pip 5; store only pays when the curse ends alive; a boss with a long hp bar returns little.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice field) | every hit | nail on the front enemy | 100% |
| 3 | curse | every 4th hit | the target takes more damage and echoes it back when the curse ends | +5% 4s, 15% stored |
| 3 | hammer | every 6th hit | hammer blow | 150% |
| 5 | spread | Kill | chain 2 nearest enemies and curse them | 40%, +5% 4s, 15% stored |
| 5 | tense | passive | +damage | 10% |
| 7 | scale | all earlier | +damage, +curse strength, +duration | x1.5, x1.5, x1.25 |
| 7 | rain | Tap, 40s cd, auto at 6 enemies or a boss | curse every enemy | +10% 6s, 25% stored |

```lua
C20 = {
	moves = {
		{ id = "curse", pip = 3, on = "Nth", every = 4, effects = { { fx = "Curse", amount = 0.05, secs = 4, stacks = 1, store = 0.15 } } },
		{ id = "hammer", pip = 3, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Target", mul = 1.5 } } },
		{
			id = "spread",
			pip = 5,
			on = "Kill",
			effects = {
				{ fx = "Dmg", shape = "Chain", count = 2, mul = 0.4 },
				{ fx = "Curse", to = "victims", amount = 0.05, secs = 4, stacks = 1, store = 0.15 },
			},
		},
		{ id = "tense", pip = 5, on = "Passive", dmg = 0.1 },
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "rain",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Curse", to = "all", amount = 0.1, secs = 6, stacks = 1, store = 0.25 } },
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 4th hit: curse 4s, +5% damage taken, 15% echoed when it ends." / "Every 6th hit: hammer blow for 150%." Pip 5 "On kill: chain 2 enemies for 40% and curse them." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage and curse strength." / "Tap (40s cd): curse all, +10% damage taken 6s, 25% echoed."

Evo: none.

Beats: attack `C20.windup` (small hammer swing), `C20.nail` (iron nail bolt), `C20.impact` (nail sticks and glows red); ability `C20.curse` (doll glyph over the enemy, crimson cord line to the die), `C20.hammer` (big swing, nail rattles), `C20.spread` (two nails fly from the corpse to the next two), `C20.tense` (none), `C20.rain` (nails fall across the lane, every enemy shows a doll glyph), `C20.echo` (the curse ends: nail vibrates, number repeats).

### 5.6 R13 Hemobow (Rare, base 280, rate 1.0)

- Read: crimson lacquer bow, ivory tips, a red string, a blood drop. Theme: every beam is a bleed; kills leave a pool. The only W4 die that stacks two bleed sources (the `FX.Bleed` dot is keyed by move id, so the beam's 10%/s and the charged shot's 40%/s add together).
- Role: attrition damage in a crowd; low burst against a lone boss.
- Synergies: Poppet (bleed ticks are damage taken), Ruinshrine (bleeds do not double: different move keys, so they do add), Duskveil (slow keeps enemies in the pool), Glaive (fills the line).
- Weaknesses: needs enemies behind the target; a pool only appears on this die's own kill; Tap burst is on a 40 s clock.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | beam (pip 1) | every hit | pierce 3 enemies behind; all bleed | 30%; 10%/s 3s |
| 3 | charge | every 10th hit | charged shot: hits the target, 3 behind, strong bleed | 400%, 200%; 40%/s 4s |
| 5 | pool | Kill | blood pool where it died | 8 studs, 3s, 25%/s, slow 15% |
| 5 | thicken | passive | +damage | 10% |
| 7 | scale | all earlier | +damage, +duration | x1.5, x1.25 |
| 7 | comet | Tap, 40s cd, auto at 6 enemies or a boss | strongest takes a meteor, all take a hit, all bleed | 800%, 120%, 120%/s 5s |

```lua
R13 = {
	moves = {
		{
			id = "beam",
			pip = 1,
			on = "Hit",
			effects = {
				{ fx = "Bleed", dps = 0.1, secs = 3 },
				{ fx = "Pierce", count = 3, mul = 0.3 },
				{ fx = "Bleed", to = "victims", dps = 0.1, secs = 3 },
			},
		},
		{
			id = "charge",
			pip = 3,
			on = "Nth",
			every = 10,
			effects = {
				{ fx = "Dmg", shape = "Target", mul = 4 },
				{ fx = "Pierce", count = 3, mul = 2 },
				{ fx = "Bleed", to = "victims", dps = 0.4, secs = 4 },
			},
		},
		{ id = "pool", pip = 5, on = "Kill", effects = { { fx = "Zone", at = "Target", radius = 8, secs = 3, dps = 0.25, slow = 0.15 } } },
		{ id = "thicken", pip = 5, on = "Passive", dmg = 0.1 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "comet",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 8 },
					{ fx = "Dmg", shape = "All", mul = 1.2 },
					{ fx = "Bleed", to = "all", dps = 1.2, secs = 5 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 10th hit: 400% shot, 200% on 3 behind, bleed 40%/s 4s." Pip 5 "On kill: blood pool 3s, 8 studs, 25%/s, slow 15%." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (40s cd): 800% on the strongest, 120% to all, bleed all."

Evo: none.

Beats: attack `R13.windup` (string draws dark red, drops fall), `R13.beam` (thin crimson line through the line), `R13.impact` (blood splash); ability `R13.charge` (bright core, larger beam, red flash on the bleeding enemies), `R13.bleed` (small red drip over each enemy), `R13.pool` (pool on the ground, bubbles), `R13.thicken` (none), `R13.comet` (huge crimson comet from above, lane-wide bleed drips).

### 5.7 R14 Duskveil (Rare, base 250, rate 1.0)

- Read: violet curtain on a gold rod, gold tassels, a cream moon. Theme: ground control and a mark. The die places zones; the bolt is small. The only W4 die that stacks zones (up to the engine's 6 per seat).
- Role: lane control; a boss opener (mark + seal).
- Synergies: Poppet and Hemobow (slowed enemies stay in the pool), Hushword (zone keeps ticking while stunned), Mender (Reset fires `drop` and `wide` again).
- Weaknesses: the core is mostly area time, a lone fast Runner slips through; `Weak` does not stack with Weak sources (strongest wins).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | drop (pip 1) | every 3s | curtain zone on the front enemy | 8 studs, 3s, 40%/s, slow 15% |
| 3 | hush | boss spawn | boss sealed, takes more damage | 3s, +20% 6s |
| 3 | dim | every 20s | all enemies take more damage (bosses half) | +15% 5s |
| 3 | fold | every 5th hit | burst around the target | 120%, 8 studs |
| 5 | wide | every 9s | second, wider zone | 12 studs, 4s, 30%/s, slow 20% |
| 5 | shade | passive | dice in this row +damage | 8% |
| 7 | scale | all earlier | +damage, +radius, +duration | x1.5, x1.25, x1.25 |
| 7 | nightfall | Tap, 45s cd, auto at 6 enemies or a boss | lane-wide zone, mark all | 20 studs, 8s, 60%/s, slow 30%, +30% 8s |

```lua
R14 = {
	moves = {
		{ id = "drop", pip = 1, on = "Cd", every = 3, effects = { { fx = "Zone", at = "Front", radius = 8, secs = 3, dps = 0.4, slow = 0.15 } } },
		{
			id = "hush",
			pip = 3,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Seal", secs = 3 }, { fx = "Weak", amount = 0.2, secs = 6 } },
		},
		{ id = "dim", pip = 3, on = "Cd", every = 20, effects = { { fx = "Weak", to = "all", amount = 0.15, secs = 5, bossMul = 0.5 } } }, -- N1
		{ id = "fold", pip = 3, on = "Nth", every = 5, effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 1.2 } } },
		{ id = "wide", pip = 5, on = "Cd", every = 9, effects = { { fx = "Zone", at = "Front", radius = 12, secs = 4, dps = 0.3, slow = 0.2 } } },
		{ id = "shade", pip = 5, on = "Passive", who = "Row", dmg = 0.08 },
	},
	capstone = {
		scale = { dmg = 1.5, radius = 1.25, dur = 1.25 },
		moves = {
			{
				id = "nightfall",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Zone", at = "Front", radius = 20, secs = 8, dps = 0.6, slow = 0.3 },
					{ fx = "Weak", to = "all", amount = 0.3, secs = 8, bossMul = 0.5 }, -- N1
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Boss spawns: sealed 3s, +20% damage taken 6s." / "Every 20s: all enemies +15% damage taken 5s (bosses half)." / "Every 5th hit: burst for 120%, 8 studs." Pip 5 "Every 9s: wide zone, 12 studs, 4s, 30%/s, slow 20%." / "Passive: dice in this row +8% damage." Pip 7 "All earlier effects: +50% damage, +25% radius and duration." / "Tap (45s cd): lane-wide zone 8s, 60%/s, all take +30%."

Evo: none.

Beats: attack `R14.windup` (cloth falls with a hiss), `R14.drop` (violet curtain settles on the lane, enemies dim), `R14.tick` (shimmer on ticks), `R14.zoneEnd` (cloth lifts); ability `R14.hush` (curtain on the boss, gold seal ring), `R14.dim` (violet fog sweeps the lane), `R14.fold` (dull violet burst), `R14.wide` (larger curtain, tassels sway), `R14.shade` (none), `R14.nightfall` (dome-like curtain over the lane, moon over the die glows).

### 5.8 R15 Clapswap (Rare, base 340, rate 1.0)

- Read: two gold blocks with a star burst between them, two red-orange arrows circling. Theme: the board is a puzzle; two things trade places. Distinct from every W1 die: only die moving dice (`Swap`, `Rotate`).
- Role: board support; chain damage that is small on purpose.
- Synergies: Mender (neighbour buffs), Poppet and Vowcoin (an Emp always lands on the new neighbour), any die with a strong passive for the neighbours.
- Weaknesses: board shuffles move the die away from the cell the player chose; Swap with a locked die does nothing; no enemy-side effect (kept out of scope).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | clap (pip 1) | every hit | chain hit on the next enemy | 70% |
| 3 | swap | every 10s | swap with a random die; its new neighbours are faster | +25% 4s |
| 3 | again | this die is merged | swap with a random die; this die stronger | +30% 5s |
| 5 | slide | every 14s | shift this row one cell right; row stronger | +20% 5s |
| 5 | partner | passive | neighbour dice +damage | 10% |
| 5 | slam | every 6th hit | clap chains 2 more enemies | 100% |
| 7 | scale | all earlier | +damage, +buffs, +duration | x1.5, x1.5, x1.25 |
| 7 | encore | Tap, 45s cd (pick 2 cells) | swap 2 chosen dice; both stronger | +50% 6s |

```lua
R15 = {
	moves = {
		{ id = "clap", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Chain", count = 1, mul = 0.7 } } },
		{
			id = "swap",
			pip = 3,
			on = "Cd",
			every = 10,
			effects = { { fx = "Swap" }, { fx = "Emp", who = "Nei", add = 0.25, secs = 4 } },
		},
		{
			id = "again",
			pip = 3,
			on = "Merged",
			effects = { { fx = "Swap" }, { fx = "Emp", who = "Self", add = 0.3, secs = 5 } },
		},
		{
			id = "slide",
			pip = 5,
			on = "Cd",
			every = 14,
			effects = { { fx = "Rotate", n = 1 }, { fx = "Emp", who = "Row", add = 0.2, secs = 5 } },
		},
		{ id = "partner", pip = 5, on = "Passive", who = "Nei", dmg = 0.1 },
		{ id = "slam", pip = 5, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Chain", count = 2, mul = 1 } } },
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "encore",
				on = "Tap",
				cooldown = 45,
				pick = "Cells",
				effects = { { fx = "Swap" }, { fx = "Emp", who = "Trig", add = 0.5, secs = 6 } },
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 10s: swap with a random die, new neighbours +25% speed 4s." / "When merged: swap with a random die, +30% damage 5s." Pip 5 "Every 14s: shift your row 1 cell, row +20% damage 5s." / "Passive: neighbours +10% damage." / "Every 6th hit: chain 2 more enemies for 100%." Pip 7 "All earlier effects: +50% damage and strength, +25% duration." / "Tap (45s cd, pick 2 cells): swap them, both +50% damage 6s."

Evo: none.

Beats: attack `R15.windup` (clap flash), `R15.clap` (gold ring chains to the next enemy), `R15.impact` (small star burst); ability `R15.swap` (two cells flash gold and slide past each other), `R15.again` (same, from the merged cell), `R15.slide` (row shifts with arrow trails), `R15.partner` (none), `R15.slam` (wider chain), `R15.encore` (golden hand print on the board, ripple).

### 5.9 R16 Vowcoin (Rare, base 700, rate 0.80)

- Read: gold coin with a square hole, a crimson chain and padlock, a bite out of the lower edge. Theme: every gain costs something. Vows are cost-first: slower now, hit harder later; pay MP for a board boost. The only W4 die that spends MP.
- Role: burst striker with a board boost; the owner can lean on cheap MP in the late game.
- Synergies: Mender (speed patch offsets the vow), Hushword (stun the target while it winds up), Duskveil (zone before the vow lands), Poppet.
- Weaknesses: slow coin; every vow slows the whole board; tithe costs a summon of MP per wave; broke players get nothing from it.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | heavy coin | 140% damage, 80% rate |
| 3 | vow | every 10s | all dice slower, then two heavy hits on the strongest | -20% 3s; 300% x2 |
| 5 | tithe | wave start | pay MP; every die stronger | pay 1 summon; +20% 30s, teammate +10% |
| 5 | ledger | passive | +damage | 10% |
| 7 | scale | all earlier | +damage, +buffs | x1.5, x1.5 |
| 7 | forfeit | Tap, 40s cd | pay MP; the strongest takes a huge hit | pay 2 summons; 900% |

```lua
R16 = {
	moves = {
		{
			id = "vow",
			pip = 3,
			on = "Cd",
			every = 10,
			effects = { { fx = "Recoil", amount = 0.2, secs = 3 }, { fx = "Dmg", shape = "Strong", count = 2, mul = 3 } },
		},
		{
			id = "tithe",
			pip = 5,
			on = "Wave",
			txt = "Wave start: pay {fx1.cost:num} summon of MP, all dice +{fx2.add:pct} damage {fx2.secs:secs}",
			effects = {
				{ fx = "MP", cost = -1 }, -- W4-N1: abort on failure
				{ fx = "Emp", who = "All", add = 0.2, secs = 30 },
				{ fx = "Emp", who = "Mate", add = 0.1, secs = 30 },
			},
		},
		{ id = "ledger", pip = 5, on = "Passive", dmg = 0.1 },
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5 },
		moves = {
			{
				id = "forfeit",
				on = "Tap",
				cooldown = 40,
				txt = "Tap ({cooldown:cd}): pay {fx1.cost:num} summons of MP, the strongest takes {fx2.mul:pct}",
				effects = { { fx = "MP", cost = -2 }, { fx = "Dmg", shape = "Strong", mul = 9 } }, -- W4-N1
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 10s: all dice 20% slower 3s, then 2 hits of 300% on the strongest." Pip 5 "Wave start: pay 1 summon of MP, all dice +20% damage 30s." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage and strength." / "Tap (40s cd): pay 2 summons of MP, the strongest takes 900%." (the `txt` templates above keep the `cost` negative out of the text, and a spec digit check on the template passes because the template contains no digits). Boss line: "Bosses take the full hit."

Evo: none.

Beats: attack `R16.windup` (coin spins red, seal glyph rings the die), `R16.coin` (gold line), `R16.impact` (coin clink spark); ability `R16.vow` (chain tightens, board dims 3 s, two golden slams), `R16.tithe` (coin burst at the MP counter, gold ring over the board), `R16.ledger` (none), `R16.forfeit` (giant coin falls, shockwave, MP counter drops).

### 5.10 E10 Shadowpack (Epic, base 2600, rate 1.0)

- Read: black die with violet fangs and claws rising from a shadow pool, a violet blade at the top. Theme: a pack that grows: hounds, a toad that grabs the strongest, a bird that dives, a flood. Different from Revenant (W1): no shadow allies; every beast is an instant effect on the lane.
- Role: strongest-enemy control plus multi-target damage; the only Epic with a pull-and-stun.
- Synergies: Glaive (a pulled enemy stays in the line), Poppet (curse the stunned enemy), Duskveil, Black Spark.
- Weaknesses: control is on timers (no boss hold, only a half pull and no stun); Tap flood is lane-wide but low damage per tick.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | bite (pip 1) | every hit | each bite gives speed | +4% 4s, stacks 3 |
| 3 | toad | every 6th hit | pull the strongest enemy back and stun it | 8% (boss half), 1s |
| 3 | pounce | every 3rd attack | the hounds split onto 2 other enemies | 90% each |
| 5 | nue | every 10s | a bird dives on 3 enemies, stunning them | 140%, 1s |
| 5 | pack | passive | +damage, +speed | 10%, 5% |
| 7 | scale | all earlier | +damage, +duration | x1.5, x1.25 |
| 7 | flood | Tap, 45s cd, auto at 6 enemies or a boss | black water floods the lane | 20 studs, 5s, 100%/s, slow 40% |

```lua
E10 = {
	moves = {
		{ id = "bite", pip = 1, on = "Hit", effects = { { fx = "Haste", who = "Self", add = 0.04, secs = 4, stacks = 3 } } },
		{
			id = "toad",
			pip = 3,
			on = "Nth",
			every = 6,
			effects = { { fx = "Pull", to = "strong", frac = 0.08, bossMul = 0.5 }, { fx = "Stun", to = "strong", secs = 1 } },
		},
		{ id = "pounce", pip = 3, on = "Atk", every = 3, effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.9 } } },
		{
			id = "nue",
			pip = 5,
			on = "Cd",
			every = 10,
			effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 1.4 }, { fx = "Stun", to = "victims", secs = 1 } },
		},
		{ id = "pack", pip = 5, on = "Passive", dmg = 0.1, spd = 0.05 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "flood",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Zone", at = "Front", radius = 20, secs = 5, dps = 1, slow = 0.4 } },
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 6th hit: pull the strongest back 8%, stun 1s." / "Every 3rd attack: hounds bite 2 other enemies for 90%." Pip 5 "Every 10s: a bird dives on 3 enemies for 140%, stun 1s." / "Passive: +10% damage, +5% attack speed." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (45s cd): flood the lane 5s, 100%/s, slow 40%." Boss line: "Bosses are pulled half as far and never stunned."

Evo: none (Epic).

Beats: attack `E10.windup` (shadow pool opens), `E10.bite` (two hounds snap, alternating), `E10.impact` (violet flash, hounds fade); ability `E10.toad` (tongue from the pool pulls the strongest back), `E10.pounce` (two hounds leap to other enemies), `E10.nue` (shadow bird dives, three streaks), `E10.pack` (none), `E10.flood` (black water floods the lane, a silhouette elephant rises).

### 5.11 E12 Black Spark (Epic, base 2000, rate 1.0)

- Read: black blade with red edges inside a ring of red thorns and white stars. Theme: the perfect hit. The die flashes, a second flash inside two seconds becomes a shockwave, flashes stack speed. Distinct from Hellrush (W3, speed stacks per hit): here the stacks come from flashes only.
- Role: spiky single-target damage; best on a long front enemy.
- Synergies: Echo Fist and Poppet, Mender (patch), Glaive, any crit source.
- Weaknesses: variance (flashes are chance); fast kills make the second flash miss; no board effect.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | flash (pip 1) | every hit | 20% chance of a flash | +200% |
| 3 | deep | a flash within 2s (20% chance) | black shockwave on the target | 800% |
| 3 | quake | every 6th hit | burst around the target | 100%, 8 studs |
| 5 | rush | each flash | this die faster | +25% 4s, stacks 3 |
| 5 | edge | passive | +damage | 10% |
| 7 | scale | all earlier | +damage | x1.5 |
| 7 | calm | Tap, 40s cd, auto at 6 enemies or a boss | five slashes on the strongest, this die faster | 200% x5, +50% 5s |

```lua
E12 = {
	moves = {
		{ id = "flash", pip = 1, on = "Hit", chance = 0.2, effects = { { fx = "Dmg", shape = "Target", mul = 2 } } },
		-- rush must stay BEFORE deep: deep consumes the flash flag
		{
			id = "rush",
			pip = 5,
			on = "Hit",
			after = { id = "flash", within = 0.05 },
			effects = { { fx = "Haste", who = "Self", add = 0.25, secs = 4, stacks = 3 } },
		},
		{
			id = "deep",
			pip = 3,
			on = "Hit",
			chance = 0.2,
			after = { id = "flash", within = 2, consume = true },
			effects = { { fx = "Dmg", shape = "Target", mul = 8 } },
		},
		{ id = "quake", pip = 3, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 1 } } },
		{ id = "edge", pip = 5, on = "Passive", dmg = 0.1 },
	},
	capstone = {
		scale = { dmg = 1.5 },
		moves = {
			{
				id = "calm",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Strong", count = 5, mul = 2 },
					{ fx = "Haste", who = "Self", add = 0.5, secs = 5, stacks = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "A flash within 2s of another: 800% shockwave (20% chance)." / "Every 6th hit: burst for 100%, 8 studs." Pip 5 "Each flash: +25% attack speed 4s, up to 3 stacks." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage." / "Tap (40s cd): five slashes of 200%, +50% attack speed 5s."

Evo: none.

Beats: attack `E12.windup` (red-black hairline cracks on the blade), `E12.slash` (quick black arc), `E12.impact` (white ring, black flash), `E12.flash` (dark vignette 0.2 s, red sparks); ability `E12.deep` (black shockwave ring, camera dips), `E12.quake` (square burst), `E12.rush` (red speed chevrons, stack pips on the die), `E12.edge` (none), `E12.calm` (five slashes with red-black lightning).

### 5.12 L08 Arbiter (Legendary, base 22000, rate 0.75)

- Read: gold eight-spoke wheel over a white ring, one spoke lit bright. Theme: the wheel learns the enemy. Per-kind adaptation with three small meters (grunt-and-runner, brute, boss), because `Hit` can filter by `kinds` but there is no per-kind payload on a life loss. Distinct from every W1 die: damage scales with how long the die has fought a kind, not with kills.
- Role: lane carry that gets better the longer the wave is the same; weak at a wave change.
- Synergies: Poppet (the long fight keeps curse up), Sealcube (the hold buys time to adapt), Mender (leak buffs), Twin Void.
- Weaknesses: slow rate (0.75); adaptation starts at zero each match (carries through waves); a mixed wave spreads the learning across three meters.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | learnG / learnB / learnK (pip 1) | hit on a Grunt-Runner / Brute / Boss | +damage per learned hit of that kind, then learn 1 | +3% each, max 10 (+30%) |
| 3 | turn | every 6th hit | the wheel turns | 450% |
| 3 | chip | every hit | chip the enemy behind | 40% |
| 5 | prime | boss spawn | boss meter jumps; this die stronger | +10 learned, +30% 10s |
| 5 | reckon | life lost (20s cd) | every die stronger | +20% 12s |
| 5 | judge | passive | +damage | 20% |
| 7 | scale | all earlier | +damage, +targets, +buffs | x1.5, x1.5, x1.5 |
| 7 | verdict | Tap, 50s cd, auto at 6 enemies or a boss | all three meters full, strongest takes a blow, this die stronger | 800%, +25% 8s |
| Evo 1 | halo | every 5th hit | a halo ring around the target | 100%, 8 studs |

```lua
L08 = {
	meters = { grunt = { max = 10 }, brute = { max = 10 }, boss = { max = 10 } },
	moves = {
		{
			id = "learnG",
			pip = 1,
			on = "Hit",
			kinds = { Grunt = true, Runner = true },
			effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "grunt", perMul = 0.03 }, { fx = "Charge", key = "grunt", add = 1 } },
		},
		{
			id = "learnB",
			pip = 1,
			on = "Hit",
			kinds = { Brute = true },
			effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "brute", perMul = 0.03 }, { fx = "Charge", key = "brute", add = 1 } },
		},
		{
			id = "learnK",
			pip = 1,
			on = "Hit",
			kinds = { Boss = true },
			effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "boss", perMul = 0.03 }, { fx = "Charge", key = "boss", add = 1 } },
		},
		{ id = "turn", pip = 3, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Target", mul = 4.5 } } },
		{ id = "chip", pip = 3, on = "Hit", effects = { { fx = "Dmg", shape = "Behind", count = 1, mul = 0.4 } } },
		{
			id = "prime",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Charge", key = "boss", add = 10 }, { fx = "Emp", who = "Self", add = 0.3, secs = 10 } },
		},
		{ id = "reckon", pip = 5, on = "Leak", cooldown = 20, effects = { { fx = "Emp", who = "All", add = 0.2, secs = 12 } } },
		{ id = "judge", pip = 5, on = "Passive", dmg = 0.2 },
		{ id = "halo", pip = 7, evo = 1, on = "Nth", every = 5, effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 1, self = true } } },
	},
	capstone = {
		scale = { dmg = 1.5, count = 1.5, buff = 1.5 },
		moves = {
			{
				id = "verdict",
				on = "Tap",
				cooldown = 50,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Charge", key = "grunt", add = 10 },
					{ fx = "Charge", key = "brute", add = 10 },
					{ fx = "Charge", key = "boss", add = 10 },
					{ fx = "Dmg", shape = "Strong", mul = 8 },
					{ fx = "Emp", who = "Self", add = 0.25, secs = 8 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 6th hit: the wheel turns for 450%." / "Every hit: chip the enemy behind for 40%." Pip 5 "Boss spawns: boss learning +10, this die +30% damage 10s." / "Life lost (20s cd): all dice +20% damage 12s." / "Passive: +20% damage." Pip 7 "All earlier effects: +50% damage, targets and strength." / "Tap (50s cd): all learning full, strongest takes 800%, +25% damage 8s." Evo 1 "Every 5th hit: halo burst for 100%, 8 studs."

Evo 1: halo only (data above); the 3 meters stay at 10 on purpose (no sim yet); `reckon` already covers the "life lost" hook.

Beats: attack `L08.windup` (halo wheel above the die glows), `L08.slash` (gold slash with a ring), `L08.impact` (ring + spark), `L08.learn` (one more spoke lights on a hit); ability `L08.turn` (the wheel spins once, gold flash on the target), `L08.chip` (gold sliver on the enemy behind), `L08.prime` (wheel flares at a boss spawn), `L08.reckon` (gold pulse across the board), `L08.judge` (none), `L08.verdict` (giant halo drops, die turns gold), `L08.halo` (evo ring).

### 5.13 S02 Ruinshrine (Secret, base 38000 (was 13000, raised 2026-12-23), rate 1.0)

**2026-12-23:** the base was raised above every Mythic and the multipliers of its extra hits, bleeds, burns and zones were cut to about half (volley 25%, bleed 8%/s, sweep 40%, scar 30%, arrows 150% + 40%/s, blast 75%, wide 15%, shrine 75%/s). The table and code below are the original design; `src/shared/Movesets/Secret.luau` has the live numbers.

- Read: red and cream torii gate, a cream disc with a red sigil, three white slash marks across it, dark stone base. Theme: a shrine of cuts. The die grows a finger per wave cleared (`fingers` meter, +1.5% each up to 20) and its Tap opens the shrine. Only Secret with a wave-based growth meter; the only W4 die that uses `PctCur` and `Exec`-style percent cuts.
- Role: end-game carry; strong in crowds and long runs, almost nothing in wave 1.
- Synergies: Hemobow (stacked bleeds: different move keys add), Poppet (curse the volley), Mender and Arbiter (buffs), Duskveil (zones fill with bleeding enemies).
- Weaknesses: base `Pierce` and bleed need enemies behind; fingers reset each match; percent cuts are small on bosses; no Duel pressure (solo/co-op only).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | volley (pip 1) | every hit | slashes hit 2 behind; all bleed | 50%; 15%/s 3s |
| 3 | cleave | every 4th hit | a heavy cut of the target's current health | 4% (boss 1%) |
| 3 | sweep | every 3rd hit | slashes sweep 3 behind | 80% |
| 5 | scar | Kill | the corpse bursts | 60%, 8 studs |
| 5 | arrow | every 15s | a flame arrow on the strongest, burns | 300% + 80%/s 5s, 150% blast 10 studs |
| 5 | finger | wave clear | gain a finger; every hit is stronger per finger | +1, up to 20, +1.5% each |
| 7 | scale | all earlier | +damage, +duration, +radius | x1.5, x1.25, x1.25 |
| 7 | shrine | Tap, 60s cd, auto at 8 enemies or a boss | lane-wide zone and a percent cut on all | 20 studs, 8s, 150%/s; 4% max (boss 0.4%) |
| Evo 1 | wide | every hit | volley widens | +2 enemies behind, 30% |
| Evo 1 | ten | Kill | this die faster | +10% 4s, stacks 3 |
| Evo 2 | king | every 2nd hit | heavy cut | 5% current (boss 1.25%) |
| Evo 2 | twin | every 10s | a second flame arrow | 300%, burn 80%/s 5s |
| Evo 2 | rule | boss spawn | first slash on the boss | 10% max |

```lua
S02 = {
	meters = { fingers = { max = 20 } },
	moves = {
		{
			id = "volley",
			pip = 1,
			on = "Hit",
			effects = {
				{ fx = "Bleed", dps = 0.15, secs = 3 },
				{ fx = "Pierce", count = 2, mul = 0.5 },
				{ fx = "Bleed", to = "victims", dps = 0.15, secs = 3 },
			},
		},
		{ id = "cleave", pip = 3, on = "Nth", every = 4, effects = { { fx = "PctCur", shape = "Target", pct = 0.04, bossMul = 0.25 } } },
		{ id = "sweep", pip = 3, on = "Nth", every = 3, effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.8 } } },
		{ id = "scar", pip = 5, on = "Kill", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.6 } } },
		{
			id = "arrow",
			pip = 5,
			on = "Cd",
			every = 15,
			effects = {
				{ fx = "Dmg", shape = "Strong", mul = 3 },
				{ fx = "Burn", to = "strong", dps = 0.8, secs = 5 },
				{ fx = "Zone", at = "Front", radius = 10, secs = 1, dps = 1.5 },
			},
		},
		{ id = "finger", pip = 5, on = "Clear", effects = { { fx = "Charge", key = "fingers", add = 1 } } },
		{ id = "feast", pip = 5, on = "Hit", effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "fingers", perMul = 0.015 } } },
		-- Evo 1 "Full Fingers": a wider volley and speed on a kill. Evo 2 "King": faster cuts, a second arrow, the boss is opened.
		{ id = "wide", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.3 } } },
		{ id = "ten", pip = 7, evo = 1, on = "Kill", effects = { { fx = "Haste", who = "Self", add = 0.1, secs = 4, stacks = 3 } } },
		{ id = "king", pip = 7, evo = 2, on = "Nth", every = 2, effects = { { fx = "PctCur", shape = "Target", pct = 0.05, bossMul = 0.25 } } },
		{
			id = "twin",
			pip = 7,
			evo = 2,
			on = "Cd",
			every = 10,
			effects = { { fx = "Dmg", shape = "Strong", mul = 3 }, { fx = "Burn", to = "strong", dps = 0.8, secs = 5 } },
		},
		{ id = "rule", pip = 7, evo = 2, on = "Spawn", kinds = { Boss = true }, effects = { { fx = "PctMax", shape = "Target", pct = 0.1 } } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
		moves = {
			{
				id = "shrine",
				on = "Tap",
				cooldown = 60,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Zone", at = "Front", radius = 20, secs = 8, dps = 1.5 },
					{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Config line). Pip 3 "Every 4th hit: cut 4% of current health (bosses 1%)." / "Every 3rd hit: slashes sweep 3 enemies behind for 80%." Pip 5 "On kill: the corpse bursts for 60%, 8 studs." / "Every 15s: flame arrow 300% and burn on the strongest." / "Each wave cleared: gain a finger, hits +1.5% each." Pip 7 "All earlier effects: +50% damage, +25% duration and radius." / "Tap (60s cd): lane-wide zone 8s, 150%/s, all lose 4% max health." Evo 1 "Volley hits 2 more enemies for 30%." / "Kills: +10% attack speed 4s, up to 3 stacks." Evo 2 "Every 2nd hit: cut 5% of current health." / "Every 10s: a second flame arrow." / "Boss spawns: the first slash cuts 10% max health."

Evo notes: evo 1 only raises targets and adds a kill speed buff; evo 2 raises the cut rate and adds the second arrow and the boss opener. None doubles a hit on the same enemy (ruling 9 of W1 respected): `wide` hits only enemies beyond the first two behind, so the evo `Pierce` overlaps the base volley's reach; **verify** that a second `Pierce` of count 2 hits the same two enemies (then the evo value is wasted and should become `count = 4, mul = 0.3` replacing the base). The meter is capped at 20 fingers; `feast` is a separate move because passive rows cannot read a meter yet (engine gap listed in MOVESET_AUTHORING).

Beats: attack `S02.windup` (red torii outline, cut lines across the screen), `S02.volley` (three diagonal slash lines), `S02.impact` (cream flash, red splash); ability `S02.cleave` (one thick red cut through the target), `S02.sweep` (slashes through the line behind), `S02.scar` (red-cream burst at the kill), `S02.arrow` (long red flame arrow and a ground blast), `S02.finger` (a finger marker lights on the gate, 20 around the ring at cap), `S02.feast` (gate glow grows with fingers, no burst), `S02.shrine` (giant shrine outline over the board, barrage of cuts), `S02.wide`, `S02.ten`, `S02.king`, `S02.twin`, `S02.rule` (evo markers).

---

## 6. Rulings and assumptions (owner is not asked; change any)

1. Cores are anchor-neutral (section 3): a die whose pip 1-2 text hits more than one enemy gets a lower Config `base`, so the rarity DPS band (150 / 500-620 / 2800-3950 / 15000-25500 / 30000) is unchanged and the abilities add on top. Descriptions change; no other field.
2. Pip 1 is written as `pip = 1` moves where no Config field exists (Echo Fist, Hushword, Hemobow, Duskveil, Clapswap, Shadowpack, Black Spark, Arbiter, Ruinshrine), as in W1 ruling 2. `piptext.spec` must verify the generated pip 1 line equals the Config description.
3. `Wave` triggers cannot reach enemies (none have spawned), so Hushword's "stun all at wave start" and Duskveil's "mark all at wave start" from the draft became a Runner hunter and a 20 s timer; Vowcoin's tithe is the only `Wave` move and acts on dice.
4. Curse (Poppet) and Weak (Duskveil) multiply because they are separate effects; both values were kept low (+5%, +15%) so the product stays under +25% on the front enemy.
5. Life restore appears twice in W4: Mender (once per 10 clears, cap 2) and nowhere else; no die gives a mid-match refill on loss, so it does not overlap with W1 Carapax's reaction (ruling in W1 note 8).
6. Clapswap's "swap two enemies on a crit" and Arbiter's "per-kind leak adaptation" from the draft need a new engine effect / payload; replaced by `Rotate` and three per-kind meters (cost: more moves).
7. The old draft's evolutions for Prison Cube, Wheel Judge (L08 keeps 1 Evo), Twin Void and Ruin Shrine (2 Evos) are preserved in shape only: L08 Evo 1 is one halo move; S02 Evo 1 / 2 use `Pierce`, `Haste`, `PctCur`, `Burn`, `PctMax` only (the draft's bleed 40%/60% rows are folded into the base `volley`, ruling 12 below).
8. Duel: none of the 13 dice uses a Duel-only effect; Duel ignores evolution and these rows are treated as non-pressure (same as W1 ruling on Duel ignoring unlisted effects). Mender never restores lives in Duel (`Life` is skipped there, per the draft).
9. Vowcoin's MP price uses `MP cost < 0`; if `W4-N1` is refused it becomes a `Recoil` (section 4). PipText's generated MP line reads "pay N a summon", so the `txt` templates above supply the wording for a negative cost.
10. Dice with a Tap keep `auto` only where a player would not mind a cast on a crowd or boss; Clapswap and Vowcoin have a manual Tap (board pick, MP cost).
11. Passive rows stay within +15% damage and +12% speed (Hushword 15%, Echo Fist 15%, Glaive's vs-Brute 25% only against 15% of enemies); Judge (Arbiter) +20% is the largest, the rule of "no new damage buffs" being waived as in W1 ruling 11.
12. Hemobow and Ruinshrine both bleed; they stack because `FX.Bleed` keys by die and move id (one dot per move). No Common or Epic bleeds; the draft's "bleed" row for Ruinshrine is now the base volley, so Hemobow's bleed is the Rare signature only.
13. Names are original ("Echo", "Hush", "Glaive", "Poppet", "Duskveil", "Vow", "Shadowpack", "Black Spark", "Arbiter", "Ruinshrine"), no franchise catchphrases or technique names in any player line; "shards" only. "Curse" and "vow" are generic words, kept.

---

## 7. Risks

1. **Cd moves and targets.** Hemobow, Ruinshrine and Glaive keep `Pierce` / `Dmg Zone` on `Nth` triggers on purpose; one `Cd` move with a target-based shape does nothing. The spec must include a `Cd` + `Zone` check (the `Zone` effect with `at = "Front"` is the only safe Cd area effect).
2. **Recoil is board-wide.** Hushword and Vowcoin charge the whole seat a speed tax; stacked with Mender's patch the tax can disappear. If the sim says the tax is too light, raise the amount, not the duration.
3. **Reset (Mender Tap).** It re-arms every Cd move of every die once; with Duskveil, Shadowpack and Ruinshrine on the board it is a large burst. Audit with `tools/sim` before shipping (assumption h).
4. **MP payment is unguarded (Vowcoin).** Without W4-N1 the boost is free when MP is 0; with the fallback the die loses its MP identity (section 4).
5. **Percent cuts.** Ruinshrine's `PctCur` at 4% every 4th hit (5% every 2nd at Evo 2) is about 1% to 2.5% of the target's current health per attack: it does not scale with the HP curve like flat damage does. Cap it (as E11 does with `pctHit.cap`) if the sim shows late waves melting.
6. **Arbiter's meters** are three separate `Charge` keys; a mixed wave dilutes the adapt gain. If players never reach +30%, raise `perMul` (0.03 to 0.04) before touching `max`.
7. **E11 / L07 mismatches** (section 1) are not fixed here: Soulmold and Sealcube run the wrong themes in play until the next batch.
8. Everything is unvalidated Lua: run `Moveset.Validate()`, `piptext.spec`, the 14-word line cap and a `tools/sim` pass (R13, S02, L08 first, then E10 and C20) before wiring. Config patches (section 4) must be applied together with the entries, or `piptext.spec` fails on the base row.

## 9. Implementation notes (2026-12-16): deviations from the design above

Status: IMPLEMENTED. Spec `tests/luau/moveset_w4_new.spec.luau` (22 cases: validation, text rules, Config patches, the MP payment, every die's triggers and numbers, the E11 and L07 rewrites, `Reset` against Duskveil / Shadowpack / Ruinshrine, boss halving, edge cases, determinism). Headless only; nothing was run in Studio.

**W4-N1 (an MP payment that aborts the move) was implemented, not the Recoil fallback.** A negative `MP cost` that `Economy.TryChange` refuses (too little MP) sets `ctx.aborted`; `run()` stops at once (no later effect, no marker) and `Moveset.Cast` returns `false, "NotReady"` without spending the cooldown. A positive `MP` (a gain) never aborts. See MOVESET_FRAMEWORK section 16. R16 `tithe` pays 1 summon (a wave with too little MP gives no buff) and `forfeit` pays 2.

**Assumptions checked (section 4)**

| | Result |
|---|---|
| (a) `Pierce` / `Dmg` fill `victims` for a following `Bleed` | TRUE (R13, S02: the target and the victims all bleed). R13 and S02 use `Dmg Behind` rather than `Pierce` so the capstone damage scale reaches them. |
| (b) a `Cd` move has no shot target | TRUE. R14 `drop` / `wide`, E10 `nue`, S02 `arrow`, C17 `shout` use only target-free effects. |
| (c) `Dmg Front` / `Strong` with `count > 1` picks different enemies | FALSE: each pick is the same enemy while it is alive. C16 `drum` / `chorus` (several hits on the front) and E12 `calm` (five cuts on the toughest) are meant that way; R16 `vow` is reworded to "toughest takes 2 hits of 300%" (same total as the design's two enemies). |
| (d) two moves on one `Hit` run in list order, and `after` sees a move from the same hit | TRUE. E12 `deep` is listed BEFORE `flash` (a flash of its own hit would consume itself); `rush` after `flash`. Expected deep rate about 4% of hits. |
| (e) `Haste who = "Self"` needs `stacks` | TRUE, and it is one shared slot (new `slot` field, section 16). E12 `calm` and E10 `bite` do not collide any more. |
| (h) `Reset` re-arms Cd moves only, never a Tap | TRUE: the spec casts the Mender Tap with Duskveil, Shadowpack and Ruinshrine on the board; each of their Cd moves (`drop`, `dim`, `nue`, `arrow`) fires exactly once and is then back on its full period; the Mender's own Tap stays on cooldown. |
| (i) `Emp who = "Trig"` resolves to the picked cells | PARTLY: it did not for a Tap pick. `More.Dice` `Trig` now also uses `ctx.pick.cell` / `cell2`. |
| (g) `PctCur` needs no cap | not hit in the sim; S02 `cleave` is 4% (boss 1%). |

Other engine facts: R15 `swap` moved the die but later effects still read the old cell, so `FX.Swap` now updates `ctx.cell` (the neighbours of the NEW cell get the buff). `FX.Curse` keeps the larger `store` (W3 note). `FX.MP` rounds to whole MP.

**E11 and L07**: the old Soul Scythe and Time Seal entries are removed; see section 1a. E11: the Config core (`pctHit`) is unchanged; L07: `rift` unchanged. Evo 1 / Evo 2 of L07 live inside the `realm` effects (`evo = 1` pull, `evo = 2` Reset plus silence); there are no separate evo text rows. The old `moveset_epic.spec` (E11 ids) is updated; `moveset_legendary.spec` needed no change (it casts the die, not the move id).

**Deviations**

- Config: R16 keeps its description (it already has numbers); L07 description is now the sealing field ("Every 10s a sealing field slows nearby enemies 60% for 4s (bosses 30%); every 3rd field also pushes them back 15%."); `PipAbilities` bases equal the Config descriptions.
- C17 `shout`: stuns and slows the FRONT enemy (`to = "front"`), then `Recoil` 15% 2s. `Recoil` slows every die of the seat, as the design noted.
- C19 `reversal`: Emp for the own board and the teammate, plus `Reset`. Co-op only gives the teammate part.
- L08 meters: each hit adds a mark per kind and the hit grows by 3% per mark; `prime` fills the boss meter; `verdict` fills all three. `halo` is the Evo 1 row.
- S02: `wide` is `Behind count 4 mul 0.3` (rather than a second `Pierce 2`); `rule` is 5% of max health on a boss spawn at its full value; `shrine` zone plus 4% max health (boss 10% of that). Evo 2 text is shortened to fit 30 words.
- Signature rows are not scaled by the capstone (R15 `encore` is +50% at pip 7, R16 `forfeit` 900%).

**Sim** (`tools/sim`, solo, frac 0.5, mean wave, baseline 56.6 over 12 seeds, one new die in its rarity slot, 6 seeds, 12 for M03 / L06 / S02 / L08):

| Die | delta | Die | delta | Die | delta |
|---|---|---|---|---|---|
| C16 | +0.9 | R13 | +0.1 | E10 | +4.8 |
| C17 | -0.4 | R14 | +2.6 | E11 | +4.6 |
| C18 | -0.3 | R15 | **-8.3** | E12 | +1.8 |
| C19 | +1.9 | R16 | -2.3 | L07 | -1.1 |
| C20 | +1.1 | L08 | -1.7 (12) | S02 | -2.7 (12) |

Outliers: **R15 Clapswap (-8.3, min 42)**: the 10s `swap` (and `again` on a merge) shuffles the bot's carefully merged board; the die is a human-played utility die and the bot cannot use it, so the sim undervalues it, but it should be checked by hand (suggested first change: swap only with an adjacent die). **C12 (+5.1), E10 (+4.8), E11 (+4.6)** are the highest; none is a runaway. M03 (+2.0, 12 seeds), L06 (-0.8), L08 (-1.7) and S02 (-2.7) are inside +/-3, so the EDPS outliers (M03 4.3 vs 4.0, S02 5.4) are not outliers in the sim deck. S02 is below baseline: its power is in boss-health cuts and fingers that the 5-die base deck does not exploit.
