-- What progress opens: one table for client and server. Rules/Unlocks decides whether a player has it (the server refuses a mode that is still
-- locked), the menus show Need on a locked one, and the level-up show and the XP bar name the next one. No show plays for an unlock (owner).
--   When = one of { Runs = n } (runs finished, won or lost) | { Level = n } (account level) | { Stage = "W1S2" } (cleared) | { Quest = "GF" }
--          (claimed) | { Crystals = n } (Trait Crystals held, or one already spent) | { Rarity = { [rarity] = true } } (a die owned)
--   Need = that condition in words, on the locked mode. Lock = the FeatureLocks key that must be open to everyone.
--   Quiet = a lock only: no "next" card. That is for a part of the game, not for one more raid or world (owner).
-- An unlock pays nothing: the content is the reward. Ids are saved flags (profile.Milestones): never reuse one. Art and colour: UnlockLooks.
local FeatureLocks = require(script.Parent.FeatureLocks)
local TitleDefs = require(script.Parent.TitleDefs)

local UnlockDefs = {}

local function unlock(id: string, name: string, need: string, when, lock: string?, quiet: boolean?)
	return table.freeze({
		Id = id,
		Name = name,
		Need = need,
		When = table.freeze(when),
		Lock = lock,
		Quiet = quiet,
	})
end

UnlockDefs.List = table.freeze({
	unlock("UCoop", "CO-OP", "FINISH YOUR FIRST RUN", { Runs = 1 }),
	unlock("UTraits", "TRAITS", "GET A TRAIT CRYSTAL", { Crystals = 1 }, "TraitReroll"),
	unlock(
		"UEvolve",
		"EVOLUTION",
		"GET A LEGENDARY DIE",
		{ Rarity = { Legendary = true, Mythic = true, Exclusive = true, Secret = true } }
	),
	unlock("URaids", "RAIDS", "REACH LEVEL 5", { Level = 5 }, "Raids"),
	unlock("UGuide2", "GUIDEBOOK II", "FINISH THE GUIDEBOOK", { Quest = "GF" }),
	unlock("URanger", "RANGER", "CLEAR RIFT DUNGEON", { Stage = "W1S6" }, "Ranger"),
	unlock("UChallenges", "CHALLENGES", "CLEAR RIFT DUNGEON", { Stage = "W1S6" }, "Challenges"),
	unlock("UInfinite", "INFINITE", "CLEAR RIFT DUNGEON", { Stage = "W1S6" }),
	unlock("UCulling", "THE CULLING", "REACH LEVEL 10", { Level = 10 }, "Raids", true),
	unlock("UTrading", "TRADING", "REACH LEVEL 10", { Level = 10 }, "Trading"),
})

local ById = {}
for _, u in UnlockDefs.List do
	ById[u.Id] = u
end
UnlockDefs.ById = table.freeze(ById)

-- How the lobby celebrates a new level (Meta.Level against LevelSeen) after `runs` finished runs. Kept small on purpose: a first run used to
-- end in half a minute of shows.
--   Level = "Line" (one line of text) | "Show" (full screen: only a level that earns a title) | nil; Title = that title's name
UnlockDefs.FirstShowRun = 2 -- *tune*
function UnlockDefs.Celebrate(meta: any, runs: number): { Level: string?, Title: string? }
	local from, to = meta.LevelSeen or math.huge, meta.Level or 1
	local out = { Level = nil :: string?, Title = nil :: string? }
	if to > from then
		for _, t in TitleDefs.List do
			if t.stat == "Level" and t.goal > from and t.goal <= to then
				out.Title = t.text
			end
		end
		out.Level = if out.Title and runs >= UnlockDefs.FirstShowRun then "Show" else "Line"
	end
	return out
end

-- What this player must do to open `id` (Meta.Locked from Rules/Unlocks), nil once it is open or before the first Meta.
function UnlockDefs.Need(meta: any, id: string?): string?
	local locked = meta and meta.Locked
	return if id and type(locked) == "table" and locked[id] then ById[id].Need else nil
end

-- What the levels after `level` bring next: { Level, Unlock = id } or { Level, Title = title id }, nil when nothing is left.
-- locked = Meta.Locked: an older player may own an unlock before its level.
function UnlockDefs.Next(level: number, locked: any?): { Level: number, Unlock: string?, Title: string? }?
	local best = nil
	local function offer(at: number, unlockId: string?, title: string?)
		if at > level and (best == nil or at < best.Level) then
			best = { Level = at, Unlock = unlockId, Title = title }
		end
	end
	for _, u in UnlockDefs.List do -- first: new content goes before a title of the same level
		local open = u.Lock == nil or FeatureLocks.CanAccess(u.Lock, false) -- never announce what players cannot have yet
		if open and not u.Quiet and (locked == nil or locked[u.Id]) then
			offer(u.When.Level or 0, u.Id)
		end
	end
	for _, t in TitleDefs.List do
		offer(if t.stat == "Level" then t.goal else 0, nil, t.id)
	end
	return best
end

return table.freeze(UnlockDefs)
