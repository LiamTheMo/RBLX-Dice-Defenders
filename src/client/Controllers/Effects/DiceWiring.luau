--!nonstrict
-- Routes live shot / hit / marker records into the unified Effects/Dice framework. Pure routing: no geometry and no
-- Instances here (callers pass CFrames and parts in), so the headless spec drives it with a fake host.
--   Wiring.Shot(rec, g)   F record of a shot (Id > 0, Distance set): launch now, travel on the server Flight stamp, impact when
--                         it lands (ageMs catch-up), proc / status from the record flags. Returns false when the die has no
--                         new profile or the record is not a drawn shot: the caller then keeps the OLD path untouched.
--   Wiring.Kill / Marker / Merge   R death records (R04 spread), Id = 0 markers (E01 Det, L01 Rf), board merge cues.
-- Rules: the old path is skipped only where the new profile played the phase; statuses are keyed by enemy part, replaced
-- when their count changes (R04 / R06) and cancelled when the enemy leaves (CancelEnemy) or the match clears; Low tier and
-- reduced motion are applied inside Loop/Layers from ctx.reducedMotion; the pooled ring helpers (C11 phase, E01/L01 ring gate)
-- keep the per-second ring caps. Fields read are server truth only (Boosted, ChainTo, Vs, Hv, Wg, Rt/Rc, SlowUntil,
-- FrozenUntil, PoisonStacks/PoisonUntil, Hx, Burning/BurnUntil, Critical, Ecl/Eb); Det and Rf markers.

local Router = require(script.Parent.Dice.DiceRouter)

local Wiring = {}

local MAX_PENDING = 240 -- landings + status timers waiting; over it the visuals are skipped, the hit sound still plays
local RING_PER_SECOND, RING_PER_SECOND_LOW = 3, 2 -- E01 / L01 event rings (R-021)
local HOLD_MS = 30000 -- hold statuses (hex marks, poison bubbles) live until cancel, safety stop below the 35 s clamp
local BADGE_MS = 1500 -- C08 xN badge over a Brute/Boss (no server duration exists)
local ECL_MS = 1200 -- M02 enemy marker
local REFRESH_BELOW = 0.35 -- seconds left before a slow / burn status is re-played for an extended end time

-- ids whose OLD merge cue the new profile replaces: CommonsFx / RareFx / MythicSecretFx (BoardView.mergeCues) plus the
-- E11-E14 / L08-L11 / S01 cues that EpicCues, LegendaryFx and MythicSecretFx gate on Handles(id, "merge")
local MERGE_OWNED = {
	C08 = true,
	C09 = true,
	C10 = true,
	C11 = true,
	R06 = true,
	R07 = true,
	M02 = true,
	S01 = true,
	S02 = true,
	E11 = true,
	E12 = true,
	E13 = true,
	E14 = true,
	L08 = true,
	L09 = true,
	L10 = true,
	L11 = true,
}
local HOLD_REFRESH_S = 30 -- board holds are re-run before the 35 s hold clamp
local LINK_REFRESH_S = 1.7 -- 2 s beams / highlights are replayed while their set lives
local SET_IDLE_S = 3 -- E12 set expiry after the last record; L09 web expiry (LegendaryFxLogic.WEB.expires = 5)
local WEB_IDLE_S = 5
local MAX_SETS, MAX_BOARD_DICE = 6, 14 -- link sets and dice carrying holds at once (pool caps sit under these)
local CELLS = 15
-- record fields whose old drawing (RareFx.HexMark, MythicSecretFx.Boost) the new status replaces
local OWNED_FIELD = { Hx = "R06", Ecl = "M02" }

local host = nil
local clock = 0
local pending = {} -- { at, fn, part, flying, cancel }
local statuses = {} -- part -> key -> { cancel, endsAt, n }
local ringTimes = {}
local world = {} -- accessors EnemyView / BoardView register (setWorld); nothing here is read from a game service
local holds = {} -- board die key "side:cell" -> name -> { run, cancel, refreshAt, n }
local sets = {} -- link sets (E12 tether, L09 web, R05 links): key -> { members, cancels, expireAt, nextAt, refresh, fade }
local seenBoard = {} -- side -> cell -> die id, last Board sync
local growth = {} -- key -> { gw, gp, density } (L08 server multiplier / per-wave gain)
local mintPeriod, doom, forgeAt, lastWave = {}, {}, {}, nil
local riftCues -- L01 per-enemy slow marks and rewinds of one rift event (assigned with the event cues below)

local function defaultHost()
	local Dice = require(script.Parent.Dice)
	local function layersHost()
		return Dice.Layers.Host()
	end
	return {
		Get = Dice.Get,
		Play = Dice.Play,
		Run = function(phase, ctx)
			return Dice.Loop.run(phase, ctx, layersHost())
		end,
		Travel = function(travel, ctx)
			return Dice.Loop.runTravel(travel, ctx, layersHost())
		end,
		Low = function(reduced)
			return layersHost().Tier(reduced) == "Low"
		end,
		Now = function()
			return workspace:GetServerTimeNow()
		end,
		Clock = os.clock,
	}
end

function Wiring.setHost(h)
	host = h
end

local function H()
	if host == nil then
		host = defaultHost()
	end
	return host
end

local function merged(ctx, extra)
	local out = table.clone(ctx)
	for key, value in extra do
		out[key] = value
	end
	return out
end

local function later(delay: number, fn, part, flying: boolean?)
	local entry = { at = clock + math.max(delay, 0), fn = fn, part = part, flying = flying }
	table.insert(pending, entry)
	return entry
end

local function stop(handle)
	if handle and handle.cancel then
		handle.cancel()
	end
end

local function setStatus(part, key: string, cancel, endsAt: number?, n: number?)
	local list = statuses[part]
	if list == nil then
		list = {}
		statuses[part] = list
	end
	stop(list[key])
	local entry = { cancel = cancel, endsAt = endsAt, n = n }
	list[key] = entry
	return entry
end

local function clearStatus(part, key: string)
	local list = statuses[part]
	if list and list[key] then
		stop(list[key])
		list[key] = nil
	end
end

