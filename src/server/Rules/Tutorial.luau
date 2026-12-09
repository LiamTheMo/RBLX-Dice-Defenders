local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Economy = require(script.Parent.Economy)
local QuestConfig = require(script.Parent.Parent.Config.Quests)
local Rewards = require(script.Parent.Rewards)
local Progression = require(script.Parent.Parent.Config.Progression)
local Roll = require(script.Parent.Roll)
local RollConfig = require(script.Parent.Parent.Config.Roll)

-- The new-player guide, one line of stages (profile.Tutorial = { Stage, Rolls? }; the table stays as { Stage = "Done" }):
--   Roll   ROLL MAX with free tutorial Gems: five different dice (the first draw is Rare or better), the deck set from them
--   Run    the guided first run (Match.Guide): summon, merge, hold the line; unlosable, ends after a few waves with a payout
--   Quest  claim the First Steps quest (its Gems pay for the next roll)
--   Spend  one real roll with those Gems
--   Bag    the Bag: look at one of the equipped dice
--   Upgrade  level one die up (a spare copy and the Gold are handed over for it)
--   Again  a normal Solo run with an easier opening and a goal wave; reaching it pays the bonus chest and ends the guide
--   Done
local Tutorial = {}

Tutorial.RollCost = 100
-- The gift is the "First Steps" quest (Finish the tutorial), claimed in the Quests menu like any other.
Tutorial.GiftQuest = "S1"
local gift = QuestConfig.ById[Tutorial.GiftQuest].Reward
Tutorial.GiftGems = gift.Gems
Tutorial.GiftGold = gift.Gold

local STARTERS = Dice.Deck
local ORDER = { "Roll", "Run", "Quest", "Spend", "Bag", "Upgrade", "Again", "Done" }
local INDEX = {}
for i, name in ORDER do
	INDEX[name] = i
end
local RENAMED = { Play = "Roll", Choose = "Quest", Dice = "Quest", Gift = "Quest", Equip = "Quest" } -- saves from the retired guides
local RARE_UP = "Common" -- the rigged first draw must be anything above this rarity

