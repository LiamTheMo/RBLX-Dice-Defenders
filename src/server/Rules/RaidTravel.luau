-- The travelling board of the two Legends of Uruk raids (Config/Raids Modifier.Fight.Travel; design: docs/EVENT_URUK.md 4 and 5). Pure; run by
-- RaidFight. Every boss phase names the Stop it is fought at (Shared/RaidStops); between two stops the board rides for Ride seconds, whatever is
-- on the roads stays behind and every player is offered three cards. state.roads = { mode, shape, guard, n } is what Match reads: the roads
-- enemies come down, and with guard which dice reach them.
--   Wagon: dice guard the road beside them, the boss goes from road to road (Hop), Turn swings the whole board round.
--   Barge: every die reaches everything, but the water climbs the board row by row; dice under it rest. A merge bails, a stop passed empties it.
-- Draws from its own stream: the match rng never moves.
local Balance = require(script.Parent.Parent.Config.Balance)
local RaidScore = require(script.Parent.RaidScore)
local Validate = require(script.Parent.Validate)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RaidStops = require(game:GetService("ReplicatedStorage").Shared.RaidStops)
local Rules = require(game:GetService("ReplicatedStorage").Shared.RaidRules)

local RaidTravel = {}

local ROWS, COLS, CELLS = Layout.ROWS, Layout.COLS, Balance.BoardCells

local function seatsOf(state)
	return if state.partner then { state, state.partner } else { state }
end

-- Every place a boss can stand at this stop: { road, dist }.
local function places(state): { any }
	local list = {}
	for n, road in RaidStops.Roads(state.roads.mode, state.roads.shape) do
		for _, stand in road.Stand do
			table.insert(list, { road = n, dist = stand[1] * Layout.PathLength })
		end
	end
	return list
end

-- From now on enemies come down the roads of this stop.
local function lay(state, travel, stop: string)
	travel.n += 1
	local shape = RaidStops.List[stop].Shape
	state.roads = {
		mode = state.mode,
		shape = shape,
		guard = travel.cfg.Kind == "Wagon",
		count = #RaidStops.Roads(state.mode, shape),
		n = 0,
	}
	travel.places = places(state)
	travel.place = travel.places[1]
	travel.next = nil
end

-- The run begins at the first phase's stop. Call it before the boss stands: standBoss asks Place.
function RaidTravel.Start(state, cfg, stop: string)
	local travel = {
		cfg = cfg,
		n = 0,
		rng = Random.new(state.runId * 61 + 37),
		-- the fields RaidScore.Pick works on
		cards = { offers = {}, picked = {}, rng = Random.new(state.runId * 67 + 41), clock = 0, at = 0, mul = 1 },
	}
	for _, seat in seatsOf(state) do
		seat.water, seat.bailed, seat.turnAt = 0, seat.merges or 0, 0
	end
	travel.stop = stop
	lay(state, travel, stop)
	return travel
end

-- The next road an enemy comes down, in turn.
function RaidTravel.Road(state): number
	local roads = state.roads
	roads.n = roads.n % roads.count + 1
	return roads.n
end

-- The board an enemy on this road belongs to: the first it passes.
function RaidTravel.SeatOf(state, road: number): number
	return if RaidStops.Roads(state.roads.mode, state.roads.shape)[road].Sides[1][2] then 1 else state.playerCount
end

function RaidTravel.Key(state, road: number): string
	return RaidStops.Key(state.roads.mode, state.roads.shape, road)
end

-- Whether the die of seat `index` on `cell` reaches this enemy from where it stands.
function RaidTravel.Reaches(state, index: number, cell: number, enemy): boolean
	local roads = state.roads
	if not (roads and roads.guard) then
		return true
	end
	local road = RaidStops.Roads(roads.mode, roads.shape)[enemy.road or 1]
	local seat = if index == 2 then state.partner else state
	local boss = enemy.standing ~= nil and not seat.ruleLong -- the card Long Arms: the middle reaches him too
	local side = RaidStops.Side(road, enemy.dist / Layout.PathLength, index)
	return RaidStops.Reaches(RaidStops.Guard(roads.mode, roads.shape, index, cell), side, boss)
end

-- The side of seat `index`'s board the boss stands at, where that matters (Wagon).
function RaidTravel.BossSide(state, index: number): string?
	local roads = state.roads
	if not (roads and roads.guard) then
		return nil
	end
	local place = state.travel.place
	return RaidStops.Side(RaidStops.Roads(roads.mode, roads.shape)[place.road], place.dist / Layout.PathLength, index)
end

-- Barge: how many rows of a board are under water, from the front one on.
function RaidTravel.Rows(seat): number
	return math.min(ROWS, math.floor((seat.water or 0) * ROWS + 1e-9))
end

function RaidTravel.Under(seat, cell: number): boolean
	return seat.water ~= nil and (cell - 1) // COLS >= ROWS - RaidTravel.Rows(seat)
end

-- Leaves for the stop `to`: the board rides, the cards are offered. The roads are already the next ones (nobody walks during a ride).
function RaidTravel.Leave(state, travel, to: string, now: number)
	travel.rideUntil, travel.to = now + travel.cfg.Ride, to
	lay(state, travel, to)
	RaidScore.Offer(state, travel.cards, Rules.Pools[travel.cfg.Kind], now + travel.cfg.Pick)
	for _, seat in seatsOf(state) do
		seat.water = 0
	end
	state.out.dirty = true
end

function RaidTravel.Arrive(state, travel)
	travel.stop, travel.rideUntil, travel.to = travel.to, nil, nil
	state.out.dirty = true
end

