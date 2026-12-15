-- Epic movesets E01-E03, E11-E14: data sound, texts generated with numbers, every tier's main row fires, the capstone exists.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipText = require(game:GetService("ReplicatedStorage").Shared.PipText)

local DT = 0.1
local DICE = { "E01", "E02", "E03", "E11", "E12", "E13", "E14" }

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
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = 0.001,
		spawnAt = state.lastNow - dist / 0.001,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function fired(state, mv: string): number
	local n = 0
	for _, rec in state.out.F do
		if rec.Mv == mv then
			n += 1
		end
	end
	return n
end

local function wordsOf(s: string): number
	local n = 0
	for _ in string.gmatch(s, "%S+") do
		n += 1
	end
	return n
end

test("every Epic entry validates", function()
	for _, id in DICE do
		expect(Data.Dice[id] ~= nil, id .. " has an entry")
		expectEq(#Moveset.ValidateDef(id, Data.Dice[id]), 0, id .. " is sound")
	end
end)

test("pip rows are generated, carry numbers, and pip 7 has a capstone", function()
	for _, id in DICE do
		local def = Data.Dice[id]
		local rows = PipText.tiers(def, Data.Tags)
		for _, tier in { "pip3", "pip5", "pip7" } do
			expect(rows[tier] and string.find(rows[tier], "%d"), id .. "." .. tier .. " shows a number")
			expect(wordsOf(rows[tier]) <= 30, id .. "." .. tier .. " is within 30 words: " .. rows[tier])
		end
		expect(def.capstone and #def.capstone.moves >= 1, id .. " has a capstone move")
		print(id, rows.pip3, "|", rows.pip5, "|", rows.pip7)
	end
end)

-- Fires every row of the die at its pip in a crowded lane and reports which moves marked.
local function smoke(id: string, setup: any?)
	local state = newState()
	local die = place(state, 5, id, 7)
	place(state, 6, "C01", 3)
	place(state, 7, "C02", 3)
	place(state, 8, id, 7)
	local seat = Match.Seat(state, 1)
	seat.mp = 1e6
	for i = 1, 5 do
		addEnemy(state, "Grunt", 1e9, 15 + i * 6)
	end
	addEnemy(state, "Boss", 1e9, 30)
	if setup then
		setup(state, seat, die)
	end
	runFor(state, 45)
	return state, seat, die
end

local function main(id: string): { string }
	local list = {}
	for _, move in Data.Dice[id].moves do
		if move.on ~= "Passive" then
			table.insert(list, move.id)
		end
	end
	return list
end

test(
	"a deterministic run fires the pip 3, 5 and 7 rows of each die that does not need a trigger the sim cannot give",
	function()
		-- Cd / Nth / Hit / Atk / Crit-free rows fire on their own; Kill, Clear, Summon, Merge, PU, Lane, Tap are driven below.
		local selfFiring = {
			E01 = { "spiral", "beast" },
			E03 = { "well" },
			E12 = { "pull", "bind", "soullink" },
			E13 = { "heads", "tails" },
			E14 = { "spark", "twin", "overclock" },
			E11 = { "sweep", "feast" },
			E02 = { "echo" },
		}
		for id, ids in selfFiring do
			local state = smoke(id)
			for _, mid in ids do
				expect(fired(state, id .. "." .. mid) > 0, id .. "." .. mid .. " fired")
			end
		end
	end
)

test("event rows fire: Kill, Summon, Merge, PU, Lane", function()
	for id, mid in { E01 = "pool", E11 = "reap", E12 = "jump" } do
		local state = newState()
		place(state, 5, id, 7)
		addEnemy(state, "Grunt", 1, 20)
		runFor(state, 20)
		expect(fired(state, id .. "." .. mid) > 0, id .. "." .. mid .. " fired on a kill")
	end
	local state = newState()
	place(state, 5, "E02", 7)
	Match.Seat(state, 1).mp = 1e6
	addEnemy(state, "Grunt", 1e9, 20)
	expect(Match.TrySummon(state, 1), "summon")
	expect(fired(state, "E02.rise") > 0, "E02.rise on summon")
	local state2 = newState()
	place(state2, 5, "E02", 7)
	place(state2, 1, "C06", 1)
	place(state2, 2, "C06", 1)
	expect(Match.TryMerge(state2, 1, 2, 1), "merge")
	expect(fired(state2, "E02.surge") > 0, "E02.surge on a merge")
	local state3 = newState()
	place(state3, 1, "E14", 3)
	place(state3, 2, "E14", 3)
	expect(Match.TryMerge(state3, 1, 2, 1), "merge")
	expect(fired(state3, "E14.merge") > 0, "E14.merge on a merge")
	local state4 = newState()
	place(state4, 5, "E13", 7)
	Match.Seat(state4, 1).mp = 1e6
	expect(Match.TryPowerUp(state4, "C01", 1), "power up")
	expect(fired(state4, "E13.refund") > 0, "E13.refund on a power up")
	local state5 = newState()
	place(state5, 5, "E03", 7)
	local e = addEnemy(state5, "Grunt", 1e9, 5)
	e.speed = 20
	e.spawnAt = state5.lastNow - 5 / 20
	runFor(state5, 12)
	expect(fired(state5, "E03.rescue") > 0, "E03.rescue when the lead enemy nears the end")
end)

test("the Tap capstones cast at pip 7, not below", function()
	for id, mid in { E01 = "sky", E03 = "throw", E13 = "vow", E11 = "harvest" } do
		for _, pip in { 5, 7 } do
			local state = newState()
			place(state, 5, id, pip)
			local foe = addEnemy(state, "Grunt", 1e9, 20)
			addEnemy(state, "Boss", 1e9, 30)
			local seat = Match.Seat(state, 1)
			seat.meters = { [id] = { souls = 5 } }
			seat.mp = 1e6
			state.lastNow += 3
			local ok = Match.TryCast(state, id, 1, if id == "E03" then { enemy = foe.id } else nil)
			expectEq(ok, pip == 7, id .. "." .. mid .. " cast at pip " .. pip)
			if ok then
				expect(fired(state, id .. "." .. mid) > 0, id .. "." .. mid .. " marked")
			end
		end
	end
end)
