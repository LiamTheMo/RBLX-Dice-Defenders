-- Bots through the two Legends of Uruk raids (Config/Raids 7-12): one action per Balance step, they do the boss's task first, then keep the
-- board going, and tap the boss now and then. On the wagon they bring their best dice beside the boss, on the barge they merge against the water,
-- they step out of a marked cell when they see it in time, and take a random card. Run: python tools/sim/raids.py. Prints  R <raid> <deck> <players> <seed> <result> <seconds> <health left> <lives>.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local RaidFight = require(Server.Rules.RaidFight)
local RaidTravel = require(Server.Rules.RaidTravel)
local Raids = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local P = require(Server.Config.Progression)

local JOBS = nil --[[JOBS]]
local DT, ACTION, TAP = 0.1, 0.9, 0.5

local function levelOf(rarity, frac)
	return math.max(1, math.floor(P.MaxLevel(rarity) * frac + 0.5))
end

local function find(board, test)
	local best
	for cell = 1, Balance.BoardCells do
		local d = board[cell]
		if d and test(d, cell) and (best == nil or d.pip > board[best].pip) then
			best = cell
		end
	end
	return best
end

local function pairOf(board, test)
	local seen, a, b, low = {}, nil, nil, 99
	for cell = 1, Balance.BoardCells do
		local d = board[cell]
		if d and d.pip < Board.MAX_PIP then
			local key = d.type .. d.pip
			local other = seen[key]
			if other and d.pip < low and (test == nil or test(cell) or test(other)) then
				a, b, low = other, cell, d.pip
			end
			seen[key] = if other and test and test(other) then other else cell
		end
	end
	return a, b
end

-- One step of the boss's task on this board; true when something was done.
local function duty(state, idx, seat, view)
	local board = seat.board
	if view.Kind == "Auras" then
		local lit = {}
		for _, light in view.Lights do
			lit[light.Cell] = not light.Out or nil
		end
		local a, b = pairOf(board, function(cell)
			return lit[cell]
		end)
		return a ~= nil and Match.TryMerge(state, a, b, idx)
	elseif view.Kind == "Scales" or view.Kind == "Charge" then
		local want, spare = nil, {}
		if view.Kind == "Charge" then
			want = if view.Have < view.Need then view.Cells else nil
		else
			local low = if view.Have[1] < view.Have[2] then 1 else 2
			want = if view.Have[low] < view.Need then view.Pans[low] else nil
			if want and view.Have[3 - low] > view.Need then
				for _, cell in view.Pans[3 - low] do
					spare[cell] = board[cell] and view.Have[3 - low] - board[cell].pip >= view.Need
				end
			end
			for _, cell in view.Pans[3 - low] do
				spare[cell] = spare[cell] or false
			end
		end
		if want == nil then
			return false
		end
		local to
		for _, cell in want do
			if to == nil or (if board[cell] then board[cell].pip else 0) < (if board[to] then board[to].pip else 0) then
				to = cell
			end
		end
		local from = find(board, function(d, cell)
			return not table.find(want, cell)
				and spare[cell] ~= false
				and d.pip > (if board[to] then board[to].pip else 0)
		end)
		return from ~= nil and Match.TryMerge(state, from, to, idx)
	elseif view.Kind == "Flood" then
		local held = {}
		for _, lamp in view.Lamps do
			held[lamp.Cell] = true
		end
		for _, lamp in view.Lamps do
			if not lamp.Lit then
				local from = find(board, function(d, cell)
					return not d.taint and d.pip >= view.Need and not held[cell]
				end)
				if from and Match.TryMerge(state, from, lamp.Cell, idx) then
					return true
				end
			end
		end
	elseif view.Kind == "Twins" then
		local held = {}
		for _, pair in view.Twins do
			held[pair.A], held[pair.B] = pair.Lit or nil, pair.Lit or nil
		end
		for _, pair in view.Twins do
			for _, ends in if pair.Lit then {} else { { pair.A, pair.B }, { pair.B, pair.A } } do
				local d = board[ends[1]]
				local mate = d
					and d.pip >= (view.Low or 1)
					and find(board, function(o, cell)
						return o.pip == d.pip and cell ~= ends[1] and not held[cell]
					end)
				if mate and Match.TryMerge(state, mate, ends[2], idx) then
					return true
				end
			end
			if not pair.Lit then -- neither has a partner: bring one half of a pair first
				local seen = {}
				for cell = 1, Balance.BoardCells do
					local d = board[cell]
					if d and not held[cell] and d.pip >= (view.Low or 1) then
						if seen[d.pip] and cell ~= pair.A and Match.TryMerge(state, cell, pair.A, idx) then
							return true
						end
						seen[d.pip] = true
					end
				end
			end
		end
	elseif view.Kind == "Herd" then
		for _, beast in view.Herd do
			local d = beast.Next and board[beast.Next]
			if d then
				local to = find(board, function(o, cell)
					return cell ~= beast.Next and o.type == d.type and o.pip == d.pip
				end)
				for cell = 1, Balance.BoardCells do
					to = to or not board[cell] and cell or nil
				end
				if to and Match.TryMerge(state, beast.Next, to, idx) then
					return true
				end
			end
		end
	elseif view.Kind == "Gates" and not view.Paid then
		local best
		for cell = 1, Balance.BoardCells do
			local d = board[cell]
			if d and not d.lockedBy and d.pip >= view.Need and (best == nil or d.pip < board[best].pip) then
				best = cell
			end
		end
		return best ~= nil and best ~= view.Cell and Match.TryMerge(state, best, view.Cell, idx)
	end
	return false
end

local function weight(d)
	return if d then 3 ^ d.pip * (Dice.Types[d.type].dmg or 1) else 0
