--!strict
-- W2B2. Each tuple is passed through BossAbilityLib's ordinary ability constructor.
return {
	{ "MeridianCompass", "Meridian", "Meridian Compass", {
		Hits = "Board",
		Color = "#42E7FF",
		CastAt = 1.6,
		Ops = { { Op = "Slow", Dice = 3, Mul = 0.6, Seconds = 7, Pick = "Random", Seal = true } },
		Object = {
			Kind = "MeridianSeal",
			Mode = "Persist",
			Anchor = "Cell",
			Hits = 3,
			Seconds = 7,
			OnBreak = { { Op = "Cleanse" } },
		},
	} },
	{ "PulseStep", "Meridian", "Pulse Step", {
		Hits = "Lane",
		Color = "#FF5ABB",
		CastAt = 3,
		Ops = { { Op = "Haste", Mul = 1.5, Seconds = 5, Radius = 60 } },
		Object = {
			Kind = "PulseCore",
			Mode = "Cancel",
			Anchor = "Socket",
			Hits = 4,
			OnBreak = { { Op = "Stun", Seconds = 1.5 }, { Op = "BossHit", Pct = 0.03 } },
		},
	} },
	{ "SkyHammer", "Meridian", "Sky Hammer", {
		Hits = "Board",
		Color = "#85DEFF",
		CastAt = 1.35,
		Ops = { { Op = "Silence", Dice = 3, Seconds = 4, Pick = "Top" } },
	} },
	{ "FaultlineKick", "Meridian", "Faultline Kick", {
		Hits = "Board",
		Color = "#FF79CF",
		CastAt = 1.2,
		Ops = { { Op = "Swap", Pairs = 2 } },
	} },
}
