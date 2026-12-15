-- Secret dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
return {
	-- S01 Dawn Form: the sunrise die. Core (Config/Dice): pierce 5, Wyrmfire lane burn. Rows: embers and a sun-lit lane, then Sunrise.
	S01 = {
		moves = {
			-- pip 3: NEW ABILITIES
			{
				id = "kindle",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Chain", count = 3, mul = 1.2 },
					{ fx = "Burn", to = "victims", dps = 0.5, secs = 4 },
				},
			},
			{
				id = "glow",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Haste", add = 0.25, secs = 4, stacks = 1, who = "Self" } },
			},
			-- pip 5: a NEW PASSIVE and a second ability
			{ id = "zeal", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1 },
			{
				id = "sunbeam",
				pip = 5,
				on = "Cd",
				every = 12,
				effects = { { fx = "Zone", at = "Front", radius = 10, secs = 5, dps = 0.8, slow = 0.2 } },
			},
			-- a boss spawn is held back a moment by the dawn
			{
				id = "glare",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 3 } },
			},
			-- Evo 2: dawn timing, every wave opens with a boost for the whole board
			{
				id = "dawn",
				pip = 7,
				evo = 2,
				on = "Wave",
				effects = { { fx = "Emp", who = "All", add = 0.2, secs = 5 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, count = 1.5 },
			moves = {
				{
					id = "sunrise",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Stun", to = "all", secs = 2 },
						{ fx = "PctMax", shape = "All", pct = 0.06, bossMul = 0.1 },
						{ fx = "Life", n = 1, cap = 1, evo = 1 }, -- Evo 1: the sun brings a life back (once per match)
						{ fx = "Boon", add = 0.25, secs = 8, evo = 1 }, -- Evo 1, Co-op: the teammate shares the dawn
					},
				},
			},
		},
	},
	-- S02 Doom Crown: the army die. Behaviour of the pilot kept (doom / raise / arise / army); numbers are real and text generated.
	S02 = {
		capstone = { scale = { pct = 1.5, share = 1.5 } },
		moves = {
			{
				id = "doom",
				pip = 3,
				on = "Leak",
				cooldown = 30,
				txt = "Life lost ({cooldown:cd}): every enemy loses {fx1.pct:pct} current health, bosses less",
				effects = { { fx = "PctCur", shape = "All", pct = 0.04, bossMul = 0.25 } },
			},
			{
				id = "decree",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Weak", amount = 0.2, secs = 8 } },
			},
			{
				id = "raise",
				pip = 5,
				on = "KillA",
				every = 5,
				effects = { { fx = "Shadow", cap = 3, capEvo = 6, mul = 0.25, wavesEvo = 3 } },
			},
			{ id = "throne", pip = 5, on = "Clear", effects = { { fx = "Free", n = 1 } } },
			{
				id = "arise",
				pip = 7,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 8, boss = true },
				effects = { { fx = "Arise", secs = 9 } },
			},
			{
				id = "army",
				pip = 7,
				on = "KillA",
				window = "arise",
				txt = "Arise kills: a shadow strikes the front for {fx1.share:pct} of the fallen's health",
				effects = {
					{ fx = "ShadowHit", share = 0.05 },
					{ fx = "DGrunts", n = 1, hpMul = 0.5, evo = 2 }, -- Evo 2, Duel: a weaker copy walks into their lane
				},
			},
			-- Evo 1: the fallen answer every wave
			{
				id = "legion",
				pip = 7,
				evo = 1,
				on = "Wave",
				effects = { { fx = "Shadow", cap = 3, capEvo = 6, mul = 0.25, wavesEvo = 3 } },
			},
		},
	},
}
