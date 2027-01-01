-- World 2 only. The legacy AvalancheKing variant is also used in World 4.
return {
	{ "TwinReap", "Crescent", "Twin Reap", {
		Hits = "Board",
		Color = "#FF244C",
		CastAt = 1.4,
		Ops = { { Op = "Silence", Dice = 2, Pick = "Top", Seconds = 3 } },
	} },
	{ "VenomBloom", "Crescent", "Venom Bloom", {
		Hits = "Board",
		Color = "#B9FF32",
		CastAt = 1.6,
		Ops = { { Op = "Slow", Dice = 3, Mul = 0.55, Seconds = 8, Seal = true } },
		Object = {
			Kind = "VenomSeed",
			Mode = "Persist",
			Anchor = "Cell",
			Hits = 3,
			Seconds = 8,
			OnBreak = { { Op = "Sp", Amount = 10 } },
		},
	} },
	{ "ReapingGuard", "Crescent", "Reaping Guard", {
		Hits = "Boss",
		Color = "#BA0932",
		CastAt = 1.3,
		Ops = {
			{ Op = "Ward", Self = true, Bind = true, Mul = 0.45, Seconds = 6 },
			{ Op = "Regen", Pct = 0.009, Seconds = 6 },
		},
		Object = {
			Kind = "ReaperKnot",
			Mode = "Persist",
			Anchor = "Socket",
			Hits = 4,
			Seconds = 6,
			OnBreak = { { Op = "Stun", Seconds = 1.5 } },
		},
	} },
	{ "CrimsonGyre", "Crescent", "Crimson Gyre", {
		Hits = "Board",
		Color = "#FF1436",
		CastAt = 3.5,
		Ops = {
			{ Op = "Slash", Line = "Row", Seconds = 4 },
			{ Op = "Slow", Dice = 2, Mul = 0.4, Seconds = 6 },
		},
		Object = {
			Kind = "GyreHeart",
			Mode = "Cancel",
			Anchor = "Socket",
			Hits = 3,
			OnBreak = { { Op = "Sp", Amount = 15 } },
		},
	} },
}
