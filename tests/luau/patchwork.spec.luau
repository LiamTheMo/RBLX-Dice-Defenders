-- S07 True Mohido (Rules/Board.CheckSew + Sew, Rules/Match, Rules/Moveset): a die of its pip is sewn into it and its moves run on.
local Server = game:GetService("ServerScriptService").Server
local Balance = require(Server.Config.Balance)
local Board = require(Server.Rules.Board)
local Match = require(Server.Rules.Match)
local Moveset = require(Server.Rules.Moveset)
local Quests = require(Server.Rules.Quests)

local function setup(cells, evo)
	local state = Match.New(1, Random.new(4), 0, { "S07", "M05", "C01", "C02", "L01" })
	for i = 1, #state.board do
		state.board[i] = false
	end
	for cell, d in cells do
		Board.Summon(state.board, cell, d[1], cell)
		state.board[cell].pip = d[2]
	end
	state.nextWaveAt = math.huge
	state.evos = { S07 = evo }
	return state
end

local function sewn(state, cell)
	return table.concat(Board.SewnTypes(state.board[cell]) or {}, " ")
end

test("sews from either side: True Mohido stays, +1 pip, the other cell empties", function()
	local state = setup({ [1] = { "C01", 2 }, [2] = { "S07", 2 }, [3] = { "C02", 3 } })
	expect(Match.TryMerge(state, 1, 2), "a die dragged onto it")
	expectEq(state.board[1], false, "eaten")
	expectEq(state.board[2].type .. state.board[2].pip, "S073")
	expectEq(sewn(state, 2), "C01")
	expect(Match.TryMerge(state, 2, 3), "it is dragged onto a die")
	expectEq(state.board[2], false, "it moved")
	expectEq(state.board[3].type .. state.board[3].pip, "S074")
	expectEq(sewn(state, 3), "C02 C01", "newest first")
end)

test("refuses other pips and locked dice; a Joker copies it instead", function()
	local state = setup({ [1] = { "C01", 1 }, [2] = { "S07", 2 }, [3] = { "C02", 2 }, [4] = { "M05", 2 } })
	expect(not Match.TryMerge(state, 1, 2), "other pip")
	state.board[3].lockedBy = "x"
	expect(not Match.TryMerge(state, 3, 2), "locked")
	expect(Match.TryMerge(state, 4, 2), "Joker")
	expectEq(state.board[4].type, "S07", "the Joker became one")
	expectEq(state.board[2].pip, 2, "nothing was sewn")
end)

test("keeps the last two dice, and still swaps them at pip 7", function()
	local state = setup({ [1] = { "S07", 7 }, [2] = { "C01", 7 }, [3] = { "C02", 7 }, [4] = { "L01", 7 } })
	for _, from in { 2, 3, 4 } do
		expect(Match.TryMerge(state, from, 1), "sew " .. from)
	end
	expectEq(state.board[1].pip, 7)
	expectEq(sewn(state, 1), "L01 C02")
end)

test("sewn dice act: their passives and shots count, True Mohido's own passive grows", function()
	local state = setup({ [5] = { "S07", 5 } })
	local alone = Moveset.Bonus(state, state.board[5], 0, 5)
	Board.Summon(state.board, 1, "C01", 9)
	state.board[1].pip = 5
	expect(Match.TryMerge(state, 1, 5))
	local more = Moveset.Bonus(state, state.board[5], 0, 5)
	expect(more > alone, `{alone} -> {more}`)
	local n = 0
	for _, body in Board.Bodies(state.board[5]) do
		n += 1
		body.probe = n -- a sewn body writes through to the die
	end
	expectEq(n, 2)
	expectEq(state.board[5].probe, 2)
	expectEq(state.board[5].type, "S07")
end)

test("two True Mohidos roll like any pair: another Secret of the deck, or one that keeps every patch", function()
	local seen = {}
	for seed = 1, 60 do
		local state = Match.New(1, Random.new(seed), 0, { "S07", "S06", "C01", "C02", "L01" })
		for i = 1, #state.board do
			state.board[i] = false
		end
		for cell, id in { "S07", "S07", "C01", "C02" } do
			Board.Summon(state.board, cell, id, cell)
			state.board[cell].pip = 2
		end
		state.nextWaveAt = math.huge
		expect(Match.TryMerge(state, 3, 1) and Match.TryMerge(state, 4, 2), "each sews a die in")
		expect(Match.TryMerge(state, 1, 2))
		local die = state.board[2]
		expectEq(state.board[1], false)
		expectEq(die.pip, 4)
		expectEq(sewn(state, 2), if die.type == "S07" then "C01 C02" else "")
		seen[die.type] = (seen[die.type] or 0) + 1
	end
	expect((seen.S07 or 0) > 10 and (seen.S06 or 0) > 10, "both happen")
	expectEq((seen.S07 or 0) + (seen.S06 or 0), 60, "never below its rarity")
end)

test("two True Mohidos at pip 7 still sew", function()
	local state = setup({ [1] = { "S07", 7 }, [2] = { "S07", 7 } })
	expect(Match.TryMerge(state, 1, 2))
	expectEq(state.board[2].type .. state.board[2].pip, "S077")
end)

test("becoming another die drops the threads", function()
	local state = setup({ [1] = { "S07", 2 }, [2] = { "C01", 2 } })
	expect(Match.TryMerge(state, 2, 1))
	Board.Retype(state.board[1], "C02")
	expectEq(Board.SewnTypes(state.board[1]), nil)
end)

test("only the World 4 boss drops it, only in World 4", function()
	local hit, miss = 0, 0
	for _ = 1, 40000 do
		if Quests.BossDieDrop(1000, "IceDragon", 4) == "S07" then
			hit += 1
		end
		if Quests.BossDieDrop(1000, "IceDragon", 1) then
			miss += 1
		end
	end
	expectEq(miss, 0, "not in World 1")
	expect(hit > 200 and hit < 600, hit .. " drops in 40,000 at the 1% cap")
	expectEq(Balance.BossDice.IceDragon, "S07")
end)
