# World 3 new movesets: C11, C12, C13, R09, R10, R11, R12, E08, E09, L05, L06, M03, S01

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

Status: IMPLEMENTED 2026-12-16 (section 8 lists the deviations). Original status: DESIGN ONLY. No `src` edits were made; every Lua block below is paste-ready for `src/shared/Movesets/<Rarity>.luau` but has NOT been run through `Moveset.Validate()` or any spec. Written under the owner's 2026-12-16 authorisation to invent missing movesets from research of the related anime. Anime names appear only in this design note (internal); every player line and move name is an original homage and says "shards", never "tablets".

Same format and vocabulary as [DICE_MOVESETS_W1_NEW.md](DICE_MOVESETS_W1_NEW.md), [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md) and [MOVESET_FRAMEWORK.md](MOVESET_FRAMEWORK.md) section 13. Dice stats: `src/server/Config/Dice.luau`. World draft (numbers seed): [DICE_V3_W3_Dandadan.md](_archive/DICE_V3_W3_Dandadan.md). Final ids and names: [DICE_ROSTER_V3.md](DICE_ROSTER_V3.md).

---

## 1. Which W3 dice have real movesets (confirmed from `src/shared/Movesets/*.luau`)

World 3 has 16 dice: C11-C15, R09-R12, E07-E09, L05, L06, M03, S01.

| Die | Real entry? | Verdict |
|---|---|---|
| C14 Lucky Cat | yes (`Common.luau`, comment still says "Lucky Shoe") | Theme fits (refund, punt, boss luck). Comment is the old name. OK |
| C15 Shapeling | yes (comment "Fate Charm") | Fits (wager die, rerolls, variety bonus). OK |
| E07 Grasp | yes (comment "Psi Orbit") | Fits the psychic-hand die. OK. Note: E07 owns pull + root + gravity well + throw, so the new C12 and L05 avoid those |
| C11, C12, C13, R09, R10, R11, R12, E08, E09, L05, L06, M03, S01 | NO | Run the generic `PipTiers` placeholder. `Secret.luau` is empty. These are the 13 designed here |

Wrong / mismatched entries found (not fixed, no src edits):

1. **`Legendary.luau` key `L04` is the old "Beam Line (Spiral Town)" row-fire moveset**, but L04 is now Dream Rail (World 2, `rowFill` +40% row damage, `Config/Dice.luau` line 485). The moves fire (periodic All beam, crit bore, row Emp) but the theme does not match the Dream Rail description and its beams duplicate the S01 idea. Needs a rewrite in the World 2 batch. I did not reuse it for S01.
2. Stale names in comments of C14, C15, E07 (above). Cosmetic.
3. Config `description` text of the 13 dice carries the old W3 draft numbers ("Gaze 130%", "Punch 260%", "Beam 120%", "Pierce 100%/100%"). These are NOT consistent with the rarity DPS anchor, see ruling 2 and the patch table (section 4).

---

## 2. Research (internal; sources)

