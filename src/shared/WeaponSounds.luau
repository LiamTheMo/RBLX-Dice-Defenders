--!strict
-- Weapon sound cues (Assets/SFX/weapons/uploads.json). Played by the client WeaponController: Swing when a swing starts,
-- Hit when the server reports a swing connected (character attribute WeaponHit). Pure helpers, so specs run headless.
-- Only the bat sounds exist; every weapon (the Icicle too) uses them until stab sounds are added.

local WeaponSounds = {}

WeaponSounds.Swing = { Id = 83165955619934, Volume = 1.5, RollOffMaxDistance = 80 }
WeaponSounds.Hit = { Id = 118648073629937, Volume = 2, RollOffMaxDistance = 80 }
WeaponSounds.SwingDelay = 0.3 -- seconds from the swing start to the whoosh (owner: about 300 ms)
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
