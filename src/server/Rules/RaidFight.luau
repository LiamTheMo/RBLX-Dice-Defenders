-- The raid as one long boss fight (Config/Raids Modifier.Fight). Pure; ticked by Match.Step in place of the wave spawns. The boss stands at
-- the head of the street from the start and never walks. His loop: rest, an opener of the phase (fire arrow, bone shrine), then Cuts slashes.
-- Each slash marks the same cells on every board for Warn seconds; a die still on one when it lands loses a pip (BossPrims.LowerPips), so
-- players move dice to empty cells (Match.TryMerge). After the last slash he is open for Open seconds and takes OpenMul times the damage.
-- Half way through each phase the loop is one domain clash instead: the players merge Need times together before it closes, or lose a life.
-- A raid may list Bosses instead: they come one after the other, each with its own kit, slash and phases, and HpShare of the raid's health.
-- A phase may hold Play instead of Cuts (Rules/RaidPlay): he sets the players a task; doing it opens him, failing brings his blow down.
-- Optional on top: Looks = the models its curses wear, Score = the score rounds (Rules/RaidScore), Clash, Guests, Opener lists.
-- With Travel the board itself moves (Rules/RaidTravel): every phase names its Stop, a new one means a ride; he changes roads between his loops.
-- Every WAVES-th part of the health counts as a wave, so run pay, quests and the dice's wave rules work as in a stage run.
-- Draws from its own stream: the match rng never moves.
local Balance = require(script.Parent.Parent.Config.Balance)
local BossPrims = require(script.Parent.BossPrims)
local Economy = require(script.Parent.Economy)
local Formulas = require(script.Parent.Formulas)
local RaidPlay = require(script.Parent.RaidPlay)
local RaidScore = require(script.Parent.RaidScore)
local RaidTravel = require(script.Parent.RaidTravel)
local Validate = require(script.Parent.Validate)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)
local Kits = require(game:GetService("ReplicatedStorage").Shared.BossKits)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RaidStops = require(game:GetService("ReplicatedStorage").Shared.RaidStops)

local RaidFight = {}

local SLASH = "SeveringLine" -- the ability whose clip, effects and sound a slash plays, unless the boss names his own
local TRIALS = { Laws = true, Gates = true } -- tasks of several rounds: a lost round is punished at once, losing them all costs a life
local COLS, ROWS = Layout.COLS, Layout.ROWS
local THROW = -60 -- studs a second a walking boss is thrown back with

-- Every place a slash can land, per shape: { first = cells of one sweep, second? = cells of a crossing sweep }.
local SHAPES = { Row = {}, Col = {}, Cols = {}, Square = {}, Cross = {} }
for row = 0, ROWS - 1 do
	local cells = {}
	for col = 1, COLS do
		cells[col] = row * COLS + col
	end
	table.insert(SHAPES.Row, { cells })
end
for col = 1, COLS do
	local cells = {}
	for row = 0, ROWS - 1 do
		cells[row + 1] = row * COLS + col
	end
	table.insert(SHAPES.Col, { cells })
end
for a = 1, COLS - 2 do -- two columns with a safe one between them
	for b = a + 2, COLS do
		table.insert(SHAPES.Cols, { SHAPES.Col[a][1], SHAPES.Col[b][1] })
	end
end
for row = 0, ROWS - 2 do
	for col = 1, COLS - 1 do
		local a = row * COLS + col
		table.insert(SHAPES.Square, { { a, a + 1, a + COLS, a + COLS + 1 } })
	end
end
for _, row in SHAPES.Row do
	for _, col in SHAPES.Col do
		table.insert(SHAPES.Cross, { row[1], col[1] })
	end
end

local function cellsOf(sweeps): { number }
	local seen, out = {}, {}
	for _, sweep in sweeps do
		for _, cell in sweep do
			if not seen[cell] then
				seen[cell] = true
				table.insert(out, cell)
			end
		end
	end
	return out
end

local function seatsOf(state)
	return if state.partner then { state, state.partner } else { state }
end

local function Seat(state, index: number)
	return if index == 2 then state.partner else state
end

local function merges(state): number
	local n = 0
	for _, seat in seatsOf(state) do
		n += seat.merges or 0
	end
	return n
