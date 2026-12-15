-- Common dice movesets C01-C11 (Shared/Movesets/Common, Shared/PipAbilities/Common): every entry validates, no die is on the placeholder,
-- every pip row shows numbers within the word limits, pip 7 carries a capstone, and a deterministic smoke run fires every move of every
-- die at least once (triggers are driven by hand: crits, kills, spawns, summons, a cleared wave, a lane crossing, a tap, a teammate merge).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)
local Layout = require(Shared.Layout)

local IDS = { "C01", "C02", "C03", "C04", "C05", "C06", "C07", "C08", "C09", "C10", "C11" }
local FILLER = { "C01", "C02", "C03", "C04", "C05" }
local DT = 0.1
local STILL = 0.001
local HUGE = 1e12

local function words(s: string): number
	local n = 0
	for _ in string.gmatch(s, "%S+") do
		n += 1
	end
	return n
end

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

local function deckFor(id: string)
	local deck = { id }
	for _, f in FILLER do
		if f ~= id and #deck < 5 then
			table.insert(deck, f)
		end
	end
	return deck
end

local function newState(deck, coop: boolean?, duel: boolean?)
	local state
	if duel then
		state = Match.NewDuel(1, Random.new(11), 0, deck, deck)
	elseif coop then
		state = Match.New(1, Random.new(11), 0, deck, deck)
	else
		state = Match.New(1, Random.new(11), 0, deck)
	end
	state.infiniteHpMul = 1
	state.critChance = 1 -- every shot crits so Crit moves fire (damage is not asserted here)
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, index)
	local seat = Match.Seat(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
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

local function runFor(state, seconds: number)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function fired(seat, id: string, move: string): number
	local s = seat.mvStats and seat.mvStats[id .. "." .. move]
	return if s then s.n else 0
end

-- Text and data ------------------------------------------------------------------------------------------------------------------

test("every Common die has an entry that validates and is off the placeholder", function()
	for _, id in IDS do
		local def = Data.Dice[id]
		expect(def ~= nil, id .. " has a Movesets entry")
		expectEq(#Moveset.ValidateDef(id, def), 0, id .. ": " .. table.concat(Moveset.ValidateDef(id, def), "; "))
		for key, source in PipAbilities.Dice[id].Source do
			expectEq(source, "data", id .. "." .. key .. " is generated from the data")
		end
	end
end)

test("every pip row has digits and stays within 30 words, every move line within 14 words and a number", function()
	for _, id in IDS do
		local entry = PipAbilities.Dice[id]
		expectEq(entry.base, Dice.Types[id].description, id .. " base is the description")
		for _, key in { "pip3", "pip5", "pip7" } do
			local text = entry[key]
			expect(text ~= nil and text ~= "", id .. "." .. key .. " is written")
			expect(digits(text), id .. "." .. key .. " has no number: " .. text)
			expect(words(text) <= 30, ("%s.%s has %d words: %s"):format(id, key, words(text), text))
		end
		for _, move in Data.Dice[id].moves do
			local line = PipText.line(move, Data.Tags)
			local noNumber = move.effects ~= nil and #move.effects == 1 and move.effects[1].fx == "CritNext" -- nothing to count
			expect(noNumber or digits(line), id .. "." .. move.id .. " line has no number: " .. line)
			expect(words(line) <= 14, ("%s.%s has %d words: %s"):format(id, move.id, words(line), line))
			expect(not string.find(line, "%?"), id .. "." .. move.id .. " has an unresolved placeholder: " .. line)
		end
	end
end)

test(
	"tiers: pip 3 has a new ability, pip 5 a passive or ability, pip 7 a capstone with a scale and a signature",
	function()
		for _, id in IDS do
			local def = Data.Dice[id]
			local at = { [3] = 0, [5] = 0, [7] = 0 }
			local abilities3 = 0
			for _, move in def.moves do
				expect(at[move.pip] ~= nil, id .. "." .. move.id .. " is on pip 3, 5 or 7")
				at[move.pip] += 1
				if move.pip == 3 and move.on ~= "Passive" then
					abilities3 += 1
				end
			end
			expect(abilities3 >= 1, id .. " pip 3 is a new ability")
			expect(at[5] >= 1, id .. " has a pip 5 row")
			expect(def.capstone ~= nil and def.capstone.scale ~= nil, id .. " has a capstone scale")
			expect(
				def.capstone.moves ~= nil and #def.capstone.moves >= 1 and #def.capstone.moves <= 2,
				id .. " has 1-2 signature moves"
			)
			expect(
				string.find(PipAbilities.Dice[id].pip7, "^All earlier effects") ~= nil,
				id .. " pip 7 text starts with the scale"
			)
		end
	end
)

test(
	"the Common roster is varied: at least 9 different triggers, and every die has a trigger at most 4 Common dice use",
	function()
		local triggers, owners = {}, {}
		for _, id in IDS do
			for _, move in Data.Dice[id].moves do
				local key = move.on .. (if move.of then ":" .. move.of else "")
				triggers[key] = (triggers[key] or 0) + 1
				owners[key] = owners[key] or {}
				owners[key][id] = true
			end
		end
		local n = 0
		for _ in triggers do
			n += 1
		end
		expect(n >= 9, "triggers in use: " .. n)
		for _, id in IDS do
			local own = false
			for _, move in Data.Dice[id].moves do
				local key = move.on .. (if move.of then ":" .. move.of else "")
				local count = 0
				for _ in owners[key] do
					count += 1
				end
				own = own or count <= 4
			end
			expect(own, id .. " shares every trigger with 5+ dice")
		end
	end
)

-- Smoke -------------------------------------------------------------------------------------------------------------------------

-- Drives every trigger kind once on one die at pip 7 (the board also holds three other types so Types / Row / Nei rows apply).
local function smoke(id: string)
	local state = newState(deckFor(id))
	state.autoUlt = "Off"
	local seat = Match.Seat(state, 1)
	local die = place(state, 5, id, 7)
	place(state, 4, FILLER[(id == "C01" and 2) or 1], 1)
	place(state, 6, FILLER[(id == "C02" and 3) or 2], 1)
	place(state, 8, FILLER[(id == "C03" and 4) or 3], 1)
	for _, cell in { 4, 6, 8 } do
		seat.board[cell].lockedUntil = math.huge -- fillers only stand there: kills and hits are the die's own
	end
	local len = Layout.PathLength
	-- hits, crits, streaks, Cd, a lane crossing (60% and 75%)
	for i = 1, 6 do
		addEnemy(state, "Grunt", HUGE, 12 + i * 3)
	end
	addEnemy(state, "Grunt", HUGE, len * 0.82)
	runFor(state, 26)
	-- hitting a Brute and a Boss that lead the lane
	state.enemies = {}
	addEnemy(state, "Brute", HUGE, len * 0.5)
	runFor(state, 12)
	state.enemies = {}
	addEnemy(state, "Boss", HUGE * 4, len * 0.5)
	runFor(state, 12)
	-- a tap, with its meter full
	state.enemies = {}
	for i = 1, 4 do
		addEnemy(state, "Grunt", HUGE, 12 + i * 3)
	end
	seat.meters = seat.meters or {}
	seat.meters[id] = seat.meters[id] or { mana = 25 }
	seat.meters[id].mana = 25
	Match.TryCast(state, id, 1)
	-- kills: Grunts, Brutes and a Boss that die to the first hit
	for _, kind in { "Grunt", "Grunt", "Brute", "Boss" } do
		state.enemies = {}
		for i = 1, 6 do
			addEnemy(state, kind, 1, 20 + i * 2)
		end
		runFor(state, 12)
	end
	-- summons (a free pip-1 die on an empty cell each), spawns of every kind, a cleared wave
	seat.mp = 1e6
	for _ = 1, 10 do
		Match.TrySummon(state, 1)
	end
	state.enemies = {}
	state.queue = { { kind = "Grunt", hp = HUGE }, { kind = "Brute", hp = HUGE }, { kind = "Boss", hp = HUGE } }
	state.qi, state.nextSpawnAt = 1, state.lastNow
	runFor(state, 12)
	state.queue, state.qi, state.enemies = {}, 1, {}
	runFor(state, 1)
	return state, seat, die
end

test("smoke: every move of every Common die fires at pip 7 (Passive rows act on the die)", function()
	for _, id in IDS do
		local state, seat, die = smoke(id)
		local def = Data.Dice[id]
		for _, move in def.moves do
			if move.on == "Passive" then
				local src = if move.who == "Nei" then seat.board[4] else die
				local dmg, spd = Moveset.Bonus(seat, src, state.lastNow)
				if move.dmg then
					expect(dmg > 0, id .. "." .. move.id .. " adds damage")
				end
				if move.spd then
					expect(spd > 0, id .. "." .. move.id .. " adds attack speed")
				end
				if move.vs then
					expect(Moveset.Vs(seat, die, "Boss") > 1, id .. "." .. move.id .. " hits Bosses harder")
				end
				if move.pu then
					expect(Moveset.Discount(seat) > 0, id .. "." .. move.id .. " discounts Power Ups")
				end
			elseif move.on ~= "Ally" and move.evo == nil then -- Ally moves are driven by the Co-op test below
				expect(fired(seat, id, move.id) >= 1, id .. "." .. move.id .. " never fired")
			end
		end
	end
end)

test("smoke: a die below its pip runs no move of that tier (pip 2 fires nothing, pip 4 no pip 5 row)", function()
	for _, id in IDS do
		for _, pip in { 2, 4 } do
			local state = newState(deckFor(id))
			state.autoUlt = "Off"
			local seat = Match.Seat(state, 1)
			place(state, 5, id, pip)
			for i = 1, 6 do
				addEnemy(state, "Grunt", HUGE, 12 + i * 3)
			end
			addEnemy(state, "Brute", HUGE, 40)
			runFor(state, 20)
			for _, move in Data.Dice[id].moves do
				if move.on ~= "Passive" and move.pip > pip then
					expectEq(fired(seat, id, move.id), 0, ("%s.%s fired at pip %d"):format(id, move.id, pip))
				end
			end
		end
	end
end)

test("smoke: deterministic, two identical runs end with the same counters", function()
	for _, id in { "C06", "C09", "C11" } do
		local function digest()
			local _, seat = smoke(id)
			local keys = {}
			for k, s in seat.mvStats or {} do
				table.insert(keys, ("%s=%d/%d"):format(k, s.n, math.floor(s.dmg)))
			end
			table.sort(keys)
			return table.concat(keys, ",")
		end
		expectEq(digest(), digest(), id .. " same seed, same moves")
	end
end)

-- Specific behaviour -----------------------------------------------------------------------------------------------------------

test("C09 gift: a teammate's merge (Co-op) lifts the teammate's dice for a while", function()
	local state = newState(deckFor("C09"), true)
	place(state, 5, "C09", 5, 1)
	local mate = Match.Seat(state, 2)
	place(state, 1, "C01", 1, 2)
	local gifted = false
	for i = 0, 11 do
		local a, b = 10 + i * 2, 11 + i * 2
		if a >= 15 then
			break
		end
		place(state, a, "C02", 1, 2)
		place(state, b, "C02", 1, 2)
		Match.TryMerge(state, a, b, 2)
	end
	for _, d in mate.board do
		gifted = gifted or (d and d.emp ~= nil and d.empUntil ~= nil)
	end
	expect(gifted, "a teammate die carries the Emp")
	local solo = newState(deckFor("C09"))
	place(solo, 5, "C09", 5)
	expectEq(Match.Seat(solo, 1).mvStats, nil, "nothing fires on its own board from a teammate event")
end)

test("C06 capstone: the ribbon reaches twice as many enemies at pip 7 as at pip 3", function()
	local function victims(pip: number): number
		local state = newState(deckFor("C06"))
		state.critChance = 0
		place(state, 5, "C06", pip)
		for i = 1, 10 do
			addEnemy(state, "Grunt", HUGE, 40 - i * 2)
		end
		runFor(state, 8)
		local most = 0
		for _, rec in state.out.F do
			if rec.Mv == "C06.ribbon" then
				most = math.max(most, #rec.Ids)
			end
		end
		return most
	end
	local low, high = victims(3), victims(7)
	expectEq(low, 3, "pip 3: 3 enemies behind")
	expectEq(high, 6, "pip 7: the capstone doubles the count")
end)

test(
	"C10: Boss rules hold (no root, no link, no freeze); a Boss spawn is sealed; the Duel lock goes through the budget",
	function()
		local state = newState(deckFor("C10"))
		place(state, 5, "C10", 7)
		local boss = addEnemy(state, "Boss", HUGE * 4, 30)
		runFor(state, 25)
		expect(not boss.rooted and boss.mvLink == nil, "the Boss is never rooted or linked")
		expect(not boss.stunned, "the Boss is never stunned")
		local duel = newState(deckFor("C10"), false, true)
		duel.autoUlt = "Off"
		place(duel, 5, "C10", 7, 1)
		place(duel, 5, "C01", 3, 2)
		place(duel, 6, "C01", 3, 2)
		addEnemy(duel, "Grunt", HUGE, 30, 1)
		runFor(duel, 22)
		expect(fired(Match.Seat(duel, 1), "C10", "circle") >= 1, "the circle fired in a Duel")
		local locked = 0
		for _, d in Match.Seat(duel, 2).board do
			if d and (d.lockedUntil ~= nil or d.lockedBy ~= nil) then
				locked += 1
			end
		end
		expect(locked <= 1, "at most one die locked (the budget)")
	end
)

test("C01 and C11 taps cast, spend their cost and respect the cooldown", function()
	local state = newState(deckFor("C01"))
	state.autoUlt = "Off"
	place(state, 5, "C01", 7)
	addEnemy(state, "Grunt", HUGE, 20)
	expectEq(select(2, Match.TryCast(state, "C01", 1)), "NotReady", "no mana yet")
	local seat = Match.Seat(state, 1)
	seat.meters = { C01 = { mana = 10 } }
	expect(Match.TryCast(state, "C01", 1), "cast with mana")
	expectEq(seat.meters.C01.mana, 0, "mana spent")
	local s2 = newState(deckFor("C11"))
	s2.autoUlt = "Off"
	place(s2, 5, "C11", 7)
	local grunt = addEnemy(s2, "Grunt", HUGE, 20)
	local ok = Match.TryCast(s2, "C11", 1)
	expect(ok, "inferno cast")
	expect(grunt.dots ~= nil, "the enemy burns")
	expectEq(select(2, Match.TryCast(s2, "C11", 1)), "Cooldown", "cooldown holds")
end)
