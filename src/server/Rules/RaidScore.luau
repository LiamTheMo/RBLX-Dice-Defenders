-- The score rounds of a raid fight (Config/Raids Modifier.Fight.Score). Pure; ticked by RaidFight.Tick. One bar and one clock for the team:
-- reach Need points before the clock runs out and every player is offered three rule cards (Shared/RaidRules), then a dearer round starts;
-- fall short and the team loses a life. Points come from kills, merges, broken boss objects, the bosses' tasks (Rules/RaidPlay) and their health.
-- Draws from its own stream: the match rng never moves.
local Balance = require(script.Parent.Parent.Config.Balance)
local Board = require(script.Parent.Board)
local Economy = require(script.Parent.Economy)
local Rules = require(game:GetService("ReplicatedStorage").Shared.RaidRules)

local RaidScore = {}

local OFFER = 3

local function seatsOf(state)
	return if state.partner then { state, state.partner } else { state }
end

local function merges(state): number
	local n = 0
	for _, seat in seatsOf(state) do
		n += seat.merges or 0
	end
	return n
end

local function startRound(state, score, cfg, now: number)
	score.round += 1
	score.have = 0
	score.need = math.floor(
		(cfg.Need + cfg.Step * (score.round - 1)) * (if state.playerCount == 2 then cfg.CoopMul else 1) + 0.5
	)
	score.at = now + cfg.Seconds + score.clock
end

function RaidScore.New(state, cfg, now: number)
	local score = {
		round = 0,
		have = 0,
		need = 0,
		at = 0,
		clock = 0, -- seconds LongClock adds
		mul = 1,
		offers = {}, -- [seat] = { options = rule ids, at }
		picked = {}, -- [seat] = rule ids
		merges = merges(state),
		objects = state.objectBreaks or 0,
		health = 0,
		rng = Random.new(state.runId * 59 + 31),
	}
	startRound(state, score, cfg, now)
	return score
end

function RaidScore.Add(score, points: number)
	score.have += points * score.mul
end

local function dice(seat): { number }
	local cells = {}
	for cell, die in seat.board do
		if die and not die.lockedBy then
			table.insert(cells, cell)
		end
	end
	table.sort(cells, function(a, b)
		local p, q = seat.board[a].pip, seat.board[b].pip
		return if p ~= q then p > q else a < b
	end)
	return cells
end

