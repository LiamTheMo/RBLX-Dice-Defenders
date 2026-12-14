-- Shared/WeaponSounds: pitch range and counter-change detection. NOT covered (Studio): the Sound playback itself.

local WeaponSounds = require(game:GetService("ReplicatedStorage").Shared.WeaponSounds)

test("Pitch stays inside 0.95-1.05", function()
	expect(math.abs(WeaponSounds.Pitch(0) - 0.95) < 1e-9, "low end")
	expect(math.abs(WeaponSounds.Pitch(1) - 1.05) < 1e-9, "high end")
	expect(WeaponSounds.Pitch(-3) >= 0.95 and WeaponSounds.Pitch(9) <= 1.05, "clamped")
end)

test("Changed: only a new number plays", function()
	expect(WeaponSounds.Changed(0, 1), "bumped")
	expect(not WeaponSounds.Changed(2, 2), "same")
	expect(not WeaponSounds.Changed(0, nil), "cleared")
	expect(not WeaponSounds.Changed(0, "x"), "wrong type")
end)
