-- Board-fill Legendaries L03 Meridian, L04 Pillar, L05 Mosaic, L06 Pantheon and boss Mythics M03 Gavel, M04 Harlequin,
-- M05 Marauder (Rules/NewDice/Ascended), the boss-die drop (Quests.BossDieDrop) and the timed lock in Rules/Match.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Abilities = require(Server.Rules.Abilities)
local Formulas = require(Server.Rules.Formulas)
local Quests = require(Server.Rules.Quests)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)

local function solo()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.critChance = 0
	return state
end

local function duel()
	local state = Match.NewDuel(1, Random.new(11), 0, Dice.Deck, Dice.Deck)
	state.critChance = 0
	return state
end

local function place(seat, cell, typeId, pip)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
	return seat.board[cell]
end

local function fill(seat, cells, typeId)
	for _, cell in cells do
		place(seat, cell, typeId)
	end
end

-- damage the die at `cell` of `state` deals on a 1000 hit against `kind`
local function hit(state, cell, kind)
	return Abilities.Amount({}, state, state.board[cell], Dice.Types[state.board[cell].type], { kind = kind }, 1000, {})
end

local function near(a, b)
	return math.abs(a - b) < 1
end

test("the seven dice are designed with their rules and numbers", function()
	for _, id in { "L03", "L04", "L05", "L06", "M03", "M04", "M05" } do
		expect(Dice.Types[id] ~= nil and Dice.Pending[id] == nil, id .. " released for this spec")
	end
	expectEq(Dice.Types.L03.rarity, "Legendary", "L03")
	expectEq(Dice.Types.M05.rarity, "Mythic", "M05")
end)

test("Meridian: +40% for every die in its row only while the whole row is full", function()
	local state = solo()
	place(state, 1, "L03")
	fill(state, { 2, 3, 4 }, "C01")
	expectEq(hit(state, 2, "Grunt"), 1000, "row of 4: nothing")
	place(state, 5, "C01")
	expect(near(hit(state, 2, "Grunt"), 1400), "full row: +40%")
	place(state, 6, "C01")
	expectEq(hit(state, 6, "Grunt"), 1000, "a die in another row gets nothing")
end)

test("Pillar: +100% to Brutes and Bosses only while its whole column is full", function()
	local state = solo()
	place(state, 2, "L04")
	place(state, 7, "C01")
	expectEq(hit(state, 7, "Boss"), 1000, "column of 2: nothing")
	place(state, 12, "C01")
	expect(near(hit(state, 7, "Boss"), 2000), "full column vs Boss")
	expect(near(hit(state, 12, "Brute"), 2000), "full column vs Brute")
	expectEq(hit(state, 7, "Grunt"), 1000, "Grunts are not boosted")
end)

test("Mosaic: +60% for every die only while all 15 cells are full", function()
	local state = solo()
	for cell = 1, 14 do
		place(state, cell, "C01")
	end
	place(state, 15, "L05")
	state.board[15] = false
	expectEq(hit(state, 1, "Grunt"), 1000, "no Mosaic on the board")
	place(state, 15, "L05")
	expect(near(hit(state, 1, "Grunt"), 1600), "full board")
	state.board[7] = false
	expectEq(hit(state, 1, "Grunt"), 1000, "14 cells: off again")
end)

test("Pantheon: +10% per different die type on the board, at most 5", function()
	local state = solo()
	place(state, 1, "L06")
	place(state, 2, "C01")
	expect(near(hit(state, 1, "Grunt"), 1200), "2 types")
	for i, id in { "C02", "C03", "C04", "C05", "R01" } do
		place(state, 2 + i, id)
	end
	expect(near(hit(state, 1, "Grunt"), 1500), "7 types count as 5")
end)

test("fill bonuses keep growing past wave 80, so the four together out-scale the HP curve", function()
	local state = solo()
	state.wavesCompleted = 180
	place(state, 1, "L03")
	fill(state, { 2, 3, 4, 5 }, "C01")
	local c = Dice.Types.L03.rowFill
	expect(near(hit(state, 2, "Grunt"), 1000 * (1 + c.bonus + c.perWave * (180 - c.from))), "row bonus at wave 180")
	state.wavesCompleted = 40
	expect(near(hit(state, 2, "Grunt"), 1400), "unchanged before the growth wave")
end)

