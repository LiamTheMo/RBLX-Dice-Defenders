-- The games of The Culling's champions (server Rules/RaidPlay, run by RaidFight): drums, laws, the walking boss and his circuit.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local RaidFight = require(Server.Rules.RaidFight)
local RaidPlay = require(Server.Rules.RaidPlay)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local HudLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.HudLogic)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local RAID = Config.List[6]
local CFG = RAID.Modifier.Fight

local function die(id: number, pip: number, type: string?)
	return { id = id, type = type or Dice.Deck[1], pip = pip, cd = 1e9, hits = 0 }
end

-- A run whose one boss is champion `index`, up to the moment his first task (or `kind` of law) starts.
local function start(index: number, coop: boolean?, change: any?)
	local s = Match.New(7, Random.new(3), 0, Dice.Deck, if coop then Dice.Deck else nil)
	s.stage = RAID.Stage
	local mod, own = table.clone(RAID.Modifier), table.clone(CFG.Bosses[index])
	mod.Fight, own.HpShare = table.clone(CFG), 1
	local phase = table.clone(own.Phases[1])
	phase.Play, phase.Curses, phase.Openers = table.clone(phase.Play), nil, nil
	for key, value in change or {} do
		phase.Play[key] = value
	end
	own.Phases, mod.Fight.Bosses = { phase }, { own }
	mod.Fight.Score = nil
	Match.SetModifier(s, mod)
	s.t = 0
	local function step(seconds: number, done: (() -> any)?): boolean
		for _ = 1, math.floor(seconds / 0.05 + 0.5) do
			s.t += 0.05
			Match.Step(s, s.t)
			if done and done() then
				return true
			end
		end
		return false
	end
	step(0.2)
	for seat = 1, if coop then 2 else 1 do
		local board = Match.Seat(s, seat).board
		for cell = 1, 6 do
			board[cell] = die(cell, 1 + cell % 3)
		end
	end
	expect(
		step(12, function()
			return s.fight and s.fight.play
		end),
		"the task comes"
	)
	return s, step
end

local function open(s): boolean
	return (s.fight.boss.openUntil or 0) > s.lastNow
end

test("junk tasks are refused", function()
	expect(RaidPlay.Valid(CFG.Bosses[2].Phases[1].Play), "the real one")
	expect(not RaidPlay.Valid({ Kind = "Reels", Seconds = 10 }), "no count")
	expect(not RaidPlay.Valid({ Kind = "Dance", Seconds = 10 }), "no such game")
	expect(
		not RaidPlay.Valid({ Kind = "Laws", Seconds = 5, Grace = 1, Hits = 1, Count = 1, Pool = { "Nope" } }),
		"no such law"
	)
end)

