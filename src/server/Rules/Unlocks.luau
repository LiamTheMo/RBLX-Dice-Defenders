-- What a player's progress has opened (Shared/UnlockDefs). Pure.
--   profile.Milestones[unlock id] = true once its show was seen; an unlock seen once stays open. profile.LevelSeen = the level last celebrated.
-- Both are marked through ClaimQuest (Rules/Claims, ids "LEVELUP" and "UNLOCKS") when the client can show the celebration, so leaving
-- mid-run loses nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dice = require(script.Parent.Parent.Config.Dice)
local FeatureLocks = require(ReplicatedStorage.Shared.FeatureLocks)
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

-- The ids this player has opened and not seen celebrated, in list order.
function Unlocks.Due(profile: any): { string }
	local due = {}
	for _, u in UnlockDefs.List do
		if
			not u.Quiet
			and profile.Milestones[u.Id] ~= true
			and (u.Lock == nil or FeatureLocks.CanAccess(u.Lock, false))
			and met(profile, u.When)
		then
			table.insert(due, u.Id)
		end
	end
	return due
end

-- Marks the level ("LEVELUP") or every unlock due ("UNLOCKS") as seen. Code: AlreadyClaimed (nothing new).
function Unlocks.See(profile: any, what: string): (boolean, string?)
	if what == "LEVELUP" then
		local level = levelOf(profile)
		if level <= profile.LevelSeen then
			return false, "AlreadyClaimed"
		end
		profile.LevelSeen = level
		return true
	end
	local due = Unlocks.Due(profile)
	for _, id in due do
		profile.Milestones[id] = true
	end
	return #due > 0, if #due > 0 then nil else "AlreadyClaimed"
end

-- A save from before the locks (no LevelSeen): what it could already play stays open, and nothing old is celebrated.
function Unlocks.Keep(profile: any)
	profile.LevelSeen = levelOf(profile)
	for _, id in Unlocks.Due(profile) do
		profile.Milestones[id] = true
	end
	if profile.RunsPlayed > 0 then -- Traits had no condition
		profile.Milestones.UTraits = true
	end
	if profile.StagesCleared.W1S2 then -- the raids opened with World 1 stage 3
		profile.Milestones.URaids, profile.Milestones.UCulling = true, true
	end
end

return Unlocks