test(
	"Gavel in a Duel locks 2 opponent dice for 5 s; in Co-op every merge gives every die its Gavel damage and speed for good (cap 100)",
	function()
		local state = duel()
		place(state, 1, "M03")
		fill(state.partner, { 1, 2, 3 }, "C01")
		Abilities.Merge(state, 1, 1, 10, "M03")
		local locked = 0
		for cell = 1, 3 do
			local die = state.partner.board[cell]
			if die.lockedUntil then
				locked += 1
				expectEq(die.lockedUntil, 15, "locked for 5 s")
			end
		end
		expectEq(locked, 2, "exactly 2 locked")
		expectEq(state.board[1].lockedUntil, nil, "the owner's board is untouched")

		local coop = solo()
		place(coop, 1, "M03")
		place(coop, 2, "C01")
		coop.lastNow = 10
		Abilities.Merge(coop, 1, 1, 10, "M03")
		local gv = Dice.Types.M03.gavel
		expect(near(hit(coop, 2, "Grunt"), 1000 * (1 + gv.coopBonus)), "one stack of damage")
		expectEq(Abilities.Speed(coop.board[2], 12, coop, 2), gv.coopSpeed, "one stack of attack speed")
		coop.lastNow = 500
		expect(near(hit(coop, 2, "Grunt"), 1000 * (1 + gv.coopBonus)), "no expiry")
		for _ = 1, 150 do
			Abilities.Merge(coop, 1, 1, 10, "M03")
		end
		expect(near(hit(coop, 2, "Grunt"), 1000 * (1 + gv.cap * gv.coopBonus)), "capped at 100 merges")
		expect(near(Abilities.Speed(coop.board[2], 600, coop, 2), gv.cap * gv.coopSpeed), "capped speed")
	end
)

test("a timed lock stops the die and clears itself", function()
	local state = duel()
	local die = place(state.partner, 1, "C01")
	die.lockedUntil = 5
	for t = 1, 19 do -- Match.Step covers at most Balance.MaxStep per call
		Match.Step(state, t * 0.25)
	end
	expectEq(die.lockedUntil, 5, "still locked at 4.75 s")
	for t = 20, 28 do
		Match.Step(state, t * 0.25)
	end
	expectEq(die.lockedUntil, nil, "released after 5 s")
end)

test("Harlequin: Duel knocks the 2 highest-pip opponent dice down; Co-op / Solo lifts 2 random dice by 1-2", function()
	local state = duel()
	place(state, 1, "M04")
	place(state.partner, 1, "C01", 7)
	place(state.partner, 2, "C01", 6)
	place(state.partner, 3, "C01", 3)
	Abilities.Merge(state, 1, 1, 0, "M04")
	local pips = state.partner.board
	expect(pips[1].pip < 7 and pips[2].pip < 6, "the two highest dropped")
	expectEq(pips[3].pip, 3, "the third is untouched")

	local coop = solo()
	place(coop, 1, "M04")
	place(coop, 2, "C01", 1)
	place(coop, 3, "C01", 2)
	place(coop, 4, "C01", 6)
	Abilities.Merge(coop, 1, 1, 0, "M04")
	local lifted = 0
	for cell, was in { [2] = 1, [3] = 2, [4] = 6 } do
		local gain = coop.board[cell].pip - was
		expect(gain >= 0 and gain <= 2, "a lift is 1-2 pips")
		lifted += if gain > 0 then 1 else 0
	end
	expectEq(lifted, 2, "exactly 2 dice lifted (the merged Harlequin's own cell is skipped)")
	expectEq(coop.board[1].pip, 1, "the Harlequin itself is untouched")
end)

test("Harlequin: merging two re-rolls the die in Co-op and Duel", function()
	local coop = solo()
	place(coop, 1, "M04", 3)
	place(coop, 2, "M04", 3)
	expect(Match.TryMerge(coop, 1, 2), "co-op merge")
	expect(coop.board[2].type ~= "M04", "re-rolled")
	local state = duel()
	place(state, 1, "M04", 3)
	place(state, 2, "M04", 3)
	expect(Match.TryMerge(state, 1, 2), "duel merge")
	expect(state.board[2].type ~= "M04", "re-rolled")
end)

