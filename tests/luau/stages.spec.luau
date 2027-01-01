-- Stage mode: the config (clear waves, unlock chain, rewards) and the run rules in Match.

local Server = game:GetService("ServerScriptService").Server
local Balance = require(Server.Config.Balance)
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
	for world = 1, 4 do -- no HP term: the pay follows the waves and the world's wave pay
		local base, pay = Stages.Reward(1, 6, false, nil, 15), Balance.WorldPay[world]
		local own = Stages.Reward(world, 6, false, nil, 15)
		expectEq(own.Gold, math.floor(base.Gold * pay.Gold / 15), "gold, world " .. world)
		expectEq(own.Gems, math.floor(base.Gems * pay.Gems / 10), "gems, world " .. world)
		expectEq(
			Stages.Reward(world, 6, true).Gold,
			Stages.Reward(1, 6, true).Gold,
			"first clear pays the same in every world"
		)
	end
end)

test("a stage run clears at its wave; Infinite uses the last stage's HP multiplier", function()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.stage = 6
	expectEq(Stages.ClearWave(1, 1), 10, "World 1 stage 1 ends at wave 10")
	for stage = 1, Stages.Count do
		expect(stage == 1 or Stages.ClearWave(1, stage) == 15, "then 15 waves, stage " .. stage)
		expectEq(Stages.ClearWave(2, stage), 20, "every later world is wave 20 on stage " .. stage)
	end
	expectEq(
		Stages.Reward(1, 6, true).Gems,
		math.floor(Stages.Reward(1, 1, false, nil, 20).Gems * 3 * 1.5),
		"a first clear still pays the 30 waves it had"
	)
	expectEq(Stages.InfiniteHpMul, Stages.HpMul[Stages.Count], "Infinite = stage 6 difficulty")
end)

test("story HP: each world's stages carry the world's own difficulty, and a run's HP follows it", function()
	expectEq(Stages.StoryHpMul(1, 6), 2.5, "World 1 is eased")
	expectEq(Stages.StoryHpMul(2, 6), 10, "World 2, last stage")
	expectEq(Stages.StoryHpMul(3, 6), 37.5, "World 3, last stage")
	expectEq(Stages.StoryHpMul(4, 6), 135, "World 4, last stage")
	expectEq(Stages.HardHpMul(1), 2.5, "Ranger and Challenges start at World 1's last stage")
	expectEq(Stages.HardHpMul(4), 60, "and have their own ladder")
	local step = math.huge
	for world = 2, 4 do
		local first, last = Stages.StoryHpMul(world, 1), Stages.StoryHpMul(world - 1, 6)
		expect(first < last, "world " .. world .. " opens easier than the last stage before it")
		expect(Stages.StoryHpMul(world, 6) > last, "world " .. world .. " ends harder than the world before it")
		local jump = first / Stages.StoryHpMul(world - 1, 1)
		expect(jump < step, "the jump between worlds keeps shrinking")
		step = jump
	end
	local function firstHp(world, stage)
		local s = Match.New(7, Random.new(3), 0, Dice.Deck, nil, 0, nil, nil, nil, nil, nil, world)
		s.stage = stage
		local t = 0
		while s.wave < 1 or #s.queue == 0 do
			t += 0.1
			Match.Step(s, t)
		end
		return s.queue[10].hp
	end
	expectNear(firstHp(2, 6) / firstHp(1, 6), 4, 0.05, "the match uses the same numbers")
end)
