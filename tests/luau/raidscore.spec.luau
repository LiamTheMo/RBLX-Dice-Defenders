-- The Culling (Config/Raids List[6]): three bosses in turn, score rounds and rule cards (Rules/RaidFight + RaidScore + Match).
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local RaidFight = require(Server.Rules.RaidFight)
local RaidScore = require(Server.Rules.RaidScore)
local Raids = require(Server.Rules.Raids)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local Rules = require(game:GetService("ReplicatedStorage").Shared.RaidRules)

local RAID = Config.List[6]
local CFG = RAID.Modifier.Fight
local P = CFG.Score.Points

local function start(coop: boolean?, change: any?)
	local s = Match.New(7, Random.new(3), 0, Dice.Deck, if coop then Dice.Deck else nil)
	s.stage = RAID.Stage
	local mod = table.clone(RAID.Modifier)
	mod.Fight = table.clone(CFG)
	for key, value in change or {} do
		mod.Fight[key] = value
	end
	Match.SetModifier(s, mod)
	s.t = 0
	while not s.fight do -- the first boss stands
		s.t += 0.1
		Match.Step(s, s.t)
	end
	return s
end
local function walk(s, seconds: number, each: ((any) -> boolean?)?)
	for _ = 1, math.floor(seconds / 0.1 + 0.5) do
		s.t += 0.1
		Match.Step(s, s.t)
		if each and each(s) then
			return true
		end
	end
	return false
end
local function die(id: number, pip: number)
	return { id = id, type = Dice.Deck[1], pip = pip, cd = 1e9, hits = 0 }
end

test("config is valid, junk is refused", function()
	expect(Raids.ValidConfig(), "both raids")
	local bad = table.clone(CFG)
	bad.Bosses = { CFG.Bosses[1], CFG.Bosses[2] }
	expect(not RaidFight.Valid(bad), "the shares of the health add up to one")
	bad = table.clone(CFG)
	bad.Score = table.clone(CFG.Score)
	bad.Score.Points = {}
	expect(not RaidFight.Valid(bad), "every kind of point has a worth")
end)

