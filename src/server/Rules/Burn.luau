-- The Shibuya raid's burning board (Config/Raids Modifier.Burn). Pure, per seat. During a wave a cell of each board catches fire now and
-- then. The die standing on it (Seconds without a break; another die there starts the clock again) loses one pip, and the fire dies with it;
-- a die at 1 pip burns up (BossPrims.LowerPips, the one pip-loss path). A merge that lands on the cell puts the fire out. An empty cell
-- burns out by itself. While the boss's shrine stands the fires come faster. Draws from its own stream: the match rng never moves.
local Balance = require(script.Parent.Parent.Config.Balance)
local Board = require(script.Parent.Board)
local BossPrims = require(script.Parent.BossPrims)

local Burn = {}

local HOT = 0.6 -- share of the time after which the client shows the fire at full height

local function shrineStands(state, cfg): boolean
	for _, obj in state.objects or {} do
		if obj.ability == cfg.Shrine then
			return true
		end
	end
	return false
end

local function ignite(state, seat, cfg, now: number)
	local burning, free = 0, {}
	for cell = 1, Balance.BoardCells do
		if seat.burns[cell] then
			burning += 1
		else
			table.insert(free, cell)
		end
	end
	if burning >= cfg.Max then
		return
	end
	local cell = Board.Pick(state.burnRng, free, 1)[1]
	local die = seat.board[cell]
	seat.burnSerial = (seat.burnSerial or 0) + 1
	seat.burns[cell] = { id = seat.burnSerial, die = die and die.id, at = now + cfg.Seconds, hot = false }
	state.out.dirty = true
end

-- Keep only the latest result per cell. A new fire can start on the same
-- cell in this very tick, so identify which fire actually ended.
local function finish(seat, cell, now, result)
	local fire = seat.burns[cell]
	seat.burns[cell] = nil
	if result then
		seat.burnResults = seat.burnResults or {}
		seat.burnResults[cell] = { id = fire.id, at = now, result = result }
	end
end

-- One step of a run whose modifier has Burn fields.
function Burn.Tick(state, cfg, now: number)
	state.burnRng = state.burnRng or Random.new(state.runId * 31 + 17)
	local seats = { state, state.partner }
	for _, seat in seats do
		seat.burns = seat.burns or {}
		for cell, fire in table.clone(seat.burns) do
			local die = seat.board[cell]
			local id = die and die.id or nil
			if fire.die ~= id then -- a new die (or none) stands here: the clock starts over
				fire.die, fire.at = id, now + cfg.Seconds
			end
			if now >= fire.at then
				BossPrims.LowerPips(state, seat.board, cell, 1)
				finish(seat, cell, now, if die then "PipLost" else nil)
				state.out.dirty = true
				continue
			end
			local hot = id ~= nil and now >= fire.at - cfg.Seconds * (1 - HOT)
			if hot ~= fire.hot then
				fire.hot = hot
				state.out.dirty = true
			end
		end
	end
	if state.waveState ~= "Active" or state.wave < cfg.From then
		return
	end
	local gap = cfg.Every * (if shrineStands(state, cfg) then cfg.ShrineMul else 1)
	if now < (state.burnLast or -math.huge) + gap then
		return
	end
	state.burnLast = now
	for _, seat in seats do
		ignite(state, seat, cfg, now)
	end
end

-- A merge landed on `cell`: its fire goes out.
function Burn.Douse(seat, cell: number, now: number)
	if seat.burns and seat.burns[cell] then
		finish(seat, cell, now, "Douse")
	end
end

-- Hot-cell deadlines are expressed on the client's MatchClock, including
-- any current solo pause. Idle boards still have a nil active list.
function Burn.View(seat, match: any?): ({ any }?, { any }?)
	local list, ended = {}, {}
	local shift = if match then (match.paused or 0) else 0
	if match and match.pauseUntil then
		shift += match.pauseUntil - match.pauseStart
	end
	for cell, fire in seat.burns or {} do
		table.insert(
			list,
			{ C = cell, Id = fire.id, H = fire.hot or nil, At = if fire.hot then fire.at + shift else nil }
		)
	end
	for cell, receipt in seat.burnResults or {} do
		if match and match.lastNow - receipt.at <= 1 then
			table.insert(ended, { C = cell, Id = receipt.id, Result = receipt.result })
		end
	end
	return if #list > 0 then list else nil, if #ended > 0 then ended else nil
end

-- Config guard (Rules/Raids.ValidConfig).
function Burn.Valid(cfg: any): boolean
	local function num(v: any, low: number, high: number): boolean
		return type(v) == "number" and v >= low and v <= high
	end
	return type(cfg) == "table"
		and num(cfg.From, 1, 100)
		and num(cfg.Every, 1, 120)
		and num(cfg.Seconds, 1, 120)
		and num(cfg.Max, 1, Balance.BoardCells - 1)
		and num(cfg.ShrineMul, 0.1, 1)
		and type(cfg.Shrine) == "string"
end

return Burn
