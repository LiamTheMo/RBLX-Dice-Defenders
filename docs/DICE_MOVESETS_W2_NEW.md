# World 2 new movesets: C08, C09, C10, R07, R08, E05, E06, L03, M02

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

Status: **IMPLEMENTED 2026-12-16** (data in `Shared/Movesets/{Common,Rare,Epic,Legendary,Mythic}.luau`, spec `tests/luau/moveset_w2_new.spec.luau`; deviations and verified assumptions in section 8). The design text below is kept as written; where it differs, section 8 wins. Original note: no `src` edits were made when this was written; every Lua block below was paste-ready for `src/shared/Movesets/<Rarity>.luau` but has NOT been run through `Moveset.Validate()` or any spec. Written under the owner's 2026-12-16 authorisation to invent missing movesets from research of the related anime. Anime names appear only in this design note (internal); every player line and move name is an original homage and says "shards", never "tablets".

Format and vocabulary: [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md) (pip 3 / 5 / 7 tiers, `capstone`, effects) and [MOVESET_FRAMEWORK.md](MOVESET_FRAMEWORK.md) section 13. Sister note (same method, World 1): [DICE_MOVESETS_W1_NEW.md](DICE_MOVESETS_W1_NEW.md). Dice stats: `src/server/Config/Dice.luau`. World draft (numbers were first guesses, rescaled here): [DICE_V3_W2_DemonSlayer.md](_archive/DICE_V3_W2_DemonSlayer.md). Icons viewed: `Assets/UI/icons/dice/_v2/<Id>_*.png`. No W2 `BRIEF.md` exists yet (only `_overhaul_v3/W1`), so the beat lists below also propose the attack beats.

---

## 1. Which dice have real movesets (confirmed from `src/shared/Movesets/*.luau`)

W2 has 15 dice. Real entries: **C06 Ripple, C07 Voltnap, R05 Haze, R06 Papilio, E04 Ardent, L04 Dream Rail** (6 of 15). The 9 requested dice have NO entry and run the generic `PipTiers` placeholder: C08 Feral, C09 Corvid, C10 Ribbonlash, R07 Taiko, R08 Bamboo, E05 Penance, E06 Scargale, L03 Lunaris, M02 Solstice. `Secret.luau` is empty (W2 has no Secret).

Mismatches found (no src edits, nothing fixed):

