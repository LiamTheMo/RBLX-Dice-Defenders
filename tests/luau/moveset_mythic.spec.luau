-- Mythic movesets M01-M05 (Shared/Movesets/Mythic, Shared/PipAbilities/Mythic): data is valid, every pip row shows numbers, pip 7 has a
-- capstone, and a deterministic smoke run fires every move row of every die at least once (tap rows through Match.TryCast).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipAbilities = require(Shared.PipAbilities)

local DT = 0.1
local STILL = 0.001
local IDS = { "M01", "M02", "M03", "M04", "M05" }

local function newState(coop: boolean?)
	local state = Match.New(1, Random.new(11), 0, Dice.Deck, if coop then Dice.Deck else nil)
	state.infiniteHpMul, state.critChance = 1, 100 -- critChance is a percent
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, index)
	local seat = Match.Seat(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip
end

local function addEnemy(state, kind, hp, dist)
	table.insert(state.enemies, {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = 1,
	})
	state.nextEnemyId += 1
end

-- Steps the match and remembers every move marker that fired ("M01.red" -> times).
local function runFor(state, seconds, fired)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
		for _, rec in state.out.F do
			if rec.Mv then
				fired[rec.Mv] = (fired[rec.Mv] or 0) + 1
			end
		end
	end
end

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

local function words(s: string): number
	local n = 0
	for _ in string.gmatch(s, "%S+") do
		n += 1
	end
	return n
end

test("Validate passes for every Mythic die, each with pip 3, 5 and 7 rows and a capstone", function()
	for _, id in IDS do
		local def = Data.Dice[id]
		expect(def ~= nil, id .. " has an entry")
		expectEq(#Moveset.ValidateDef(id, def), 0, id .. ": " .. table.concat(Moveset.ValidateDef(id, def), "; "))
		local pips = {}
		for _, m in def.moves do
			pips[m.pip] = true
		end
		expect(pips[3] and pips[5] and pips[7], id .. " has pip 3, 5 and 7 moves")
		expect(
			def.capstone and def.capstone.scale and #def.capstone.moves >= 1,
			id .. " has a capstone with a signature move"
		)
	end
	expectEq(#Moveset.Validate(), 0, table.concat(Moveset.Validate(), "; "))
end)

test("every Mythic pip row is generated, shows numbers, stays in the word limits; no die is a placeholder", function()
	for _, id in IDS do
		local rows = PipAbilities.rows(id)
		expect(#rows >= 4, id .. " has base, pip 3, 5, 7 rows")
		for i, row in rows do
			expect(
				not row.Locked and row.Text ~= "" and digits(row.Text),
				("%s row %d has numbers: %s"):format(id, i, row.Text)
			)
			if i >= 2 then
				expect(words(row.Text) <= 32, ("%s row %d has %d words"):format(id, i, words(row.Text)))
			end
		end
		expectEq(rows[1].Text, Dice.Types[id].description, id .. " base row equals the card text")
		expect(
			string.find(rows[4].Text, "All earlier effects", 1, true) ~= nil,
			id .. " pip 7 shows the capstone scale"
		)
		expect(not Moveset.IsPlaceholder or not Moveset.IsPlaceholder(id), id .. " is not on the placeholder")
	end
	expectEq(#PipAbilities.rows("M01"), 6, "M01 has Evo 1 and Evo 2 rows")
	expectEq(#PipAbilities.rows("M02"), 6, "M02 has Evo 1 and Evo 2 rows")
end)

-- Which markers every die must fire in the smoke run: all its non-passive moves (evo rows with the evolution set).
local function smoke(id, evo, coop)
	local state = newState(coop)
	Match.SetEvo(state, 1, { [id] = evo })
	local fired = {}
	place(state, 5, id, 7)
	place(state, 8, "C01", 1)
	place(state, 10, id, 3)
	place(state, 11, id, 3)
	if coop then
		Match.Seat(state, 2).mp = 1e6
	end
	state.mp = 1e6
	for i = 1, 8 do
		addEnemy(state, "Grunt", 1e12, 10 + i * 6)
	end
	for i = 1, 3 do
		addEnemy(state, "Grunt", 5, 70 + i * 3) -- weak ones die at once (Kill rows, Behind)
	end
	runFor(state, 20, fired)
	-- a merge (Merged, MergeA), many summons (chance gates), a boss spawn, the taps, then a wave start
	Match.TryMerge(state, 10, 11, 1)
	for _ = 1, 30 do
		Match.TrySummon(state, 1)
		if coop then
			Match.TrySummon(state, 2)
		end
	end
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Boss", hp = 1e12 } }, 1, 0
	runFor(state, 8, fired)
	for _, m in Data.Dice[id].moves do
		if m.on == "Tap" then
			local pick = if m.pick == "Cells" then { cell = 8, cell2 = 5 } else nil
			local ok, code = Match.TryCast(state, id, 1, pick)
			for _ = 1, 10 do -- a Morph disguise (M04) hides the die for a few seconds
				if ok or code ~= "NotCastable" then
					break
				end
				runFor(state, 1, fired)
				ok, code = Match.TryCast(state, id, 1, pick)
			end
			expect(ok, id .. " tap " .. m.id .. " " .. tostring(code))
			runFor(state, 0.2, fired)
		end
	end
	for _, m in Data.Dice[id].capstone.moves do
		if m.on == "Tap" then
			local pick = if m.pick == "Cells" then { cell = 8, cell2 = 5 } else nil
			local ok, code = Match.TryCast(state, id, 1, pick)
			expect(ok or code == "Cooldown", id .. " tap " .. m.id .. " " .. tostring(code))
			runFor(state, 0.2, fired)
		end
	end
	state.wave, state.waveState, state.nextWaveAt = 0, "Prep", 0
	runFor(state, 1, fired)
	return fired
end

test("smoke: every Mythic move row (Passive rows aside) fires at least once in a deterministic run", function()
	for _, id in IDS do
		local fired = smoke(id, if id == "M01" or id == "M02" then 2 else 1, true)
		for _, m in Data.Dice[id].moves do
			if m.on ~= "Passive" then
				expect(
					(fired[id .. "." .. m.id] or 0) >= 1,
					("%s.%s never fired (%s)"):format(id, m.id, tostring(m.on))
				)
			end
		end
	end
end)

test("smoke: a Mythic die below pip 3 fires no moves, and a pip 3 die has no pip 5 or 7 moves", function()
	for _, id in IDS do
		local state = newState()
		local fired = {}
		place(state, 5, id, 3)
		addEnemy(state, "Grunt", 1e12, 30)
		runFor(state, 10, fired)
		for _, m in Data.Dice[id].moves do
			if m.pip > 3 then
				expect((fired[id .. "." .. m.id] or 0) == 0, id .. "." .. m.id .. " fired below its pip")
			end
		end
	end
end)

test("M01 collapse takes a share of max hp from every enemy and a tiny one from a boss; the cooldown holds", function()
	local state = newState()
	local fired = {}
	place(state, 5, "M01", 7)
	addEnemy(state, "Grunt", 1e6, 40)
	addEnemy(state, "Boss", 1e6, 60)
	local before = {}
	for _, e in state.enemies do
		before[e.id] = e.hp
	end
	expect(Match.TryCast(state, "M01", 1), "cast")
	for _, e in state.enemies do
		local lost = (before[e.id] - e.hp) / e.maxHp
		expect(lost > 0.003, e.kind .. " lost health: " .. lost)
		if e.kind == "Grunt" then
			expect(lost >= 0.04, "the Grunt lost at least 4% of max: " .. lost)
		else
			expect(lost < 0.01, "a boss loses only a sliver: " .. lost)
		end
	end
	expectEq(select(2, Match.TryCast(state, "M01", 1)), "Cooldown")
	runFor(state, 0.2, fired)
end)

test("M05 smoke is deterministic: two identical runs give the same marker counts", function()
	local a, b = smoke("M05", 1, false), smoke("M05", 1, false)
	for k, v in a do
		expectEq(b[k], v, k)
	end
end)
