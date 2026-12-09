-- Solo / Co-op lane HP and seats, and the new-player guide (Roll, Run, Quest, Spend, Bag, Upgrade, Again).

local Server = game:GetService("ServerScriptService").Server
local CoopWaves = require(Server.Config.CoopWaves)
local Dice = require(Server.Config.Dice)
local Match = require(Server.Rules.Match)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Claims = require(Server.Rules.Claims)
local Balance = require(Server.Config.Balance)
local Quests = require(Server.Rules.Quests)
local Tutorial = require(Server.Rules.Tutorial)
local Upgrade = require(Server.Rules.Upgrade)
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

-- A new player: no dice, no deck, the starter rolls first.
local function rollingProfile()
	local profile = ProfileSchema.Migrate(nil)
	expectEq(profile.Tutorial.Stage, "Roll", "the guide starts with the rolls")
	return profile
end

test("a new player starts with no dice and no deck: the rolls give both", function()
	local profile = rollingProfile()
	expectEq(next(profile.Dice), nil, "no dice yet")
	expectEq(#profile.Deck, 0, "no deck yet")
	expect(not Tutorial.CanStart(profile), "roll before playing")
	local reloaded = ProfileSchema.Migrate(profile)
	expectEq(next(reloaded.Dice), nil, "a save and load keeps it empty")
end)

test("skip, even after some rolls, hands over the missing starters and ends the tutorial", function()
	local profile = rollingProfile()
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

test("the very first roll is Rare or better, over many seeds", function()
	for seed = 1, 60 do
		local profile = rollingProfile()
		local ok, _, result = Tutorial.Roll(profile, Random.new(seed))
		expect(ok, "roll")
		expect(result.Results[1].Rarity ~= "Common", "seed " .. seed .. " rolled " .. result.Results[1].Rarity)
	end
end)

test("tutorial rolls leave a five-die owned deck and lead to the run", function()
	local profile = rollingProfile()
	local rng = Random.new(8)
	expectEq(Tutorial.View(profile).Gems, 500, "free starter reserve")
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
	expectEq(profile.Tutorial.Stage, "Run", "the last roll leads to the guided run")
	expect(Tutorial.CanStart(profile) and Tutorial.IsGuidedRun(profile), "the first run is the guided one")
end)

test("the guide runs Roll, Run, Quest, Spend, Bag, Upgrade, Again, Done, each step once", function()
	local profile = rollingProfile()
	local rng = Random.new(7)
	expect(Tutorial.RollAll(profile, rng), "roll all")
	expectEq(profile.Tutorial.Stage, "Run", "rolls lead to the run")
	expect(Tutorial.RunOver(profile), "run over")
	expect(not Tutorial.RunOver(profile), "only once")
	expectEq(profile.Tutorial.Stage, "Quest", "the run leads to the quest reward")
	expect(not Tutorial.IsGuidedRun(profile), "a second run is not the guided one")
	expect(not Tutorial.Claimed(profile, "X9"), "only the First Steps quest counts")
	expect(Claims.Claim(profile, "S1", 1000000), "the First Steps quest claims")
	expect(Tutorial.Claimed(profile, "S1"), "claiming it moves on")
	expect(not Tutorial.Claimed(profile, "S1"), "once")
	expectEq(profile.Tutorial.Stage, "Spend", "spend the gems")
	expectEq(profile.Gems, 500, "tutorial gift gems")
	expectEq(profile.Gold, 500, "tutorial gift gold")
	expect(Tutorial.Rolled(profile), "a real roll")
	expect(not Tutorial.Rolled(profile), "once")
	expectEq(profile.Tutorial.Stage, "Bag", "then the Bag")
	expect(not Tutorial.Upgraded(profile), "no upgrade before the Bag was seen")
	profile.Gold = 0
	expect(Tutorial.Looked(profile), "a die was looked at")
	expect(not Tutorial.Looked(profile), "only once")
	expectEq(profile.Tutorial.Stage, "Upgrade", "then the upgrade")
	for _, id in profile.Deck do -- whichever die the player taps can be levelled up
		local clone = table.clone(profile)
		clone.Dice = table.clone(profile.Dice)
		clone.Dice[id] = table.clone(profile.Dice[id])
		expect(Upgrade.Die(clone, id), "the kit pays one level-up of " .. id)
	end
	expect(Tutorial.Upgraded(profile), "an upgrade moves on")
	expect(not Tutorial.Upgraded(profile), "once")
	expectEq(profile.Tutorial.Stage, "Again", "the second run")
	local goal = Balance.TutorialAgain
	expect(not Tutorial.AgainReached(profile, goal.Wave - 1), "one wave short pays nothing")
	local reached, bundle = Tutorial.AgainReached(profile, goal.Wave)
	expect(reached and bundle.Gems == goal.Gems, "the goal wave pays the bonus chest")
	expectEq(profile.Gems, 500 + goal.Gems, "chest gems")
	expectEq(profile.Tutorial.Stage, "Done", "done")
	expect(not Tutorial.AgainReached(profile, goal.Wave), "the chest is paid once")
end)

test("saves from the retired guide map onto the new stages", function()
	local function load(tutorial)
		local stored = ProfileSchema.Migrate(nil)
		stored.Tutorial = tutorial
		return ProfileSchema.Migrate(stored).Tutorial
	end
	expectEq(load({ Stage = "Play", Late = true }).Stage, "Roll", "the run-first guide now starts with the rolls")
	expectEq(load({ Stage = "Dice", Late = true }).Stage, "Quest", "Dice goes on to the quest")
	expectEq(load({ Stage = "Gift", Late = true }).Stage, "Quest", "Gift is the quest step")
	expectEq(load({ Stage = "Choose" }).Stage, "Quest", "the retired checkpoint goes on to the quest")
	expectEq(load({ Stage = "Equip" }).Stage, "Quest", "the interim Equip stage goes on to the quest")
	expectEq(load({ Stage = "Roll", Rolls = {}, Late = true }).Stage, "Roll", "rolls stay")
	expectEq(load({ Stage = "Done", Guide = true }).Stage, "Done", "done stays done")
	expectEq(load({ Stage = "Spend" }).Stage, "Spend", "new stages load")
	expect(load({ Stage = "Nonsense" }) == nil, "unknown stages are dropped")
end)

test(
	"guided run: first wave waits for the first merge, the last heart stays, the run ends after the set waves",
	function()
		local cfg = Balance.Tutorial
		local state = Match.New(5, Random.new(3), 100, Dice.Deck)
		Match.Guide(state)
		expectEq(state.mp, cfg.MP, "the guided MP")
		for step = 1, 40 do
			Match.Step(state, 100 + step * 0.5)
		end
		expectEq(state.wave, 0, "the first wave does not start by itself")
		for _ = 1, cfg.Summons do
			expect(Match.TrySummon(state), "summon")
		end
		local first, second
		for cell, die in state.board do
			if die and die.type == state.deck[1] then
				if first then
					second = second or cell
				else
					first = cell
				end
			end
		end
		expect(first and second, "the first two summons are the deck's first die")
		expect(Match.TryMerge(state, first, second), "the merge")
		Match.Resume(state)
		local now = 120
		while state.wave < 1 and now < 140 do
			now += 0.25
			Match.Step(state, now)
		end
		expectEq(state.wave, 1, "the first wave started after the merge")
		state.lives = 1
		state.enemies[1].dist = 1e6 -- a breach
		Match.Step(state, now + 0.25)
		expectEq(state.phase, "Playing", "the guided run cannot be lost")
		expectEq(state.lives, 1, "the last heart stays")
		state.wavesCompleted = cfg.EndWave - 1
		state.wave = cfg.EndWave
		state.waveState, state.qi, state.queue, state.enemies = "Active", 1, {}, {}
		Match.Step(state, now + 0.5)
		expectEq(state.phase, "Ended", "the run ends once the set waves are cleared")
	end
)

test("guided run pays the fixed reward once, and no best wave", function()
	local profile = ProfileSchema.Migrate(nil)
	local cfg = Balance.Tutorial
	local ok, bundle = Quests.SettleTutorialRun(profile, 77, cfg.EndWave, 0, {}, {})
	expect(ok, "settles")
	expect(bundle.Gems >= cfg.Gems and bundle.Gold >= cfg.Gold and bundle.Xp >= cfg.Xp, "at least the fixed reward")
	expectEq(profile.BestWave, 0, "the guided run is not a real wave record")
	local again, code = Quests.SettleTutorialRun(profile, 77, 60, 0, {}, {})
	expect(not again and code == "AlreadyGranted", "once per run")
	local other = ProfileSchema.Migrate(nil)
	local _, more = Quests.SettleTutorialRun(other, 78, cfg.EndWave + 3, 0, {}, {})
	expect(more.Gems > bundle.Gems, "clearing more waves adds to the fixed reward")
end)