-- Names the place the boss goes to next, never the one he is at; nil when he has only one.
function RaidTravel.Mark(state, travel, at: number): boolean
	local others = {}
	for _, place in travel.places do
		if place ~= travel.place then
			table.insert(others, place)
		end
	end
	if #others == 0 then
		return false
	end
	local place = others[travel.rng:NextInteger(1, #others)]
	travel.next = { place = place, at = at }
	state.out.dirty = true
	return true
end

function RaidTravel.Hop(state, travel): any
	travel.place, travel.next = (travel.next or { place = travel.place }).place, nil
	state.out.dirty = true
	return travel.place
end

-- Swings the board of seat `index` round by half a turn: cell i changes places with 16 - i. A chained die and the one across from it stay.
function RaidTravel.Turn(state, index: number, now: number): boolean
	local travel = state.travel
	local seat = if index == 2 then state.partner else state
	if not travel or travel.cfg.Kind ~= "Wagon" or not seat or now < seat.turnAt then
		return false
	end
	for cell = 1, CELLS // 2 do
		local a, b = seat.board[cell], seat.board[CELLS + 1 - cell]
		if not (a and a.lockedBy) and not (b and b.lockedBy) then
			seat.board[cell], seat.board[CELLS + 1 - cell] = b, a
		end
	end
	seat.turnAt = now + travel.cfg.Turn / (1 + (seat.ruleTurn or 0))
	seat.turns = (seat.turns or 0) + 1
	state.out.dirty = true
	return true
end

-- Barge: share of the board's height the water climbs in a second.
local function climb(travel, seat): number
	local water = travel.cfg.Water
	return water.Rise * travel.n ^ water.Grow * (1 + (seat.ruleWater or 0)) * (travel.leak or 1)
end

function RaidTravel.Tick(state, travel, now: number, dt: number)
	RaidScore.Expire(state, travel.cards, now)
	local water = travel.cfg.Water
	if not water then
		return
	end
	travel.leak, travel.plug = 1, nil -- what the boss put up (BossAbilityLib Object.Leak / Plug)
	for _, obj in state.objects or {} do
		travel.leak = math.max(travel.leak, obj.spec.Leak or 1)
		travel.plug = travel.plug or obj.spec.Plug
	end
	for _, seat in seatsOf(state) do
		local rows = RaidTravel.Rows(seat)
		local merges = seat.merges or 0
		local bailed = if travel.plug then 0 else (merges - seat.bailed) * water.Merge * (1 + (seat.ruleBail or 0))
		seat.bailed = merges
		local rise = if travel.rideUntil then 0 else climb(travel, seat)
		seat.water = math.max(0, seat.water - bailed) + rise * dt
		for cell = 1, CELLS do
			local die = seat.board[cell]
			if die then
				die.wet = RaidTravel.Under(seat, cell) or nil -- Match and Moveset let it rest
			end
		end
		if seat.water >= 1 then
			state.lives -= 1
			seat.water, seat.sunk = water.After, (seat.sunk or 0) + 1
			state.out.dirty = true
		elseif rows ~= RaidTravel.Rows(seat) or bailed > 0 then
			state.out.dirty = true
		end
	end
end

-- Part of the snapshot field Fight for seat `index`.
function RaidTravel.View(state, travel, index: number)
	local seat = if index == 2 and state.partner then state.partner else state
	local paused = state.paused
	local offer = travel.cards.offers[index]
	return {
		Kind = travel.cfg.Kind,
		Stop = travel.stop,
		N = travel.n,
		Ahead = travel.ahead, -- the stop after this one (or after the one he rides to), to be seen up the road
		RideUntil = if travel.rideUntil then travel.rideUntil + paused else nil,
		RideTo = travel.to,
		Ride = travel.cfg.Ride,
		Road = travel.place.road, -- where the boss is
		Dist = travel.place.dist,
		Next = if travel.next
			then { Road = travel.next.place.road, Dist = travel.next.place.dist, At = travel.next.at + paused }
			else nil,
		TurnAt = if travel.cfg.Kind == "Wagon" then seat.turnAt + paused else nil,
		Turn = travel.cfg.Turn,
		Turns = seat.turns,
		AllyTurns = if state.partner then (if seat == state then state.partner else state).turns else nil,
		Water = if travel.cfg.Water then seat.water else nil,
		AllyWater = if travel.cfg.Water and state.partner
			then (if seat == state then state.partner else state).water
			else nil,
		Rise = if travel.cfg.Water and not travel.rideUntil then climb(travel, seat) else nil,
		Sunk = seat.sunk,
		Leak = if (travel.leak or 1) > 1 then true else nil,
		Plug = travel.plug,
		Long = seat.ruleLong,
		Offer = if offer then { Options = offer.options, At = offer.at + paused } else nil,
		Rules = travel.cards.picked[index],
	}
end

function RaidTravel.Valid(cfg: any): boolean
	local function num(v: any, low: number, high: number): boolean
		return type(v) == "number" and v >= low and v <= high
	end
	return type(cfg) == "table"
		and Rules.Pools[cfg.Kind] ~= nil
		and num(cfg.Ride, 2, 20)
		and num(cfg.Pick, 3, 60)
		and num(cfg.Warn, 1, 10)
		and Validate.IsInt(cfg.Hops, 0, 9)
		and (cfg.Kind ~= "Wagon" or num(cfg.Turn, 1, 120))
		and (
			cfg.Water == nil
			or (
				num(cfg.Water.Rise, 1e-4, 1)
				and num(cfg.Water.Merge, 0, 1)
				and num(cfg.Water.Grow, 0, 2)
				and num(cfg.Water.After, 0, 0.99)
			)
		)
end

return RaidTravel
