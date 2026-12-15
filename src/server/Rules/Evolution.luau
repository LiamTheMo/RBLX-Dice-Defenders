-- Dice evolution (docs/MOVESET_FRAMEWORK.md "Evolution implementation"): a Legendary, Mythic or Secret die at its top level spends
-- World materials for stage 1, and for stage 2 where PipTiers.SecondEvo lists it. The stage lives in profile.Dice[id].Evo (0 / nil =
-- none). Pure, no yields; the EvolveDie remote and the Balance.Evolution.Enabled switch live in Services/MatchService.
-- Codes: UnknownDie, NotOwned, BadAmount (a corrupt entry), NotEvolvable (wrong rarity), MaxEvolution, LevelTooLow, NoMaterials.
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Progression = require(script.Parent.Parent.Config.Progression)
local Stages = require(script.Parent.Parent.Config.Stages)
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

-- { Tier, Amount } the next stage costs (stage 1 or 2), or nil when the die cannot reach it.
function Evolution.Cost(id: any, stage: number)
	if stage < 1 or stage > Evolution.MaxStage(id) then
		return nil
	end
	return Balance.Evolution.Cost[Dice.Types[id].rarity][stage]
end

-- Materials of `tier` the profile holds, per world: { Dice Kingdom id, count, Frost Peaks id, count }.
local function held(items: any, tier: number): (string, number, string, number)
	local a, b = Stages.Material[1][tier], Stages.Material[2][tier]
	local function have(id: string): number
		local n = if type(items) == "table" then items[id] else nil
		return if Validate.IsInt(n, 1, Economy.MAX) then n else 0
	end
	return a, have(a), b, have(b)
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
	if entry.Level < Progression.MaxLevel(Dice.Types[id].rarity) then
		return false, "LevelTooLow"
	end
	local cost = Evolution.Cost(id, stage)
	local dk, dkHave, fp, fpHave = held(profile.Items, cost.Tier)
	if dkHave + fpHave < cost.Amount then
		return false, "NoMaterials"
	end
	local fromDk = math.min(dkHave, cost.Amount)
	local fromFp = cost.Amount - fromDk
	profile.Items[dk] = if dkHave - fromDk > 0 then dkHave - fromDk else nil
	profile.Items[fp] = if fpHave - fromFp > 0 then fpHave - fromFp else nil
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
