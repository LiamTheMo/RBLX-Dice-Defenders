-- What a player's progress has opened (Shared/UnlockDefs). Pure.
--   profile.Milestones[unlock id] = true: open for good, whatever its condition says (Keep). profile.LevelSeen = the level last celebrated,
--   marked through ClaimQuest (Rules/Claims, id "LEVELUP") when the client can show it, so leaving mid-run loses nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dice = require(script.Parent.Parent.Config.Dice)
local Progression = require(script.Parent.Parent.Config.Progression)
local UnlockDefs = require(ReplicatedStorage.Shared.UnlockDefs)

local Unlocks = {}

local function levelOf(profile): number
	return (Progression.Level(profile.Xp, Progression.Account))
end

local function met(profile, when): boolean
	if when.Runs then
		return profile.RunsPlayed >= when.Runs
	elseif when.Level then
		return levelOf(profile) >= when.Level
	elseif when.Stage then
		return profile.StagesCleared[when.Stage] == true
	elseif when.Crystals then
		return profile.TraitCrystals >= when.Crystals or profile.Stats.Rerolls > 0
	elseif when.Quest then
		return profile.Claimed[when.Quest] == true
	end
	for id in profile.Dice do
		if when.Rarity[Dice.Types[id].rarity] then
			return true
		end
	end
	return false
end

-- Has this player opened `id`?
function Unlocks.Open(profile: any, id: string): boolean
	return profile.Milestones[id] == true or met(profile, UnlockDefs.ById[id].When)
end

-- Before the first run a player starts no party of their own, but may join a friend's (Rules/Party.ACTIONS).
function Unlocks.MayParty(profile: any, action: string): boolean
	return Unlocks.Open(profile, "UCoop") or not (action == "Create" or action == "Invite" or action == "Search")
end

-- { [id] = true } of everything still locked (the menus show UnlockDefs Need on it).
function Unlocks.Locked(profile: any): { [string]: boolean }
	local locked = {}
	for _, u in UnlockDefs.List do
		if not Unlocks.Open(profile, u.Id) then
			locked[u.Id] = true
		end
	end
	return locked
end

-- Marks the level as celebrated ("LEVELUP"). Code: AlreadyClaimed (nothing new).
function Unlocks.See(profile: any): (boolean, string?)
	local level = levelOf(profile)
	if level <= profile.LevelSeen then
		return false, "AlreadyClaimed"
	end
	profile.LevelSeen = level
	return true
end

-- A save from before the locks (no LevelSeen): what it could already play stays open, and nothing old is celebrated.
function Unlocks.Keep(profile: any)
	profile.LevelSeen = levelOf(profile)
	if profile.RunsPlayed > 0 then -- Traits had no condition
		profile.Milestones.UTraits = true
	end
	if profile.StagesCleared.W1S2 then -- the raids opened with World 1 stage 3
		profile.Milestones.URaids, profile.Milestones.UCulling = true, true
	end
end

return Unlocks
