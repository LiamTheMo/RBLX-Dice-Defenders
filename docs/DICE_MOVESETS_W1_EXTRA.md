# World 1 leftovers: R04 Gate Hound (rewrite) and S04 Sanguine (new)

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

Status: **IMPLEMENTED 2026-12-16** (data in `Shared/Movesets/Rare.luau` and `Secret.luau`, spec `tests/luau/moveset_w1_extra.spec.luau`; deviations and verified assumptions in section 9). The design text below is kept as written; where it differs, section 9 wins. Original note: no `src` edits were made when this was written; every Lua block below was paste-ready (R04 replaces the `R04 = {...}` entry in `src/shared/Movesets/Rare.luau`, S04 goes in `src/shared/Movesets/Secret.luau`) but has NOT been run through `Moveset.Validate()` or any spec. Companion to [DICE_MOVESETS_W1_NEW.md](DICE_MOVESETS_W1_NEW.md) (same format, balance method and engine primitives N1-N3; read its sections 3 and 4 first). Written under the owner's 2026-12-16 authorisation to invent missing movesets from research of the related anime. Anime names appear only in this design note (internal); every player line and move name is an original homage and says "shards", never "tablets".

Format and vocabulary: [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md) and [MOVESET_FRAMEWORK.md](MOVESET_FRAMEWORK.md) section 13. Dice stats: `src/server/Config/Dice.luau`. Briefs (beat names): `Assets/Models/Dice/_overhaul_v3/W1/R04_GateHound/BRIEF.md` (S04 has no brief folder yet: the beats below are its contract). Icons: `Assets/UI/icons/dice/_v2/R04_GateHound.png`, `.../S04_Sanguine.png`.

**New engine primitives: NONE.** Both dice use only vocabulary that exists today (Dmg shapes Front/Strong/Weak/Rand/Chain, Pierce, Bleed, Root, Weak, Slow, Haste, Exec, Charge + `perKey`/`spend`, Passive, Cd, Nth, Atk, Kill, Leak, Spawn, Tap, capstone `scale`). N1 to N3 of the companion doc are NOT used here.

---

## 1. Why these two

| Die | State today | Problem |
|---|---|---|
| R04 Gate Hound (Rare, base 185 x 3 shots, rate 1.15, `spread`) | runs the old "Gale Cut" wind moveset (shove, cyclone, tornado, breeze; capstone tailwind, squall; `Rare.luau` lines 47-92) | theme mismatch: the die is the three-headed gate guard, the brief's beats (three heads, three bites, glare, ghost hound) will not match a wind kit |
| S04 Sanguine (Secret, base 30000, rate 1.0) | no entry, `Secret.luau` is empty; generic `PipTiers` placeholder | boss-only drop of the W1B3 Crimson Knight (`Balance.BossDice = { CourtJester = "S04" }`, 0.1% from wave 51, cap 1%); it must feel like the boss it is dropped from |

Both stay in the World 1 pip-row structure: pip 1-2 core, pip 3 rows, pip 5 rows, pip 7 capstone.

---

## 2. Research (internal; sources)

