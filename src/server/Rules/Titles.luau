-- Player titles (Shared/TitleDefs): which ones a profile has earned and the EquipTitle rule. Pure: earned titles are
-- DERIVED from the profile's stats every time, so they never need granting or migrating; only the equipped id is stored.
local Dice = require(script.Parent.Parent.Config.Dice)
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)

local Titles = {}

Titles.Shape = TitleDefs.Shape

-- The stat values TitleDefs reads. `level` is the account level (Progression.Level of profile.Xp).
function Titles.Stats(profile, level: number)
	local owned, rarities = 0, {}
	for id, die in Dice.Types do
		if profile.Dice[id] ~= nil then
			owned += 1
			rarities[die.rarity] = 1
		end
	end
	return {
		Level = level,
		RunsPlayed = profile.RunsPlayed,
		BestWave = profile.BestWave,
		DuelWins = profile.Rating.Wins,
		Kills = profile.Stats.Kills,
		PlaySeconds = profile.PlaySeconds,
		DiceOwned = owned,
		Rolls = profile.Stats.Rolls,
		TrialCleared = if profile.TrialCleared then 1 else 0,
		GuideDone = if profile.Claimed.GF then 1 else 0,
		Legendary = rarities.Legendary or 0,
		Mythic = rarities.Mythic or 0,
		Exclusive = rarities.Exclusive or 0,
		Secret = rarities.Secret or 0,
	}
end

-- { [titleId] = true } for every title whose stat reached its goal, plus the ones a quest granted (`granted` = profile.Titles.Granted).
function Titles.Earned(stats, granted: { [string]: boolean }?, userId: number?)
	local earned = {}
	for _, t in TitleDefs.List do
		if
			(t.id == "OWNER" and userId == 855002824)
			or (t.id ~= "OWNER" and ((stats[t.stat] or 0) >= t.goal or (granted ~= nil and granted[t.id] == true)))
		then
			earned[t.id] = true
		end
	end
	return earned
end

-- The equipped id if it is still earned, else "" (an admin edit can lower a stat).
function Titles.Equipped(profile, level: number, userId: number?): string
	local id = TitleDefs.clean(profile.Titles.Equipped)
	return if id ~= "" and Titles.Earned(Titles.Stats(profile, level), profile.Titles.Granted, userId)[id]
		then id
		else ""
end

-- Equip `id` ("" = take it off). Codes: UnknownTitle, Locked.
function Titles.Equip(profile, id: any, level: number, userId: number?): (boolean, string?)
	if id == "" then
		profile.Titles.Equipped = ""
		return true
	end
	if TitleDefs.clean(id) == "" then
		return false, "UnknownTitle"
	end
	if not Titles.Earned(Titles.Stats(profile, level), profile.Titles.Granted, userId)[id] then
		return false, "Locked"
	end
	profile.Titles.Equipped = id
	return true
end

-- Lobby Meta payload: { Equipped = id or "", Earned = { [id] = true }, Stats = the numbers behind them (progress bars) }.
function Titles.View(profile, level: number, userId: number?)
	local stats = Titles.Stats(profile, level)
	local earned = Titles.Earned(stats, profile.Titles.Granted, userId)
	local equipped = TitleDefs.clean(profile.Titles.Equipped)
	return { Equipped = if earned[equipped] then equipped else "", Earned = earned, Stats = stats }
end

return Titles
