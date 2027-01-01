-- The raid's burning board (Rules/Burn): when a fire takes a pip, what puts it out, and that it never touches other runs.
local Server = game:GetService("ServerScriptService").Server
local Burn = require(Server.Rules.Burn)
local Board = require(Server.Rules.Board)
local Match = require(Server.Rules.Match)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)

local CFG = { From = 2, Every = 12, Seconds = 10, Max = 2, Shrine = "BoneShrine", ShrineMul = 0.5 }

local function fake()
	return {
		runId = 5,
		wave = 2,
		waveState = "Active",
		board = Board.New(),
		partner = { board = Board.New() },
		out = {},
	}
end
local function fires(seat)
	local n, at = 0, nil
	for cell in seat.burns or {} do
		n += 1
		at = cell
	end
	return n, at
end

test("fire: a die that stays loses one pip, then the fire is out; a die at 1 pip burns up", function()
	local s = fake()
	Burn.Tick(s, CFG, 0)
	local n, cell = fires(s)
	expectEq(n, 1, "one fire per board")
	expectEq(fires(s.partner), 1, "the partner's board burns too")
	s.board[cell] = { id = 1, type = Dice.Deck[1], pip = 3 }
	Burn.Tick(s, CFG, 1) -- the die arrived: its own 10 seconds start
	Burn.Tick(s, CFG, 7.5)
	expect(Burn.View(s)[1].H == true, "shown at full height before it hits")
	Burn.Tick(s, CFG, 10.5)
	expectEq(s.board[cell].pip, 3, "not yet: the clock began when the die came")
	Burn.Tick(s, CFG, 11)
	expectEq(s.board[cell].pip, 2, "one pip lost")
	expect(s.burns[cell] == nil, "the fire is spent")
	s.burns = { [cell] = { die = 1, at = 11.5 } }
	s.board[cell].pip = 1
	Burn.Tick(s, CFG, 11.5)
	expectEq(s.board[cell], false, "a die at 1 pip burns up")
end)

test("burn deadlines include pauses, reset on replacement and report genuine losses only", function()
	local s = fake()
	Burn.Tick(s, CFG, 0)
	local _, cell = fires(s)
	local id = Burn.View(s)[1].Id
	s.board[cell] = { id = 1, pip = 2 }
	Burn.Tick(s, CFG, 1)
	s.paused, s.pauseStart, s.pauseUntil = 5, 12, 15
	Burn.Tick(s, CFG, 7)
	local fire = Burn.View(s, s)[1]
	expectEq(fire.Id, id)
	expectEq(fire.At, 19)
	s.board[cell] = { id = 2, pip = 1 }
	Burn.Tick(s, CFG, 8)
	expectEq(Burn.View(s, s)[1].At, nil)
	s.waveState = "Prep"
	s.lastNow = 18
	Burn.Tick(s, CFG, 18)
	local list, ended = Burn.View(s, s)
	expectEq(list, nil)
	expectEq(ended[1].Id, id)
	expectEq(ended[1].Result, "PipLost")
	local _, empty = Burn.View(s.partner, s)
	expectEq(empty, nil)
	s.lastNow = 19.1
	local _, old = Burn.View(s, s)
	expectEq(old, nil)
end)

test("a douse names the exact retired fire and never reclassifies an empty cell", function()
	local s = fake()
	Burn.Tick(s, CFG, 0)
	local fire = Burn.View(s)[1]
	s.lastNow = 1
	Burn.Douse(s, fire.C, s.lastNow)
	Burn.Douse(s, fire.C, s.lastNow)
	local list, ended = Burn.View(s, s)
	expectEq(list, nil)
	expectEq(#ended, 1)
	expectEq(ended[1].Id, fire.Id)
	expectEq(ended[1].Result, "Douse")
end)

test("fire: only in waves from From on, never more than Max, faster while the shrine stands", function()
	local s = fake()
	s.wave = 1
	Burn.Tick(s, CFG, 0)
	expectEq(fires(s), 0, "wave 1 is calm")
	s.wave, s.waveState = 2, "Prep"
	Burn.Tick(s, CFG, 1)
	expectEq(fires(s), 0, "no new fire between waves")
	s.waveState = "Active"
	Burn.Tick(s, CFG, 2)
	Burn.Tick(s, CFG, 8.5)
	expectEq(fires(s), 1, "the next one is 12 seconds away")
	s.objects = { { ability = "BoneShrine" } }
	Burn.Tick(s, CFG, 9)
	expectEq(fires(s), 2, "the shrine halves the wait")
	for cell = 1, 15 do -- keep every fire alive
		if s.burns[cell] then
			s.burns[cell].at = 1e9
		end
	end
	Burn.Tick(s, CFG, 30)
	expectEq(fires(s), 2, "Max holds")
end)

test("match: a merge on the burning cell puts it out; the raid burns, an ordinary run never does", function()
	local mod = Config.List[1].Modifier
	expect(Burn.Valid(mod.Burn), "valid config")
	expect(not Burn.Valid({}) and not Burn.Valid(nil), "junk is refused")
	local state = Match.New(7, Random.new(3), 0, Dice.Deck, Dice.Deck)
	state.board[1] = { id = 91, type = Dice.Deck[1], pip = 2, cd = 0, hits = 0 }
	state.board[2] = { id = 92, type = Dice.Deck[1], pip = 2, cd = 0, hits = 0 }
	state.burns = { [1] = { at = 9 }, [2] = { at = 9 } }
	expect(Match.TryMerge(state, 1, 2, 1), "merged")
	expect(state.burns[2] == nil and state.burns[1] ~= nil, "only the cell the merge landed on is out")

	local function run(raid: boolean): boolean
		local s = Match.New(7, Random.new(3), 0, Dice.Deck, Dice.Deck)
		if raid then
			s.stage = Config.List[1].Stage
			Match.SetModifier(s, mod)
		end
		s.lives = 1e6
		for t = 1, 1200 do
			Match.Step(s, t * 0.25)
			if s.fight then -- the street burns once the boss has lost a third of his health
				s.enemies[1].hp = s.enemies[1].maxHp * 0.6
			end
			if Burn.View(s) then
				return true
			end
		end
		return false
	end
	expect(run(true), "the raid's board catches fire")
	expect(not run(false), "a plain run has no fire")
end)