test("drums: swapping and moving dice onto them opens the boss", function()
	local s, step = start(1)
	local wants = s.fight.play.wants[1]
	expectEq(#wants, 2, "two drums")
	for _, want in wants do
		local from
		for cell = 1, 15 do
			local other = s.board[cell]
			local fits = other and other.pip == want.Pip
			for _, w in wants do
				fits = fits and not (w ~= want and w.Cell == cell and w.Pip == want.Pip)
			end
			from = from or (fits and cell)
		end
		expect(from ~= nil and from ~= want.Cell, "the board has the die for it")
		-- a die of the same type and pip there would merge: not the case being looked at
		expect(Match.TryMerge(s, from, want.Cell, 1), "moved or swapped")
	end
	expect(RaidFight.View(s, 1).Play.Wants[1].Lit, "it shows")
	step(0.1)
	expect(s.fight.play == nil and open(s), "he reels")
	expectEq(s.fight.played.won, 1, "all of it")
end)

test("drums: too late, and the dice under them lose a pip", function()
	local s, step = start(1)
	local want = s.fight.play.wants[1][1]
	s.board[want.Cell] = die(90, want.Pip + 2)
	step(CFG.Bosses[1].Phases[1].Play.Seconds + 0.3)
	expect(s.fight.play == nil and not open(s), "no opening")
	expectEq(s.board[want.Cell].pip, want.Pip + 1, "one pip")
end)

test("swap belongs to this raid only", function()
	local s = start(1)
	s.board[1], s.board[2] = die(1, 3), die(2, 5)
	expect(Match.TryMerge(s, 1, 2, 1), "here")
	expectEq(s.board[1].pip, 5, "changed places")
	s.modDef = { Fight = {} }
	expect(not Match.TryMerge(s, 1, 2, 1), "not in Shibuya")
	s.modDef = nil
	expect(not Match.TryMerge(s, 1, 2, 1), "not in a stage")
end)

test("laws: a ban holds from the end of its grace, breaking it strikes the best die", function()
	local s, step = start(2, false, { Pool = { "NoMerge", "NoTap" }, Count = 2 })
	local play = s.fight.play
	play.law = require(game:GetService("ReplicatedStorage").Shared.RaidRules).Laws.NoMerge
	s.board[10], s.board[11], s.board[12] = die(20, 6), die(21, 1), die(22, 1)
	expect(Match.TryMerge(s, 11, 12, 1), "merge while it is being read")
	step(0.1)
	expectEq(play.n, 1, "no harm done")
	step(CFG.Bosses[2].Phases[1].Play.Grace)
	s.board[11], s.board[13] = die(23, 1), die(24, 1)
	expect(Match.TryMerge(s, 11, 13, 1), "merge")
	step(0.1)
	expectEq(play.verdict, "Guilty", "guilty")
	step(3)
	expectEq(s.board[10].pip, 5, "the gavel finds the best die")
	step(20, function()
		return s.fight.play == nil
	end)
	expectEq(s.fight.played.won, 0.5, "the second law was kept")
	expectEq(RaidFight.View(s, 1).Played.verdict, "Kept")
	expect(open(s), "half an opening")
end)

test("laws: every order can be carried out, a lost trial costs a life", function()
	for _, id in { "Merge", "Summon", "Tap", "Row" } do
		local s, step = start(2, false, { Pool = { id }, Count = 1 })
		s.mp = 1e6
		local play = s.fight.play
		play.law = require(game:GetService("ReplicatedStorage").Shared.RaidRules).Laws[id]
		play.cells = if id == "Row" then { 1, 2, 3, 4, 5 } else nil
		play.base = { if id == "Summon" then s.summons elseif id == "Tap" then s.taps or 0 else s.merges or 0 }
		if id == "Merge" then
			for cell = 11, 14 do
				s.board[cell] = die(cell, 2)
			end
			expect(Match.TryMerge(s, 11, 12, 1) and Match.TryMerge(s, 13, 14, 1), "two merges")
		elseif id == "Summon" then
			expect(Match.TrySummon(s, 1) and Match.TrySummon(s, 1), "two dice")
		elseif id == "Row" then
			for cell = 1, 5 do
				expect(not s.board[cell] or Match.TryMerge(s, cell, cell + 10, 1), "a die leaves the row")
			end
		else
			for _ = 1, play.law.Need do
				Match.Tap(s, 1, "Boss", s.fight.boss.id)
				step(0.2)
			end
		end
		step(0.1)
		expect(s.fight.play == nil and s.fight.played.won == 1, id)
	end
	local s, step = start(2, false, { Pool = { "Tap" }, Count = 1 })
	local lives = s.lives
	s.fight.play.law = require(game:GetService("ReplicatedStorage").Shared.RaidRules).Laws.Tap
	step(9)
	expectEq(s.lives, lives - 1, "nobody hit him")
	expectEq(RaidFight.View(s, 1).Played.verdict, "Guilty")
end)

test("circuit: he walks, the chain throws him home; at the base he costs a life", function()
	local s, step = start(3)
	local home = s.fight.home
	table.clear(s.board)
	for cell = 1, 15 do
		s.board[cell] = false
	end
	step(5)
	expect(s.fight.boss.standing > home + 5, "he comes closer")
	expect(RaidFight.View(s, 1).Near > 0, "the client is told")
	local rods = s.fight.play.rods
	expectEq(rods[2] - rods[1], 4, "rods of one row")
	for cell = rods[1], rods[2] do
		expect(not s.fight.boss.push, "not yet")
		s.board[cell] = die(cell, 1)
	end
	step(0.1)
	expect(s.fight.play == nil and open(s), "the current runs")
	step(3)
	expectNear(s.fight.boss.standing, home, 1e-6, "back where he was")
	local lives = s.lives
	s.fight.boss.standing = Layout.PathLength - 1.5
	s.fight.boss.stride = 5
	step(0.2)
	expectEq(s.lives, lives - 1, "he reached the base")
	step(4)
	expectNear(s.fight.boss.standing, home, 1e-6, "and starts over")
end)

test("circuit: breaking him with taps throws him back too", function()
	local s, step = start(3)
	step(3)
	RaidFight.Open(s, s.modDef.Fight, s.lastNow, 2)
	step(2)
	expectNear(s.fight.boss.standing, s.fight.home, 0.2, "home")
end)

test("two players: both boards get the task and both have to do it", function()
	local s, step = start(1, true)
	expectEq(RaidFight.View(s, 1).Play.Ally.Kind, s.fight.play.kind, "each sees the other's, and what kind it is")
	for _, want in s.fight.play.wants[1] do
		s.board[want.Cell] = die(want.Cell, want.Pip)
	end
	step(0.1)
	expect(s.fight.play ~= nil, "one is not enough")
	for _, want in s.fight.play.wants[2] do
		s.partner.board[want.Cell] = die(want.Cell, want.Pip)
	end
	step(0.1)
	expect(s.fight.play == nil and open(s), "both are")
end)

test("the call-out names the task", function()
	for index, words in { "MATCHING DICE ON THE DRUMS 0/2", "LAW 1/2", "ROD TO ROD" } do
		local s = start(index)
		local info = HudLogic.fight(RaidFight.View(s, 1), s.lastNow, 1)
		expect(string.find(info.Text :: string, words, 1, true) ~= nil, words)
	end
end)