| Die | What the source shows | Mechanic taken | Sources |
|---|---|---|---|
| C11 Hustle | The speed curse: huge speed, "five actions in one beat", costs the body. | speed stacks that decay fast; speed is handed to neighbours; a burst when a life is lost | [Okarun powers](https://www.sportskeeda.com/anime/what-okarun-s-powers-dandadan-his-abilities-explained), [Beebom Okarun](https://beebom.com/dandadan-okarun-power-abilities-explained/) |
| C12 Telekin | Psychokinesis made visible as giant hands that shove and hold things by their aura. | small shove, a palm slam that marks, a grab of the biggest | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters), [Momo powers](https://beebom.com/dandadan-momo-ayase-powers-abilities-explained/) |
| C13 Paper Tag | Exorcism done with enchanted paper charms, no innate power. | tag = damage-taken mark, boss seal, tags are cheap and spread | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| R09 Silkflip | A dancer spirit's agility and prehensile hair, taken on by a classmate. | hair whip chains, flip kick through a line, binding knot (Link) | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| R10 Maleye | An evil eye that grants grudge-shaped constructs; hot water suppresses it, cold revives it. | stacked curse, big bonus vs Burning (the "hot water" turn is a payoff), stored damage returns | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters), [Evil Eye](https://sportskeeda.com/anime/who-evil-eye-dandadan-the-yokai-s-identity-explained) |
| R11 Bassline | A girl whose singing controls gravity. | gravity wells that slow, heavy notes, a lane-wide crescendo freeze | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| R12 Brolly | Umbrella powers carried by a dead sibling's spirit. | thrown umbrella pierces a line, comes back after a kill, shelters the neighbours | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| E08 Dissonance | Six tulpas in the music-room portraits that attack bad piano playing at 2 a.m. | note meter, six portraits strike at once, a chill | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| E09 Snapfist | A tiny mercenary of a shrimp-like species: rapid punches, big durability, unusually weak for his kind. | slow huge punch, bubble shock, stun, bonus vs big enemies | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| L05 Gigabot | A giant kaiju-shaped mechanical suit piloted by an alien. | stomp splash, lane shockwave, aftershock on kills, armed evo | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |
| L06 Phantom | The soul leaves the body; the body stays and the spirit acts. | ghost echo repeats shots; "out of body" speed windows; evo second ghost | [Okarun powers](https://www.sportskeeda.com/anime/what-okarun-s-powers-dandadan-his-abilities-explained) |
| M03 Hellrush | The full cursed form, kept sane by psychic steadying; a speed no one can match, with a cost. | stacks to a guaranteed crit, lane dash, leash (a teammate is steadied) | [Okarun powers](https://www.sportskeeda.com/anime/what-okarun-s-powers-dandadan-his-abilities-explained), [gamepressure](https://www.gamepressure.com/newsroom/dandadan-we-explain-who-trubo-granny-is-and-what-okaruns-powers-a/zf73bc) |
| S01 Abductor | The abduction fleet and tractor beams that start the story; thought-shaped alien tech. | beam zone that gathers, boss seal, tractor lift, evo armada then hull | [Characters list](https://en.wikipedia.org/wiki/List_of_Dandadan_characters) |

Caveats: sources conflict on small limits (how many times the speed form can be used, double-curse effects); only the broad idea of each ability was used. Wikipedia lists no specific powers for Vamola's suit or for the alien race, so L05 and S01 mechanics are my inventions on the stated theme. Nothing was copied word for word.

---

## 3. Balance method

Same as W1 (section 3 of the W1 doc): `base x shots x rate` anchors (Common 150, Rare 500, Epic 2800-3950, Legendary 15000-25500, Mythic 20000-21000, Secret 30000) are unchanged. **EDPS multiple** = expected damage per second of the whole kit divided by the die's base DPS, ignoring crit and Power Ups: `(1 + sum of [mul x targets x procs/s per attack-second]) x (1 + passive dmg) x (1 + passive spd)`; assumptions: 1 attack per second, 0.3 own kills per attack, 2.5 enemies inside any 8-stud blast, 1.5 other enemies inside 10 studs, 4 enemies on the lane for `All`, a Zone ticks `dps x secs x 2.5`, team buffs and control are NOT counted. For slow dice (E09, S01) `Cd` and `Tap` values are divided by the die's rate, because `mul` is relative to one hit.

Budgets (from W1 entries and the existing Commons computed the same way): Common about 1.0 / 1.5 / 1.85 / 2.7 (pip 1-2 / 3 / 5 / 7); Rare 1.2-1.6 / 2.0-2.4 / 2.5-3.0 / 4.2-6; Epic 1.2-1.5 / 1.6-2.0 / 2.0-2.5 / 3.2-5; Legendary 1.45 / 2.4 / 2.8 / 4-4.4; Mythic 1.6 / 2.3 / 2.9 / 4; Secret 1.2 / 1.8 / 2.4 / 4. Control and team dice sit 20-30% under the pure-damage ones.

| Die | Pip 1-2 | Pip 3 | Pip 5 | Pip 7 | Pip-7 budget | Team value (not in EDPS) |
|---|---|---|---|---|---|---|
| C11 Hustle | 1.16 | 1.51 | 1.64 | 2.5 | 2.7 | neighbours +12% attack speed 3s per kill |
| C12 Telekin | 1.00 | 1.44 | 1.79 | 2.5 | 2.7 | slam marks Weak 10% 3s, pulls |
| C13 Paper Tag | 1.00 | 1.28 | 1.40 | 1.6 | 2.0 (support die, deliberately low) | Weak 8% on its target ALWAYS, boss seal, Tap Weak 30% all |
| R09 Silkflip | 1.60 | 2.2 | 3.0 | 4.5 | 5 | Link shares 30% of every hit to 3 enemies, bind 1.2s |
| R10 Maleye | 1.20 | 2.1 | 2.7 | 3.7 | 5 | Curse +8%/stack (max 24%) to all dice, stored damage returns |
| R11 Bassline | 1.44 | 2.1 | 2.3 | 3.7 | 4.2 | slow fields, Weak 12% on slowed, row +10% speed, Tap freeze |
| R12 Brolly | 1.55 | 2.5 | 2.55 | 3.8 | 4.2 | neighbours +8% damage, +20% speed per wave |
| E08 Dissonance | 1.50 | 1.65 | 1.9 | 3.1 | 3.5 | lane slow 20% per recital |
| E09 Snapfist | 1.30 | 1.7 | 1.8 | 3.1 | 3.5 | Weak 15% on every punched enemy, stuns |
| L05 Gigabot | 1.45 | 1.93 | 2.3 | 3.4 | 4.0 | lane knock-back, boss slow, Tap stun 2s |
| L06 Phantom | 1.40 | 2.25 | 2.6 | 4.1 | 4.2 | teammate +20% speed each wave |
| M03 Hellrush | 1.62 | 2.1 | 2.65 | 4.3 | 4.0 | leash: teammate +20% speed 8s |
| S01 Abductor | 1.17 | 1.8 | 2.4 | 3.9 | 4.0 | boss seal + Weak 25%, teammate +15% damage, MP trickle |

Reading it: M03 (top edge) and L06 are the dice to sim first. C13 and R11 are intentionally under raw damage, their value is the debuff / field. Ordering is consistent with W1 (Revenant 2.7, Dreadwing 3.9, Warchant 4.4).

---

## 4. Engine primitives (keep minimal)

**New primitives required: none.** Every move uses vocabulary in `MOVESET_AUTHORING.md`. Reused W1 additions:

| # | Primitive | Status | Used by |
|---|---|---|---|
| N2 | `when = { Weakened = true }` | **Already in the engine** (`MovesetFx.luau` line 53 lists `Weakened` and `Held`) | C13 scribe |
| N3 | `when = { Held = true }` | already in the engine | not needed here |
| N1 | `Weak.bossMul` | not in the engine (W1 asks for it); NOT needed here | not used |

If a future owner wants true lane abduction (enemies removed from the lane 3s), it would be `W3-N1 Abduct {secs}` (a boss-safe hold plus untargetable); I did NOT add it, S01 uses `Freeze` + `PctMax` as the draft's fallback.

Verify-in-spec assumptions (existing behaviour I rely on, not new code):

- (a) `Kill` + `when = { Weakened = true }` reads the dead enemy's state at the moment of death (C13 scribe). Fallback: `chance = 0.5` without `when`.
- (b) `Haste` `who = "Nei"` and `who = "Self"` exist and `stacks` caps the count per source (C11, M03, R12). Haste `add` scales with `capstone.scale.buff`.
- (c) A second `Curse` on the same enemy from another effect adds a stack of its own `store` rather than replacing (R10 grudge). Fallback: raise `stacks` of the core curse to 4 and drop `grudge` store.
- (d) `Dmg Zone ... self = true` includes the target; without it the target is excluded (R12/L05 splash use the excluded form).
- (e) `Seal` and `Weak` applied `to = "all"` skip non-bosses for Seal (C13 Tap).
- (f) `Charge` with `grant = {every, key}` works with a `Hit` move using `spend` (C01 pattern) and with `after` on a following move (E08).
- (g) `Pull to = "all"` iterates a snapshot (the engine notes say it does) and `bossMul = 0` skips bosses (L05 tremor).
- (h) `Tap` with `auto` and no `pick` casts on the front enemy.
- (i) `Dmg shape = "Rand"` and `"Pierce"` respect `capstone.scale.count` (only `count` fields are scaled).

Config patches needed (data only, `src/server/Config/Dice.luau`):

| Die | Patch |
|---|---|
| C11 | description "Bolt 100%. Each hit +4% attack speed, max 5 stacks, 2s." (unchanged, now a `pip = 1` move) |
| C12 | unchanged; shove is a `pip = 1` move |
| C13 | unchanged; tag is a `pip = 1` move |
| R09 | unchanged text "Whip 100%, chains to 1 more enemy for 60%."; chain is a `pip = 1` move |
| R10 | description "Gaze 100%. Curse: +8% damage taken 4s, 3 stacks." (130% removed, ruling 2) |
| R11 | description "Note 100%. Every 4th shot: heavy note, 8 studs 70%, slow 25%." (90% removed) |
| R12 | description "Throw 100% to the front enemy and 55% to the next." (was 100/100) |
| E08 | description "Hit 100%, +1 note (max 6). At 6 notes: six ghosts strike random enemies for 50%, notes reset." (was 90%) |
| E09 | `base = 7280`, `rate = 0.40` (DPS 2912, anchor kept); description "Slow heavy punch, then a bubble hits enemies within 5 studs for 20%." |
| L05 | description "Stomp: the target takes 100%, enemies within 10 studs take 30%." (was 130% on everything) |
| L06 | unchanged "Shot 100%. Ghost echo repeats every shot at 40%." |
| M03 | description "Slash 100%. Each hit +5% attack speed, max 12 stacks. Every 12th hit: next shot crits." (see ruling 5) |
| S01 | description "Beam 100%, pulls target back 5% (Boss 1%). Every 12th hit: lift, pull 30% (never Boss), +200%." (120% removed, ruling 2) |

---

## 5. The dice

Notation as W1: pip 1-2 core, pip 3-4 `pip3`, pip 5-6 `pip5`, pip 7 `capstone`. `Evo` rows carry `evo = 1 | 2`. Player lines are at most 14 words. Beat markers are `"<DieId>.<move id>"`; attack beats follow the die's look (icon colours).

### 5.1 C11 Hustle (Common, base 150, rate 1.0)

- Read (icon): navy charm bag, gold lightning, pink ribbon and tassel. Theme "speed as a gift": its own speed stacks decay in 2s, and every kill hands a burst to the neighbours.
- Role: row starter and chain-booster; best in the middle of a full row of cheap dice.
- Synergies: Hustle next to Mauler or Deadeye (relay is on the neighbours), Fate Charm. Differs from M03 Hellrush (self stacks to crit, never relays) and from W1 Flurry (kill haste self only).
- Weaknesses: needs kills to relay, alone it is a plain bolt; stack lifetime 2s so a miss streak drops it.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | surge (pip 1) | every hit | own attack speed up | +4% per stack, 5 stacks, 2s |
| 3 | dash | every 7th hit | pierce 3 enemies behind | 70% |
| 3 | relay | Kill | neighbours get speed | +12% 3s |
| 5 | pace | passive | +attack speed | 10% |
| 5 | scramble | life lost | this die speeds up | +50% 4s |
| 7 | scale | all earlier | +damage / +buff / +duration | x1.5 / x1.5 / x1.25 |
| 7 | lap | every 10s | hit every enemy, short surge | 90%, +20% 3s |

```lua
C11 = {
	moves = {
		{ id = "surge", pip = 1, on = "Hit", effects = { { fx = "Haste", who = "Self", add = 0.04, secs = 2, stacks = 5 } } },
		{ id = "dash", pip = 3, on = "Nth", every = 7, effects = { { fx = "Pierce", count = 3, mul = 0.7 } } },
		{ id = "relay", pip = 3, on = "Kill", effects = { { fx = "Haste", who = "Nei", add = 0.12, secs = 3, stacks = 1 } } },
		{ id = "pace", pip = 5, on = "Passive", spd = 0.10 },
		{ id = "scramble", pip = 5, on = "Leak", effects = { { fx = "Haste", who = "Self", add = 0.5, secs = 4, stacks = 1 } } },
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "lap",
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Dmg", shape = "All", mul = 0.9 },
					{ fx = "Haste", who = "Self", add = 0.2, secs = 3, stacks = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 7th hit: pierce 3 enemies for 70%." / "On kill: neighbours +12% attack speed for 3s." Pip 5 "Passive: +10% attack speed." / "Life lost: +50% attack speed for 4s." Pip 7 "All earlier effects: +50% damage, +50% buffs, +25% duration." / "Every 10s: hit every enemy for 90%, +20% speed 3s."

Evo: none (Common). Beats: attack `C11.windup` (pink speed lines on the charm), `C11.bolt`, `C11.impact`; ability `C11.surge` (tassel flick per stack, up to 5), `C11.dash` (yellow zig-zag streak through 3), `C11.relay` (gold spark hops to the neighbours), `C11.pace` (static), `C11.scramble` (pink ring + shake), `C11.lap` (full-lane flash line).

### 5.2 C12 Telekin (Common, base 150, rate 1.0)

- Read: pink orb, purple palm, cyan crescent shock arcs. Theme "the shove": small control, a marking slam, a grab of the biggest. No stun until pip 7.
- Role: crowd manager and debuffer; the Common with the most control, lowest raw damage.
- Synergies: any Zone die (the slam bunches targets, the hand holds the strongest in the blast), Hunter Bow, Grasp (do not pair two pullers on one lane).
- Weaknesses: bosses (pull is 25%, grab never), small damage.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | shove (pip 1) | every 5th hit | pull target back | 4% (boss 1%) |
| 3 | slam | every 4th hit | palm blast + mark | 70%, 6 studs; +10% taken 3s |
| 3 | rescue | enemy reaches 75% of the lane (6s cd) | pull it back | 6% (never boss) |
| 5 | snatch | every 8s | grab the strongest, pull, hit | 12% (never boss), 150% |
| 5 | focus | passive | +damage | 10% |
| 7 | scale | all earlier | +damage, +pull, +duration | x1.5 / x1.5 / x1.25 |
| 7 | crush | Tap, 35s cd, auto at 6 enemies or a boss | two hands close: big hit, blast, stun | 500%, 150% 8 studs, 1.5s |

```lua
C12 = {
	moves = {
		{ id = "shove", pip = 1, on = "Nth", every = 5, effects = { { fx = "Pull", frac = 0.04, bossMul = 0.25 } } },
		{
			id = "slam",
			pip = 3,
			on = "Nth",
			every = 4,
			effects = {
				{ fx = "Dmg", shape = "Zone", radius = 6, mul = 0.7, self = true },
				{ fx = "Weak", to = "victims", amount = 0.10, secs = 3 },
			},
		},
		{ id = "rescue", pip = 3, on = "Lane", at = 0.75, cooldown = 6, effects = { { fx = "Pull", frac = 0.06, bossMul = 0 } } },
		{
			id = "snatch",
			pip = 5,
			on = "Cd",
			every = 8,
			effects = {
				{ fx = "Pull", to = "strong", frac = 0.12, bossMul = 0 },
				{ fx = "Dmg", shape = "Strong", mul = 1.5 },
			},
		},
		{ id = "focus", pip = 5, on = "Passive", dmg = 0.10 },
	},
	capstone = {
		scale = { dmg = 1.5, frac = 1.5, dur = 1.25 },
		moves = {
			{
				id = "crush",
				on = "Tap",
				pick = "Enemy",
				cooldown = 35,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Pick", mul = 5 },
					{ fx = "Dmg", shape = "Zone", radius = 8, mul = 1.5 },
					{ fx = "Stun", to = "pick", secs = 1.5 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 4th hit: palm blast 6 studs for 70%, +10% damage taken." / "Enemy reaches 75% of the lane: pull it back 6% (6s cooldown)." Pip 5 "Every 8s: grab the strongest, pull back 12%, hit for 150%." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage, +50% pull, +25% duration." / "Tap (35s cd): hit 500%, blast 8 studs 150%, stun 1.5s."

Evo: none. Beats: attack `C12.windup` (palm opens), `C12.slap` (pink palm, cyan arc), `C12.impact` (ring); ability `C12.shove`, `C12.slam` (palm print on ground, 6-stud ring, mark chevron), `C12.rescue` (thin cyan line at 75%), `C12.snatch` (big hand closes on the strongest), `C12.crush` (two palms close from the sides, white flash, stars).

### 5.3 C13 Paper Tag (Common, base 130, rate 1.0)

- Read: cream scroll with a red spiral seal. Theme "tag and seal": the whole Common tier's debuffer. Marks its target for every die, seals bosses, nothing else.
- Role: support; sits beside the strongest damage dice. Deliberately the lowest EDPS of the three W3 Commons.
- Synergies: any die that hits the front hard (C12 slam, E09 punch), R09 Link, L06. Weak does not stack with another Weak (strongest wins): Paper Tag's 8% is the floor, others win when bigger.
- Weaknesses: no strong own damage; Weak is wasted if another die already applies a bigger one.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | tag (pip 1) | every hit | target takes more from all dice | +8% 3s |
| 3 | scatter | every 4th hit | chain 2 enemies and tag them | 50%, +8% 3s |
| 3 | scribe | kill of a tagged enemy | this die speeds up | +15% 2.5s, 2 stacks |
| 5 | seal | boss spawn | seal abilities, it takes more | 4s, +15% 4s |
| 5 | ink | passive | +damage | 10% |
| 7 | scale | all earlier | +damage, +duration | x1.5 / x1.25 |
| 7 | rain | Tap, 40s cd, auto at 6 enemies or a boss | tag all, hit all, seal bosses | +30% 6s, 50%, 4s |

```lua
C13 = {
	moves = {
		{ id = "tag", pip = 1, on = "Hit", effects = { { fx = "Weak", amount = 0.08, secs = 3 } } },
		{
			id = "scatter",
			pip = 3,
			on = "Nth",
			every = 4,
			effects = {
				{ fx = "Dmg", shape = "Chain", count = 2, mul = 0.5 },
				{ fx = "Weak", to = "victims", amount = 0.08, secs = 3 },
			},
		},
		{ id = "scribe", pip = 3, on = "Kill", when = { Weakened = true }, effects = { { fx = "Haste", who = "Self", add = 0.15, secs = 2.5, stacks = 2 } } },
		{
			id = "seal",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Seal", secs = 4 }, { fx = "Weak", amount = 0.15, secs = 4 } },
		},
		{ id = "ink", pip = 5, on = "Passive", dmg = 0.10 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "rain",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Weak", to = "all", amount = 0.30, secs = 6 },
					{ fx = "Dmg", shape = "All", mul = 0.5 },
					{ fx = "Seal", to = "all", secs = 4 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 4th hit: chain 2 enemies for 50%, tag them." / "Killing a tagged enemy: +15% attack speed for 2.5s." Pip 5 "Boss spawns: seal its abilities 4s, it takes +15%." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (40s cd): all enemies +30% damage taken 6s, hit 50%."

Evo: none. Beats: attack `C13.windup` (scroll spins), `C13.tagfly` (flat paper strip, red glow), `C13.stamp` (red seal flash on the enemy); ability `C13.tag` (small red spiral over the enemy), `C13.scatter` (2 strips arc to the chain targets), `C13.scribe` (red ink swirl on the die), `C13.seal` (boss gets a big spiral seal 4s), `C13.rain` (talismans rain over the whole lane 0.8s, every enemy stamped).

### 5.4 R09 Silkflip (Rare, base 500, rate 1.0)

- Read: pink bow with a violet gem and a curling tail. Theme "hair and flip": whips that chain, a flip kick that goes through a line, and a knot that ties enemies together so hits share. Link (damage sharing) is unique to this die in W3; W1 has no Link.
- Role: line cleaner and a team amplifier through Link; strong into medium crowds.
- Synergies: area dice (a shared 30% hit multiplies their splash), Poison / Burn dice (the link does not carry DoTs, but it carries direct hits), Verdict.
- Weaknesses: one enemy, bosses (never linked, only slowed by Bind 20%).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | whip (pip 1) | every hit | chain to 1 more enemy | 60% |
| 3 | flip | every 4th attack | flip kick: 3 enemies behind | 80% |
| 3 | bind | every 7th hit | freeze target (boss slowed) | 1.2s, 20% |
| 5 | knot | every 5th hit | link target and 2 neighbours, share hits | 30%, 4s |
| 5 | agile | passive | +attack speed | 12% |
| 7 | scale | all earlier | +damage, +duration, +share | x1.5 / x1.25 / x1.5 |
| 7 | ballet | Tap, 30s cd, auto at 5 enemies or a boss | seven strikes at random enemies | 130% each |

```lua
R09 = {
	moves = {
		{ id = "whip", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Chain", count = 1, mul = 0.6 } } },
		{ id = "flip", pip = 3, on = "Atk", every = 4, effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.8 } } },
		{ id = "bind", pip = 3, on = "Nth", every = 7, effects = { { fx = "Freeze", secs = 1.2, bossSlow = 0.2 } } },
		{ id = "knot", pip = 5, on = "Nth", every = 5, effects = { { fx = "Link", count = 3, share = 0.3, secs = 4 } } },
		{ id = "agile", pip = 5, on = "Passive", spd = 0.12 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, share = 1.5 },
		moves = {
			{
				id = "ballet",
				on = "Tap",
				cooldown = 30,
				auto = { enemies = 5, boss = true },
				effects = { { fx = "Dmg", shape = "Rand", count = 7, mul = 1.3 } },
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 4th attack: flip kick, 3 enemies behind take 80%." / "Every 7th hit: bind the target 1.2s, bosses slowed 20%." Pip 5 "Every 5th hit: link 3 enemies, they share 30% of hits." / "Passive: +12% attack speed." Pip 7 "All earlier effects: +50% damage, +50% shared, +25% duration." / "Tap (30s cd): seven strikes at random enemies for 130%."

Evo: none. Beats: attack `R09.windup` (bow loosens, hair coils), `R09.whip` (pink ribbon crack), `R09.impact` (ribbon snap + star), `R09.second` (second whip to the chain target); ability `R09.flip` (die somersaults 0.25s, cyan-pink arc behind the target), `R09.bind` (ribbon wraps the enemy, white knot flash), `R09.knot` (three enemies joined by a pink line 4s), `R09.agile` (static), `R09.ballet` (seven ribbon strikes, a spin and a petal burst).

### 5.5 R10 Maleye (Rare, base 500, rate 1.0)

- Read: purple eyelid, yellow slit eye, six crystal spikes, two hex gems. Theme "the grudge": stacked curse plus a Burn payoff (the hot-water rule turned into a combo). Curse (not Weak) is the W3 debuff; it does not collide with Weak sources.
- Role: single-target pressure with a rising debuff; the best Rare on Brutes and bosses.
- Synergies: Burn dice (R05 Haze is not Burn; Warchant, E04 Ardent burn), Silkflip Link (curse is carried by the shared hits), Verdict.
- Weaknesses: no AoE until steam; curse needs several hits on the same enemy; needs burning targets for the scald bonus.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | gaze (pip 1) | every hit | target takes more from all dice | +8% per stack, 4s, 3 stacks |
| 3 | scald | hit on a Burning enemy | extra damage | +40% |
| 3 | steam | every 6s | steam blast, then burn all hit | 80%, 8 studs; 30%/s 3s |
| 5 | grudge | every 8s | strongest gets a heavy curse that stores damage | +15% 5s; 50% returns |
| 5 | spite | passive | +damage | 12% |
| 7 | scale | all earlier | +damage, +duration | x1.5 / x1.25 |
| 7 | omen | Tap, 40s cd, auto at 5 enemies or a boss | the strongest is crushed under a curse | +50% 6s, 40% returns, 300% hit |

```lua
R10 = {
	moves = {
		{ id = "gaze", pip = 1, on = "Hit", effects = { { fx = "Curse", amount = 0.08, secs = 4, stacks = 3 } } },
		{ id = "scald", pip = 3, on = "Hit", when = { Burning = true }, effects = { { fx = "Dmg", shape = "Target", mul = 0.4 } } },
		{
			id = "steam",
			pip = 3,
			on = "Cd",
			every = 6,
			effects = {
				{ fx = "Dmg", shape = "Zone", radius = 8, mul = 0.8, self = true },
				{ fx = "Burn", to = "victims", dps = 0.3, secs = 3 },
			},
		},
		{
			id = "grudge",
			pip = 5,
			on = "Cd",
			every = 8,
			effects = { { fx = "Curse", to = "strong", amount = 0.15, secs = 5, stacks = 1, store = 0.5 } },
		},
		{ id = "spite", pip = 5, on = "Passive", dmg = 0.12 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "omen",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Curse", to = "strong", amount = 0.5, secs = 6, stacks = 1, store = 0.4 },
					{ fx = "Dmg", shape = "Strong", mul = 3 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Hits on burning enemies deal +40% damage." / "Every 6s: steam blast 8 studs for 80%, burn 30%/s 3s." Pip 5 "Every 8s: curse the strongest, +15% damage taken, 50% returns." / "Passive: +12% damage." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (40s cd): strongest takes +50% 6s, hit 300%, 40% returns."

Evo: none. Beats: attack `R10.windup` (eyelid lifts), `R10.gaze` (slow purple beam, yellow core), `R10.impact` (hex gem flash + eye sigil); ability `R10.curse` (small purple eye over the enemy per stack), `R10.scald` (orange flash on the burning target), `R10.steam` (white-violet steam ring + burn embers), `R10.grudge` (large eye opens above the strongest, thread returns to the die at the end), `R10.omen` (giant eye over the target 1 s, crack of light, curse pulse).

### 5.6 R11 Bassline (Rare, base 500, rate 1.0)

- Read: periwinkle note on a ring pad with two downward arrows. Theme "gravity": every effect slows, nothing damages much. Its special move is the lane-wide Wave-start slow and the Weak on slowed enemies.
- Role: lane slower; strongest when the other dice already have many hits to spend on slowed enemies.
- Synergies: Rimelord and Cold Snap (the same `Slowed` tag), Effigy, Kneel; Haze (slow stacks do not stack, strongest wins; use one slow per window).
- Weaknesses: raw damage; slow is capped at 60% (boss 50%), and a boss ignores the freeze (slowed 40%).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | heavy (pip 1) | every 4th shot | heavy note blast, slows | 70%, 8 studs; 25% 1.5s |
| 3 | well | every 8s | gravity field on the front enemy | 9 studs 4s, 50%/s, slow 35% |
| 3 | weight | hit on a slowed enemy | it takes more from every die | +12% 2s |
| 5 | crescendo | wave start | slow every enemy | 15% 4s |
| 5 | rhythm | passive | row +attack speed | 10% |
| 7 | scale | all earlier | +damage, +duration, +radius | x1.5 / x1.25 / x1.25 |
| 7 | finale | Tap, 45s cd, auto at 6 enemies or a boss | freeze all (boss slowed), hit all | 2s, 40%; 200% |

```lua
R11 = {
	moves = {
		{
			id = "heavy",
			pip = 1,
			on = "Nth",
			every = 4,
			effects = {
				{ fx = "Dmg", shape = "Zone", radius = 8, mul = 0.7, self = true },
				{ fx = "Slow", to = "victims", amount = 0.25, secs = 1.5 },
			},
		},
		{ id = "well", pip = 3, on = "Cd", every = 8, effects = { { fx = "Zone", at = "Front", radius = 9, secs = 4, dps = 0.5, slow = 0.35 } } },
		{ id = "weight", pip = 3, on = "Hit", when = { Slowed = true }, effects = { { fx = "Weak", amount = 0.12, secs = 2 } } },
		{ id = "crescendo", pip = 5, on = "Wave", effects = { { fx = "Slow", to = "all", amount = 0.15, secs = 4 } } },
		{ id = "rhythm", pip = 5, on = "Passive", who = "Row", spd = 0.10 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
		moves = {
			{
				id = "finale",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 2, bossSlow = 0.4 },
					{ fx = "Dmg", shape = "All", mul = 2 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 8s: gravity field 9 studs, 4s, 50%/s, slow 35%." / "Hitting a slowed enemy: it takes +12% damage 2s." Pip 5 "Wave start: slow every enemy 15% for 4s." / "Passive: its whole row +10% attack speed." Pip 7 "All earlier effects: +50% damage, +25% duration and radius." / "Tap (45s cd): freeze all 2s, bosses slowed 40%, hit 200%."

Evo: none. Beats: attack `R11.windup` (pad ring lights), `R11.note` (periwinkle note arcs), `R11.impact` (ring pulse, arrows dip); ability `R11.heavy` (big note stamps, 8-stud ring, two arrows push down), `R11.well` (floor disc with falling arrows 4s), `R11.weight` (small blue weight icon on the enemy), `R11.crescendo` (blue wave across the lane), `R11.rhythm` (static), `R11.finale` (huge chord, white flash, frost-blue shells, shake).

### 5.7 R12 Brolly (Rare, base 500, rate 1.0)

- Read: green umbrella, bone ribs, gold tips, gold raindrops. Theme "line and shelter": spear-like throw through a line of enemies, returns after kills, shelters its neighbours. The rain zone only appears at pip 7 so R11 stays the Rare slow-field die.
- Role: pierce line damage with a neighbour support die (the only Rare passive that boosts neighbours' damage).
- Synergies: any die beside it (shelter), Hustle, Gate Hound; Wave-start Haste works best on a die with a short cooldown.
- Weaknesses: lone enemies (pierce does nothing), no slow before pip 7.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | throw (pip 1) | every hit | pierce the enemy behind | 55% |
| 3 | skewer | every 4th hit | pierce 3 enemies behind | 100% |
| 3 | return | Kill | umbrella returns, random enemy | 70% |
| 5 | shelter | wave start | neighbours attack faster | +20% 6s |
| 5 | canopy | passive | neighbours +damage; own +vs Brutes | +8%; +15% |
| 7 | scale | all earlier | +damage, +duration | x1.5 / x1.25 |
| 7 | ghosts | Tap, 40s cd, auto at 5 enemies or a boss | phantom umbrellas pierce, then rain | 120% x5; 50%/s 5s, slow 25% |

```lua
R12 = {
	moves = {
		{ id = "throw", pip = 1, on = "Hit", effects = { { fx = "Pierce", count = 1, mul = 0.55 } } },
		{ id = "skewer", pip = 3, on = "Nth", every = 4, effects = { { fx = "Pierce", count = 3, mul = 1.0 } } },
		{ id = "return", pip = 3, on = "Kill", effects = { { fx = "Dmg", shape = "Rand", count = 1, mul = 0.7 } } },
		{ id = "shelter", pip = 5, on = "Wave", effects = { { fx = "Haste", who = "Nei", add = 0.2, secs = 6, stacks = 1 } } },
		{ id = "canopy", pip = 5, on = "Passive", who = "Nei", dmg = 0.08, vs = { Brute = 0.15 } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "ghosts",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", count = 5, mul = 1.2 },
					{ fx = "Zone", at = "Front", radius = 10, secs = 5, dps = 0.5, slow = 0.25 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 4th hit: pierce 3 enemies behind for 100%." / "On kill: the umbrella returns, hits a random enemy for 70%." Pip 5 "Wave start: neighbouring dice +20% attack speed for 6s." / "Passive: neighbours +8% damage, own +15% vs Brutes." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (40s cd): 5 hits of 120%, then rain 50%/s, slow 25%."

Evo: none. Beats: attack `R12.windup` (umbrella spins open), `R12.throw` (green umbrella flies and spins), `R12.impact` (gold drops burst); ability `R12.skewer` (umbrella bores through three, bone ribs flash), `R12.return` (umbrella boomerangs back to the die), `R12.shelter` (green canopy rings over the neighbours), `R12.canopy` (static faint canopy), `R12.ghosts` (five ghost umbrellas sweep, then a rain zone with gold drops).

### 5.8 E08 Dissonance (Epic, base 2800, rate 1.0)

- Read: gold ornate frame, dark empty canvas, piano keys at the bottom, grey top bar with six pearl dots. Theme "the recital": a note meter that fills with each hit and kill, then six portraits strike. The only W3 meter die (R09-R12 have none).
- Role: burst-rotation damage plus slow; best with many kills (each kill is a note).
- Synergies: kill-fillers (Manacite, Soul Scythe), Bounty, Revenant; slow dice (Bassline): the ghost chill and weight stack as one strongest slow.
- Weaknesses: single enemy (six portraits all hit the same one: fine but wasteful), meter empty at wave start before the duet note.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | recital / note (pip 1) | every hit | +1 note (max 6); at 6, six portraits strike random enemies | 50% each |
| 3 | verse | Kill | +1 note | +1 |
| 3 | haunt | after a recital | all enemies slowed | 20%, 2s |
| 5 | duet | wave start | +2 notes | +2 |
| 5 | encore | boss spawn | the meter fills to 6 at once | +6 |
| 5 | pitch | passive | +damage | 10% |
| 7 | scale | all earlier | +damage, +portraits | x1.5 / x1.5 (9) |
| 7 | finale | Tap, 40s cd, needs 3 notes, auto at 6 enemies or a boss | spend notes to hit all, scales with notes | 40% +30% per note |

```lua
E08 = {
	meters = { note = { max = 6 } },
	moves = {
		-- recital is listed before note: the flag earned on one hit is spent on the NEXT hit
		{ id = "recital", pip = 1, on = "Hit", spend = { key = "chord", n = 1 }, effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.5 } } },
		{ id = "note", pip = 1, on = "Hit", effects = { { fx = "Charge", key = "note", add = 1, grant = { every = 6, key = "chord" } } } },
		{ id = "verse", pip = 3, on = "Kill", effects = { { fx = "Charge", key = "note", add = 1, grant = { every = 6, key = "chord" } } } },
		{ id = "haunt", pip = 3, on = "Hit", after = { id = "recital", within = 0.5, consume = true }, effects = { { fx = "Slow", to = "all", amount = 0.2, secs = 2 } } },
		{ id = "duet", pip = 5, on = "Wave", effects = { { fx = "Charge", key = "note", add = 2, grant = { every = 6, key = "chord" } } } },
		{ id = "encore", pip = 5, on = "Spawn", kinds = { Boss = true }, effects = { { fx = "Charge", key = "note", add = 6, grant = { every = 6, key = "chord" } } } },
		{ id = "pitch", pip = 5, on = "Passive", dmg = 0.10 },
	},
	capstone = {
		scale = { dmg = 1.5, count = 1.5 },
		moves = {
			{
				id = "finale",
				on = "Tap",
				cooldown = 40,
				need = { key = "note", n = 3 },
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Dmg", shape = "All", mul = 0.4, perKey = "note", perMul = 0.3, spend = "note" } },
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "On kill: +1 note, up to 6." / "After six ghosts strike: all enemies slowed 20% for 2s." Pip 5 "Wave start: +2 notes." / "Boss spawns: the notes fill to 6 at once." / "Passive: +10% damage." Pip 7 "All earlier effects: +50% damage, +50% ghosts." / "Tap (40s cd, 3 notes): hit all, 40% plus 30% per note."

Evo: none (Epic). Beats: attack `E08.windup` (keys light), `E08.chord` (wrong-note blast, gold ring), `E08.impact` (small note burst), `E08.recoil` (frame tilts); ability `E08.note` (one pearl dot lights per note on the grey bar), `E08.recital` (six portrait ghosts fly out and strike, gold frames flash), `E08.haunt` (grey-blue chill over the lane), `E08.duet`, `E08.encore` (all six dots flare), `E08.finale` (huge chord wave across the lane).

### 5.9 E09 Snapfist (Epic, base 7280, rate 0.40)

- Read: red-orange glove, cream impact star, cyan bubble shockwave. Theme "the tiny punch": slow, heavy, a bubble shockwave that stuns, a Weak on every punched enemy and a bonus against big enemies. Rate 0.40 and a 7280 base keep DPS 2912 (Epic anchor); the extra numbers are written as multiples of the punch.
- Role: heavy hitter and armour breaker; the Epic that opens big enemies for the rest of the board.
- Synergies: every die (Weak 15% on the front enemy), Effigy and Kneel (hold + punch), Gate Hound, Deadeye.
- Weaknesses: slow rate: a kill is wasted overkill on small enemies; stun does nothing to bosses (they only take Weak).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | bubble (pip 1) | every punch | bubble hits nearby enemies | 20% of the punch, 5 studs |
| 3 | burst | every 3rd punch | big bubble, stuns | 70% 8 studs, stun 0.8s |
| 3 | rush | kill of a Brute | next punch crits | 1 punch |
| 5 | dent | every punch | the target takes more from all | +15% 4s |
| 5 | brawn | passive | +damage vs Brutes and Bosses | +20% |
| 7 | scale | all earlier | +damage, +duration | x1.5 / x1.25 |
| 7 | quake | Tap, 35s cd, auto at 5 enemies or a boss | huge punch and a crater | 500%; 50%/s 4s, 10 studs |

```lua
E09 = {
	moves = {
		{ id = "bubble", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 5, mul = 0.2 } } },
		{
			id = "burst",
			pip = 3,
			on = "Nth",
			every = 3,
			effects = {
				{ fx = "Dmg", shape = "Zone", radius = 8, mul = 0.7 },
				{ fx = "Stun", to = "victims", secs = 0.8 },
			},
		},
		{ id = "rush", pip = 3, on = "Kill", kinds = { Brute = true }, effects = { { fx = "CritNext" } } },
		{ id = "dent", pip = 5, on = "Hit", effects = { { fx = "Weak", amount = 0.15, secs = 4 } } },
		{ id = "brawn", pip = 5, on = "Passive", vs = { Brute = 0.2, Boss = 0.2 } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "quake",
				on = "Tap",
				cooldown = 35,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", mul = 5 },
					{ fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 0.5 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 3rd punch: big bubble 8 studs for 70%, stun 0.8s." / "Killing a Brute: the next punch crits." Pip 5 "Each punch: the target takes +15% damage for 4s." / "Passive: +20% damage against Brutes and Bosses." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (35s cd): front enemy takes 500%, crater 50%/s for 4s."

Evo: none. Beats: attack `E09.windup` (glove cocks back, spring), `E09.punch` (white flash, cyan bubble), `E09.impact` (cream star + bubble ring), `E09.recoil` (tiny glove shakes); ability `E09.bubble`, `E09.burst` (big bubble, wobble, stun stars), `E09.rush` (glove glows orange), `E09.dent` (red crack mark on the target), `E09.brawn` (static), `E09.quake` (huge glove drops, crater, dust ring, shake).

### 5.10 L05 Gigabot (Legendary, base 16000, rate 1.0)

- Read: teal armoured foot with gold plates, a piston, and a cracked stone base. Theme "the stomp": the AoE-by-lane die. It never gathers or buffs (that is Warchant); it hits everything, knocks the lane back a little, and punishes bosses. Evo 1 adds missiles and cracks (the "armed" mech).
- Role: lane-wide damage and boss opener.
- Synergies: Mauler (stuns during tremor), Haze, Effigy (held enemies take the whole tremor), Dreadwing (Weak rides on every hit).
- Weaknesses: single enemy lanes; small hits per target, so it needs crowds; Pull knock-back never moves bosses.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | stomp (pip 1) | every hit | splash around the target | 30%, 10 studs |
| 3 | tremor | every 5th hit | shockwave hits all, knocks back | 60%; 4% (never boss) |
| 3 | roar | boss spawn | boss slowed | 30% 6s |
| 5 | aftershock | Kill | quake at the corpse | 45%, 8 studs |
| 5 | muster | wave start | everything takes a hit | 40% |
| 5 | plating | passive | +damage vs bosses | 25% |
| 7 | scale | all earlier | +damage, +radius, +duration | x1.5 / x1.25 / x1.25 |
| 7 | rampage | Tap, 45s cd, auto at 8 enemies or a boss | stomp the lane, stun, bosses take more | 400%, 2s, +25% 6s |
| Evo 1 | missiles, cracks, laser | see data | three missiles every hit; the tremor leaves cracks; Tap adds a chest laser | 35% x3; 30%/s 4s; 300% |

```lua
L05 = {
	moves = {
		{ id = "stomp", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 10, mul = 0.3 } } },
		{
			id = "tremor",
			pip = 3,
			on = "Nth",
			every = 5,
			effects = {
				{ fx = "Dmg", shape = "All", mul = 0.6 },
				{ fx = "Pull", to = "all", frac = 0.04, bossMul = 0 },
				{ fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 0.3, evo = 1 },
			},
		},
		{ id = "roar", pip = 3, on = "Spawn", kinds = { Boss = true }, effects = { { fx = "Slow", amount = 0.3, secs = 6 }, { fx = "Seal", secs = 4, evo = 1 } } },
		{ id = "aftershock", pip = 5, on = "Kill", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.45 } } },
		{ id = "muster", pip = 5, on = "Wave", effects = { { fx = "Dmg", shape = "All", mul = 0.4 } } },
		{ id = "plating", pip = 5, on = "Passive", vs = { Boss = 0.25 } },
		-- Evo 1 Armed Mech: three missiles on every hit
		{ id = "missiles", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 0.35 } } },
	},
	capstone = {
		scale = { dmg = 1.5, radius = 1.25, dur = 1.25 },
		moves = {
			{
				id = "rampage",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 4 },
					{ fx = "Stun", to = "all", secs = 2 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 6, kinds = { Boss = true } },
					{ fx = "Dmg", shape = "All", mul = 3, evo = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 5th hit: shockwave hits all for 60%, knocks back 4%." / "Boss spawns: it is slowed 30% for 6s." Pip 5 "On kill: quake 8 studs for 45%." / "Wave start: every enemy takes 40%." / "Passive: +25% damage against Bosses." Pip 7 "All earlier effects: +50% damage, +25% radius and duration." / "Tap (45s cd): hit all 400%, stun 2s, Bosses +25% damage."

Evo 1 (data above): three missiles after each hit (35% each), the tremor leaves cracks 4s, boss spawn also seals 4s, Tap adds a 300% laser. About +30% EDPS (missiles 1.05 on top); sim it. Beats: attack `L05.windup` (foot rises, piston cocks), `L05.stomp` (ground ring, dust), `L05.impact` (crack, stone chips), `L05.recoil` (rock back); ability `L05.tremor` (shockwave runs the lane, cracks), `L05.roar` (screen shake, boss slowed icon), `L05.aftershock` (small ring at the corpse), `L05.muster` (full-lane pulse), `L05.rampage` (roar, slow-motion stomp, lane-wide ring), evo `L05.missiles` (three missile trails from shoulder pods), `L05.cracks`.

### 5.11 L06 Phantom (Legendary, base 17000, rate 1.0)

- Read: sky-blue soul orb with a pale violet twin behind it, a white ring around both, a curling soul tail. Theme "out of body": every hit echoes, the spirit slips out every 6s for a speed window. Evo 1 gives the twin its own shot.
- Role: solo carry with stable buff windows and a teammate buff per wave.
- Synergies: kill-fillers, crit dice, Hustle row, Hellrush (both self speed-based but at different seats).
- Weaknesses: no AoE, no control; echo does not proc moves (no proc from procs).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | echo (pip 1) | every hit | ghost repeats the shot | 40% |
| 3 | slip | every 6s | soul leaves: faster | +50% attack speed 3s |
| 3 | strike | every 6th hit | spirit strike on a random enemy | 200% |
| 5 | pact | wave start | teammate attacks faster | +20% 6s |
| 5 | calm | passive | +damage | 12% |
| 7 | scale | all earlier | +damage, +buff, +duration | x1.5 / x1.5 / x1.25 |
| 7 | outofbody | Tap, 40s cd, auto at 5 enemies or a boss | longer out-of-body window | +30% damage, +30% speed, 8s |
| Evo 1 | twin | every hit | ghost twin fires its own shot at the strongest | 70% |

```lua
L06 = {
	moves = {
		{ id = "echo", pip = 1, on = "Hit", effects = { { fx = "Repeat", mul = 0.4 } } },
		{ id = "slip", pip = 3, on = "Cd", every = 6, effects = { { fx = "Haste", who = "Self", add = 0.5, secs = 3, stacks = 1 } } },
		{ id = "strike", pip = 3, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Rand", count = 1, mul = 2 } } },
		{
			id = "pact",
			pip = 5,
			on = "Wave",
			effects = {
				{ fx = "Boon", add = 0.2, secs = 6 },
				{ fx = "Emp", who = "Mate", add = 0.15, secs = 8, evo = 1 },
			},
		},
		{ id = "calm", pip = 5, on = "Passive", dmg = 0.12 },
		{ id = "twin", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Strong", count = 1, mul = 0.7 } } },
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "outofbody",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Emp", who = "Self", add = 0.3, secs = 8 },
					{ fx = "Haste", who = "Self", add = 0.3, secs = 8, stacks = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 6s: the spirit slips out, +50% attack speed 3s." / "Every 6th hit: spirit strike on a random enemy, 200%." Pip 5 "Wave start: teammate +20% attack speed for 6s." / "Passive: +12% damage." Pip 7 "All earlier effects: +50% damage, +50% buffs, +25% duration." / "Tap (40s cd): +30% damage and speed for 8s."

Evo 1 (data above): the twin ghost shoots the strongest for 70% on every hit; Pact also gives the teammate +15% damage 8s. Duel ignores evo. Beats: attack `L06.windup` (body pales), `L06.shot`, `L06.echo` (blue ghost trails the shot), `L06.impact` (white ring); ability `L06.slip` (ghost splits from the body, runs the lane tail, +speed chevrons), `L06.strike` (spirit lance from above on a random enemy), `L06.pact` (white ring over the teammate board), `L06.calm` (static), `L06.outofbody` (violet aura 8s, long ghost tail), evo `L06.twin` (second shot from the twin at the strongest).

### 5.12 M03 Hellrush (Mythic, base 26000 (was 21000, raised 2026-12-23), rate 1.0)

- Read: black ring, six red claw slashes in an X, a yellow burst core, flame tails. Theme "speed as power": own speed stacks to a guaranteed crit, then a lane dash. Self stacks only (Hustle is the neighbour relay), and it does not decay between hits as fast (3s).
- Role: single-die carry; the most scalable Mythic with its own stacks.
- Synergies: kill-fillers (Kill adds 2 stacks), Phantom (both want their own damage), Bounty. The leash steadies a teammate (speed boost).
- Weaknesses: needs steady hits; if the lane empties the stacks fall. Top-edge EDPS (sim first).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | rush / peak (pip 1) | every hit | own speed rises; every 12th hit the next shot crits | +5% per stack, 12 stacks, 3s |
| 3 | lane | every 12th hit | dash through the lane | 100% to all |
| 3 | feed | Kill | extra speed | +10% 3s |
| 5 | leash | every 12s | teammate faster; this die stronger | +20% 8s; +20% 5s |
| 5 | fury | passive | +damage, +speed | 12%, 5% |
| 7 | scale | all earlier | +damage, +buff, +duration | x1.5 / x1.5 / x1.25 |
| 7 | overdrive | Tap, 45s cd, auto at 5 enemies or a boss | transform: faster, a barrage | +50% 8s; 7 hits 100% |
| Evo 1 | rake | every hit | claws pierce 2 enemies | 20% |
| Evo 2 | cross | every hit | a second cross slash repeats | 30% |

```lua
M03 = {
	moves = {
		{ id = "rush", pip = 1, on = "Hit", effects = { { fx = "Haste", who = "Self", add = 0.05, secs = 3, stacks = 12 } } },
		{ id = "peak", pip = 1, on = "Nth", every = 12, effects = { { fx = "CritNext" } } },
		{ id = "lane", pip = 3, on = "Nth", every = 12, effects = { { fx = "Dmg", shape = "All", mul = 1 } } },
		{ id = "feed", pip = 3, on = "Kill", effects = { { fx = "Haste", who = "Self", add = 0.10, secs = 3, stacks = 12 } } },
		{
			id = "leash",
			pip = 5,
			on = "Cd",
			every = 12,
			effects = {
				{ fx = "Boon", add = 0.2, secs = 8 },
				{ fx = "Emp", who = "Self", add = 0.2, secs = 5 },
				{ fx = "Emp", who = "Self", add = 0.1, secs = 5, evo = 2 },
			},
		},
		{ id = "fury", pip = 5, on = "Passive", dmg = 0.12, spd = 0.05 },
		-- Evo 1 Cursed Full Form, Evo 2 Spirit Overdrive: raise numbers, never double-hit the same enemy
		{ id = "rake", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.2 } } },
		{ id = "cross", pip = 7, evo = 2, on = "Hit", effects = { { fx = "Repeat", mul = 0.3 } } },
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "overdrive",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Haste", who = "Self", add = 0.5, secs = 8, stacks = 1 },
					{ fx = "Dmg", shape = "Rand", count = 7, mul = 1.0 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 12th hit: dash through the lane for 100% to all." / "On kill: +10% attack speed for 3s, up to 12 stacks." Pip 5 "Every 12s: teammate +20% attack speed 8s, you +20% damage 5s." / "Passive: +12% damage, +5% attack speed." Pip 7 "All earlier effects: +50% damage, +50% buffs, +25% duration." / "Tap (45s cd): +50% attack speed 8s, seven random hits of 100%."

Evo 1: claws pierce 2 enemies for 20%. Evo 2: a second cross slash repeats 30%, leash also +10% damage. The W3 draft's "stacks drop to 5 after the dash" is not available in the engine (no stack removal), so the dash only fires every 12th hit instead. Beats: attack `M03.windup` (ring flares, claws pull back), `M03.slash` (red X afterimage), `M03.impact` (yellow burst + flame), `M03.recoil`; ability `M03.rush` (flame tail grows with each stack, up to 12), `M03.peak` (core flares white, next slash is bigger), `M03.lane` (a red streak runs the full lane), `M03.feed` (flame lick), `M03.leash` (red-gold thread to the teammate board), `M03.fury` (static), `M03.overdrive` (black ring spins, flame trail, seven slashes), evo `M03.rake`, `M03.cross`.

### 5.13 S01 Abductor (Secret, base 48000 (was 37500, raised 2026-12-23), rate 0.80)

- Read: purple saucer, five lime lights, green tractor beam. Theme "abduction": gather and hold, a beam zone, a boss seal, an MP trickle, and a Tap that lifts the whole lane. True lane removal is not available (fallback `Freeze` + `PctMax`). Evo 1 adds smaller saucers, Evo 2 a hull overhead.
- Role: control-heavy endgame carry with the only economy trickle in W3.
- Synergies: area dice (gather first, blast second), Effigy and Kneel, Bounty; Revenant (kills during the lift feed shadows).
- Weaknesses: the MP trickle is an economy effect (sim in Co-op); lift never moves bosses; slow rate 0.8 so single hits matter.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | tug / lift (pip 1) | every hit / every 12th hit | pull target back / lift it | 5% (boss 1%) / pull 30% (never boss), +200% |
| 3 | beam | every 6s | beam zone on the front enemy, gathers | 10 studs 4s, 30%/s, slow 30%, gather 15% |
| 3 | warden | boss spawn | boss sealed and weakened | 5s, +25% 5s |
| 5 | tithe | kill (1s cd) | MP trickle | 0.15 summon |
| 5 | escort | every 6s | teammate +damage | +15% 4s |
| 5 | hull | passive | +damage, +speed | 20%, 10% |
| 7 | scale | all earlier | +damage, +duration, +radius, +pull | x1.5 / x1.25 / x1.25 / x1.5 |
| 7 | abduct | Tap, 50s cd, auto at 6 enemies or a boss | lift all: hold, percent damage, hit | 3s (boss slowed 50%), 4% max (boss 2%), 200% |
| Evo 1 | armada | every hit | two smaller saucers fire | 25% x2 |
| Evo 2 | descent | every hit | the hull hits every enemy | 12% |

```lua
S01 = {
	moves = {
		{ id = "tug", pip = 1, on = "Hit", effects = { { fx = "Pull", frac = 0.05, bossMul = 0.2 } } },
		{
			id = "lift",
			pip = 1,
			on = "Nth",
			every = 12,
			effects = {
				{ fx = "Pull", frac = 0.3, bossMul = 0 },
				{ fx = "Dmg", shape = "Target", mul = 2 },
			},
		},
		{
			id = "beam",
			pip = 3,
			on = "Cd",
			every = 6,
			effects = {
				{ fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 0.3, slow = 0.3 },
				{ fx = "Gather", shape = "Zone", radius = 10, frac = 0.15, maxShift = 8 },
			},
		},
		{ id = "warden", pip = 3, on = "Spawn", kinds = { Boss = true }, effects = { { fx = "Seal", secs = 5 }, { fx = "Weak", amount = 0.25, secs = 5 } } },
		{ id = "tithe", pip = 5, on = "Kill", cooldown = 1, effects = { { fx = "MP", cost = 0.15 } } },
		{ id = "escort", pip = 5, on = "Cd", every = 6, effects = { { fx = "Emp", who = "Mate", add = 0.15, secs = 4 } } },
		{ id = "hull", pip = 5, on = "Passive", dmg = 0.20, spd = 0.10 },
		-- Evo 1 Armada, Evo 2 Descent (weaker rows than a full rewrite, raise numbers only)
		{ id = "armada", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.25 } } },
		{ id = "descent", pip = 7, evo = 2, on = "Hit", effects = { { fx = "Dmg", shape = "All", mul = 0.12 } } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, radius = 1.25, frac = 1.5 },
		moves = {
			{
				id = "abduct",
				on = "Tap",
				cooldown = 50,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 3, bossSlow = 0.5 },
					{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.5 },
					{ fx = "Dmg", shape = "All", mul = 2 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description). Pip 3 "Every 6s: beam zone 10 studs 4s, 30%/s, slow 30%, pulls in." / "Boss spawns: sealed 5s, it takes +25% damage." Pip 5 "On kill: gain 0.15 summons of MP (1s cooldown)." / "Every 6s: teammate +15% damage for 4s." / "Passive: +20% damage, +10% speed." Pip 7 "All earlier effects: +50% damage, +25% duration and radius." / "Tap (50s cd): lift all 3s, 4% max health plus 200%, bosses 2%."

Evo 1: two small saucers add 25% shots on a random enemy each hit. Evo 2: the hull hits every enemy for 12% per hit. Both are small bumps (about +14% each) because the Secret already sits at the budget edge; the draft's separate Evo base attacks would double-hit (W1 ruling 9). Beats: attack `S01.windup` (lights spin), `S01.beam` (green cone), `S01.impact` (ring + rising motes), `S01.hover` (saucer bobs); ability `S01.tug`, `S01.lift` (target rises on a beam, drops), `S01.beam` zone (searchlight disc on the lane 4s), `S01.warden` (saucer shadow over the boss, seal glyph), `S01.tithe` (gold sparks to the die), `S01.escort` (green thread to the teammate board), `S01.hull` (static), `S01.abduct` (fleet shadow, every enemy rises, white flash), evo `S01.armada` (two mini saucers fire), `S01.descent` (hull overhead, searchlights sweep).

---

## 6. Rulings and assumptions (owner is not asked; change any)

1. All 13 keep their `base` and `rate` except E09 (7280 / 0.40, DPS kept); descriptions change per section 4. Core effects without a Dice field are `pip = 1` moves (as W1 ruling 2); `piptext.spec` must check the generated pip-1 text.
2. The old draft numbers like "Gaze 130%", "Punch 260%", "Stomp 130% to all", "Beam 120%" were multiples of a lower base; with Config base already equal to the rarity DPS they would inflate 1.3x to 2.6x. They are expressed as 100% plus extra procs (W1 ruling 3).
3. Weak, Curse and Slow follow "strongest wins, never stacks" rules, so C13, C12, E09, R11 never add up; they fill gaps. Curse (R10) is separate from Weak and adds to it.
4. Haste stacks (C11, M03) are per source; `stacks` caps them. Hustle gives neighbours Haste, Hellrush keeps its own, so they do not compete for one signature.
5. M03 "at max stacks, next shot crits" is approximated by `Nth every = 12` + `CritNext`: the engine cannot read the stack count. The W3 draft's "stacks drop to 5" is not expressible and is dropped.
6. S01's MP trickle (0.15 summon per kill, 1s cd) is an economy effect; the draft's "+1 summon per kill" would triple the economy (kill MP is 10-50, summon cost 10+10n). Sim in Co-op before release.
7. L05 / L06 / M03 / S01 Evo rows only raise numbers or add a non-overlapping hit (W1 ruling 9). The draft's full-moveset evolutions are NOT reproduced; the owner rule "the whole moveset changes at each stage" is only partly met. If the owner wants full rewrites, each Evo block is a follow-up (the Dice `evo` data model is 1 row per stage).
8. All numbers are first drafts for `tools/sim`. Sim order: M03 (top EDPS), L06, S01 (economy), then C13 (lowest raw damage, depends on the team).
9. Names are original ("Hustle", "Telekin", "Paper Tag", "Silkflip", "Maleye", "Bassline", "Brolly", "Dissonance", "Snapfist", "Gigabot", "Phantom", "Hellrush", "Abductor"); no franchise names or catchphrases; "shards" only.
10. No Duel pressure for any of them (griefing budget; draft ruling 6 of the W3 doc).

---

## 7. Risks

1. Unverified engine assumptions (a) to (i) in section 4; the most important: (a) Kill + `Weakened` (C13), (c) stacked Curse (R10), (f) `Charge` + `spend` + `after` (E08), (g) `Pull to = "all"` (L05).
2. M03 sits above its budget (4.3 vs 4.0) and L06 right on it; tune down `leash` / `overdrive` first.
3. S01's MP trickle and tithe feed the economy; shared lives and MP in Co-op.
4. E09's `rate = 0.40` and `base = 7280` change the row in `Config/Dice.luau`; Cd and Tap numbers are written relative to the punch, so change both together. Cd / Zone numbers on slow dice are divided by rate in the EDPS table.
5. The `L04` key in `Legendary.luau` is a Spiral Town leftover on a World 2 die (section 1).
6. Everything is unvalidated Lua; run `Moveset.Validate()`, `piptext.spec` and the 14-word line cap before wiring.

## 8. Implementation notes (2026-12-16): deviations from the design above

Status: IMPLEMENTED. Data in `Shared/Movesets/{Common,Rare,Epic,Legendary,Mythic,Secret}.luau`, descriptions in `Config/Dice.luau` and `Shared/PipAbilities/*`, spec `tests/luau/moveset_w3_new.spec.luau` (19 cases: validation, text rules, Config patches, the Haste slot fact, every die's triggers and numbers on `Match.Step` scenarios, boss halving, edge cases, determinism). Headless only; nothing was run in Studio. The full suite passes except the known `redeem.spec`.

**Assumptions checked against the code**

| | Result |
|---|---|
| (a) `Kill` + `Weakened` reads the dead target | TRUE, but `tag` ran before `scribe` on the same hit so the kill always looked tagged. C13 now lists `scribe` BEFORE `tag` (spec: an untagged one-hit kill gives no haste, a kill after an earlier tagging hit does). |
| (c) a second `Curse` keeps the larger `store` | FALSE: `store` was only set when the curse was created. Fixed (`FX.Curse` keeps `max`), see MOVESET_FRAMEWORK section 16. R10 `grudge` / `omen` need it. |
| `Wave` effects reach enemies | FALSE: nothing has spawned at wave start. R11 `crescendo` now fires on `Spawn`; L05 `muster` is a `Cd` every 20s. |
| a `Cd` `Dmg Zone` / `Behind` / `Chain` hits something | FALSE (no shot target). R10 `steam` is `Nth every 6`; C12 `crush` uses a ground `Zone at = "Pick"`. |
| `Haste who = "Self"` stacks independently per move | FALSE: one shared slot per die, last write wins. New optional `slot` field (section 16); used by C11, E12 (W4), L06, M03. |
| `MP cost` of a fraction of a summon | `Economy.TryChange` takes whole numbers, so a fractional delta was silently dropped. S01 `tithe` (0.15) exposed it; `FX.MP` now rounds. |

**Deviations (numbers are the design's unless listed)**

- C11 `dash`: `Dmg Behind` (not `Pierce`) so the capstone damage scale reaches it. `scramble` and `lap` use the `burst` Haste slot.
- C12 `crush`: the 8-stud blast is a one-second ground strip on the pick (150% in all), because a Tap has no shot target.
- C13: `scribe` before `tag` (above).
- R10 `steam` Nth; R11 `crescendo` on Spawn (each enemy slowed 15% 4s); R12 `canopy` split into a `Nei` passive (+8%) and a `brolly` passive (+15% vs Brutes); throw / skewer use `Behind`.
- E08 `recital` carries `spend = "note"` so the meter empties; the note meter caps at 6.
- E09: base 7280 at rate 0.40 as the design says (DPS stays 2912).
- L05 `muster`: `Cd every = 20`; L06 `slip` (slot `slip`) and `outofbody` (slot `oob`) keep their own Haste slots.
- M03: `feed` adds 5% per kill (the design's 10% would re-price every stack), `leash` Evo 2 Emp is 30% (10% never beat the 20% already running), `overdrive` uses the `overdrive` slot, `rake` uses `Behind`.
- S01: `beam` gathers toward the lane mean (a Cd has no target); `tithe` is a GAIN of 0.15 summons of MP (rounded), with a `txt` template.
- Texts: every line over 14 words has a `txt` template (no digits in templates, `{field:fmt}` only); rows are at most 30 words; E09 `rush` has no number (a guaranteed crit) and is the one exempt line.
- A signature (Tap) row is never scaled by the capstone: E08 `finale` at pip 7 is 40% + 30% per note, not x1.5.

**Sim** (`tools/sim`, solo, frac 0.5, base deck L07 L04 E04 R01 C01, one new die swapped into its rarity slot; Mythic and Secret take the L07 slot; mean wave reached; baseline 56.6 over 12 seeds): see the table in W4 section 9. W3 dice: C11 +1.8, C12 +5.1, C13 +2.9, R09 +0.8, R10 +1.3, R11 +2.1, R12 -0.6, E08 +2.3, E09 -0.3, L05 -1.1, L06 -0.8 (12 seeds), M03 +2.0 (12 seeds), S01 +3.8. C12 is the highest Common (+5.1); M03 and L06 are inside the budget in this deck (the 4.3 vs 4.0 EDPS estimate is not an outlier in the sim).
