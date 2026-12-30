-- Movesets of the Exclusive dice: season rewards, between a Mythic and a Secret die (grammar: Shared/Movesets).
return {
	S12 = {
		hit = { txt = "Golden fangs deal 100% damage." },
		skill = {
			id = "tide",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: wave throws back {fx1.count} enemies, {fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 5, spread = true, mul = 1.8 },
				{ fx = "Pull", frac = 0.1, bossMul = 0.1, to = "victims" },
			},
		},
		merge = {
			id = "brood",
			name = "Mother of Dragons",
			txt = "{fx1.count} dragons: {fx1.mul:pct} per pip, dice +{fx2.add:pct} damage for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "Rand", count = 4, mul = 2.6, perPip = "dmg" },
				{ fx = "Emp", who = "All", add = 0.3, secs = 4 },
			},
		},
		ult = {
			id = "deluge",
			txt = "The first sea: {fx1.mul:pct} to all enemies, throws them back.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 7.5 },
				{ fx = "Pull", frac = 0.2, bossMul = 0.1, to = "all" },
			},
		},
		bond = {
			id = "firstborn",
			when = { With = "L14" },
			who = "All",
			dmg = 0.6,
			txt = "With Humbaba: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "serpents",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit: {fx1.count} sea serpents strike, {fx1.mul:pct} damage each.",
			effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 1.3 } },
		},
		evo2 = {
			id = "maelstrom",
			on = "Cd",
			every = 9,
			txt = "Every {every:secs}: {fx1.mul:pct} to all enemies, drags them together.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 4.8 },
				{ fx = "Gather", shape = "All", frac = 0.4, maxShift = 10 },
			},
		},
	},
}