test("Marauder: Duel sends 6 Grunts into the opponent's lane; Co-op pays 2 Summons of MP", function()
	local state = duel()
	place(state, 1, "M05")
	Abilities.Merge(state, 1, 1, 0, "M05")
	expectEq(#state.pending, 6, "6 raiders queued")
	for _, p in state.pending do
		expectEq(p.seat, 2, "in the opponent's lane")
		expectEq(p.kind, "Grunt", "Grunts")
	end

	local coop = solo()
	place(coop, 1, "M05")
	local before = coop.mp
	Abilities.Merge(coop, 1, 1, 0, "M05")
	expectEq(coop.mp - before, 2 * Formulas.SummonCost(coop.summons), "two Summons' worth")
end)

test("the boss Mythic can drop at any boss wave: flat 0.1% before 51, then +0.01% a wave to 1%", function()
	local rng = Quests.Rng
	local function drop(roll, wave, boss)
		Quests.Rng = {
			NextNumber = function()
				return roll
			end,
		}
		local id = Quests.BossDieDrop(wave, boss)
		Quests.Rng = rng
		return id
	end
	expectEq(drop(0, 4, "CursedKing"), "M03", "the very first boss can drop")
	expectEq(drop(0.0009, 50, "CursedKing"), "M03", "wave 50: flat 0.1%")
	expectEq(drop(0.0011, 50, "CursedKing"), nil, "0.11% misses the flat 0.1%")
	expectEq(drop(0, 51, "CursedKing"), "M03", "wave 51 can drop")
	expectEq(drop(0.0011, 51, "CursedKing"), nil, "0.11% misses the 0.1%")
	expectEq(drop(0.0098, 140, "CourtJester"), "M04", "0.99% hits at wave 140")
	expectEq(drop(0.0098, 400, "GoblinKing"), "M05", "capped at 1%")
	expectEq(drop(0.0101, 400, "GoblinKing"), nil, "never above 1%")
	expectEq(drop(0, 60, nil), nil, "no boss, no drop")
	expect(Balance.BossDieDrop.MaxPct == 1 and Balance.BossDieDrop.StartPct == 0.1, "config")
end)

test("boss-drop dice are never rollable or featured; the middle banner slot is always a Mythic", function()
	local RollConfig = require(Server.Config.Roll)
	local pool = RollConfig.Pools[1]
	local boss = { M03 = true, M04 = true, M05 = true }
	for _, row in pool.Dice do
		expect(not boss[row.Id], row.Id .. " is in the roll pool")
	end
	for slot = 1, 60 do
		local list = RollConfig.FeaturedAt(pool, slot * RollConfig.FeaturedPeriod)
		expectEq(#list, 3, "three dice")
		expectEq(Dice.Types[list[2]].rarity, "Mythic", "middle is Mythic")
		expectEq(Dice.Types[list[1]].rarity, "Legendary", "left is Legendary")
		expectEq(Dice.Types[list[3]].rarity, "Legendary", "right is Legendary")
		expect(list[1] ~= list[3], "two different Legendaries")
		for _, id in list do
			expect(not boss[id], id .. " featured")
		end
	end
end)

test("fill dice add attack speed under the same conditions as their damage", function()
	local state = solo()
	place(state, 1, "L03")
	fill(state, { 2, 3, 4 }, "C01")
	expectEq(Abilities.Speed(state.board[2], 0, state, 2), 0, "row of 4: no speed")
	place(state, 5, "C01")
	expect(near(Abilities.Speed(state.board[2], 0, state, 2) * 100, 15), "full row: +15% speed")
	expectEq(Abilities.Speed(state.board[2], 0, state, 2), Abilities.Speed(state.board[5], 0, state, 5), "whole row")

	local pantheon = solo()
	place(pantheon, 1, "L06")
	place(pantheon, 2, "C01")
	expect(near(Abilities.Speed(pantheon.board[2], 0, pantheon, 2) * 100, 8), "2 types: +8%")
end)

test("a boss Mythic fires when two of it are merged, not when a merge happens to roll it", function()
	local state = solo()
	state.phase = "Playing"
	place(state, 1, "M03")
	place(state, 2, "M03")
	place(state, 3, "C01")
	place(state, 4, "C01")
	local ok = Match.TryMerge(state, 1, 2)
	expect(ok, "merged")
	expect(state.gavelMerges == 1, "two Gavels merged: one stack")
	state.gavelMerges = nil
	ok = Match.TryMerge(state, 3, 4)
	expect(ok and state.gavelMerges == nil, "two Commons merged: nothing, even if the result rolled a Gavel")
end)
