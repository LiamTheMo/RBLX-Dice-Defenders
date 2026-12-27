-- Raid rules (Config/Raids), for one or two players, played any time. Pure, no yields. The raid, its modifier fields and its pay come from the
-- config only: the client sends just an index. State lives in profile.Challenges (Rules/Challenges sanitises and prunes it):
-- "R_<raid id>" = this raid stage was cleared (kept for good; it opens the next one).
local Balance = require(script.Parent.Parent.Config.Balance)
local Config = require(script.Parent.Parent.Config.Raids)
local Stages = require(script.Parent.Parent.Config.Stages)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)
local UnlockDefs = require(game:GetService("ReplicatedStorage").Shared.UnlockDefs)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local Burn = require(script.Parent.Burn)
local RaidFight = require(script.Parent.RaidFight)
local Rewards = require(script.Parent.Rewards)
local Unlocks = require(script.Parent.Unlocks)
local Validate = require(script.Parent.Validate)

local Raids = {}

local function keyOf(raid): string
	return `R_{raid.Id}`
end

-- The index a client may ask for.
function Raids.Shape(index: any): boolean
	return Validate.IsInt(index, 1, #Config.List)
end

-- The Rewards bundle of a reward entry: { Items = { [id] = n }, TraitCrystals?, RaidTokens?, Gems? } (a fresh table: the caller may add to it).
function Raids.Bundle(reward: any)
	return {
		Gems = reward.Gems,
		TraitCrystals = reward.TraitCrystals,
		RaidTokens = reward.RaidTokens,
		Items = if reward.Items then table.clone(reward.Items) else nil,
	}
end

-- The raid of `index`: { Raid = true, Index, Id, Name, Desc, World, Map, Stage, Modifier (Match fields), Boss (variant) } or nil.
function Raids.Find(index: any)
	local raid = if Raids.Shape(index) then Config.List[index] else nil
	if raid == nil then
		return nil
	end
	return {
		Raid = true,
		Index = index,
		Id = raid.Id,
		Name = raid.Name,
		Level = raid.Level,
		Desc = raid.Desc,
		World = raid.World,
		Map = raid.Map,
		Stage = raid.Stage,
		Modifier = raid.Modifier,
		Boss = raid.Modifier.BossVariant,
	}
end

-- True for the cleared key of a raid that exists (the Challenges prune keeps it).
function Raids.IsKey(key: string): boolean
	for _, raid in Config.List do
		if key == keyOf(raid) then
			return true
		end
	end
	return false
end

-- Needs the raid unlocked (its Unlock, Shared/UnlockDefs) and the raid stage before it cleared.
function Raids.Locked(profile: any, index: number): boolean
	local raid = Config.List[index]
	return raid == nil
		or not Unlocks.Open(profile, raid.Unlock)
		or (raid.Level > 1 and (profile.Challenges or {})[keyOf(Config.List[index - 1])] ~= true)
end

-- Pays one clear of the raid, the same every time, and rolls each raid die once with `rng`. Returns (true, bundle paid) or (false, code); codes BadKey or a Rewards.Apply code. A refusal changes nothing.
function Raids.Claim(profile: any, index: any, rng: any): (boolean, any)
	local raid = if Raids.Shape(index) then Config.List[index] else nil
	if raid == nil or type(profile.Challenges) ~= "table" then
		return false, "BadKey"
	end
	local bundle: any = Raids.Bundle(raid.Pay)
	for _, d in raid.Dice do
		if rng:NextNumber() < d.Chance then
			bundle.Dice = bundle.Dice or {}
			bundle.Dice[d.Id] = 1
		end
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	profile.Challenges[keyOf(raid)] = true
	return true, bundle
end

-- Meta.Raids for the Play menu, one row per raid stage: { Locked, Need? (what unlocks it), Index, Group, Level, Of, Name, Desc, Boss, BossName, Portrait, Done, Rewards (Rewards.Lines of its pay),
-- Dice = { { Id, Chance } } (the raid dice a clear may drop) }.
-- Everything comes from the config and the profile.
function Raids.View(profile: any)
	local done = if type(profile.Challenges) == "table" then profile.Challenges else {}
	local rows = {}
	for index, raid in Config.List do
		local boss = raid.Modifier.BossVariant
		local names = {}
		for _, part in raid.Modifier.Fight.Bosses or { { Variant = boss } } do
			table.insert(names, Bosses.Info[part.Variant].Name)
		end
		rows[index] = {
			Locked = Raids.Locked(profile, index),
			Need = if Unlocks.Open(profile, raid.Unlock) then nil else UnlockDefs.ById[raid.Unlock].Need,
			Index = index,
			Id = raid.Id,
			Group = raid.Group,
			Level = raid.Level,
			Of = raid.Of,
			Name = raid.Name,
			Desc = raid.Desc,
			Boss = boss,
			BossName = table.concat(names, ", "),
			Portrait = Bosses.Info[boss].Portrait, -- the client's BossPortraitSprites key
			Done = done[keyOf(raid)] == true,
			Rewards = Rewards.Lines(Raids.Bundle(raid.Pay)),
			Dice = raid.Dice,
		}
	end
	return rows
end

-- Config guard (used by the spec and a sanity assert): known boss variant, sane multipliers, valid bundles, real stage.
function Raids.ValidConfig(): boolean
	for _, raid in Config.List do
		local m = raid.Modifier
		local ok = type(m) == "table"
			and Bosses.IsVariant(m.BossVariant)
			and Worlds.Valid(raid.World)
			and Worlds.LayoutOf(raid.Map) == raid.Map
			and Stages.Valid(raid.World, raid.Stage)
			and (m.Burn == nil or Burn.Valid(m.Burn))
			and (m.Fight == nil or RaidFight.Valid(m.Fight))
			and Rewards.Valid(Raids.Bundle(raid.Pay))
		for _, d in raid.Dice do
			ok = ok and table.find(Balance.RaidDice, d.Id) ~= nil and d.Chance > 0 and d.Chance <= 1
		end
		for _, field in { "HpMul", "BossHpMul" } do
			ok = ok and (m[field] == nil or (type(m[field]) == "number" and m[field] >= 1 and m[field] <= 10))
		end
		ok = ok and (m.Lives == nil or Validate.IsInt(m.Lives, 1, 10))
		if not ok then
			return false
		end
	end
	return true
end

return Raids
