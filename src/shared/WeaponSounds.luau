--!strict
-- Weapon sound cues. Played by the client WeaponController: Swing when a swing starts,
-- Hit when the server reports a swing connected (character attribute WeaponHit). Pure helpers, so specs run headless.

local WeaponSounds = {}

WeaponSounds.ById = {
	WoodenBat = {
		SwingDelay = 0.367,
		Swing = { Id = 74930152411185, Volume = 0.23, RollOffMaxDistance = 80 },
		Hit = { Id = 103438530051821, Volume = 0.27, RollOffMaxDistance = 80 },
	},
	Icicle = {
		SwingDelay = 0.137,
		Swing = { Id = 104268238330520, Volume = 0.23, RollOffMaxDistance = 80 },
		Hit = { Id = 112395358268072, Volume = 0.27, RollOffMaxDistance = 80 },
	},
}
WeaponSounds.PitchMin = 0.95
WeaponSounds.PitchMax = 1.05

-- r in [0, 1] -> playback speed in [PitchMin, PitchMax]
function WeaponSounds.Pitch(r: number): number
	return WeaponSounds.PitchMin + (WeaponSounds.PitchMax - WeaponSounds.PitchMin) * math.clamp(r, 0, 1)
end

-- Counter attribute change: true when `value` is a number different from the last one seen (a nil / non-number never plays).
function WeaponSounds.Changed(seen: number, value: any): boolean
	return type(value) == "number" and value ~= seen
end

return WeaponSounds
