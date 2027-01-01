-- Shrine roll audio: Assets/SFX/shrine/manifest.json.
local banks = {
	RollCues = 107999293650655,
	ShrineCues = 80793567232454,
}

return table.freeze({
	Regions = {
		Accent = { id = banks.RollCues, start = 1.91, finish = 2.52 },
		Chime = { id = banks.ShrineCues, start = 2.0, finish = 2.4 },
		Confirm = { id = banks.ShrineCues, start = 3.0, finish = 3.3 },
		DarkPulse = { id = banks.RollCues, start = 6.03, finish = 6.65 },
		Impact = { id = banks.RollCues, start = 8.39, finish = 9.57 },
		Push = { id = banks.RollCues, start = 3.92, finish = 4.43 },
		QMark = { id = banks.ShrineCues, start = 2.6, finish = 2.8 },
		RiseTone = { id = banks.RollCues, start = 6.87, finish = 8.17 },
		SecretChime = { id = banks.RollCues, start = 9.79, finish = 11.64 },
		Whoosh = { id = banks.ShrineCues, start = 4.5, finish = 4.75 },
		Windup = { id = banks.ShrineCues, start = 3.5, finish = 4.3 },
		ShrineTwinkle1 = { id = banks.ShrineCues, start = 0.2, finish = 0.6 },
		ShrineTwinkle2 = { id = banks.ShrineCues, start = 0.8, finish = 1.2 },
		ShrineTwinkle3 = { id = banks.ShrineCues, start = 1.4, finish = 1.8 },
	},
	StationLoop = 83952335962800,
	RollTracks = {
		Common = 73919184956697,
		Rare = 91955075211193,
		Epic = 77880916398426,
		Legendary = 104215499813117,
		Mythic = 124205372251541,
		Secret = 93847320471264,
	},
	FallbackRollTracks = {
		Common = 94043038361448,
		Rare = 120269405421328,
		Epic = 77898266244955,
		Legendary = 115030886876291,
		Mythic = 77951222937337,
		Secret = 77383820893393,
	},
})
