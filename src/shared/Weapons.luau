-- Held-weapon data shared by the server (WeaponService, Catalog stat rows) and the client (swing controller).
-- Pure data, no Roblox types. Ids match Config/Inventory.Weapons. Every number marked tune is a first guess that the
-- Studio check has not confirmed (no Test Place read-back yet).
--   GripPos / GripRotDeg  the grip in the right arm's local space (studs, degrees XYZ); the held model's origin is its Grip
--   RollDeg               optional roll about the weapon's own axis (applied on the Motor6D C1, so wrist flex keeps its axis)
--   Scale                 held size multiplier, 1.0 = as modelled (tune: phone readability)
--   Hands                 1 or 2; HandsText is the Bag stat row text
--   Action / Cooldown     the Bag stat verb ("Swing", "Stab") and seconds between attacks
--   HitFrame / Fps        the clip frame where the hit lands (30 fps clips), for the later damage hook
--   Reach / ArcDeg        server hit test: studs from the character root (minus the target radius) and the full width of the front arc
--   IdleClip / AttackClip data names of the baked pose clips the client controller loads

local Weapons = {}

Weapons.ById = table.freeze({
	WoodenBat = table.freeze({
		GripPos = table.freeze({ 0, -1, 0 }),
		GripRotDeg = table.freeze({ -90, 0, 0 }), -- blade axis (+Y of the import) points forward from the fist; tune
		Scale = 1.0,
		Hands = 2,
		HandsText = "Two-handed",
		Action = "Swing",
		Cooldown = 1.4,
		HitFrame = 20,
		Reach = 4.5,
		ArcDeg = 200, -- wide: the bat sweep is lateral
		Fps = 30,
		IdleClip = "BatIdle",
		AttackClip = "BatSwing",
	}),
	Icicle = table.freeze({
		GripPos = table.freeze({ 0, -0.65, 0 }), -- wrap centre 0.35 up inside the arm block so the fist covers it
		GripRotDeg = table.freeze({ -90, 0, 0 }),
		RollDeg = 90, -- spiked edges up and down
		Scale = 1.0,
		Hands = 1,
		HandsText = "One-handed",
		Action = "Stab",
		Cooldown = 0.6,
		HitFrame = 8,
		Reach = 4.0,
		ArcDeg = 70,
		Fps = 30,
		IdleClip = "IcicleIdle",
		AttackClip = "IcicleStab",
	}),
})

-- Appends the Bag stat rows (Hands, then the attack time) to `stats` and returns it; an unknown id adds nothing.
function Weapons.AppendStats(id: string, stats: { { Label: string, Value: string } })
	local w = Weapons.ById[id]
	if w then
		table.insert(stats, { Label = "Hands", Value = w.HandsText })
		table.insert(stats, { Label = w.Action, Value = ("%g s"):format(w.Cooldown) })
	end
	return stats
end

return Weapons
