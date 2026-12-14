-- Stage clear sim: a starter deck (all level 1 Commons, no traits, no crit bonus) through each story stage, two player styles.
-- Run: python tools/sim/stages.py [seeds]. Prints  R <stage> <bot> <seed> <result> <wave>.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)

local DT = 0.1
local SEEDS = nil --[[SEEDS]]
local DECK = Dice.Deck
local GOAL = 25
local MULS = { 1, 0.8, 0.65, 0.5, 0.4, 0.3, 0.2 }

local function findPair(board)
	local seen, bestPip, bf, bt = {}, nil, nil, nil
	for cell = 1, Balance.BoardCells do
		local d = board[cell]
		if d and d.pip < Board.MAX_PIP then
			local key = d.type .. "|" .. d.pip
			if seen[key] == nil then
				seen[key] = cell
			elseif bestPip == nil or d.pip < bestPip then
				bestPip, bf, bt = d.pip, seen[key], cell
			end
		end
	end
	return bf, bt
end

local function count(board)
	local n = 0
	for _, d in board do
		if d then n += 1 end
	end
	return n
end

local function powerTarget(seat)
	local c = {}
	for _, d in seat.board do
		if d then c[d.type] = (c[d.type] or 0) + 1 end
	end
	local best, bc, bt
	for _, id in seat.deck do
		local tier = seat.tiers[id]
		if tier and Formulas.PowerUpCost(tier) ~= nil then
			local n = c[id] or 0
			if best == nil or n > bc or (n == bc and tier < bt) then best, bc, bt = id, n, tier end
		end
	end
	return best
end

-- "full": fills the board, merges only when full, spends spare MP on Power Ups.
local function full(state)
	local seat = Match.Seat(state, 1)
	for _ = 1, 2 do
		local empties = Balance.BoardCells - count(seat.board)
		if empties > 0 and seat.mp >= Formulas.SummonCost(seat.summons) then
			Match.TrySummon(state, 1)
		elseif empties == 0 then
			local f, t = findPair(seat.board)
			if not (f and Match.TryMerge(state, f, t, 1)) then
				local ty = powerTarget(seat)
				if ty then Match.TryPowerUp(state, ty, 1) end
			end
		else
			local ty = powerTarget(seat)
			if ty and count(seat.board) >= 6 then Match.TryPowerUp(state, ty, 1) end
		end
	end
end

-- "eager": a careless new player, merges any pair the moment it exists, summons otherwise.
local function eager(state)
	local seat = Match.Seat(state, 1)
	for _ = 1, 2 do
		local f, t = findPair(seat.board)
		if f and Match.TryMerge(state, f, t, 1) then
			continue
		end
		if count(seat.board) < Balance.BoardCells and seat.mp >= Formulas.SummonCost(seat.summons) then
			Match.TrySummon(state, 1)
		end
	end
end

local BOTS = { full = full, eager = eager }

local function run(stage, botName, seed, mul)
	local state = Match.New(seed, Random.new(seed), 0, DECK, nil, 0, nil, nil, nil, nil, nil, 1)
	if stage == 0 then
		state.infiniteHpMul = mul -- an HP multiplier scan on the Infinite path; reaching GOAL waves counts as a clear
	else
		state.stage = stage
	end
	local t, acc = 0, 0
	while state.phase == "Playing" and t < 4 * 3600 and (stage ~= 0 or state.wavesCompleted < GOAL) do
		t += DT
		acc += DT
		if acc >= 0.25 then
			acc = 0
			BOTS[botName](state)
		end
		Match.Step(state, t)
	end
	local res = if stage == 0 and state.wavesCompleted >= GOAL then "Cleared" else tostring(state.result)
	print(string.format("R\t%s\t%s\t%d\t%s\t%d", if stage == 0 then "m" .. mul else tostring(stage), botName, seed, res, state.wave))
end

test("stages", function()
	for stage = 1, 6 do
		for botName in BOTS do
			for seed = 1, SEEDS or 1 do
				run(stage, botName, seed)
			end
		end
	end
	for _, mul in MULS do
		for botName in BOTS do
			for seed = 1, SEEDS or 1 do
				run(0, botName, seed, mul)
			end
		end
	end
end)