end

-- The part of the config the boss number `index` fights by: { Variant, Kit, Slash, HpShare, Phases }.
local function part(cfg, index: number)
	return if cfg.Bosses then cfg.Bosses[index] else cfg
end

local function slashOf(boss): string
	return boss.Slash or SLASH
end

local function phaseAt(phases, progress: number): number
	local index = 1
	for i, phase in phases do
		if progress >= phase.From - 1e-9 then
			index = i
		end
	end
	return index
end

local function plan(fight, at: number, what: string, cut: any?)
	table.insert(fight.plan, { at = at, what = what, cut = cut })
end

-- Share of the health of all the raid's bosses that is gone.
local function total(fight): number
	return math.min(1, fight.done + fight.share * (1 - math.clamp(fight.boss.hp / fight.boss.maxHp, 0, 1)))
end

local function open(state, fight, cfg, now: number, seconds: number, broke: boolean?)
	fight.boss.openUntil, fight.boss.openMul = math.max(fight.boss.openUntil or 0, now + seconds), cfg.OpenMul
	table.insert(state.out.A, {
		Id = fight.boss.id,
		Ability = slashOf(part(cfg, fight.index)),
		Phase = "state",
		At = now + state.paused,
		Info = { Op = "open", Seconds = seconds, Broke = broke },
	})
end

local function startClash(state, fight, cfg, now: number)
	fight.clashed[fight.phase] = true
	fight.clashWon = nil
	fight.clash = { at = now + cfg.Clash.Seconds, base = merges(state), need = cfg.Clash.Need * state.playerCount }
	for _, seat in seatsOf(state) do -- enough MP for a few summons, so a bare board can answer too
		Economy.TryChange(seat, "mp", cfg.Clash.Summons * Formulas.SummonCost(seat.summons))
	end
end

-- Players broke him with taps (Match.Tap): the same opening as after his last slash, on top of one that still runs. A walking boss is thrown back.
function RaidFight.Open(state, cfg, now: number, seconds: number)
	state.fight.push = state.fight.boss.standing > state.fight.home + 1
	open(state, state.fight, cfg, now, math.max(0, (state.fight.boss.openUntil or 0) - now) + seconds, true)
end