| Die | Finding | Severity | Suggested action |
|---|---|---|---|
| **L04 Dream Rail** (W2 Legendary) | Config is the row-fill core (right), but `Legendary.luau` L04 is the old "Beam Line (Spiral Town)" moveset: a lane-wide beam, crit bore, row sync, full-row double beam. No train rush, no sleep; the file comment names the wrong world. | Medium (the die plays, the theme and the brief's beats do not match) | Optional patch below: replace `beam` and `bore` by a train rush and a doze (sleep). Keep `sync`, `line`, `fullbeam`. |
| **R04 Gate Hound** (W1 Rare, carries the orphaned wind block) | `Rare.luau` R04 is the old "Gale Cut" (shove, cyclone, tornado, tailwind, squall). The roster says E06 Scargale's ability seed is exactly that block (old R03 renumbered to R04). | Medium (W1 doc already flags it) | Do NOT copy it to E06: E06 below is a different design (scent / crit / self-cost) so the two never read the same. Then rewrite R04 as the three-head die (W1 doc candidate) and delete the wind block, or keep it as a donor. |
| E04 Ardent (W2 Epic) | The moveset is the flame tide (pool, spiral, beast, sky). The world draft's "leak guard: a leak lights the lane and restores a life" is not in it. | Low (variant, not a mismatch) | Leave; adding `Leak` + `Life` is a later option. Not a defect. |
| C06, C07, R05, R06 | Theme matches (water ribbons, bolt jumps, mist, wisteria poison). | none | none |

Optional L04 patch (paste inside the existing `L04.moves`, replacing ids `beam` and `bore`; numbers keep L04 at its current EDPS, sleep is a non-boss Stun):

```lua
{ id = "train", pip = 3, on = "Cd", every = 8, effects = { { fx = "Dmg", shape = "All", mul = 0.6 }, { fx = "Pull", to = "victims", frac = 0.08, bossMul = 0 } } },
{ id = "doze", pip = 3, on = "Nth", every = 5, effects = { { fx = "Stun", secs = 1.5 } } },
```

Beats for the patch: `L04.train` (ghost train crosses the lane), `L04.doze` (dream mist + "Zzz" glyph over the enemy).

---

## 2. Research (internal; sources)

| Die | What the source shows | Mechanic taken | Sources |
|---|---|---|---|
| C08 Feral | Self-taught style, two jagged blades, attacks come from odd angles; twin slashes from opposite directions in a scissor; a sensing technique reads where everything is; charging, reckless instinct. | hit both ends of the lane at once; ambush at the gate; bleed on crit; charge finisher | [Sportskeeda, how the style was invented](https://sportskeeda.com/anime/demon-slayer-how-inosuke-created-beast-breathing), [Kimetsu no Yaiba wiki](https://kimetsu-no-yaiba.fandom.com/wiki/Breath_of_the_Beast?oldid=9898), [Animeexplained](https://www.animeexplained.com/explained/demon-slayer-inosuke-hashibiras-beast-breathing-techniques-explained/) |
| C09 Corvid | Messenger crows scout, carry orders, warn the hunters (general series knowledge; no single source found, treated as light flavour). | mark the toughest, pick off the weakest, team alert on wave and boss | (none; general knowledge, owner may spot check) |
| C10 Ribbonlash | A flexible blade that extends and retracts, layered arching slashes; her style comes from a fire style reshaped for her body; moves named like cat gestures, all tenderness. | long reach over many enemies, overkill carried on, a one-time heart-save | [Looper, forms and origins](https://looper.com/1338981/demon-slayer-season-3-mitsuri-kanroji-love-breathing-forms-origin-explained), [Animeexplained](https://www.animeexplained.com/explained/demon-slayer-mitsuri-kanrojis-love-breathing-style-explained/) |
| R07 Taiko | A "score": the user reads the foe's moves as rhythm and times explosions to it; derived from the thunder style; flashy. | a beat meter, a finale every 4th hit, a row speed-up on every merge | [Kimetsu no Yaiba wiki, Tengen Uzui](https://kimetsu-no-yaiba.fandom.com/wiki/Tengen_Uzui?oldid=3808), [ComicBook, the Musical Score](https://comicbook.com/anime/news/demon-slayer-season-2-tengen-uzui-musical-score-watch-gyutaro-fight-anime/) |
| R08 Bamboo | Bamboo muzzle to hold her back; her blood burns once it leaves her body ("exploding blood"), carried in a box by day. | muzzled until woken: bite root, pink burn, burning kills explode, rest between waves | [Sportskeeda, the bamboo](https://sportskeeda.com/anime/demon-slayer-why-nezuko-bamboo-mouth), [Wikipedia, character](https://www.wikipedia.com/wiki/Nezuko_Kamado) |
| E05 Penance | Chained axe and spiked flail, a calm giant who prays; five forms (smash, upper smash, stone skin, rapid conquest, arcs). | heavy flail hits, a curse that stores damage ("penance" repaid), drag with the chain | [Koimoi, stone style](https://www.koimoi.com/television/demon-slayer-everything-to-know-about-gyomei-himejimas-stone-breathing-style-his-unique-nichirin-sword/), [Demon Slayer wiki, Stone Breathing](https://demon-slayer-wiki.vercel.app/wiki/Stone_Breathing) |
| E06 Scargale | Violent wind slashes (nine forms); a rare blood that makes demons drunk and uncontrolled, so a wound helps him. | scent: weakened, slowed, drunk enemies; hits that repeat on them; a reckless finale with a self-cost | [Sportskeeda, rare blood](https://www.sportskeeda.com/anime/demon-slayer-why-marechi-blood-different-normal-blood), [Destructoid, character](https://destructoid.com/?p=537180) |
| L03 Lunaris | A demonic style of crescent blades that fly beyond the sword; chaotic first form, a vortex form, a three-layer form; sixteen forms in all, so a growing repertoire. | reach grows through a cycle (pierce, fan, all); crescents on random enemies; evo red crescents | [Beebom, all forms](https://beebom.com/demon-slayer-moon-breathing), [Otapedia, Kokushibo](https://otakumode.com/otapedia/anime/kimetsu_no_yaiba_demon_slayer/kokushibo) |
| M02 Solstice | A ritual dance of twelve segments (thirteen forms in total) repeated through a night; brighter, hotter flame each step; later a "clear" sight of the weak point. | a 12-step attack cycle with different cadences stacked; burn; kill haste; dawn Tap; evo 1 eightfold dance, evo 2 clear sight | [Beebom, thirteen forms](https://beebom.com/demon-slayer-sun-breathing), [Sportskeeda, Hinokami techniques](https://sportskeeda.com/anime/every-hinokami-kagura-technique-tanjiro-used-demon-slayer-anime) |

Caveats: most of these are fan explainers; several search hits were scraped spam and were ignored. Counts disagree between sources (Sound style 3 vs 5 forms, Moon 16 forms, Sun 12 vs 13 forms); only the broad idea of each ability was used. Nothing was copied word for word. The crow die has no single source.

---

## 3. Balance method

Same as the W1 note. Anchor (from `Config/Dice.luau` and `DICE_REBALANCE_PROPOSAL.md`): `base x shots x rate` about 150 Common / 500-620 Rare / 2800-3950 Epic / 15000-25500 Legendary / 20000-21000 Mythic. The nine dice keep their current rate; core fields change only where listed in section 4. Abilities add on top.

**EDPS multiple** = expected damage per attack of the whole kit divided by the die's anchor hit, ignoring crit damage and Power Ups. `EDPS = (1 + sum over moves of [mul x targets x procs per attack]) x (1 + passive dmg) x (1 + passive spd)`. Assumptions: 1 attack per second, 0.3 own kills per attack, 10% crit per shot, 2.5 enemies in a blast (1 other enemy inside 6 studs, 1.5 inside 8-12), a Zone ticks `dps x secs x 2.5` per placement, a Burn counts once per second per burning target. Team buffs and control are NOT counted (listed as "team value"). A multi-shot die counts a move's `mul` in units of one shot.

Budgets (pip 3 / pip 5 / pip 7), taken from the W1 note and the existing entries: Common about 1.4 / 1.8 / 2.9 (my reading of C07), Rare 2.5 / 3.8 / 6, Epic 2.0 / 3.0 / 5, Legendary 1.7 / 2.4 / 4, Mythic 1.6 / 2.3 / 4. Control, support and economy dice land 20 to 40% under the pure damage ones.

| Die | Pip 1-2 | Pip 3 | Pip 5 | Pip 7 | Pip-7 budget | Team value (not in EDPS) |
|---|---|---|---|---|---|---|
| C08 Feral | 1.00 | 1.49 | 1.85 | 2.9 | 2.9 | bleed only |
| C09 Corvid | 1.00 | 1.33 | 1.33 | 1.65 | 2.9 | Weak 12% on the toughest (about 80% uptime), +10% damage to all each wave, +20% speed on boss spawn |
| C10 Ribbonlash | 1.03 | 1.45 | 1.71 | 2.2 | 2.9 | up to 1 life back, once a match |
| R07 Taiko | 1.35 | 2.29 | 2.83 | 4.5 | 6 | row +20% speed 6s on every merge, short stuns |
| R08 Bamboo | 1.00 | 2.06 | 3.5 | 5.6 | 6 | roots, +20% damage after each wave clear |
| E05 Penance | 1.36 | 1.74 | 2.4 | 3.7 | 5 | Curse: +8% per stack, 3 stacks, and 30% of damage taken is repaid when it ends; bosses cursed on spawn |
| E06 Scargale | 1.00 | 1.44 | 2.2 | 3.1 | 5 | Weak 20% and slow 20% on every crit target; Weak 25% on all at Tap |
| L03 Lunaris | 1.30 | 1.78 | 2.35 | 4.2 | 4 | Weak 25% on the toughest every 12s |
| M02 Solstice | 1.33 | 1.70 | 2.37 | 3.3 (evo 1 3.9, evo 2 4.1) | 4 | burn on every enemy at Tap, lane stun |

Reading it: L03 pip 7 and R08 pip 7 sit at or over their budgets, so tune those two down first if the sim says so. E06 is the lowest (3.1 vs 5): it is deliberately a team Weak and slow die, but if the sim shows it never earns a slot, raise its core to base 1100 or `gash` to 5x. C09 and C10 are under budget by design (support / safety). Ribbonlash core is multi-target (1.4 total hit) so its base is lowered to 110 (front 110, behind 44 = about 154 of anchor).

---

## 4. Engine primitives (keep minimal)

**New primitives required: none.** Everything uses existing vocabulary (`docs/MOVESET_AUTHORING.md`). The three W1 primitives are reused; I checked the working tree (uncommitted) and all three are already there:

| W1 id | Where it is in the tree | Used here by |
|---|---|---|
| N1 `Weak.bossMul` | `Rules/Moveset.luau` FX.Weak (`e.bossMul or 1`) | L03 moonmark (boss half) |
| N2 `when = { Weakened = true }` | `Rules/MovesetFx.luau` More.Cond | E06 ripple |
| N3 `when = { Held = true }` | same function | not used in W2 (fallback unneeded) |

Optional, not used (listed so another author does not reinvent): **W2-N1 `targeting = "Weakest"`** in `Config/Dice.luau` + one branch in `Match.luau` line about 1595, so Corvid's core could dive at the weakest enemy. Without it Corvid's core hits the front enemy and the weakest-hunting is the pip-3 move `peck` (shape `Weak` already exists). Ruled: do not add it (ruling 3).

Config patches (data only, `src/server/Config/Dice.luau`):

| Die | Patch |
|---|---|
| C08 | `base = 75, shots = 2, spread = true` (base x shots x rate = 150). Description "Two slashes per attack, each at a different enemy." |
| C09 | description "A crow dives at the front enemy." (no field change) |
| C10 | `base = 110, cascade = frozen({ 1.0, 0.4, 0 })`. Description "Whip hits the front enemy, and the enemy behind it for 40%." |
| R07 | description "Drum bomb: the target takes 100%, enemies within 6 studs take 35%." Core as a `pip = 1` Hit move |
| R08 | add `slow = 0.10, slowDuration = 1.5`; description "Claw swipe slows the target 10% for 1.5s." |
| E05 | add `cascade = frozen({ 1.0, 0.3, 0 })`; description "Flail hits the front enemy, and the enemy behind it for 30%." Keep base 2800, rate 1.0 |
| E06 | `base = 1000, shots = 3, spread = true` (3000; was 2800 x 1). Description "Three wind blades per attack, each at a different enemy." |
| L03 | description "Crescent hits the front enemy and splits to 2 more for 20%." Core as a `pip = 1` Hit move |
| M02 | description "Sun slash pierces 2 more enemies for 15% and burns all it hits 5s." Core as a `pip = 1` Hit move |

Verify-in-spec assumptions (existing behaviour I rely on, not new code): (a) `Dmg shape = "Zone"` excludes the target unless `self = true` and needs `ctx.target`/`ctx.enemy`, so on `Cd` and `Tap` I use `Zone` the ground effect or `shape = "All"`, never `Dmg Zone`; (b) `Dmg Behind` with `over` reads `ctx.overkill` and is silent on a non-kill (Ribbonlash carry); (c) `Dmg` effect-level `spend` zeroes the meter AFTER that effect, so it must sit on the last `Dmg` of a list (Taiko score); (d) `KillA` + `when = { Burning = true }` reads the dead target (Bamboo bloodfire): if the burn flag is cleared on death the fallback is `chance = 0.5`; (e) `Emp who = "Self"` with a 40 s duration works as "the next wave" (Bamboo nap); (f) `Life` with `cap = 1` is once per match per move (Ribbonlash, Solstice evo 1); (g) a capstone `scale` multiplies earlier numbers only, not the signature move's own numbers; (h) `Curse.store` pays out at the end through `Match.luau` line 1836 (checked).

---

## 5. The dice

Notation as in the W1 note: pip 1-2 core, 3-4 `pip3`, 5-6 `pip5`, 7 `capstone`; `Evo` rows carry `evo = 1 | 2`. Player lines at most 14 words, original. Beat markers are `"<DieId>.<move id>"`.

### 5.1 C08 Feral (Common, base 75 x 2 shots, rate 1.0)

- Read: two crossed, jagged grey-blue blades bound by a bronze ring, red-wrapped hilts (icon). Theme: a wild fighter who attacks from both ends of the lane and ambushes at the gate. Not the Twin Fang (C04: front + random shot, bleed on the second).
- Role: lane-end cleanup (the toughest and the weakest at once) and a gate guard; cheap and self-sufficient.
- Synergies: Deadeye (strong target already hit, Feral covers the rear), Voltnap (stuns before the charge), Venomfang (both bleed), Corvid (mark).
- Weaknesses: a lone enemy (scissor hits the same one twice, fine but no extra value), bosses (bleed only), poor with no crits.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every attack | two slashes at two different enemies | base 75 each |
| 3 | scissor | every 5th hit | hit the toughest and the weakest enemy at once | 80% each |
| 3 | ambush | enemy reaches 25% of the lane (6s cd) | strike it | 200% |
| 5 | gore | crit | bleed | 40%/s 4s |
| 5 | hide | passive | +damage, +vs Runners | 12%, +40% |
| 7 | scale | all earlier | +damage, +bleed duration | x1.5, x1.25 |
| 7 | charge | every 6th attack | rush the front enemy, bleed, knock back | 250%, 50%/s 5s, back 5% (bosses not) |

```lua
C08 = {
	moves = {
		{
			id = "scissor",
			pip = 3,
			on = "Nth",
			every = 5,
			effects = { { fx = "Dmg", shape = "Strong", mul = 0.8 }, { fx = "Dmg", shape = "Weak", mul = 0.8 } },
		},
		{ id = "ambush", pip = 3, on = "Lane", at = 0.25, cooldown = 6, effects = { { fx = "Dmg", shape = "Crosser", mul = 2 } } },
		{ id = "gore", pip = 5, on = "Crit", effects = { { fx = "Bleed", dps = 0.4, secs = 4 } } },
		{ id = "hide", pip = 5, on = "Passive", dmg = 0.12, vs = { Runner = 0.4 } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "charge",
				on = "Atk",
				every = 6,
				effects = {
					{ fx = "Dmg", shape = "Front", mul = 2.5 },
					{ fx = "Bleed", to = "victims", dps = 0.5, secs = 5 },
					{ fx = "Pull", to = "victims", frac = 0.05 },
				},
			},
		},
	},
},
```

Player lines: pip 3 "Every 5th hit: strike the toughest and the weakest for 80% each." / "Enemy reaches 25% of the lane (6s cooldown): strike it for 200%." Pip 5 "On crit: bleed 40% damage per second for 4s." / "Passive: +12% damage, +40% against Runners." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Every 6th attack: rush the front for 250%, bleed 5s, knock back." Boss line: "Bosses are bled, not knocked back."

Evo: none (Common). Duel/Co-op: none.

Beats: attack `C08.windup` (blades cross, head dips), `C08.slash` (two crossing claw streaks, one per target), `C08.impact` (twin scratch marks, 3 chips); ability `C08.scissor` (a thin slash line from each lane end toward the middle), `C08.ambush` (blur dash from the die to the gate line, ground scuff), `C08.gore` (red droplets, bleed icon), `C08.charge` (blurred rush with a dust trail, knock-back shock ring).

Sound ideas (design only): blade scrape on cross, quick double chop, low grunt on ambush.

### 5.2 C09 Corvid (Common, base 150, rate 1.0)

- Read: a dark crow quill in violet with a scroll bound by violet ribbon (icon). Theme: the scout. It marks the toughest, picks off the weakest, and warns the board when a wave or a boss arrives. The only W2 die that buffs on events.
- Role: opener for any deck, low damage, small steady team value.
- Synergies: Hunter-style single-target dice (Deadeye), every die at wave start, Feral (weakest and strongest both covered), Penance (curse on the marked target).
- Weaknesses: Weak does not stack with Dread or Kneel (strongest wins); own damage is the lowest Common; the Mate buff does nothing in Solo.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every attack | crow dives at the front enemy | 100% |
| 3 | mark | every 6s | mark the toughest enemy: it takes more damage | +12% 5s |
| 3 | peck | every 3rd hit | extra peck at the weakest enemy | 100% |
| 5 | caw | wave start | every die +damage; teammate dice a bit more | +10% 8s, mate +15% |
| 5 | warn | boss spawn | every die +attack speed | +20% 6s |
| 7 | scale | all earlier | +buffs, +duration, +damage | x1.5, x1.25, x1.5 |
| 7 | flock | Tap, 40s cd, auto at 6 enemies or a boss | 4 crows strike random enemies; all enemies marked; every die speeds up | 100% each, +20% 6s, +20% 5s |

```lua
C09 = {
	moves = {
		{ id = "mark", pip = 3, on = "Cd", every = 6, effects = { { fx = "Weak", to = "strong", amount = 0.12, secs = 5 } } },
		{ id = "peck", pip = 3, on = "Nth", every = 3, effects = { { fx = "Dmg", shape = "Weak", mul = 1 } } },
		{
			id = "caw",
			pip = 5,
			on = "Wave",
			effects = { { fx = "Emp", who = "All", add = 0.1, secs = 8 }, { fx = "Emp", who = "Mate", add = 0.15, secs = 8 } },
		},
		{
			id = "warn",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Haste", who = "All", add = 0.2, secs = 6 } },
		},
	},
	capstone = {
		scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
		moves = {
			{
				id = "flock",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 4, mul = 1 },
					{ fx = "Weak", to = "all", amount = 0.2, secs = 6 },
					{ fx = "Haste", who = "All", add = 0.2, secs = 5 },
				},
			},
		},
	},
},
```

Player lines: pip 3 "Every 6s: mark the toughest enemy, it takes +12% damage for 5s." / "Every 3rd hit: peck the weakest enemy for 100%." Pip 5 "Wave start: every die +10% damage for 8s, teammate +15%." / "Boss spawns: every die +20% attack speed for 6s." Pip 7 "All earlier effects: +50% damage and buffs, +25% duration." / "Tap (40s cd): 4 crows strike for 100%, all enemies take +20%." Boss line: none.

Evo: none. Co-op: the teammate gets the wave buff (positive only). Duel: none.

Beats: attack `C09.windup` (crow spreads wings), `C09.dive` (crow arcs down in a curve, feather trail), `C09.impact` (feather puff, violet tick); ability `C09.mark` (violet mark glyph over the toughest), `C09.peck` (a smaller crow darts to the weakest), `C09.caw` (thin violet ring + a small crow silhouette crosses the board), `C09.warn` (speed chevrons on every die), `C09.flock` (a flock sweeps the lane, glyphs on all enemies).

Sound ideas (design only): a dry caw on mark, wing-flap whoosh on dive, soft chime on wave buff.

### 5.3 C10 Ribbonlash (Common, base 110, cascade {1.0, 0.4, 0}, rate 1.0)

- Read: a coiled pink ribbon blade with a crystal heart on the tip (icon). Theme: the long reach, tender and wide: the whip carries the leftover damage on to the next enemy, and a heart-save covers one leak per match.
- Role: lane cleaner for crowds; the only Common that can return a life.
- Synergies: Venomfang/Papilio (more targets hit), Mender-style dice, any Weak source (every behind-target benefits), Bounty (kills pay).
- Weaknesses: lone targets and bosses (cascade and carry do nothing), lower front damage than a plain Common (110 vs 150).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | the target 100%, the enemy behind 40% | base 110 |
| 3 | sweep | every 3rd hit | lash the 4 enemies behind the target | 60% |
| 3 | bounce | crit | the lash bounces through 3 enemies | 90% |
| 5 | carry | kill | the 3 enemies behind take half the overkill | 50% of overkill |
| 5 | supple | passive | +damage, +attack speed | 10%, 5% |
| 7 | scale | all earlier | +damage, +targets | x1.5, x2 |
| 7 | heartstring | life lost (60s cd) | lash all; the first time also restore 1 life | 150%, +1 life once a match |

```lua
C10 = {
	moves = {
		{ id = "sweep", pip = 3, on = "Nth", every = 3, effects = { { fx = "Dmg", shape = "Behind", count = 4, mul = 0.6 } } },
		{ id = "bounce", pip = 3, on = "Crit", effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 0.9 } } },
		{ id = "carry", pip = 5, on = "Kill", effects = { { fx = "Dmg", shape = "Behind", count = 3, over = 0.5 } } },
		{ id = "supple", pip = 5, on = "Passive", dmg = 0.1, spd = 0.05 },
	},
	capstone = {
		scale = { dmg = 1.5, count = 2 },
		moves = {
			{
				id = "heartstring",
				on = "Leak",
				cooldown = 60,
				effects = { { fx = "Dmg", shape = "All", mul = 1.5 }, { fx = "Life", n = 1, cap = 1 } },
			},
		},
	},
},
```

Player lines: pip 3 "Every 3rd hit: lash 4 enemies behind the target for 60%." / "On crit: bounce through 3 enemies for 90%." Pip 5 "On kill: 3 enemies behind take 50% of the overkill." / "Passive: +10% damage, +5% attack speed." Pip 7 "All earlier effects: +50% damage, +100% targets." / "Life lost (60s cd): lash all for 150%, restore 1 life once." Boss line: none.

Evo: none. Co-op: the restored life is the shared one. Duel: restores your own life once.

Beats: attack `C10.windup` (ribbon uncoils with petals), `C10.lash` (pink ribbon trail through two enemies), `C10.impact` (petal burst), `C10.recoil` (coil snaps back); ability `C10.sweep` (wide arc, 4 hits), `C10.bounce` (heart pulse hops between 3 enemies), `C10.carry` (petals drift from the corpse onward), `C10.heartstring` (heart-shaped sweep, green plus pulse on the life).

Sound ideas (design only): silk whip-crack, soft chime on carry, a gentle heartbeat on the life save.

### 5.4 R07 Taiko (Rare, base 710, rate 0.85)

- Read: a red and gold drum with crossed sticks (icon). Theme: rhythm. A beat meter fills from kills and powers the splash; every 4th hit is a loud finale; every merge on the board quickens the row.
- Role: board-wide timing die for crowds; a mid-tier AoE that rewards merge-heavy play.
- Synergies: Mauler (stun then finale), Ribbonlash (more targets), any merge-heavy deck, Warchant-style clump makers, Haste sources.
- Weaknesses: lone targets, bosses (finale damage only; the stun does not apply), low early damage, a meter that only fills from OWN kills.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | bomb (pip 1) | every hit | splash around the target | 35%, 6 studs |
| 3 | finale | every 4th hit | big blast and a short stun | 150%, 12 studs, 0.5s |
| 3 | cadence | kill | +1 beat (max 4) | +1 |
| 5 | encore | every hit | splash grows with beats | +10% per beat, 6 studs |
| 5 | tempo | any merge | this row +attack speed | +20% 6s |
| 5 | groove | passive | +damage | 12% |
| 7 | scale | all earlier | +damage, +radius | x1.5, x1.25 |
| 7 | score | Tap, 45s cd, 4 beats, auto at 6 enemies or a boss | three blasts on every enemy, then stun | 200% x3, 1.5s |

```lua
R07 = {
	meters = { beat = { max = 4 } },
	moves = {
		{ id = "bomb", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.35 } } },
		{
			id = "finale",
			pip = 3,
			on = "Nth",
			every = 4,
			effects = { { fx = "Dmg", shape = "Zone", radius = 12, mul = 1.5, self = true }, { fx = "Stun", to = "victims", secs = 0.5 } },
		},
		{ id = "cadence", pip = 3, on = "Kill", effects = { { fx = "Charge", key = "beat", add = 1 } } },
		{ id = "encore", pip = 5, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0, perKey = "beat", perMul = 0.1 } } },
		{ id = "tempo", pip = 5, on = "MergeA", effects = { { fx = "Haste", who = "Row", add = 0.2, secs = 6 } } },
		{ id = "groove", pip = 5, on = "Passive", dmg = 0.12 },
	},
	capstone = {
		scale = { dmg = 1.5, radius = 1.25 },
		moves = {
			{
				id = "score",
				on = "Tap",
				cooldown = 45,
				need = { key = "beat", n = 4 },
				auto = { enemies = 6, boss = true, full = "beat" },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 2 },
					{ fx = "Dmg", shape = "All", mul = 2 },
					{ fx = "Dmg", shape = "All", mul = 2, spend = "beat" },
					{ fx = "Stun", to = "all", secs = 1.5 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Every 4th hit: blast 12 studs for 150%, stun 0.5s." / "On kill: gain 1 beat, up to 4." Pip 5 "Every hit: splash 6 studs, +10% per beat held." / "When any die merges: this row +20% attack speed 6s." / "Passive: +12% damage." Pip 7 "All earlier effects: +50% damage, +25% radius." / "Tap (45s cd, 4 beats): hit all 3 times for 200%, stun 1.5s." Boss line: "Bosses take the blasts but are never stunned."

Evo: none (Rare). Co-op: a teammate merge also triggers the speed (it is `MergeA`). Duel: none.

Beats: attack `R07.windup` (sticks raise, drum glows), `R07.bomb` (small lobbed red drum with a gold ring), `R07.impact` (beat ring + 3 gold chips); ability `R07.finale` (large ring, gold note glyphs, 0.2 screen pulse), `R07.cadence` (one of four note lights on the die turns on), `R07.encore` (ring size scales with lit notes), `R07.tempo` (row-wide gold speed chevrons), `R07.score` (three staggered firework bursts over the lane).

Sound ideas (design only): a drum tom per beat (pitch rises with beats), deep floor-tom for the finale, cymbal tail on the score.

### 5.5 R08 Bamboo (Rare, base 500, rate 1.0)

- Read: a green bamboo tube tied with a pink ribbon, pink flames from one end (icon). Theme: a muzzled, quiet die that bites to hold an enemy still, sets pink fire, and lets burning kills explode. Rests between waves.
- Role: lane-hold and burn spread; a mid-wave cleaner of clumps; keeps value across waves with a rest bonus.
- Synergies: Ardent (burn plus detonate), Mauler (stun then bite), Haze (slows), Taiko (stun plus splash on burning crowds).
- Weaknesses: bosses (bite does damage only, bloodfire only needs a burning kill), burn does not stack with itself (refresh), lowest value in the first wave (needs a clear to rest).

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | claw swipe slows | slow 10%, 1.5s |
| 3 | bite | enemy reaches 50% of the lane (5s cd) | bite it: damage and root (once per enemy, not bosses) | 80%, 1.5s |
| 3 | spark | every 4th hit | pink fire burst, burns all it hits | 50% 6 studs, burn 50%/s 3s |
| 5 | bloodfire | a burning enemy dies | it explodes: splash and burn | 60% 8 studs, burn 30%/s 3s |
| 5 | nap | wave clear | this die +damage through the next wave | +20% 40s |
| 5 | calm | passive | +damage | 12% |
| 7 | scale | all earlier | +damage, +duration | x1.5, x1.25 |
| 7 | rage | Tap, 45s cd, auto at 6 enemies or a boss | the muzzle comes off: this die stronger, all enemies burn | +50% 10s, burn 40%/s 10s |

```lua
R08 = {
	moves = {
		{
			id = "bite",
			pip = 3,
			on = "Lane",
			at = 0.5,
			cooldown = 5,
			effects = { { fx = "Dmg", shape = "Crosser", mul = 0.8 }, { fx = "Root", to = "victims", secs = 1.5 } },
		},
		{
			id = "spark",
			pip = 3,
			on = "Nth",
			every = 4,
			effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.5, self = true }, { fx = "Burn", to = "victims", dps = 0.5, secs = 3 } },
		},
		{
			id = "bloodfire",
			pip = 5,
			on = "KillA",
			when = { Burning = true },
			effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.6 }, { fx = "Burn", to = "victims", dps = 0.3, secs = 3 } },
		},
		{ id = "nap", pip = 5, on = "Clear", effects = { { fx = "Emp", who = "Self", add = 0.2, secs = 40 } } },
		{ id = "calm", pip = 5, on = "Passive", dmg = 0.12 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "rage",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Emp", who = "Self", add = 0.5, secs = 10 }, { fx = "Burn", to = "all", dps = 0.4, secs = 10 } },
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Enemy reaches 50% of the lane (5s cooldown): bite 80%, root 1.5s." / "Every 4th hit: pink fire 6 studs for 50%, burn 3s." Pip 5 "A burning enemy dies: it bursts, 60% in 8 studs, burn 3s." / "Wave clear: this die +20% damage for the next wave." / "Passive: +12% damage." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (45s cd): this die +50% damage 10s, burn all 40%/s." Boss line: "Bosses are bitten but never rooted."

Evo: none (Rare). Co-op/Duel: none.

Beats: attack `R08.windup` (eyes glow pink), `R08.swipe` (three claw arcs, pink spark), `R08.impact` (pink embers); ability `R08.bite` (blurred lunge from the die to the gate line, root vines), `R08.spark` (pink burst, small flames on each hit enemy), `R08.bloodfire` (pink explosion from the corpse, embers), `R08.nap` (the bamboo rests: a soft green glow, 40 s halo), `R08.rage` (the ribbon tears, flames flare over the lane).

Sound ideas (design only): muffled growl on bite, crackle for pink fire, a bamboo knock when the die rests.

### 5.6 E05 Penance (Epic, base 2800, cascade {1.0, 0.3, 0}, rate 1.0)

- Read: a spiked stone flail on a chain with a bead strand and a tassel (icon), grey and bone. Theme: weight and penance. A hit three times builds a Curse that makes the target take more from every die and pays a share of that damage back at the end. Pulls with the chain; flattens the lane with a boulder. Differs from Effigy (W1: hold + Weak, tribute) by a stacking Curse with deferred damage, and from Grasp (W3: pull and throw) by being a damage die with a Curse.
- Role: heavy hitter and boss softener; the highest single-target value in W2 Epic.
- Synergies: Corvid (mark the same target), Deadeye (same toughest target), Scargale (scent Weak competes: strongest wins, Curse is separate and stacks with Weak), Taiko (stuns keep the target in place for 3 hits).
- Weaknesses: needs 3 hits on ONE target to build Curse (fast enemies move on), no stun or hold (the drag is a pull, not a freeze), bosses are not pulled.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every hit | flail hit; a smaller hit behind | 100%, 30% |
| 3 | toll | 3rd hit in a row on one enemy | Curse: takes more damage, stacks 3 times; a share of damage taken is repaid when it ends | +8% per stack, 4s, 30% repaid |
| 3 | drag | every 4th hit | axe throw: a second hit and drag it back (not bosses) | 100%, 10% of the lane |
| 5 | quake | every 9s | a boulder strip on the front | 8 studs, 3s, 40%/s |
| 5 | vigil | Brute or Boss spawn | Curse it | +15% x2 stacks, 10s, 20% repaid |
| 5 | weight | passive | +damage, +vs Brutes | 15%, +25% |
| 7 | scale | all earlier | +damage, +duration, +radius | x1.5, x1.25, x1.25 |
| 7 | absolution | Tap, 50s cd, auto at 6 enemies or a boss | crush the front enemy; a long boulder strip, slow | 1000%, 12 studs, 6s, 80%/s, slow 40% |

```lua
E05 = {
	moves = {
		{ id = "toll", pip = 3, on = "Hit", streak = 3, effects = { { fx = "Curse", amount = 0.08, secs = 4, stacks = 3, store = 0.3 } } },
		{
			id = "drag",
			pip = 3,
			on = "Nth",
			every = 4,
			effects = { { fx = "Dmg", shape = "Target", mul = 1 }, { fx = "Pull", to = "victims", frac = 0.1, bossMul = 0 } },
		},
		{ id = "quake", pip = 5, on = "Cd", every = 9, effects = { { fx = "Zone", at = "Front", radius = 8, secs = 3, dps = 0.4 } } },
		{
			id = "vigil",
			pip = 5,
			on = "Spawn",
			kinds = { Brute = true, Boss = true },
			effects = { { fx = "Curse", amount = 0.15, secs = 10, stacks = 2, store = 0.2 } },
		},
		{ id = "weight", pip = 5, on = "Passive", dmg = 0.15, vs = { Brute = 0.25 } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
		moves = {
			{
				id = "absolution",
				on = "Tap",
				cooldown = 50,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", mul = 10 },
					{ fx = "Zone", at = "Front", radius = 12, secs = 6, dps = 0.8, slow = 0.4 },
				},
			},
		},
	},
},
```

Player lines: pip 3 "3rd hit in a row: Curse, +8% damage taken per stack, 4s." / "Every 4th hit: axe throw for 100%, drag it back 10%." Pip 5 "Every 9s: a boulder strip on the front, 40%/s, 3s." / "Brute or Boss spawns: Curse it, +15% damage taken 10s." / "Passive: +15% damage, +25% against Brutes." Pip 7 "All earlier effects: +50% damage, +25% duration and radius." / "Tap (50s cd): crush the front for 1000%, boulder strip 6s." Boss line: "Bosses are never dragged; the Curse works on them."

Evo: none (Epic). Duel: none. Co-op: none.

Beats: attack `E05.windup` (chain swings a half circle), `E05.swing` (flail arc, stone dust), `E05.impact` (stone crack + dust ring + 5 chips); ability `E05.toll` (bead glyph on the target, one bead per stack, a bell ring when the Curse ends), `E05.drag` (the axe flies out and the target skids back), `E05.quake` (small boulders roll in the strip), `E05.vigil` (bead ring around the arriving big enemy), `E05.absolution` (a large boulder drops and rolls down the lane, ground crack).

Sound ideas (design only): heavy chain clank, low bell on Curse end, rock grind for the quake, a deep boom for the absolution.

### 5.7 E06 Scargale (Epic, base 1000 x 3 shots, rate 1.0)

- Read: a four-blade teal wind pinwheel with a hub scored by three slashes (icon). Theme: scent and recklessness. Crits make enemies "drunk": weakened and slowed; hits repeat on weakened enemies; a reckless Tap leaves the whole board a little slower. Differs from the orphaned wind block now under R04 (shove, cyclone, tornado, tailwind, squall) by crit-driven Weak and a self-cost; it shares no move with it.
- Role: crit and Weak engine for the team; moderate own damage (3.1 vs a 5.0 budget by design).
- Synergies: Hunter-style single-target dice (hits on weakened targets), Corvid (marks), Penance (curse, separate), Flurry (more crits), any crit-chance source.
- Weaknesses: a low-crit deck (scent never fires), Weak does not stack (strongest wins), the Tap self-cost slows your own dice for 3s.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every attack | three wind blades, three enemies | base 1000 each |
| 3 | scent | crit | the target is drunk: takes more damage, slowed | +20% 5s, slow 20% 3s |
| 3 | gash | every 3rd attack | ripping gust on the toughest | 500% |
| 5 | ripple | hit on a weakened enemy | the hit repeats | 80% |
| 5 | gale | passive | +attack speed, +damage | 15%, 10% |
| 7 | scale | all earlier | +damage, +duration | x1.5, x1.25 |
| 7 | ruin | Tap, 30s cd, auto at 6 enemies or a boss | gale on every enemy, all drunk; your dice slower for 3s | 400%, +25% 5s, -15% |

```lua
E06 = {
	moves = {
		{
			id = "scent",
			pip = 3,
			on = "Crit",
			effects = { { fx = "Weak", amount = 0.2, secs = 5 }, { fx = "Slow", amount = 0.2, secs = 3 } },
		},
		{ id = "gash", pip = 3, on = "Atk", every = 3, effects = { { fx = "Dmg", shape = "Strong", mul = 5 } } },
		{ id = "ripple", pip = 5, on = "Hit", when = { Weakened = true }, effects = { { fx = "Repeat", mul = 0.8 } } },
		{ id = "gale", pip = 5, on = "Passive", spd = 0.15, dmg = 0.1 },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "ruin",
				on = "Tap",
				cooldown = 30,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 4 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 5 },
					{ fx = "Recoil", amount = 0.15, secs = 3 },
				},
			},
		},
	},
},
```

Player lines: pip 3 "On crit: target takes +20% damage 5s and is slowed 20%." / "Every 3rd attack: a ripping gust on the toughest for 500%." Pip 5 "Hits on weakened enemies repeat for 80%." / "Passive: +15% attack speed, +10% damage." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (30s cd): hit all for 400%, +25% damage taken, your dice 15% slower 3s." Boss line: none.

Evo: none (Epic). Co-op/Duel: none (the self-cost is on your own seat only).

Beats: attack `E06.windup` (the pinwheel spins up), `E06.blades` (three teal crescent streaks at three targets), `E06.impact` (teal slash marks, wind puff); ability `E06.scent` (teal swirl over the target, a dizzy glyph), `E06.gash` (a thick gust slices the toughest), `E06.ripple` (second slash mark on the same target), `E06.ruin` (a wind wall sweeps the lane, then the die dims 3s).

Sound ideas (design only): whoosh on blades, a tearing gust for gash, a descending low note at the Tap self-cost.

### 5.8 L03 Lunaris (Legendary, base 16000, rate 1.0, evo 1)

- Read: a pale violet crescent inside a ring with three small crystal blades (icon). Theme: reach that grows. The attack cycle is layered: every hit splits a little, every 4th attack fans out, crits pierce a long line, a Tap rains crescents. Differs from Warchant and Dreadwing (W1) by cycle-based reach, not a mark or a gather.
- Role: the W2 pure damage Legendary: wide, steady, bosses included.
- Synergies: Corvid (marked target takes the fan), Penance (Curse then fan), Taiko (clump), Verdict (hex rides every blade).
- Weaknesses: fewer than 3 enemies (the fan repeats on the same target at lower value), the Weak mark competes with Dread and Kneel.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | split (pip 1) | every hit | split to 2 more enemies | 20% each |
| 3 | fan | every 4th attack | 4 crescents at random enemies | 40% each |
| 3 | reach | crit | a long crescent pierces 4 enemies | 60% |
| 5 | moonmark | every 12s | mark the toughest: it takes more damage | +25% 6s (boss +12.5%) |
| 5 | pale | passive | +damage, +attack speed | 20%, 10% |
| 7 | scale | all earlier | +damage, +count, +duration | x1.5, x2, x1.25 |
| 7 | eclipse | Tap, 45s cd, auto at 6 enemies or a boss | 9 crescents at random enemies; each marks | 200% each, +15% 5s |
| Evo 1 | crimson | every 10s | bleed every enemy | 40%/s 4s |
| Evo 1 | eclipse | Tap | non-bosses under 12% health die; bosses lose 3% | |

```lua
L03 = {
	moves = {
		{ id = "split", pip = 1, on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.2 } } },
		{ id = "fan", pip = 3, on = "Atk", every = 4, effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.4 } } },
		{ id = "reach", pip = 3, on = "Crit", effects = { { fx = "Pierce", count = 4, mul = 0.6 } } },
		{
			id = "moonmark",
			pip = 5,
			on = "Cd",
			every = 12,
			effects = { { fx = "Weak", to = "strong", amount = 0.25, secs = 6, bossMul = 0.5 } },
		},
		{ id = "pale", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1 },
		-- Evo 1 Waning Eye: red crescents; every enemy bleeds, and the Tap finishes the weak.
		{ id = "crimson", pip = 7, evo = 1, on = "Cd", every = 10, effects = { { fx = "Bleed", to = "all", dps = 0.4, secs = 4 } } },
	},
	capstone = {
		scale = { dmg = 1.5, count = 2, dur = 1.25 },
		moves = {
			{
				id = "eclipse",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 9, mul = 2 },
					{ fx = "Weak", to = "victims", amount = 0.15, secs = 5, bossMul = 0.5 },
					{ fx = "Exec", to = "all", pct = 0.12, bossPct = 0.03, evo = 1 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Every 4th attack: 4 crescents at random enemies for 40%." / "On crit: a long crescent pierces 4 enemies for 60%." Pip 5 "Every 12s: mark the toughest, +25% damage taken 6s." / "Passive: +20% damage, +10% attack speed." Pip 7 "All earlier effects: +50% damage, +100% targets, +25% duration." / "Tap (45s cd): 9 crescents for 200% each, marking each hit." Boss line: "Bosses take half of every mark."

Evo 1: Evo 1 only adds a timer (bleed all every 10s) and an Exec on the Tap, so no hit lands twice (W1 ruling 9). Look: crimson blades, six small crescents orbit.

Beats: attack `L03.windup` (a crescent forms over the die, ring brightens), `L03.crescent` (pale arc, two thin cuts at two extra targets), `L03.impact` (moon cut with an extending edge); ability `L03.fan` (four crescents fly out in a fan), `L03.reach` (a very long line crescent through four), `L03.moonmark` (moon glyph over the toughest), `L03.eclipse` (a ring of crescents rains on the lane), `L03.crimson` (evo, red crescents spin over every enemy).

Sound ideas (design only): thin ringing blade tone, a glass chime on mark, a low choir swell on eclipse.

### 5.9 M02 Solstice (Mythic, base 30000 (was 20000, raised 2026-12-23), rate 1.0, evo 2)

- Read: a golden sun disc with twelve flame rays and a red slash across it (icon). Theme: a twelve-step dance. Three cadences stack on the same attack count (every 3rd attack a four-fold strike, every 12th the full dance), kills quicken it, burn runs under all of it, the Tap is the dawn. Differs from Dreadwing and Revenant (W1) by being a self-contained cycle with no mark or board-wide passive.
- Role: end-game single die carry with full-lane burn; solid alone, no team dependence.
- Synergies: Lunaris (marked target takes the dance), Bamboo (burning kills burst), Ardent (burn plus detonate: burn refresh does not stack), Corvid (marked target).
- Weaknesses: needs attacks to cycle (a stunned or recoiled die slows the dance), burn does not stack with other burns (refresh), bosses only take the burn and a small percent at Tap.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | slash (pip 1) | every hit | pierce 2 more enemies; burn all hit | 15%, burn 6%/s 5s |
| 3 | step | every 3rd attack | 4 slashes on the front, burn | 20% each, burn 30%/s 4s |
| 3 | kindle | kill | this die quickens | +8% speed 3s |
| 5 | twelve | every 12th attack | the full dance hits every enemy | 120% |
| 5 | radiance | passive | +damage, +attack speed | 15%, 5% |
| 7 | scale | all earlier | +damage, +duration | x1.5, x1.25 |
| 7 | dawn | Tap, 45s cd, auto at 6 enemies or a boss | stun all non-bosses; all lose max health; all burn | 2s, 8% (bosses 1%), 80%/s 5s |
| Evo 1 | eight | every 8th attack | eightfold dance hits all and burns all | 120%, 40%/s 4s |
| Evo 1 | dawn | Tap | restore 1 life once a match | |
| Evo 2 | clear | every hit (33% chance) | the hit repeats | 100% |
| Evo 2 | dawn | Tap | non-bosses under 20% health die; bosses lose 5% | |

```lua
M02 = {
	moves = {
		{
			id = "slash",
			pip = 1,
			on = "Hit",
			effects = { { fx = "Pierce", count = 2, mul = 0.15 }, { fx = "Burn", to = "victims", dps = 0.06, secs = 5 } },
		},
		{
			id = "step",
			pip = 3,
			on = "Atk",
			every = 3,
			effects = { { fx = "Dmg", shape = "Front", count = 4, mul = 0.2 }, { fx = "Burn", to = "victims", dps = 0.3, secs = 4 } },
		},
		{ id = "kindle", pip = 3, on = "Kill", effects = { { fx = "Haste", who = "Self", add = 0.08, secs = 3, stacks = 1 } } },
		{ id = "twelve", pip = 5, on = "Atk", every = 12, effects = { { fx = "Dmg", shape = "All", mul = 1.2 } } },
		{ id = "radiance", pip = 5, on = "Passive", dmg = 0.15, spd = 0.05 },
		-- Evo 1 Marked Dance: a second, shorter cycle. Evo 2 Clear Dance: the weak point is seen, hits repeat, the Tap executes.
		{
			id = "eight",
			pip = 7,
			evo = 1,
			on = "Atk",
			every = 8,
			effects = { { fx = "Dmg", shape = "All", mul = 1.2 }, { fx = "Burn", to = "all", dps = 0.4, secs = 4 } },
		},
		{ id = "clear", pip = 7, evo = 2, on = "Hit", chance = 0.33, effects = { { fx = "Repeat", mul = 1 } } },
	},
	capstone = {
		scale = { dmg = 1.5, dur = 1.25 },
		moves = {
			{
				id = "dawn",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Stun", to = "all", secs = 2 },
					{ fx = "PctMax", shape = "All", pct = 0.08, bossMul = 0.125 },
					{ fx = "Burn", to = "all", dps = 0.8, secs = 5 },
					{ fx = "Life", n = 1, cap = 1, evo = 1 },
					{ fx = "Exec", to = "all", pct = 0.2, bossPct = 0.05, evo = 2 },
				},
			},
		},
	},
},
```

Player lines: pip 1 (Dice description above). Pip 3 "Every 3rd attack: 4 slashes on the front for 20%, burn 4s." / "On kill: +8% attack speed for 3s." Pip 5 "Every 12th attack: hit all enemies for 120%." / "Passive: +15% damage, +5% attack speed." Pip 7 "All earlier effects: +50% damage, +25% duration." / "Tap (45s cd): stun all 2s, all lose 8% max health, burn 5s." Boss line: "Bosses lose 1% and are not stunned."

Evo 1 (Marked Dance): every 8th attack also hits all for 120% and burns all 40%/s 4s; the Tap restores 1 life once a match. Evo 2 (Clear Dance): 33% of hits repeat for 100%; the Tap kills non-bosses under 20% health, bosses lose 5%. Evo 2 includes evo 1's rows (the engine runs `evo = 1` effects at stage 2 as well). Evo only adds timers or one-off effects; no extra targets (W1 ruling 9).

Beats: attack `M02.windup` (the die turns into a gold ring), `M02.slash` (a sweep of orange flame), `M02.impact` (flame ring + embers); ability `M02.step` (four quick flame arcs on the front), `M02.kindle` (a small ray lights on the disc), `M02.twelve` (twelve rays flare and a full-lane wave), `M02.radiance` (a constant warm glow, no burst), `M02.dawn` (a dawn flare across the lane, white then gold), `M02.eight` and `M02.clear` (evo only).

Sound ideas (design only): a soft hand-drum on each step (every 3rd pitched higher), a bright shimmer on the twelfth, a low sunrise swell on dawn.

---

## 6. Rulings and assumptions (owner is not asked; change any)

1. Rate stays on every die. Base changes only where the core needs a new shape: Feral and Scargale become multi-shot (anchor unchanged), Ribbonlash drops to 110 for its cascade, others keep their base.
2. The nine dice reuse each other's vocabulary only where it differs by trigger or payload: Bamboo and Solstice both use `Burn`, Penance and Corvid both use a mark/curse, but never the same shape (section 4 table of assumptions covers the checks).
3. Corvid does not get a "weakest-first" Config field (W2-N1 is optional and unused): the core is a plain hit, and the `Weak` shape in `peck` does the weakest-hunting.
4. Burn stays DPS-based (a fraction of the reference hit), not percent of max health as in the world draft, so Solstice's core burn is small; the percent shot lives only in the Tap (`PctMax`, bosses 12.5% of it).
5. Weak is shared (strongest wins): Corvid 12%, Lunaris 25% (boss 12.5%), Scargale 20% and 25% never stack with Dread 15% or Kneel 25%. Curse (Penance) is a separate, stacking mechanic and is the only way to add on top of a Weak.
6. Life restores: Ribbonlash `cap = 1`, Solstice evo 1 `cap = 1` once a match; both must be checked against the lives cap in sim (D8 in `DICE_ROSTER_V3.md`).
7. Passive rows stay within +15% damage (+20% for Lunaris, matching E04) and +15% speed (Scargale, matching R04's +12% and W1 rulings); the REBALANCE rule "no damage or speed buffs on new abilities" is waived the same way the existing entries waive it.
8. Evolution (Lunaris 1, Solstice 2) uses only added timers, one-off effects and `Exec`; no extra hit counts (W1 ruling 9). Evo 2 for Solstice includes evo 1's rows.
9. Names are original ("Scissor", "Ambush", "Heartstring", "Penance", "Eclipse", "Dawn", "Score"), no franchise move names, breathing-style names, catchphrases, or character names in any player string; "shards" only.
10. Taiko's pip-1 splash is a `pip = 1` move and the Config description matches it (`piptext.spec` check). Same for Lunaris and Solstice.
11. The numbers are first drafts for `tools/sim`: do the sim for Lunaris and Bamboo first (top of budget), then Scargale (lowest).

---

## 7. Risks

1. Unverified assumptions (a) to (h) in section 4. The ones most likely to fail: (d) `KillA` + `Burning` on a dead target (Bamboo bloodfire) and (c) effect-level `spend` ordering (Taiko score). Fallbacks are noted there.
2. Weak overlap: Corvid, Lunaris and Scargale all apply Weak; the strongest always wins, so Scargale's 20% on a crit target is wasted next to Kneel 25% or Dread 15%+, and Corvid's 12% is wasted next to anything. That is by design but could feel dead; Penance's Curse is the only additive team value.
3. Config changes (C08, C10, E05, E06) change real damage output: Feral's and Scargale's `shots` need the existing `spread` logic; Ribbonlash's cascade third entry is 0 (check the engine tolerates it, existing rows use three non-zero values). Re-run `piptext.spec` and the 14-word cap.
4. Life restores (Ribbonlash, Solstice evo 1) and Taiko's row speed-ups on every merge are economy-class: sim in Co-op before release.
5. L04 Dream Rail still runs the old Beam Line moveset (section 1) and R04 still runs the wrong wind moveset.
6. Everything is unvalidated Lua; run `Moveset.Validate()`, `piptext.spec` and the word caps before wiring.

---

## 8. Implementation notes (2026-12-16): deviations from the design above

Spec `tests/luau/moveset_w2_new.spec.luau` (16 cases: validation, text rules, Config patches, the E07 fix, every die's trigger and numbers on `Match.Step` scenarios, the L04 patch, boss halving, edge cases, determinism); all other specs pass except the known unrelated `redeem.spec`. **No new engine primitive; one engine fix** (E07, below). Quick `tools/sim` (solo, upgrade 0.5, deck `L07 L04 E04 R01 C01`, the new die in the slot of its rarity; first 4 seeds, then 12 more seeds for the six that matter): base 58.3, C08 58.2, R04 58.1, S04 58.2, R08 58.7, M02 55.1 (-3.2), L03 53.9 (-4.4); 4-seed means: C09 56.8, C10 56.5, R07 54.5, E05 57.8, E06 57.2. Lunaris and Solstice replace Dreadwing-class L07 in the deck and come out BELOW it, so neither the Lunaris 4.2 / 4 nor the Bamboo 5.6 / 6 budgets show up as a runaway; nothing needs tuning down. Noise is large (a 4-seed spread is about 6 waves): this is a sanity bound, not tuning.

**Assumptions checked against the code** (section 4 (a) to (h))

| | Result |
|---|---|
| (a) `Dmg Zone` excludes the target unless `self`, and needs a trigger enemy | TRUE. Used only on `Hit` / `Nth` / `KillA` rows (Taiko, Bamboo); the `Cd` and `Tap` rows use `shape = "All"` or `Zone` the ground effect. |
| (b) `Dmg Behind` with `over` reads the overkill and is silent on a non-kill | TRUE (hp is not clamped at 0, so the overkill exists). Ribbonlash's carry takes half of it. |
| (c) effect-level `spend` zeroes the meter after that effect | TRUE: Taiko's `score` spends on its third blast and the meter reads 0 afterwards. |
| (d) `KillA` + `when = { Burning = true }` reads the dead target | TRUE (a real kill of a burning enemy bursts; a plain kill does not). The `chance = 0.5` fallback is not needed. |
| (e) `Emp who = "Self"` for 40s acts as "the next wave" | TRUE, with one caveat: `Emp` is strongest-wins, so Bamboo's Tap (+50% 10s) replaces a running nap (+20% 40s) and the nap is not restored. |
| (f) `Life cap = 1` is once per match per move | TRUE (Ribbonlash and Solstice Evo 1; never above the starting lives). |
| (g) a capstone `scale` reaches only the earlier rows, not the signature row | TRUE (signature rows are never scaled; the pip 7 numbers in the tables are the finals). |
| (h) `Curse.store` pays at the end through Match | TRUE (spec: a stored 5000 lands when the curse ends). |

**Deviations**

- **Config**: the descriptions carry a number (a spec requires one in the base text of every die with an entry): C08 "Two slashes per attack, each at a different enemy, 100% each.", C09 "A crow dives at the front enemy for 100% damage.", E06 "... 100% each.", R08 "Claw swipe slows the target 10% for 1.5s." Ribbonlash and Penance use a TWO-entry `cascade` (`{ 1.0, 0.4 }`, `{ 1.0, 0.3 }`): a third entry of 0 would still deal the 1 hp minimum to a third enemy. Feral base 75 x 2 shots (spread), Scargale base 1000 x 3 (spread), Bamboo `slow 0.10 / slowDuration 1.5` as designed.
- **M02 Solstice**: the slash's `Pierce` never contains the shot's own target, so "burns all it hits" needs two `Burn` rows (the target, and `to = "victims"`).
- **Text**: every line over the 14-word cap has a `txt` template; the burn / bleed durations of some lines are left out of the player text where the row cap (30 words) needed the room (the numbers are in the data).
- **C09 Corvid** `caw`: in Solo the teammate row is the own board, so the strongest (+15%) wins over the +10% for all; in Co-op the split is +10% own / +15% teammate (spec).
- **Capstone scales** as designed; two notes: Taiko's `radius` scale makes the finale 15 studs at pip 7 (spec), and Ribbonlash's `count x2` doubles every pip 3 / 5 count (sweep 8 behind, carry 6).
- **Lane moves** (Feral ambush at 25%, Bamboo bite at 50%) fire for ANY enemy already past the line when the die reaches the pip, once per enemy, so placing the die late can ambush several in a row (each cooldown-gated); that is the engine's behaviour, not a design change.
- **L04 Dream Rail**: patched as proposed (`train` every 8s hits all 60% and pulls victims back 8%, bosses not; `doze` every 5th hit stuns 1.5s, non-bosses); `sync`, `line` and `fullbeam` are unchanged; the file comment now names the right world. The Config row-fill core is untouched.
- **E07 Grasp `rescue` (latent bug)**: FIXED, because the spec proves it now behaves sensibly (pulls the crosser back 20% of the lane once per enemy, never a boss, no loop). The change is one line (`recipients` default is `ctx.target or ctx.enemy`); no other row used a default recipient in a `Lane` move, and event moves set both fields to the same enemy.

**Risks that stay open**: Co-op shared lives with Ribbonlash / Solstice Evo 1 (economy class) and Taiko's per-merge speed-ups were not simulated; Weak overlap (Corvid 12%, Scargale 20 / 25%, Lunaris 25%) is dead next to Kneel / Dread by design; the E07 fix makes Grasp's lane rescue real, which strengthens E07 a little in World 3 (not simulated).
