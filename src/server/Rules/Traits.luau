-- Trait Reroll (docs: the Trait NPC): spend Trait Crystals to roll a new trait onto an owned die. Pure, no yields.
-- The trait is stored on the die's profile entry (Dice[id].Trait); matches read it through Traits.Of.
local Dice = require(script.Parent.Parent.Config.Dice)
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))
local Economy = require(script.Parent.Economy)
local Upgrade = require(script.Parent.Upgrade)

local Traits = {}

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
	local trait = TraitDefs.Pick(rng:NextNumber(), rng:NextNumber())
	profile.TraitCrystals, entry.Trait = left, trait.Id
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