-- Event ring gate (shared by E01 detonation and L01 rift): at most 3 per second, 2 on Low; over it the event is dropped.
local function ringAllowed(reduced: boolean): boolean
	local now = H().Clock()
	local cap = if H().Low(reduced) then RING_PER_SECOND_LOW else RING_PER_SECOND
	local keep = {}
	for _, t in ringTimes do
		if now - t < 1 then
			table.insert(keep, t)
		end
	end
	ringTimes = keep
	if #keep >= cap then
		return false
	end
	table.insert(ringTimes, now)
	return true
end

-- Shared muzzle: every shot starts at the top-face centre of its die, MUZZLE_UP studs above it, whatever the die or its
-- creature (no per-die or creature-extent term). Returns studs above the cell point (Layout.CellPosition sits at Layout.Y).
Wiring.MUZZLE_UP = 0.25

function Wiring.MuzzleLift(dieSize: number, padTop: number, layoutY: number): number
	return dieSize + Wiring.MUZZLE_UP + padTop - layoutY
end

function Wiring.Has(id: string): boolean
	return H().Get(id) ~= nil
end

-- True when the new status replaces the old per-record drawing (R06 hex mark, M02 boost glow) for this F record.
function Wiring.Owns(rec, field: string): boolean
	return OWNED_FIELD[field] == rec.Type and rec.Distance ~= nil and rec.Flight ~= nil and H().Get(rec.Type) ~= nil
end

-- Schema-2 status router (W-049/W-061): per server `*Until` stamp, start beat on first sight, loop beat for the stamp's
-- remaining time (+ tail), stop beat at the stamp. A later stamp extends the loop without replaying start.
local function v2Status(id: string, rec, g, ctx, now: number)
	local h, part = H(), g.enemy.part
	for _, field in Router.STAMPS do
		local untilT = rec[field]
		local key = "v2:" .. id .. field
		local old = statuses[part] and statuses[part][key]
		local plan = Router.statusPlan(old and old.endsAt, untilT, now)
		if plan then
			local left = untilT - now
			local sctx = merged(ctx, { statusMs = math.floor(left * 1000), holdS = math.min(left + Router.TAIL_S, 35) })
			if plan == "start" then
				h.Play(id, "status", merged(sctx, { statusStage = "start" }))
			end
			local _, cancel = h.Play(id, "status", merged(sctx, { statusStage = "loop" }))
			local entry = setStatus(part, key, cancel, untilT)
			if #pending < MAX_PENDING then
				later(left, function()
					if statuses[part] and statuses[part][key] == entry then
						clearStatus(part, key)
						h.Play(id, "status", merged(ctx, { statusStage = "stop" }))
					end
				end, part)
			end
		end
	end
end

