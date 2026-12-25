-- Rare dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Rare feel: R05 frost control, XR02 crescent cascade, R04 wind volley, R06 slow venom, XR05 team support, R01 grading and execution,
-- R02 economy. Tiers: pip 3 = two new abilities, pip 5 = a passive plus a second ability, pip 7 = capstone (scale + signature).
return {
	-- Mist Veil: the mist chills what it touches; a brittle target is cracked open, a patch slows the lane, Moonlit Fog stops it.
	R05 = {
		moves = {
			{
				id = "brittle",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = { { fx = "Weak", amount = 0.2, secs = 4 } },
			},
			{
				id = "rime",
				pip = 3,
				on = "Crit",
				effects = { { fx = "Freeze", secs = 1, bossSlow = 0.2 } },
			},
			{
				id = "patch",
				pip = 7,
				on = "Cd",
				every = 10,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 6, dps = 0.45, slow = 0.4 } },
			},
			{ id = "chill", pip = 5, on = "Passive", dmg = 0.15, vs = { Boss = 0.2 } },
			{
				id = "fog",
				pip = 5,
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 2, bossSlow = 0.4 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 5 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},
	-- Gate Hound: three heads, three targets. The triple bite and its bleed, a lock-jaw root on a crit, a boss glare, a pack frenzy; the capstone adds fangs and a hell bite.
	R04 = {
		moves = {
			{
				id = "triplebite",
				txt = "Every {every:ord} attack: heads bite front, toughest, weakest for {fx1.mul:pct}, bleed {fx4.dps:pct}/s {fx4.secs:secs}",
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
				txt = "Boss spawns: it takes +{fx1.amount:pct} damage for {fx1.secs:secs}",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Weak", amount = 0.15, secs = 8 } },
			},
			{
				id = "packhowl",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.15, secs = 3, stacks = 2 } },
			},
			{ id = "ward", pip = 5, on = "Passive", dmg = 0.12 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "fangstorm",
					on = "Atk",
					every = 8,
					effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.9 } },
				},
				{
					id = "hellbite",
					txt = "Tap ({cooldown:secs} cd): all heads bite {fx1.mul:pct}, bleed {fx4.dps:pct}/s {fx4.secs:secs}",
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
	-- Wisteria: the core venom is kept; a dying poisoned enemy bursts into petals, a venom dose lands now and then, a night bloom poisons all.
	R06 = {
		moves = {
			{
				id = "bloom",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Dmg", shape = "Zone", radius = 9, mul = 1.2 } },
			},
			{
				id = "venom",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Poison", dps = 0.2, secs = 6, stacks = 3 } },
			},
			{
				id = "numb",
				pip = 5,
				on = "Hit",
				streak = 4,
				effects = { { fx = "Stun", secs = 1.5 } },
			},
			{ id = "toxin", pip = 5, on = "Passive", dmg = 0.1, vs = { Brute = 0.3 } },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "nightbloom",
					on = "Cd",
					every = 20,
					effects = { { fx = "Poison", to = "all", dps = 0.3, secs = 8, stacks = 3 } },
				},
			},
		},
	},
	-- Rank Mark: three hits in a row rank an enemy up; a kill passes the grade on; bosses are graded on arrival; judgement deletes the weak.
	R01 = {
		moves = {
			{
				id = "rankup",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = { { fx = "Dmg", shape = "Zone", radius = 10, mul = 1 } },
			},
			{
				id = "pass",
				pip = 3,
				on = "Kill",
				txt = "On kill: {fx1.count:num} behind take {fx1.mul:pct} and +{fx2.amount:pct} damage taken ({fx2.secs:secs})",
				effects = {
					{ fx = "Dmg", shape = "Behind", count = 2, mul = 0.8 },
					{ fx = "Weak", to = "victims", amount = 0.15, secs = 5 },
				},
			},
			{ id = "graded", pip = 5, on = "Passive", dmg = 0.1, vs = { Brute = 0.3, Boss = 0.3 } },
			{
				id = "exam",
				pip = 7,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Weak", amount = 0.2, secs = 12.5 } },
			},
			{
				id = "judgement",
				pip = 5,
				on = "Tap",
				cooldown = 30,
				auto = { enemies = 5, boss = true },
				effects = { { fx = "Exec", pct = 0.15, bossPct = 0.04 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},
	-- Loot Pouch: pays MP in small steps, makes summons free, makes Power Ups cheaper and shares the spoils with the teammate.
	R02 = {
		moves = {
			{
				id = "stipend",
				pip = 3,
				on = "Wave",
				effects = { { fx = "MP", cost = 0.5 } },
			},
			{
				id = "bounty",
				pip = 5,
				on = "Kill",
				kinds = { Brute = true, Boss = true },
				effects = { { fx = "MP", cost = 1 } },
			},
			{ id = "haggle", pip = 5, on = "Passive", dmg = 0.1, spd = 0.1 },
			{
				id = "freebie",
				pip = 5,
				on = "KillA",
				every = 10,
				effects = { { fx = "Free", n = 1 } },
			},
			{
				id = "jackpot",
				pip = 3,
				on = "Tap",
				cooldown = 60,
				auto = { enemies = 4, boss = true },
				effects = { { fx = "Free", n = 3 } },
			},
		},
		capstone = {
			scale = { buff = 1.5, cd = 0.8 },
			moves = {
				{
					id = "spoils",
					on = "Cd",
					every = 20,
					txt = "Every {every:secs}: +{fx1.cost:num} summons of MP for you, {fx2.cost:num} for your teammate",
					effects = {
						{ fx = "MP", cost = 2 },
						{ fx = "MP", cost = 1, mate = true },
					},
				},
			},
		},
	},

	-- R03 Swarmer (Rift Dungeon): many small bites. Kills send ants, every fifth hit bites through, a colony sweep at pip 7.
	-- Core (Config/Dice): every 3rd attack a second ant bites another enemy for 60%.
	R03 = {
		moves = {
			{
				id = "hatch",
				pip = 3,
				on = "Merged",
				pvePair = true,
				txt = "PvE merge: hatch {fx1.n:num} basic copy of the result.",
				effects = { { fx = "Spawn", copyResult = true, n = 1 } },
			},
			{
				id = "brood",
				pip = 3,
				on = "Kill",
				txt = "On kill: {fx1.count:num} ants bite random enemies for {fx1.mul:pct}.",
				effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.7 } },
			},
			{
				id = "gnaw",
				pip = 3,
				on = "Nth",
				every = 5,
				txt = "Every {every:ord} hit: bite {fx1.count:num} enemies behind for {fx1.mul:pct}.",
				effects = { { fx = "Dmg", shape = "Behind", count = 2, mul = 0.9 } }, -- Behind (not Pierce): the capstone scale reaches it
			},
			{
				id = "frenzy",
				pip = 5,
				on = "Summon",
				txt = "On summon: +{fx1.add:pct} attack speed for {fx1.secs:secs}.",
				effects = { { fx = "Haste", who = "Self", add = 0.25, secs = 4, stacks = 1 } },
			},
			-- the hive: every other Swarmer on the board makes this one faster
			{ id = "chitin", pip = 5, on = "Passive", per = "Same", max = 6, spd = 0.06 },
		},
		capstone = {
			scale = { dmg = 1.5, count = 1.5, dur = 1.25 },
			moves = {
				{
					id = "colony",
					on = "Cd",
					every = 10,
					txt = "Every {every:secs}: {fx1.count:num} ants bite random enemies for {fx1.mul:pct}.",
					effects = { { fx = "Dmg", shape = "Rand", count = 8, mul = 1.2 } },
				},
			},
		},
	},

	-- R07 Taiko (Infinite Rooms): rhythm. A beat meter from kills, a loud finale every 4th hit, merges quicken the row, a three-blast score.
	R07 = {
		meters = { beat = { max = 4 } },
		moves = {
			{ id = "bomb", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.35 } } },
			{
				id = "finale",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Zone", radius = 12, mul = 1.5, self = true },
					{ fx = "Stun", to = "victims", secs = 0.5 },
				},
			},
			{ id = "cadence", pip = 3, on = "Kill", effects = { { fx = "Charge", key = "beat", add = 1 } } },
			{
				id = "encore",
				txt = "Each hit: blast {fx1.radius:studs}, +{fx1.perMul:pct} damage per beat",
				pip = 5,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0, perKey = "beat", perMul = 0.1 } },
			},
			{ id = "tempo", pip = 5, on = "MergeA", effects = { { fx = "Haste", who = "Row", add = 0.2, secs = 6 } } },
			{ id = "groove", pip = 5, on = "Passive", dmg = 0.12 },
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "score",
					txt = "Tap ({cooldown:secs} cd, full beats): hit all {fx1.mul:pct} three times, stun {fx4.secs:secs}",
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

	-- R08 Bamboo (Infinite Rooms): muzzled until woken. A bite that roots, pink fire, burning kills burst, a rest between waves.
	R08 = {
		moves = {
			{
				id = "bite",
				txt = "At {at:pct} of the lane ({cooldown:secs} cd): bite {fx1.mul:pct}, root {fx2.secs:secs}",
				pip = 3,
				on = "Lane",
				at = 0.5,
				cooldown = 5,
				effects = { { fx = "Dmg", shape = "Crosser", mul = 0.8 }, { fx = "Root", to = "victims", secs = 1.5 } },
			},
			{
				id = "spark",
				pip = 7,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Zone", radius = 6, mul = 0.75, self = true },
					{ fx = "Burn", to = "victims", dps = 0.75, secs = 4 },
				},
			},
			{
				id = "bloodfire",
				txt = "Burning enemy dies: blast {fx1.radius:studs} for {fx1.mul:pct}, burn {fx2.secs:secs}",
				pip = 5,
				on = "KillA",
				when = { Burning = true },
				effects = {
					{ fx = "Dmg", shape = "Zone", radius = 8, mul = 0.6 },
					{ fx = "Burn", to = "victims", dps = 0.3, secs = 3 },
				},
			},
			{ id = "nap", pip = 5, on = "Clear", effects = { { fx = "Emp", who = "Self", add = 0.2, secs = 40 } } },
			{ id = "calm", pip = 5, on = "Passive", dmg = 0.12 },
			{
				id = "rage",
				pip = 3,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Emp", who = "Self", add = 0.5, secs = 8 },
					{ fx = "Burn", to = "all", dps = 0.25, secs = 8 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- R09 Silkflip: hair and flip. Whips chain, a flip kick goes through a line, a knot ties enemies so hits are shared (Link).
	-- Core: the whip chains to 1 more enemy for 60% (the pip 1 `whip` move).
	R09 = {
		moves = {
			{ id = "whip", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Chain", count = 1, mul = 0.6 } } },
			{
				id = "flip",
				pip = 3,
				on = "Atk",
				every = 4,
				effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.8 } },
			},
			{
				id = "bind",
				pip = 3,
				on = "Nth",
				every = 7,
				effects = { { fx = "Freeze", secs = 1.2, bossSlow = 0.2 } },
			},
			{
				id = "knot",
				pip = 7,
				on = "Nth",
				every = 5,
				effects = { { fx = "Link", count = 3, share = 0.45, secs = 5 } },
			},
			{ id = "agile", pip = 5, on = "Passive", spd = 0.12 },
			{
				id = "ballet",
				pip = 5,
				on = "Tap",
				cooldown = 30,
				auto = { enemies = 5, boss = true },
				effects = { { fx = "Dmg", shape = "Rand", count = 7, mul = 0.85 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, share = 1.5 },
			moves = {},
		},
	},

	-- R10 Maleye: the grudge. A stacked curse, a bonus on burning enemies (the hot-water rule as a combo), stored damage that returns.
	-- Core: the gaze curses the target, +8% damage taken per stack, 3 stacks, 4s (the pip 1 `gaze` move).
	R10 = {
		moves = {
			{ id = "gaze", pip = 1, on = "Hit", effects = { { fx = "Curse", amount = 0.08, secs = 4, stacks = 3 } } },
			{
				id = "scald",
				pip = 3,
				on = "Hit",
				when = { Burning = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.4 } },
			},
			{
				id = "steam",
				pip = 3,
				on = "Nth",
				every = 6,
				effects = {
					{ fx = "Dmg", shape = "Zone", radius = 8, mul = 0.8, self = true },
					{ fx = "Burn", to = "victims", dps = 0.3, secs = 3 },
				},
			},
			{
				id = "grudge",
				pip = 7,
				on = "Cd",
				every = 8,
				effects = { { fx = "Curse", to = "strong", amount = 0.15, secs = 6, stacks = 1, store = 0.5 } },
			},
			{ id = "spite", pip = 5, on = "Passive", dmg = 0.12 },
			{
				id = "omen",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): curse the toughest +{fx1.amount:pct} {fx1.secs:secs}, hit {fx2.mul:pct}",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Curse", to = "strong", amount = 0.5, secs = 5, stacks = 1, store = 0.4 },
					{ fx = "Dmg", shape = "Strong", mul = 2 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- R11 Bassline: gravity. Every effect slows, nothing damages much. Core: every 4th shot a heavy note (8 studs 70%, slow 25%).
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
			{
				id = "well",
				pip = 3,
				on = "Cd",
				every = 8,
				effects = { { fx = "Zone", at = "Front", radius = 9, secs = 4, dps = 0.5, slow = 0.35 } },
			},
			{
				id = "weight",
				pip = 3,
				on = "Hit",
				when = { Slowed = true },
				effects = { { fx = "Weak", amount = 0.12, secs = 2 } },
			},
			-- a wave-start effect has no enemies to reach, so the crescendo slows each enemy as it spawns
			{ id = "crescendo", pip = 5, on = "Spawn", effects = { { fx = "Slow", amount = 0.15, secs = 4 } } },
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

	-- R12 Brolly: line and shelter. A throw through a line, an umbrella that returns after kills, a canopy over the neighbours.
	-- Core: the throw pierces the enemy behind for 55% (the pip 1 `throw` move).
	R12 = {
		moves = {
			{
				id = "throw",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Behind", count = 1, mul = 0.55 } },
			},
			{
				id = "skewer",
				pip = 7,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 1.5 } },
			},
			{ id = "return", pip = 3, on = "Kill", effects = { { fx = "Dmg", shape = "Rand", count = 1, mul = 0.7 } } },
			{
				id = "shelter",
				txt = "Wave start: adjacent dice +{fx1.add:pct} attack speed for {fx1.secs:secs}",
				pip = 5,
				on = "Wave",
				effects = { { fx = "Haste", who = "Nei", add = 0.2, secs = 6, stacks = 1 } },
			},
			{ id = "canopy", pip = 5, on = "Passive", who = "Nei", dmg = 0.08 },
			{ id = "brolly", pip = 5, on = "Passive", vs = { Brute = 0.15 } },
			{
				id = "ghosts",
				pip = 3,
				txt = "Tap ({cooldown:secs} cd): {fx1.count:num} hits of {fx1.mul:pct}, then rain {fx2.radius:studs} {fx2.secs:secs}",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", count = 5, mul = 0.8 },
					{ fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 0.35, slow = 0.25 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- R13 Hemobow: blood as a weapon. Every beam bleeds; the charged shot's bleed adds to it (one dot per move); kills leave a pool.
	-- Core: the beam pierces 3 enemies behind for 30% and all bleed 10%/s for 3s (the pip 1 `beam` move; base 280).
	R13 = {
		moves = {
			{
				id = "beam",
				txt = "Every hit: pierce {fx2.count:num} for {fx2.mul:pct}, all bleed {fx1.dps:pct}/s for {fx1.secs:secs}",
				pip = 1,
				on = "Hit",
				effects = {
					{ fx = "Bleed", dps = 0.1, secs = 3 },
					{ fx = "Dmg", shape = "Behind", count = 3, mul = 0.3 },
					{ fx = "Bleed", to = "victims", dps = 0.1, secs = 3 },
				},
			},
			{
				id = "charge",
				txt = "Every {every:ord} hit: hit {fx1.mul:pct}, {fx2.mul:pct} to {fx2.count:num} behind, bleed {fx3.dps:pct}/s",
				pip = 3,
				on = "Nth",
				every = 10,
				effects = {
					{ fx = "Dmg", shape = "Target", mul = 4 },
					{ fx = "Dmg", shape = "Behind", count = 3, mul = 2 },
					{ fx = "Bleed", to = "victims", dps = 0.4, secs = 4 },
				},
			},
			{
				id = "pool",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Zone", at = "Target", radius = 8, secs = 3, dps = 0.25, slow = 0.15 } },
			},
			{ id = "thicken", pip = 5, on = "Passive", dmg = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "comet",
					txt = "Tap ({cooldown:secs} cd): toughest takes {fx1.mul:pct}, all take {fx2.mul:pct} and bleed",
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

	-- R14 Duskveil: ground control and a mark. The core drops a curtain zone every 3s (the pip 1 `drop` move; base 250).
	R14 = {
		moves = {
			{
				id = "drop",
				pip = 1,
				on = "Cd",
				every = 3,
				effects = { { fx = "Zone", at = "Front", radius = 8, secs = 3, dps = 0.4, slow = 0.15 } },
			},
			{
				id = "hush",
				txt = "Boss spawns: seal {fx1.secs:secs}, it takes +{fx2.amount:pct} damage",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 3 }, { fx = "Weak", amount = 0.2, secs = 6 } },
			},
			{
				id = "dim",
				txt = "Every {every:secs}: all take +{fx1.amount:pct} damage, bosses half",
				pip = 3,
				on = "Cd",
				every = 20,
				effects = { { fx = "Weak", to = "all", amount = 0.15, secs = 5, bossMul = 0.5 } },
			},
			{
				id = "fold",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 1.2 } },
			},
			{
				id = "wide",
				pip = 5,
				on = "Cd",
				every = 9,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 4, dps = 0.3, slow = 0.2 } },
			},
			{ id = "shade", pip = 5, on = "Passive", who = "Row", dmg = 0.08 },
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25, dur = 1.25 },
			moves = {
				{
					id = "nightfall",
					txt = "Tap ({cooldown:secs} cd): zone {fx1.radius:studs} for {fx1.secs:secs}, all take +{fx2.amount:pct} damage",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Zone", at = "Front", radius = 20, secs = 8, dps = 0.6, slow = 0.3 },
						{ fx = "Weak", to = "all", amount = 0.3, secs = 8, bossMul = 0.5 },
					},
				},
			},
		},
	},

	-- R15 Clapswap: the board is a puzzle. Dice trade places. Core: the clap chains to the next enemy for 70% (the pip 1 `clap` move; base 340).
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
				txt = "When merged: swap two dice, this die +{fx2.add:pct} damage {fx2.secs:secs}",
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
			{
				id = "slam",
				pip = 7,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Chain", count = 2, mul = 1.5 } },
			},
			{
				id = "encore",
				pip = 1,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 5, boss = true },
				txt = "Tap ({cooldown:secs} cd): swap with a random die, neighbours +{fx2.add:pct} damage {fx2.secs:secs}",
				effects = {
					{ fx = "Swap" },
					{ fx = "Emp", who = "Nei", add = 0.35, secs = 6 },
					{ fx = "Emp", who = "Self", add = 0.35, secs = 6 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- R16 Vowcoin: every gain costs something. Slower now, hit harder later; MP paid for a board boost (a payment that fails stops the move).
	-- Core (Config/Dice): a heavy coin, 40% more damage and 20% slower.
	R16 = {
		moves = {
			{
				id = "vow",
				txt = "Every {every:secs}: all dice -{fx1.amount:pct} speed {fx1.secs:secs}, toughest takes {fx2.count:num} hits of {fx2.mul:pct}",
				pip = 3,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Recoil", amount = 0.2, secs = 3 },
					{ fx = "Dmg", shape = "Strong", count = 2, mul = 3 },
				},
			},
			{
				id = "tithe",
				pip = 7,
				on = "Wave",
				txt = "Wave start: pay a summon of MP, all dice +{fx2.add:pct} damage {fx2.secs:secs}",
				effects = {
					{ fx = "MP", cost = -1 },
					{ fx = "Emp", who = "All", add = 0.3, secs = 30 },
					{ fx = "Emp", who = "Mate", add = 0.15, secs = 30 },
				},
			},
			{ id = "ledger", pip = 5, on = "Passive", dmg = 0.1 },

			{
				-- the vow: a die of yours is the price
				id = "forfeit",
				pip = 5,
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				txt = "Tap ({cooldown:secs} cd): give up a weak die, all +{fx2.add:pct} {fx2.secs:secs}, strongest takes {fx3.mul:pct}",
				effects = {
					{ fx = "Eat", pip = 2, must = true },
					{ fx = "Emp", who = "All", add = 0.4, secs = 12 },
					{ fx = "Dmg", shape = "Strong", mul = 6 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5 },
			moves = {},
		},
	},
}
