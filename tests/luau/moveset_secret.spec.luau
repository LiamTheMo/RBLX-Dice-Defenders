-- Secret dice movesets (S01 Dawn Form, S02 Doom Crown): Validate, generated text, and a deterministic smoke run of each tier.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipAbilities = require(Shared.PipAbilities)

local DT, STILL, HUGE = 0.1, 0.001, 1e12
local IDS = { "S01", "S02" }

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip)
	local seat = Match.Seat(state, 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip
	return seat.board[cell]
end

local function addEnemy(state, kind, hp, dist)
	local e = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, e)
	return e
end

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function count(state, mv: string)
	local n = 0
	for _, rec in state.out.F do
		if rec.Mv == mv then
			n += 1
		end
	end
	return n
end

test("both Secret dice validate and have no placeholder tier", function()
	for _, id in IDS do
		expect(Data.Dice[id] ~= nil, id .. " has an entry")
		expectEq(#Moveset.ValidateDef(id, Data.Dice[id]), 0, id .. " validates")
		local row = PipAbilities.Dice[id]
		for _, key in { "pip3", "pip5", "pip7", "evo1", "evo2" } do
			expect(row[key] ~= nil and row.Source[key] == "data", id .. "." .. key .. " is generated from data")
			expect(string.find(row[key], "%d") ~= nil, id .. "." .. key .. " has a number: " .. row[key])
		end
		expect(string.find(row.pip7, "All earlier", 1, true) ~= nil, id .. " pip 7 carries the capstone scale")
		local cap = false
		for _, m in Data.Dice[id].moves do
			cap = cap or (m.pip == 7 and m.on == "Tap")
		end
		expect(cap, id .. " has a Tap capstone move")
	end
end)

test(
	"S01: pip 3 kindle chains and burns, sunbeam needs pip 5, Sunrise stuns the lane and (Evo 1) restores a life",
	function()
		local state = newState()
		place(state, 5, "S01", 3)
		for i = 1, 4 do
			addEnemy(state, "Grunt", HUGE, 30 + i)
		end
		runFor(state, 8)
		expect(count(state, "S01.kindle") >= 1, "kindle fired at pip 3")
		expectEq(count(state, "S01.sunbeam"), 0, "no sunbeam below pip 5")
		local s5 = newState()
		place(s5, 5, "S01", 5)
		addEnemy(s5, "Grunt", HUGE, 30)
		runFor(s5, 14)
		expect(count(s5, "S01.sunbeam") >= 1, "sunbeam fired at pip 5")
		local s7 = newState()
		place(s7, 5, "S01", 7)
		Match.SetEvo(s7, 1, { S01 = 1 })
		local e = addEnemy(s7, "Grunt", HUGE, 30)
		local boss = addEnemy(s7, "Boss", HUGE, 31)
		Match.Seat(s7, 1).lives = Match.Seat(s7, 1).lives - 1
		local before = Match.Seat(s7, 1).lives
		expect(Match.TryCast(s7, "S01", 1), "Sunrise cast")
		runFor(s7, DT)
		expect((e.stunUntil or 0) > s7.lastNow, "grunt stunned")
		expect((boss.stunUntil or 0) <= s7.lastNow, "boss never stunned")
		expect(boss.hp < HUGE, "boss still loses its small share")
		expect(Match.Seat(s7, 1).lives > before, "Evo 1 restored a life")
		expect(count(s7, "S01.sunrise") == 1, "one marker")
		local pip3 = newState()
		place(pip3, 5, "S01", 3)
		addEnemy(pip3, "Grunt", HUGE, 30)
		expect(Match.TryCast(pip3, "S01", 1) == false, "no Sunrise below pip 7")
	end
)

test("S01: a boss spawn is sealed by glare at pip 5+", function()
	local state = newState()
	place(state, 5, "S01", 5)
	local boss = addEnemy(state, "Boss", HUGE, 10)
	Match.Fire(state, "Spawn", 1, { enemy = boss })
	expect(count(state, "S01.glare") == 1, "glare marker")
end)

test("S02: doom on a leak, raise on every 5th kill, Arise + army at pip 7 (kept behaviour)", function()
	local state = newState()
	place(state, 5, "S02", 5)
	local grunt = addEnemy(state, "Grunt", HUGE, 30)
	Match.Fire(state, "Leak", 1, { enemy = grunt })
	expect(count(state, "S02.doom") == 1, "doom fired at pip 3+")
	expect(grunt.hp < HUGE, "doom took current health")
	for i = 1, 5 do
		local d = addEnemy(state, "Grunt", 1, 20)
		d.hp = 0
		Match.Fire(state, "KillA", 1, { enemy = d })
	end
	expect(count(state, "S02.raise") == 1 and #state.shadows == 1, "a shadow is raised")
	local s7 = newState()
	place(s7, 5, "S02", 7)
	local dead = addEnemy(s7, "Grunt", 1, 40)
	dead.maxHp = 2000
	addEnemy(s7, "Grunt", HUGE, 20)
	expect(Match.TryCast(s7, "S02", 1), "Arise cast")
	runFor(s7, DT)
	expect(count(s7, "S02.army") == 1, "army strike")
	local low = newState()
	place(low, 5, "S02", 3)
	addEnemy(low, "Grunt", HUGE, 30)
	expect(Match.TryCast(low, "S02", 1) == false, "no Arise below pip 7")
end)

test("S02: decree weakens a spawning boss; Evo 1 raises a shadow every wave", function()
	local state = newState()
	place(state, 5, "S02", 3)
	local boss = addEnemy(state, "Boss", HUGE, 10)
	Match.Fire(state, "Spawn", 1, { enemy = boss })
	expect(count(state, "S02.decree") == 1, "decree marker")
	local evo = newState()
	place(evo, 5, "S02", 7)
	Match.SetEvo(evo, 1, { S02 = 1 })
	addEnemy(evo, "Grunt", HUGE, 30)
	Match.Fire(evo, "Wave", 1, nil)
	expect(count(evo, "S02.legion") == 1 and #evo.shadows == 1, "legion raised a shadow")
	local no = newState()
	place(no, 5, "S02", 7)
	Match.Fire(no, "Wave", 1, nil)
	expectEq(count(no, "S02.legion"), 0, "no legion at Evo 0")
end)
