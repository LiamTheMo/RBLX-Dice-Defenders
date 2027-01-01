-- The raid as one boss fight (Rules/RaidFight + Match): the boss stands, his cuts take pips from dice that stay, dice may step aside, he is
-- open after a loop, the domain clash, the ways it ends.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local RaidFight = require(Server.Rules.RaidFight)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
require(game:GetService("ServerStorage").TestSupport.PilotKits).Use(require(Server.Config.Movesets)) -- the test kits, not the live ones

local RAID = Config.List[3]
local CFG = RAID.Modifier.Fight

local function start(coop: boolean?, change: any?)
	local s = Match.New(7, Random.new(3), 0, Dice.Deck, if coop then Dice.Deck else nil)
	s.stage = RAID.Stage
	local mod = table.clone(RAID.Modifier)
	mod.Burn = nil
	mod.Fight = table.clone(CFG)
	for key, value in change or {} do
		mod.Fight[key] = value
	end
	Match.SetModifier(s, mod)
	s.t = 0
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
	expect(RaidFight.Valid(CFG), "the raid's own numbers")
	local bad = table.clone(CFG)
	bad.Phases = { table.clone(CFG.Phases[2]) }
	expect(not RaidFight.Valid(bad), "the first phase starts at full health")
end)

test("the boss is there at once, alone, and never walks or slips", function()
	for _, coop in { false, true } do
		local s = start(coop)
		walk(s, 6)
		expectEq(#s.enemies, 1, "one boss, no wave mobs")
		local boss = s.enemies[1]
		expectEq(boss.maxHp, CFG.Hp * (if coop then CFG.CoopHpMul else 1), "his health")
		local at = boss.dist
		expect(not coop or at >= Layout.CoopJunction, "both players' dice reach him")
		boss.hp = boss.maxHp
		walk(s, 60, function()
			boss.hp = boss.maxHp
			s.lives = 3
		end)
		expect(math.abs(boss.dist - at) < 0.01, "still at his place a minute later")
	end
end)

test("a marked cell costs the die on it one pip; a die that stepped aside keeps its pips", function()
	local s = start(true)
	walk(s, 5)
	local cut
	walk(s, 40, function()
		s.enemies[1].hp = s.enemies[1].maxHp
		cut = s.fight.cuts[1]
		return cut ~= nil
	end)
	local view = RaidFight.View(s).Cuts[1]
	expectEq(#view.Cells, #cut.cells, "shown to the players")
	expect(view.At - s.t > CFG.Phases[1].Warn - 0.3, "early enough to move")
	for _, seat in { s, s.partner } do
		seat.board = Board.New()
	end
	local a, b = cut.cells[1], cut.cells[2]
	local free
	for cell = 1, 15 do
		free = free or (if table.find(cut.cells, cell) then nil else cell)
	end
	s.board[a], s.board[b], s.partner.board[a] = die(901, 3), die(902, 3), die(903, 1)
	local merges = s.merges or 0
	expect(Match.TryMerge(s, a, free, 1), "a die may step to an empty cell")
	expect(not s.board[a] and s.board[free].id == 901, "it stands there now")
	expectEq(s.merges or 0, merges, "a step is no merge")
	expect(not Match.TryMerge(s, a, free, 1), "nothing to move from an empty cell")
	walk(s, CFG.Phases[1].Warn + 0.2)
	expectEq(s.board[free].pip, 3, "out of the way: unhurt")
	expectEq(s.board[b].pip, 2, "stayed: one pip less")
	expectEq(s.partner.board[a], false, "a die at one pip is cut down, on the partner's board too")
	local hits = 0
	for _, record in s.out.A do
		if record.Ability == "SeveringLine" and record.Phase == "cast" and record.Info.CutHit then
			hits += 1
		end
	end
	expectEq(hits, 2, "one damaging cut per affected board")
end)

test("his curses walk the lane from the second phase on, in the Cursed School look", function()
	local s = start()
	local look
	walk(s, 20, function()
		s.lives = 3
		if s.enemies[1] then
			s.enemies[1].hp = s.enemies[1].maxHp * 0.6
		end
		for _, record in s.out.S do
			look = if record.Kind ~= "Boss" then record.Look else look
		end
		return look ~= nil
	end)
	expect(look and string.find(look, "^W4") ~= nil, "a World 4 model: " .. tostring(look))
end)

test("only the raid lets a die step to an empty cell, and a locked die stays", function()
	local s = Match.New(7, Random.new(3), 0, Dice.Deck)
	s.board[1] = die(1, 2)
	expect(not Match.TryMerge(s, 1, 2, 1), "a normal run refuses")
	expect(s.board[1] and not s.board[2], "unchanged")
	s.board[1].lockedBy = 5
	expect(not Board.Move(s.board, 1, 2), "locked")
	expect(not Board.Move(s.board, 1, 16) and not Board.Move(s.board, 1.5, 2), "bad cells")
end)

test("after his last cut he is open and takes the raised damage", function()
	local s = start()
	local boss
	expect(
		walk(s, 40, function()
			boss = s.enemies[1]
			if boss then
				boss.hp = boss.maxHp
			end
			return boss and boss.openUntil ~= nil
		end),
		"he reels"
	)
	expect(RaidFight.View(s).OpenUntil ~= nil, "the players see it")
	s.board = Board.New()
	s.board[1] = die(1, 1)
	s.board[1].cd = 0
	s.critChance = 0
	local function hit(): number
		s.board[1].cd = 0
		boss.hp = boss.maxHp
		walk(s, 0.1)
		return boss.maxHp - boss.hp
	end
	local raised = hit()
	boss.openUntil = 0
	expect(math.abs(raised / hit() - CFG.OpenMul) < 0.05, "times OpenMul")
end)

test("domain clash: enough merges open him, too few cost a life", function()
	for _, win in { true, false } do
		local s = start(true)
		walk(s, 5)
		s.enemies[1].hp = s.enemies[1].maxHp * (1 - CFG.Phases[1].ClashAt - 0.01)
		expect(
			walk(s, 40, function()
				return s.fight.clash ~= nil
			end),
			"it comes"
		)
		expectEq(RaidFight.View(s).Clash.Need, CFG.Clash.Need * 2, "both players' share")
		if win then
			s.merges = (s.merges or 0) + 1
			s.partner.merges = (s.partner.merges or 0) + CFG.Clash.Need * 2 - 1
		end
		walk(s, CFG.Clash.Seconds + 0.3)
		expectEq(s.fight.clash, nil, "over")
		expectEq(RaidFight.View(s).ClashWon, win, "the closing cue uses the actual outcome")
		expectEq(s.lives, if win then RAID.Modifier.Lives else RAID.Modifier.Lives - 1, "lives")
		expectEq(s.enemies[1].openUntil ~= nil, win, "open only when won")
	end
end)

test("his health is the run's waves; his death clears it, his patience loses it", function()
	local s = start()
	walk(s, 5)
	s.enemies[1].hp = s.enemies[1].maxHp * 0.5
	walk(s, 0.1)
	expectEq(s.wavesCompleted, 10, "half his health = ten of the stage's twenty waves")
	s.enemies[1].hp = 0
	walk(s, 0.2)
	expectEq(s.phase, "Playing", "he falls first")
	expectEq(#s.enemies + #s.pending, 0, "nothing is left that could take a life")
	walk(s, 3)
	expectEq(s.result, "Cleared")
	expectEq(s.wavesCompleted, 20)
	expectEq(RaidFight.View(s).Left, 0, "the results still know him")
	local late = start(false, { Seconds = 60, Hp = 1e14 })
	walk(late, 70, function()
		late.lives = 3
	end)
	expectEq(late.result, "Lost")
	local gone = start()
	walk(gone, 5)
	gone.enemies[1].hp = 0
	walk(gone, 0.2)
	Match.Finish(gone, "Aborted")
	expectEq(gone.result, "Cleared", "who leaves while he falls has won")
	expectEq(gone.wavesCompleted, 20)
end)

test("moves that cut a share of health do PctMul of it to the raid boss", function()
	local function lost(mul: number): number
		local s = start(false, { PctMul = mul, First = 60 })
		walk(s, 6)
		local boss = s.enemies[1]
		boss.maxHp, boss.hp = 1e15, 1e15 -- the die's own hits do not count here
		s.board[1] = { id = 900, type = "S03", pip = 1, cd = 0, hits = 0 } -- every 15th hit cuts 2.5%
		walk(s, 40)
		return 1 - boss.hp / boss.maxHp
	end
	local full, tenth = lost(1), lost(0.1)
	expect(full > 0.02, "the cut landed: " .. full)
	expect(math.abs(tenth / full - 0.1) < 0.01, "a tenth of it: " .. tenth / full)
end)

test("Co-op: his openers and the visiting bosses reach both boards", function()
	local s = start(true)
	local casts, guests = { 0, 0 }, { 0, 0 }
	walk(s, 60, function()
		s.lives = 3
		if s.enemies[1] then
			s.enemies[1].hp = s.enemies[1].maxHp * 0.6
		end
		for _, record in s.out.A do
			if record.Ability == CFG.Phases[2].Openers[1] and record.Phase == "cast" and not record.Info.Cancelled then
				casts[record.Info.Seat] += 1
			end
		end
		for _, record in s.out.S do
			if record.Kind == "Boss" and record.Id ~= s.fight.boss.id then
				guests[record.Seat or 1] += 1
			end
		end
		table.clear(s.out.A)
		table.clear(s.out.S)
	end)
	expect(casts[1] > 0 and casts[1] == casts[2], "the same strikes on both boards")
	expect(guests[1] > 0 and guests[1] == guests[2], "the same visitors on both lanes")
end)

test("World 4 bosses visit in turn, weak, from the second phase on, and cast", function()
	local s = start()
	local looks, casts = {}, 0
	local ids = {}
	local function each()
		s.lives = 3
		for _, record in s.out.S do
			if record.Kind == "Boss" and record.Id ~= s.enemies[1].id then
				table.insert(looks, record.Look)
				ids[record.Id] = true
				expectEq(record.MaxHp, math.floor(CFG.Hp * CFG.Guests.HpShare), "little health")
			end
		end
		for _, record in s.out.A do
			casts += if ids[record.Id] and record.Phase == "cast" then 1 else 0
		end
		table.clear(s.out.S)
		table.clear(s.out.A)
	end
	walk(s, 20, each)
	expectEq(#looks, 0, "none in the first phase")
	s.enemies[1].hp = s.enemies[1].maxHp * 0.6
	walk(s, CFG.Guests.Every * 2 + 5, each)
	expectEq(table.concat(looks, " "), "W4B1 W4B2 W4B3", "in turn")
	expect(casts > 0, "with their own abilities")
	expect(s.enemies[1].standing ~= nil and s.fight.boss == s.enemies[1], "the Emperor is still the fight")
end)
