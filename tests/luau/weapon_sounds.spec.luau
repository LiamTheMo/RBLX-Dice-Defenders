-- Shared/WeaponSounds: pitch range and counter-change detection. NOT covered (Studio): the Sound playback itself.

local WeaponSounds = require(game:GetService("ReplicatedStorage").Shared.WeaponSounds)
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Weapons)

test("swing cues begin during each weapon's own windup", function()
	expectEq(WeaponSounds.ById.WoodenBat.SwingDelay, 0.367)
	expectEq(WeaponSounds.ById.Icicle.SwingDelay, 0.137)
	for id, weapon in Weapons.ById do
		local cues = WeaponSounds.ById[id]
		expect(cues.SwingDelay < weapon.HitFrame / weapon.Fps, id)
		expect(cues.Swing.Id > 0 and cues.Hit.Id > 0 and cues.Hit.Id ~= cues.Swing.Id, id)
	end
	expect(WeaponSounds.ById.WoodenBat.Swing.Id ~= WeaponSounds.ById.Icicle.Swing.Id)
	expect(WeaponSounds.ById.WoodenBat.Hit.Id ~= WeaponSounds.ById.Icicle.Hit.Id)
end)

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
