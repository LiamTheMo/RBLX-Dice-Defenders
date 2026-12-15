local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local P = require(Server.Config.Progression)

local DT = 0.1
local WAVE_CAP = 400
local WALL = 150 -- seconds of real time per run; a run still alive then reports the wave it reached
local TIME_CAP = 6 * 3600

-- Jobs are spliced in by tools/sim/search.py: { id, mode, frac, a = {deck}, b = {deck}?, seed }.
-- frac 0 = every die level 1 (no upgrades), 0.5 = half of each rarity's max level, 1 = max. Account crit = all dice at that level.
local JOBS = nil --[[JOBS]]
local TRAITS = nil --[[TRAITS]]

local function levelOf(rarity, frac)
	if frac <= 0 then
		return 1
	end
	return math.max(1, math.floor(P.MaxLevel(rarity) * frac + 0.5))
end

local function accountCrit(frac)
	local total = 0
	for _, cfg in Dice.Types do
		total += P.CritOf(cfg.rarity, levelOf(cfg.rarity, frac))
	end
	return total
end

local function levelsFor(deck, frac)
	local lv = {}
	for _, id in deck do
		lv[id] = levelOf(Dice.Types[id].rarity, frac)
	end
	return lv
end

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

-- "full" player: fills the board, merges (lowest pip pair) only when full, spends spare MP on Power Ups.
local function play(state, idx)
	local seat = Match.Seat(state, idx)
	for _ = 1, 2 do
		local empties = Balance.BoardCells - count(seat.board)
		if empties > 0 and seat.mp >= Formulas.SummonCost(seat.summons) then
			Match.TrySummon(state, idx)
		elseif empties == 0 then
			local f, t = findPair(seat.board)
			if f and Match.TryMerge(state, f, t, idx) then
				-- merged
			else
				local ty = powerTarget(seat)
				if ty then Match.TryPowerUp(state, ty, idx) end
			end
		else
			local ty = powerTarget(seat)
			if ty and count(seat.board) >= 6 then Match.TryPowerUp(state, ty, idx) end
		end
	end
end


local function run(job)
	local deckA, deckB = job.a, job.b
	local la, lb = levelsFor(deckA, job.frac), if deckB then levelsFor(deckB, job.frac) else nil
	local crit = accountCrit(job.frac)
	local state = Match.New(job.seed, Random.new(job.seed), 0, deckA, deckB, crit, deckB and crit, la, lb, job.ta, job.tb)
	state.critChance = Balance.Crit.Chance
	if job.evo then -- optional: evolution stage by die id for seat one (and two), e.g. { L01 = 2 }
		Match.SetEvo(state, 1, job.evo)
		if state.partner then Match.SetEvo(state, 2, job.evo) end
	end
	state.infiniteHpMul = job.hpMul or state.infiniteHpMul -- optional: scale enemy HP (e.g. 0.1 lets the starter deck reach pip 3+ and fire its movesets)
	local t, acc, started = 0, 0, os.clock()
	local wall = false
	while state.phase == "Playing" and state.wave < WAVE_CAP do
		t += DT
		acc += DT
		if acc >= 0.25 then
			acc = 0
			play(state, 1)
			if state.partner then
				play(state, 2)
			end
		end
		Match.Step(state, t)
		if os.clock() - started > WALL then
			wall = true
			break
		end
	end
	local status = if wall then "WALL" elseif state.phase == "Playing" then "CAP" else "LOST"
	for _, seat in { state, state.partner } do -- Rules/Moveset counters: one M line per move that fired
		for key, s in seat.mvStats or {} do
			print(string.format("M\t%s\t%s\t%d\t%.0f", job.id, key, s.n, s.dmg))
		end
	end
	print(string.format("R\t%s\t%d\t%d\t%s\t%.0f\t%.0f", job.id, state.wave, state.wavesCompleted, status, t, state.damageDealt or 0))
end

test("search", function()
	if JOBS == nil then
		for id, cfg in Dice.Types do
			print("D\t" .. id .. "\t" .. cfg.rarity)
		end
		print(string.format("C\t%.0f\t%.0f\t%.0f", accountCrit(0), accountCrit(0.5), accountCrit(1)))
		return
	end
	for _, job in JOBS do
		run(job)
	end
end)
