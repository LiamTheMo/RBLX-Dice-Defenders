-- Legendary dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Pip 1-2 is each die's own core (Config/Dice + the board-fill / link / growth rules); pip 3 = new abilities, pip 5 = a passive or a
-- second ability, pip 7 = the capstone (scale + one signature), Evo rows on top. Numbers are real values (tuned by tools/sim later).
-- Engine notes: a Cd move has no shot target (target-based shapes such as Zone or Behind need an Nth / Hit trigger); a die has ONE Tap.
return {
	-- L04 Dream Rail (Infinite Rooms): row-fill die. A ghost train crosses the lane, a doze puts an enemy to sleep, row sync, full-row double beam.
	L04 = {
		moves = {
			{
				id = "train",
				pip = 3,
				on = "Cd",
				every = 8,
				effects = {
					{ fx = "Dmg", shape = "All", mul = 0.6 },
					{ fx = "Pull", to = "victims", frac = 0.08, bossMul = 0 },
				},
			},
			{ id = "doze", pip = 3, on = "Nth", every = 5, effects = { { fx = "Stun", secs = 1.5 } } },
			{
				id = "sync",
				pip = 5,
				on = "Nth",
				every = 5,
				effects = {
					{ fx = "Emp", who = "Row", add = 0.4, secs = 4 },
					{ fx = "Boon", add = 0.2, secs = 4, evo = 1 },
				},
			},
			{ id = "line", pip = 5, on = "Passive", dmg = 0.15, who = "Row", when = { Row = true } },

			{
				id = "whistle",
				pip = 5,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				txt = "Tap ({cooldown:secs} cd): the express throws all back {fx1.frac:pct}, hits for {fx2.mul:pct}",
				effects = {
					{ fx = "Pull", to = "all", frac = 0.15, bossMul = 0.2 },
					{ fx = "Dmg", shape = "All", mul = 2.5 },
				},
			},
			-- Evo 1 Night Express: a second train on its own timetable, and the whole row rides along.
			{
				id = "express",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 6,
				effects = { { fx = "Dmg", shape = "All", mul = 2.5 }, { fx = "Emp", who = "Row", add = 0.5, secs = 5 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 2, dur = 1.25 },
			moves = {
				{
					id = "fullbeam",
					on = "Nth",
					every = 8,
					when = { Row = true },
					effects = {
						{ fx = "Weak", to = "all", amount = 0.2, secs = 4 },
						{ fx = "Dmg", shape = "All", mul = 1.5 },
					},
					txt = "Full row, every {every:ord} hit: hit all for {fx2.mul:pct}, all take +{fx1.amount:pct}",
				},
			},
		},
	},

	-- L01 Carapax (Rift Dungeon): grows by devouring kills, restores a life, calls free dice, then dives.
	-- Core (Config/Dice): hits the strongest enemy; the pip 1 `dive` (every 5th attack, +200% and a 1s stun, not bosses) is a move here.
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
				},
			},
			{
				id = "gorge",
				pip = 3,
				on = "Kill",
				txt = "On kill: +{fx1.add:num} devour, up to ten.",
				effects = { { fx = "Charge", key = "devour", add = 1 } },
			},
			{
				id = "gorgebrute",
				pip = 3,
				on = "Kill",
				kinds = { Brute = true },
				txt = "Killing a Brute: +{fx1.add:num} more devour.",
				effects = { { fx = "Charge", key = "devour", add = 1 } },
			},
			{
				id = "molt",
				pip = 7,
				on = "Leak",
				cooldown = 30,
				txt = "Life lost ({cooldown:secs} cd): restore {fx1.n:num} life, max {fx1.cap:num} per match.",
				effects = { { fx = "Life", n = 1, cap = 2 } },
			},
			{
				id = "brood",
				pip = 5,
				on = "Wave",
				txt = "Wave start: {fx1.n:num} free basic die.",
				effects = { { fx = "Spawn", n = 1 }, { fx = "Haste", who = "All", add = 0.2, secs = 10, evo = 1 } },
			},
			{
				id = "feast",
				pip = 5,
				on = "Hit",
				txt = "Hits deal +{fx1.perMul:pct} damage per devour.",
				effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "devour", perMul = 0.05 } },
			},
			{
				id = "wingslash",
				pip = 5,
				on = "Nth",
				every = 3,
				txt = "Every {every:ord} hit: pierce {fx1.count:num} enemies for {fx1.mul:pct}.",
				effects = { { fx = "Dmg", shape = "Behind", count = 2, mul = 0.8 } },
			},
			{ id = "carapace", pip = 5, on = "Passive", dmg = 0.15, spd = 0.05 },

			{
				-- the only die that eats your dice: a one-pip die becomes devour, and once evolved a pip
				id = "apex",
				pip = 3,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 5, boss = true },
				txt = "Tap: eat a {fx1.pip:num} pip die, front takes {fx2.mul:pct} +{fx2.perMul:pct} per devour",
				effects = {
					{ fx = "Eat", pip = 1, key = "devour", add = 3, must = true },
					{ fx = "Dmg", shape = "Front", mul = 5, perKey = "devour", perMul = 1, spend = "devour" },
					{ fx = "Pip", who = "Self", n = 1, evo = 1 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				-- the design's "free dice x2" (scale count) would also double the wing slash, so the second die is its own row
				{
					id = "brood2",
					on = "Wave",
					txt = "Wave start: {fx1.n:num} more free basic die.",
					effects = { { fx = "Spawn", n = 1 } },
				},
			},
		},
	},

	-- L02 Warchant (Rift Dungeon): gravity, an army song and hellfire. A caster-support die.
	-- Core (Config/Dice): fire blast, the target 100% and enemies within 8 studs 30% (the pip 1 `blast` move).
	L02 = {
		moves = {
			{ id = "blast", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.3 } } },
			{
				id = "crush",
				pip = 3,
				on = "Nth",
				every = 6,
				txt = "Every {every:ord} hit: pull enemies together, blast {fx2.radius:studs} for {fx2.mul:pct}.",
				effects = {
					{ fx = "Gather", shape = "Zone", radius = 10, frac = 0.4, maxShift = 12 },
					{ fx = "Dmg", shape = "Zone", radius = 8, mul = 1.2, self = true },
				},
			},
			{
				id = "chant",
				pip = 3,
				on = "Wave",
				txt = "Wave start: all dice +{fx1.add:pct} damage {fx1.secs:secs}, teammate +{fx2.add:pct}.",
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
				txt = "Every {every:secs}: fire column on the front enemy, {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
				effects = {
					{ fx = "Zone", at = "Front", radius = 9, secs = 5, dps = 0.7 },
					{ fx = "Burn", to = "front", dps = 0.4, secs = 4 },
					{ fx = "Burn", to = "all", dps = 0.3, secs = 3, evo = 1 },
				},
			},
			{ id = "warcry", pip = 5, on = "Passive", dmg = 0.15 },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
			moves = {
				{
					id = "collapse",
					on = "Tap",
					cooldown = 50,
					auto = { enemies = 8, boss = true },
					txt = "Tap: pull the lane together, hit all for {fx2.mul:pct}, slow {fx3.amount:pct}.",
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

	-- L03 Lunaris (Infinite Rooms): reach that grows. Every hit splits, every 4th attack fans out, crits pierce a long line, a Tap rains crescents.
	L03 = {
		moves = {
			{ id = "split", pip = 1, on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.2 } } },
			{
				id = "fan",
				pip = 3,
				on = "Atk",
				every = 4,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.4 } },
			},
			{ id = "reach", pip = 3, on = "Crit", effects = { { fx = "Pierce", count = 4, mul = 0.6 } } },
			{
				id = "moonmark",
				pip = 7,
				on = "Cd",
				every = 12,
				effects = { { fx = "Weak", to = "strong", amount = 0.25, secs = 7.5, bossMul = 0.5 } },
			},
			{ id = "pale", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1 },
			-- Evo 1 Waning Eye: red crescents; every enemy bleeds, and the Tap finishes the weak.
			{
				id = "crimson",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 6,
				effects = { { fx = "Bleed", to = "all", dps = 2.2, secs = 5 } },
			},
			{
				id = "eclipse",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): {fx1.count:num} crescents hit {fx1.mul:pct} each, +{fx2.amount:pct} damage taken",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 4, mul = 1.35 },
					{ fx = "Weak", to = "victims", amount = 0.15, secs = 4, bossMul = 0.5 },
					{ fx = "Exec", to = "all", pct = 0.12, bossPct = 0.03, evo = 1 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 2, dur = 1.25 },
			moves = {},
		},
	},

	-- L05 Gigabot: the stomp. Lane-wide damage by splash and shockwave, a small knock-back, a boss opener. Evo 1 is the armed mech.
	-- Core: the target takes 100%, enemies within 10 studs take 30% (the pip 1 `stomp` move).
	L05 = {
		moves = {
			{ id = "stomp", pip = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 10, mul = 0.3 } } },
			{
				id = "tremor",
				txt = "Every {every:ord} hit: hit all {fx1.mul:pct}, knock back {fx2.frac:pct}",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = {
					{ fx = "Dmg", shape = "All", mul = 0.6 },
					{ fx = "Pull", to = "all", frac = 0.04, bossMul = 0 },
				},
			},
			{
				id = "roar",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Slow", amount = 0.3, secs = 6 } },
			},
			{
				id = "aftershock",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.45 } },
			},
			-- a wave-start hit has no enemies to reach, so the muster is a 20s timer
			{ id = "muster", pip = 7, on = "Cd", every = 20, effects = { { fx = "Dmg", shape = "All", mul = 0.6 } } },
			{ id = "plating", pip = 5, on = "Passive", vs = { Boss = 0.25 } },
			-- Evo 1 Armed Mech: three missiles on every hit
			{
				id = "missiles",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 0.9 } },
			},
			{
				id = "rampage",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): hit all {fx1.mul:pct}, stun {fx2.secs:secs}, bosses +{fx3.amount:pct} damage taken",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 2.65 },
					{ fx = "Stun", to = "all", secs = 1.5 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 5, kinds = { Boss = true } },
					{ fx = "Dmg", shape = "All", mul = 2, evo = 1 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25, dur = 1.25 },
			moves = {},
		},
	},

	-- L06 Phantom: out of body. Every hit echoes, the spirit slips out every 6s for a speed window. Evo 1: the twin shoots on its own.
	-- Core: the ghost echo repeats every shot at 40% (the pip 1 `echo` move).
	L06 = {
		moves = {
			{ id = "echo", pip = 1, on = "Hit", effects = { { fx = "Repeat", mul = 0.4 } } },
			{
				id = "slip",
				txt = "Every {every:secs}: +{fx1.add:pct} attack speed for {fx1.secs:secs}",
				pip = 3,
				on = "Cd",
				every = 6,
				effects = { { fx = "Haste", who = "Self", add = 0.5, secs = 3, stacks = 1, slot = "slip" } },
			},
			{
				id = "strike",
				txt = "Every {every:ord} hit: strike a random enemy for {fx1.mul:pct}",
				pip = 7,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Rand", count = 1, mul = 3 } },
			},
			{
				id = "pact",
				pip = 5,
				on = "Wave",
				effects = {
					{ fx = "Boon", add = 0.2, secs = 6 },
					{ fx = "Emp", who = "Mate", add = 0.15, secs = 8, evo = 1 },
				},
			},
			-- it haunts what is not there: every empty cell of the board makes it stronger
			{ id = "haunt", pip = 5, on = "Passive", per = "Empty", max = 8, dmg = 0.06, spd = 0.02 },
			{
				id = "twin",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Strong", count = 1, mul = 1.3 } },
			},
			{
				id = "outofbody",
				pip = 1,
				txt = "Tap ({cooldown:secs} cd): this die +{fx1.add:pct} damage and +{fx2.add:pct} speed for {fx2.secs:secs}",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Emp", who = "Self", add = 0.2, secs = 6.5 },
					{ fx = "Haste", who = "Self", add = 0.2, secs = 6.5, stacks = 1, slot = "oob" },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- L07 Sealcube (a sealing cube; the Config core field `rift` is the sealing field): a lattice that holds, a boss seal, a panic lock,
	-- and a Sealed Realm Tap. The old clock moves (stutter, time stop) are gone.
	L07 = {
		moves = {
			{
				id = "seal",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Freeze", secs = 3, bossSlow = 0.4 }, { fx = "Seal", secs = 6 } },
			},
			{
				id = "lattice",
				pip = 7,
				on = "Nth",
				every = 8,
				effects = { { fx = "Freeze", secs = 2, bossSlow = 0.25 } },
			},
			{
				id = "panic",
				pip = 5,
				on = "Leak",
				cooldown = 30,
				effects = { { fx = "Freeze", to = "all", secs = 2, bossSlow = 0.3 } },
				txt = "On life lost ({cooldown:cd}): lock all enemies {fx1.secs:secs}, bosses slowed {fx1.bossSlow:pct}",
			},
			{ id = "chain", pip = 5, on = "Passive", spd = 0.15 },
			-- Evo 1: the Sealed Realm ends with a pull-back. Evo 2: it also resets every timer (Duel: silences the opponent).

			{
				id = "realm",
				pip = 3,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 2.5, bossSlow = 0.4 },
					{ fx = "Haste", who = "All", add = 0.32, secs = 3 },
					{ fx = "Pull", to = "all", frac = 0.07, evo = 1 },
					{ fx = "Reset", who = "All", evo = 2 },
					{ fx = "DSilence", secs = 1.5, evo = 2 },
				},
				txt = "Tap ({cooldown:cd}): seal all enemies {fx1.secs:secs}, bosses {fx1.bossSlow:pct} slower, dice +{fx2.add:pct} speed",
			},

			{
				id = "implode",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 7,
				effects = {
					{ fx = "Freeze", to = "all", secs = 1, bossSlow = 0.3 },
					{ fx = "Dmg", shape = "All", mul = 2.5 },
				},
			},
		},
		capstone = {
			scale = { dur = 1.25, buff = 1.25, frac = 1.5 },
			moves = {},
		},
	},

	-- L08 Arbiter: the wheel learns the enemy. Three meters (grunt and runner, brute, boss): every hit on a kind teaches +3% damage
	-- against it, up to +30%. Core: those learn rows (pip 1; the extra hit carries the learned share).
	L08 = {
		meters = { grunt = { max = 10 }, brute = { max = 10 }, boss = { max = 10 } },
		moves = {
			{
				id = "learnG",
				pip = 1,
				on = "Hit",
				kinds = { Grunt = true, Runner = true },
				effects = {
					{ fx = "Dmg", shape = "Target", mul = 0, perKey = "grunt", perMul = 0.03 },
					{ fx = "Charge", key = "grunt", add = 1 },
				},
			},
			{
				id = "learnB",
				pip = 1,
				on = "Hit",
				kinds = { Brute = true },
				effects = {
					{ fx = "Dmg", shape = "Target", mul = 0, perKey = "brute", perMul = 0.03 },
					{ fx = "Charge", key = "brute", add = 1 },
				},
			},
			{
				id = "learnK",
				pip = 1,
				on = "Hit",
				kinds = { Boss = true },
				effects = {
					{ fx = "Dmg", shape = "Target", mul = 0, perKey = "boss", perMul = 0.03 },
					{ fx = "Charge", key = "boss", add = 1 },
				},
			},
			{ id = "turn", pip = 3, on = "Nth", every = 6, effects = { { fx = "Dmg", shape = "Target", mul = 4.5 } } },
			{ id = "chip", pip = 3, on = "Hit", effects = { { fx = "Dmg", shape = "Behind", count = 1, mul = 0.4 } } },
			{
				id = "prime",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = {
					{ fx = "Charge", key = "boss", add = 10 },
					{ fx = "Emp", who = "Self", add = 0.3, secs = 10 },
				},
			},
			{
				id = "reckon",
				pip = 5,
				on = "Leak",
				cooldown = 20,
				effects = { { fx = "Emp", who = "All", add = 0.2, secs = 12 } },
			},
			{ id = "judge", pip = 5, on = "Passive", dmg = 0.2 },
			{
				id = "halo",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Zone", radius = 10, mul = 2.2, self = true } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 1.5, buff = 1.5 },
			moves = {
				{
					id = "verdict",
					txt = "Tap ({cooldown:secs} cd): learning full, toughest takes {fx4.mul:pct}, +{fx5.add:pct} damage {fx5.secs:secs}",
					on = "Tap",
					cooldown = 50,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Charge", key = "grunt", add = 10 },
						{ fx = "Charge", key = "brute", add = 10 },
						{ fx = "Charge", key = "boss", add = 10 },
						{ fx = "Dmg", shape = "Strong", mul = 8 },
						{ fx = "Emp", who = "Self", add = 0.25, secs = 8 },
					},
				},
			},
		},
	},
	-- L09 Gavel (raid drop, Cursed School): a courtroom. Verdicts stun and open the target, a boss loses its next cast, the Tap is the sentence.
	L09 = {
		moves = {
			{
				id = "verdict",
				pip = 1,
				on = "Nth",
				every = 5,
				effects = { { fx = "Stun", secs = 1 }, { fx = "Weak", amount = 0.12, secs = 4 } },
			},
			{
				id = "guilty",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = { { fx = "Curse", amount = 0.1, secs = 5, stacks = 3 } },
			},
			{
				id = "strike",
				pip = 3,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Strong", mul = 1.8 } },
			},
			{
				id = "confiscate",
				txt = "Boss spawns: seal it {fx1.secs:secs}, +{fx2.amount:pct} damage taken for {fx2.secs:secs}",
				pip = 7,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 7.5 }, { fx = "Weak", amount = 0.2, secs = 10 } },
			},
			{ id = "gravity", pip = 5, on = "Passive", who = "All", dmg = 0.4, spd = 0.15, when = { With = "L10" } },
			{ id = "law", pip = 5, on = "Passive", dmg = 0.1, vs = { Boss = 0.3 } },
			{
				id = "court",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 6,
				effects = { { fx = "Dmg", shape = "All", mul = 4.5 }, { fx = "Stun", to = "victims", secs = 1.5 } },
			},
			{
				id = "sentence",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): toughest takes {fx1.mul:pct}, foes under {fx2.pct:pct} health fall",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = { { fx = "Dmg", shape = "Strong", mul = 6 }, { fx = "Exec", pct = 0.1, bossPct = 0.02 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- L10 Massfall (raid drop, Cursed School): star mass. Hits gather mass, a star falls with all of it, the Tap folds the lane into a point.
	L10 = {
		meters = { mass = { max = 12 } },
		moves = {
			{
				id = "impact",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.35 } },
			},
			{ id = "accrete", pip = 3, on = "Nth", every = 3, effects = { { fx = "Charge", key = "mass", add = 1 } } },
			{
				id = "starfall",
				pip = 3,
				on = "Nth",
				every = 8,
				effects = { { fx = "Dmg", shape = "Strong", mul = 1.5, perKey = "mass", perMul = 0.15 } },
			},
			{
				id = "orbit",
				pip = 5,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Chain", count = 4, mul = 0.6 } },
			},
			{
				id = "crush",
				txt = "Hits on a weakened enemy: +{fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				when = { Weakened = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.8 } },
			},
			{ id = "trial", pip = 5, on = "Passive", who = "All", dmg = 0.4, spd = 0.15, when = { With = "L09" } },
			{ id = "weight", pip = 5, on = "Passive", dmg = 0.1, vs = { Brute = 0.4 } },
			{
				id = "horizon",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 7,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 2, slow = 0.35 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "collapse",
					txt = "Tap ({cooldown:secs} cd): pull all in, hit {fx2.mul:pct} +{fx2.perMul:pct} per mass, -{fx3.pct:pct} max health",
					on = "Tap",
					cooldown = 50,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Gather", shape = "All", frac = 0.5, maxShift = 12 },
						{ fx = "Dmg", shape = "All", mul = 2, perKey = "mass", perMul = 0.2, spend = "mass" },
						{ fx = "PctMax", shape = "All", pct = 0.03, bossMul = 0.3 },
					},
				},
			},
		},
	},

	-- L11 Framelock (roll and banner, Cursed School): film frames. Fast strikes that quicken, frozen frames, jump cuts, one still for the lane.
	L11 = {
		moves = {
			{
				id = "still",
				pip = 1,
				on = "Nth",
				every = 6,
				effects = { { fx = "Freeze", secs = 0.8, bossSlow = 0.2 } },
			},
			{
				id = "rush",
				pip = 3,
				on = "Hit",
				effects = { { fx = "Haste", who = "Self", add = 0.04, secs = 3, stacks = 5 } },
			},
			{
				id = "reel",
				pip = 7,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Chain", count = 2, mul = 1.05 } },
			},
			{
				id = "sync",
				pip = 5,
				on = "Cd",
				every = 8,
				effects = { { fx = "Emp", who = "Row", add = 0.2, secs = 4 } },
			},
			{ id = "tempo", pip = 5, on = "Passive", spd = 0.15 },
			{ id = "doubletake", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Repeat", mul = 1 } } },
			{
				id = "directorscut",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 8,
				effects = { { fx = "Emp", who = "All", add = 0.45, secs = 6 } },
			},
			{
				id = "freezeframe",
				pip = 3,
				txt = "Tap ({cooldown:secs} cd): freeze all {fx1.secs:secs}, hit each for {fx2.mul:pct}",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 2, bossSlow = 0.4 },
					{ fx = "Dmg", shape = "All", mul = 1.65 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "jumpcut",
					on = "Cd",
					every = 9,
					effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.9 } },
				},
			},
		},
	},
	-- L12 Marionette (raid drop, Shibuya): a machine puppet on strings. Shots save energy, the chest cannon spends it down the whole lane.
	L12 = {
		meters = { energy = { max = 15 } },
		moves = {
			{ id = "store", pip = 1, on = "Hit", effects = { { fx = "Charge", key = "energy", add = 1 } } },
			{
				id = "rocket",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Strong", mul = 1.6 } },
			},
			{
				id = "cannon",
				pip = 7,
				on = "Nth",
				every = 12,
				effects = { { fx = "Dmg", shape = "All", mul = 1.2, perKey = "energy", perMul = 0.06 } },
			},
			{
				id = "strings",
				txt = "Every {every:secs}: slow all {fx1.amount:pct}, +{fx2.amount:pct} damage taken {fx2.secs:secs}",
				pip = 5,
				on = "Cd",
				every = 9,
				effects = {
					{ fx = "Slow", to = "all", amount = 0.35, secs = 3 },
					{ fx = "Weak", to = "all", amount = 0.12, secs = 4 },
					{ fx = "Weak", to = "all", amount = 0.3, secs = 6, evo = 1 },
				},
			},
			{
				id = "lockon",
				txt = "Hits on a weakened enemy: +{fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				when = { Weakened = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.8 } },
			},
			{ id = "bait", pip = 5, on = "Passive", who = "All", dmg = 0.4, spd = 0.15, when = { With = "L13" } },
			{ id = "machine", pip = 3, on = "Passive", dmg = 0.15, spd = 0.1 },
			{
				id = "spare",
				txt = "Every {every:secs}: hit all {fx1.mul:pct}, repeat an adjacent die's last move",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 3,
				effects = { { fx = "Dmg", shape = "All", mul = 1.8 }, { fx = "Mimic" } },
			},
			{
				id = "absolute",
				pip = 5,
				txt = "Tap: all take {fx1.mul:pct} +{fx1.perMul:pct} per energy, stunned {fx2.secs:secs}",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 1.65, perKey = "energy", perMul = 0.25, spend = "energy" },
					{ fx = "Stun", to = "victims", secs = 1 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- L13 Reefmaw (raid drop, Shibuya): a sea of teeth. Shoals bite again and again, kills make it faster, the Tap swallows the lane.
	L13 = {
		moves = {
			{
				id = "gnaw",
				pip = 1,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Target", mul = 0.75 } },
			},
			{
				id = "shoal",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.7 } },
			},
			{
				id = "frenzy",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.08, secs = 4, stacks = 4 } },
			},
			{
				id = "riptide",
				txt = "Every {every:secs}: pull all in, hit for {fx2.mul:pct}",
				pip = 5,
				on = "Cd",
				every = 8,
				effects = {
					{ fx = "Gather", shape = "All", frac = 0.3, maxShift = 10 },
					{ fx = "Dmg", shape = "All", mul = 0.8 },
				},
			},
			{
				id = "boil",
				txt = "Hits on a burning enemy: +{fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				when = { Burning = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.8 } },
			},
			{ id = "decoy", pip = 5, on = "Passive", who = "All", dmg = 0.4, spd = 0.15, when = { With = "L12" } },
			{ id = "appetite", pip = 5, on = "Passive", dmg = 0.1, spd = 0.1 },
			{
				id = "lagoon",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 7,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 2.6, slow = 0.3 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "swallow",
					txt = "Tap ({cooldown:secs} cd): all take {fx1.mul:pct}, foes under {fx2.pct:pct} health are eaten",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 6, boss = true },
					effects = { { fx = "Dmg", shape = "All", mul = 3 }, { fx = "Exec", pct = 0.12, bossPct = 0.02 } },
				},
			},
		},
	},
}