end

-- The best dice go beside the boss: the wagon turns if that brings more over, else one die changes places. True when something was done.
local function follow(state, idx, seat)
	local boss, board = state.fight.boss, seat.board
	if boss.away or not state.roads.guard then
		return false
	end
	local near, sum, across = {}, 0, 0
	for cell = 1, 15 do
		near[cell] = RaidTravel.Reaches(state, idx, cell, boss)
		sum += if near[cell] then weight(board[cell]) else 0
		across += if near[cell] then weight(board[16 - cell]) else 0
	end
	if across > sum * 1.5 and Match.TurnBoard(state, idx) then
		return true
	end
	local from, to
	for cell = 1, 15 do
		if near[cell] then
			to = if to == nil or weight(board[cell]) < weight(board[to]) then cell else to
		elseif board[cell] then
			from = if from == nil or weight(board[cell]) > weight(board[from]) then cell else from
		end
	end
	return from ~= nil
		and to ~= nil
		and weight(board[from]) > weight(board[to]) * 1.5
		and Match.TryMerge(state, from, to, idx)
end

-- Steps out of a cell he is about to strike.
local function dodge(state, idx, seat, fight)
	local marked = {}
	for _, cut in fight.Cuts or {} do
		for _, cell in cut.Cells do
			marked[cell] = true
		end
	end
	local from = find(seat.board, function(_, cell)
		return marked[cell]
	end)
	if from == nil then
		return false
	end
	for cell = 1, 15 do
		if not marked[cell] and not seat.board[cell] then
			return Match.TryMerge(state, from, cell, idx)
		end
	end
	return false
end

local function act(state, idx, skill)
	local seat = Match.Seat(state, idx)
	local fight = RaidFight.View(state, idx)
	local travel = fight and fight.Travel
	if travel and travel.Offer then
		RaidFight.Pick(state, idx, state.rng:NextInteger(1, #travel.Offer.Options))
	end
	if fight and fight.Cuts and state.rng:NextNumber() < skill and dodge(state, idx, seat, fight) then
		return
	end
	if travel and not travel.RideUntil and state.rng:NextNumber() < skill * 0.6 and follow(state, idx, seat) then
		return
	end
	if fight and fight.Play and state.rng:NextNumber() < skill and duty(state, idx, seat, fight.Play) then
		return
	end
	local board, empties = seat.board, 0
	for cell = 1, Balance.BoardCells do
		empties += if board[cell] then 0 else 1
	end
	local a, b = pairOf(board, function(cell)
		return board[cell].taint
	end)
	if a and (board[a].taint or board[b].taint) and Match.TryMerge(state, a, b, idx) then
		return
	end
	if travel and travel.Water and travel.Water > 0.3 and state.rng:NextNumber() < skill then
		a, b = pairOf(board)
		if a and Match.TryMerge(state, a, b, idx) then
			return
		end
	end
	if empties > 0 and seat.mp >= Formulas.SummonCost(seat.summons) then
		Match.TrySummon(state, idx)
	elseif empties <= 2 then
		a, b = pairOf(board)
		if a then
			Match.TryMerge(state, a, b, idx)
		end
	end
end

local function run(job)
	local raid = Raids.List[job.raid]
	local levels, evo, crit = {}, {}, 0
	for _, id in job.deck do
		levels[id] = levelOf(Dice.Types[id].rarity, job.frac)
		evo[id] = job.evo or 0
	end
	for _, cfg in Dice.Types do
		crit += P.CritOf(cfg.rarity, levelOf(cfg.rarity, job.frac))
	end
	local two = job.players == 2
	local s = Match.New(
		job.seed,
		Random.new(job.seed),
		0,
		job.deck,
		if two then job.deck else nil,
		crit,
		if two then crit else nil,
		levels,
		if two then levels else nil
	)
	s.stage, s.world = raid.Stage, raid.World
	s.critChance = Balance.Crit.Chance
	for seat = 1, job.players do
		Match.SetEvo(s, seat, evo)
	end
	Match.SetModifier(s, raid.Modifier)
	local t, last, tapped, tasks = 0, 0, 0, {}
	local seen = 0
	while s.phase == "Playing" and t < 1200 do
		t += DT
		Match.Step(s, t)
		if t - last >= ACTION then
			last = t
			for seat = 1, job.players do
				act(s, seat, job.skill)
			end
		end
		if Balance.Tap.On and t - tapped >= TAP and s.fight then
			tapped = t
			Match.Tap(s, 1, "Boss", s.fight.boss.id)
		end
		local played = s.fight and s.fight.played
		if played and played.n > seen then
			seen = played.n
			local key = s.fight.index .. "." .. s.fight.phase
			tasks[key] = tasks[key] or { 0, 0 }
			tasks[key][1] += 1
			tasks[key][2] += played.won
		end
	end
	local words = {}
	for key, row in tasks do
		table.insert(words, string.format("%s:%.2f(%d)", key, row[2] / row[1], row[1]))
	end
	table.sort(words)
	print(
		string.format(
			"R\t%d\t%s\t%d\t%d\t%s\t%.0f\t%.2f\t%d\t%s",
			job.raid,
			job.name,
			job.players,
			job.seed,
			s.phase .. "/" .. tostring(s.result or ""),
			t,
			if s.fight then RaidFight.View(s, 1).AllLeft else 1,
			s.lives,
			table.concat(words, " ")
				.. (if s.travel then ` stop {s.travel.n} sunk {s.sunk or 0} turns {s.turns or 0}` else "")
		)
	)
end

test("raids", function()
	for _, job in JOBS or {} do
		run(job)
	end
end)
