-- Common dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Tiers: pip 3 = a NEW ABILITY, pip 5 = a passive or second ability plus an upgrade, pip 7 = the capstone (every earlier number scaled
-- and one signature move). Pilots C01-C05 keep their behaviour; their tags are now plain numbers so the text shows them.
return {
	-- C01 Mana Shard: kills fuel a big move (mana meter, splash flag, Tap blast)
	C01 = {
		meters = { mana = { max = 25 } },
		moves = {
			-- moves run in list order: splash is listed first so a flag earned on a shot is spent on the NEXT one
			{
				id = "splash",
				pip = 3,
				on = "Hit",
				spend = { key = "splash", n = 1 },
				txt = "Charged shot: blast {fx1.radius:studs} for {fx1.mul:pct} damage",
				effects = {
					{ fx = "Dmg", shape = "Zone", mul = 1.2, radius = 8 },
				},
			},
			{
				id = "fill",
				pip = 3,
				on = "Kill",
				kinds = { Grunt = true },
				effects = {
					{ fx = "Charge", key = "mana", add = 1, grant = { every = 5, key = "splash" } },
				},
			},
			{
				id = "fillBig",
				pip = 5,
				on = "Kill",
				kinds = { Brute = true, Boss = true },
				effects = {
					{ fx = "Charge", key = "mana", add = 3, grant = { every = 5, key = "splash" } },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "overflow",
					on = "Tap",
					cooldown = 6,
					need = { key = "mana", n = 5 },
					auto = { enemies = 8, boss = true, full = "mana" },
					effects = {
						{ fx = "Dmg", shape = "All", mul = 0.45, perKey = "mana", perMul = 0.2, spend = "mana" },
					},
				},
			},
		},
	},
	-- C02 Rift Dagger: fast stabs; crit echoes, kills speed it up, every 10th attack a blade flurry
	C02 = {
		moves = {
			{ id = "echo", pip = 3, on = "Crit", effects = { { fx = "Repeat", mul = 1 } } },
			{
				id = "rush",
				pip = 5,
				on = "Kill",
				effects = {
					{ fx = "Haste", add = 0.1, secs = 1.5, stacks = 3 },
				},
			},
		},
		capstone = {
			scale = { buff = 1.5, dur = 1.5 },
			moves = {
				{
					id = "flurry",
					on = "Atk",
					every = 10,
					effects = {
						{ fx = "Dmg", shape = "Rand", per = "pip", mul = 0.45 },
					},
				},
			},
		},
	},
	-- C03 Gate Maul: slow and heavy; quake every 4th hit, cracks armour, Tap Gate Slam
	C03 = {
		moves = {
			{
				id = "quake",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Zone", mul = 0.45, radius = 10, self = true },
					{ fx = "Slow", to = "victims", amount = 0.25, secs = 1.5 },
				},
			},
			{
				id = "crack",
				pip = 5,
				on = "Hit",
				kinds = { Brute = true, Boss = true },
				txt = "Hitting Brutes or Bosses: they take +{fx1.amount:pct} damage for {fx1.secs:secs}",
				effects = {
					{ fx = "Weak", amount = 0.1, secs = 4 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "slam",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					txt = "Tap ({cooldown:cd}): smash the front for {fx1.mul:pct}, stun {fx2.secs:secs}, Boss +{fx3.amount:pct} damage taken",
					effects = {
						{ fx = "Dmg", shape = "Front", mul = 12 },
						{ fx = "Stun", to = "victims", secs = 1.5 },
						{ fx = "Weak", to = "victims", amount = 0.25, secs = 4, kinds = { Boss = true } },
					},
				},
			},
		},
	},
	-- C04 Twin Fang: two blades; the second bleeds, a kill crits the other fang, the pair orbits at pip 7
	C04 = {
		moves = {
			{ id = "rend", pip = 3, on = "Hit", shot = 2, effects = { { fx = "Bleed", dps = 0.45, secs = 4 } } },
			{ id = "pair", pip = 5, on = "Kill", effects = { { fx = "CritNext", other = true } } },
			{ id = "edge", pip = 5, on = "Passive", dmg = 0.12 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "orbit",
					on = "Cd",
					every = 10,
					effects = {
						{ fx = "Dmg", shape = "Weak", count = 6, mul = 1.5 },
					},
				},
			},
		},
	},
	-- C05 Hunter Bow: aims at the strongest; marks it each wave, a last arrow at the door, a piercing finisher
	C05 = {
		moves = {
			{
				id = "mark",
				pip = 3,
				on = "Hit",
				armed = "Wave",
				effects = {
					{ fx = "Weak", amount = 0.1, secs = 4 },
				},
			},
			{
				id = "last",
				pip = 5,
				on = "Lane",
				at = 0.75,
				cooldown = 4,
				effects = {
					{ fx = "Dmg", shape = "Crosser", mul = 5 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5 },
			moves = {
				{ id = "pierce", on = "Nth", every = 3, effects = { { fx = "Pierce", count = 3, mul = 1 } } },
			},
		},
	},

	-- C06 Tide Form (Moonlit Mountain, water breathing): ribbons that slow and drag the line together, a pip-7 whirlpool
	C06 = {
		moves = {
			-- pip 3: a ribbon through the line, and each kill drags the crowd in
			{
				id = "ribbon",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Behind", count = 3, mul = 0.6 },
					{ fx = "Slow", to = "victims", amount = 0.25, secs = 2 },
				},
			},
			{
				id = "undertow",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Gather", shape = "Zone", radius = 10, frac = 0.35 } },
			},
			-- pip 5: flowing water speeds the whole row; a crit freezes
			{ id = "flow", pip = 5, on = "Passive", spd = 0.12, who = "Row" },
			{
				id = "squall",
				pip = 5,
				on = "Crit",
				effects = { { fx = "Freeze", secs = 1, bossSlow = 0.3 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 2 },
			moves = {
				{
					id = "whirlpool",
					on = "Cd",
					every = 10,
					txt = "Every {every:secs}: whirlpool {fx1.radius:studs} wide, {fx1.secs:secs}, slows {fx1.slow:pct}, pulls enemies in",
					effects = {
						{ fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 0.6, slow = 0.45 },
						{ fx = "Gather", shape = "All", frac = 0.5 },
					},
				},
			},
		},
	},

	-- C07 Bolt Form (Moonlit Mountain, thunder breathing): instant flashes, jumps on kills, a strike on every big spawn
	C07 = {
		moves = {
			-- pip 3: a kill jumps to a new enemy, three hits in a row stun
			{
				id = "jump",
				pip = 3,
				on = "Kill",
				txt = "On kill: the bolt jumps to a random enemy for {fx1.mul:pct} damage",
				effects = { { fx = "Dmg", shape = "Rand", count = 1, mul = 0.8 } },
			},
			{ id = "static", pip = 3, on = "Hit", streak = 3, effects = { { fx = "Stun", secs = 0.8 } } },
			-- pip 5: rapid flashes on the front enemy, and a quicker draw
			{
				id = "flash",
				pip = 5,
				on = "Atk",
				every = 6,
				txt = "Every {every:ord} attack: {fx1.count} flash hits on the front for {fx1.mul:pct} each",
				effects = { { fx = "Dmg", shape = "Front", count = 3, mul = 0.5 } },
			},
			{ id = "draw", pip = 5, on = "Passive", spd = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, count = 2 },
			moves = {
				{
					id = "thunder",
					on = "Spawn",
					kinds = { Brute = true, Boss = true },
					effects = {
						{ fx = "Dmg", shape = "Target", mul = 6 },
						{ fx = "Stun", secs = 1.5 },
					},
				},
				{
					id = "storm",
					on = "Cd",
					every = 12,
					effects = { { fx = "Dmg", shape = "Chain", count = 5, mul = 1 } },
				},
			},
		},
	},

	-- C08 Lucky Shoe (Spiral Town, luck and underdog): refunds summons, punts giants back, pays out on big kills, boss luck at pip 7
	C08 = {
		moves = {
			-- pip 3: lucky summons, and the shoe punts a giant back
			{
				id = "lucky",
				pip = 3,
				on = "Summon",
				chance = 0.3,
				txt = "Each summon ({chance:pct} chance): refund {fx1.cost:pct} of its MP cost",
				effects = { { fx = "MP", cost = 0.5 } },
			},
			{
				id = "punt",
				pip = 3,
				on = "Hit",
				kinds = { Brute = true, Boss = true },
				chance = 0.25,
				txt = "Hitting Brutes or Bosses ({chance:pct} chance): knock back {fx1.frac:pct} of the lane",
				effects = { { fx = "Pull", frac = 0.08, bossMul = 0.5 } },
			},
			-- pip 5: dumb luck pays: cheaper Power Ups, MP for every giant felled
			{ id = "fortune", pip = 5, on = "Passive", dmg = 0.1, pu = 0.15 },
			{
				id = "bounty",
				pip = 5,
				on = "Kill",
				kinds = { Brute = true, Boss = true },
				txt = "Killing Brutes or Bosses: gain {fx1.cost:num} summons of MP",
				effects = { { fx = "MP", cost = 0.5 } },
			},
		},
		capstone = {
			scale = { buff = 1.5, frac = 1.5 },
			moves = {
				{
					id = "giant",
					on = "Spawn",
					kinds = { Boss = true },
					txt = "When Bosses spawn: all dice +{fx1.add:pct} damage for {fx1.secs:secs}, free {fx2.n:num} summons",
					effects = {
						{ fx = "Emp", who = "All", add = 0.3, secs = 15 },
						{ fx = "Free", n = 2 },
					},
				},
				{
					id = "jackpot",
					on = "Clear",
					txt = "Each wave clear: the next {fx1.n:num} summon is free",
					effects = { { fx = "Free", n = 1 } },
				},
			},
		},
	},

	-- C09 Fate Charm (Spiral Town, gambler): lucky rerolls, hot streaks, a variety bonus and a teammate gift, Triple Seven at pip 7
	C09 = {
		moves = {
			-- pip 3: sometimes the dice roll twice; a kill can start a hot streak
			{
				id = "reroll",
				pip = 3,
				on = "Hit",
				chance = 0.25,
				txt = "Every hit ({chance:pct} chance): roll again for {fx1.mul:pct} damage",
				effects = { { fx = "Repeat", mul = 1 } },
			},
			{
				id = "hot",
				pip = 3,
				on = "Kill",
				chance = 0.2,
				effects = { { fx = "Emp", who = "Self", add = 0.4, secs = 4 } },
			},
			-- pip 5: fate loves variety; a teammate's merge pays out for them
			{ id = "variety", pip = 5, on = "Passive", dmg = 0.25, when = { Types = 4 } },
			{
				id = "gift",
				pip = 5,
				on = "Ally",
				of = "MergeA",
				chance = 0.5,
				effects = { { fx = "Emp", who = "Mate", add = 0.2, secs = 5 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "sevens",
					on = "Nth",
					every = 7,
					txt = "Every {every:ord} hit: {fx1.count} rolls on the toughest enemy for {fx1.mul:pct} each",
					effects = { { fx = "Dmg", shape = "Strong", count = 7, mul = 0.8 } },
				},
			},
		},
	},

	-- C10 Spirit Rope (Spiral Town, sealing rope): links enemies, roots on crits, seals bosses, a Binding Circle at pip 7
	C10 = {
		moves = {
			-- pip 3: the rope links a pair, a crit always roots
			{
				id = "tether",
				pip = 3,
				on = "Nth",
				every = 3,
				effects = { { fx = "Link", count = 2, share = 0.4, secs = 4 } },
			},
			{ id = "knot", pip = 3, on = "Crit", effects = { { fx = "Root", secs = 2 } } },
			-- pip 5: a boss is sealed on arrival; the rope hits Bosses harder
			{
				id = "seal",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 4 } },
			},
			{ id = "talisman", pip = 5, on = "Passive", vs = { Boss = 0.25 } },
		},
		capstone = {
			scale = { dur = 1.5, share = 1.25 },
			moves = {
				{
					id = "circle",
					on = "Cd",
					every = 20,
					txt = "Every {every:secs}: root all enemies {fx1.secs:secs}, slow {fx2.amount:pct}; Duel: lock a die {fx3.secs:secs}",
					effects = {
						{ fx = "Root", to = "all", secs = 2.5 },
						{ fx = "Slow", to = "all", amount = 0.3, secs = 4 },
						{ fx = "DLock", n = 1, secs = 2.5 },
					},
				},
			},
		},
	},

	-- C11 Ember Burst (Moonlit Mountain, flame): burns, ground fire, bigger blasts, a fire wall on the road and a Tap inferno
	C11 = {
		moves = {
			-- pip 3: every hit burns; every 4th leaves fire on the ground
			{
				id = "kindle",
				pip = 3,
				on = "Hit",
				effects = { { fx = "Burn", dps = 0.3, secs = 3 } },
			},
			{
				id = "trail",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Zone", at = "Target", radius = 6, secs = 4, dps = 0.35 } },
			},
			-- pip 5: every 5th hit is a big blast, and the warmth reaches the neighbours
			{
				id = "bloom",
				pip = 5,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "Zone", mul = 0.8, radius = 16, self = true } },
			},
			{ id = "warmth", pip = 5, on = "Passive", dmg = 0.1, who = "Nei" },
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "wall",
					on = "Lane",
					at = 0.6,
					cooldown = 4,
					txt = "At {at:pct} of the lane: fire wall, {fx1.radius:studs}, {fx1.secs:secs}, {fx1.dps:pct}/s",
					effects = { { fx = "Zone", radius = 10, secs = 6, dps = 0.8 } },
				},
				{
					id = "inferno",
					on = "Tap",
					cooldown = 40,
					auto = { enemies = 8, boss = true },
					txt = "Tap ({cooldown:cd}): burn every enemy {fx1.dps:pct}/s for {fx1.secs:secs}",
					effects = { { fx = "Burn", to = "all", dps = 0.5, secs = 6 } },
				},
			},
		},
	},
}