test("the three champions come in turn and only the last one clears the raid", function()
	for _, coop in { false, true } do
		local s = start(coop)
		local seen, health = {}, 0
		local cleared = walk(s, 90, function()
			s.lives = 3
			local boss = s.fight and s.fight.boss
			if boss and seen[#seen] ~= boss.variant then
				table.insert(seen, boss.variant)
				health += boss.maxHp
				expectEq(RaidFight.View(s).Index, #seen, "the bar names him")
				for _, enemy in s.enemies do
					expect(enemy.kind ~= "Boss" or enemy == boss, "one boss at a time")
				end
				boss.hp = 0
			end
			return s.phase ~= "Playing"
		end)
		expect(cleared, "the raid ends")
		expectEq(s.result, "Cleared", "won")
		expectEq(table.concat(seen, " "), "HighRoller GrandMagistrate StormSovereign", "order")
		expectNear(health, CFG.Hp * (if coop then CFG.CoopHpMul else 1), 10, "all their health together")
		expectEq(RaidFight.View(s).AllLeft, 0, "nothing left")
		expectEq(s.wavesCompleted, 20, "worth the whole stage")
	end
end)

test("the next boss plays his own game with his own opener", function()
	local s = start(false)
	walk(s, 1)
	s.fight.boss.hp = 0
	local cuts, games = {}, {}
	walk(s, 40, function()
		s.lives = 3
		if s.fight.play then
			games[s.fight.play.kind] = true
		end
		for _, record in Match.TakeOut(s).A do
			if record.Phase == "cast" then
				cuts[record.Ability] = true
			end
		end
	end)
	expect(cuts.VerdictSeal and games.Laws, "his opener and his laws")
	expect(not cuts.ReelDrop and not games.Reels, "none of the first boss's")
end)

test("points: kills, merges, broken objects, a won task, the boss's health", function()
	local s = start(false)
	walk(s, 2)
	local score = s.fight.score
	local have = score.have
	RaidFight.Kill(s, CFG, "Brute")
	expectEq(score.have - have, P.Brute, "a brute")
	have = score.have
	s.merges = (s.merges or 0) + 2
	s.objectBreaks = 1
	walk(s, 0.1)
	expectEq(score.have - have, 2 * P.Merge + P.Object, "two merges and a broken object")
	score.need, score.at = 1e9, 1e9
	have = score.have
	s.fight.boss.hp = s.fight.boss.maxHp * 0.5
	walk(s, 0.1)
	expectEq(score.have - have, math.floor(0.28 * 0.5 * P.HealthSteps + 1e-9) * P.Health, "half of the first boss")
	s.board[1] = die(1, 1)
	expect(
		walk(s, 20, function()
			return s.fight.play ~= nil
		end),
		"a task comes"
	)
	have = score.have
	for _, want in s.fight.play.wants[1] do
		s.board[want.Cell] = die(want.Cell, want.Pip)
	end
	walk(s, 0.1)
	expectEq(score.have - have, P.Win, "the drums match")
end)

test("a full bar offers three cards to every player; the clock costs a life", function()
	local s = start(true)
	walk(s, 1)
	local score = s.fight.score
	expectEq(score.need, math.floor(CFG.Score.Need * CFG.Score.CoopMul + 0.5), "a duo needs more")
	RaidScore.Add(score, score.need)
	walk(s, 0.1)
	for seat = 1, 2 do
		local view = RaidFight.View(s, seat).Score
		expectEq(#view.Offer.Options, 3, "three cards")
		expectEq(view.Round, 2, "the next round runs")
	end
	expectEq(#RaidFight.View(s, 1).Score.Offer.Options, 3, "still there")
	expect(RaidFight.Pick(s, 1, 2), "seat one picks")
	expect(not RaidFight.Pick(s, 1, 2), "once")
	expect(RaidFight.View(s, 2).Score.Offer ~= nil, "the other seat still chooses")
	s.fight.score.at = 1e9
	walk(s, CFG.Score.Pick + 0.2)
	expectEq(#RaidFight.View(s, 2).Score.Rules, 1, "no answer takes the first card")
	local lives = s.lives
	score.at = s.lastNow
	local round = score.round
	walk(s, 0.1)
	expectEq(s.lives, lives - 1, "the clock ran out")
	expectEq(score.round, round, "the same bar again")
end)

test("every rule does what its card says", function()
	local function pick(id: string)
		local s = start(false)
		walk(s, 1)
		s.board[1], s.board[2], s.board[3] = die(1, 2), die(2, 2), die(3, 7)
		s.fight.score.offers[1] = { options = { id }, at = 1e9 }
		local before = {
			dmg = Match.ClassMul(s, Dice.Deck[1]),
			lives = s.lives,
			at = s.fight.score.at,
			crit = s.critBonus,
			mul = s.fight.score.mul,
		}
		expect(RaidFight.Pick(s, 1, 1), id)
		return s, before
	end
	local s, was = pick("Overdrive")
	expectNear(Match.ClassMul(s, Dice.Deck[1]), was.dmg * 1.25, 1e-6, "damage")
	s = pick("QuickHands")
	expectEq(s.ruleSpd, Rules.ById.QuickHands.Spd, "speed")
	s, was = pick("WeakPoint")
	expectEq(s.critBonus, was.crit + 60, "crit damage")
	s, was = pick("ExtraLife")
	expectEq(s.lives, was.lives + 1, "a life")
	s, was = pick("LongClock")
	expectEq(s.fight.score.at, was.at + 8, "this round")
	s, was = pick("BonusPoints")
	expectEq(s.fight.score.mul, was.mul + 0.25, "points")
	s = pick("FreeUpgrade")
	expectEq(s.board[1].pip + s.board[2].pip + s.board[3].pip, 13, "two pips, never above seven")
	s = pick("HeavyHands")
	Match.Tap(s, 1, "Boss", s.fight.boss.id)
	expectEq(s.fight.boss.brk, 2, "a tap counts twice")
	local rich, poor = pick("DeepWell"), start(false)
	walk(poor, 1)
	local a, b = rich.mp, poor.mp
	walk(rich, 10)
	walk(poor, 10)
	expect(rich.mp - a > (poor.mp - b) * 1.2, "more MP")
end)