| Die | What the source shows | Mechanic taken | Sources |
|---|---|---|---|
| R04 Gate Hound | A giant guard hound that serves a gate-dungeon lord: it shielded its master and was fought in an instant dungeon as a gatekeeper. (Sources do not state "three-headed"; that comes from this game's own brief and its icon, so the multi-head design is ours.) The related ant-island fights were won by exploiting a weakness before a heavy hit (venom on scales), i.e. "a guard you must open up". | three bites on three different targets (front, strongest, weakest), bleed on the heavy bite, a lock-jaw root, a glare that marks the boss, a kill-fed pack frenzy | [Cerbie (guard hound) wiki](https://solo-leveling-arise.fandom.com/wiki/Cerbie), [anime vs manhwa differences](https://gamerant.com/solo-leveling-things-anime-changes-from-manhwa/) |
| S04 Sanguine | The blood-red commander knight: a master swordsman, strong, fast, durable, faster and stronger than the hero in pure sword skill; charges its blades with violet lightning (less established, one profile site only); later, as an allied shadow, it can move and control objects without touching them (floating blades) and regenerate from damage while its master has mana. | floating blades as an "oath" meter, blades chain between targets, answering a leaked enemy with a counter (retaliation), a boss duel mark, a final execute | [Blood-Red Commander Igris (fan wiki)](https://solo-leveling.fandom.com/wiki/Blood-Red_Commander_Igris), [Igris (fan wiki)](https://solo-leveling.fandom.com/wiki/Igris), [Igris profile](https://thesololevelingmanga.info/characters/igris/), [powers explainer](https://novelnodes.com/solo-leveling-igris/) |
| In-game tie-in | The Crimson Knight boss is "a duellist: blade rush, armoured ranks, parry, vow" and answers your damage (`docs/BOSS_ABILITIES_V2.md` 3.4). The die is the same knight sworn to you: it keeps the boss's "vow" and "parry" words, turned around. | oath (the vow), retort (the parry, as a counter on a leak), challenge (the boss duel) | internal |
| Earlier design | `docs/_archive/DICE_V3_W1_SoloLeveling.md` W1-R4 and W1-E2 (the first concept rows) | pip 3/5/7 skeletons kept where they fit | internal |

Caveats: the wiki facts disagree on Igris's rank and fan sites carry wrong lore (one page lists a wrong age and setting; only the Fandom pages were used for facts). The lightning detail is a single profile and is used only as a colour hint. Nothing was copied word for word.

---

## 3. Balance method

Same method as the companion doc: **EDPS multiple** = expected damage per attack of the whole kit divided by the base attack, ignoring crit and Power Ups, 1 attack per second, 0.3 own kills per attack, 2.5 enemies inside any 8-stud blast, a Zone ticks `dps x secs x 2.5`, team buffs and control are NOT counted. Two adjustments:

- **R04 is a 3-shot die.** One attack = 3 bites = 3 reference hits of 185 (555 raw). So `EDPS = 1 + (extra reference hits per attack) / 3`. The Rare budget in the companion doc (about 2.5 / 3.8 / 6) was computed against a one-hit base; for a 3-bite die the multiples are lower for the same absolute damage, so R04 is compared in **absolute damage per attack** (`EDPS x base x shots`) against Swarmer.
- **S04** is a Secret with a single-target duellist kit and NO team value except one boss Weak, so it is allowed to sit above S03 Revenant's raw EDPS (S03 carries a board-wide +10% damage +6% speed).

| Die | Pip 1-2 | Pip 3 | Pip 5 | Pip 7 | Pip-7 budget | Absolute per attack (pip 7) | Team value (not in EDPS) |
|---|---|---|---|---|---|---|---|
| R04 Gate Hound | 1.00 | 1.77 | 2.18 | 3.45 | 3.5 | 3.45 x 555 = 1915 (+ rate 1.15) | boss Weak 15%, crit root, bleed |
| R03 Swarmer (reference) | 1.20 | 1.98 | 2.33 | 4.6 | 6 | 4.6 x 500 = 2300 | none |
| S04 Sanguine | 1.64 | 2.14 | 2.84 | 4.8 | 5.0 | 4.8 x 30000 = 144000 | boss Weak 20% + slow |
| S03 Revenant (reference) | 1.05 | 1.5 | 1.7 | 2.7 | 4 | 2.7 x 30000 = 81000 | +10% damage +6% speed to every die, boss seal |

Hand calculation (R04, reference hit = 185, one attack = 3 bites, so base = 3 reference hits):

| Tier | Extra reference hits per attack | EDPS |
|---|---|---|
| pip 3 | triplebite every 3rd attack: (3 x 1.10 + 3 targets x 0.4 dps x 3 s = 3.3 + 3.6) / 3 = 2.30 -> +0.77 | 1.77 |
| pip 5 | passive +12% damage; packhowl about +10% attack speed averaged (0.35 kills/s, +15% for 3 s, 2 stacks); glare is team value | 1.77 x 1.12 x 1.10 = 2.18 |
| pip 7 | scale x1.5 dmg / x1.25 dur: triplebite (3 x 1.65 + 3 x 0.4 x 3.75) / 3 = 3.15 -> +1.05; fangstorm every 8th attack, 9 fangs x 1.35 = 12.15 / 8 = 1.52 -> +0.51; hellbite Tap (3 x 6 + 3 x 1.0 x 5 = 33 per 40 s, 1.15 attacks/s) = 0.72 -> +0.24 | (1 + 1.05 + 0.51 + 0.24) x 1.12 x 1.10 = 3.45 |

Hand calculation (S04, reference hit = 30000 x rate; pierce hits are 0.8 as likely to have 2 targets):

| Tier | Contribution | EDPS |
|---|---|---|
| pip 1-2 | slash pierces 2 for 40%: 2 x 0.4 x 0.8 = +0.64 | 1.64 |
| pip 3 | flyingblade every 6th hit: 3 x 1.0 / 6 = +0.50 | 2.14 |
| pip 5 | oathedge (+4%/oath, avg 4 oath) +0.17; retort (300% x 2.5 targets x 0.02 leaks per attack) +0.15; passive x1.10 dmg x1.05 speed | (2.14 + 0.32) x 1.155 = 2.84 |
| pip 7 | scale x1.5: pierce 0.96, chain 4.5 / 6 = 0.75, oathedge (avg 6 oath) +0.25, retort 0.23; bladestorm 6 blades x (0.75 + 6 oath x 0.06) / 9 s = 0.74; crimsonvow Tap (6 x 1.5 + 0.4 x 6 = 11.4 per 45 s) 0.25 | (1 + 0.96 + 0.75 + 0.25 + 0.23 + 0.74 + 0.25) x 1.155 = 4.8 |

Reading it: R04 matches Swarmer's absolute damage within about 20% at every tier (pip 3: 1.77 x 555 = 982 vs 990; pip 5: 2.18 x 555 = 1210 vs 1165; pip 7: 1915 vs 2300) and adds boss Weak and a root, so it is deliberately a little under Swarmer at pip 7. S04 is the strongest single-target secret by design (boss-only, at most 1% per Crimson Knight kill after wave 50, and it adds no board-wide buff); **tune S04 and the R04 fangstorm first** if the sim flags either (companion doc ruling 13).

---

## 4. R04 Gate Hound (Rare, base 185, shots 3, rate 1.15) - REWRITE

- Read: slate-blue die, light-blue coloured pips, three downward ice fangs on the rear-top edge like a gate's teeth, three tiny hound-head masks hovering at the rear with glowing eyes (`BRIEF.md`). Icon colours `#3F65A3` body, `#74A9E7` pips and ornament, `#213B6B` deep. The old wind kit (shove, cyclone, tornado, tailwind, squall) is deleted entirely: its theme (gale blades) matches nothing on the model.
- Theme: **three heads, three targets, one gate.** The base attack is already three bites on three different enemies (Config `spread`); every ability makes a head sharper (the heavy triple bite), makes a bite lock (the root), makes the glare (the boss mark) or feeds the pack (kills speed it up).
- Role: wide chip damage that scales with enemy count, soft crowd control, boss opener; a Rare that always uses all three shots.
- Synergies: Verdict (three hits per attack = three marks), Dreadwing (many hits spread Dread, and Gate Hound's glare does not overwrite it because Weak is strongest-wins), Effigy (held targets stay for the three bites), Bounty (kills pay and feed packhowl), Swarmer (a second multi-hit die).
- Weaknesses: when fewer than 3 enemies are on the lane the 3 bites double up on the same enemy (the damage still lands, the bleed does not stack on one target); the root is once per enemy for life and never on a boss; no AoE.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | (Dice fields) | every attack | three bolts, each at a different enemy when possible | 3 x 100% |
| 3 | triplebite | every 3rd attack | the three heads bite the front, strongest and weakest enemy harder, they bleed | 110% each, 40%/s 3s |
| 3 | lockjaw | crit | root the bitten enemy (once per enemy, not bosses) | 1.5s |
| 5 | glare | boss spawn | the boss takes more damage | +15% 8s |
| 5 | packhowl | kill | this die attacks faster, stacking twice | +15% 3s, 2 stacks |
| 5 | ward | passive | +damage | 12% |
| 7 | scale | all earlier | +damage, +count, +duration, 25% shorter periods | x1.5 / x1.5 / x1.25 / x0.75 |
| 7 | fangstorm | every 8th attack | fangs bite random enemies | 6 fangs, 90% |
| 7 | hellbite | Tap, 40s cd, auto at 6 enemies or a boss | all three heads bite hard, all bleed | 400% each, 100%/s 4s |

```lua
R04 = {
	moves = {
		{
			id = "triplebite",
			pip = 3,
			on = "Atk",
			every = 3,
			effects = {
				{ fx = "Dmg", shape = "Front", count = 1, mul = 1.1 },
				{ fx = "Dmg", shape = "Strong", count = 1, mul = 1.1 },
				{ fx = "Dmg", shape = "Weak", count = 1, mul = 1.1 },
				{ fx = "Bleed", to = "victims", dps = 0.4, secs = 3 },
			},
		},
		{ id = "lockjaw", pip = 3, on = "Crit", effects = { { fx = "Root", secs = 1.5 } } },
		{
			id = "glare",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = { { fx = "Weak", amount = 0.15, secs = 8 } },
		},
		{ id = "packhowl", pip = 5, on = "Kill", effects = { { fx = "Haste", who = "Self", add = 0.15, secs = 3, stacks = 2 } } },
		{ id = "ward", pip = 5, on = "Passive", dmg = 0.12 },
	},
	capstone = {
		scale = { dmg = 1.5, count = 1.5, dur = 1.25, cd = 0.75 },
		moves = {
			{
				id = "fangstorm",
				on = "Atk",
				every = 8,
				effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.9 } },
			},
			{
				id = "hellbite",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", count = 1, mul = 4 },
					{ fx = "Dmg", shape = "Strong", count = 1, mul = 4 },
					{ fx = "Dmg", shape = "Weak", count = 1, mul = 4 },
					{ fx = "Bleed", to = "victims", dps = 1, secs = 4 },
				},
			},
		},
	},
},
```

Config patch (data only, `src/server/Config/Dice.luau`): R04 keeps `base = 185, rate = 1.15, shots = 3, spread = true`; description becomes "Three heads bite three different enemies when possible." (the old text says "bolts"; one word).

Player lines (pip 3 / 5 / 7, at most 14 words each):
- Pip 3: "Every 3rd attack: all heads bite for 110%, bleeding 40%/s for 3s." (12) / "On crit: root the enemy 1.5s, not bosses, once each." (10)
- Pip 5: "Boss spawns: it takes +15% damage for 8s." (8) / "On kill: +15% attack speed for 3s, stacks twice." (9) / "Passive: +12% damage." (3)
- Pip 7: "All earlier effects: +50% damage, +50% targets, +25% duration." (10) / "Every 8th attack: 6 fangs bite random enemies for 90%." (10) / "Tap (40s cd): all three heads bite for 400%, bleeding 100%/s." (11)

Evo: none (Rare).

Beats (attack beats from `BRIEF.md`; ability beats are the contract for the VFX job):
- Attack: `R04.windup` (three heads dip, eyes glow), `R04.bite` (each head lunges 0.5 stud toward its own target, three blue-white crescents close at the three enemies, 0.15 s), `R04.impact` (claw marks + 4 chips each), `R04.nod` (three small nods staggered 40 ms).
- Ability: `R04.triplebite` (white flares, dark-blue drip arcs on the three targets), `R04.lockjaw` (blue chain ring around the enemy's feet, 1.5 s), `R04.glare` (three-eyes sprite over the boss 8 s, cold blue flash), `R04.packhowl` (the three heads throw their heads back, a pale blue ring pulses, speed chevrons 3 s), `R04.ward` (none, static; heads glow a little brighter), `R04.fangstorm` (six fang streaks across random enemies, 0.6 s, ice dust), `R04.hellbite` (ghost hound sprite leaps across the lane in an arc with trail and speed lines, 0.5 s, then three large bite crescents and a bleed burst).

---

## 5. S04 Sanguine (Secret, base 45000 (was 30000, raised 2026-12-23), rate 1.0) - NEW

- Read: blood-red helm die with sword pips (`#8A1C2B` crimson, `#1B1B2A` near-black, `#F2D2D6` pale blush; icon-measured `#850720 #CB193A #504A61`). A ring of floating blades behind the die, one per oath held.
- Theme: **a sworn duellist.** Kills are oaths; every oath is one more floating blade; the blades chain, answer a leak with a counter, challenge the boss to a duel, and are loosed in one finishing strike. It is the die form of the boss it is dropped from.
- Role: single-target and line-pierce carry, the best boss duellist in World 1; a trophy die (drop 0.1% to 1%, boss kills in World 1 normal runs only).
- Synergies: kill fuel (Manacite, Soul Scythe, Carapax, Swarmer, Bounty), Effigy (held enemies stay in the pierce line), Dreadwing (Weak competes, strongest wins), Rimelord (spike field plus blade chain), Revenant (more kills means more oath and shadows).
- Weaknesses: oath starts empty each match (kills only) and caps at 8; Tap spends the whole meter so the passive oath edge drops to zero for a while; boss Weak does not stack with Dread; no board-wide effect.

| Tier | Move id | Trigger | Effect | Numbers |
|---|---|---|---|---|
| 1-2 core | slash (pip 1) | every hit | the slash pierces the 2 enemies behind the target | 40% |
| 3 | bladeoath | kill | +1 oath (floating blade), up to 8 | +1 |
| 3 | flyingblade | every 6th hit | a blade chains 3 enemies | 100% |
| 5 | oathedge | every hit | extra damage per oath held | +4% each |
| 5 | challenge | boss spawn | the boss takes more damage and is slowed | +20%, -20%, 8s |
| 5 | retort | life lost (30s cd) | every enemy is struck | 300% |
| 5 | vigil | passive | +damage, +speed | 10%, 5% |
| 7 | scale | all earlier | +damage, +count, +duration, 25% shorter periods | x1.5 / x1.5 / x1.25 / x0.75 |
| 7 | bladestorm | every 12s (9s at pip 7) | oath blades fly at random enemies | 4 blades 50% (+6% per oath) |
| 7 | crimsonvow | Tap, 45s cd, auto at 5 enemies or a boss | loose every blade at the strongest enemy; weak foes fall | 600% +40% per oath (spent); non-bosses under 10% hp die, bosses 3% |

```lua
S04 = {
	meters = { oath = { max = 8 } },
	moves = {
		{ id = "slash", pip = 1, on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.4 } } },
		{ id = "bladeoath", pip = 3, on = "Kill", effects = { { fx = "Charge", key = "oath", add = 1 } } },
		{ id = "flyingblade", pip = 3, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 1 } } },
		{ id = "oathedge", pip = 5, on = "Hit", effects = { { fx = "Dmg", shape = "Target", mul = 0.01, perKey = "oath", perMul = 0.04 } } },
		{
			id = "challenge",
			pip = 5,
			on = "Spawn",
			kinds = { Boss = true },
			effects = {
				{ fx = "Weak", amount = 0.2, secs = 8 },
				{ fx = "Slow", amount = 0.2, secs = 8 },
				{ fx = "Seal", secs = 3, evo = 1 },
			},
		},
		{ id = "retort", pip = 5, on = "Leak", cooldown = 30, effects = { { fx = "Dmg", shape = "All", mul = 3 } } },
		{ id = "vigil", pip = 5, on = "Passive", dmg = 0.1, spd = 0.05 },
		-- Evo 2: a second vow, the Tap also leaves the die hungrier.
		{ id = "second", pip = 7, evo = 2, on = "Hit", effects = { { fx = "Emp", who = "Self", add = 0.15, secs = 3 } } },
	},
	capstone = {
		scale = { dmg = 1.5, count = 1.5, dur = 1.25, cd = 0.75 },
		moves = {
			{
				id = "bladestorm",
				on = "Cd",
				every = 12,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.5, perKey = "oath", perMul = 0.06 } },
			},
			{
				id = "crimsonvow",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 6, perKey = "oath", perMul = 0.4, spend = "oath" },
					{ fx = "Exec", pct = 0.1, bossPct = 0.03 },
					{ fx = "Emp", who = "Self", add = 0.3, secs = 6, evo = 2 },
				},
			},
		},
	},
},
```

Config patch (data only): S04 description "Slash hits the front enemy and pierces 2 more for 40%." (the printed "130% front, 60% pierce" text is replaced for the same reason as the companion doc's ruling 3: base 30000 is already the tier's DPS, so the front hit is the 100% base and the pierce is the extra); no new Config field. Slot S04 stays out of every roll pool.

Player lines (at most 14 words):
- Pip 1: "Slash hits the front enemy and pierces 2 more for 40%." (11)
- Pip 3: "On kill: +1 oath, up to 8." (7) / "Every 6th hit: a blade chains 3 enemies for 100%." (10)
- Pip 5: "Hits deal +4% damage per oath held." (7) / "Boss spawns: it takes +20% damage and moves 20% slower, 8s." (12) / "Life lost (30s cd): all enemies take 300%." (8) / "Passive: +10% damage, +5% attack speed." (6)
- Pip 7: "All earlier effects: +50% damage, +25% duration." (7) / "Every 9s: 6 blades hit random enemies for 75%, +6% per oath." (13) / "Tap (45s cd): loose all oath for 900% +40% each; weak foes fall." (13; 600% x 1.5 with `perMul` unscaled, see assumption h)

Evo (optional, uses only existing `evo` flags, none double-hits): Evo 1 "Sworn Duellist": challenge also seals the boss's next ability for 3s. Evo 2 "Crimson Lord": every hit gives +15% damage for 3s (strongest wins) and the Tap grants +30% damage for 6s. Meter size, retort and leak cooldown are unchanged on purpose (no sim yet).

Beats:
- Attack (contract for the VFX job): `S04.windup` (sword drawn, crimson trail, helm eyes flare 0.15 s), `S04.slash` (crimson crescent through the front enemy, a pale blush edge), `S04.impact` (cross-slash flash, 6 chips, thin black smoke), `S04.recoil` (die dips 0.15 s, floating blades shiver).
- Ability: `S04.bladeoath` (a small crimson orb flies from the corpse to the die, one more floating blade lights), `S04.flyingblade` (a single blade zips enemy to enemy, red afterimage), `S04.oathedge` (blades glow brighter by oath, no burst), `S04.challenge` (a thin crimson duelling ring on the boss's feet, two small crossed-swords sprites, 8 s), `S04.retort` (every enemy is cut by a blade streak across the lane 0.5 s, then a low red pulse), `S04.vigil` (none, static), `S04.bladestorm` (up to 6 blades from the ring fly at random enemies, dust trail), `S04.crimsonvow` (all floating blades converge on the strongest enemy, white-red flash, the blade ring goes dark and re-forms; Evo 2 adds a faint red aura on the die 6 s), `S04.second` / `S04.sworn` (evo only).

---

## 6. Rulings and assumptions (owner is not asked; change any)

1. Neither die adds a new engine primitive: Gate Hound uses `Atk`, `Crit`, `Spawn`, `Kill`, `Passive` and capstone `Cd`/`Atk`/`Tap`; Sanguine uses a seat meter, `perKey`, `spend`, `Exec`, `Leak` and `Tap`.
2. R04 keeps its core (base 185, rate 1.15, 3 shots, spread). The root stays on a crit (as the earlier brief). The head names "front / strongest / weakest" are written as Dmg shapes inside triplebite and hellbite; the base shots rely on `spread` only (the three bolts hit "a different enemy when possible"), so I did not add head-specific targeting to Config.
3. The old R04 wind moves and their markers (`R04.shove`, `R04.cyclone`, `R04.tornado`, `R04.breeze`, `R04.tailwind`, `R04.squall`) are removed from `Rare.luau` and from any VFX profile that references them; `docs/_archive/MOVESETS_FINAL_Rare.md` and `docs/MOVESET_FRAMEWORK.md` still describe the old Gale Cut text (they are history, not a spec).
4. S04 is expressed relative to base 30000 like the other secrets (companion doc ruling 3): the "130% front" of the first concept is the base hit, the pierce is the extra.
5. S04's retort is a one-time counter on a leak (cooldown 30 s), not a heal, so it cannot reduce the lives lost; it only punishes.
6. Oath persists across waves and merges (seat meter) and is NEVER decayed; the Tap is the only sink. This is the same rule as Carapax's devour (companion doc).
7. Boss Weak: `challenge` (20%) and `glare` (15%) use the existing `Weak` (strongest wins, never stack) with no `bossMul`, because the trigger target is a boss already; a deck with Dreadwing keeps only the highest.
8. Names are original: "Oath", "Vow" (the Tap, as the sound of it), "Bladestorm", "Packhowl", "Lockjaw", "Glare"; no franchise names ("arise", "monarch", "shadow monarch", "marshal"), "shards" only. "Crimson Lord" and "Sworn Duellist" are evo names for the Studio only.
9. No evo for R04 (Rare). S04 evo rows are optional data and can be dropped from the Lua without touching earlier rows.
10. Numbers are first drafts for `tools/sim`; sim S04 first (top of its budget), then R04's fangstorm.

---

## 7. Engine assumptions to verify (existing behaviour I rely on, not new code)

(a) `Dmg` with a `Front` / `Strong` / `Weak` shape fills `victims`, so `Bleed to = "victims"` lands on the three bitten enemies (same assumption as the companion doc's (a)); if not, R04's bleed and its hellbite bleed silently do nothing.
(b) `Haste stacks = 2` stacks per application and each stack keeps its own 3 s timer; if the engine refreshes one timer, packhowl is +15% max, which is within budget (EDPS 2.09).
(c) `Root` honours "once per enemy for life, never a boss" (matches the authoring doc), so lockjaw does nothing on a boss and cannot loop.
(d) On a capstone, `scale` multiplies `mul`, `count`, `dur`, `every` of `Cd` moves, and `Atk` `every`; if `Atk every` is NOT scaled the fangstorm is every 8th attack (the numbers above assume this) and if it is, every 6th (pip-7 EDPS 3.7, still inside the 3.5 budget by 6%).
(e) `Spawn kinds = { Boss = true }` makes the trigger target the boss so the following `Weak` / `Slow` apply to it (the same pattern as Revenant's `cower` and Rimelord's `holdline`).
(f) `Leak` with `cooldown` and `Dmg shape = "All"` works as Carapax's `molt` / Revenant's `reckon` do.
(g) `Exec` runs in a `Tap` effect list after a `Dmg` (R01 uses it in a capstone move); `bossPct = 0.03` keeps a boss inside the existing execute cap.
(h) **`perMul` is probably not scaled by the capstone `scale`** (only `mul`); the pip-7 lines above assume this: 600% x 1.5 = 900% and 40% per oath (not 60%), bladestorm 75% plus 6% per oath. If `perMul` is scaled, S04 pip 7 rises to about 5.3 (6% over its 5.0 budget); lower `oathedge`/`crimsonvow` `perMul` to 0.035 / 0.35 to compensate.
(i) A meter named `oath` shown on the seat needs a pip-text key `oath` in `Shared/PipText` (check the same table Carapax uses for `devour`).
(j) The `Slow` and `Weak` effects on the boss spawn do not pause its first cast (the boss is not mid-cast on spawn).

---

## 8. Risks

1. The R04 rewrite changes a live die (the old text "Gale Cut" is on printed pip rows). Any saved profile keeps its pips; only the ability text and VFX beats change. The roster doc lists a hot id check for `R04` (poison spread, `Match.luau` line about 2055, from an older id map): confirm it does not read Gate Hound before wiring.
2. With fewer than 3 enemies on the lane, triplebite and hellbite hit one enemy up to three times (full damage, bleed applied once). In early waves this is a free damage bonus; check that wave 1-5 are not shortened (companion doc risk 4 is about economy; this one is about the opening).
3. S04 is the highest raw-damage W1 die (4.8 EDPS). As a 0.1% to 1% boss drop its absolute effect on the economy is tiny, but in a Co-op run a single S04 can dominate a seat; sim it with Revenant and Dreadwing together (they do not stack their Weak).
4. S04's `crimsonvow` spends the oath meter: if the auto cast fires on a boss spawn it also empties the oathedge bonus for the fight. If the sim shows the die losing too much, add `need = { key = "oath", n = 3 }` so the auto cast waits.
5. Everything is unvalidated Lua; run `Moveset.Validate()`, `piptext.spec` and the 14-word line cap before wiring, and add `S04` to the Secret allow-list only after the boss-only drop path (`Balance.BossDice`) passes `bossflag.spec`.

---

## 9. Implementation notes (2026-12-16): deviations from the design above

Spec `tests/luau/moveset_w1_extra.spec.luau` (14 cases: validation, text rules, every ability's trigger and numbers on `Match.Step` scenarios, boss halving, one-enemy and boss-only edge cases, determinism); the existing moveset / piptext / pipabilities / match / bossflag specs pass. **No engine addition.** Quick `tools/sim` (solo, upgrade 0.5, 12 seeds, deck `L07 L04 E04 R01 C01`, the new die in the slot of its rarity): base 58.3 mean wave, R04 58.1, S04 58.2. No outlier; both dice sit at the base within noise (S04 replaced L07).

**Assumptions checked against the code**

| | Result |
|---|---|
| (a) `Dmg` Front / Strong / Weak fill `victims` for `Bleed to = "victims"` | TRUE (within the same move, which is where triplebite and hellbite keep their bleed). |
| (b) `Haste stacks = 2` keeps a timer per stack | FALSE: one shared timer, each application refreshes it and adds a stack up to 2 (+30% max, all stacks end together 3s after the last kill). Inside the budget (EDPS 2.09, the design's own fallback). |
| (c) `Root`: once per enemy for life, never a boss | TRUE (spec: second crit does nothing, a boss is never rooted). |
| (d) capstone `scale` and `Atk every` | `every` is NOT scaled (fangstorm stays every 8th attack, as the numbers assume). But `scale.count = 1.5` DOES reach `triplebite`: a `count = 1` row becomes 2, so six bites. See deviation below. `scale.cd` is inert (no `Cd` period, no `Atk every`, and the Tap is a signature row). |
| (e) `Spawn kinds = { Boss = true }` targets the boss | TRUE (glare, challenge). |
| (f) `Leak` + `cooldown` + `Dmg All` | TRUE (retort, 30s). |
| (g) `Exec` after a `Dmg` in a Tap | TRUE; `bossPct = 0.03` takes 3% of a boss's max health. |
| (h) `perMul` is not scaled by the capstone | TRUE. Signature rows (pip 7) are never scaled at all, so bladestorm and crimsonvow carry their FINAL numbers (the design's x1.5 / x0.75 applied by hand). |
| (i) a PipText key for the oath meter | NOT NEEDED: meters are shown by the generated text of the rows that use them (`txt` templates say "oath"); there is no per-meter key table. |
| (j) Slow / Weak on a boss spawn do not pause its first cast | TRUE (a spawning boss is not mid-cast; `Seal` only acts on an idle ability, spec with an idle stub). |

**Deviations**

- **R04**: capstone `scale` is `{ dmg 1.5, dur 1.25 }`. The design's `count 1.5` would have doubled triplebite to six bites (rounding 1 x 1.5 to 2) and `cd 0.75` is inert; the text no longer promises "+50% targets" or "25% shorter cooldowns". Everything else (rows, numbers) as designed; the three-bite `Dmg` rows use `Front` / `Strong` / `Weak` as written, the base volley still relies on `spread` only.
- **R04 text**: every line over the 14-word cap has a `txt` template (triplebite, glare, hellbite); the Dice description is "Three heads bite three different enemies when possible, 100% each." (a spec requires a number in the base text of every die with an entry).
- **R04 old kit**: removed from `Rare.luau`. `Match.luau` has no R04 id check any more (the only R04 line is the `Vo` volley flag for `spread`, which is unchanged); the VFX profile `Effects/Dice/Profiles/R04.luau` carries no wind-move marker; `DiceWiring.luau` was not touched. `tests/luau/moveset_rare.spec.luau`: its generic scenario now sets `autoUlt = "Off"` (the Tap is cast by hand there), because at pip 7 the new hellbite auto-cast killed the front enemy before the die's own shot and so hid the `packhowl` Kill row.
- **S04**: `oathedge` has `mul = 0` (a hit with no oath chips 1 hp at most, like Carapax's feast) instead of 0.01; capstone `scale` is `{ dmg 1.5, count 1.5 }` (no `dur`: the pip 7 row is at the 30-word cap; `challenge` stays 8s); signature rows bladestorm (every 9s, 6 blades, 75% + 6% per oath) and crimsonvow (900% + 40% per oath) carry their final numbers; the Dice description is "Slash hits the front enemy and pierces 2 more for 40%." (the old "130% / 60%" text is replaced, no Config field changes); lines over 14 words use `txt` templates. The evolution rows are as designed (Evo 1: challenge also seals the boss's next ability 3s; Evo 2: second vow and a Tap surge).
- **Secret allow-list**: there is none in the code. S04 simply has an entry now; `tests/luau/bossflag.spec.luau` (boss-only drop, never in a roll pool, never featured) passes unchanged.

**Risks that stay open**: S04 and R04 were only simulated in Solo; no Co-op or Duel run. S04's oath starts empty each match, so most of its pip 5 / 7 value needs kills (the sim deck gives it several). R04's `hellbite` auto-casts at six enemies, which is the first thing a Rare Tap does in a wave; if the sim of a full roster shows it dominating, raise its auto threshold.