-- What a deal takes (Shared/RaidRules.Deals).
local function pay(seat, rule)
	local cells = dice(seat) -- the best one first
	if rule.Crown and cells[1] then
		local die = seat.board[cells[1]]
		die.pip = math.max(1, die.pip - rule.Crown)
	end
	if rule.Fade then
		for _, cell in cells do
			seat.board[cell].pip = math.max(1, seat.board[cell].pip - 1)
		end
	end
	for _ = 1, math.min(rule.Lose or 0, #cells - 1) do -- never the last die
		seat.board[table.remove(cells)] = false
	end
	if rule.Silver then
		Economy.TryChange(seat, "mp", -seat.mp)
	end
end

local function apply(state, score, index: number, rule)
	local seat = if index == 2 then state.partner else state
	if rule.Price then
		pay(seat, rule)
	end
	seat.ruleTurn = (seat.ruleTurn or 0) + (rule.Turn or 0)
	seat.ruleLong = seat.ruleLong or rule.Long
	seat.ruleBail = (seat.ruleBail or 0) + (rule.Bail or 0)
	seat.ruleWater = (seat.ruleWater or 0) + (rule.Water or 0)
	seat.ruleDmg = (seat.ruleDmg or 0) + (rule.Dmg or 0)
	seat.ruleSpd = (seat.ruleSpd or 0) + (rule.Spd or 0)
	seat.critBonus = (seat.critBonus or 0) + (rule.Crit or 0)
	seat.ruleMp = (seat.ruleMp or 0) + (rule.Mp or 0)
	seat.ruleTap = (seat.ruleTap or 0) + (rule.Tap or 0)
	state.lives += rule.Lives or 0
	score.clock += rule.Clock or 0
	score.at += rule.Clock or 0
	score.mul += rule.Points or 0
	for _ = 1, rule.Pips or 0 do
		local cells = {}
		for cell, die in seat.board do
			if die and die.pip < Board.MAX_PIP then
				table.insert(cells, cell)
			end
		end
		if #cells > 0 then
			seat.board[cells[score.rng:NextInteger(1, #cells)]].pip += 1
		end
	end
end

-- Seat `index` takes card `slot` of its offer; false when there is none.
function RaidScore.Pick(state, score, index: number, slot: any): boolean
	local offer = score.offers[index]
	local id = offer and offer.options[slot]
	if not id then
		return false
	end
	score.offers[index] = nil
	score.picked[index] = score.picked[index] or {}
	table.insert(score.picked[index], id)
	apply(state, score, index, Rules.ById[id])
	state.out.dirty = true
	return true
end

-- An offer nobody answered: the first card counts as taken, a deal is off (its price is only ever paid by choice).
local function close(state, score, index: number)
	local offer = score.offers[index]
	if offer and Rules.ById[offer.options[1]].Price then
		score.offers[index] = nil
		state.out.dirty = true
	else
		RaidScore.Pick(state, score, index, 1)
	end
end

-- Offers every player three cards of `list` until `at`. A deal is offered only until the player has it, one that costs a life only while the
-- team can pay it.
function RaidScore.Offer(state, score, list, at: number)
	for index = 1, state.playerCount do
		close(state, score, index)
		local pool, options, has = {}, {}, score.picked[index] or {}
		for _, rule in list do
			if rule.Tap and not Balance.Tap.On then
				continue
			end
			if not (rule.Price or rule.Long) or not table.find(has, rule.Id) then
				if (rule.Lives or 0) >= 0 or state.lives > state.playerCount then
					table.insert(pool, rule.Id)
				end
			end
		end
		for i = 1, math.min(OFFER, #pool) do
			options[i] = table.remove(pool, score.rng:NextInteger(1, #pool))
		end
		score.offers[index] = if #options > 0 then { options = options, at = at } else nil
	end
end

-- Offers whose time is up.
function RaidScore.Expire(state, score, now: number)
	for index, o in score.offers do
		if now >= o.at then
			close(state, score, index)
		end
	end
end

-- `progress` = share of all the bosses' health that is gone.
function RaidScore.Tick(state, score, cfg, now: number, progress: number)
	local p = cfg.Points
	local done, broken = merges(state), state.objectBreaks or 0
	local health = math.floor(progress * p.HealthSteps)
	RaidScore.Add(
		score,
		(done - score.merges) * p.Merge + (broken - score.objects) * p.Object + (health - score.health) * p.Health
	)
	score.merges, score.objects, score.health = done, broken, health
	RaidScore.Expire(state, score, now)
	if score.have >= score.need then
		RaidScore.Offer(state, score, Rules.List, now + cfg.Pick)
		startRound(state, score, cfg, now)
		state.out.dirty = true
	elseif now >= score.at then
		state.lives -= 1
		score.missed = (score.missed or 0) + 1
		score.round -= 1 -- the same bar again
		startRound(state, score, cfg, now)
		state.out.dirty = true
	end
end

-- Part of the snapshot field Fight for seat `index`.
function RaidScore.View(score, paused: number, index: number)
	local o = score.offers[index]
	return {
		Have = math.floor(score.have),
		Need = score.need,
		At = score.at + paused,
		Round = score.round,
		Missed = score.missed,
		Offer = if o then { Options = o.options, At = o.at + paused } else nil,
		Rules = score.picked[index],
	}
end

function RaidScore.Valid(cfg: any): boolean
	if type(cfg) ~= "table" or type(cfg.Points) ~= "table" then
		return false
	end
	for _, field in { "Need", "Step", "CoopMul", "Seconds", "Pick" } do
		if type(cfg[field]) ~= "number" or cfg[field] < 1 or cfg[field] > 1000 then
			return false
		end
	end
	for _, field in { "Grunt", "Runner", "Brute", "Merge", "Object", "Win", "Health", "HealthSteps" } do
		if type(cfg.Points[field]) ~= "number" or cfg.Points[field] < 0 or cfg.Points[field] > 1000 then
			return false
		end
	end
	return true
end

return RaidScore
