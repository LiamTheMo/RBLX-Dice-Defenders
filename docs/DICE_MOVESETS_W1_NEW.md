# World 1 new movesets: R03, E02, E03, L01, L02, M01, S03

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

Status: IMPLEMENTED 2026-12-16 (headless: `luau` specs only, nothing run in Studio). Engine and data are in the repo, see section 8 for what changed from the design below; the design text is kept as written. Written under the owner's 2026-12-16 authorisation to invent missing movesets from research of the related anime. Anime names appear only in this design note (internal); every player line and move name is an original homage and says "shards", never "tablets".

Format and vocabulary: [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md) (pip 3 / 5 / 7 tiers, `capstone`, effects) and [MOVESET_FRAMEWORK.md](MOVESET_FRAMEWORK.md) section 13. Dice stats: `src/server/Config/Dice.luau`. Briefs (beat names): `Assets/Models/Dice/_overhaul_v3/W1/<Id>_<Name>/BRIEF.md`.

---

## 1. Which dice have real movesets (confirmed from `src/shared/Movesets/*.luau`)

Real entries today (21 of 64): C01-C07, C14, C15, R01, R02, R04, R05, R06, E01, E04, E07, E11, L04, L07, M04. `Secret.luau` is empty. The 7 requested dice have NO entry and run the generic `PipTiers` placeholder (+6/+8/+10% rows).

| World | Dice | Real | Missing | Missing ids |
|---|---|---|---|---|
| 1 Rift Dungeon | 17 | 9 | 8 | R03 Swarmer, E02 Effigy, E03 Rimelord, L01 Carapax, L02 Warchant, M01 Dreadwing, S03 Revenant, **S04 Sanguine** (not in this task) |
| 2 Infinite Rooms | 15 | 6 | 9 | C08, C09, C10, R07, R08, E05, E06, L03, M02 |
| 3 Spiral Town | 16 | 3 | 13 | C11, C12, C13, R09, R10, R11, R12, E08, E09, L05, L06, M03, S01 |
| 4 Cursed School | 16 | 3 | 13 | C16-C20, R13-R16, E10, E12, L08, S02 |
| Total | 64 | 21 | 43 | 7 done here, 36 remain |

Defect found (not fixed, no src edits): **R04 Gate Hound runs the old "Gale Cut" wind moveset** (shove, cyclone, tornado, tailwind; `Rare.luau` lines 47-92), but the die is the three-headed gate guard (base 185 x 3 shots, `spread`). The moves fire, the theme is wrong, and the brief's beats will not match. A rewrite (three heads: "each head marks / bites a different enemy", co-op bark) is a candidate for the next batch.

---

## 2. Research (internal; sources)

