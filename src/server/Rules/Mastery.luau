-- Die masteries (Shared/DieMastery, docs/REVAMP_PLAN.md section 8): a die at its rarity's top level spends spare copies for a
-- permanent mastery level, stored as profile.Dice[id].Mas (nil = 0). Pure, no yields. The RaiseMastery remote and the
-- Balance.Masteries.Enabled switch live in Services/MatchService; with the switch off no perk applies anywhere.
-- Codes: UnknownDie, NotOwned, BadAmount (a corrupt entry), LevelTooLow (die below its top level), MaxMastery, Insufficient.
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Progression = require(script.Parent.Parent.Config.Progression)
local DieMastery = require(game:GetService("ReplicatedStorage").Shared.DieMastery)
local Economy = require(script.Parent.Economy)
local Validate = require(script.Parent.Validate)

local Mastery = {}

-- True for a string of 1..8 bytes (the same rule as Upgrade.Shape). Untrusted input.
function Mastery.Shape(id: any): boolean
	return type(id) == "string" and #id >= 1 and #id <= 8
end

-- Raises `id` one mastery level. A rejection changes nothing; success is one write (copies, then the level).
function Mastery.Raise(profile: any, id: any): (boolean, string?)
	if type(id) ~= "string" or Dice.Types[id] == nil then
		return false, "UnknownDie"
	end
	local entry = if type(profile.Dice) == "table" then profile.Dice[id] else nil
	if entry == nil then
		return false, "NotOwned"
	end
	local rarity = Dice.Types[id].rarity
	if
		type(entry) ~= "table"
		or getmetatable(entry) ~= nil
		or table.isfrozen(entry)
		or not Validate.IsInt(entry.Level, 1, Progression.DieLevel.Max)
		or not Validate.IsInt(entry.Copies, 0, Economy.MAX)
		or not (entry.Mas == nil or Validate.IsInt(entry.Mas, 0, DieMastery.Max(rarity)))
	then
		return false, "BadAmount"
	end
	if entry.Level < Progression.MaxLevel(rarity) then
		return false, "LevelTooLow"
	end
	local nextLevel = (entry.Mas or 0) + 1
	local cost = DieMastery.Cost(rarity, nextLevel)
	if cost == nil then
		return false, "MaxMastery"
	end
	local ok, copies = Economy.Sum(entry.Copies, -cost)
	if not ok then
		return false, copies
	end
	entry.Copies, entry.Mas = copies, nextLevel
	return true, nil
end

-- Walks the owned dice's valid mastery levels: fn(id, rarity, level).
local function each(profile: any, fn: (string, string, number) -> ())
	local owned = profile.Dice
	if type(owned) ~= "table" then
		return
	end
	for id, entry in owned do
		local cfg = if type(id) == "string" then Dice.Types[id] else nil
		if cfg and type(entry) == "table" and Validate.IsInt(entry.Mas, 1, DieMastery.Max(cfg.rarity)) then
			fn(id, cfg.rarity, entry.Mas)
		end
	end
end

-- Hit-damage fraction by die type id ({[id] = 0.04}) for the match seat; empty while the switch is off.
function Mastery.DamageBy(profile: any, cfg: any?): { [string]: number }
	local out = {}
	if (cfg or Balance.Masteries).Enabled == true then
		each(profile, function(id, rarity, level)
			out[id] = DieMastery.Perk(rarity, level).Dmg
		end)
	end
	return out
end

-- Account crit damage percent from every die's mastery (summed, like Upgrade.CritBonus); 0 while the switch is off.
function Mastery.CritBonus(profile: any, cfg: any?): number
	local total = 0
	if (cfg or Balance.Masteries).Enabled == true then
		each(profile, function(_, rarity, level)
			total += DieMastery.Perk(rarity, level).Crit
		end)
	end
	return total
end

-- Mastery level of every die that has one by id (display and refund; ignores the switch).
function Mastery.Levels(profile: any): { [string]: number }
	local out = {}
	each(profile, function(id, _, level)
		out[id] = level
	end)
	return out
end

return Mastery
