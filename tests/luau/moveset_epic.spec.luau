-- Epic movesets E04, E01, E07, E11: data sound, texts generated with numbers, every tier's main row fires, the capstone exists.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipText = require(game:GetService("ReplicatedStorage").Shared.PipText)

local DT = 0.1
local DICE = { "E04", "E01", "E07", "E11" }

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
		local top = false -- pip 7 is the scale plus a pip 7 row (a capstone move or a move authored there)
		for _, move in def.moves do
			top = top or (move.pip == 7 and move.evo == nil)
		end
		expect(def.capstone ~= nil and def.capstone.scale ~= nil and top, id .. " has a capstone move")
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
			E04 = { "spiral", "beast" },
			E07 = { "well" },
			E11 = { "touch", "unmake" },
			E01 = { "echo" },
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
	for id, mid in { E04 = "pool", E11 = "stitch" } do
		local state = newState()
		place(state, 5, id, 7)
		addEnemy(state, "Grunt", 1, 20)
		runFor(state, 20)
		expect(fired(state, id .. "." .. mid) > 0, id .. "." .. mid .. " fired on a kill")
	end
	local state = newState()
	place(state, 5, "E01", 7)
	Match.Seat(state, 1).mp = 1e6
	addEnemy(state, "Grunt", 1e9, 20)
	expect(Match.TrySummon(state, 1), "summon")
	expect(fired(state, "E01.rise") > 0, "E01.rise on summon")
	local state2 = newState()
	place(state2, 5, "E01", 7)
	place(state2, 1, "C06", 1)
	place(state2, 2, "C06", 1)
	expect(Match.TryMerge(state2, 1, 2, 1), "merge")
	expect(fired(state2, "E01.surge") > 0, "E01.surge on a merge")
	local state5 = newState()
	place(state5, 5, "E07", 7)
	local e = addEnemy(state5, "Grunt", 1e9, 5)
	e.speed = 20
	e.spawnAt = state5.lastNow - 5 / 20
	runFor(state5, 12)
	expect(fired(state5, "E07.rescue") > 0, "E07.rescue when the lead enemy nears the end")
end)

test("the Taps cast from their own pip, not below", function()
	for id, mid in { E04 = "sky", E07 = "throw", E11 = "remold" } do
		local tapPip = 0
		for _, move in Data.Dice[id].moves do
			tapPip = if move.id == mid then move.pip else tapPip
		end
		expectEq(tapPip, ({ E04 = 5, E07 = 1, E11 = 7 })[id], id .. "." .. mid .. " pip")
		for _, pip in { math.max(1, tapPip - 1), tapPip, 7 } do
			local state = newState()
			place(state, 5, id, pip)
			local foe = addEnemy(state, "Grunt", 1e9, 20)
			addEnemy(state, "Boss", 1e9, 30)
			local seat = Match.Seat(state, 1)
			seat.meters = { [id] = { souls = 5 } }
			seat.mp = 1e6
			state.lastNow += 3
			local ok = Match.TryCast(state, id, 1, if id == "E07" or id == "E11" then { enemy = foe.id } else nil)
			expectEq(ok, pip >= tapPip, id .. "." .. mid .. " cast at pip " .. pip)
			if ok then
				expect(fired(state, id .. "." .. mid) > 0, id .. "." .. mid .. " marked")
			end
		end
	end
end)
