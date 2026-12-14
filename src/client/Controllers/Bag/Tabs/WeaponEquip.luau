-- Weapon rows of the ITEMS tab: ownership/equipped state from Meta (Weapon, WeaponsOwned) and the Cosmetics-style EQUIP / UNEQUIP buttons.

local WeaponEquip = {}

-- The Default weapon is never listed in WeaponsOwned, so it counts as owned.
function WeaponEquip.State(meta, w)
	local owned = w.Default == true or (meta ~= nil and meta.WeaponsOwned ~= nil and meta.WeaponsOwned[w.Id] == true)
	return owned, owned and meta ~= nil and meta.Weapon == w.Id
end

function WeaponEquip.Buttons(item)
	if item.Locked then
		return {}
	end
	return {
		{
			Id = "Equip",
			Label = "EQUIP",
			Style = "Green",
			Enabled = not item.Equipped,
			Hint = "Already equipped",
			Send = true,
		},
		{
			Id = "Unequip",
			Label = "UNEQUIP",
			Style = "Grey",
			Enabled = item.Equipped == true,
			Hint = "Not equipped",
			Send = true,
		},
	}
end

return WeaponEquip
