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
				pip = 7,
				on = "Hit",
				spend = { key = "splash", n = 1 },
				txt = "Charged shot: blast {fx1.radius:studs} for {fx1.mul:pct} damage",
				effects = {
					{ fx = "Dmg", shape = "Zone", mul = 1.8, radius = 10 },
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
			{
				id = "overflow",
				pip = 3,
				on = "Tap",
				cooldown = 6,
				need = { key = "mana", n = 5 },
				auto = { enemies = 8, boss = true, full = "mana" },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 0.3, perKey = "mana", perMul = 0.2, spend = "mana" },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {},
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
	-- C03 Gate Maul: slow and heavy; Tap Gate Slam from pip 1 (the starter deck's cast, taught in the first run), quake every 4th
	-- hit, cracks armour
	C03 = {
		moves = {
			{
				id = "slam",
				pip = 1,
				on = "Tap",
				cooldown = 30,
				auto = { enemies = 8, boss = true },
				txt = "Tap ({cooldown:cd}): smash {fx1.count:num} front enemies for {fx1.mul:pct}, stun {fx2.secs:secs}, Boss +{fx3.amount:pct} damage",
				effects = {
					{ fx = "Dmg", shape = "Front", count = 3, mul = 5 },
					{ fx = "Stun", to = "victims", secs = 1.5 },
					{ fx = "Weak", to = "victims", amount = 0.25, secs = 4, kinds = { Boss = true } },
				},
			},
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
					id = "aftershock",
					on = "Nth",
					every = 10,
					effects = {
						{ fx = "Dmg", shape = "Front", count = 3, mul = 3 },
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

	-- C06 Tide Form (Infinite Rooms, water breathing): ribbons that slow and drag the line together, a pip-7 whirlpool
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

	-- C07 Bolt Form (Infinite Rooms, thunder breathing): instant flashes, jumps on kills, a strike on every big spawn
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

	-- C14 Lucky Cat (Spiral Town, luck and underdog): refunds summons, punts giants back, pays out on big kills, boss luck at pip 7
	C14 = {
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
			{ id = "fortune", pip = 5, on = "Passive", dmg = 0.1, spd = 0.1 },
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

	-- C15 Shapeling (Spiral Town, gambler): lucky rerolls, hot streaks, a variety bonus and a teammate gift, Triple Seven at pip 7
	C15 = {
		moves = {
			{
				id = "imprint",
				pip = 1,
				on = "Merged",
				pvePair = true,
				copyNeighbour = true,
				txt = "PvE merge: copy highest-pip neighbour's type. Result gains +{fx1.add:pct} damage for {fx1.secs:secs}.",
				effects = { { fx = "Emp", who = "Merged", add = 0.2, secs = 5 } },
			},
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
			{ id = "variety", pip = 5, on = "Passive", per = "Types", max = 5, dmg = 0.07 },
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

	-- C08 Feral (Infinite Rooms): a wild fighter. Two slashes at two enemies, a scissor on both lane ends, an ambush at the gate.
	C08 = {
		moves = {
			{
				id = "scissor",
				txt = "Every {every:ord} hit: toughest and weakest take {fx1.mul:pct} each",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "Strong", mul = 0.8 }, { fx = "Dmg", shape = "Weak", mul = 0.8 } },
			},
			{
				id = "ambush",
				pip = 3,
				on = "Lane",
				at = 0.25,
				cooldown = 6,
				effects = { { fx = "Dmg", shape = "Crosser", mul = 2 } },
			},
			{ id = "gore", pip = 5, on = "Crit", effects = { { fx = "Bleed", dps = 0.4, secs = 4 } } },
			{ id = "hide", pip = 5, on = "Passive", dmg = 0.12, vs = { Runner = 0.4 } },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "charge",
					txt = "Every {every:ord} attack: rush the front {fx1.mul:pct}, bleed {fx2.secs:secs}, knock back",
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

	-- C09 Corvid (Infinite Rooms): the scout. Marks the toughest, picks off the weakest, warns the board on a wave or a boss.
	C09 = {
		moves = {
			{
				id = "mark",
				txt = "Every {every:secs}: mark the toughest, +{fx1.amount:pct} damage taken {fx1.secs:secs}",
				pip = 7,
				on = "Cd",
				every = 6,
				effects = { { fx = "Weak", to = "strong", amount = 0.18, secs = 6 } },
			},
			{ id = "peck", pip = 3, on = "Nth", every = 3, effects = { { fx = "Dmg", shape = "Weak", mul = 1 } } },
			{
				id = "caw",
				txt = "Wave start: all dice +{fx1.add:pct} damage {fx1.secs:secs}, teammates +{fx2.add:pct}",
				pip = 5,
				on = "Wave",
				effects = {
					{ fx = "Emp", who = "All", add = 0.1, secs = 8 },
					{ fx = "Emp", who = "Mate", add = 0.15, secs = 8 },
				},
			},
			{
				id = "warn",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Haste", who = "All", add = 0.2, secs = 6 } },
			},
			{
				id = "flock",
				pip = 3,
				txt = "Tap ({cooldown:secs} cd): {fx1.count:num} crows hit, enemies +{fx2.amount:pct} damage taken, dice +{fx3.add:pct} speed",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 4, mul = 0.65 },
					{ fx = "Weak", to = "all", amount = 0.13, secs = 5 },
					{ fx = "Haste", who = "All", add = 0.13, secs = 4 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- C10 Ribbonlash (Infinite Rooms): long reach. The lash carries leftover damage on, and a heart-save covers one leak per match.
	C10 = {
		moves = {
			{
				id = "sweep",
				pip = 3,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Behind", count = 4, mul = 0.6 } },
			},
			{
				id = "bounce",
				pip = 3,
				on = "Crit",
				effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 0.9 } },
			},
			{
				id = "carry",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Dmg", shape = "Behind", count = 3, over = 0.5 } },
			},
			{ id = "supple", pip = 5, on = "Passive", dmg = 0.1, spd = 0.05 },
		},
		capstone = {
			scale = { dmg = 1.5, count = 2 },
			moves = {
				{
					id = "heartstring",
					txt = "Life lost ({cooldown:secs} cd): all take {fx1.mul:pct}, restore {fx2.n:num} life once",
					on = "Leak",
					cooldown = 60,
					effects = { { fx = "Dmg", shape = "All", mul = 1.5 }, { fx = "Life", n = 1, cap = 1 } },
				},
			},
		},
	},

	-- C11 Hustle (Dandadan-style speed curse, original homage): speed as a gift. Its own stacks decay in 2s, kills hand a burst to the neighbours.
	-- Core (the pip 1 `surge` move, Config/Dice): each hit +4% attack speed, up to 5 stacks. Lost-life and lap bursts use the "burst" Haste slot.
	C11 = {
		moves = {
			{
				id = "surge",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Haste", who = "Self", add = 0.04, secs = 2, stacks = 5 } },
			},
			{
				id = "dash",
				pip = 3,
				on = "Nth",
				every = 7,
				effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.7 } },
			},
			{
				id = "relay",
				txt = "On kill: adjacent dice +{fx1.add:pct} attack speed for {fx1.secs:secs}",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Haste", who = "Nei", add = 0.12, secs = 3, stacks = 1 } },
			},
			{ id = "pace", pip = 5, on = "Passive", spd = 0.10 },
			{
				id = "scramble",
				txt = "Life lost: +{fx1.add:pct} attack speed for {fx1.secs:secs}",
				pip = 5,
				on = "Leak",
				effects = { { fx = "Haste", who = "Self", add = 0.5, secs = 4, stacks = 1, slot = "burst" } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
			moves = {
				{
					id = "lap",
					txt = "Every {every:secs}: hit all {fx1.mul:pct}, +{fx2.add:pct} attack speed {fx2.secs:secs}",
					on = "Cd",
					every = 10,
					effects = {
						{ fx = "Dmg", shape = "All", mul = 0.9 },
						{ fx = "Haste", who = "Self", add = 0.2, secs = 3, stacks = 1, slot = "burst" },
					},
				},
			},
		},
	},

	-- C12 Telekin: the shove. Small control, a palm slam that marks, a grab of the strongest. No stun until pip 7.
	-- Core: every 5th hit pulls the target back 4% (a boss 1%), the pip 1 `shove` move.
	C12 = {
		moves = {
			{
				id = "shove",
				pip = 1,
				on = "Nth",
				every = 5,
				effects = { { fx = "Pull", frac = 0.04, bossMul = 0.25 } },
			},
			{
				id = "slam",
				txt = "Every {every:ord} hit: blast {fx1.radius:studs} for {fx1.mul:pct}, +{fx2.amount:pct} damage taken",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Zone", radius = 6, mul = 0.7, self = true },
					{ fx = "Weak", to = "victims", amount = 0.10, secs = 3 },
				},
			},
			{
				id = "rescue",
				pip = 3,
				on = "Lane",
				at = 0.75,
				cooldown = 6,
				effects = { { fx = "Pull", frac = 0.06, bossMul = 0 } },
			},
			{
				id = "snatch",
				txt = "Every {every:secs}: pull the toughest back {fx1.frac:pct}, hit {fx2.mul:pct}",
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
					txt = "Tap ({cooldown:secs} cd, pick target): hit {fx1.mul:pct}, blast {fx2.radius:studs}, stun {fx3.secs:secs}",
					on = "Tap",
					pick = "Enemy",
					cooldown = 35,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Dmg", shape = "Pick", mul = 5 },
						-- a Tap has no shot target, so the blast is a one-second ground strip on the pick (two ticks, 150% in all)
						{ fx = "Zone", at = "Pick", radius = 8, secs = 1, dps = 1.5 },
						{ fx = "Stun", to = "pick", secs = 1.5 },
					},
				},
			},
		},
	},

	-- C13 Paper Tag: tag and seal. Marks its target for every die, seals bosses, nothing else. The support Common.
	-- Core: every hit makes the target take +8% from all dice for 3s (the pip 1 `tag` move).
	C13 = {
		moves = {
			-- scribe is listed BEFORE tag: it reads a tag from an earlier hit (a kill's own tag is applied after it is checked)
			{
				id = "scribe",
				txt = "Killing a tagged enemy: +{fx1.add:pct} attack speed for {fx1.secs:secs}",
				pip = 3,
				on = "Kill",
				when = { Weakened = true },
				effects = { { fx = "Haste", who = "Self", add = 0.15, secs = 2.5, stacks = 2 } },
			},
			{ id = "tag", pip = 1, on = "Hit", effects = { { fx = "Weak", amount = 0.08, secs = 3 } } },
			{
				id = "scatter",
				txt = "Every {every:ord} hit: chain {fx1.count:num} enemies for {fx1.mul:pct}, tag them",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Chain", count = 2, mul = 0.5 },
					{ fx = "Weak", to = "victims", amount = 0.08, secs = 3 },
				},
			},
			{
				id = "seal",
				pip = 7,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 5 }, { fx = "Weak", amount = 0.15, secs = 5 } },
			},
			{ id = "ink", pip = 5, on = "Passive", dmg = 0.10 },
			{
				id = "rain",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): tag all +{fx1.amount:pct} for {fx1.secs:secs}, hit {fx2.mul:pct}, seal bosses",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Weak", to = "all", amount = 0.30, secs = 5 },
					{ fx = "Dmg", shape = "All", mul = 0.35 },
					{ fx = "Seal", to = "all", secs = 3 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- C16 Echo Fist: every punch has a late twin. Core: an echo punch for 25% (the pip 1 `echo` move; base 120 keeps the Common anchor).
	C16 = {
		moves = {
			{ id = "echo", pip = 1, on = "Hit", effects = { { fx = "Repeat", mul = 0.25 } } },
			{
				id = "ghost",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Behind", count = 1, mul = 0.9 } },
			},
			{
				id = "drum",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = { { fx = "Dmg", shape = "Front", count = 3, mul = 0.3 } },
			},
			{
				id = "afterglow",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.25, secs = 2.5, stacks = 1 } },
			},
			{ id = "weight", pip = 5, on = "Passive", dmg = 0.15 },
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "chorus",
					on = "Nth",
					every = 8,
					effects = { { fx = "Dmg", shape = "Front", count = 5, mul = 0.5 } },
				},
			},
		},
	},

	-- C17 Hushword: a command that stops the lane, with a sore throat as the price (Recoil slows the whole board a moment).
	-- Core: a shout ring, enemies within 6 studs of the target take 20% (the pip 1 `ring` move; base 115).
	C17 = {
		moves = {
			{ id = "ring", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.2 } } },
			{
				id = "shout",
				txt = "Every {every:secs}: stun {fx1.secs:secs}, slow {fx2.amount:pct}, your dice -{fx3.amount:pct} speed",
				pip = 3,
				on = "Cd",
				every = 8,
				effects = {
					{ fx = "Stun", to = "front", secs = 1.5 },
					{ fx = "Slow", to = "front", amount = 0.3, secs = 2 },
					{ fx = "Recoil", amount = 0.15, secs = 2 },
				},
			},
			{
				id = "reverb",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Zone", radius = 6, mul = 0.9 } },
			},
			{
				id = "heel",
				pip = 5,
				on = "Hit",
				kinds = { Runner = true },
				chance = 0.35,
				effects = { { fx = "Stun", secs = 1 } },
			},
			{ id = "crescendo", pip = 5, on = "Passive", dmg = 0.15 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
			moves = {
				{
					id = "bellow",
					txt = "Tap ({cooldown:secs} cd): hit all {fx1.mul:pct}, stun {fx2.secs:secs}, dice -{fx3.amount:pct} speed {fx3.secs:secs}",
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

	-- C18 Glaive: plain reach and momentum. Core (Config/Dice cascade): the thrust hits the front and 2 behind for 100%, 30%, 15%.
	C18 = {
		moves = {
			{
				id = "throw",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "Behind", count = 5, mul = 0.7 } },
			},
			{
				id = "momentum",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Emp", who = "Self", add = 0.35, secs = 2.5 } },
			},
			{ id = "brutebane", pip = 5, on = "Passive", vs = { Brute = 0.25 } },
		},
		capstone = {
			scale = { dmg = 1.5, count = 1.5, radius = 1.25 },
			moves = {
				{
					id = "spin",
					on = "Nth",
					every = 12,
					effects = { { fx = "Dmg", shape = "Zone", radius = 10, mul = 2.4, self = true } },
				},
			},
		},
	},

	-- C19 Mender: support. Patches neighbours, turns a lost life into board power, restores a life now and then, rewinds every timer.
	-- Core (Config/Dice): a plain 80% spark (base 120).
	C19 = {
		moves = {
			{
				id = "stitch",
				pip = 1,
				on = "Merged",
				pvePair = true,
				txt = "PvE merge: teammate gains {fx1.n:num} pip and +{fx2.add:pct} speed for {fx2.secs:secs}. Solo targets you.",
				effects = { { fx = "PipUp", n = 1 }, { fx = "Boon", add = 0.12, secs = 4 } },
			},
			{
				id = "patch",
				pip = 3,
				on = "Cd",
				every = 8,
				effects = { { fx = "Haste", who = "Nei", add = 0.25, secs = 4 } },
			},
			{
				id = "reverse",
				pip = 3,
				on = "Leak",
				cooldown = 20,
				effects = { { fx = "Emp", who = "All", add = 0.25, secs = 10 } },
			},
			{ id = "mend", pip = 7, on = "Clear", every = 10, effects = { { fx = "Life", n = 1, cap = 2 } } },
			{ id = "warm", pip = 5, on = "Passive", who = "Nei", dmg = 0.12 },
			{
				id = "reversal",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): reset all timers, you and your teammate +{fx2.add:pct} damage {fx2.secs:secs}",
				on = "Tap",
				cooldown = 60,
				auto = { enemies = 8 },
				effects = {
					{ fx = "Reset", who = "All" },
					{ fx = "Emp", who = "All", add = 0.13, secs = 3 },
					{ fx = "Emp", who = "Mate", add = 0.13, secs = 3 },
				},
			},
		},
		capstone = {
			scale = { buff = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- C20 Poppet: a curse that pays back. Core (Config/Dice): a plain nail (100%).
	C20 = {
		moves = {
			{
				id = "curse",
				txt = "Every {every:ord} hit: curse {fx1.secs:secs}, +{fx1.amount:pct} taken, echoes {fx1.store:pct}",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Curse", amount = 0.05, secs = 4, stacks = 1, store = 0.15 } },
			},
			{
				id = "hammer",
				pip = 3,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Target", mul = 1.5 } },
			},
			{
				id = "spread",
				txt = "On kill: chain {fx1.count:num} for {fx1.mul:pct}, curse them (+{fx2.amount:pct}, echoes {fx2.store:pct})",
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
					txt = "Tap ({cooldown:secs} cd): curse all +{fx1.amount:pct} for {fx1.secs:secs}, echoes {fx1.store:pct}",
					on = "Tap",
					cooldown = 40,
					auto = { enemies = 6, boss = true },
					effects = { { fx = "Curse", to = "all", amount = 0.1, secs = 6, stacks = 1, store = 0.25 } },
				},
			},
		},
	},
}
