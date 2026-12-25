-- Epic dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
return {
	-- Blaze Form: a flame tide. Burns are the core; pip 3 pools, pip 5 sends a flame beast down the lane, pip 7 is a sky of fire.
	E04 = {
		moves = {
			{
				id = "nova",
				pip = 1,
				on = "Merged",
				pvePair = true,
				txt = "PvE merge: blast all for {fx1.mul:pct}, burn for {fx2.dps:pct}/s for {fx2.secs:secs}.",
				effects = {
					{ fx = "Dmg", shape = "All", mul = 3 },
					{ fx = "Burn", to = "victims", dps = 0.35, secs = 3 },
				},
			},
			{
				id = "pool",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Zone", at = "Target", radius = 6, secs = 4, dps = 0.5, slow = 0.15 } },
			},
			{
				id = "spiral",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Chain", count = 3, mul = 1.2 },
					{ fx = "Burn", to = "victims", dps = 0.4, secs = 3 },
				},
			},
			{
				id = "beast",
				txt = "Every {every:secs}: flame beast burns the lane, {fx2.dps:pct} damage/s",
				pip = 7,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Zone", at = "Front", radius = 10, secs = 6, dps = 1.2 },
					{ fx = "Burn", to = "all", dps = 0.6, secs = 5 },
				},
			},
			{ id = "fervor", pip = 5, on = "Passive", dmg = 0.2 },
			{
				id = "sky",
				pip = 5,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 2 },
					{ fx = "Burn", to = "all", dps = 0.65, secs = 5 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
			moves = {},
		},
	},

	-- Shade Twin: a fallen shadow rises and fights as you. Echo hits, a shadow per summon, merge surges, then borrow a neighbour's form.
	E01 = {
		moves = {
			{ id = "echo", pip = 7, on = "Hit", chance = 0.3, effects = { { fx = "Repeat", mul = 0.75 } } },
			{ id = "rise", pip = 3, on = "Summon", effects = { { fx = "Shadow", cap = 2, mul = 0.5 } } },
			{
				id = "surge",
				pip = 5,
				on = "MergeA",
				effects = { { fx = "Emp", who = "Self", add = 0.25, secs = 5 } },
			},
			{ id = "swift", pip = 5, on = "Passive", spd = 0.1 },
			{
				id = "extract",
				pip = 3,
				on = "Tap",
				pick = "Cell",
				cooldown = 45,
				effects = { { fx = "Morph", secs = 13.5, adj = true } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.5, count = 2 },
			moves = {},
		},
	},

	-- E07 Grasp (Psi Orbit): a mind grip. Core pull; pip 3 emergency pull + root on crit; pip 5 gravity well; pip 7 the throw.
	E07 = {
		moves = {
			{
				id = "rescue",
				pip = 3,
				on = "Lane",
				at = 0.85,
				cooldown = 6,
				effects = { { fx = "Pull", frac = 0.2, bossMul = 0 } },
			},
			{ id = "grip", pip = 3, on = "Crit", effects = { { fx = "Root", secs = 1.5 } } },
			{
				id = "well",
				txt = "Every {every:secs}: gravity well, slow {fx1.slow:pct}, root {fx2.secs:secs}",
				pip = 7,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Zone", at = "Front", radius = 7, secs = 4, dps = 0.45, slow = 0.4 },
					{ fx = "Root", to = "front", secs = 2.5 },
				},
			},
			{ id = "focus", pip = 5, on = "Passive", dmg = 0.1, spd = 0.1 },
			{
				id = "throw",
				pip = 1,
				txt = "Tap ({cooldown:secs} cd, pick target): pull back {fx1.frac:pct}, hit for {fx2.mul:pct} damage",
				on = "Tap",
				pick = "Enemy",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Pull", to = "pick", frac = 0.5, bossMul = 0.2 },
					{ fx = "Dmg", shape = "Pick", mul = 2 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, frac = 1.5 },
			moves = {},
		},
	},

	-- E02 Effigy (Rift Dungeon): a gate that makes enemies stop. Freezes the front enemy, pays MP for a held kill, roots the lane at pip 7.
	-- Core (Config/Dice): +25% damage against armored enemies. Bosses are slowed, never frozen (Freeze bossSlow).
	E02 = {
		moves = {
			{
				id = "kneel",
				pip = 3,
				on = "Cd",
				every = 6,
				txt = "Every {every:secs}: smash the front enemy for {fx1.mul:pct}, freeze {fx2.secs:secs}, +{fx3.amount:pct} damage taken.",
				effects = {
					{ fx = "Dmg", shape = "Front", count = 1, mul = 1.5 },
					{ fx = "Freeze", to = "victims", secs = 1.5, bossSlow = 0.3 },
					{ fx = "Weak", to = "victims", amount = 0.25, secs = 1.5 },
				},
			},
			{
				id = "threshold",
				pip = 3,
				on = "Lane",
				at = 0.8,
				cooldown = 8,
				txt = "At {at:pct} of the lane: freeze {fx1.secs:secs}, {cooldown:secs} cooldown.",
				effects = { { fx = "Freeze", to = "crosser", secs = 1, bossSlow = 0.3 } },
			},
			{
				id = "tribute",
				pip = 5,
				on = "KillA",
				when = { Held = true },
				cooldown = 1,
				txt = "Killing a frozen enemy pays {fx1.cost:num} summons of MP.",
				effects = { { fx = "MP", cost = 0.1 } },
			},
			{
				id = "prostrate",
				pip = 5,
				on = "Cd",
				every = 9,
				txt = "Every {every:secs}: smash {fx1.count:num} front enemies for {fx1.mul:pct}, freeze {fx2.secs:secs}.",
				effects = {
					{ fx = "Dmg", shape = "Front", count = 2, mul = 0.8 },
					{ fx = "Freeze", to = "victims", secs = 1.5, bossSlow = 0.3 },
				},
			},
			{ id = "patience", pip = 5, on = "Passive", dmg = 0.15 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 }, -- the design's cd = 0.75 is inert: the engine never applies a cd scale to a Cd period
			moves = {
				{
					id = "reckoning",
					on = "KillA",
					every = 5,
					cooldown = 15,
					txt = "Every {every:ord} kill ({cooldown:secs} cd): root all {fx1.secs:secs}, +{fx2.amount:pct} damage taken {fx2.secs:secs}.",
					effects = {
						{ fx = "Root", to = "all", secs = 1.5 },
						{ fx = "Weak", to = "all", amount = 0.2, secs = 4 },
					},
				},
			},
		},
	},

	-- E03 Rimelord (Rift Dungeon): an archer commander that chills, then punishes chilled targets. Seals a boss on spawn.
	-- Core (Config/Dice): every arrow slows 20% for 1.5s.
	E03 = {
		moves = {
			{
				id = "spikes",
				pip = 3,
				on = "Nth",
				every = 4,
				txt = "Every {every:ord} hit: ice spikes, {fx1.radius:studs}, {fx1.secs:secs}, slow {fx1.slow:pct}.",
				effects = { { fx = "Zone", at = "Target", radius = 8, secs = 4, dps = 0.3, slow = 0.3 } },
			},
			{
				id = "rime",
				pip = 3,
				on = "Crit",
				txt = "On crit: freeze {fx1.secs:secs}, bosses slowed {fx1.bossSlow:pct}.",
				effects = { { fx = "Freeze", secs = 1.2, bossSlow = 0.25 } },
			},
			{
				id = "coldsnap",
				pip = 5,
				on = "Hit",
				when = { Slowed = true },
				txt = "Hits on slowed enemies deal +{fx1.mul:pct} damage.",
				effects = { { fx = "Dmg", shape = "Target", mul = 0.6 } },
			},
			{
				id = "holdline",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				txt = "Boss spawns: seal it {fx1.secs:secs}, it takes +{fx2.amount:pct} damage.",
				effects = { { fx = "Seal", secs = 5 }, { fx = "Weak", amount = 0.15, secs = 5 } },
			},
			{ id = "chill", pip = 5, on = "Passive", spd = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "ricochet",
					on = "Nth",
					every = 6,
					txt = "Every {every:ord} hit: chain {fx1.count:num} enemies for {fx1.mul:pct}, slow {fx2.amount:pct}.",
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
					txt = "Tap: freeze all {fx1.secs:secs}, hit all {fx2.mul:pct}, +{fx3.amount:pct} damage taken.",
					effects = {
						{ fx = "Freeze", to = "all", secs = 2, bossSlow = 0.4 },
						{ fx = "Dmg", shape = "All", mul = 1.5 },
						{ fx = "Weak", to = "all", amount = 0.2, secs = 6 },
					},
				},
			},
		},
	},

	-- E05 Penance (Infinite Rooms): weight. Three hits on one enemy lay a Curse that stores damage; a chain drags, a boulder strip flattens the lane.
	E05 = {
		moves = {
			{
				id = "toll",
				txt = "Every {streak:ord} hit on one enemy: curse, +{fx1.amount:pct} damage taken per stack",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = { { fx = "Curse", amount = 0.08, secs = 4, stacks = 3, store = 0.3 } },
			},
			{
				id = "drag",
				txt = "Every {every:ord} hit: axe throw {fx1.mul:pct}, drag back {fx2.frac:pct}",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Target", mul = 1 },
					{ fx = "Pull", to = "victims", frac = 0.1, bossMul = 0 },
				},
			},
			{
				id = "quake",
				txt = "Every {every:secs}: boulder strip {fx1.radius:studs}, {fx1.dps:pct}/s for {fx1.secs:secs}",
				pip = 5,
				on = "Cd",
				every = 9,
				effects = { { fx = "Zone", at = "Front", radius = 8, secs = 3, dps = 0.4 } },
			},
			{
				id = "vigil",
				txt = "Brute or Boss spawns: curse, +{fx1.amount:pct} damage taken {fx1.secs:secs}",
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
					txt = "Tap ({cooldown:secs} cd): crush front {fx1.mul:pct}, boulder strip {fx2.secs:secs}, slow {fx2.slow:pct}",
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

	-- E06 Scargale (Infinite Rooms): scent and recklessness. Crits leave enemies weakened and slowed, hits repeat on them, the Tap costs your own speed.
	E06 = {
		moves = {
			{
				id = "scent",
				pip = 3,
				on = "Crit",
				effects = { { fx = "Weak", amount = 0.2, secs = 5 }, { fx = "Slow", amount = 0.2, secs = 3 } },
			},
			{ id = "gash", pip = 3, on = "Atk", every = 3, effects = { { fx = "Dmg", shape = "Strong", mul = 5 } } },
			{
				id = "ripple",
				txt = "Hits on weakened enemies repeat for {fx1.mul:pct}",
				pip = 5,
				on = "Hit",
				when = { Weakened = true },
				effects = { { fx = "Repeat", mul = 0.8 } },
			},
			{ id = "gale", pip = 5, on = "Passive", spd = 0.15, dmg = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "ruin",
					txt = "Tap ({cooldown:secs} cd): all take {fx1.mul:pct}, +{fx2.amount:pct} damage taken, dice -{fx3.amount:pct} speed {fx3.secs:secs}",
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

	-- E08 Dissonance: the recital. A note meter fills with hits and kills; at six, six portraits strike random enemies and the notes reset.
	E08 = {
		meters = { note = { max = 6 } },
		moves = {
			-- recital is listed before note: the flag earned on one hit is spent on the NEXT hit; its Dmg `spend` empties the meter
			{
				id = "recital",
				pip = 1,
				on = "Hit",
				spend = { key = "chord", n = 1 },
				effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.5, spend = "note" } },
			},
			{
				id = "note",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Charge", key = "note", add = 1, grant = { every = 6, key = "chord" } } },
			},
			{
				id = "verse",
				txt = "On kill: +{fx1.add:num} note, up to six",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Charge", key = "note", add = 1, grant = { every = 6, key = "chord" } } },
			},
			{
				id = "haunt",
				txt = "After a recital: all enemies slowed {fx1.amount:pct} for {fx1.secs:secs}",
				pip = 3,
				on = "Hit",
				after = { id = "recital", within = 0.5, consume = true },
				effects = { { fx = "Slow", to = "all", amount = 0.2, secs = 2 } },
			},
			{
				id = "duet",
				txt = "Wave start: +{fx1.add:num} notes",
				pip = 5,
				on = "Wave",
				effects = { { fx = "Charge", key = "note", add = 2, grant = { every = 6, key = "chord" } } },
			},
			{
				id = "encore",
				txt = "Boss spawns: +{fx1.add:num} notes, filling the meter",
				pip = 7,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Charge", key = "note", add = 6, grant = { every = 6, key = "chord" } } },
			},
			{ id = "pitch", pip = 5, on = "Passive", dmg = 0.10 },
			{
				id = "finale",
				pip = 5,
				on = "Tap",
				cooldown = 40,
				need = { key = "note", n = 3 },
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 0.25, perKey = "note", perMul = 0.3, spend = "note" },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 1.5 },
			moves = {},
		},
	},

	-- E09 Snapfist (base 7280 at 0.40/s keeps the Epic DPS anchor): the tiny punch. Slow and heavy; a bubble shockwave that stuns,
	-- a Weak on every punched enemy and a bonus against big enemies. Core: the bubble hits enemies within 5 studs for 20%.
	E09 = {
		moves = {
			{ id = "bubble", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 5, mul = 0.2 } } },
			{
				id = "burst",
				pip = 7,
				on = "Nth",
				every = 3,
				effects = {
					{ fx = "Dmg", shape = "Zone", radius = 8, mul = 1.05 },
					{ fx = "Stun", to = "victims", secs = 1 },
				},
			},
			{ id = "rush", pip = 3, on = "Kill", kinds = { Brute = true }, effects = { { fx = "CritNext" } } },
			{ id = "dent", pip = 5, on = "Hit", effects = { { fx = "Weak", amount = 0.15, secs = 4 } } },
			{ id = "brawn", pip = 5, on = "Passive", vs = { Brute = 0.2, Boss = 0.2 } },
			{
				id = "quake",
				pip = 3,
				txt = "Tap ({cooldown:secs} cd): front enemy takes {fx1.mul:pct}, crater {fx2.radius:studs} for {fx2.secs:secs}",
				on = "Tap",
				cooldown = 35,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", mul = 3.5 },
					{ fx = "Zone", at = "Front", radius = 10, secs = 3, dps = 0.35 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- E10 Shadowpack: a pack that grows. Hounds build speed, a toad grabs the strongest, a bird dives, a flood. Instant lane effects, no allies.
	-- Core: each bite gives 4% attack speed for 4s, up to 3 stacks (the pip 1 `bite` move; base 2600).
	E10 = {
		moves = {
			{
				id = "bite",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Haste", who = "Self", add = 0.04, secs = 4, stacks = 3 } },
			},
			{
				id = "toad",
				pip = 3,
				on = "Nth",
				every = 6,
				effects = {
					{ fx = "Pull", to = "strong", frac = 0.08, bossMul = 0.5 },
					{ fx = "Stun", to = "strong", secs = 1 },
				},
			},
			{
				id = "pounce",
				pip = 3,
				on = "Atk",
				every = 3,
				effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.9 } },
			},
			{
				id = "nue",
				pip = 7,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 3, mul = 2.1 },
					{ fx = "Stun", to = "victims", secs = 1 },
				},
			},
			-- a pack hunts together: every other Shadowpack on the board counts, and one more joins each wave
			{ id = "pack", pip = 5, on = "Passive", per = "Same", max = 6, dmg = 0.08, spd = 0.04 },
			{
				id = "litter",
				txt = "Wave start: +{fx1.n:num} free Shadowpack",
				pip = 5,
				on = "Wave",
				effects = { { fx = "Spawn", n = 1, own = true } },
			},
			{
				id = "flood",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): flood {fx1.radius:studs}, {fx1.secs:secs}, {fx1.dps:pct}/s, slow {fx1.slow:pct}",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Zone", at = "Front", radius = 20, secs = 4, dps = 0.65, slow = 0.4 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- E11 Soulmold: the palm that reshapes. Core (Config/Dice): every 4th hit cuts 3% of the enemy's current health. Pip 3 a touch that
	-- cuts and misshapes (the target takes more), kills feed it; pip 5 unmakes a misshapen enemy that is nearly dead; pip 7 a full remold.
	E11 = {
		moves = {
			{
				id = "touch",
				txt = "Every {every:ord} hit: cut {fx1.pct:pct} current health, target takes +{fx2.amount:pct} damage",
				pip = 3,
				on = "Nth",
				every = 6,
				effects = {
					{ fx = "PctCur", shape = "Target", pct = 0.04, bossMul = 0.25 },
					{ fx = "Weak", amount = 0.12, secs = 4 },
				},
			},
			{ id = "stitch", pip = 3, on = "Kill", effects = { { fx = "Emp", who = "Self", add = 0.25, secs = 4 } } },
			{
				id = "unmake",
				txt = "Hits on a misshapen enemy: unmake it under {fx1.pct:pct} health",
				pip = 5,
				on = "Hit",
				when = { Weakened = true },
				effects = { { fx = "Exec", shape = "Target", pct = 0.10, bossPct = 0.02 } },
			},
			{ id = "graft", pip = 5, on = "Passive", dmg = 0.10 },

			-- the sculptor: it reshapes a lonely die into a match for another
			{ id = "reshape", pip = 5, on = "Cd", every = 30, effects = { { fx = "Remold" } } },
		},
		capstone = {
			scale = { dmg = 1.5, pct = 1.5, dur = 1.25 },
			moves = {
				{
					id = "remold",
					txt = "Tap ({cooldown:secs} cd, pick target): +{fx1.amount:pct} damage taken, hit {fx2.mul:pct}, unmake under {fx3.pct:pct}",
					on = "Tap",
					pick = "Enemy",
					cooldown = 40,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Weak", to = "pick", amount = 0.25, secs = 6 },
						{ fx = "Dmg", shape = "Pick", mul = 3 },
						{ fx = "Exec", to = "pick", pct = 0.20, bossPct = 0.06 },
					},
				},
			},
		},
	},

	-- E12 Black Spark: the perfect hit. A flash chance, a shockwave after a flash, speed from flashes. Core: 20% of hits flash for +200% (base 2000).
	E12 = {
		moves = {
			-- deep is listed BEFORE flash: it reads a flash of an EARLIER hit (a flash of its own hit would consume itself)
			{
				id = "deep",
				txt = "After a flash: {chance:pct} chance of a shockwave for {fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				chance = 0.2,
				after = { id = "flash", within = 2, consume = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 8 } },
			},
			{
				id = "flash",
				pip = 1,
				on = "Hit",
				chance = 0.2,
				effects = { { fx = "Dmg", shape = "Target", mul = 2 } },
			},
			{
				id = "rush",
				txt = "Each flash: +{fx1.add:pct} attack speed for {fx1.secs:secs}, up to {fx1.stacks:num} stacks",
				pip = 5,
				on = "Hit",
				after = { id = "flash", within = 0.05 },
				effects = { { fx = "Haste", who = "Self", add = 0.25, secs = 4, stacks = 3 } },
			},
			{
				id = "quake",
				pip = 7,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 1.5 } },
			},
			{ id = "edge", pip = 5, on = "Passive", dmg = 0.1 },
			{
				id = "calm",
				pip = 3,
				txt = "Tap ({cooldown:secs} cd): {fx1.count:num} cuts of {fx1.mul:pct} on the toughest, +{fx2.add:pct} speed {fx2.secs:secs}",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Strong", count = 5, mul = 1.35 },
					{ fx = "Haste", who = "Self", add = 0.5, secs = 5, stacks = 1, slot = "calm" },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {},
		},
	},
}