-- Proc and status phases for one landed shot. ctx = the impact ctx (cf at the hit, enemy part, dieSize, parent, ageMs).
local function flags(id: string, profile, rec, g, ctx)
	local h = H()
	local part, now = g.enemy.part, h.Now()
	local boss = g.enemy.kind == "Boss"
	if Router.isV2(profile) then
		if id == "C01" then -- no status: status.start is the hit mark, proc = the server's per-hit bonus (rec.Vs)
			h.Play(id, "status", merged(ctx, { statusStage = "start" }))
			local label = profile.bonusText(rec.Vs)
			if label then
				h.Play(id, "proc", merged(ctx, { badgeText = label }))
			end
		end
		return v2Status(id, rec, g, ctx, now) -- schema 2: status beats follow the server *Until stamps
	end
	if (id == "C01" or id == "C03") and (rec.Vs or 1) > 1 then
		h.Play(id, "proc", merged(ctx, { vsMult = rec.Vs }))
	elseif id == "C02" and rec.Boosted then
		h.Play(id, "proc", merged(ctx, { procFlat = rec.ProcFlat })) -- the server's flat amount (no field: no label)
	elseif id == "C07" and rec.Boosted and rec.ChainTo and g.chain then
		local chain = g.chain()
		if chain then
			h.Play(id, "proc", merged(ctx, { from = part, to = chain.part, boosted = true, chainTo = chain.part }))
			h.Play(id, "impact", profile.extraHitCtx(ctx, chain.cf))
		end
	elseif id == "C08" and rec.Hv then
		h.Play(id, "status", merged(ctx, { statusMs = BADGE_MS, vsMult = rec.Vs }))
	elseif id == "R02" and rec.ChainIds and world.enemy then
		-- chain: one beam + smaller hit per server ChainIds entry, front to back (ChainDistances only sizes the plan)
		local prev = part
		for i, step in profile.chainPlan(rec.ChainDistances) do
			local next = world.enemy(rec.ChainIds[i])
			if next and next.part and next.part.Parent then
				local from, to, at = prev, next.part, world.atPart(next.part)
				later(step.delayMs / 1000, function()
					h.Play(id, "proc", merged(ctx, { from = from, to = to, cf = at }))
					h.Play(id, "impact", profile.hitCtx(ctx, at, step.hitScale))
				end)
				prev = next.part
			end
		end
	elseif id == "S01" and rec.PierceIds and world.enemy then -- server field not sent yet (server_gaps.md): inert until it is
		for k = 1, math.min(#rec.PierceIds, profile.pierceCount(#rec.PierceIds)) do
			local victim = world.enemy(rec.PierceIds[k])
			if victim and victim.part.Parent then
				local at = world.atPart(victim.part)
				later(profile.pierceDelayMs(k) / 1000, function()
					h.Play(id, "pierce", merged(ctx, { cf = at, enemy = victim.part }))
				end)
			end
		end
	elseif id == "L09" and g.enemy.kind == "Boss" then
		h.Play(id, "bounce", ctx) -- sparks only: a Boss is never linked
	elseif id == "C10" and rec.Rt then
		local ms = math.floor((rec.Rt - now) * 1000)
		if ms > 0 then
			local rootCtx = merged(ctx, { cf = g.groundCf, rootChance = rec.Rc, statusMs = ms })
			local _, proc = h.Play(id, "proc", rootCtx)
			local _, hold = h.Play(id, "status", rootCtx)
			setStatus(part, "root", function()
				stop({ cancel = proc })
				stop({ cancel = hold })
			end, rec.Rt)
		end
	elseif id == "M01" and rec.Critical then
		h.Play(id, "crit", merged(ctx, { damage = rec.Damage }))
	elseif id == "R04" and rec.PoisonStacks then
		local old = statuses[part] and statuses[part].poison
		if old == nil or old.n ~= rec.PoisonStacks then -- merge on a stack change: the old bubbles go, the new count plays
			local cancel = h.Run(
				profile.statusFor(rec.PoisonStacks),
				merged(ctx, { cf = g.groundCf, holdS = 35, statusMs = HOLD_MS })
			)
			local entry = setStatus(part, "poison", cancel, rec.PoisonUntil, rec.PoisonStacks)
			if rec.PoisonUntil then
				later(rec.PoisonUntil - now, function()
					if statuses[part] and statuses[part].poison == entry then -- not a newer count's marks
						clearStatus(part, "poison")
					end
				end, part)
			end
		end
	elseif id == "R06" and rec.Hx then
		local old = statuses[part] and statuses[part].hex
		if old == nil or old.n ~= rec.Hx then
			local cancel = h.Run(
				profile.statusFor(profile.stacksOf(rec.Hx), boss),
				merged(ctx, { stacks = rec.Hx, holdS = 35, statusMs = HOLD_MS })
			)
			setStatus(part, "hex", cancel, nil, rec.Hx)
		end
	elseif id == "M02" and rec.Ecl then
		h.Run(profile.statusFor(boss), merged(ctx, { bonus = rec.Eb, statusMs = ECL_MS }))
	end
	-- sustained marks keyed on the server clock (re-played only when nearly over, never per hit)
	if (id == "C06" or id == "R01") and rec.SlowUntil then
		local left = rec.SlowUntil - now
		local old = statuses[part] and statuses[part].slow
		if left > 0 and (old == nil or (old.endsAt or 0) - now < REFRESH_BELOW) then
			local _, cancel = h.Play(id, "status", merged(ctx, { statusMs = profile.statusMs(left) }))
			setStatus(part, "slow", cancel, rec.SlowUntil)
		end
	end
	if id == "R01" and rec.FrozenUntil and rec.FrozenUntil > now then
		h.Play(id, "proc", merged(ctx, { freezeMs = profile.freezeMs(rec.FrozenUntil - now) }))
	end
	if id == "E01" and rec.Burning and rec.BurnUntil then
		local left = rec.BurnUntil - now
		local old = statuses[part] and statuses[part].burn
		if left > 0 and (old == nil or (old.endsAt or 0) - now < REFRESH_BELOW) then
			local _, cancel = h.Play(id, "status", merged(ctx, { statusMs = math.floor(left * 1000) }))
			setStatus(part, "burn", cancel, rec.BurnUntil)
		end
	end
end

local function land(id: string, profile, rec, g, ageMs: number)
	local h = H()
	if g.onImpact then
		g.onImpact()
	end
	local ctx = {
		cf = g.impactCf,
		dieSize = g.dieSize,
		parent = g.parent,
		reducedMotion = g.reduced,
		ageMs = ageMs,
		enemy = g.enemy.part,
	}
	if Router.isV2(profile) then
		ctx.boss, ctx.heavy = Router.hitScale(g.enemy.kind, id, rec.Hv) -- W-105
	end
	if id == "C09" and rec.Wg then
		h.Run(profile.impactFor(rec.Wg), ctx) -- the server roll bucket scales the burst
	elseif id == "C11" then
		h.Play(id, profile.impactPhase(h.Clock(), h.Low(g.reduced)), ctx) -- pooled ring cap, ring-less impactLite beyond it
	elseif id == "C08" and rec.Hv then
		h.Play(id, "proc", ctx) -- the heavy hit replaces the normal impact
	else
		h.Play(id, "impact", ctx)
	end
	flags(id, profile, rec, g, ctx)
end

function Wiring.Shot(rec, g): boolean
	local h = H()
	local id = rec.Type
	local profile = h.Get(id)
	if profile == nil or rec.Id == 0 or rec.Distance == nil then
		return false
	end
	local base = { dieSize = g.dieSize, parent = g.parent, reducedMotion = g.reduced }
	h.Play(id, "launch", merged(base, { cf = g.launchCf }))
	local travelCtx = merged(base, { from = g.from, to = g.to, flight = g.flight })
	local cancel
	if profile.travelFor then -- S01: growth stages follow the server Flight stamp
		cancel = h.Travel(profile.travelFor(g.flight), travelCtx)
	else
		local _, c = h.Play(id, "travel", travelCtx)
		cancel = c
	end
	if #pending >= MAX_PENDING then
		stop({ cancel = cancel })
		if g.onImpact then
			g.onImpact()
		end
		return true
	end
	local entry
	entry = later(g.flight, function(late)
		entry.flying = false
		land(id, profile, rec, g, late)
	end, g.enemy.part, true)
	entry.cancel = cancel
	return true
end

-- R death record of a poisoned enemy: the poison jumps to the nearest living enemy (server SpreadTo).
-- g = { dead = part, deadCf, receiver = {part, kind}, parent, reduced, dieSize? }
function Wiring.Kill(rec, g): boolean
	local h = H()
	local profile = h.Get("R04")
	if profile == nil or rec.SpreadTo == nil or g == nil or g.receiver == nil then
		return false
	end
	local ctx = { dieSize = g.dieSize, parent = g.parent, reducedMotion = g.reduced }
	h.Play("R04", "proc", merged(ctx, { from = g.dead, to = g.receiver.part, cf = g.deadCf }))
	if rec.PoisonStacks then
		local part = g.receiver.part
		local cancel = h.Run(
			profile.statusFor(rec.PoisonStacks),
			merged(ctx, { cf = g.receiverCf, enemy = part, holdS = 35, statusMs = HOLD_MS })
		)
		setStatus(part, "poison", cancel, nil, rec.PoisonStacks)
	end
	return true
end

-- Id = 0 markers: E01 Det (detonation ring, ageMs catch-up), L01 Rf (rift ring). g = { cf (ground at the event), dieSize, parent, reduced }.
function Wiring.Marker(rec, g): boolean
	local h = H()
	local event, phaseFor, id = nil, nil, rec.Type
	local profile = h.Get(id)
	if profile == nil then
		return false
	end
	if rec.Det and id == "E01" then
		event, phaseFor = rec.Det, profile.detonationPhase
	elseif rec.Rf and id == "L01" then
		event, phaseFor = rec.Rf, profile.riftPhase
	else
		return false
	end
	if g == nil or g.cf == nil then
		return false
	end
	local ageMs = math.max(0, (h.Now() - (event.t or h.Now())) * 1000)
	if ageMs < 1500 and ringAllowed(g.reduced) then
		h.Run(
			phaseFor(event.radius),
			{ cf = g.cf, dieSize = g.dieSize or 4, parent = g.parent, reducedMotion = g.reduced, ageMs = ageMs }
		)
	end
	if id == "L01" and riftCues then
		riftCues(event, ageMs)
	end
	return true
end

-- Event cues: board holds, link sets, record / marker routes ----------------------------------------------------------------
-- world = accessors EnemyView / BoardView register (setWorld), so this file still holds no geometry and no Instances:
--   parent, reduced(), size(id), cols, enemy(id) -> { part, kind, maxHp }?, dieAt(side, cell) -> BasePart?,
--   cellCf(side, cell, arena, up) (pad point `up` studs above the pad), atPart(part), ground(part), mid(a, b), lookAt(a, b),
--   centroid(parts), lane(side, arena) -> { centre, length, segments(n) }?, victims(rec) -> parts.

function Wiring.setWorld(w)
	for name, value in w do
		world[name] = value
	end
end

-- True once EnemyView and BoardView registered: only then do the old cue modules defer to the new profile.
function Wiring.Ready(): boolean
	return world.enemy ~= nil and world.dieAt ~= nil and world.cellCf ~= nil
end

-- The old cue modules ask before drawing a cue the new profile now draws (no double effects).
function Wiring.Handles(id: string, cue: string): boolean
	if not Wiring.Ready() then
		return false
	end
	local profile = H().Get(id)
	if Router.isV2(profile) then
		return Router.handles(profile, cue)
	end
	return profile ~= nil and profile[cue] ~= nil
end

local function reducedNow(): boolean
	return world.reduced ~= nil and world.reduced() == true
end

local function ctxOf(extra)
	local out = { parent = world.parent, reducedMotion = reducedNow() }
	for name, value in extra do
		out[name] = value
	end
	return out
end

local function play(id: string, phase: string, extra)
	local _, cancel = H().Play(id, phase, ctxOf(extra))
	return cancel
end

local function runPhase(phase, extra)
	return H().Run(phase, ctxOf(extra))
end

local function sizeOf(id: string): number
	return if world.size then world.size(id) else 4
end

local function sideOf(rec)
	return rec.Seat or 1
end

local function arenaOf(rec)
	return rec.Arena or rec.PlayerCount
end

local function keyOf(side: number, cell: number): string
	return side .. ":" .. cell
end

local function topCf(side: number, cell: number, arena, id: string, up: number?)
	return world.cellCf(side, cell, arena, sizeOf(id) + (up or 0))
end

local function baseCf(side: number, cell: number, arena)
	return world.cellCf(side, cell, arena, 0)
end

-- Holds: effects that live as long as a board die / a server window. Re-run before the hold clamp; stopped on drop / Clear.
local function holdAttach(k: string, name: string, cancel)
	local list = holds[k]
	if list == nil then
		list = {}
		holds[k] = list
	end
	stop(list[name])
	list[name] = { cancel = cancel, refreshAt = math.huge }
end

local function holdStart(k: string, name: string, run, n: number?)
	local list = holds[k]
	if list == nil then
		list = {}
		holds[k] = list
	end
	stop(list[name])
	local cancel = run()
	list[name] = { run = run, cancel = cancel, refreshAt = clock + (if cancel then HOLD_REFRESH_S else 2), n = n }
end

local function holdStop(k: string, name: string)
	local list = holds[k]
	if list and list[name] then
		stop(list[name])
		list[name] = nil
	end
end

local function holdDrop(k: string)
	local list = holds[k]
	if list then
		for _, entry in list do
			stop(entry)
		end
		holds[k] = nil
	end
end

local function mayHold(k: string): boolean
	if holds[k] then
		return true
	end
	local n = 0
	for _ in holds do
		n += 1
	end
	return n < MAX_BOARD_DICE
end

local function setCount(): number
	local n = 0
	for _ in sets do
		n += 1
	end
	return n
end

local function dropSet(k: string, withFade: boolean?)
	local s = sets[k]
	if s == nil then
		return
	end
	sets[k] = nil
	if withFade and s.fade then
		s.fade()
	end
	for _, cancel in s.cancels do
		cancel()
	end
end

local function dropKey(k: string)
	holdDrop(k)
	dropSet("r05:" .. k)
	dropSet("e12:" .. k)
	dropSet("l09:" .. k)
	growth[k], mintPeriod[k], doom[k] = nil, nil, nil
end

local function liveMembers(ids)
	local out = {}
	for _, id in ids do
		local e = world.enemy(id)
		if e and e.part and e.part.Parent then
			table.insert(out, e)
		end
	end
	return out
end

-- Re-runs a set's hold marks: the old ones stop, the new ones are kept for the next stop.
local function replayMarks(s, marks)
	for i = #s.cancels, 1, -1 do
		s.cancels[i]()
		s.cancels[i] = nil
	end
	for _, spec in marks do
		local cancel = play(spec[1], spec[2], spec[3])
		if cancel then
			table.insert(s.cancels, cancel)
		end
	end
	s.marksAt = clock + HOLD_REFRESH_S
end

-- E12 Tether: Tt = the set formed (member enemy ids). Threads are 2 s beams replayed while the set lives; marks are holds.
local function tetherSet(k: string, rec, flight: number)
	local profile = H().Get("E12")
	local members = liveMembers(rec.Tt)
	dropSet("e12:" .. k)
	if #members < 2 or setCount() >= (if H().Low(reducedNow()) then 1 else MAX_SETS) then
		return
	end
	local edges = profile.edges(#members)
	local s = { members = members, cancels = {}, armed = false, every = LINK_REFRESH_S, marksAt = 0 }
	s.expireAt, s.nextAt = clock + flight + SET_IDLE_S, clock + flight + LINK_REFRESH_S
	local function beams(age: number)
		for _, edge in edges do
			local a, b = members[edge[1]].part, members[edge[2]].part
			play("E12", "form", { from = a, to = b, cf = world.mid(a, b), ageMs = age })
		end
	end
	local function marks()
		local list = {}
		for _, m in members do
			table.insert(list, { "E12", "status", { cf = world.ground(m.part), enemy = m.part, holdS = 35 } })
		end
		replayMarks(s, list)
	end
	s.refresh = function()
		beams(200)
		if clock >= s.marksAt then
			marks()
		end
	end
	s.fade = function()
		for _, edge in edges do
			local a, b = members[edge[1]].part, members[edge[2]].part
			play("E12", "fade", { from = a, to = b, cf = world.mid(a, b) })
		end
	end
	sets["e12:" .. k] = s
	later(flight, function()
		if sets["e12:" .. k] == s then
			s.armed = true
			beams(0)
			marks()
		end
	end)
end

-- Sh pairs ride the record of whatever die hit a tethered enemy: one pulse per paid member, at the landing.
local function tetherPulses(rec, flight: number)
	local profile = H().Get("E12")
	local src = world.enemy(rec.Id)
	if profile == nil or src == nil or #pending >= MAX_PENDING then
		return
	end
	for i = 1, #rec.Sh - 1, 2 do
		local dst = world.enemy(rec.Sh[i])
		if dst and src.part.Parent and dst.part.Parent then
			local share = (rec.Ss or 0) * (if dst.kind == "Brute" then 0.5 else 1)
			if profile.shouldPulse(share, dst.kind == "Boss") then
				local a, b = src.part, dst.part
				later(flight, function()
					if a.Parent and b.Parent then
						play("E12", "pulse", { from = a, to = b, cf = world.lookAt(a, b), share = share })
					end
				end)
			end
		end
	end
end

-- L09 Nexus: Nx = web formed / changed (member ids), Nr = ids that got a relay. Aura + strands + member highlights replay.
local function webSet(k: string, rec, flight: number)
	local profile = H().Get("L09")
	local key = "l09:" .. k
	local formed = rec.Nx ~= nil
	if formed then
		local members = liveMembers(rec.Nx)
		dropSet(key)
		if #members < 2 or setCount() >= MAX_SETS then
			return
		end
		local edges = profile.edges(#members)
		local s = { members = members, cancels = {}, armed = false, every = LINK_REFRESH_S, marksAt = 0 }
		local function strands(age: number)
			for _, edge in edges do
				local a, b = members[edge[1]], members[edge[2]]
				play("L09", if b.kind == "Brute" then "formThin" else "form", {
					from = a.part,
					to = b.part,
					cf = world.ground(b.part),
					ageMs = age,
				})
			end
		end
		local function lights()
			for _, m in members do
				play("L09", "status", { cf = world.ground(m.part), enemy = m.part }) -- 2 s highlight, replayed
			end
		end
		local function aura()
			local list = {}
			for _, m in members do
				table.insert(list, m.part)
			end
			replayMarks(s, { { "L09", "aura", { cf = world.centroid(list), holdS = 35 } } })
		end
		s.refresh = function()
			strands(300)
			lights()
			if clock >= s.marksAt then
				aura()
			end
		end
		s.fade = function()
			for _, edge in edges do
				local b = members[edge[2]]
				play("L09", "fade", { from = members[edge[1]].part, to = b.part, cf = world.ground(b.part) })
			end
		end
		s.unlink = function(part)
			play("L09", "unlink", { enemy = part, cf = world.ground(part) })
		end
		s.nextAt = clock + flight + LINK_REFRESH_S
		sets[key] = s
		later(flight, function()
			if sets[key] == s then
				s.armed = true
				strands(0)
				lights()
				aura()
			end
		end)
	end
	local s = sets[key]
	if s == nil then
		return
	end
	s.expireAt = clock + flight + WEB_IDLE_S
	if rec.Nr and #rec.Nr > 0 and #pending < MAX_PENDING then
		local edges = profile.edges(#s.members)
		for _, item in profile.rippleSchedule(#s.members, formed) do
			local edge = edges[item.edge]
			local a, b = s.members[edge[1]], s.members[edge[2]]
			local share = (rec.Ns or 0) * (if b.kind == "Brute" then 0.5 else 1)
			if profile.shouldRipple(share, b.kind == "Boss") then
				later(flight + item.t / 1000, function()
					if a.part.Parent and b.part.Parent then
						play("L09", "ripple", { from = a.part, to = b.part, cf = world.ground(b.part), share = share })
					end
				end)
			end
		end
	end
end

-- R05 Beacon: the aura is persistent, so its links follow the board: one set per Beacon with an occupied orthogonal neighbour.
local function beaconLinks(side: number, board, arena)
	local cols = world.cols or 5
	for cell = 1, CELLS do
		local entry = board and board[cell]
		local k = keyOf(side, cell)
		local key = "r05:" .. k
		local s = sets[key]
		local want = {}
		if entry and entry.T == "R05" and H().Get("R05") then
			local col = (cell - 1) % cols
			for _, n in
				{ if col > 0 then cell - 1 else 0, if col < cols - 1 then cell + 1 else 0, cell - cols, cell + cols }
			do
				if n >= 1 and n <= CELLS and board[n] then
					want[n] = true
				end
			end
		end
		if next(want) == nil then
			if s then
				dropSet(key)
				holdStop(k, "pre")
			end
			continue
		end
		local profile = H().Get("R05")
		if s == nil then
			if setCount() >= MAX_SETS or not mayHold(k) then
				continue
			end
			local every = profile.LINK_REPLAY_MS / 1000
			s = { cancels = {}, links = {}, every = every, nextAt = clock + every }
			s.refresh = function()
				for n, link in s.links do
					play("R05", "status", { from = link.from, to = link.to, cf = topCf(side, n, arena, "R05") })
				end
			end
			sets[key] = s
			holdStart(k, "pre", function()
				return play("R05", "pre", { cf = topCf(side, cell, arena, "R05"), dieSize = sizeOf("R05"), holdS = 35 })
			end)
		end
		for n in s.links do
			if not want[n] then
				s.links[n] = nil -- the beam fades by itself within LINK_BEAM_MS
			end
		end
		local from = world.dieAt(side, cell)
		for n in want do
			local to = world.dieAt(side, n)
			if s.links[n] == nil and from and to then
				s.links[n] = { from = from, to = to }
				play("R05", "proc", { from = from, to = to, cf = topCf(side, n, arena, "R05") })
			end
		end
	end
end

-- L01 rift event: Sl = { { id, slowFraction, statusMs } } slowed enemies (the server's own numbers), Rw = rewound ids.
riftCues = function(event, ageMs: number)
	if not Wiring.Ready() or ageMs >= 1500 then
		return
	end
	for _, entry in event.Sl or {} do
		local e = world.enemy(entry.id)
		local left = entry.statusMs - ageMs
		if e and e.part.Parent and left > 0 then
			local cancel = play(
				"L01",
				"status",
				{ cf = world.ground(e.part), enemy = e.part, statusMs = left, slow = entry.slowFraction }
			)
			setStatus(e.part, "rift", cancel, nil) -- replaced by the next rift, ends with the enemy
		end
	end
	for _, id in event.Rw or {} do
		local e = world.enemy(id)
		if e and e.part.Parent then
			clearStatus(e.part, "rift")
			play("L01", "rewind", { cf = world.ground(e.part) })
		end
	end
end

-- Id = 0 marker records of events with no shot. True = the new profile drew it (the old cue must not).
local function marker(rec): boolean
	local id, h = rec.Type, H()
	local profile = h.Get(id)
	if profile == nil or rec.Cell == nil then
		return false
	end
	local side, arena = sideOf(rec), arenaOf(rec)
	local k, size = keyOf(side, rec.Cell), sizeOf(id)
	local top = topCf(side, rec.Cell, arena, id)
	if rec.CopiedCell and id == "E02" then
		play(id, "proc", {
			cf = top,
			dieSize = size,
			from = world.dieAt(side, rec.CopiedCell),
			to = world.dieAt(side, rec.Cell),
		})
		return true
	elseif rec.TransformedCell and id == "L02" then
		forgeAt[side] = clock
		play(id, "merge", { cf = topCf(side, rec.TransformedCell, arena, id, 1.5), dieSize = size })
		return true
	elseif rec.PullIds and id == "E03" then
		for _, enemyId in rec.PullIds do
			local e = world.enemy(enemyId)
			if e and e.part.Parent then
				play(id, "proc", { cf = world.ground(e.part), enemy = e.part })
				if e.kind == "Boss" then
					play(id, "status", { cf = world.ground(e.part), enemy = e.part, statusMs = profile.bossSlowMs })
				end
			end
		end
		return true
	elseif rec.Su and rec.SuAt and id == "E14" then
		local at = world.dieAt(side, rec.Su)
		local su = "su:" .. keyOf(side, rec.Su)
		local now = h.Now()
		local cancelPre = play(id, "pre", { enemy = at, cf = baseCf(side, rec.Su, arena) })
		later(profile.TELEGRAPH_MS / 1000, function()
			stop({ cancel = cancelPre })
			play(id, "proc", { cf = topCf(side, rec.Su, arena, id), dieSize = size })
		end)
		later((profile.TELEGRAPH_MS + profile.STRIKE_MS) / 1000, function()
			holdStart(su, "buff", function()
				return play(
					id,
					"status",
					{ enemy = at, cf = topCf(side, rec.Su, arena, id), speed = rec.Sp, holdS = 35 }
				)
			end)
		end)
		later(math.max(rec.SuAt - now - profile.WARN_MS / 1000, 0), function()
			play(id, "warn", { enemy = at, cf = topCf(side, rec.Su, arena, id), speed = rec.Sp })
		end)
		later(math.max(rec.SuAt - now, 0), function()
			holdStop(su, "buff")
		end)
		return true
	elseif rec.Mp and id == "E13" then
		play(id, "proc", { cf = top, dieSize = size, mp = rec.Mp })
		if rec.MintAt then
			mintPeriod[k] = rec.MintAt - h.Now()
			if holds[k] then -- the payout restarts the timer ring for the server's next payout
				holdStart(k, "mint", function()
					return runPhase(profile.statusPhase(mintPeriod[k]), { cf = top, dieSize = size, holdS = 35 })
				end)
			end
		end
		return true
	elseif rec.Pq and id == "L10" then
		later(math.max(rec.Pq - 0.55 - h.Now(), 0), function()
			play(id, "charge", { cf = top, dieSize = size })
		end)
		return true
	elseif rec.Pr and id == "L10" then
		local pr, now = rec.Pr, h.Now()
		for _, cell in profile.cells(pr) do
			local from, to = world.dieAt(side, rec.Cell), world.dieAt(side, cell)
			local near = topCf(side, cell, arena, id)
			later(math.max(pr.t - 0.15 - now, 0), function()
				play(id, "fan", { from = from, to = to, cf = top })
			end)
			later(math.max(pr.t - now, 0), function()
				play(id, "proc", { cf = near })
			end)
		end
		local lockMs = profile.lockMs(pr)
		if pr.lk and lockMs then
			local lock = "lock:" .. keyOf(side, pr.lk[1])
			later(math.max(pr.t - now, 0), function()
				holdStart(lock, "lock", function()
					return play(id, "status", { cf = topCf(side, pr.lk[1], arena, id), lockMs = lockMs, holdS = 35 })
				end)
			end)
			later(math.max(pr.lk[2] - now, 0), function()
				holdStop(lock, "lock")
			end)
		end
		return true
	elseif rec.Va and id == "L11" then
		play(id, "proc", { cf = top, dieSize = size, paid = rec.Va })
		return true
	elseif rec.Ec0 and id == "M02" then
		local windowS = math.max((rec.EcOff or 0) - (rec.EcOn or 0), 0.5)
		local radius = if reducedNow() then profile.reducedRadius else profile.radius
		local age = math.max(0, (h.Now() - rec.Ec0) * 1000)
		holdAttach(
			k,
			"eclipse",
			runPhase(
				profile.eclipsePhase(radius, windowS),
				{ cf = baseCf(side, rec.Cell, arena), dieSize = size, ageMs = age, holdS = windowS + 1 }
			)
		)
		return true
	elseif rec.Wf and id == "S01" then
		local wf, now = rec.Wf, h.Now()
		local lane = world.lane and world.lane(side, arena)
		local segs = if lane then lane.segments(profile.laneSegments(lane.length, h.Low(reducedNow()))) else {}
		later(math.max(wf.T - 0.3 - now, 0), function()
			play(id, "pre", { cf = top, dieSize = size })
		end)
		later(math.max(wf.T - now, 0), function()
			local age = math.max(0, (h.Now() - wf.T) * 1000)
			play(id, "proc", { cf = top, dieSize = size, pct = wf.Pct, ageMs = age })
			local cancels = {}
			for _, cf in segs do
				local cancel =
					runPhase(profile.lanePhase(wf.Dur), { cf = cf, dieSize = size, ageMs = age, holdS = wf.Dur + 1 })
				if cancel then
					table.insert(cancels, cancel)
				end
			end
			holdAttach(k, "burn", function()
				for _, cancel in cancels do
					cancel()
				end
			end)
			later(math.max(wf.T + wf.Dur - h.Now(), 0), function()
				holdStop(k, "burn")
				for _, cf in segs do
					play(id, "burnEnd", { cf = cf, dieSize = size })
				end
			end)
		end)
		return true
	elseif rec.Dm and id == "S02" then
		local lane = world.lane and world.lane(side, arena)
		local centre = if lane then lane.centre else top
		if rec.Ds == nil then -- countdown marker: telegraph one second before the strike, quarter status follows
			doom[k] = { dm = rec.Dm, side = side, cell = rec.Cell, arena = arena, q = -1 }
			later(math.max(rec.Dm - 1 - h.Now(), 0), function()
				play(id, "telegraph", { cf = centre, dieSize = 4 })
			end)
		else
			play(id, "proc", { cf = centre, dieSize = 4, pct = rec.Dp })
			if world.victims then
				for i, part in world.victims(rec) do
					if i > 12 then
						break
					end
					play(id, "drain", { enemy = part })
				end
			end
		end
		return true
	end
	return false
end

-- Shot records carry the per-die fields (Reap, Sk, Gw, Tt, Nx ...): cues the old modules drew from the same fields.
local function shotCues(rec, flight: number)
	local id, h = rec.Type, H()
	local profile = h.Get(id)
	if profile == nil or rec.Cell == nil then
		return
	end
	local side, arena = sideOf(rec), arenaOf(rec)
	local k, size = keyOf(side, rec.Cell), sizeOf(id)
	local e = world.enemy(rec.Id)
	local at = if e and e.part.Parent then world.atPart(e.part) else nil
	if id == "E11" and rec.Reap then
		if rec.Chunk then
			play(id, "windup", { cf = topCf(side, rec.Cell, arena, id), dieSize = size })
			if at then
				local frac = profile.chunkFraction(rec.Chunk, e.maxHp)
				later(math.max(flight, profile.WINDUP_MS / 1000), function()
					play(id, "proc", { cf = at, enemy = e.part, chunkFrac = frac })
				end)
			end
		end
		if mayHold(k) then
			holdStart(k, "reap", function()
				return runPhase(
					profile.statusFor(rec.Reap),
					{ cf = baseCf(side, rec.Cell, arena), dieSize = size, holdS = 35 }
				)
			end, rec.Reap)
			if rec.Chunk then -- 4/4 shows until the chunk lands, then the ring resets
				later(flight + profile.RESET_MS / 1000, function()
					holdStop(k, "reap")
				end)
			end
		end
	elseif id == "E12" and rec.Tt then
		tetherSet(k, rec, flight)
	elseif id == "E12" and sets["e12:" .. k] then
		sets["e12:" .. k].expireAt = clock + flight + SET_IDLE_S
	elseif id == "L07" and rec.Sk then
		local top = topCf(side, rec.Cell, arena, id)
		later(flight, function()
			play(id, "status", { cf = top, dieSize = size, sk = rec.Sk, every = rec.Se })
		end)
		if rec.Sk == (rec.Se or profile.every) and at then
			local frac = profile.chunkFraction(rec.Chunk, e.maxHp)
			local cancelPre
			later(math.max(flight - 0.3, 0), function()
				cancelPre = play(id, "pre", { cf = at, dieSize = size })
			end)
			later(flight, function()
				stop({ cancel = cancelPre })
				play(id, "proc", { cf = at, enemy = e.part, chunkFrac = frac })
			end)
		end
	elseif id == "L08" and rec.Gw then
		local st = growth[k] or {}
		growth[k] = st
		st.gw, st.gp = rec.Gw, rec.Gp or st.gp
		local density = profile.density(rec.Gw, profile.growthMax)
		if math.abs(density - (st.density or 0)) > 0.04 and mayHold(k) then
			st.density = density
			later(flight, function()
				holdStart(k, "vines", function()
					return runPhase(
						profile.statusFor(density),
						{ cf = topCf(side, rec.Cell, arena, id, -size / 2), dieSize = size, holdS = 35 }
					)
				end)
			end)
		end
	elseif id == "L09" and (rec.Nx or rec.Nr) then
		webSet(k, rec, flight)
	end
end

-- One F record (shot or marker) from EnemyView. Returns true when a marker was drawn by the new profile (the old
-- Projectiles.Marker flight / vortex then must not run).
function Wiring.Record(rec): boolean
	if not Wiring.Ready() or rec.Type == nil then
		return false
	end
	if rec.Id == 0 then
		return marker(rec)
	end
	local flight = rec.Flight or 0
	if rec.Sh then
		tetherPulses(rec, flight)
	end
	shotCues(rec, flight)
	return false
end

local function boardAdd(
	k: string,
	side: number,
	cell: number,
	arena,
	id: string,
	entry,
	forged: boolean,
	fresh: boolean?
)
	local profile = H().Get(id)
	local size = sizeOf(id)
	if Router.isV2(profile) then -- schema 2: summon once on spawn (not on the first board sync), idle while it stands
		if fresh then
			play(id, "summon", { cf = topCf(side, cell, arena, id), dieSize = size })
		end
		if mayHold(k) and profile.beats.idle then
			holdStart(k, "idle", function()
				return play(id, "idle", { cf = topCf(side, cell, arena, id), dieSize = size, holdS = 35 })
			end)
		end
		return
	end
	if forged and entry.P == 1 and H().Get("L02") then -- a die that appeared with a Forge merge: the free pip-1 die
		play("L02", "free", { cf = topCf(side, cell, arena, id), dieSize = size })
	end
	if not mayHold(k) then
		return
	end
	if id == "L08" or id == "L10" then
		holdStart(k, "accent", function()
			return play(id, "accent", { cf = topCf(side, cell, arena, id, 3.9), dieSize = size, holdS = 35 })
		end)
	elseif id == "L11" then
		holdStart(k, "accent", function()
			return play(id, "accent", { cf = topCf(side, cell, arena, id, 4.3), dieSize = size, holdS = 35 })
		end)
		holdStart(k, "status", function()
			return play(id, "status", { cf = topCf(side, cell, arena, id, -size / 2), dieSize = size, holdS = 35 })
		end)
	elseif id == "M02" then
		holdStart(k, "rings", function()
			return play(id, "pre", { cf = topCf(side, cell, arena, id, -size / 2), dieSize = size, holdS = 35 })
		end)
	elseif id == "E13" then
		holdStart(k, "mint", function()
			local period = mintPeriod[k] or profile.periodSeconds(0)
			return runPhase(
				profile.statusPhase(period),
				{ cf = topCf(side, cell, arena, id), dieSize = size, holdS = 35 }
			)
		end)
	end
end

-- Board snapshot (BoardView): holds follow the dice standing on a board; board nil clears that side.
-- g = { arena, wave?, own? }
function Wiring.Board(side: number, board, g)
	if not Wiring.Ready() then
		return
	end
	local seen = seenBoard[side] or {}
	local arena = g and g.arena
	local nextSeen = {}
	local forged = forgeAt[side] ~= nil and clock - forgeAt[side] < 1.5
	local waveUp = board ~= nil and g ~= nil and g.own and g.wave ~= nil and lastWave ~= nil and g.wave > lastWave
	for cell = 1, CELLS do
		local entry = board and board[cell]
		local id = if entry and H().Get(entry.T) then entry.T else nil
		local k = keyOf(side, cell)
		if seen[cell] ~= id then
			dropKey(k)
			if id then
				boardAdd(k, side, cell, arena, id, entry, forged and seen[cell] == nil, seenBoard[side] ~= nil)
			end
		end
		nextSeen[cell] = id
		if id == "L08" and waveUp then -- wave clear: the server grows the die; the pop shows the server's per-wave gain
			local st = growth[k] or {}
			growth[k] = st
			local profile = H().Get(id)
			if st.gw and st.gp then
				st.gw = math.min(1 + profile.growthMax, st.gw + st.gp)
			end
			play(id, "proc", {
				cf = topCf(side, cell, arena, id, 1.3),
				dieSize = sizeOf(id),
				perWave = st.gp,
				capped = st.gw ~= nil and st.gw >= 1 + profile.growthMax,
			})
		end
	end
	seenBoard[side] = nextSeen
	if g and g.own then
		lastWave = if board then g.wave else nil
	end
	beaconLinks(side, board, arena)
end

local function stepHolds()
	for _, list in holds do
		for _, entry in list do
			if entry.run and entry.refreshAt <= clock then
				local old = entry.cancel
				entry.cancel = entry.run()
				entry.refreshAt = clock + (if entry.cancel then HOLD_REFRESH_S else 2)
				stop({ cancel = old })
			end
		end
	end
end

local function stepSets()
	for k, s in sets do
		if s.armed ~= false then
			if s.expireAt and clock >= s.expireAt then
				dropSet(k, true)
			elseif clock >= s.nextAt then
				s.nextAt = clock + s.every
				s.refresh()
			end
		end
	end
end

-- S02 countdown: the held fill steps once per quarter of the server period (the strike marker sets the next Dm).
local function stepDoom()
	local profile = H().Get("S02")
	if profile == nil or next(doom) == nil then
		return
	end
	for k, st in doom do
		local period = profile.periodSeconds(nil)
		local q = profile.quarter(period - (st.dm - H().Now()), period)
		if q ~= st.q and mayHold(k) then
			st.q = q
			holdStart(k, "doom", function()
				return runPhase(
					profile.statusPhase(q),
					{ cf = topCf(st.side, st.cell, st.arena, "S02", 1.6), dieSize = sizeOf("S02"), holdS = 35 }
				)
			end)
		end
	end
end

-- Board merge flourish for the dice whose old cue is in CommonsFx / RareFx / MythicSecretFx. True = played, skip the old one.
function Wiring.Merge(id: string, cf, reduced: boolean, size: number, key: string?): boolean
	local profile = H().Get(id)
	if profile == nil or not (MERGE_OWNED[id] or Router.isV2(profile)) then
		return false
	end
	if key then -- the server reset the die's counters: its ring / buff cues start over
		holdStop(key, "reap")
		holdStop("su:" .. key, "buff")
	end
	return (H().Play(id, "merge", { cf = cf, dieSize = size, reducedMotion = reduced }))
end

function Wiring.Step(dt: number)
	clock += dt
	local i = 1
	while i <= #pending do
		local entry = pending[i]
		if entry.at <= clock then
			table.remove(pending, i)
			entry.fn((clock - entry.at) * 1000)
		else
			i += 1
		end
	end
	stepHolds()
	stepSets()
	stepDoom()
end

-- The enemy left (killed or removed): its marks end and shots still flying at it vanish.
function Wiring.CancelEnemy(part)
	for k, s in sets do
		for _, m in s.members or {} do
			if m.part == part then
				if s.unlink then
					s.unlink(part)
				end
				dropSet(k, true) -- the server re-picks the set / web: its next record forms the new one
				break
			end
		end
	end
	local list = statuses[part]
	if list then
		for _, s in list do
			stop(s)
		end
		statuses[part] = nil
	end
	for i = #pending, 1, -1 do
		local entry = pending[i]
		if entry.part == part then
			if entry.flying then
				stop({ cancel = entry.cancel })
			end
			table.remove(pending, i)
		end
	end
end

function Wiring.Clear()
	for _, entry in pending do
		if entry.flying then
			stop({ cancel = entry.cancel })
		end
	end
	table.clear(pending)
	for part, list in statuses do
		for _, s in list do
			stop(s)
		end
		statuses[part] = nil
	end
	table.clear(ringTimes)
	for k in holds do
		holdDrop(k)
	end
	for k in sets do
		dropSet(k)
	end
	table.clear(seenBoard)
	table.clear(growth)
	table.clear(mintPeriod)
	table.clear(doom)
	table.clear(forgeAt)
	lastWave = nil
end

-- Spec hook: counts of live bookkeeping (no leak after Clear).
function Wiring.counts()
	local marks = 0
	for _, list in statuses do
		for _ in list do
			marks += 1
		end
	end
	local held = 0
	for _, list in holds do
		for _ in list do
			held += 1
		end
	end
	return { pending = #pending, statuses = marks, holds = held, sets = setCount() }
end

return Wiring
