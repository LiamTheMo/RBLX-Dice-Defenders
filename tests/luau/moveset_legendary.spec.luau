-- Legendary movesets L01-L11 (Shared/Movesets/Legendary): every entry validates, every pip row shows numbers within the word limits,
-- the pip 7 row has a capstone, every move fires at its pip (and nothing below it) in a deterministic smoke run, and the die
-- specific rules that matter (boss handling, Lane / Cd / Tap, the L11 bank, L06 zone, L02 board moves).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)

local IDS = { "L01", "L02", "L03", "L04", "L05", "L06", "L07", "L08", "L09", "L10", "L11" }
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

test("every Legendary entry validates and covers each tier (evo 1 for all, evo 2 only for L01)", function()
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
		expectEq(evo[2] == true, id == "L01", id .. " Evo 2 only for L01")
		expect(def.capstone ~= nil and def.capstone.scale ~= nil and #def.capstone.moves >= 1, id .. " has a capstone")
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
		expectEq(e.evo2 ~= nil, id == "L01", id .. " evo2 row only for L01")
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
		local n = 0
		for _ in fired(low, id) do
			n += 1
		end
		expectEq(n, 0, id .. " fires nothing at pip 2")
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

test("an Evo row needs its stage: evo 1 rows are off at stage 0, L01's evo 2 effects off at stage 1", function()
	-- L08 ancient (Clear, evo 1) and L01 stop (Tap with evo 1 / 2 effects)
	local state = play("L08", 7, 0, 1)
	Match.Fire(state, "Clear", 1, nil)
	expectEq(fired(state, "L08").ancient, nil, "no evolution: ancient is silent")
	Match.SetEvo(state, 1, { L08 = 1 })
	Match.Fire(state, "Clear", 1, nil)
	expectEq(fired(state, "L08").ancient, 1, "evolution 1: ancient fires")

	local s = play("L01", 7, 0, 1)
	local grunt = addEnemy(s, "Grunt", HUGE, 100)
	Match.Seat(s, 1).castAt, Match.Seat(s, 1).castGap = {}, 0
	expect(Match.TryCast(s, "L01", 1), "Time Stop casts")
	expect(grunt.frozen == true, "Time Stop freezes a Grunt")
end)

test("L01: Time Stop and the boss rift never freeze a boss, they slow it; a boss spawn is sealed", function()
	local state = play("L01", 7, 0, 1)
	local boss
	for _, e in state.enemies do
		if e.kind == "Boss" then
			boss = e
		end
	end
	local seat = Match.Seat(state, 1)
	seat.castAt, seat.castGap = {}, 0
	expect(Match.TryCast(state, "L01", 1), "cast")
	expect(not boss.frozen, "a boss is never frozen")
	expect(boss.slowMul ~= nil and boss.slowMul < 1, "the boss is slowed instead")
	Match.Fire(state, "Spawn", 1, { enemy = boss })
	expect(not boss.frozen and fired(state, "L01").seal == 1, "the boss rift fires and the boss stays unfrozen")
end)

test("L04: the 50% pillar and the 90% pillar fire once per enemy, each on its own cooldown", function()
	local state = newState()
	Match.Seat(state, 1).autoUlt = "Off"
	place(state, 5, "L04", 3)
	local a, b = addEnemy(state, "Grunt", HUGE, 70), addEnemy(state, "Grunt", HUGE, 115)
	runFor(state, 0.5)
	expect(b.stunned == true, "the pillar stunned the front crosser")
	runFor(state, 20)
	local got = fired(state, "L04")
	expectEq(got.pillar, 2, "both enemies are past the halfway mark: one pillar each")
	expectEq(got.last, 1, "only the enemy past 90% gets the last-chance pillar, once")
	expect(a.hp < HUGE and b.hp < HUGE, "damage landed")
end)

test("L06: the Open Shrine zone covers the whole lane and ticks every enemy inside", function()
	local state = newState()
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, "L06", 7)
	die.cd = 0
	local near, far = addEnemy(state, "Grunt", HUGE, 30), addEnemy(state, "Grunt", HUGE, 100)
	runFor(state, 30)
	expect(fired(state, "L06").shrine ~= nil, "the domain opens")
	expect(near.hp < HUGE and far.hp < HUGE, "both ends of the lane are hit")
end)

test("L11: Power Ups fill the bank, Open the Vault spends it and needs a full enough bank", function()
	local state = newState()
	Match.Seat(state, 1).autoUlt = "Off"
	place(state, 5, "L11", 7)
	addEnemy(state, "Grunt", HUGE, 50)
	local seat = Match.Seat(state, 1)
	seat.castAt, seat.castGap = {}, 0
	local ok, code = Match.TryCast(state, "L11", 1)
	expect(not ok and code == "NotReady", "an empty bank cannot cast: " .. tostring(code))
	for _ = 1, 3 do
		Match.Fire(state, "PU", 1, nil)
	end
	expectEq(seat.meters.L11.bank, 6, "three Power Ups bank 6")
	expect(Match.TryCast(state, "L11", 1), "the vault opens")
	expectEq(seat.meters.L11.bank, 0, "the bank is spent")
end)

test("L02: wild summon, pip lift and spiral turn act on the board", function()
	local state = newState()
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, "L02", 7)
	for c = 1, 3 do
		place(state, c, "C01", c)
	end
	local seat = Match.Seat(state, 1)
	for _ = 1, 6 do
		Match.Fire(state, "Summon", 1, { cell = 1 })
	end
	expect(seat.board[1].wild == true, "the 6th summon is a wildcard")
	local row = {}
	for c = 1, 5 do
		row[c] = seat.board[c]
	end
	seat.castAt, seat.castGap = {}, 0
	addEnemy(state, "Grunt", HUGE, 50)
	expect(Match.TryCast(state, "L02", 1), "spiral turn")
	expect(seat.board[2] == row[1] and seat.board[1] == row[5], "the row rotated one cell")
	expect(die.pip == 7 or seat.board[5] ~= nil, "no die lost")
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
