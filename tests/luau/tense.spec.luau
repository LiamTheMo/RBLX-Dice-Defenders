-- DANGER / CLOSE CALL / Duo Merge call (client TenseLogic) and the server's Duo Merge (Rules/Match, Balance.DuoMerge).
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Balance = require(Server.Config.Balance)
local TenseLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.TenseLogic)

local function step(state, now, front, extra)
	local input = { Now = now, Front = front, Lives = 3 }
	for k, v in extra or {} do
		input[k] = v
	end
	return TenseLogic.Step(state, input)
end

test("danger starts near the base and ends with a CLOSE CALL only when no heart was lost", function()
	local s = {}
	expectEq(step(s, 0, 0.5).Level, 0)
	local on = step(s, 1, 0.75, { Pair = true })
	expectEq(on.Event, "Danger")
	expectEq(on.Text, "DANGER!", "just the word, whatever would help")
	expect(on.Guide, "the pair is lit")
	expectEq(step(s, 2, 0.9, { Ult = true, Pair = true }).Text, "DANGER!")
	expectEq(step(s, 2.5, 0.9).Level, 2)
	expectEq(step(s, 3, 0.65).Level, 1, "no flicker around the line")
	expectEq(step(s, 4, 0.3).Event, "Close")
	step(s, 20, 0.8)
	expectEq(step(s, 22, 0.1, { Lives = 2 }).Event, nil, "a heart was lost")
	step(s, 30, 0.8)
	expectEq(step(s, 32, 0.1).Event, "Close")
	step(s, 33, 0.8)
	expectEq(step(s, 36, 0.1).Event, nil, "not twice in a row")
end)

test("the partner's merge asks for mine, but only with a pair to merge", function()
	expectEq(step({}, 0, 0.1, { Mate = true }).Text, nil)
	local call = step({}, 0, 0.9, { Mate = true, Pair = true, Ult = true })
	expectEq(call.Tone, "Duo")
	expect(call.Guide)
end)

local DECK = { "C01", "C02", "C03", "C04", "C05" }
local function coop()
	local state = Match.New(1, Random.new(1), 0, DECK, DECK)
	local list = {}
	for i, kind in { "Grunt", "Boss" } do
		list[i] = { id = i, kind = kind, hp = 1e6, maxHp = 1e6, speed = 0.001, spawnAt = 0, dist = 20, seat = 1 }
		table.insert(state.enemies, list[i])
	end
	return state, list
end
local function merge(state, index)
	local seat = Match.Seat(state, index)
	for cell = 14, 15 do
		seat.board[cell] = false
		Board.Summon(seat.board, cell, "C05", seat.nextDieId)
		seat.nextDieId += 1
	end
	expect(Match.TryMerge(state, 14, 15, index), "merges")
end

test("Duo Merge: both players merging in the window hits every enemy, then recharges", function()
	local cfg = Balance.DuoMerge
	local state, list = coop()
	merge(state, 1)
	expectEq(Match.DuoView(state, 1).Mate, nil, "the one who merged is not asked again")
	expectEq(Match.DuoView(state, 2).Mate, true, "the partner is asked")
	local grunt, boss = list[1].hp, list[2].hp
	merge(state, 2)
	expectEq(Match.DuoView(state, 1).N, 1)
	expectEq(table.concat(Match.DuoView(state, 1).Cells, ","), "15,15", "where the two dice stand")
	expect(grunt - list[1].hp >= 1e6 * cfg.Mob, "every enemy")
	expect(boss - list[2].hp >= 1e6 * cfg.Boss and boss - list[2].hp < 1e6 * cfg.Mob, "a boss takes less")
	merge(state, 1)
	merge(state, 2)
	expectEq(Match.DuoView(state, 1).N, 1, "recharging")
	state.lastNow += cfg.Cooldown
	merge(state, 1)
	state.lastNow += cfg.Window + 1
	merge(state, 2)
	expectEq(Match.DuoView(state, 1).N, 1, "too late")
	merge(state, 1)
	expectEq(Match.DuoView(state, 1).N, 2, "but that merge opened a new window")
end)

test("no Duo Merge alone or against each other", function()
	expectEq(Match.DuoView(Match.New(1, Random.new(1), 0, DECK), 1), nil)
	expectEq(Match.DuoView(Match.NewDuel(1, Random.new(1), 0, DECK, DECK), 1), nil)
end)
