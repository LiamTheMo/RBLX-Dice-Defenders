-- The score rounds of a raid fight (Config/Raids Modifier.Fight.Score). Pure; ticked by RaidFight.Tick. One bar and one clock for the team:
-- reach Need points before the clock runs out and every player is offered three rule cards (Shared/RaidRules), then a dearer round starts;
-- fall short and the team loses a life. Points come from kills, merges, broken boss objects, the bosses' tasks (Rules/RaidPlay) and their health.
-- Draws from its own stream: the match rng never moves.
local Board = require(script.Parent.Board)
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

local function apply(state, score, index: number, rule)
	local seat = if index == 2 then state.partner else state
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

local function offer(state, score, cfg, now: number)
	for index = 1, state.playerCount do
		RaidScore.Pick(state, score, index, 1) -- an old offer nobody answered
		local pool, options = {}, {}
		for _, rule in Rules.List do
			table.insert(pool, rule.Id)
		end
		for i = 1, OFFER do
			options[i] = table.remove(pool, score.rng:NextInteger(1, #pool))
		end
		score.offers[index] = { options = options, at = now + cfg.Pick }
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
	for index, o in score.offers do
		if now >= o.at then
			RaidScore.Pick(state, score, index, 1)
		end
	end
	if score.have >= score.need then
		offer(state, score, cfg, now)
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
