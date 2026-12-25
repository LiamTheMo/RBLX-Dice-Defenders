-- The unique rules of the moveset engine (Rules/Moveset, Rules/MovesetFx, Shared/Movesets): Eat, Remold, Passive `per` counts, Spawn
-- `own`, Taps that open earlier with evolution, Growth's evolved timer and the L04 / M01 Taps.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)

local DT = 0.1
local STILL = 0.001
local HUGE = 1e12

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

-- A quiet die (its own shots never fire), so only the move under test acts.
local function place(state, cell, typeId, pip)
	local seat = Match.Seat(state, 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
	seat.board[cell].cd = math.huge
	return seat.board[cell]
end

local function addEnemy(state, kind, hp, dist)
	local enemy = {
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

local function solo(id: string, pip: number, evo: number?)
	local state = newState()
	Match.SetEvo(state, 1, { [id] = evo or 0 })
	Match.Seat(state, 1).autoUlt = "Off"
	return state, place(state, 5, id, pip), Match.Seat(state, 1)
end

local function moveOf(id: string, moveId: string)
	for _, move in Data.Dice[id].moves do
		if move.id == moveId then
			return move
		end
	end
	error(id .. " has no move " .. moveId)
end

local function faces(seat): string
	local out = {}
	for cell = 1, 15 do
		local die = seat.board[cell]
		table.insert(out, if die then die.type .. die.pip else "-")
	end
	return table.concat(out, " ")
end

-- Eat ---------------------------------------------------------------------------------------------------------------------------

test("Eat removes the lowest die, is refused with nothing to eat and never eats a locked die", function()
	local state, _, seat = solo("R16", 5)
	addEnemy(state, "Grunt", HUGE, 60)
	place(state, 1, "C01", 3)
	expectEq(select(2, Match.TryCast(state, "R16", 1)), "NotReady", "a 3 pip die is too big to eat")
	local locked = place(state, 2, "C02", 1)
	locked.lockedUntil = state.lastNow + 100
	expectEq(select(2, Match.TryCast(state, "R16", 1)), "NotReady", "a locked die is no food")
	place(state, 3, "C03", 2)
	place(state, 4, "C04", 1)
	expect(Match.TryCast(state, "R16", 1), "a refused cast spent no cooldown")
	expectEq(seat.board[4], false, "the lowest die is eaten")
	expect(seat.board[1] and seat.board[2] == locked and seat.board[3], "the others stay")
end)

test("Carapax: the eaten die feeds devour, and from Evo 1 it gains a pip", function()
	for evo = 0, 1 do
		local state, die, seat = solo("L01", 3, evo)
		local foe = addEnemy(state, "Grunt", HUGE, 90)
		place(state, 1, "C01", 1)
		expect(Match.TryCast(state, "L01", 1), "apex casts")
		expectEq(seat.board[1], false, "eaten")
		expectEq(seat.meters.L01.devour, 0, "fed, then spent")
		expectEq(die.pip, 3 + evo, "Evo " .. evo .. " pips")
		if evo == 0 then
			expectEq(foe.maxHp - foe.hp, Dice.Types.L01.base * (5 + 3), "500% plus 100% for each of 3 devour")
		end
	end
end)

-- Remold -------------------------------------------------------------------------------------------------------------------------

test(
	"Remold makes the highest die without a partner match another with its pips, and nothing when all are paired",
	function()
		local state, _, seat = solo("E11", 5)
		place(state, 1, "C01", 3)
		place(state, 2, "C02", 3)
		place(state, 3, "C03", 4)
		place(state, 4, "C04", 4)
		addEnemy(state, "Grunt", HUGE, 60)
		runFor(state, moveOf("E11", "reshape").every + 0.3)
		expectEq(seat.board[3].type .. seat.board[3].pip, "C044", "the highest lonely die now pairs with the other 4")
		expectEq(seat.board[1].type .. seat.board[2].type .. seat.board[4].type, "C01C02C04", "only one die changes")

		local paired, _, p = solo("E11", 5)
		place(paired, 1, "C01", 3)
		place(paired, 2, "C01", 3)
		place(paired, 3, "C02", 4)
		place(paired, 4, "C02", 4)
		addEnemy(paired, "Grunt", HUGE, 60)
		local before = faces(p)
		runFor(paired, moveOf("E11", "reshape").every + 0.3)
		expectEq(faces(p), before, "every die has a partner: nothing changes")
	end
)

-- Passive per -------------------------------------------------------------------------------------------------------------------

test("Passive per Same / Empty / Types counts the board and stops at max", function()
	local function bonus(state): (number, number)
		return Moveset.Bonus(Match.Seat(state, 1), Match.Seat(state, 1).board[5])
	end
	local function check(state, row, n: number, label: string)
		local dmg, spd = bonus(state)
		expect(math.abs(dmg - (row.dmg or 0) * n) < 1e-9, label .. " damage " .. dmg)
		expect(math.abs(spd - (row.spd or 0) * n) < 1e-9, label .. " speed " .. spd)
	end

	for id, moveId in { E10 = "pack", R03 = "chitin" } do -- Same: every OTHER die of the type
		local row = moveOf(id, moveId)
		local state = solo(id, 5)
		check(state, row, 0, id .. " alone")
		place(state, 1, id, 1)
		place(state, 2, id, 1)
		place(state, 3, "C01", 1)
		check(state, row, 2, id .. " with two twins")
		for cell = 6, 15 do
			place(state, cell, id, 1)
		end
		check(state, row, row.max, id .. " at the cap")
	end

	local haunt = moveOf("L06", "haunt") -- Empty cells
	local state = solo("L06", 5)
	check(state, haunt, haunt.max, "14 empty cells")
	local free = 3
	for cell = 1, 15 do
		if cell ~= 5 and cell > free then
			place(state, cell, "C01", 1)
		end
	end
	check(state, haunt, free, "three empty cells")

	local variety = moveOf("C15", "variety") -- different types, the caster's included
	local types = solo("C15", 5)
	check(types, variety, 1, "one type")
	place(types, 1, "C01", 1)
	place(types, 2, "C01", 1)
	place(types, 3, "C02", 1)
	check(types, variety, 3, "three types")
	for i, id in { "C03", "C04", "C05", "C06" } do
		place(types, 5 + i, id, 1)
	end
	check(types, variety, variety.max, "types at the cap")
end)

-- Spawn own ---------------------------------------------------------------------------------------------------------------------

test("Spawn own = true hatches the caster's type", function()
	local state, _, seat = solo("E10", 5)
	for wave = 1, 5 do
		Match.Fire(state, "Wave", 1, nil)
		local n = 0
		for cell = 1, 15 do
			local die = seat.board[cell]
			if die then
				expectEq(die.type, "E10", "a Shadowpack")
				n += 1
			end
		end
		expectEq(n, 1 + wave, "one more each wave")
	end
end)

-- Evolution ----------------------------------------------------------------------------------------------------------------------

test("an evolved die's Tap opens one tier earlier per stage", function()
	for _, case in
		{
			{ id = "L04", move = "whistle", pips = { [0] = 5, [1] = 3 } },
			{ id = "M02", move = "dawn", pips = { [0] = 5, [1] = 3, [2] = 1 } },
		}
	do
		for evo, pip in case.pips do
			expectEq(Data.TapPip(moveOf(case.id, case.move), evo), pip, case.id .. " evo " .. evo)
			local state = solo(case.id, pip, evo)
			addEnemy(state, "Grunt", HUGE, 60)
			expect(Match.TryCast(state, case.id, 1), case.id .. " casts at pip " .. pip .. " evo " .. evo)
			if pip > 1 then
				local low = solo(case.id, pip - 1, evo)
				addEnemy(low, "Grunt", HUGE, 60)
				expectEq(select(2, Match.TryCast(low, case.id, 1)), "NotCastable", case.id .. " below, evo " .. evo)
			end
		end
	end
end)

test("Growth grows sooner for each evolution stage", function()
	local times = Data.Dice.M06.sprout
	expect(times[1] > times[2] and times[2] > times[3], "shorter per stage")
	for evo = 0, 2 do
		local state, die = solo("M06", 1, evo)
		state.nextWaveAt = math.huge
		runFor(state, times[evo + 1] - 0.5)
		expectEq(die.pip, 1, "evo " .. evo .. " not yet")
		runFor(state, 1)
		expectEq(die.pip, 2, "evo " .. evo .. " grew")
	end
end)

-- New Taps ----------------------------------------------------------------------------------------------------------------------

test("L04 whistle throws the lane back (a boss less) and hits it", function()
	local state = solo("L04", 5)
	local grunt, boss = addEnemy(state, "Grunt", HUGE, 90), addEnemy(state, "Boss", HUGE, 90)
	expect(Match.TryCast(state, "L04", 1), "whistle casts")
	expect(grunt.dist < boss.dist and boss.dist < 90, "both pulled, the boss less")
	expectEq(grunt.maxHp - grunt.hp, math.floor(Dice.Types.L04.base * 2.5), "250%")
	expect(boss.hp < boss.maxHp, "the boss is hit")
end)

test("M01 wail freezes all but a boss, lays Dread and hits", function()
	local state = solo("M01", 3)
	local grunt, boss = addEnemy(state, "Grunt", HUGE, 90), addEnemy(state, "Boss", HUGE, 60)
	expect(Match.TryCast(state, "M01", 1), "wail casts")
	expect(grunt.frozen == true and not boss.frozen and boss.slowMul ~= nil, "a boss is slowed, not frozen")
	expect(math.abs(grunt.weak.mul - 1.25) < 1e-9 and math.abs(boss.weak.mul - 1.125) < 1e-9, "Dread, boss half")
	expect(grunt.hp < grunt.maxHp and boss.hp < boss.maxHp, "both hit")
end)
