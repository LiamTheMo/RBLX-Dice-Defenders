-- Feature availability: set Locked = true while a feature is restricted to admins.
-- The server must check CanAccess at every entry point; client snapshots are display hints only.
local FeatureLocks = {}

FeatureLocks.Definitions = table.freeze({
	World2 = table.freeze({ Locked = false }), -- Infinite Rooms is available after clearing World 1.
	World3 = table.freeze({ Locked = false }), -- Spiral Town is available after clearing World 2.
	World4 = table.freeze({ Locked = true }), -- Cursed School, the EVENT world: admins only until the event opens (set Locked = false)
	TraitReroll = table.freeze({ Locked = false }),
	Challenges = table.freeze({ Locked = false }), -- Half-hourly / Daily / Weekly challenges
	Raids = table.freeze({ Locked = true }), -- the weekly Raid: COMING SOON, admins only until release
	UpdateLog03 = table.freeze({ Locked = true }), -- the v0.03 entry of the Update Log: admins only until that update is out
	Ranger = table.freeze({ Locked = false }), -- Ranger levels (die relics for evolutions)
})

function FeatureLocks.CanAccess(name: string, isAdmin: boolean): boolean
	local feature = FeatureLocks.Definitions[name]
	return feature ~= nil and (feature.Locked ~= true or isAdmin == true)
end

return table.freeze(FeatureLocks)
