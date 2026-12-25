-- The raid-season dice (S05 Soulbound, M07 Nullblade, M08 Maelstrom, L10 Massfall; S06 Caldera, M09 Sevensplit, L12 Marionette): the Tap
-- that works from pip 1, the S05 + M07 and S06 + M09 pacts, burns, the meters, and Ruinshrine's raid evolution.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Dice = require(Server.Config.Dice)

local HUGE = 1e12

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck, nil)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	Match.Seat(state, 1).autoUlt = "Off"
	return state
end

local function place(state, cell, id, pip)
	local seat = Match.Seat(state, 1)
	Board.Summon(seat.board, cell, id, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip, seat.board[cell].cd = pip, 0
	return seat.board[cell]
end

local function enemy(state, kind, dist)
	local e = {
		id = state.nextEnemyId,
		kind = kind,
		hp = HUGE,
		maxHp = HUGE,
		speed = 0.001,
		spawnAt = state.lastNow - dist / 0.001,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, e)
	return e
end

local function run(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		t += 0.1
		Match.Step(state, t)
	end
end

local function dealt(setup, seconds)
	local state = newState()
	local e = enemy(state, "Brute", 60)
	setup(state)
	run(state, seconds)
	return HUGE - e.hp
end

test("every moveset still validates", function()
	expectEq(#Moveset.Validate(), 0, "no errors")
end)

test("Soulbound: the Tap works at pip 1, empowers every die and strikes the strongest enemy", function()
	local state = newState()
	local front, strong = enemy(state, "Grunt", 80), enemy(state, "Brute", 40)
	strong.hp, strong.maxHp = HUGE * 2, HUGE * 2
	place(state, 5, "S05", 1)
	local ally = place(state, 6, "C01", 1)
	run(state, 0.1)
	local before, frontBefore = strong.hp, front.hp
	expect(Match.TryCast(state, "S05", 1), "cast at pip 1")
	expect(before - strong.hp >= Dice.Types.S05.base * 8 * 0.99, "the strongest takes 800%")
	expectEq(front.hp, frontBefore, "nobody else is struck")
	expect(ally.emp == 0.8 and ally.empUntil > state.lastNow + 9, "an ally gets +80% for 10s")
	expect(not Match.TryCast(state, "S05", 1), "then it cools down")
end)

test("Raid pacts: a die hits harder while its partner is on the board", function()
	for id, other in { S05 = "M07", M07 = "S05", M09 = "S06" } do
		local function pair(partner)
			return dealt(function(state)
				local quiet = place(state, 1, partner, 1)
				quiet.cd = math.huge -- only the die under test attacks
				place(state, 5, id, 5)
			end, 12)
		end
		expect(pair(other) > pair("C01") * 1.3, id .. " with " .. other)
	end
end)

test("Maelstrom stores a spirit per kill up to 20 and the spiral spends them; Massfall gathers mass", function()
	local state = newState()
	local e = enemy(state, "Brute", 60)
	place(state, 5, "M08", 7)
	run(state, 0.1)
	for _ = 1, 25 do
		Match.Fire(state, "KillA", 1, { enemy = e })
	end
	local seat = Match.Seat(state, 1)
	expectEq(seat.meters.M08.spirits, 20, "capped at 20")
	local before = e.hp
	expect(Match.TryCast(state, "M08", 1), "spiral")
	expectEq(seat.meters.M08.spirits, 0, "all spent")
	expect(before - e.hp >= Dice.Types.M08.base * 4.9, "200% + 20 x 15%")
	local s2 = newState()
	enemy(s2, "Brute", 60)
	place(s2, 5, "L10", 3)
	run(s2, 10)
	expect((Match.Seat(s2, 1).meters.L10.mass or 0) >= 1, "mass gathers")
end)

test("Ruinshrine: the raid evolution is a big step over evolution 1", function()
	local function at(evo)
		return dealt(function(state)
			Match.SetEvo(state, 1, { S02 = evo })
			place(state, 5, "S02", 7)
		end, 20)
	end
	expect(HUGE - at(2) < (HUGE - at(1)) / 4, "a brute is left with under a quarter of the health")
end)

test("Caldera: every hit burns; Marionette: attacks store energy and the Tap spends it", function()
	local state = newState()
	local e = enemy(state, "Brute", 60)
	local die = place(state, 5, "S06", 1)
	run(state, 1)
	die.cd = math.huge -- no more hits: only the burn goes on
	local before = e.hp
	run(state, 2)
	expect(before - e.hp >= Dice.Types.S06.base * 0.25, "it burns on")
	local s2 = newState()
	enemy(s2, "Brute", 60)
	place(s2, 5, "L12", 7)
	run(s2, 12)
	local seat = Match.Seat(s2, 1)
	expect((seat.meters.L12.energy or 0) >= 1, "energy gathers")
	expect(Match.TryCast(s2, "L12", 1), "tap")
	expectEq(seat.meters.L12.energy, 0, "all spent")
end)

test("Sevensplit: seven tenths cuts only the strongest enemy", function()
	local state = newState()
	Match.SetEvo(state, 1, { M09 = 2 })
	local weak, strong = enemy(state, "Brute", 60), enemy(state, "Brute", 50)
	strong.hp, strong.maxHp = HUGE * 10, HUGE * 10
	place(state, 5, "M09", 7)
	run(state, 6)
	expect(strong.hp < HUGE * 9, "the strongest lost a share of its health")
	expect(weak.hp > HUGE * 0.99, "the other did not")
end)
