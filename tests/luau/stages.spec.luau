-- Stage mode: the config (clear waves, unlock chain, rewards) and the run rules in Match.

local Server = game:GetService("ServerScriptService").Server
local Stages = require(Server.Config.Stages)
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)

test("stages: six per world, validated, each opens after the one before", function()
	expect(
		Stages.Valid(1, 6) and Stages.Valid(2, 1) and Stages.Valid(3, 1) and Stages.Valid(4, 6),
		"ids in range (4 worlds)"
	)
	expect(
		not Stages.Valid(1, 7) and not Stages.Valid(5, 1) and not Stages.Valid(1, 0) and not Stages.Valid(1, 1.5),
		"ids out of range"
	)
	expect(Stages.Open({}, 1, 1) and not Stages.Open({}, 1, 2), "stage 1 is always open")
	expect(
		Stages.Open({ W1S1 = true }, 1, 2) and not Stages.Open({ W1S1 = true }, 2, 2),
		"clearing a stage opens the next, per world"
	)
	expect(
		not Stages.InfiniteOpen({ W1S5 = true }, 1) and Stages.InfiniteOpen({ W1S5 = true, W1S6 = true }, 1),
		"Infinite needs every stage"
	)
end)

test("stage rewards: first clear = 3x the repeat plus Trait Crystals; later stages pay more", function()
	local first, again = Stages.Reward(1, 1, true), Stages.Reward(1, 1, false)
	expectEq(first.Gold, again.Gold * 3, "first clear gold is 3x")
	expect(first.TraitCrystals == 3 and again.TraitCrystals == nil, "crystals only on the first clear")
	expect(Stages.Reward(1, 6, false).Gold > Stages.Reward(1, 1, false).Gold, "harder stage pays more")
	expect(
		math.abs(Stages.Reward(2, 1, false, 2).Gold - Stages.Reward(2, 1, false).Gold * 2) <= 1,
		"the multiplier scales the counters"
	)
	expectEq(Stages.Reward(2, 1, true, 2).Gold, Stages.Reward(2, 1, true).Gold, "a first clear ignores the multiplier")
	expectEq(
		Stages.Reward(2, 1, false).Gold,
		Stages.Reward(1, 6, false).Gold,
		"no HP term: the pay follows the waves only (both are wave 30)"
	)
end)

test("a stage run clears at its wave; Infinite uses the last stage's HP multiplier", function()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.stage = 6
	expectEq(Stages.ClearWave(1, state.stage), 30, "World 1 stage 6 ends at wave 30")
	expectEq(Stages.ClearWave(1, 1), 10, "World 1 stage 1 ends at wave 10")
	expectEq(Stages.ClearWave(1, 5), 30, "World 1 stage 5 ends at wave 30")
	for stage = 1, Stages.Count do
		expectEq(Stages.ClearWave(2, stage), 30, "every later world is wave 30 on stage " .. stage)
	end
	expect(
		Stages.ClearWave(1, 1) < Stages.ClearWave(1, 2) and Stages.ClearWave(1, 4) < Stages.ClearWave(1, 5),
		"World 1 ramps up"
	)
	expectEq(Stages.InfiniteHpMul, Stages.HpMul[Stages.Count], "Infinite = stage 6 difficulty")
end)
