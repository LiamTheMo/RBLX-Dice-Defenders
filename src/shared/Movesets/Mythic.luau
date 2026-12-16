-- Mythic dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Mythic = the four anime-homage domains: M04 red/blue/purple orbs, XM02 a domain trap, XM03 binding vows, XM04 a trickster, XM05 a perfect strike.
return {
	M04 = {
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
}