| Die | What the source shows | Mechanic taken | Sources |
|---|---|---|---|
| R03 Swarmer | Ant-island soldiers: many fast attackers, overwhelm by numbers. | multi-target small bites, kill bursts, colony speed | [Ant King wiki](https://solo-leveling.fandom.com/wiki/Ant_King) |
| L01 Carapax | Ant king: flight, regeneration (while the master has mana), growth by devouring a defeated enemy, healing magic, paralysis poison, size change. | devour meter that powers a dive; life restore; carapace/wing pierce; "regeneration" = capped life restore | [Ant King wiki](https://solo-leveling.fandom.com/wiki/Ant_King), [Beru powers](https://beebom.com/solo-leveling-beru-powers-and-abilities-explained/amp/) |
| E02 Effigy | Statue of the double dungeon: the first commandment is to kneel; everyone who prays is killed anyway; boss of the dungeon. | forced kneel (hold), a lane gate at the door, tribute paid by the kneeling, a "Reckoning" mass hold | [Statue of God](https://villains.fandom.com/wiki/Statue_of_God), [Statue summary](https://quotetheanime.com/solo-leveling/statue-of-god-wiki/) |
| E03 Rimelord | Ice elves: organised archer assassins, a red-gate commander; the Frost Monarch breathes ice, makes ice weapons, causes sleep. | frost arrows that slow, spike fields, payoff on chilled targets, boss seal, a frozen realm | [Baruka](https://solo-leveling.fandom.com/wiki/Baruka), [Sillad](https://www.sportskeeda.com/anime/who-sillad-solo-leveling-explained) |
| L02 Warchant | High orc shaman: barrier, gravitation, projected fear, hymns (blindness, giants, fire dragon), fire spells, later a support-caster shadow. | gravity crush, war chant buff to the whole board, hellfire pillar, lane collapse | [Kargalgan abilities](https://techwiser.com/who-is-kargalgan-in-solo-leveling-all-powers-and-abilities-explained/), [Tusk](https://solo-leveling-arise.fandom.com/wiki/Tusk) |
| M01 Dreadwing | Dragon emperor: a mana shout that drives weaker foes to despair and panic (it froze an army in place), breath attack, dragon form. | "Dread" mark that spreads when a marked enemy dies; fire breath through three enemies; Roar | [Antares wiki](https://solo-leveling.fandom.com/wiki/Antares), [Antares explained](https://beebom.com/who-is-antares-solo-leveling/amp/) |
| S03 Revenant | Shadow Monarch: extraction turns the fallen into soldiers; army domain strengthens all soldiers (fan figure +50%); the ruler's fear. | shadows from kills, board-wide domain passive, army-surge window where kills send shadows | [Shadow Extraction](https://solo-leveling.fandom.com/wiki/Shadow_Extraction), [Monarch's Domain](https://beebom.com/solo-leveling-monarchs-domain-explained) |

Caveats: several sources are fan explainers that disagree on small facts (Beru's healing origin, Antares's breath detail); only the broad idea of each ability was used. Nothing was copied word-for-word.

---

## 3. Balance method

Anchor (from `Config/Dice.luau` and `DICE_REBALANCE_PROPOSAL.md`): `base x shots x rate` is about 150 Common / 500-620 Rare / 2800-3950 Epic / 15000-25500 Legendary / 20000-21000 Mythic / 30000 Secret. The 7 dice keep their current base and rate unchanged (Config rows already match tier). Abilities add on top.

Tool used: **EDPS multiple** = expected damage per attack of the whole kit divided by the base hit, ignoring crit and Power Ups.
`EDPS = (1 + sum over moves of [mul x targets x procs-per-attack]) x (1 + passive dmg) x (1 + passive spd)`, with assumptions: 1 attack per second, 0.3 own kills per attack, 2.5 enemies inside any 8-stud blast, a Zone ticks for `dps x secs x 2.5 targets` per placement, team buffs and control are NOT counted (they are listed as "team value").

Budgets I used, taken from the existing entries computed the same way (R04 Rare about 2.5 / 3.8 / 6, E04/E07 Epic about 2.0 / 3.0 / 5, L04/L07 Legendary about 1.7 / 2.4 / 4, M04 Mythic about 1.6 / 2.3 / 4): control or economy dice land 20 to 30% under the pure-damage ones.

| Die | Pip 1-2 | Pip 3 | Pip 5 | Pip 7 | Pip-7 budget | Team value (not in EDPS) |
|---|---|---|---|---|---|---|
| R03 Swarmer | 1.20 | 1.98 | 2.33 | 4.6 | 6 | none (a pure swarm die, deliberately under budget) |
| E02 Effigy | 1.25 (vs armored) | 1.6 | 2.15 | 3.2 | 5 | holds + Weak 25% on the front enemy, tribute MP, Reckoning mass hold |
| E03 Rimelord | 1.0 | 1.75 | 2.45 | 3.9 | 5 | slow field, boss seal, Weak 20% on all at Tap |
| L01 Carapax | 1.40 | 1.45 | 2.15 | 3.6 | 4 | free dice each wave, up to 2 lives back, Tap burst 6x + 80% per devour |
| L02 Warchant | 1.45 | 2.05 | 2.8 | 4.4 | 4 | +15% damage to every die per wave start (and +10% teammate) |
| M01 Dreadwing | 1.80 | 2.28 | 2.6 | 3.9 | 4 | Dread: +15% damage taken from EVERY die (bosses +7.5%) |
| S03 Revenant | 1.05 | 1.5 | 1.7 | 2.7 | 4 | +10% damage +6% speed to every die (domain), boss seal, Tap shadow army |

Reading it: S03 and E02 sit lowest in raw EDPS on purpose, their value is the board-wide or lane-wide effect; L02 and M01 sit at the top edge, so tune those two down first if the sim says so.

---

## 4. Engine primitives (keep minimal)

Every move below uses vocabulary that already exists (`docs/MOVESET_AUTHORING.md`). Three tiny additions are required, all in `MovesetFx.luau` / `Moveset.luau`, none changes any existing die:

| # | Primitive | Where | Why | Fallback if refused |
|---|---|---|---|---|
| N1 | `Weak.bossMul` (default 1): the effect's `amount` is multiplied by it on a Boss | `FX.Weak` | Dread +15%, bosses +7.5% (Dreadwing); also lets Revenant's seal stay boss-safe | drop `bossMul` and give bosses the full amount (bosses stay stronger-targets; see risk 3) |
| N2 | `when = { Weakened = true }`: target currently has an active `enemy.weak` | `More.Cond` | Contagion only fires for a Dread enemy that died (Dreadwing) | use `KillA` unconditional with `chance = 0.5` (the spread then also fires for unmarked kills) |
| N3 | `when = { Held = true }`: target is frozen / rooted / stunned | `More.Cond` | Tribute (Effigy) pays only for kneeling kills | use `KillA` with `cooldown = 6` unconditional (pays on any kill) |

N2 and N3 are the same 4-line function edit. No new remotes, UI, state, or tracked entities. Specs to add: `Weak` boss halving, `KillA` with each `when`.

Verify-in-spec assumptions (existing behaviour I am relying on, not new code): (a) `Pierce` and `Dmg` effects fill `victims` so a following `Weak to = "victims"` works; (b) `Dmg shape = "Chain"` can start from a target that just died (Dreadwing contagion); (c) capstone `scale` multiplies plain `mul`, `secs`, `count`, `radius`, `amount`, `pct`, `share` and `every` on `Cd` moves like the existing entries (that is how L04 / R04 read); (d) `Emp who = "Mate"` is a no-op in Solo; (e) a `Hit` move reads the slow applied by the same hit (Rimelord assumes "always on", see ruling 7).

Config patches needed (data only, `src/server/Config/Dice.luau`), the core rows:

| Die | Patch |
|---|---|
| R03 | add `chainEvery = 3, chainCount = 1, chainMul = 0.6` (the second ant, already the printed description) |
| E02 | add `vsArmored = 1.25`; description "Slow stone bolt. +25% damage to armored enemies." |
| E03 | add `slow = 0.2, slowDuration = 1.5` (matches existing description) |
| L01 | add `targeting = "Strongest"`; description "Hits the strongest enemy. Every 5th attack: dive for 200% extra, stun 1s (not bosses)." (the old 200% / 450% text was written for a 100%-hit scale, see ruling 3) |
| L02 | description "Fire blast: the target takes 100%, enemies within 8 studs take 30%." |
| M01 | description "Breath hits the front enemy and 2 behind for 50%. Hit enemies get Dread: +15% damage taken 4s (bosses +7.5%)." |
| S03 | description "Shadow bolt. Every 15th hit: 10% current health from all enemies (bosses 2.5%)." |

---

## 5. The dice

Notation: tiers follow the engine (pip 1-2 core, 3-4 `pip3`, 5-6 `pip5`, 7 `capstone`). `Evo` rows carry `evo = 1 | 2` and are optional; they never replace earlier rows. Player lines are at most 14 words, original names. Beat markers are `"<DieId>.<move id>"` (framework section 12); attack beats come from each BRIEF.md.

### 5.1 R03 Swarmer (Rare, base 500, rate 1.0)

- Read: crimson ant-head die with mandible horns; coloured red pips; the icon's hex plate. Theme "many small bites": every effect is a small hit on MORE targets, never a big hit.
- Role: wide pressure and cleanup; weak against a lone Brute or boss (kill procs need kills, the second ant needs a second enemy).
- Synergies: Verdict (hex marks ride every small hit), Dreadwing (many hits spread Dread), Bounty (kills pay), Umbra (copies the highest pip).
- Weaknesses: single targets, bosses (only the base bite lands), board with few kills.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every 3rd attack | second ant bites another enemy | 60% |
| 3 | brood | Kill | 2 ants bite random enemies | 70% each |
| 3 | gnaw | every 5th hit | bite pierces the 2 enemies behind | 90% |
| 5 | frenzy | Summon | this die +25% attack speed | 4s |
| 5 | chitin | passive | +attack speed | 12% |
| 7 | scale | all earlier | +damage / +targets / +duration | x1.5 / x1.5 / x1.25 |
| 7 | colony | every 10s | 8 ants bite random enemies | 120% each |

```lua
R03 = {
	moves = {
		{ id = "brood", pip = 3, on = "Kill", effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.7 } } },
		{ id = "gnaw", pip = 3, on = "Nth", every = 5, effects = { { fx = "Pierce", count = 2, mul = 0.9 } } },
		{ id = "frenzy", pip = 5, on = "Summon", effects = { { fx = "Haste", who = "Self", add = 0.25, secs = 4, stacks = 1 } } },
		{ id = "chitin", pip = 5, on = "Passive", spd = 0.12 },
	},
	capstone = {
		scale = { dmg = 1.5, count = 1.5, dur = 1.25 },
		moves = {
			{ id = "colony", on = "Cd", every = 10, effects = { { fx = "Dmg", shape = "Rand", count = 8, mul = 1.2 } } },
		},
	},
},
```

Player lines: pip 3 "On kill: 2 ants bite random enemies for 70%." / "Every 5th hit: pierce 2 enemies for 90%." Pip 5 "On summon: +25% attack speed for 4s." / "Passive: +12% attack speed." Pip 7 "All earlier effects: +50% damage, +50% targets." / "Every 10s: 8 ants bite random enemies for 120%."

Evo: none (Rare).

Beats: attack `R03.windup` (ant rears), `R03.strike` (dash 1 stud + two mandible crescents), `R03.impact` (shock ring + 4 chips), `R03.second` (smaller second ant, every 3rd attack); ability `R03.brood` (two ant silhouettes flit from the corpse to two enemies), `R03.gnaw` (bite streaks through the line), `R03.frenzy` (speed chevrons + wing-buzz ring 4s), `R03.chitin` (none, static), `R03.colony` (swarm sweep of about 8 sprites, 0.9 s, dust trail).

### 5.2 E02 Effigy (Epic, base 3700, rate 0.75)

**Incomplete / Needs Work** — Prostrate describes two front enemies. In a Studio replay with six enemies, both server hits selected the same surviving front enemy. The client shows one impact per distinct recipient. The design text and server targeting still need reconciliation.

- Read: cracked grey stone die with gold fissures and praying stone hands. The theme is a gate that makes enemies stop: control plus a small tribute. The one W1 die that pays MP for control kills.
- Role: lane holder; makes every other die's shots land harder on the front enemy (Weak) and on a freeze.
- Synergies: Rimelord (Weak does not stack, strongest wins, so use one at a time; the two together cover each other's gaps), Verdict marks, Gate Hound, Deadeye (marks the strongest, the front is held), Bounty.
- Weaknesses: bosses are only slowed 30% and Weaked, not held; Root is once per enemy for life so Reckoning is a last-line move; slow rate.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice field) | passive | +damage vs armored | +25% |
| 3 | kneel | every 6s | smash front enemy; freeze it, boss slowed; it takes more damage while held | 150%, 1.5s, boss -30%, +25% |
| 3 | threshold | enemy reaches 80% of the lane (8s cd) | freeze it (boss slowed) | 1s, boss -30% |
| 5 | tribute | kill of a held enemy (1s cd) | pays MP | 0.1 summon |
| 5 | prostrate | every 9s | smash the 2 front enemies, freeze them | 80%, 1.5s |
| 5 | patience | passive | +damage | 15% |
| 7 | scale | all earlier | +damage, +duration, 25% shorter periods | x1.5, x1.25, x0.75 |
| 7 | reckoning | every 5th kill on the lane (15s cd) | root every enemy; all take more damage | 1.5s, +20% 4s |

```lua
E02 = {
	moves = {
		{
			id = "kneel",
			pip = 3,
			on = "Cd",
			every = 6,
			effects = {
				{ fx = "Dmg", shape = "Front", count = 1, mul = 1.5 },
				{ fx = "Freeze", to = "victims", secs = 1.5, bossSlow = 0.3 },
				{ fx = "Weak", to = "victims", amount = 0.25, secs = 1.5 },
			},
		},
		{ id = "threshold", pip = 3, on = "Lane", at = 0.8, cooldown = 8, effects = { { fx = "Freeze", secs = 1, bossSlow = 0.3 } } },
		{ id = "tribute", pip = 5, on = "KillA", when = { Held = true }, cooldown = 1, effects = { { fx = "MP", cost = 0.1 } } }, -- needs N3
		{
			id = "prostrate",
			pip = 5,
			on = "Cd",
			every = 9,
			effects = {
				{ fx = "Dmg", shape = "Front", count = 2, mul = 0.8 },
				{ fx = "Freeze", to = "victims", secs = 1.5, bossSlow = 0.3 },
			},
		},
		{ id = "patience", pip = 5, on = "Passive", dmg = 0.15 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, cd = 0.75 },
		moves = {
			{
				id = "reckoning",
				on = "KillA",
				every = 5,
				cooldown = 15,
				effects = {
					{ fx = "Root", to = "all", secs = 1.5 },
					{ fx = "Weak", to = "all", amount = 0.2, secs = 4 },
				},
			},
		},
	},
},
```

Player lines: pip 3 "Every 6s: smash the front enemy for 150%, freeze 1.5s, it takes +25%." / "Enemy reaches 80% of the lane: freeze 1s (8s cooldown)." Pip 5 "Killing a frozen enemy pays a tenth of a summon in MP." / "Every 9s: smash 2 front enemies for 80%, freeze 1.5s." / "Passive: +15% damage." Pip 7 "All earlier effects: +50% damage, +25% duration, 25% faster." / "Every 5th kill (15s cd): root all enemies 1.5s, +20% damage taken 4s." Boss line: "Bosses are slowed 30% instead of frozen."

Evo: none (Epic).

Beats: attack `E02.windup` (hands part 20 degrees), `E02.bolt` (slow heavy stone bolt, gold core), `E02.impact` (dust + gold crack flash + 6 chips), `E02.sink` (die sinks 0.2 then rises); ability `E02.kneel` (gold cracked ring on the ground, chevron over the enemy), `E02.threshold` (a thin gold line flashes across the lane at 80%), `E02.tribute` (gold sparkles rise into the hands), `E02.prostrate` (two rings, shorter), `E02.reckoning` (gold rune sweep across the floor 0.7 s, hands flare).

### 5.3 E03 Rimelord (Epic, base 2800, rate 1.0)

- Read: deep navy die, ice-blue glowing pips, five-spike frost crown, crystal bow. Theme: an archer commander that chills, then punishes chilled targets. Differs from Haze (W2) by a damage payoff on slowed enemies and the boss seal; the Tap adds damage, Haze's does not.
- Role: single-target damage with lane slow; best vs bosses (seal plus Weak).
- Synergies: Effigy (hold + chill), Hunter Bow (marked target), Rank (Verdict), any slow source (Cold Snap uses `Slowed`).
- Weaknesses: slow is capped at 60% (boss 50%); no AoE before the spike field; freezes only on crits.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | arrow slows | 20%, 1.5s |
| 3 | spikes | every 4th hit | ice-spike field on the target | radius 8, 4s, 30%/s, slow 30% |
| 3 | rime | crit | freeze (boss slowed) | 1.2s, boss -25% |
| 5 | coldsnap | hit on a slowed enemy | extra damage | 60% |
| 5 | holdline | boss spawn | seal its abilities, it takes more damage | 5s, +15% 5s |
| 5 | chill | passive | +attack speed | 10% |
| 7 | scale | all earlier | +damage, +duration, +radius | x1.5, x1.25, x1.25 |
| 7 | ricochet | every 6th hit | arrow chains to 4 enemies, slows them | 100%, 30% 2s |
| 7 | deepwinter | Tap, 45s cd, auto at 6 enemies or a boss | freeze all, hit all, all take more | 2s (boss -40%), 150%, +20% 6s |

```lua
E03 = {
	moves = {
		{ id = "spikes", pip = 3, on = "Nth", every = 4, effects = { { fx = "Zone", at = "Target", radius = 8, secs = 4, dps = 0.3, slow = 0.3 } } },
		{ id = "rime", pip = 3, on = "Crit", effects = { { fx = "Freeze", secs = 1.2, bossSlow = 0.25 } } },
		{ id = "coldsnap", pip = 5, on = "Hit", when = { Slowed = true }, effects = { { fx = "Dmg", shape = "Target", mul = 0.6 } } },
		{
			id = "holdline",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Seal", secs = 5 }, { fx = "Weak", amount = 0.15, secs = 5 } },
		},
		{ id = "chill", pip = 5, on = "Passive", spd = 0.1 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
		moves = {
			{
				id = "ricochet",
				on = "Nth",
				every = 6,
				effects = {
					{ fx = "Dmg", shape = "Chain", count = 4, mul = 1 },
					{ fx = "Slow", to = "victims", amount = 0.3, secs = 2 },
				},
			},
			{
				id = "deepwinter",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 2, bossSlow = 0.4 },
					{ fx = "Dmg", shape = "All", mul = 1.5 },
					{ fx = "Weak", to = "all", amount = 0.2, secs = 6 },
				},
			},
		},
	},
},
```

Player lines: pip 3 "Every 4th hit: ice spikes, 8 studs, 4s, slow 30%." / "On crit: freeze 1.2s, bosses slowed 25%." Pip 5 "Hits on slowed enemies deal +60% damage." / "Boss spawns: seal its abilities 5s, it takes +15%." / "Passive: +10% attack speed." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Every 6th hit: chain 4 enemies for 100%, slow 30%." / "Tap (45s cd): freeze all 2s, hit for 150%, +20% damage taken."

Evo: none (Epic).

Beats: attack `E03.windup` (bow draws, string pulls 0.25), `E03.arrow` (ice-blue arrow, frost trail), `E03.impact` (shard burst + snowflake ring), `E03.rimeflash` (OrnGlow pulse); ability `E03.spikes` (7 spikes erupt, ground circle), `E03.rime` (ice shell shatters), `E03.coldsnap` (extra shard flash on slowed targets), `E03.holdline` (cyan seal ring + frost cracks on the boss), `E03.ricochet` (arrow zigzag across 4 enemies), `E03.deepwinter` (fog sheet sweep, snow rain, shells on all, crown flares).

### 5.4 L01 Carapax (Legendary, base 16000, rate 1.0)

- Read: gold carapace, dark halo, translucent gold wings. Theme: grows stronger by devouring kills, regenerates the team (a life), calls free dice, then dives.
- Role: late-game solo carry and sustainer; the only W1 die that returns lives and fills the board.
- Synergies: Manacite and Soul Scythe (kill fuel), Bounty (more kills), Revenant (more kills = more shadows and devour), Verdict.
- Weaknesses: devour starts empty each match (kills only), stun does nothing to bosses, free dice appear only if there are empty cells, no AoE.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | dive (pip 1) | every 5th attack | dive on the strongest, stun (not bosses) | +200%, 1s |
| 3 | gorge | Kill | devour +1 (max 10) | +1 |
| 3 | gorgebrute | kill of a Brute | devour +1 more | +1 |
| 3 | molt | life lost (30s cd) | restore a life | 1, max 2 per match |
| 5 | brood | wave start | free dice on empty cells | 1 |
| 5 | feast | every hit | +damage per devour held | +5% each |
| 5 | wingslash | every 3rd hit | pierce the 2 behind | 80% |
| 5 | carapace | passive | +damage, +speed | 15%, 5% |
| 7 | scale | all earlier | +damage, free dice x2, +duration | x1.5, x2, x1.25 |
| 7 | apex | Tap, 45s cd, needs 3 devour, auto at 5 enemies or a boss | front enemy takes a burst, scales with devour (spent); this die +40% damage 8s | 600% + 80%/devour |

```lua
L01 = {
	meters = { devour = { max = 10 } },
	moves = {
		{
			id = "dive",
			pip = 1,
			on = "Atk",
			every = 5,
			effects = {
				{ fx = "Dmg", shape = "Target", mul = 2 },
				{ fx = "Stun", secs = 1 },
				{ fx = "Pierce", count = 2, mul = 0.5, evo = 1 },
			},
		},
		{ id = "gorge", pip = 3, on = "Kill", effects = { { fx = "Charge", key = "devour", add = 1 } } },
		{ id = "gorgebrute", pip = 3, on = "Kill", kinds = { Brute = true }, effects = { { fx = "Charge", key = "devour", add = 1 } } },
		{ id = "molt", pip = 3, on = "Leak", cooldown = 30, effects = { { fx = "Life", n = 1, cap = 2 } } },
		{
			id = "brood",
			pip = 5,
			on = "Wave",
			effects = { { fx = "Spawn", n = 1 }, { fx = "Haste", who = "All", add = 0.2, secs = 10, evo = 1 } },
		},
		{ id = "feast", pip = 5, on = "Hit", effects = { { fx = "Dmg", shape = "Target", mul = 0.01, perKey = "devour", perMul = 0.05 } } },
		{ id = "wingslash", pip = 5, on = "Nth", every = 3, effects = { { fx = "Pierce", count = 2, mul = 0.8 } } },
		{ id = "carapace", pip = 5, on = "Passive", dmg = 0.15, spd = 0.05 },
	},
	capstone = {
		scale = { dmg = 1.5, count = 2, dur = 1.25 },
		moves = {
			{
				id = "apex",
				on = "Tap",
				cooldown = 45,
				need = { key = "devour", n = 3 },
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", mul = 6, perKey = "devour", perMul = 0.8, spend = "devour" },
					{ fx = "Emp", who = "Self", add = 0.4, secs = 8 },
					{ fx = "Haste", who = "All", add = 0.25, secs = 6, evo = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "On kill: +1 devour (Brutes +2), up to 10." / "Life lost (30s cd): restore 1 life, max 2 per match." Pip 5 "Wave start: 1 free basic die appears." / "Hits deal +5% damage per devour." / "Every 3rd hit: pierce 2 enemies for 80%." / "Passive: +15% damage, +5% attack speed." Pip 7 "All earlier effects: +50% damage, 2 free dice." / "Tap (45s cd, 3 devour): 600% +80% per devour; this die +40% damage 8s."

Evo 1 (as data above): dive also pierces 2 enemies for 50%; wave start also +20% attack speed to every die for 10s; Tap also +25% attack speed to every die for 6s. Max lives and meter size are unchanged on purpose (no sim yet).

Beats: attack `L01.windup` (wings spread 0.15 s), `L01.comet` (gold-black comet arcs then dives), `L01.crater` (ring + 8 chips + crack), `L01.recoil` (wings snap down); ability `L01.dive` (bigger crater + stun stars), `L01.gorge` (crimson-gold orb from the corpse into the die, one more devour light on), `L01.molt` (green-gold plus pulse + ring), `L01.brood` (gold shockwave ring, 2 motes drop to empty cells), `L01.feast` (carapace glow scales with devour, no burst), `L01.wingslash` (wing-ribbon slash behind the target), `L01.apex` (huge dive, devour lights fire out as sparks, gold aura x1.5 for 8 s).

### 5.5 L02 Warchant (Legendary, base 15000, rate 1.0)

- Read: bone body, orange fire gems, green war-paint, tusks, fire staff. Theme: gravity plus an army song plus hellfire. A caster-support die.
- Role: AoE damage and team buff; the strongest AoE in W1 outside Revenant.
- Synergies: Mauler (stuns on the gathered clump), Manacite splash, Dreadwing (clumps spread Dread), Effigy (held targets stay in the crush), every die on the board via Chant.
- Weaknesses: single targets (crush needs a clump), bosses ignore the gather (only slowed), chant buff does not stack with itself.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | blast (pip 1) | every hit | fire splash around the target | 30%, 8 studs |
| 3 | crush | every 6th hit | pull enemies together, then blast | gather 40%, 120%, 8 studs |
| 3 | chant | wave start | every die +damage; teammate dice too | +15% 10s, mate +10% |
| 5 | pyre | every 12s | fire column on the front enemy, burns it | 70%/s, 5s, burn 40%/s |
| 5 | warcry | passive | +damage | 15% |
| 7 | scale | all earlier | +damage, +radius, +duration | x1.5, x1.25, x1.25 |
| 7 | collapse | Tap, 50s cd, auto at 8 enemies or a boss | pull the lane together, hit all, slow all | 60%, 250%, 40% 4s |

```lua
L02 = {
	moves = {
		{ id = "blast", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.3 } } },
		{
			id = "crush",
			pip = 3,
			on = "Nth",
			every = 6,
			effects = {
				{ fx = "Gather", shape = "Zone", radius = 10, frac = 0.4, maxShift = 12 },
				{ fx = "Dmg", shape = "Zone", radius = 8, mul = 1.2, self = true },
				{ fx = "Root", to = "front", secs = 2, evo = 1 },
			},
		},
		{
			id = "chant",
			pip = 3,
			on = "Wave",
			effects = {
				{ fx = "Emp", who = "All", add = 0.15, secs = 10 },
				{ fx = "Emp", who = "Mate", add = 0.1, secs = 10 },
			},
		},
		{
			id = "pyre",
			pip = 5,
			on = "Cd",
			every = 12,
			effects = {
				{ fx = "Zone", at = "Front", radius = 9, secs = 5, dps = 0.7 },
				{ fx = "Burn", to = "front", dps = 0.4, secs = 4 },
				{ fx = "Burn", to = "all", dps = 0.3, secs = 3, evo = 1 },
			},
		},
		{ id = "warcry", pip = 5, on = "Passive", dmg = 0.15 },
	},
	capstone = {
		scale = { dmg = 1.5, radius = 1.25, dur = 1.25 },
		moves = {
			{
				id = "collapse",
				on = "Tap",
				cooldown = 50,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Gather", shape = "All", frac = 0.6 },
					{ fx = "Dmg", shape = "All", mul = 2.5 },
					{ fx = "Slow", to = "all", amount = 0.4, secs = 4 },
					{ fx = "Zone", at = "Front", radius = 12, secs = 2, dps = 1.25, evo = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Every 6th hit: pull enemies together, blast 8 studs for 120%." / "Wave start: all dice +15% damage 10s, teammate +10%." Pip 5 "Every 12s: fire column on the front enemy, 70%/s, 5s." / "Passive: +15% damage." Pip 7 "All earlier effects: +50% damage, +25% radius and duration." / "Tap (50s cd): pull the lane together, hit all for 250%, slow 40%."

Evo 1 (data above, `evo = 1`): crush roots the front enemy 2s; pyre also burns every enemy 3s; collapse leaves a 2s fire field. Evo is optional and uses only existing `evo` effect flags.

Beats: attack `L02.windup` (orb flares, staff dips), `L02.bolt` (orange bolt + smoke tail), `L02.burst` (8-stud fire burst + embers + ground ring), `L02.rock` (die rocks back, tusks bob); ability `L02.crush` (ember spiral and a dark disc at the target 0.5 s, then burst), `L02.chant` (three gold-orange rings across the board 1.2 s), `L02.pyre` (column, ring, rising embers 5 s), `L02.collapse` (gravity vortex of black shard spokes, then orange blast ring + fire pillar, orb flares white).

### 5.6 M01 Dreadwing (Mythic, base 28000 (was 21000, raised 2026-12-23), rate 1.0)

- Read: ember-orange die, cream pips, charcoal bone-rib wing fins, floating dragon eye. Theme: fear as a mark. **Dread is damage-taken only, never a stun** (roster rule); it spreads when a marked enemy dies.
- Role: team amplifier; the highest-value die in a mixed deck (every other die benefits), less impressive alone.
- Synergies: Swarmer and Flurry (many hits per Dread second), Verdict (two marks stack: Dread uses `Weak`, hex is separate), Effigy (held targets keep Dread), Warchant (clumps), Revenant (domain plus Dread).
- Weaknesses: Weak does not stack with Weak (strongest wins), so it competes with Rimelord's and Effigy's Weak: Dread 15% usually wins, never adds.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | breath (pip 1) | every hit | breath hits 2 enemies behind; all three get Dread | 50%; +15% taken 4s, bosses +7.5% |
| 3 | contagion | kill of a Dread enemy | chain 2 hits to the nearest enemies, Dread jumps | 60%, Dread 4s |
| 5 | terror | every hit | Dread enemies slowed | 15%, 4s |
| 5 | dominion | passive | +damage | 15% |
| 7 | scale | all earlier | +damage, +duration | x1.5, x1.25 |
| 7 | roar | every 8th hit | every enemy gets doubled Dread; all take a hit | +30% 5s (bosses +15%), 100% |

```lua
M01 = {
	moves = {
		{
			id = "breath",
			pip = 1,
			on = "Hit",
			effects = {
				{ fx = "Pierce", count = 2, mul = 0.5 },
				{ fx = "Weak", amount = 0.15, secs = 4, bossMul = 0.5 }, -- N1
				{ fx = "Weak", to = "victims", amount = 0.15, secs = 4, bossMul = 0.5 },
			},
		},
		{
			id = "contagion",
			pip = 3,
			on = "KillA",
			when = { Weakened = true }, -- N2
			effects = {
				{ fx = "Dmg", shape = "Chain", count = 2, mul = 0.6 },
				{ fx = "Weak", to = "victims", amount = 0.15, secs = 4, bossMul = 0.5 },
			},
		},
		{ id = "terror", pip = 5, on = "Hit", effects = { { fx = "Slow", to = "victims", amount = 0.15, secs = 4 } } },
		{ id = "dominion", pip = 5, on = "Passive", dmg = 0.15 },
		-- Evo 1 Wyrmlord: Dread 20% for 5s. Evo 2 Dread Sovereign: Dread 25% for 6s. The strongest Weak wins, so these simply raise it.
		{ id = "wyrm", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Weak", amount = 0.2, secs = 5, bossMul = 0.5 } } },
		{ id = "sovereign", pip = 7, evo = 2, on = "Hit", effects = { { fx = "Weak", amount = 0.25, secs = 6, bossMul = 0.5 } } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "roar",
				on = "Nth",
				every = 8,
				effects = {
					{ fx = "Weak", to = "all", amount = 0.3, secs = 5, bossMul = 0.5 },
					{ fx = "Dmg", shape = "All", mul = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Dread enemy dies: 2 nearest take 60%, Dread jumps to them." Pip 5 "Dread enemies move 15% slower." / "Passive: +15% damage." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Every 8th hit: all enemies get +30% damage taken 5s, and take 100%." Boss line: "Bosses take half the Dread bonus."

Evo notes: Evo 1 raises Dread to 20% / 5s, Evo 2 to 25% / 6s (data above). I deliberately did not add more breath targets or a second hop in evo (effects would double-hit the same enemies, see ruling 9); the VFX beats the brief defers for evo can still read `M01.wyrm` / `M01.sovereign` markers.

Beats: attack `M01.windup` (eye flares, wings flare 0.15 s), `M01.breath` (cone stream orange to cream, 0.35 s, front 3), `M01.impact` (flame puff + embers + dread sigil), `M01.recoil` (pull back 0.2, fins flare); ability `M01.dread` (dark-orange mark sprite over each marked enemy, smaller glyph on bosses), `M01.contagion` (flame comet from the corpse to 2 enemies, small burst each), `M01.terror` (ember chain lines at marked feet, eye narrows), `M01.roar` (ring 14 studs from the die, flame crown 0.6 s, marks on every enemy).

### 5.7 S03 Revenant (Secret, base 45000 (was 30000, raised 2026-12-23), rate 1.0)

- Read: black-violet crown die, violet gems, halo ring with orbiting shard blades. Theme: the fallen join you. The only W1 die with a board-wide passive and the only one that raises allies.
- Role: end-game carry for a whole deck; the more kills, the stronger every die.
- Synergies: every kill-based die (Manacite, Soul Scythe, Carapax, Swarmer), Dreadwing (Dread is on all enemies for the army to hit), Bounty, Effigy (held enemies feed `KillA`).
- Weaknesses: its own raw damage is the lowest of the seven (EDPS 2.7 at pip 7); it needs the rest of the board to matter; shadows are small and expire (3 waves at Evo, 1 otherwise), nothing carries over.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | drain (pip 1) | every 15th hit | drain current health from all enemies | 10% (bosses 2.5%) |
| 3 | rise | every 5th kill on the lane | raise a shadow ally (a pip-1 copy of your strongest type, hits the front) | cap 3, 25% damage, until wave end |
| 3 | reckon | life lost (30s cd) | drain current health from all | 4% (bosses 1%) |
| 5 | dominion | passive | every die +damage, +speed | +10%, +6% |
| 5 | cower | boss spawn | boss takes more damage; its abilities sealed | +20% 8s, seal 4s |
| 7 | scale | all earlier | +damage, +duration, +share | x1.5, x1.25, x1.5 |
| 7 | muster | Tap, 45s cd, auto at 6 enemies or a boss | open a window of army surge | 9s |
| 7 | march | any kill during the window | a shadow hits the front enemy | 7.5% of the fallen's max health |

```lua
S03 = {
	moves = {
		{ id = "drain", pip = 1, on = "Nth", every = 15, effects = { { fx = "PctCur", shape = "All", pct = 0.1, bossMul = 0.25 } } },
		{ id = "rise", pip = 3, on = "KillA", every = 5, effects = { { fx = "Shadow", cap = 3, capEvo = 6, mul = 0.25, wavesEvo = 3 } } },
		{ id = "reckon", pip = 3, on = "Leak", cooldown = 30, effects = { { fx = "PctCur", shape = "All", pct = 0.04, bossMul = 0.25 } } },
		{ id = "dominion", pip = 5, on = "Passive", who = "All", dmg = 0.1, spd = 0.06 },
		{
			id = "cower",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Weak", amount = 0.2, secs = 8 }, { fx = "Seal", secs = 4 } },
		},
		-- Evo 1: the strongest enemy is seized and slammed. Evo 2: chained bolts, and Muster also freezes the lane.
		{
			id = "seize",
			pip = 7,
			evo = 1,
			on = "Cd",
			every = 10,
			effects = { { fx = "Pull", to = "strong", frac = 0.4, bossMul = 0 }, { fx = "Dmg", shape = "Strong", mul = 4 } },
		},
		{ id = "chainbolt", pip = 7, evo = 2, on = "Nth", every = 3, effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 1.5 } } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, share = 1.5 },
		moves = {
			{
				id = "muster",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Arise", secs = 9 }, { fx = "Freeze", to = "all", secs = 3, bossSlow = 0.5, evo = 2 } },
			},
			{ id = "march", on = "KillA", window = "arise", effects = { { fx = "ShadowHit", share = 0.075 } } },
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Every 5th kill: a shadow ally fights until wave end, max 3." / "Life lost (30s cd): drain 4% current health from all." Pip 5 "Passive: every die +10% damage, +6% attack speed." / "Boss spawns: it takes +20% damage 8s, sealed 4s." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (45s cd): 11s of surge, each kill sends a shadow for 11% max health." (pip 7 numbers: duration 9 x1.25 = 11.25 s, share 7.5% x1.5 = 11.25%.)

Evo 1: shadow cap 6, they last 3 waves, Seize every 10s. Evo 2: chain bolts every 3rd hit, Muster also freezes all 3s (bosses slowed 50%). Duel ignores evolution.

Beats: attack `S03.windup` (halo snaps flat, brightens 0.15 s), `S03.bolt` (violet-black bolt, smoke tail), `S03.impact` (black-violet burst + cross flash + ripple), `S03.absorb` (glow dips then thrusts 0.15); ability `S03.drain` (violet siphon wisps from every enemy to the die), `S03.rise` (rune circle at the kill spot, dark hand rises, a kneeling shadow sprite beside the die), `S03.reckon` (violet pulse across the lane), `S03.dominion` (14-stud ground ring with slow violet sparks, constant), `S03.cower` (black rune seal over the boss 4 s), `S03.muster` (halo grows to 3 studs, board-wide violet pulse), `S03.march` (shadow streak from the die to the fallen enemy), `S03.seize` / `S03.chainbolt` (evo only).

---

## 6. Rulings and assumptions (owner is not asked; change any)

1. All seven keep their current `base` and `rate` in `Config/Dice.luau`; only core fields and descriptions change (section 4). This keeps the rating bands intact and limits the diff to data.
2. Core behaviour (pip 1-2) is written as `pip = 1` moves where a Dice field does not exist (Carapax dive, Warchant blast, Dreadwing breath, Revenant drain). The authoring doc allows pip 1; the generated pip-1 text must be checked by `piptext.spec`.
3. The old docs list L01 "200%/450%", L02 "120%", S03 "300%" as multiples of a 100% hit on a lower base. The engine treats `mul` relative to the die's own reference hit, and the Config base already equals the rarity DPS. To avoid a 2x to 3x inflation I express them as base-100% plus extra procs (dive +200%, Warchant splash 30%).
4. Dread (M01) is implemented with the existing `Weak` effect (strongest source wins, never stacks), so it never double-counts with Rimelord or Effigy. A boss gets half through new `bossMul`. It is a mark only: nothing is frozen or stunned.
5. Roots and freezes: `Root` is once per enemy for life and never a boss, so Effigy uses repeatable `Freeze` for Kneel and Threshold and keeps `Root` for the Reckoning finisher only.
6. Effigy's "gold" is MP (this game has no separate gold); the tribute is 0.1 summons per kill of a held enemy with a 1 s cooldown and the hold period itself is the cap.
7. Rimelord's `coldsnap` is budgeted as always on (its own arrow slows every hit); `when = { Slowed = true }` is kept so other slows also count and a future change to the core slow stays safe.
8. Carapax "regeneration" is a capped life restore (max 2 per match). Evo does not raise it; the sim must check it against the lives cap (D8 in `DICE_ROSTER_V3.md`). Free dice at wave start are 1 (2 at pip 7), not the doc's 2 and 3, because each is a full pip-1 die and board space is limited.
9. Evo rows only use effect overrides that do not double-hit. A raised target count or an extra chain hop would hit the same enemies twice, so evo only raises numbers, adds a timer, or adds a freeze.
10. Warchant's `Emp who = "All"` follows `Emp`'s "strongest wins" rule (does not stack with Gate Hound or other Emp sources). `who = "Mate"` is a no-op in Solo (verify).
11. Passive rows stay within +15% damage and +12% speed, the largest values already in use (E04 +20%, R04 +12%); the REBALANCE rule "no damage or speed buffs on new abilities" is waived the same way the existing 21 entries waive it.
12. Names are original ("Kneel", "Gorge", "Dread", "Muster", "Reckoning"), no "arise", "monarch", "domain" or licensed ability names; "shards" only.
13. The numbers are first drafts for `tools/sim`: do the sim for L02 and M01 first (they sit at the top of their EDPS budgets), then S03 (lowest raw damage, depends on the board).

---

## 7. Risks

1. Three tiny engine additions (N1-N3). Without them Dreadwing and Effigy lose their identity (fallbacks listed in section 4 change behaviour).
2. Unverified assumptions (a) to (e) in section 4: if `Pierce` does not fill `victims`, Dreadwing's core Dread on the two rear enemies silently does nothing.
3. Dread on bosses: with N1 refused bosses take +15% from every die, a real boss-damage increase in W1.
4. Free dice (Carapax) and a board-wide passive (Revenant) are economy-class effects; sim them in Co-op before release (shared lives).
5. R04 Gate Hound currently runs the wrong (wind) moveset (section 1).
6. Everything is unvalidated Lua; run `Moveset.Validate()`, `piptext.spec` and the 14-word line cap before wiring.

---

## 8. Implementation notes (2026-12-16): deviations from the design above

Specs: `tests/luau/moveset_w1_new.spec.luau` (15 cases: validation, text rules, each ability's trigger and numbers, the primitives, boss halving, edge cases, determinism); existing moveset / piptext / pipabilities / match specs pass. Quick `tools/sim` run (solo, upgrade 0.5, 4 seeds, bot decks, one of the seven swapped for L07 in `L07 L04 E04 R01 C01`): mean waves base 51.3, L01 51.0, L02 50.3, M01 55.5, S03 56.5, E02 47.0, E03 48.0, R03 40.0. No die runs away; four seeds are noisy, so this is a sanity bound, not tuning.

**Engine additions** (details: MOVESET_FRAMEWORK section 14): N1 `Weak.bossMul`, N2 `when Weakened`, N3 `when Held` as designed; plus two found necessary while verifying (N4 `to = "crosser"`, N5 effect filter `weakened = true`).

**Assumptions checked against the code**

| | Result |
|---|---|
| (a) `Pierce` / `Dmg` fill `victims` | TRUE for every shape, but only within ONE move: Dreadwing's separate `terror` row (`Slow to = "victims"`) would have done nothing. Fixed with N5 (`to = "all"`, `weakened = true`). |
| (b) `Chain` from a dead target | TRUE (`from = ctx.target`, only living enemies are picked; the dead one is not hit). |
| (c) capstone scale reaches `mul`, `secs`, `count`, `radius`, `amount`, `pct`, `share`, `every` | PARTLY FALSE. Not scaled: `Pierce.mul` (so gnaw / wingslash use `Dmg shape = "Behind"`, same result, scaled), `Spawn.n`, any `every`; signature (pip 7) rows are never scaled at all (the design's S03 muster 9s x1.25 and march 7.5% x1.5 are written as their finals, 11s and 11%); `scale.cd` is read by Tap casts below pip 7 only. |
| (d) `Emp who = "Mate"` is a no-op in Solo | FALSE: it is the own board in Solo (no-op in a Duel). Harmless: the strongest Emp wins, 10% never beats the 15% on the same dice. |
| (e) a `Hit` row reads the slow of the same hit | TRUE (`Abilities.OnHit` runs before `Moveset.OnShot`). |

**Deviations per die**

- R03: gnaw is `Dmg Behind count 2 mul 0.9` (scaled by the capstone). Everything else as designed.
- E02: capstone `scale` is `{ dmg 1.5, dur 1.25 }`: the design's `cd = 0.75` is inert (see (c)). Threshold uses the new `to = "crosser"`. Latent bug seen: `E07.rescue` (Lane, default recipient) acted on `ctx.target` which is nil in a Lane move, so its Pull never landed; FIXED later the same day (the default recipient is now `ctx.target or ctx.enemy`, see DICE_MOVESETS_W2_NEW.md section 8).
- E03: capstone `scale` is `{ dmg 1.5, dur 1.25 }` (the radius scale made the pip 7 row 31 words, over the 30 word row cap; spikes stay 8 studs).
- L01: wing slash is `Behind`; the second free die at pip 7 is its own capstone row `brood2` (scale `count` would also have doubled the wing slash); Evo 1 keeps the dive bite and the wave haste but drops the Tap haste (row word cap); `feast` has `mul = 0` so a hit with no devour adds a 1 hp chip at most; `Kill` rows are this die's own killing blows (it aims at the strongest, so its devour fills slowly alone; Manacite and Soul Scythe kills do not count, only KillA would).
- L02: as designed (blast and crush `self` as written, Evo 1 root / burn all / fire field).
- M01: wyrm / sovereign raise every Dread enemy on the lane (`to = "all"`, `weakened = true`) instead of only the target, so the two enemies behind keep the raised Dread; terror slows every Dread enemy; breath uses `Behind`. The `M01.dread` mark beat has no row of its own: read it from the `M01.breath` record (`Tg` + `Ids` are the marked enemies). Contagion can cascade through a lane of Dread enemies (finite, each kill fires once).
- S03: muster is 11s and march 11% (see (c)); shadow Evo numbers (cap 6, 3 waves) are engine data only, not in the evo1 text (a template may hold no digits and the effect has no field to read them from); `scale` is `{ dmg 1.5, dur 1.25 }` (no `share`, nothing earlier uses it).

**Beats.** Every move emits the standard marker `Mv = "<Die>.<move id>"` (framework section 12), so the doc's ability beats (`R03.brood`, `E02.kneel`, `L01.apex`, `M01.roar`, `S03.muster`, ...) exist by move id; passive rows (`chitin`, `dominion`, `patience`, `warcry`, `carapace`, `chill`) emit none (static VFX). Extra id: `L01.brood2` (the pip 7 second free die). Attack beats (`windup`, `strike`, ...) stay in DiceWiring, untouched.

**Risks that need a sim before release**: Carapax free dice / lives and Revenant's board-wide passive (economy class), Dreadwing and Warchant at the top of their EDPS budgets. Co-op shared lives and Duel were not simulated.
