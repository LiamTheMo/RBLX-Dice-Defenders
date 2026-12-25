-- Legendary movesets L07, L04 (Shared/Movesets/Legendary): every entry validates, every pip row shows numbers within the word limits,
-- the pip 7 row has a capstone, every move fires at its pip (and nothing below it) in a deterministic smoke run, and the die
-- specific rules that matter (boss handling, Lane / Cd / Tap, ).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)

local IDS = { "L07", "L04" }
local DT = 0.1
local STILL = 0.001
local HUGE = 1e12

local function newState(coop: boolean?)
	local state = Match.New(1, Random.new(11), 0, Dice.Deck, if coop then Dice.Deck else nil)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, index)
	local seat = Match.Seat(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
	seat.board[cell].cd = math.huge -- the die's own shots stay quiet unless a test wants them
	return seat.board[cell]
end

local function addEnemy(state, kind, hp, dist, seat)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = seat or 1,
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

-- Marker names fired for the die `id`: { [moveId] = count }.
local function fired(state, id: string): { [string]: number }
	local out = {}
	for _, rec in state.out.F do
		if rec.Mv and rec.Type == id then
			local name = rec.Mv:sub(#id + 2)
			out[name] = (out[name] or 0) + 1
		end
	end
	return out
end

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

-- A lane with a mix of enemies: tough ones at several distances, a boss, and many 1-hp ones so kills happen.
local function populate(state)
	for i = 1, 8 do
		addEnemy(state, "Grunt", HUGE, 10 + i * 10)
	end
	addEnemy(state, "Brute", HUGE, 60)
	addEnemy(state, "Boss", HUGE, 70)
	-- frail ones in front: the die's own shots kill them (Kill moves, kind filters)
	for i, kind in { "Grunt", "Brute", "Boss", "Grunt", "Brute", "Boss" } do
		addEnemy(state, kind, 1, 112 + i)
	end
end

-- Plays one die for `secs` with its own shots on (it attacks), at the given pip / evolution, in Co-op (so Ally and Mate work).
local function play(id: string, pip: number, evo: number?, secs: number, setup: any?)
	local state = newState(true)
	Match.SetEvo(state, 1, { [id] = evo or 0 })
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, id, pip)
	die.cd = 0
	-- a full board of other dice, so Row / Col / Board / Types conditions and Mimic / Rotate have something to act on
	for cell = 1, 15 do
		if cell ~= 5 then
			place(state, cell, ({ "C01", "C02", "C03", "C04", "C05" })[cell % 5 + 1], 3)
		end
	end
	populate(state)
	state.critChance = 1 -- every shot crits: the Crit moves fire
	if setup then
		setup(state, die)
	end
	runFor(state, secs)
	return state, die
end

-- Events that no shot or timer raises are fired by hand, as Match does at the real moment.
local fireOnce
local function fireEvents(state, def)
	local boss, any = nil, nil
	for _, e in state.enemies do
		any = any or e
		if e.kind == "Boss" then
			boss = e
		end
	end
	for _, move in def.moves do
		for _ = 1, (move.every or 1) * (if move.chance then 20 else 1) do
			fireOnce(state, move, boss, any)
		end
	end
end

function fireOnce(state, move, boss, any)
	do
		local on = move.on
		if on == "Ally" then
			Match.Fire(state, move.of, 2, { enemy = any, cell = 1 })
		elseif on == "Spawn" then
			Match.Fire(state, "Spawn", 1, { enemy = if move.kinds and move.kinds.Boss then boss else any })
		elseif on == "Leak" or on == "KillA" then
			Match.Fire(state, on, 1, { enemy = any })
		elseif on == "Summon" or on == "MergeA" then
			Match.Fire(state, on, 1, { cell = 5 })
		elseif on == "Wave" or on == "Clear" or on == "PU" then
			Match.Fire(state, on, 1, nil)
		end
	end
end

test("every Legendary entry validates and covers each tier (evo 1 for all, evo 2 only for L07)", function()
	for _, id in IDS do
		local def = Data.Dice[id]
		expect(def ~= nil, id .. " has an entry")
		expectEq(#Moveset.ValidateDef(id, def), 0, id .. ": " .. table.concat(Moveset.ValidateDef(id, def), "; "))
		local pips, evo, taps = {}, {}, 0
		for _, move in def.moves do
			pips[move.pip] = true
			if move.evo then
				evo[move.evo] = true
			end
			for _, e in move.effects or {} do
				if e.evo then
					evo[e.evo] = true
				end
			end
			if move.on == "Tap" then
				taps += 1
			end
		end
		expect(pips[3] and pips[5] and pips[7], id .. " has rows at pip 3, 5 and 7")
		expect(evo[1], id .. " has an Evo 1 row")
		expectEq(
			evo[2] == true,
			id == "L07",
			id .. " carries Evo 2 data only for L07 (dormant: Legendary has one stage)"
		)
		-- pip 7 is the scale plus a pip 7 row (pips[7] above); the capstone may add no move of its own
		expect(def.capstone ~= nil and def.capstone.scale ~= nil, id .. " has a capstone")
		expect(taps <= 1, id .. " has at most one Tap")
	end
end)

test("every pip row shows numbers, stays within the word limits, and the pip 7 row carries the capstone", function()
	for _, id in IDS do
		local e = PipAbilities.Dice[id]
		expect(e.legacy == nil, id .. " is not a legacy row")
		for _, key in { "pip3", "pip5", "pip7", "evo1", "evo2" } do
			local text = e[key]
			if text then
				expectEq(e.Source[key], "data", id .. "." .. key .. " is generated from the data")
				expect(digits(text), id .. "." .. key .. " has a number: " .. text)
				expect(PipText.words(text) <= 30, id .. "." .. key .. " is over 30 words: " .. text)
			end
		end
		expect(e.evo1 ~= nil, id .. " has the evo1 row")
		expectEq(e.evo2, nil, id .. " shows no evo2 row: Legendary has one evolution")
		expect(e.pip7:find("^All earlier effects") ~= nil, id .. " pip7 starts with the capstone scale: " .. e.pip7)
		for _, move in Data.Dice[id].moves do
			local line = PipText.line(move, Data.Tags)
			expect(digits(line) and PipText.words(line) <= 14, id .. "." .. move.id .. ": " .. line)
		end
	end
end)

test("smoke: below pip 3 nothing fires; at pip 7 every non-passive row fires (evo rows at their stage)", function()
	for _, id in IDS do
		local def = Data.Dice[id]
		local low, lowDie = play(id, 2, 2, 20)
		fireEvents(low, def)
		runFor(low, 1)
		-- evolution rows are permanent upgrades (on at any pip) and a Tap opens a tier earlier per stage (auto ult is off here)
		local allowed = {}
		for _, move in def.moves do
			if move.evo or (move.on == "Tap" and Data.TapPip(move, 2) <= 2) then
				allowed[move.id] = true
			end
		end
		for name in fired(low, id) do
			expect(allowed[name], id .. "." .. name .. " fired at pip 2")
		end
		expect(lowDie.pip == 2, id .. " stayed pip 2")

		local state = play(id, 7, 2, 60, function(s)
			-- a tap die is cast by hand (Auto Ultimate stays off so the smoke run is the same everywhere)
			for _, move in def.moves do
				if move.on == "Tap" then
					s.tapId = id
				end
			end
		end)
		for _, move in def.moves do
			if move.on == "Tap" then
				local seat = Match.Seat(state, 1)
				seat.meters = seat.meters or {}
				seat.meters[id] = seat.meters[id] or {}
				if move.need then
					seat.meters[id][move.need.key] = def.meters[move.need.key].max
				end
				seat.castAt, seat.castGap = {}, 0
				expect(Match.TryCast(state, id, 1), id .. "." .. move.id .. " casts")
			end
		end
		fireEvents(state, def)
		runFor(state, 2)
		local got = fired(state, id)
		for _, move in def.moves do
			if move.on ~= "Passive" and move.on ~= "Merged" then
				expect(got[move.id] ~= nil, id .. "." .. move.id .. " fired at pip 7")
			end
		end
	end
end)

test("L07 Time Stop casts and freezes a Grunt", function()
	-- L07 stop (Tap)
	local s = play("L07", 7, 0, 1)
	local grunt = addEnemy(s, "Grunt", HUGE, 100)
	Match.Seat(s, 1).castAt, Match.Seat(s, 1).castGap = {}, 0
	expect(Match.TryCast(s, "L07", 1), "Time Stop casts")
	expect(grunt.frozen == true, "Time Stop freezes a Grunt")
end)

test("L07: Time Stop and the boss rift never freeze a boss, they slow it; a boss spawn is sealed", function()
	local state = play("L07", 7, 0, 1)
	local boss
	for _, e in state.enemies do
		if e.kind == "Boss" then
			boss = e
		end
	end
	local seat = Match.Seat(state, 1)
	seat.castAt, seat.castGap = {}, 0
	expect(Match.TryCast(state, "L07", 1), "cast")
	expect(not boss.frozen, "a boss is never frozen")
	expect(boss.slowMul ~= nil and boss.slowMul < 1, "the boss is slowed instead")
	Match.Fire(state, "Spawn", 1, { enemy = boss })
	expect(not boss.frozen and fired(state, "L07").seal == 1, "the boss rift fires and the boss stays unfrozen")
end)

test("determinism: two identical smoke runs of every die end with the same marker counts", function()
	local function summary()
		local out = {}
		for _, id in IDS do
			local state = play(id, 7, 1, 20)
			fireEvents(state, Data.Dice[id])
			runFor(state, 1)
			local names = {}
			for name, n in fired(state, id) do
				table.insert(names, name .. "=" .. n)
			end
			table.sort(names)
			table.insert(out, id .. ":" .. table.concat(names, ","))
		end
		return table.concat(out, "|")
	end
	expectEq(summary(), summary(), "same result twice")
end)
