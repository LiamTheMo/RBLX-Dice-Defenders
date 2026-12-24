-- M05 Joker (copies a die of its pip) and M06 Growth (gains a pip and re-rolls on a timer): Rules/Board.CheckCopy, Rules/Match.
local Server = game:GetService("ServerScriptService").Server
local Board = require(Server.Rules.Board)
local Match = require(Server.Rules.Match)

local DECK = { "M05", "M06", "C01", "C02", "C03" }

-- A Solo match with `cells` = { [cell] = { type, pip } } on the board and no waves coming.
local function setup(cells, deck)
	local state = Match.New(1, Random.new(4), 0, deck or DECK)
	for i = 1, #state.board do
		state.board[i] = false
	end
	for cell, d in cells do
		Board.Summon(state.board, cell, d[1], cell)
		state.board[cell].pip = d[2]
	end
	state.nextWaveAt = math.huge
	return state
end

local function advance(state, from: number, to: number)
	for t = from, to, 0.25 do
		Match.Step(state, t)
	end
end

local function face(die)
	return if die then die.type .. die.pip else "-"
end

test("Joker turns into the die it is dragged onto: both stay, same pips, not a merge", function()
	local state = setup({ [1] = { "M05", 3 }, [2] = { "C01", 3 } })
	expect(Match.TryMerge(state, 1, 2), "copies")
	expectEq(face(state.board[1]) .. " " .. face(state.board[2]), "C013 C013", "both are Manacite at pip 3")
	expectEq(state.merges or 0, 0, "no merge counted")
	expect(Match.TryMerge(state, 1, 2), "the pair now merges like any other")
	expectEq(state.board[1], false, "merged away")
	expectEq(state.board[2].pip, 4, "+1 pip")
end)

test("Joker works from either side and at pip 7; other pips, locks and itself are refused", function()
	local state = setup({ [1] = { "C02", 7 }, [2] = { "M05", 7 }, [3] = { "C02", 6 }, [4] = { "M05", 2 } })
	expect(Match.TryMerge(state, 1, 2), "a die dragged onto the Joker")
	expectEq(face(state.board[1]) .. " " .. face(state.board[2]), "C027 C027", "the Joker changed, not the other")
	expectEq(select(2, Match.TryMerge(state, 4, 3)), "IllegalMerge", "different pips")
	expectEq(select(2, Match.TryMerge(state, 4, 4)), "IllegalMerge", "itself")
	expectEq(select(2, Match.TryMerge(state, 4, 9)), "IllegalMerge", "an empty cell")
	state.board[3].pip, state.board[3].lockedBy = 2, 1
	expectEq(select(2, Match.TryMerge(state, 4, 3)), "IllegalMerge", "a locked die")
end)

test("Joker on Joker is a normal merge: +1 pip and a random die of the deck; not at pip 7", function()
	local state = setup({ [1] = { "M05", 2 }, [2] = { "M05", 2 }, [3] = { "M05", 7 }, [4] = { "M05", 7 } })
	expect(Match.TryMerge(state, 1, 2), "merges")
	expectEq(state.board[1], false, "one is gone")
	expect(state.board[2].pip == 3 and table.find(DECK, state.board[2].type) ~= nil, "pip 3, from the deck")
	expectEq(state.merges, 1, "counted")
	expectEq(select(2, Match.TryMerge(state, 3, 4)), "IllegalMerge", "two pip 7 Jokers")
end)

test("Growth: +1 pip and a random deck die every 30 s", function()
	local state = setup({ [5] = { "M06", 1 } }, { "C01", "C02", "C03", "C04", "C05" })
	advance(state, 0, 29.5)
	expectEq(face(state.board[5]), "M061", "nothing before 30 s")
	advance(state, 29.75, 31)
	expectEq(state.board[5].pip, 2, "+1 pip")
	expect(string.sub(state.board[5].type, 1, 1) == "C", "a die of the deck")
	advance(state, 31, 70)
	expectEq(state.board[5].pip, 2, "the new die does not grow")
	expectEq(state.merges or 0, 0, "not a merge")
end)

test("Growth can roll Growth and starts over; it stops at pip 7", function()
	local only = { "M06", "M06", "M06", "M06", "M06" }
	local state = setup({ [5] = { "M06", 5 } }, only)
	advance(state, 0, 31)
	expectEq(face(state.board[5]), "M066", "first growth")
	advance(state, 31, 59)
	expectEq(state.board[5].pip, 6, "a fresh 30 s")
	advance(state, 59, 62)
	expectEq(face(state.board[5]), "M067", "second growth")
	advance(state, 62, 130)
	expectEq(face(state.board[5]), "M067", "stays at the top")
end)

test("a Joker that copies a Growth starts its own timer", function()
	local state = setup({ [1] = { "M06", 1 }, [2] = { "M05", 1 } }, { "C01", "C02", "C03", "C04", "C05" })
	advance(state, 0, 20)
	expect(Match.TryMerge(state, 2, 1), "copies the Growth")
	advance(state, 20, 31)
	expect(state.board[1].pip == 2 and face(state.board[2]) == "M061", "only the first one is due")
	advance(state, 31, 51)
	expectEq(state.board[2].pip, 2, "30 s after the copy")
end)

test("a morph that ends tells the clients, so the board never shows a type the server no longer has", function()
	local state = setup({ [1] = { "C01", 2 }, [2] = { "C02", 2 } })
	state.board[1].morphFrom, state.board[1].morphUntil = "C02", 1
	Match.TakeOut(state)
	advance(state, 0, 0.75)
	expectEq(select(2, Match.TakeOut(state)), false, "nothing changed yet")
	advance(state, 1, 1.5)
	expectEq(face(state.board[1]), "C022", "back to its own type")
	expectEq(select(2, Match.TakeOut(state)), true, "a new snapshot goes out")
	expect(Match.TryMerge(state, 1, 2), "and the pair merges")
end)
