-- Weekly Co-op raid rules (Config/Raids). Pure, no yields. The raid, its modifier fields and its pay come from the config only: the client
-- sends just an index. State lives in profile.Challenges (Rules/Challenges sanitises and prunes it): "A<day>_<n>" = attempt n of the UTC
-- day was used (n = 1..AttemptsPerDay), "R<week>" = this week's first clear was paid (week = Monday-start UTC week).
local Config = require(script.Parent.Parent.Config.Raids)
local Stages = require(script.Parent.Parent.Config.Stages)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)

local Raids = {}

local DAY = 86400
local GRACE = 3600 -- a run that began in a week may still be cleared this long after it closed
local LIMIT = 2 ^ 31

local function wholeTime(time: any): boolean
	return Validate.IsInt(time, 0, 2 ^ 40)
end

-- Unix day 0 was a Thursday, so a Monday-start week index is (day + 3) // 7 and week w opens on day 7w - 3.
function Raids.Week(now: number): number
	return (now // DAY + 3) // 7
end

local function weekEnd(week: number): number
	return ((week + 1) * 7 - 3) * DAY
end

-- The index a client may ask for.
function Raids.Shape(index: any): boolean
	return Validate.IsInt(index, 1, #Config.List)
end

-- The Rewards bundle of a reward entry: { Mats = { [tier] = n }, TraitCrystals?, Gems? } -> World 1 materials in Items.
function Raids.Bundle(reward: any)
	local bundle = { Gems = reward.Gems, TraitCrystals = reward.TraitCrystals }
	if reward.Mats then
		bundle.Items = {}
		for tier, n in reward.Mats do
			bundle.Items[Stages.Material[1][tier]] = n
		end
	end
	return bundle
end

-- The raid of `index` at `now`: { Index, Id, Name, Desc, Stage, Modifier (Match fields), Boss (variant), Week, WeekEndsAt } or nil.
function Raids.Find(index: any, now: any)
	local raid = if Raids.Shape(index) then Config.List[index] else nil
	if raid == nil or not wholeTime(now) then
		return nil
	end
	local week = Raids.Week(now)
	return {
		Index = index,
		Id = raid.Id,
		Name = raid.Name,
		Desc = raid.Desc,
		Stage = raid.Stage,
		Modifier = raid.Modifier,
		Boss = raid.Modifier.BossVariant,
		Week = week,
		WeekEndsAt = weekEnd(week),
	}
end

-- When the stored key ends (for the Challenges prune), or nil when it is not a well-formed raid key.
function Raids.KeyEnd(key: string): number?
	local week = string.match(key, "^R(%d+)$")
	if week then
		local n = tonumber(week) :: number
		return if n < LIMIT / 7 then weekEnd(n) else nil
	end
	local day, slot = string.match(key, "^A(%d+)_(%d+)$")
	local d, n = tonumber(day), tonumber(slot)
	if d and n and d < LIMIT / 7 and n >= 1 and n <= Config.AttemptsPerDay then
		return (d + 1) * DAY
	end
	return nil
end

function Raids.AttemptsLeft(profile: any, now: number): number
	local done = if type(profile.Challenges) == "table" then profile.Challenges else {}
	local left = 0
	for n = 1, Config.AttemptsPerDay do
		if done[`A{now // DAY}_{n}`] ~= true then
			left += 1
		end
	end
	return left
end

-- Uses one of today's attempts. False (nothing changed) when none is left or the profile is corrupt.
function Raids.Spend(profile: any, now: any): boolean
	if type(profile.Challenges) ~= "table" or not wholeTime(now) then
		return false
	end
	for n = 1, Config.AttemptsPerDay do
		local key = `A{now // DAY}_{n}`
		if profile.Challenges[key] ~= true then
			profile.Challenges[key] = true
			return true
		end
	end
	return false
end

-- Needs the raid's stage open (every earlier stage of World 1 cleared).
function Raids.Locked(profile: any, index: number): boolean
	local raid = Config.List[index]
	return raid == nil or not Stages.Open(profile.StagesCleared, 1, raid.Stage)
end

-- Pays one clear of the raid that began in `week`: the first clear of that week pays First, every later one Repeat (one attempt each).
-- Returns (true, bundle paid, first) or (false, code); codes BadKey, Expired, or a Rewards.Apply code. A refusal changes nothing.
function Raids.Claim(profile: any, index: any, week: any, now: any): (boolean, any, boolean?)
	local raid = if Raids.Shape(index) then Config.List[index] else nil
	if
		raid == nil
		or type(profile.Challenges) ~= "table"
		or not wholeTime(now)
		or not Validate.IsInt(week, 0, LIMIT / 7)
	then
		return false, "BadKey"
	end
	if now >= weekEnd(week) + GRACE then
		return false, "Expired"
	end
	local key = `R{week}`
	local first = profile.Challenges[key] ~= true
	local bundle = Raids.Bundle(if first then raid.First else raid.Repeat)
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	profile.Challenges[key] = true
	return true, bundle, first
end

-- Meta.Raid for the Play menu: { Locked, Index, Name, Desc, Boss, BossName, Portrait, Attempts, MaxAttempts, FirstDone, Rewards (Rewards.Lines of the next pay),
-- DayEndsAt, WeekEndsAt }. Everything comes from the config and the profile.
function Raids.View(profile: any, now: number, index: number)
	local e = Raids.Find(index, now)
	if e == nil then
		return nil
	end
	local raid = Config.List[index]
	local done = if type(profile.Challenges) == "table" then profile.Challenges else {}
	local firstDone = done[`R{e.Week}`] == true
	return {
		Locked = Raids.Locked(profile, index),
		Index = index,
		Name = e.Name,
		Desc = e.Desc,
		Boss = e.Boss,
		BossName = Bosses.Info[e.Boss].Name,
		Portrait = Bosses.Info[e.Boss].Portrait, -- the client's BossPortraitSprites key
		Attempts = Raids.AttemptsLeft(profile, now),
		MaxAttempts = Config.AttemptsPerDay,
		FirstDone = firstDone,
		Rewards = Rewards.Lines(Raids.Bundle(if firstDone then raid.Repeat else raid.First)),
		DayEndsAt = (now // DAY + 1) * DAY,
		WeekEndsAt = e.WeekEndsAt,
	}
end

-- Config guard (used by the spec and a sanity assert): known boss variant, sane multipliers, valid bundles, real stage.
function Raids.ValidConfig(): boolean
	if not Validate.IsInt(Config.AttemptsPerDay, 1, 10) then
		return false
	end
	for _, raid in Config.List do
		local m = raid.Modifier
		local ok = type(m) == "table"
			and Bosses.IsVariant(m.BossVariant)
			and Stages.Valid(1, raid.Stage)
			and Rewards.Valid(Raids.Bundle(raid.First))
			and Rewards.Valid(Raids.Bundle(raid.Repeat))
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