assert(#STARTERS == 5, "Tutorial needs five starters")

function Tutorial.Fresh()
	return { Stage = "Roll", Rolls = {} }
end

-- True from the Quest stage on: the First Steps quest can be claimed.
function Tutorial.GiftOpen(profile): boolean
	local tutorial = profile.Tutorial
	return tutorial == nil or INDEX[tutorial.Stage] >= INDEX.Quest
end

function Tutorial.Restore(stored, owned)
	if type(stored) ~= "table" or type(stored.Stage) ~= "string" then
		return nil
	end
	local stage = RENAMED[stored.Stage] or stored.Stage
	if INDEX[stage] == nil then
		return nil
	end
	if stage ~= "Roll" then
		return { Stage = stage }
	end
	local rolls = {}
	if stored.Stage == "Roll" and type(stored.Rolls) == "table" then
		for _, id in stored.Rolls do
			if #rolls >= #STARTERS - 1 then
				break
			end
			if type(id) == "string" and Dice.Types[id] and owned[id] then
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
	return dieId == "" and (action == "Roll" or action == "RollAll" or action == "Skip" or action == "Looked")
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
		Summons = Balance.Tutorial.Summons,
		EndWave = Balance.Tutorial.EndWave,
		RollCost = Tutorial.RollCost,
		Gems = (#STARTERS - rolls) * Tutorial.RollCost,
		GiftGems = Tutorial.GiftGems,
		GiftGold = Tutorial.GiftGold,
		AgainWave = Balance.TutorialAgain.Wave,
		AgainGems = Balance.TutorialAgain.Gems,
		AgainGold = Balance.TutorialAgain.Gold,
	}
end

-- Play (Solo, Co-op, 1v1) waits for the starter rolls.
function Tutorial.CanStart(profile): boolean
	return not profile.Tutorial or profile.Tutorial.Stage ~= "Roll"
end

-- The guided run is the first run only.
function Tutorial.IsGuidedRun(profile): boolean
	return profile.Tutorial ~= nil and profile.Tutorial.Stage == "Run"
end

-- The guided run ended: on to the quest reward.
function Tutorial.RunOver(profile): boolean
	if not profile.Tutorial or profile.Tutorial.Stage ~= "Run" then
		return false
	end
	profile.Tutorial = { Stage = "Quest" }
	return true
end

-- Each draw spends one tutorial-only Gem credit and uses the Standard pool's real odds (no pity, no luck). After the last
-- draw the deck is the distinct dice rolled, topped up with starters (handed over) to five.
function Tutorial.Roll(profile, rng)
	local tutorial = profile.Tutorial
	if not tutorial or tutorial.Stage ~= "Roll" then
		return false, "WrongTutorialStep"
	end
	local id = Roll.Draw(0, RollConfig.ById.Standard, 1, rng)[1].Id
	for _ = 1, 200 do -- the very first die is Rare or better: the reveal has to be worth it
		if #tutorial.Rolls > 0 or Dice.Types[id].rarity ~= RARE_UP then
			break
		end
		id = Roll.Draw(0, RollConfig.ById.Standard, 1, rng)[1].Id
	end
	local isNew = profile.Dice[id] == nil
	local ok, code = Rewards.Apply(profile, { Dice = { [id] = 1 } })
	if not ok then
		return false, code
	end
	profile.Stats.Rolls = math.min(Economy.MAX, profile.Stats.Rolls + 1)
	table.insert(tutorial.Rolls, id)
	if #tutorial.Rolls == #STARTERS then
		local deck = {}
		for _, rolled in tutorial.Rolls do
			if not table.find(deck, rolled) then
				table.insert(deck, rolled)
			end
		end
		for _, starter in STARTERS do
			if #deck < #STARTERS and not table.find(deck, starter) then
				table.insert(deck, starter)
				if profile.Dice[starter] == nil then
					Rewards.Apply(profile, { Dice = { [starter] = 1 } })
				end
			end
		end
		profile.Deck = deck
		profile.Tutorial = { Stage = "Run" }
	end
	return true, nil, { Pool = "Tutorial", Results = { { Id = id, Rarity = Dice.Types[id].rarity, New = isNew } } }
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

-- What the Upgrade stage needs: the spare copies and the Gold for the first level-up of ANY equipped die (the rolls leave
-- none spare), so whichever die the player taps can be upgraded.
local function upgradeKit(profile)
	local dice, gold = {}, 0
	for _, id in profile.Deck do
		local rarity = Dice.Types[id].rarity
		local entry = profile.Dice[id]
		local level = if entry then entry.Level else 1
		local need = Progression.CopiesFor(rarity, level)
		if need and (entry == nil or entry.Copies < need) then
			dice[id] = need - (if entry then entry.Copies else 0)
		end
		gold = math.max(gold, Progression.GoldCost(rarity, level) or 0)
	end
	local bundle = {}
	if next(dice) then
		bundle.Dice = dice
	end
	if gold > profile.Gold then
		bundle.Gold = gold - profile.Gold
	end
	return bundle
end

-- The player looked at a die in the Bag: on to the upgrade, with what it costs handed over.
function Tutorial.Looked(profile): boolean
	if not profile.Tutorial or profile.Tutorial.Stage ~= "Bag" then
		return false
	end
	local bundle = upgradeKit(profile)
	if next(bundle) and not Rewards.Apply(profile, bundle) then
		return false
	end
	profile.Tutorial = { Stage = "Upgrade" }
	return true
end

-- Called after any successful die upgrade: the guide goes on to the second run.
function Tutorial.Upgraded(profile): boolean
	if not profile.Tutorial or profile.Tutorial.Stage ~= "Upgrade" then
		return false
	end
	profile.Tutorial = { Stage = "Again" }
	return true
end

-- Called after any successful claim: taking the First Steps quest moves on to the spending roll.
function Tutorial.Claimed(profile, id: string): boolean
	if id ~= Tutorial.GiftQuest or not profile.Tutorial or profile.Tutorial.Stage ~= "Quest" then
		return false
	end
	profile.Tutorial = { Stage = "Spend" }
	return true
end

-- Called after any successful paid roll: the Gems of the quest were spent, on to the Bag.
function Tutorial.Rolled(profile): boolean
	if not profile.Tutorial or profile.Tutorial.Stage ~= "Spend" then
		return false
	end
	profile.Tutorial = { Stage = "Bag" }
	return true
end

-- The second run (a normal Solo run) cleared the goal wave: the bonus chest, and the guide is over.
function Tutorial.AgainReached(profile, wavesCompleted: number): (boolean, any?)
	if not profile.Tutorial or profile.Tutorial.Stage ~= "Again" or wavesCompleted < Balance.TutorialAgain.Wave then
		return false
	end
	local bundle = { Gems = Balance.TutorialAgain.Gems, Gold = Balance.TutorialAgain.Gold }
	local ok = Rewards.Apply(profile, bundle)
	if not ok then
		return false
	end
	profile.Tutorial = { Stage = "Done" }
	return true, bundle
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
	-- the finish reward is paid to a skipper as well
	local ok, code = Rewards.Apply(profile, { Gems = Balance.TutorialAgain.Gems, Gold = Balance.TutorialAgain.Gold })
	if not ok then
		return false, code
	end
	profile.Tutorial = { Stage = "Done" }
	return true
end

return table.freeze(Tutorial)
