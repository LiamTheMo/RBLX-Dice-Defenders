-- Feature availability: set Locked = true while a feature is restricted to admins.
-- The server must check CanAccess at every entry point; client snapshots are display hints only.
local FeatureLocks = {}

FeatureLocks.Definitions = table.freeze({
	World2 = table.freeze({ Locked = true }), -- COMING SOON: admins only until the world ships (set Locked = false)
	World3 = table.freeze({ Locked = true }), -- COMING SOON
	World4 = table.freeze({ Locked = true }), -- Cursed City, the EVENT world: admins only until the event opens (set Locked = false)
	TraitReroll = table.freeze({ Locked = false }),
})

function FeatureLocks.CanAccess(name: string, isAdmin: boolean): boolean
	local feature = FeatureLocks.Definitions[name]
	return feature ~= nil and (feature.Locked ~= true or isAdmin == true)
end

return table.freeze(FeatureLocks)
