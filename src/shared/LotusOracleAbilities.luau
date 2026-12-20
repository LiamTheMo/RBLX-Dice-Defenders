-- W2B3. The server owns the selected column, sealed dice, marks and reflect thresholds.
return {
	{ "FrostFans", "Lotus", "Frost Fans", {
		Hits = "Board", Color = "#7AEAFF", CastAt = 1.1,
		Ops = { { Op = "Slash", Line = "Col", Seconds = 4 } },
	} },
	{ "FrozenLotus", "Lotus", "Frozen Lotus", {
		Hits = "Board", Color = "#FDB2EF", CastAt = 1.25,
		Ops = { { Op = "Slow", Dice = 3, Mul = 0.55, Seconds = 8, Pick = "Random", Seal = true } },
		Object = {
			Kind = "LotusBud", Mode = "Persist", Anchor = "Cell", Hits = 3, Seconds = 8,
			OnBreak = { { Op = "Sp", Amount = 10 } },
		},
	} },
	{ "RimeNeedles", "Lotus", "Rime Needles", {
		Hits = "Board", Color = "#91CAFF", CastAt = 1.4,
		Ops = { { Op = "Mark", Dice = 2, Delay = 7, Pips = 1, Pick = "Top" } },
		Object = {
			Kind = "NeedleCore", Mode = "Persist", Anchor = "Cell", Hits = 4, Seconds = 7,
			OnBreak = { { Op = "BossHit", Pct = 0.02 } },
		},
	} },
	{ "WinterMirror", "Lotus", "Winter Mirror", {
		Hits = "Boss", Color = "#67F8E8",
		Ops = {
			{
				Op = "Ward", Self = true, Mul = 0.4, Seconds = 6, Bind = true,
				Reflect = { Per = 0.03, Dice = 1, Seconds = 3, Max = 3 },
			},
		},
		Object = {
			Kind = "IceMirror", Mode = "Persist", Anchor = "Socket", Hits = 4, Seconds = 6,
			OnBreak = { { Op = "Stun", Seconds = 1.5 } },
		},
	} },
	{ "PaleGarden", "Lotus", "Pale Garden", {
		Hits = "Board", Color = "#FFBCCA", CastAt = 3.5,
		Ops = { { Op = "Silence", Dice = 5, Seconds = 5, Pick = "Random" } },
		Object = {
			Kind = "GardenHeart", Mode = "Cancel", Anchor = "Socket", Hits = 3,
			OnBreak = { { Op = "Stun", Seconds = 2 }, { Op = "Sp", Amount = 15 } },
		},
	} },
}