-- Lays out the next loop from `now` on.
local function startLoop(state, fight, cfg, now: number, progress: number)
	local boss = part(cfg, fight.index)
	local phase = boss.Phases[fight.phase]
	local travel = state.travel
	if travel then -- he goes to another road first, but not on his first loop at a stop
		fight.loops += 1
		if cfg.Travel.Hops > 0 and fight.loops > 1 and (fight.loops - 1) % (cfg.Travel.Hops + 1) == 0 then
			if RaidTravel.Mark(state, travel, now + cfg.Travel.Warn) then
				plan(fight, now + cfg.Travel.Warn, "hop")
				plan(fight, now + cfg.Travel.Warn + 1.2, "loop")
				return
			end
		end
	end
	if phase.ClashAt and progress >= phase.ClashAt and not fight.clashed[fight.phase] then
		startClash(state, fight, cfg, now)
		return
	end
	local t = now
	if phase.Openers then -- in turn
		fight.opener += 1
		local ability = Kits.Ability(boss.Kit, phase.Openers[(fight.opener - 1) % #phase.Openers + 1])
		plan(fight, t, "windup", ability)
		plan(fight, t + ability.CastAt, "cast", ability)
		t += ability.ClipSeconds
	end
	if phase.Play then -- its end opens him and plans the next loop
		plan(fight, t, "play")
		return
	end
	local lead, last = Kits.Ability(boss.Kit, slashOf(boss)).CastAt, t
	for i = 1, phase.Cuts do
		local cut = {
			at = t + phase.Warn + (i - 1) * phase.Space,
			shape = phase.Shapes[fight.rng:NextInteger(1, #phase.Shapes)],
		}
		plan(fight, cut.at - phase.Warn, "mark", cut)
		plan(fight, cut.at - lead, "flick", cut)
		plan(fight, cut.at, "strike", cut)
		last = cut.at
	end
	plan(fight, last + 0.8, "open")
	plan(fight, last + 0.8 + cfg.Open + phase.Rest, "loop")
end

-- Of two random places the one with more dice on it: he aims, but not perfectly. Never the same place twice in a row.
local function aim(state, fight, shape: string)
	local best, most
	for _ = 1, 2 do
		local sweeps = SHAPES[shape][fight.rng:NextInteger(1, #SHAPES[shape])]
		local dice = 0
		for _, seat in seatsOf(state) do
			for _, cell in cellsOf(sweeps) do
				dice += if seat.board[cell] then 1 else 0
			end
		end
		if sweeps ~= fight.lastSweeps and (best == nil or dice > most) then
			best, most = sweeps, dice
		end
	end
	fight.lastSweeps = best or SHAPES[shape][1]
	return fight.lastSweeps
end

-- A die his blow lands on loses a pip. Water taints a clean die instead.
local function hurt(state, board, cell: number, water: boolean?)
	if water and board[cell] and not board[cell].taint then
		board[cell].taint = true
	else
		BossPrims.LowerPips(state, board, cell, 1)
	end
end

-- His blow lands on `cells` of a board.
local function blow(state, fight, cfg, seat: number, cells: { number }, now: number, water: boolean?)
	local ability = Kits.Ability(part(cfg, fight.index).Kit, slashOf(part(cfg, fight.index)))
	local board = Seat(state, seat).board
	for _, cell in cells do
		hurt(state, board, cell, water)
	end
	table.insert(state.out.A, {
		Id = fight.boss.id,
		Ability = ability.Id,
		Phase = "cast",
		At = now + state.paused,
		Info = { Cells = cells, CutHit = true, Seconds = 1.2, Seat = seat, Mk = ability.Marks.Cast },
	})
end

-- The boss's pace along the lane (Match moves him): 0 = he stands.
local function walk(env, state, fight, pace: number)
	if fight.boss.stride ~= pace then
		fight.boss.stride = pace
		env.update(state, fight.boss)
	end
end

local function throwBack(env, state, fight)
	fight.thrown = true
	walk(env, state, fight, THROW)
end

-- A task of his is over: `won` = the share of it that was done.
local function endPlay(env, state, fight, cfg, ended, now: number)
	local play, task = fight.play, fight.phases[fight.playPhase].Play
	fight.play = nil
	-- The final match or verdict can arrive in the same tick that removes Play.
	fight.played = { n = (fight.played and fight.played.n or 0) + 1, won = ended.won, verdict = play.verdict }
	local ability = Kits.Ability(part(cfg, fight.index).Kit, slashOf(part(cfg, fight.index)))
	for seat, cells in ended.hits or {} do
		if #cells > 0 then
			blow(state, fight, cfg, seat, cells, now, ended.water)
		end
	end
	if fight.flicked and next(ended.hits or {}) == nil then -- he was about to strike: it fizzles
		table.insert(state.out.A, {
			Id = fight.boss.id,
			Ability = ability.Id,
			Phase = "cast",
			At = now + state.paused,
			Info = { Cancelled = true, Seat = 1, Mk = ability.Marks.Cancel },
		})
	end
	fight.flicked = nil
	if task.Stride then
		if ended.won == 1 then
			throwBack(env, state, fight)
		else
			walk(env, state, fight, 0)
			fight.boss.standing += task.Surge
			env.update(state, fight.boss)
		end
	elseif TRIALS[play.kind] and ended.won == 0 then
		state.lives -= 1
	end
	if fight.score then
		RaidScore.Add(fight.score, cfg.Score.Points.Win * ended.won)
	end
	local seconds = cfg.Open * ended.won
	if seconds > 0 then
		open(state, fight, cfg, now, seconds)
	end
	plan(fight, now + seconds + fight.phases[fight.phase].Rest, "loop")
	state.out.dirty = true
end

local function tickPlay(env, state, fight, cfg, now: number)
	local play, task = fight.play, fight.phases[fight.playPhase].Play
	local boss = fight.boss
	if task.Stride then
		walk(env, state, fight, if (boss.openUntil or 0) > now then 0 else task.Stride) -- broken by taps he stops
	end
	local ended = RaidPlay.Tick(state, play, task, fight.rng, now)
	local ability = Kits.Ability(part(cfg, fight.index).Kit, slashOf(part(cfg, fight.index)))
	if play.guilty then -- a law was broken or a gate not paid: the gavel comes down on the best dice of who did it
		env.event(
			state,
			boss,
			{ Phase = "windup", At = now, CastAt = now + ability.CastAt, Ability = ability.Id, Cfg = ability }
		)
		plan(fight, now + ability.CastAt, "gavel", { seats = play.guilty, hits = task.Hits })
		state.out.dirty = true
	elseif ended == nil and not TRIALS[play.kind] and not fight.flicked and now >= play.at - ability.CastAt then
		fight.flicked = true
		env.event(state, boss, { Phase = "windup", At = now, CastAt = play.at, Ability = ability.Id, Cfg = ability })
	end
	if ended then
		endPlay(env, state, fight, cfg, ended, now)
	end
end

local function strike(state, fight, cfg, cut, now: number)
	local ability = Kits.Ability(part(cfg, fight.index).Kit, slashOf(part(cfg, fight.index)))
	for index, seat in seatsOf(state) do
		local struck = false
		for _, cell in cut.cells do
			struck = struck or seat.board[cell] ~= nil and seat.board[cell] ~= false
			hurt(state, seat.board, cell, part(cfg, fight.index).Water)
		end
		local second = cut.sweeps[2]
		table.insert(state.out.A, {
			Id = fight.boss.id,
			Ability = ability.Id,
			Phase = "cast",
			At = now + state.paused,
			Info = {
				Cells = cut.sweeps[1],
				CutHit = struck,
				Seconds = 1.2,
				Seat = index,
				Mk = ability.Marks.Cast,
				Also = if second then { { Op = "Slash", Cells = second, Seconds = 1.2 } } else nil,
			},
		})
	end
	table.remove(fight.cuts, table.find(fight.cuts, cut))
end

-- The boss of a travelling raid takes his place at the head of a road; away = the board still rides towards him.
local function settle(env, state, fight, away: boolean?)
	local boss, place = fight.boss, state.travel.place
	boss.road, boss.standing, boss.away = place.road, place.dist, away
	fight.home, fight.thrown = place.dist, nil
	env.update(state, boss)
end

-- The next other stop after phase `phase` of boss `index`; nil at the end of the way.
local function stopAfter(cfg, index: number, phase: number): string?
	local here = part(cfg, index).Phases[phase].Stop
	for i = index, #cfg.Bosses do
		for n, coming in part(cfg, i).Phases do
			if (i > index or n > phase) and coming.Stop ~= here then
				return coming.Stop
			end
		end
	end
	return nil
end

-- The board rides on to the stop of the phase that has begun: whatever he had planned is off and everything on the roads stays behind.
local function ride(env, state, fight, to: string, now: number)
	fight.leaveAt = nil
	env.clear(state, fight.boss)
	RaidTravel.Leave(state, state.travel, to, now)
end

local LINGER = 1.4 -- seconds he stands beaten, out of reach, before he leaps ahead and the board follows

-- His phase is over: nothing he had planned comes any more.
local function yield(env, state, fight, now: number)
	fight.plan, fight.cuts, fight.clash, fight.play, fight.flicked, fight.push = {}, {}, nil, nil, nil, nil
	fight.boss.away, fight.boss.openUntil = true, nil
	fight.leaveAt = now + LINGER
	walk(env, state, fight, 0)
	state.out.dirty = true
end

local function run(env, state, fight, cfg, step, now: number, progress: number)
	local boss, cut = fight.boss, step.cut
	if step.what == "windup" or step.what == "cast" then
		if step.what == "cast" then
			boss.ability.casts += 1
		end
		for seat = 1, if step.what == "cast" then state.playerCount else 1 do -- Co-op: the same strike lands on both boards
			boss.seat = seat
			local event: any = {
				Phase = step.what,
				At = step.at,
				CastAt = if step.what == "cast" then step.at else step.at + cut.CastAt,
				Ability = cut.Id,
				Cfg = cut,
				Landed = seat > 1,
			}
			env.event(state, boss, event)
			if event.Info and event.Info.Cancelled then
				break -- broken in time: it lands nowhere
			end
		end
	elseif step.what == "mark" then
		fight.serial += 1
		cut.id, cut.sweeps = fight.serial, aim(state, fight, cut.shape)
		cut.cells = cellsOf(cut.sweeps)
		table.insert(fight.cuts, cut)
	elseif step.what == "flick" then
		local ability = Kits.Ability(part(cfg, fight.index).Kit, slashOf(part(cfg, fight.index)))
		env.event(state, boss, { Phase = "windup", At = step.at, CastAt = cut.at, Ability = ability.Id, Cfg = ability })
	elseif step.what == "strike" then
		strike(state, fight, cfg, cut, now)
	elseif step.what == "gavel" then
		for seat in cut.seats do
			blow(state, fight, cfg, seat, RaidPlay.Top(Seat(state, seat).board, cut.hits), now)
		end
	elseif step.what == "play" then
		fight.playPhase = fight.phase
		fight.play = RaidPlay.Start(state, fight.phases[fight.phase].Play, fight.rng, now)
	elseif step.what == "hop" then
		RaidTravel.Hop(state, state.travel)
		settle(env, state, fight)
	elseif step.what == "open" then
		open(state, fight, cfg, now, cfg.Open)
	else
		startLoop(state, fight, cfg, now, progress)
	end
	state.out.dirty = true
end

-- The health of the boss number `index` (default the first) for this run.
function RaidFight.Hp(cfg, playerCount: number, index: number?): number
	return cfg.Hp * (part(cfg, index or 1).HpShare or 1) * (if playerCount == 2 then cfg.CoopHpMul else 1)
end

-- Another boss is still to come.
function RaidFight.More(state, cfg): boolean
	return cfg.Bosses ~= nil and state.fight.index < #cfg.Bosses
end

local FALL = 2.6 -- seconds the last boss has to fall in (his death clip) before the run is over

-- The run goes on: another boss is to come, or the last one is still falling.
function RaidFight.Holds(state, cfg, now: number): boolean
	local fell = state.fight.fellAt
	return RaidFight.More(state, cfg) or fell == nil or now < fell + FALL
end

-- An enemy died: its points.
function RaidFight.Kill(state, cfg, kind: string)
	if state.fight.score then
		RaidScore.Add(state.fight.score, cfg.Score.Points[kind] or 0)
	end
end

-- A player takes a rule card (remote PickRule).
function RaidFight.Pick(state, index: number, slot: any): boolean
	local score = state.fight and (state.fight.score or state.travel and state.travel.cards)
	return score ~= nil and RaidScore.Pick(state, score, index, slot)
end

-- The boss number `index` takes the field: a clean slate of moves.
local function enter(state, cfg, boss, index: number, now: number)
	local fight, own = state.fight, part(cfg, index)
	fight.boss, fight.index, fight.phases, fight.share = boss, index, own.Phases, own.HpShare or 1
	fight.phase, fight.opener, fight.clashed, fight.nextAt = 1, 0, {}, nil
	fight.home, fight.thrown, fight.loops = boss.standing, nil, 0
	plan(fight, now + cfg.First, "loop")
	state.out.dirty = true
end

-- The fight begins; `boss` is the standing enemy Match made.
function RaidFight.Start(state, cfg, boss, now: number)
	state.fight = {
		rng = Random.new(state.runId * 53 + 29),
		endsAt = now + cfg.Seconds,
		done = 0, -- share of the raid's health that fell with earlier bosses
		plan = {},
		cuts = {},
		serial = 0,
		count = if cfg.Bosses then #cfg.Bosses else 1,
		paidAt = now,
		curseAt = now,
		score = if cfg.Score then RaidScore.New(state, cfg.Score, now + cfg.First) else nil,
	}
	enter(state, cfg, boss, 1, now)
	if state.travel then
		state.travel.ahead = stopAfter(cfg, 1, 1)
	end
end

function RaidFight.Tick(env, state, cfg, now: number, clearWave: number, dt: number)
	local fight, travel = state.fight, state.travel
	local boss = fight.boss
	if boss.hp <= 0 and not RaidFight.More(state, cfg) then -- the last one fell: the run is won (Match.Finish) and nothing can hurt it now
		if fight.fellAt == nil then
			fight.fellAt = now
			fight.plan, fight.cuts, fight.clash, fight.play, fight.flicked = {}, {}, nil, nil, nil
			state.wave, state.wavesCompleted = clearWave, clearWave
			for _, cards in { fight.score or false, travel and travel.cards or false } do
				if cards then
					table.clear(cards.offers) -- nothing left to pick for
				end
			end
			env.clear(state, boss)
			state.out.dirty = true
		end
		return
	end
	if now >= fight.endsAt then
		env.finish(state, "Lost")
		return
	end
	local progress = 1 - math.clamp(boss.hp / boss.maxHp, 0, 1)
	local all = total(fight)
	while state.wavesCompleted < math.min(clearWave - 1, math.floor(all * clearWave)) do
		state.wavesCompleted += 1
		env.fire(state, "Clear")
		state.wave = state.wavesCompleted + 1
		env.fire(state, "Wave")
	end
	if fight.score then
		RaidScore.Tick(state, fight.score, cfg.Score, now, all)
	end
	if travel then
		RaidTravel.Tick(state, travel, now, dt)
	end
	if boss.hp <= 0 and RaidFight.More(state, cfg) then -- he fell: a breath, then the next one walks in
		if fight.nextAt == nil then
			fight.plan, fight.cuts, fight.clash, fight.nextAt = {}, {}, nil, now + cfg.Gap
			fight.play, fight.flicked = nil, nil
			walk(env, state, fight, 0)
			state.out.dirty = true
		elseif travel and not travel.rideUntil and now >= fight.nextAt - travel.cfg.Ride then
			ride(env, state, fight, part(cfg, fight.index + 1).Phases[1].Stop, now)
			fight.nextAt, travel.ahead = travel.rideUntil, stopAfter(cfg, fight.index + 1, 1)
		elseif now >= fight.nextAt then
			local index = fight.index + 1
			if travel then
				RaidTravel.Arrive(state, travel)
			end
			fight.done += fight.share
			enter(
				state,
				cfg,
				env.stand(state, cfg, now, part(cfg, index).Variant, RaidFight.Hp(cfg, state.playerCount, index)),
				index,
				now
			)
		end
		return
	end
	fight.phase = math.max(fight.phase, phaseAt(fight.phases, progress))
	boss.ability.phaseIndex = fight.phase
	if travel and not travel.rideUntil then
		local coming = fight.phases[fight.phase + 1]
		boss.floor = if coming then boss.maxHp * (1 - coming.From) else nil -- no blow carries him past a stop
		local stop = fight.phases[fight.phase].Stop
		if stop ~= travel.stop then
			if fight.leaveAt == nil then
				yield(env, state, fight, now)
			elseif now >= fight.leaveAt then
				ride(env, state, fight, stop, now)
				travel.ahead = stopAfter(cfg, fight.index, fight.phase)
				settle(env, state, fight, true) -- he leaps ahead and waits there
			end
		end
	end
	while now - fight.paidAt >= 1 do
		fight.paidAt += 1
		for _, seat in seatsOf(state) do
			Economy.TryChange(
				seat,
				"mp",
				math.floor((cfg.Mp.Base + cfg.Mp.Step * state.wave) * (1 + (seat.ruleMp or 0)))
			)
		end
		state.out.dirty = true
	end
	if fight.leaveAt then
		return
	end
	if travel and travel.rideUntil then
		if now >= travel.rideUntil then
			RaidTravel.Arrive(state, travel)
			settle(env, state, fight)
			fight.loops, fight.curseAt = 0, now
			plan(fight, now + cfg.First, "loop")
		end
		return
	end
	local curses = fight.phases[fight.phase].Curses
	if curses and now >= fight.curseAt then
		fight.curseAt = now + curses.Every
		for seat = 1, state.playerCount do
			for i = 1, curses.Count do
				local kind = if i % 5 == 0 then "Brute" elseif i % 3 == 0 then "Runner" else "Grunt"
				table.insert(state.pending, {
					at = now + 0.7 * (i - 1),
					dist = 0,
					kind = kind,
					look = if cfg.Looks then cfg.Looks[kind] else nil,
					seat = seat,
					hp = math.max(1, math.floor(boss.maxHp * curses.HpShare)),
					lookWorld = cfg.LookWorld,
				})
			end
		end
	end
	local guests = cfg.Guests
	if guests and fight.phase >= guests.Phase and now >= (fight.guestAt or now) then -- one at a time, on every player's lane
		local n = fight.guests or 0
		fight.guests, fight.guestAt = n + 1, now + guests.Every
		for seat = 1, state.playerCount do
			table.insert(state.pending, {
				at = now,
				dist = 0,
				kind = "Boss",
				variant = guests.Variants[n % #guests.Variants + 1],
				seat = seat,
				hp = math.max(1, math.floor(boss.maxHp * guests.HpShare / state.playerCount)),
				lookWorld = cfg.LookWorld,
			})
		end
	end
	local clash = fight.clash
	if clash then
		local won = merges(state) - clash.base >= clash.need
		if won or now >= clash.at then
			fight.clash = nil
			fight.clashWon = won
			if won then
				open(state, fight, cfg, now, cfg.Clash.Open)
			else
				state.lives -= 1
			end
			plan(fight, now + (if won then cfg.Clash.Open else 2), "loop")
			state.out.dirty = true
		end
	end
	if fight.push then
		fight.push = nil
		throwBack(env, state, fight)
	end
	if fight.thrown and boss.standing <= fight.home then
		boss.standing, fight.thrown = fight.home, nil
		walk(env, state, fight, 0)
	elseif boss.standing >= env.pathLength(state) - 1 then -- a walking boss is at the base
		state.lives -= 1
		boss.standing = env.pathLength(state) - 2
		throwBack(env, state, fight)
		state.out.dirty = true
	end
	if fight.play and not fight.thrown then
		tickPlay(env, state, fight, cfg, now)
	end
	while true do
		local first
		for i, step in fight.plan do
			if step.at <= now and (first == nil or step.at < fight.plan[first].at) then
				first = i
			end
		end
		if first == nil then
			break
		end
		run(env, state, fight, cfg, table.remove(fight.plan, first), now, progress)
	end
end

-- Snapshot field Stops: the first two stops of a travelling raid, sent before its boss stands so the land is there first; nil for any other run.
function RaidFight.FirstStops(state): any?
	local cfg = state.modDef and state.modDef.Fight
	if state.fight or cfg == nil or cfg.Travel == nil then
		return nil
	end
	return { Kind = cfg.Travel.Kind, Stop = cfg.Bosses[1].Phases[1].Stop, Ahead = stopAfter(cfg, 1, 1) }
end

-- Snapshot field Fight: times on the client's match clock.
function RaidFight.View(state, seat: number?): any?
	local fight = state.fight
	if fight == nil then
		return nil
	end
	local boss, cuts = fight.boss, {}
	for _, cut in fight.cuts do
		table.insert(cuts, { Id = cut.id, Cells = cut.cells, At = cut.at + state.paused })
	end
	local clash, notches = fight.clash, {}
	for i = 2, #fight.phases do
		notches[i - 1] = 1 - fight.phases[i].From
	end
	return {
		Id = boss.id,
		Boss = boss.variant,
		Notches = notches, -- the health shares where a phase begins
		Left = math.clamp(boss.hp / boss.maxHp, 0, 1),
		AllLeft = 1 - total(fight), -- of every boss of the raid together
		Index = fight.index,
		Count = fight.count,
		NextAt = if fight.nextAt then fight.nextAt + state.paused else nil, -- the next boss walks in
		Score = if fight.score then RaidScore.View(fight.score, state.paused, seat or 1) else nil,
		Play = if fight.play then RaidPlay.View(state, fight.play, state.paused, seat or 1) else nil,
		Played = fight.played, -- { n = tasks ended, won = share done of the last one }
		Near = if boss.standing > fight.home + 1
			then (boss.standing - fight.home) / (Layout.PathLength - fight.home)
			else nil, -- how far a walking boss has come, 0 to 1
		Phase = fight.phase,
		Travel = if state.travel then RaidTravel.View(state, state.travel, seat or 1) else nil,
		EndsAt = fight.endsAt + state.paused,
		Cuts = if #cuts > 0 then cuts else nil,
		OpenUntil = if boss.openUntil and boss.openUntil > state.lastNow then boss.openUntil + state.paused else nil,
		OpenMul = boss.openMul,
		ClashWon = fight.clashWon,
		Clash = if clash
			then {
				At = clash.at + state.paused,
				Have = math.min(clash.need, merges(state) - clash.base),
				Need = clash.need,
			}
			else nil,
	}
end

-- Config guard (Rules/Raids.ValidConfig).
function RaidFight.Valid(cfg: any): boolean
	local function num(v: any, low: number, high: number): boolean
		return type(v) == "number" and v >= low and v <= high
	end
	local ok = type(cfg) == "table"
		and num(cfg.Hp, 1, 1e15)
		and num(cfg.CoopHpMul, 1, 5)
		and num(cfg.Seconds, 60, 1800)
		and (cfg.LookWorld == nil or Validate.IsInt(cfg.LookWorld, 1, 4))
		and num(cfg.First, 0, 60)
		and num(cfg.Open, 0.5, 60)
		and num(cfg.OpenMul, 1, 10)
		and num(cfg.PctMul, 0, 1)
		and num(cfg.Mp.Base, 0, 1000)
		and num(cfg.Mp.Step, 0, 100)
		and (cfg.Score == nil or RaidScore.Valid(cfg.Score))
		and (cfg.Travel == nil or cfg.Bosses ~= nil and RaidTravel.Valid(cfg.Travel))
		and (cfg.Bosses == nil or (#cfg.Bosses > 0 and num(cfg.Gap, 0, 30)))
	if not ok then
		return false
	end
	if cfg.Clash then
		ok = num(cfg.Clash.Seconds, 3, 60)
			and num(cfg.Clash.Open, 0.5, 60)
			and Validate.IsInt(cfg.Clash.Need, 1, 20)
			and Validate.IsInt(cfg.Clash.Summons, 0, Balance.BoardCells)
	end
	if cfg.Guests then
		ok = ok
			and Validate.IsInt(cfg.Guests.Phase, 1, 10)
			and num(cfg.Guests.Every, 5, 600)
			and num(cfg.Guests.HpShare, 1e-6, 0.1)
			and #cfg.Guests.Variants > 0
		for _, variant in cfg.Guests.Variants do
			ok = ok and Kits.KitOf(cfg.LookWorld, variant) ~= nil
		end
	end
	local shares = 0
	for _, boss in cfg.Bosses or { cfg } do
		shares += boss.HpShare or 1
		ok = ok
			and (cfg.Bosses == nil or Bosses.IsVariant(boss.Variant))
			and Kits.Ability(boss.Kit, slashOf(boss)) ~= nil
			and #boss.Phases > 0
			and boss.Phases[1].From == 0
		for i, phase in boss.Phases do
			local after = if boss.Phases[i + 1] then boss.Phases[i + 1].From else 1
			ok = ok
				and phase.From < after
				and (phase.ClashAt == nil or (cfg.Clash ~= nil and phase.From <= phase.ClashAt and phase.ClashAt < after))
				and num(phase.Rest, 0, 60)
				and (cfg.Travel == nil or RaidStops.List[phase.Stop] ~= nil)
				and (
					if phase.Play
						then RaidPlay.Valid(phase.Play)
						else Validate.IsInt(phase.Cuts, 1, 6)
							and num(phase.Warn, 1.5, 20) -- longer than the slash's own windup
							and num(phase.Space, 1.8, 20) -- one slash clip
							and #phase.Shapes > 0
				)
				and (
					phase.Curses == nil
					or (
						num(phase.Curses.Every, 1, 120)
						and Validate.IsInt(phase.Curses.Count, 1, 20)
						and num(phase.Curses.HpShare, 1e-6, 0.1)
					)
				)
			for _, id in phase.Openers or {} do
				ok = ok and Kits.Ability(boss.Kit, id) ~= nil
			end
			for _, shape in phase.Shapes or {} do
				ok = ok and SHAPES[shape] ~= nil
			end
		end
	end
	return ok and math.abs(shares - 1) < 1e-6
end

return RaidFight
