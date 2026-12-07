-- Solo / Co-op lane HP and seats, and the tutorial roll unlock + checkpoint gift.

local Server = game:GetService("ServerScriptService").Server
local CoopWaves = require(Server.Config.CoopWaves)
local Dice = require(Server.Config.Dice)
local Match = require(Server.Rules.Match)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Claims = require(Server.Rules.Claims)
local Tutorial = require(Server.Rules.Tutorial)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

test("Solo and Co-op share the lane HP and seat two owns its board", function()
	local hp = CoopWaves.InitialHp
	for wave = 1, 10 do
		local queue
		queue, hp = CoopWaves.Next(wave, hp)
		if wave == 10 then
			expectEq(queue[1].hp, 54050, "wave 10 boss: (4600 + 100) x 11.5")
		end
	end
	expectEq(Layout.CoopPathLength, Layout.PathLength, "same time to travel either lane")
	local solo = Match.New(1, Random.new(12), 0, Dice.Deck)
	local duo = Match.New(2, Random.new(12), 0, Dice.Deck, Dice.Deck)
	expect(Match.TrySummon(duo, 2), "seat two can summon")
	expectEq(duo.mp, solo.mp, "seat one MP untouched")
	expectEq(Match.Seat(duo, 2).mp, solo.mp - Match.SummonCost(solo), "seat two pays")
	for _, state in { solo, duo } do
		state.lastNow = state.nextWaveAt - 0.1
		Match.Step(state, state.nextWaveAt)
	end
	expectEq(solo.queue[1].hp, duo.queue[1].hp, "shared recipe")
end)

-- A player saved in the old order: no dice yet, rolling before the first run.
local function legacyProfile()
	local profile = ProfileSchema.Migrate(nil)
	profile.Dice, profile.Deck, profile.Tutorial = {}, {}, { Stage = "Roll", Rolls = {} }
	return profile
end

test("skip, even after some rolls, hands over the missing starters and ends the tutorial", function()
	local profile = legacyProfile()
	local rng = Random.new(3)
	expect(Tutorial.Roll(profile, rng), "one roll")
	expect(Tutorial.Skip(profile), "skip mid-rolls")
	expectEq(profile.Tutorial.Stage, "Done", "tutorial done")
	expectEq(#profile.Deck, 5, "deck set")
	for _, id in Dice.Deck do
		expect(profile.Dice[id] ~= nil, "owns " .. id)
	end
	local ok, code = Tutorial.Skip(profile)
	expect(not ok and code == "WrongTutorialStep", "nothing left to skip")
end)

test(
	"tutorial rolls use the real Standard odds, leave a five-die owned deck and award the First Steps gift once",
	function()
		local profile = legacyProfile()
		local rng = Random.new(8)
		expectEq(Tutorial.View(profile).Gems, 500, "free starter reserve")
		expect(not Tutorial.CanStart(profile), "roll before playing")
		for _ = 1, 5 do
			local ok, _, result = Tutorial.Roll(profile, rng)
			expect(ok, "roll succeeds")
			expect(Dice.Types[result.Results[1].Id] ~= nil, "a real catalogue die")
		end
		expectEq(#profile.Deck, 5, "auto-equipped five")
		local seen = {}
		for _, id in profile.Deck do
			expect(profile.Dice[id] ~= nil and not seen[id], "owned and distinct: " .. id)
			seen[id] = true
		end
		expect(not Tutorial.ReachWave(profile, 4), "wave four does not qualify")
		expect(Tutorial.ReachWave(profile, 5) and Tutorial.Finish(profile), "checkpoint reached")
		expectEq(profile.Tutorial.Stage, "Gift", "gift stage")
		expect(Claims.Claim(profile, "S1", 1000000), "the First Steps quest claims")
		expect(Tutorial.Claimed(profile, "S1"), "claiming it ends the tutorial")
		expectEq(profile.Tutorial.Stage, "Done", "tutorial done")
		expectEq(profile.Gems, 500, "tutorial gift gems")
		expectEq(profile.Gold, 500, "tutorial gift gold")
		expect(not Tutorial.Claimed(profile, "S1"), "gift cannot be replayed")
	end
)

test("play first: a new player has starters, a deck and starts in the run; the roll is the reward after it", function()
	local profile = ProfileSchema.Migrate(nil)
	local rng = Random.new(7)
	expectEq(profile.Tutorial.Stage, "Play", "new players start in the run")
	expect(profile.Tutorial.Late, "flagged play-first")
	expectEq(#profile.Deck, 5, "a ready deck from the first second")
	expect(Tutorial.CanStart(profile), "can start at once")
	expect(Tutorial.ReachWave(profile, 5), "wave five")
	expectEq(profile.Tutorial.Stage, "Choose", "run goes on")
	expect(Tutorial.Finish(profile), "run over")
	expectEq(profile.Tutorial.Stage, "Roll", "now the roll reward")
	expect(not Tutorial.CanStart(profile), "no new run before the rolls")
	expect(Tutorial.RollAll(profile, rng), "roll all")
	expectEq(profile.Tutorial.Stage, "Gift", "rolls lead to the gift, not another run")
	expect(Tutorial.Claimed(profile, "S1"), "claim")
	expectEq(profile.Tutorial.Stage, "Done", "done")
end)

test("a tutorial saved before play-first keeps the old order", function()
	local stored = ProfileSchema.Migrate(nil)
	stored.Tutorial = { Stage = "Roll", Rolls = {} }
	local profile = ProfileSchema.Migrate(stored)
	expect(not profile.Tutorial.Late, "no late flag")
	expect(Tutorial.RollAll(profile, Random.new(2)), "roll")
	expectEq(profile.Tutorial.Stage, "Play", "old order: the run comes after the rolls")
	local late = ProfileSchema.Migrate(ProfileSchema.Migrate(nil))
	expect(late.Tutorial.Late, "the flag survives a save and load")
end)
