local Dice = require(script.Parent.Parent.Config.Dice)
local Economy = require(script.Parent.Economy)
local Rewards = require(script.Parent.Rewards)
local QuestConfig = require(script.Parent.Parent.Config.Quests)

local Tutorial = {}

Tutorial.RollCost = 100
Tutorial.TargetWave = 5
-- The gift is the "First Steps" quest (Finish the tutorial), claimed in the Quests menu like any other.
Tutorial.GiftQuest = "S1"
local gift = QuestConfig.ById[Tutorial.GiftQuest].Reward
Tutorial.GiftGems = gift.Gems
Tutorial.GiftGold = gift.Gold

local STARTERS = Dice.Deck
local STAGES = { Play = true, Choose = true, Gift = true, Done = true }

assert(#STARTERS == 5, "Tutorial needs five starters")

function Tutorial.Restore(stored, owned)
	if type(stored) ~= "table" then
		return nil
	end
	if STAGES[stored.Stage] then
		return { Stage = stored.Stage }
	end
	if stored.Stage ~= "Roll" then
		return nil
	end
	local rolls, seen = {}, {}
	if type(stored.Rolls) == "table" then
		for _, id in stored.Rolls do
			if #rolls >= #STARTERS - 1 then
				break
			end
			if type(id) == "string" and table.find(STARTERS, id) and owned[id] and not seen[id] then
				seen[id] = true
				table.insert(rolls, id)
			end
		end
	end
	return { Stage = "Roll", Rolls = rolls }
end

function Tutorial.Shape(action: any, dieId: any): boolean
	if type(dieId) ~= "string" then
		return false
	end
	return dieId == ""
		and (action == "Roll" or action == "RollAll" or action == "Skip" or action == "End" or action == "Continue")
end

function Tutorial.View(profile)
	local tutorial = profile.Tutorial
	if not tutorial or tutorial.Stage == "Done" then
		return nil
	end
	local rolls = if tutorial.Rolls then #tutorial.Rolls else #STARTERS
	return {
		Stage = tutorial.Stage,
		Rolls = rolls,
		RollCount = #STARTERS,
		RollCost = Tutorial.RollCost,
		Gems = (#STARTERS - rolls) * Tutorial.RollCost,
		TargetWave = Tutorial.TargetWave,
		GiftGems = Tutorial.GiftGems,
		GiftGold = Tutorial.GiftGold,
	}
end

function Tutorial.CanStart(profile): boolean
	return not profile.Tutorial or profile.Tutorial.Stage ~= "Roll"
end

function Tutorial.CanFinish(profile): boolean
	return profile.Tutorial ~= nil and profile.Tutorial.Stage == "Choose"
end

function Tutorial.ReachWave(profile, wavesCompleted: number): boolean
	if not profile.Tutorial or profile.Tutorial.Stage ~= "Play" or wavesCompleted < Tutorial.TargetWave then
		return false
	end
	profile.Tutorial.Stage = "Choose"
	return true
end

function Tutorial.Finish(profile): boolean
	if not Tutorial.CanFinish(profile) then
		return false
	end
	profile.Tutorial.Stage = if profile.Claimed[Tutorial.GiftQuest] then "Done" else "Gift"
	return true
end

-- Each draw spends one tutorial-only Gem credit; regular Gems and paid roll odds stay separate.
function Tutorial.Roll(profile, rng)
	local tutorial = profile.Tutorial
	if not tutorial or tutorial.Stage ~= "Roll" then
		return false, "WrongTutorialStep"
	end
	local available = {}
	for _, id in STARTERS do
		if not table.find(tutorial.Rolls, id) then
			table.insert(available, id)
		end
	end
	local id = available[rng:NextInteger(1, #available)]
	local isNew = profile.Dice[id] == nil
	local ok, code = Rewards.Apply(profile, { Dice = { [id] = 1 } })
	if not ok then
		return false, code
	end
	profile.Stats.Rolls = math.min(Economy.MAX, profile.Stats.Rolls + 1)
	table.insert(tutorial.Rolls, id)
	if #tutorial.Rolls == #STARTERS then
		profile.Deck = table.clone(tutorial.Rolls)
		profile.Tutorial = { Stage = "Play" }
	end
	return true, nil, { Pool = "Tutorial", Results = { { Id = id, Rarity = Dice.Types[id].rarity, New = isNew } } }
end

-- SKIP TUTORIAL (any step): the starters still missing are handed over and the deck set when it was not yet, so a skipper
-- still has a team. The First Steps quest stays claimable.
function Tutorial.Skip(profile)
	local tutorial = profile.Tutorial
	if not tutorial or tutorial.Stage == "Done" then
		return false, "WrongTutorialStep"
	end
	for _, id in STARTERS do
		if profile.Dice[id] == nil then
			local ok, code = Rewards.Apply(profile, { Dice = { [id] = 1 } })
			if not ok then
				return false, code
			end
		end
	end
	if tutorial.Stage == "Roll" then
		profile.Deck = table.clone(STARTERS)
	end
	profile.Tutorial = { Stage = "Done" }
	return true
end

-- ROLL MAX in the tutorial: every starter die still missing, drawn in one go (one merged result for the reveal).
function Tutorial.RollAll(profile, rng)
	local all
	while profile.Tutorial and profile.Tutorial.Stage == "Roll" do
		local ok, code, result = Tutorial.Roll(profile, rng)
		if not ok then
			return all ~= nil, if all then nil else code, all
		end
		if all then
			table.insert(all.Results, result.Results[1])
		else
			all = result
		end
	end
	if not all then
		return false, "WrongTutorialStep"
	end
	return true, nil, all
end

-- Called after any successful claim: taking the First Steps quest ends the tutorial.
function Tutorial.Claimed(profile, id: string): boolean
	if id ~= Tutorial.GiftQuest or not profile.Tutorial or profile.Tutorial.Stage ~= "Gift" then
		return false
	end
	profile.Tutorial.Stage = "Done"
	return true
end

return table.freeze(Tutorial)
