-- Rare dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Rare feel: R01 frost control, R02 crescent cascade, R03 wind volley, R04 slow venom, R05 team support, R06 grading and execution,
-- R07 economy. Tiers: pip 3 = two new abilities, pip 5 = a passive plus a second ability, pip 7 = capstone (scale + signature).
return {
	-- Mist Veil: the mist chills what it touches; a brittle target is cracked open, a patch slows the lane, Moonlit Fog stops it.
	R01 = {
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
				pip = 5,
				on = "Cd",
				every = 10,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 0.3, slow = 0.4 } },
			},
			{ id = "chill", pip = 5, on = "Passive", dmg = 0.15, vs = { Boss = 0.2 } },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "fog",
					on = "Tap",
					cooldown = 40,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Freeze", to = "all", secs = 2.5, bossSlow = 0.4 },
						{ fx = "Weak", to = "all", amount = 0.25, secs = 6 },
					},
				},
			},
		},
	},
	-- Moon Slash: the crescent splits on a crit, a full moon crosses the lane, overkill spills behind, seven crescents rain.
	R02 = {
		moves = {
			{
				id = "split",
				pip = 3,
				on = "Crit",
				effects = { { fx = "Dmg", shape = "Chain", count = 2, mul = 1 } },
			},
			{
				id = "fullmoon",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "All", mul = 0.5 } },
			},
			{ id = "waxing", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1 },
			{
				id = "spill",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Dmg", shape = "Behind", count = 3, over = 0.6 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 2 },
			moves = {
				{
					id = "rain",
					on = "Cd",
					every = 16,
					effects = { { fx = "Dmg", shape = "Rand", per = "pip", mul = 1.8 } },
				},
			},
		},
	},
	-- Gale Cut: gusts shove enemies back and a cyclone of blades strikes at random; a tornado stays on the lane; merges bring a tailwind.
	R03 = {
		moves = {
			{
				id = "shove",
				pip = 3,
				on = "Hit",
				chance = 0.3,
				effects = { { fx = "Pull", frac = 0.04 } },
			},
			{
				id = "cyclone",
				pip = 3,
				on = "Atk",
				every = 5,
				effects = { { fx = "Dmg", shape = "Rand", count = 5, mul = 1.5 } },
			},
			{
				id = "tornado",
				pip = 5,
				on = "Cd",
				every = 10,
				effects = { { fx = "Zone", at = "Front", radius = 10, secs = 5, dps = 1.2, slow = 0.2 } },
			},
			{ id = "breeze", pip = 5, on = "Passive", spd = 0.12 },
		},
		capstone = {
			scale = { dmg = 1.5, count = 2 },
			moves = {
				{
					id = "tailwind",
					on = "MergeA",
					effects = { { fx = "Haste", who = "Nei", add = 0.3, secs = 6 } },
				},
				{
					id = "squall",
					on = "Cd",
					every = 20,
					txt = "Every {every:secs}: rewind the lane {fx1.frac:pct}, hit all for {fx2.mul:pct}",
					effects = {
						{ fx = "Pull", to = "all", frac = 0.1 },
						{ fx = "Dmg", shape = "All", mul = 2 },
					},
				},
			},
		},
	},
	-- Wisteria: the core venom is kept; a dying poisoned enemy bursts into petals, a venom dose lands now and then, a night bloom poisons all.
	R04 = {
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
	-- Lantern: guides its neighbours, the teammate and every new die through the night; the festival lights the whole table.
	R05 = {
		moves = {
			{
				id = "kindle",
				pip = 3,
				on = "Wave",
				effects = { { fx = "Emp", who = "Nei", add = 0.25, secs = 10 } },
			},
			{
				id = "beacon",
				pip = 3,
				on = "Summon",
				effects = { { fx = "Haste", who = "Trig", add = 0.4, secs = 5 } },
			},
			{ id = "glow", pip = 5, on = "Passive", spd = 0.1, who = "Row" },
			{
				id = "guide",
				pip = 5,
				on = "Wave",
				effects = { { fx = "Boon", add = 0.15, secs = 10 } },
			},
		},
		capstone = {
			scale = { buff = 1.5, dur = 1.25 },
			moves = {
				{
					id = "festival",
					on = "Tap",
					cooldown = 40,
					auto = { enemies = 6, boss = true },
					txt = "Tap ({cooldown:cd}): all dice +{fx1.add:pct} speed, teammate +{fx2.add:pct}, {fx1.secs:secs}",
					effects = {
						{ fx = "Haste", who = "All", add = 0.4, secs = 8 },
						{ fx = "Boon", add = 0.3, secs = 8 },
					},
				},
				{
					id = "relay",
					on = "Ally",
					of = "MergeA",
					effects = { { fx = "Emp", who = "All", add = 0.2, secs = 5 } },
				},
			},
		},
	},
	-- Rank Mark: three hits in a row rank an enemy up; a kill passes the grade on; bosses are graded on arrival; judgement deletes the weak.
	R06 = {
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
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Weak", amount = 0.2, secs = 10 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "judgement",
					on = "Tap",
					cooldown = 30,
					auto = { enemies = 5, boss = true },
					effects = { { fx = "Exec", pct = 0.15, bossPct = 0.04 } },
				},
			},
		},
	},
	-- Loot Pouch: pays MP in small steps, makes summons free, makes Power Ups cheaper and shares the spoils with the teammate.
	R07 = {
		moves = {
			{
				id = "stipend",
				pip = 3,
				on = "Wave",
				effects = { { fx = "MP", cost = 0.5 } },
			},
			{
				id = "bounty",
				pip = 3,
				on = "Kill",
				kinds = { Brute = true, Boss = true },
				effects = { { fx = "MP", cost = 1 } },
			},
			{ id = "haggle", pip = 5, on = "Passive", dmg = 0.1, pu = 0.15 },
			{
				id = "freebie",
				pip = 5,
				on = "KillA",
				every = 10,
				effects = { { fx = "Free", n = 1 } },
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
				{
					id = "jackpot",
					on = "Tap",
					cooldown = 50,
					auto = { enemies = 4, boss = true },
					effects = { { fx = "Free", n = 3 } },
				},
			},
		},
	},
}
