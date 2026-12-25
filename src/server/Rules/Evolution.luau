-- Dice evolution (docs/MOVESET_FRAMEWORK.md "Evolution implementation"): a Legendary, Mythic or Secret die of any level spends
-- its Config/EvoMats recipe (essence stones, its relic) for stage 1, and for stage 2 where PipTiers.SecondEvo lists it. The stage lives in profile.Dice[id].Evo (0 / nil =
-- none). Each stage also costs Gold (EvoMats.Gold; code NoGold). Pure, no yields; the EvolveDie remote and the Balance.Evolution.Enabled switch live in Services/MatchService.
-- Codes: UnknownDie, NotOwned, BadAmount (a corrupt entry), NotEvolvable (wrong rarity), MaxEvolution, NoMaterials.
local Dice = require(script.Parent.Parent.Config.Dice)
local Progression = require(script.Parent.Parent.Config.Progression)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
local Economy = require(script.Parent.Economy)
local Validate = require(script.Parent.Validate)

local Evolution = {}

-- True for a string of 1..8 bytes (the same rule as Upgrade.Shape). Untrusted input.
function Evolution.Shape(id: any): boolean
	return type(id) == "string" and #id >= 1 and #id <= 8
end

-- The most stages `id` can reach: 0 (Common, Rare, Epic, unknown), 1, or 2.
function Evolution.MaxStage(id: any): number
	local cfg = if type(id) == "string" then Dice.Types[id] else nil
	if cfg == nil or not PipTiers.EvoRarities[cfg.rarity] then
		return 0
	end
	return if PipTiers.SecondEvo[id] then 2 else 1
end

-- { { Id, Amount } } the next stage costs (stage 1 or 2), or nil when the die cannot reach it.
function Evolution.Cost(id: any, stage: number)
	if stage < 1 or stage > Evolution.MaxStage(id) then
		return nil
	end
	return EvoMats.Cost(id, Dice.Types[id].rarity, stage)
end

-- Raid Tokens are a balance of the profile itself, every other line an item.
local function purse(profile: any, id: string): any
	return if id == "RaidTokens" then profile else profile.Items
end

local function have(items: any, id: string): number
	local n = if type(items) == "table" then items[id] else nil
	return if Validate.IsInt(n, 1, Economy.MAX) then n else 0
end

-- Evolves `id` one stage. A rejection changes nothing; success is one write (materials, then the stage).
function Evolution.Evolve(profile: any, id: any): (boolean, string?)
	if type(id) ~= "string" or Dice.Types[id] == nil then
		return false, "UnknownDie"
	end
	local entry = if type(profile.Dice) == "table" then profile.Dice[id] else nil
	if entry == nil then
		return false, "NotOwned"
	end
	local max = Evolution.MaxStage(id)
	if max == 0 then
		return false, "NotEvolvable"
	end
	if
		type(entry) ~= "table"
		or getmetatable(entry) ~= nil
		or table.isfrozen(entry)
		or not Validate.IsInt(entry.Level, 1, Progression.DieLevel.Max)
		or not (entry.Evo == nil or Validate.IsInt(entry.Evo, 0, 2))
		or type(profile.Items) ~= "table"
	then
		return false, "BadAmount"
	end
	local stage = (entry.Evo or 0) + 1
	if stage > max then
		return false, "MaxEvolution"
	end
	local cost = Evolution.Cost(id, stage)
	for _, line in cost do
		if have(purse(profile, line.Id), line.Id) < line.Amount then
			return false, "NoMaterials" -- nothing is spent unless every line is held
		end
	end
	local paid, gold = Economy.Sum(profile.Gold, -EvoMats.Gold[Dice.Types[id].rarity][stage])
	if not paid then
		return false, if gold == "Insufficient" then "NoGold" else gold
	end
	profile.Gold = gold
	for _, line in cost do
		local from = purse(profile, line.Id)
		local left = have(from, line.Id) - line.Amount
		from[line.Id] = if left > 0 then left elseif from == profile then 0 else nil
	end
	entry.Evo = stage
	return true, nil
end

-- Evolution stage of every evolved die by type id (a match reads it once at the start; a Duel does not use it).
function Evolution.Stages(profile: any): { [string]: number }
	local out = {}
	local owned = profile.Dice
	if type(owned) == "table" then
		for id, entry in owned do
			if type(entry) == "table" and Validate.IsInt(entry.Evo, 1, Evolution.MaxStage(id)) then
				out[id] = entry.Evo
			end
		end
	end
	return out
end

return Evolution
