-- Epic dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
return {
	-- Blaze Form: a flame tide. Burns are the core; pip 3 pools, pip 5 sends a flame beast down the lane, pip 7 is a sky of fire.
	E01 = {
		moves = {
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
				pip = 5,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Zone", at = "Front", radius = 8, secs = 5, dps = 0.8 },
					{ fx = "Burn", to = "all", dps = 0.4, secs = 4 },
				},
			},
			{ id = "fervor", pip = 5, on = "Passive", dmg = 0.2 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
			moves = {
				{
					id = "sky",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Dmg", shape = "All", mul = 3 },
						{ fx = "Burn", to = "all", dps = 1, secs = 6 },
					},
				},
			},
		},
	},

	-- Shade Twin: a fallen shadow rises and fights as you. Echo hits, a shadow per summon, merge surges, then borrow a neighbour's form.
	E02 = {
		moves = {
			{ id = "echo", pip = 3, on = "Hit", chance = 0.3, effects = { { fx = "Repeat", mul = 0.5 } } },
			{ id = "rise", pip = 3, on = "Summon", effects = { { fx = "Shadow", cap = 2, mul = 0.5 } } },
			{
				id = "surge",
				pip = 5,
				on = "MergeA",
				effects = { { fx = "Emp", who = "Self", add = 0.25, secs = 5 } },
			},
			{ id = "swift", pip = 5, on = "Passive", spd = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.5, count = 2 },
			moves = {
				{
					id = "extract",
					on = "Tap",
					pick = "Cell",
					cooldown = 45,
					effects = { { fx = "Morph", secs = 20, adj = true } },
				},
			},
		},
	},

	-- Psi Orbit: a mind grip. Core pull; pip 3 emergency pull + root on crit; pip 5 gravity well; pip 7 the throw.
	E03 = {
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
				pip = 5,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Zone", at = "Front", radius = 7, secs = 3, dps = 0.3, slow = 0.4 },
					{ fx = "Root", to = "front", secs = 2 },
				},
			},
			{ id = "focus", pip = 5, on = "Passive", dmg = 0.1, spd = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, frac = 1.5 },
			moves = {
				{
					id = "throw",
					txt = "Tap ({cooldown:secs} cd, pick target): pull back {fx1.frac:pct}, hit for {fx2.mul:pct} damage",
					on = "Tap",
					pick = "Enemy",
					cooldown = 45,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Pull", to = "pick", frac = 0.8, bossMul = 0.2 },
						{ fx = "Dmg", shape = "Pick", mul = 3 },
					},
				},
			},
		},
	},

	-- Soul Scythe: reaping. Core 4th-hit percent cut; pip 3 sweep + souls, pip 5 souls sharpen it, pip 7 harvest.
	E11 = {
		meters = { souls = { max = 5 } },
		moves = {
			{
				id = "sweep",
				pip = 3,
				on = "Nth",
				every = 3,
				effects = { { fx = "Pierce", count = 2, mul = 0.6 } },
			},
			{
				id = "reap",
				txt = "On kill: gain {fx1.add} soul",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Charge", key = "souls", add = 1 } },
			},
			{
				id = "feast",
				txt = "Every hit: +{fx1.perMul:pct} damage per soul held",
				pip = 5,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Target", mul = 0.05, perKey = "souls", perMul = 0.15 } },
			},
			{
				id = "tide",
				txt = "Each wave clear: gain {fx1.add} soul",
				pip = 5,
				on = "Clear",
				effects = { { fx = "Charge", key = "souls", add = 1 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, pct = 1.5 },
			moves = {
				{
					id = "harvest",
					txt = "Tap ({cooldown:secs} cd): hit all for {fx1.mul:pct} +{fx1.perMul:pct} per soul, {fx2.pct:pct} max health",
					on = "Tap",
					cooldown = 30,
					need = { key = "souls", n = 3 },
					auto = { enemies = 5, boss = true },
					effects = {
						{ fx = "Dmg", shape = "All", mul = 1, perKey = "souls", perMul = 1.2, spend = "souls" },
						{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.25 },
					},
				},
			},
		},
	},

	-- Spirit Knot: fate threads. Core marks 3; pip 3 the knot jumps on a kill, pip 5 ties strong to weak, pip 7 a soul link.
	E12 = {
		moves = {
			{
				id = "jump",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Link", to = "front", count = 3, share = 0.3, secs = 6 } },
			},
			{
				id = "pull",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = { { fx = "Weak", amount = 0.15, secs = 3 } },
			},
			{
				id = "bind",
				txt = "Every {every:secs}: link {fx1.count} enemies, hit the toughest for {fx2.mul:pct}",
				pip = 5,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Link", to = "strong", count = 4, share = 0.5, secs = 5 },
					{ fx = "Dmg", shape = "Strong", mul = 1.2 },
				},
			},
			{ id = "fate", pip = 5, on = "Passive", dmg = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, share = 1.5 },
			moves = {
				{
					id = "soullink",
					on = "Cd",
					every = 20,
					effects = {
						{ fx = "Emp", who = "Self", add = 0.5, secs = 8 },
						{ fx = "Emp", who = "Mate", add = 0.5, secs = 8 },
					},
				},
			},
		},
	},

	-- Curse Coin: a vow with a price. Core mints MP; pip 3 a coin flip, pip 5 Power Ups cheaper and refunded, pip 7 the binding vow.
	E13 = {
		moves = {
			{
				id = "heads",
				txt = "Every {every:secs}, {chance:pct} heads: gain {fx1.cost} summons of MP",
				pip = 3,
				on = "Cd",
				every = 10,
				chance = 0.5,
				effects = { { fx = "MP", cost = 2 } },
			},
			{
				id = "tails",
				txt = "Every {every:secs}, {chance:pct} tails: curse the toughest, +{fx1.amount:pct} damage taken",
				pip = 3,
				on = "Cd",
				every = 10,
				chance = 0.5,
				effects = { { fx = "Curse", to = "strong", amount = 0.25, secs = 6, store = 0.5 } },
			},
			{
				id = "refund",
				txt = "On Power Up: refund {fx1.cost} summon of MP",
				pip = 5,
				on = "PU",
				effects = { { fx = "MP", cost = 0.5 } },
			},
			{ id = "frugal", pip = 5, on = "Passive", pu = 0.15 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, buff = 1.25 },
			moves = {
				{
					id = "vow",
					txt = "Tap ({cooldown:secs} cd): gain {fx1.cost} summons of MP, all +{fx2.add:pct} damage, -{fx3.amount:pct} speed",
					on = "Tap",
					cooldown = 45,
					effects = {
						{ fx = "MP", cost = 5 },
						{ fx = "Emp", who = "All", add = 0.5, secs = 9 },
						{ fx = "Recoil", amount = 0.2, secs = 5 },
					},
				},
			},
		},
	},

	-- Psi Zap: psychic surges. Core hastes a random die; pip 3 merge haste + spark chain, pip 5 two dice, pip 7 overclock and burnout.
	E14 = {
		moves = {
			{
				id = "merge",
				txt = "When merged: the new die +{fx1.add:pct} speed for {fx1.secs:secs}",
				pip = 3,
				on = "Merged",
				effects = { { fx = "Haste", who = "Merged", add = 0.3, secs = 4 } },
			},
			{
				id = "spark",
				pip = 3,
				on = "Atk",
				every = 5,
				effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 0.8 } },
			},
			{
				id = "twin",
				txt = "Every {every:secs}: {fx1.n} random dice +{fx1.add:pct} speed for {fx1.secs:secs}",
				pip = 5,
				on = "Cd",
				every = 8,
				effects = { { fx = "Haste", who = "Rand", n = 2, add = 0.3, secs = 4 } },
			},
			{ id = "static", pip = 5, on = "Passive", spd = 0.1, who = "Row" },
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.25, dur = 1.25 },
			moves = {
				{
					id = "overclock",
					txt = "Every {every:secs}: all dice +{fx1.add:pct} speed, then -{fx2.amount:pct} for {fx2.secs:secs}",
					on = "Cd",
					every = 20,
					effects = {
						{ fx = "Haste", who = "All", add = 0.5, secs = 6 },
						{ fx = "Recoil", amount = 0.2, secs = 3 },
					},
				},
			},
		},
	},
}
