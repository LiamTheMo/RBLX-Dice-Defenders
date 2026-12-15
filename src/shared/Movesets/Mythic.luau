-- Mythic dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Mythic = the four anime-homage domains: M01 red/blue/purple orbs, M02 a domain trap, M03 binding vows, M04 a trickster, M05 a perfect strike.
return {
	M01 = {
		moves = {
			-- blue shot (odd shots) gathers, red shot (even) bursts; a red shot within 2 s of a blue one detonates purple (5+)
			{
				id = "gather",
				pip = 3,
				on = "Nth",
				every = 2,
				phase = 1,
				effects = { { fx = "Gather", shape = "Zone", radius = 8, frac = 0.35 } },
			},
			{
				id = "red",
				pip = 3,
				on = "Nth",
				every = 2,
				effects = { { fx = "Dmg", shape = "Target", mul = 5 } },
			},
			{
				id = "purple",
				pip = 5,
				on = "Nth",
				every = 2,
				after = { id = "gather", within = 2, consume = true },
				effects = { { fx = "Dmg", shape = "Zone", mul = 5, radius = 10, self = true } },
			},
			{ id = "focus", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1 },
			-- Evo 1: every 12th shot the void tears open on the strongest enemy and slows what stands near it
			{
				id = "rift",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 12,
				effects = {
					{ fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 1 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "collapse",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Gather", shape = "All", frac = 1, evo = 1 }, -- Evo 1: the beam hits stacked enemies
						{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.1 },
						{ fx = "Zone", at = "Front", radius = 12, secs = 6, dps = 1.5, slow = 0.3, evo = 2 }, -- Evo 2: a purple scar stays
						{ fx = "DHaste", amount = 0.1, secs = 1.5, evo = 2 }, -- Evo 2, Duel: speed pressure on their lane
					},
				},
			},
		},
	},
	M02 = {
		moves = {
			-- pip 3: while the dome is shut the lane is slowed, and a boss walking in shuts it at once
			{
				id = "veil",
				pip = 3,
				on = "Cd",
				every = 15,
				effects = { { fx = "Slow", to = "all", amount = 0.3, secs = 5 } },
			},
			{
				id = "snare",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				cooldown = 20,
				effects = {
					{ fx = "Weak", to = "all", amount = 0.4, secs = 6 },
				},
			},
			-- pip 5: every wave opens inside a short window, and the dome tightens the row around it
			{
				id = "opening",
				pip = 5,
				on = "Wave",
				effects = { { fx = "Weak", to = "all", amount = 0.3, secs = 4 } },
			},
			{ id = "sure", pip = 5, on = "Passive", dmg = 0.1, who = "Row" },
			-- evolutions: 1 shares the window with the teammate, 2 replays what the veil absorbed
			{
				id = "share",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 15,
				effects = { { fx = "Emp", who = "Mate", add = 0.25, secs = 5 } },
			},
			{
				id = "echo",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 15,
				effects = { { fx = "Curse", to = "all", amount = 0.15, secs = 5, stacks = 1, store = 0.25 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "closed",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Weak", to = "all", amount = 0.6, secs = 9 },
						{ fx = "Seal", to = "all", secs = 4 },
						{ fx = "DSilence", secs = 3, evo = 2 }, -- Evo 2, Duel: the opponent cannot cast while it is shut
					},
				},
			},
		},
	},
	M03 = {
		moves = {
			-- pip 3: a bound enemy drags two more into the oath; a die merged away passes its speed on
			{
				id = "bind",
				pip = 3,
				on = "Nth",
				every = 3,
				effects = { { fx = "Link", count = 3, share = 0.3, secs = 5 } },
			},
			{
				id = "keep",
				pip = 3,
				on = "Merged",
				effects = { { fx = "Haste", who = "Trig", add = 0.3, secs = 6 } },
			},
			-- pip 5: a kept oath pays: cheaper Power Ups and half a summon back per merge
			{ id = "terms", pip = 5, on = "Passive", pu = 0.1, dmg = 0.1, who = "Row" },
			{
				id = "payback",
				pip = 5,
				on = "MergeA",
				txt = "On every merge: {fx1.cost:num} summon back, Duel locks {fx2.n:num} die for {fx2.secs:secs}",
				effects = { { fx = "MP", cost = 0.5 }, { fx = "DLock", n = 1, secs = 2 } },
			},
			-- Evo 1: a merge shares one pip with the teammate's lowest die
			{
				id = "share",
				pip = 7,
				evo = 1,
				on = "MergeA",
				cooldown = 20,
				effects = { { fx = "Pip", who = "Mate", n = 1 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "sworn",
					on = "MergeA",
					effects = { { fx = "Haste", who = "All", add = 0.2, secs = 8 } },
				},
				{
					id = "verdict",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					txt = "Tap ({cooldown:cd}): front enemy takes {fx1.mul:pct}, link {fx2.count:num} sharing {fx2.share:pct}",
					effects = {
						{ fx = "Dmg", shape = "Front", mul = 8 },
						{ fx = "Link", to = "victims", count = 6, share = 0.4, secs = 8 },
					},
				},
			},
		},
	},
	M04 = {
		moves = {
			-- pip 3: a merged mask trades places; every 5th shot it borrows a neighbour's face for a while
			{
				id = "trade",
				pip = 3,
				on = "Merged",
				txt = "Merged: swap places, then +{fx2.add:pct} damage for {fx2.secs:secs}",
				effects = {
					{ fx = "Swap" },
					{ fx = "Emp", who = "Self", add = 0.3, secs = 5 },
				},
			},
			{
				id = "disguise",
				pip = 3,
				on = "Nth",
				every = 5,
				cooldown = 12,
				effects = { { fx = "Morph", secs = 6, adj = true } },
			},
			-- pip 5: a summon may arrive as a wildcard; the neighbours get quicker
			{
				id = "wild",
				pip = 5,
				on = "Summon",
				chance = 0.2,
				txt = "Summon ({chance:pct} chance): a wildcard that merges with any die",
				effects = { { fx = "Wild" } },
			},
			{ id = "quick", pip = 5, on = "Passive", spd = 0.15, who = "Nei" },
			-- Evo 1: the teammate's summons may arrive as wildcards too
			{
				id = "gift",
				pip = 7,
				evo = 1,
				on = "Ally",
				of = "Summon",
				chance = 0.15,
				txt = "Teammate summon ({chance:pct} chance): a wildcard that merges with any die",
				effects = { { fx = "Wild" } },
			},
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "swap",
					on = "Tap",
					pick = "Cells",
					cooldown = 45,
					txt = "Tap ({cooldown:cd}): swap two dice, {fx2.n:num} free summon; Duel swaps theirs",
					effects = {
						{ fx = "Swap" },
						{ fx = "Free", n = 1 },
						{ fx = "DSwap" },
					},
				},
			},
		},
	},
	M05 = {
		moves = {
			-- pip 3: a crit opens a wound; a second crit inside 2 s is the perfect strike
			{
				id = "perfect",
				pip = 3,
				on = "Crit",
				after = { id = "wound", within = 2, consume = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 8 } },
			},
			{
				id = "wound",
				pip = 3,
				on = "Crit",
				effects = { { fx = "Bleed", dps = 1, secs = 4 } },
			},
			-- pip 5: an overkill cleaves the enemies behind; the blade bites harder
			{
				id = "cleave",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Dmg", shape = "Behind", count = 3, over = 0.5 } },
			},
			{ id = "edge", pip = 5, on = "Passive", dmg = 0.15 },
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "dismantle",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Dmg", shape = "Rand", count = 7, mul = 1.2 },
						{ fx = "CritNext", evo = 1 }, -- Evo 1: the next shot lands as a crit
						{ fx = "DGrunts", n = 3, hpMul = 0.5, evo = 1 }, -- Evo 1, Duel: smaller Grunts walk into their lane
					},
				},
			},
		},
	},
}
