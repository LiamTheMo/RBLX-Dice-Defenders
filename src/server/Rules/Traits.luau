-- Trait Reroll (docs: the Trait NPC): spend Trait Crystals to roll a new trait onto an owned die. Pure, no yields.
-- The trait is stored on the die's profile entry (Dice[id].Trait); matches read it through Traits.Of.
local Dice = require(script.Parent.Parent.Config.Dice)
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))
local Economy = require(script.Parent.Economy)
local Upgrade = require(script.Parent.Upgrade)

local Traits = {}

local RARITIES, WEIGHTS = TraitDefs.Rarities, TraitDefs.Weights

-- The trait for roll values a (0..1: the rarity) and b (0..1: which of that rarity's traits).
function Traits.Pick(a: number, b: number)
	local total = 0
	for _, r in RARITIES do
		total += WEIGHTS[r]
	end
	local at, rarity = a * total, RARITIES[#RARITIES]
	for _, r in RARITIES do
		at -= WEIGHTS[r]
		if at < 0 then
			rarity = r
			break
		end
	end
	local pool = {}
	for _, trait in TraitDefs.List do
		if trait.Rarity == rarity then
			table.insert(pool, trait)
		end
	end
	local sum = 0 -- odds within the rarity (even for Common to Legendary, each trait's own Odds for Mythic / Secret)
	for _, trait in pool do
		sum += TraitDefs.Chance(trait)
	end
	local left = b * sum
	for _, trait in pool do
		left -= TraitDefs.Chance(trait)
		if left < 0 then
			return trait
		end
	end
	return pool[#pool]
end

Traits.Shape = Upgrade.Shape -- the die id: 1..8 bytes

-- Rerolls `id`'s trait. Returns (true, traitId) or (false, code): UnknownDie, NotOwned, NoCrystals, Overflow, BadAmount.
-- `rng` (a Random) is the caller's; a rejection changes nothing.
function Traits.Reroll(profile: any, id: any, rng: any): (boolean, string?)
	if type(id) ~= "string" or Dice.Types[id] == nil then
		return false, "UnknownDie"
	end
	local entry = if type(profile.Dice) == "table" then profile.Dice[id] else nil
	if type(entry) ~= "table" then
		return false, "NotOwned"
	end
	local ok, left = Economy.Sum(profile.TraitCrystals, -TraitDefs.Cost)
	if not ok then
		return false, if left == "Insufficient" then "NoCrystals" else left
	end
	local trait = Traits.Pick(rng:NextNumber(), rng:NextNumber())
	profile.TraitCrystals, entry.Trait = left, trait.Id
	profile.Stats.Rerolls = math.min(Economy.MAX, profile.Stats.Rerolls + 1)
	return true, trait.Id
end

-- Trait id of every owned die that has one.
function Traits.Of(profile: any): { [string]: string }
	local out = {}
	if type(profile.Dice) == "table" then
		for id, entry in profile.Dice do
			if type(entry) == "table" and TraitDefs.ById[entry.Trait] then
				out[id] = entry.Trait
			end
		end
	end
	return out
end

return Traits
