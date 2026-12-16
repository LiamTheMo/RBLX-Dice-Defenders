-- Legendary dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Pip 1-2 is each die's own core (Config/Dice + the board-fill / link / growth rules); pip 3 = new abilities, pip 5 = a passive or a
-- second ability, pip 7 = the capstone (scale + one signature), Evo rows on top. Numbers are real values (tuned by tools/sim later).
-- Engine notes: a Cd move runs with no gate (its `when` / `cooldown` are ignored), so conditional capstones use Nth; a die has ONE Tap.
return {
	-- L07 Time Seal (Cursed City): the clock die. Boss rift, panic freeze, then Time Stop.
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
				id = "stutter",
				pip = 3,
				on = "Nth",
				every = 8,
				effects = { { fx = "Pull", frac = 0.06 } },
			},
			{
				id = "panic",
				pip = 5,
				on = "Leak",
				cooldown = 30,
				effects = { { fx = "Freeze", to = "all", secs = 2, bossSlow = 0.3 } },
				txt = "On life lost ({cooldown:cd}): freeze all enemies {fx1.secs:secs}, bosses slowed {fx1.bossSlow:pct}",
			},
			{ id = "flow", pip = 5, on = "Passive", spd = 0.15 },
			-- Evo 1: Time Stop ends with a rewind. Evo 2: it also resets every timer (Duel: silences the opponent).
		},
		capstone = {
			scale = { dur = 1.25, buff = 1.25, frac = 1.5 },
			moves = {
				{
					id = "stop",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Freeze", to = "all", secs = 3, bossSlow = 0.5 },
						{ fx = "Haste", who = "All", add = 0.4, secs = 4 },
						{ fx = "Pull", to = "all", frac = 0.1, evo = 1 },
						{ fx = "Reset", who = "All", evo = 2 },
						{ fx = "DSilence", secs = 2, evo = 2 },
					},
					txt = "Tap ({cooldown:cd}): freeze all {fx1.secs:secs}, bosses {fx1.bossSlow:pct} slower, dice +{fx2.add:pct} speed",
				},
			},
		},
	},


	-- L04 Beam Line (Spiral Town): row-fire die. Periodic pierce beam, crit bore, row sync, full-row double beam.
	L04 = {
		moves = {
			{ id = "beam", pip = 3, on = "Cd", every = 6, effects = { { fx = "Dmg", shape = "All", mul = 0.6 } } },
			{ id = "bore", pip = 3, on = "Crit", effects = { { fx = "Pierce", count = 3, mul = 1 } } },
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








}
