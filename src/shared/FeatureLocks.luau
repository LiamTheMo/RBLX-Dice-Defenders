-- Feature availability: set Locked = true while a feature is restricted to admins.
-- The server must check CanAccess at every entry point; client snapshots are display hints only.
local FeatureLocks = {}

FeatureLocks.Definitions = table.freeze({
	World2 = table.freeze({ Locked = false }), -- Infinite Rooms is available after clearing World 1.
	World3 = table.freeze({ Locked = true }), -- Spiral Town: admins only until its models are finished (set Locked = false, then World 2 must be cleared)
	World4 = table.freeze({ Locked = true }), -- Cursed City, the EVENT world: admins only until the event opens (set Locked = false)
	TraitReroll = table.freeze({ Locked = false }),
	Challenges = table.freeze({ Locked = false }), -- Half-hourly / Daily / Weekly challenges
	Raids = table.freeze({ Locked = true }), -- the weekly Raid: COMING SOON, admins only until release
	Ranger = table.freeze({ Locked = false }), -- Ranger levels (die relics for evolutions)
})

function FeatureLocks.CanAccess(name: string, isAdmin: boolean): boolean
	local feature = FeatureLocks.Definitions[name]
	return feature ~= nil and (feature.Locked ~= true or isAdmin == true)
end

return table.freeze(FeatureLocks)
