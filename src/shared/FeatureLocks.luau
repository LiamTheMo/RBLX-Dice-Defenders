-- Feature availability: set Locked = true while a feature is restricted to admins, or OpensAt = an epoch second at which it opens by itself.
-- The server must check CanAccess at every entry point; client snapshots are display hints only.
local FeatureLocks = {}

-- The full release: Wednesday 2026-12-30 17:00 at UTC-6. One fixed moment for everyone (also the lobby pedestal's countdown).
FeatureLocks.ReleaseAt = 1798671600

FeatureLocks.Definitions = table.freeze({
	World2 = table.freeze({ Locked = false }), -- Infinite Rooms is available after clearing World 1.
	World3 = table.freeze({ Locked = false }), -- Spiral Town is available after clearing World 2.
	World4 = table.freeze({ Locked = false }), -- Cursed School, the EVENT world: open to everyone, no world to clear first (Locked = true ends the event)
	TraitReroll = table.freeze({ Locked = false }),
	Challenges = table.freeze({ Locked = false }), -- Half-hourly / Daily / Weekly challenges
	Raids = table.freeze({ Locked = false }), -- the Raids (Shibuya, The Culling)
	Ranger = table.freeze({ Locked = false }), -- Ranger levels (die relics for evolutions)
	Trading = table.freeze({ OpensAt = FeatureLocks.ReleaseAt }), -- cards and trading (Shared/TradeRules). While locked a Shiny look goes straight onto the die, as before
	EventUruk = table.freeze({ OpensAt = FeatureLocks.ReleaseAt }), -- ODYSSEY and Legends of Uruk (docs/EVENT_URUK.md): the mode, its banner and its dice. Players see it as COMING SOON
})

function FeatureLocks.IsLocked(name: string): boolean -- for players; read it when it is needed, never once at load
	local feature: any = FeatureLocks.Definitions[name]
	return feature == nil or feature.Locked == true or os.time() < (feature.OpensAt or 0)
end

function FeatureLocks.CanAccess(name: string, isAdmin: boolean): boolean
	return FeatureLocks.Definitions[name] ~= nil and (isAdmin == true or not FeatureLocks.IsLocked(name))
end

return table.freeze(FeatureLocks)
