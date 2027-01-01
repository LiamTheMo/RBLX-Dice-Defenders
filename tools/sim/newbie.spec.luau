local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local function pair(board)
	local seen = {}
	for c = 1, Balance.BoardCells do local d = board[c]
		if d and d.pip < Board.MAX_PIP then local k = d.type .. d.pip
			if seen[k] then return seen[k], c end seen[k] = c end end
	return nil
end
local BOTS = {
	{ "2 summons, 1 merge, then nothing", 3, 2, 1 }, { "2 summons, never merges", 3, 2, 0 },
	{ "4 summons, 1 merge, then nothing", 3, 4, 1 },
	{ "summons on, never merges", 4, 999, 0 },
	{ "one press every 15 s", 15, 999, 999 }, { "one press every 10 s", 10, 999, 999 },
	{ "one press every 6 s", 6, 999, 999 }, { "one press every 3 s", 3, 999, 999 },
}
for i, b in BOTS do
	for seed = 1, 20 do
		local s = Match.New(seed, Random.new(seed), 0, Dice.Deck, nil, 0, nil, nil, nil, nil, nil, 1)
		s.stage = 1
		local seat = Match.Seat(s, 1)
		seat.firstPair = true
		Match.HoldFirstWave(s)
		local t, nextAt, sm, mg, first, w5 = 0, b[2], 0, 0, nil, nil
		while s.phase == "Playing" and t < 1800 do
			t += 0.1
			if t >= nextAt then
				nextAt = t + b[2]
				local f, to = pair(seat.board)
				if f and mg < b[4] and Match.TryMerge(s, f, to, 1) then mg += 1
				elseif sm < b[3] and Match.TrySummon(s, 1) then sm += 1 end
			end
			Match.Step(s, t)
			if s.wave >= 5 and not w5 then w5 = t end
		end
		print(string.format("R\t%d\t%s\t%s\t%d\t%.0f\t%.0f", i, b[1], tostring(s.result), s.wavesCompleted, t, w5 or -1))
	end
end
