-- Real matching pairs exercise the merge pipeline, including its consumed-die snapshots.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local function place(seat, cell, id, pip)
	expect(Board.Summon(seat.board, cell, id, seat.nextDieId))
	seat.nextDieId += 1
	seat.board[cell].pip = pip
	return seat.board[cell]
end

local function pair(seat, id, pip)
	place(seat, 1, id, pip)
	place(seat, 2, id, pip)
end

local function marker(state, name)
	local found
	for _, rec in state.out.F do
		if rec.Mv == name then
			expect(not found, name .. " fired twice")
			found = rec
		end
	end
	expect(found ~= nil, "missing " .. name)
	expectEq(found.Cell, 2, "merge destination")
	return found
end

test("Shakko upgrades one legal die of the partner", function()
	local state = Match.New(9, Random.new(9), 0, Dice.Deck, Dice.Deck)
	pair(state.partner, "C19", 1)
	local target = place(state, 2, "R03", 2)
	local capped = place(state, 3, "C01", 7)
	local locked = place(state, 4, "C02", 1)
	locked.lockedBy = 9
	local frozen = place(state, 5, "C03", 1)
	frozen.lockedUntil = 10
	expect(Match.TryMerge(state, 1, 2, 2))
	local rec = marker(state, "C19.stitch")
	expectEq(rec.Seat, 2)
	expectEq(rec.ClSeat, 1)
	expectEq(rec.Cl[1], 2)
	expectEq(target.pip, 3)
	expectEq(state.peak.R03, 3)
	expectEq(capped.pip, 7)
	expectEq(locked.pip + frozen.pip, 2)
end)

test("Shakko in solo skips the result and tolerates no other eligible dice", function()
	for _, pip in { 6, 7 } do
		local state = Match.New(1, Random.new(9), 0, Dice.Deck)
		pair(state, "C19", 1)
		local target = place(state, 4, "C01", pip)
		expect(Match.TryMerge(state, 1, 2))
		local rec = marker(state, "C19.stitch")
		expectEq(#rec.Cl, if pip == 6 then 1 else 0)
		expectEq(state.board[2].pip, 2)
		expectEq(target.pip, 7)
		expectEq(state.pip7, if pip == 6 then 1 else 0)
	end
end)

test("Kindo copies the strongest eligible neighbour's type before normal merge bookkeeping", function()
	local state = Match.New(1, Random.new(9), 0, Dice.Deck)
	pair(state, "C15", 1)
	place(state, 3, "C01", 4)
	place(state, 2 + Layout.COLS, "C02", 6)
	place(state, 4, "C03", 7)
	expect(Match.TryMerge(state, 1, 2))
	local rec = marker(state, "C15.imprint")
	expectEq(rec.Mo.To, "C02")
	expectEq(state.board[2].type, "C02")
	expectEq(state.peak.C02, 2)
	local boost = Data.Dice.C15.merge.effects[1]
	expectEq(state.board[2].emp, boost.add)
	expectEq(state.board[2].empUntil, boost.secs)
end)

test("Mini Borru hatches one basic die at any pip without replaying summon or mirror", function()
	for _, pip in { 1, 3 } do
		local state = Match.New(1, Random.new(9), 0, { "E01" })
		pair(state, "R03", pip)
		for cell = 3, 15 do
			place(state, cell, "C01", 6)
		end
		local nextId = state.nextDieId
		expect(Match.TryMerge(state, 1, 2))
		expectEq(state.summons, 0)
		expectEq(state.merges, 1)
		local rec = marker(state, "R03.hatch")
		expectEq(rec.Cl[1], 1)
		expectEq(state.board[1].type, "E01")
		expectEq(state.board[1].pip, 1)
		expectEq(state.board[1].id, nextId)
		expectEq(state.nextDieId, nextId + 1)
	end
end)

test("Rangoko blasts and burns reachable targets only, respecting grace and the co-op junction", function()
	local st = Match.New(1, Random.new(9), 0, Dice.Deck, Dice.Deck)
	pair(st, "E04", 1)
	for i = 1, 4 do
		st.enemies[i] = {
			id = i,
			kind = "Grunt",
			hp = 1e6,
			maxHp = 1e6,
			speed = 2,
			spawnAt = 0,
			seat = if i <= 2 then 1 else 2,
			dist = if i == 4 then Layout.CoopJunction + 1 else 1,
			bornAt = if i == 2 then 0 else nil,
		}
	end
	expect(Match.TryMerge(st, 1, 2))
	expectEq(#marker(st, "E04.nova").Ids, 2)
	for i, enemy in st.enemies do
		if i == 1 or i == 4 then
			local nova = Data.Dice.E04.merge.effects
			expectNear(enemy.hp, 1e6 - Dice.Types.E04.base * nova[1].mul * Formulas.PipDamage(st, 1), 2)
			local _, dot = next(enemy.dots)
			expect(dot.burn and dot.endsAt == nova[2].secs)
		else
			expectEq(enemy.hp, 1e6)
			expectEq(enemy.dots, nil)
		end
	end
end)

test("Pair bonuses never trigger in a duel or from an unmatched wildcard", function()
	for _, id in { "C15", "C19", "R03", "E04" } do
		local duel = Match.NewDuel(1, Random.new(9), 0, { "C01" }, Dice.Deck)
		pair(duel, id, 3)
		place(duel, 3, "C02", 7)
		expect(Match.TryMerge(duel, 1, 2))
		expectEq(duel.board[2].type, "C01")
		expectEq(#duel.out.F, 0)
		local st = Match.New(1, Random.new(9), 0, { "C01" })
		place(st, 1, id, 3)
		place(st, 2, "C02", 3).wild = true
		expect(Match.TryMerge(st, 1, 2))
		expectEq(#st.out.F, 0)
	end
end)

test("A merge never turns into a lower rarity (Solo / Co-op); a Duel keeps the whole deck", function()
	local deck = { "C01", "C02", "R01", "E02", "E03" }
	local seen = { Solo = {}, Duel = {} }
	for seed = 1, 60 do
		for mode, into in seen do
			local st = if mode == "Duel"
				then Match.NewDuel(seed, Random.new(seed), 0, deck, deck)
				else Match.New(seed, Random.new(seed), 0, deck)
			pair(st, "E02", 2)
			expect(Match.TryMerge(st, 1, 2, 1))
			into[st.board[2].type] = true
		end
	end
	expect(seen.Solo.E02 and seen.Solo.E03, "both Epics come up")
	expect(not (seen.Solo.C01 or seen.Solo.C02 or seen.Solo.R01), "nothing below Epic")
	expect(seen.Duel.C01 and seen.Duel.R01, "a Duel rolls the whole deck")
	local st = Match.New(1, Random.new(1), 0, { "C01", "E02" })
	pair(st, "L01", 1) -- a die that is not in the deck (hatched or copied)
	expect(Match.TryMerge(st, 1, 2), "still merges")
end)
