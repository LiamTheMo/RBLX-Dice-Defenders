--!nonstrict
-- Routes live shot / hit / marker records into the unified Effects/Dice framework. Pure routing: no geometry and no
-- Instances here (callers pass CFrames and parts in), so the headless spec drives it with a fake host.
--   Wiring.Shot(rec, g)   F record of a shot (Id > 0, Distance set): launch now, travel on the server Flight stamp, impact when
--                         it lands (ageMs catch-up), proc / status from the record flags. Returns false when the die has no
--                         new profile or the record is not a drawn shot: the caller then keeps the OLD path untouched.
--   Wiring.Kill / Marker / Merge   R death records (R06 spread), Id = 0 markers (E04 Det, L07 Rf), board merge cues.
-- Rules: the old path is skipped only where the new profile played the phase; statuses are keyed by enemy part, replaced
-- when their count changes (R06 / R01) and cancelled when the enemy leaves (CancelEnemy) or the match clears; Low tier and
-- reduced motion are applied inside Loop/Layers from ctx.reducedMotion; the pooled ring helpers (XC11 phase, E04/L07 ring gate)
-- keep the per-second ring caps. Fields read are server truth only (Boosted, ChainTo, Vs, Hv, Wg, Rt/Rc, SlowUntil,
-- FrozenUntil, PoisonStacks/PoisonUntil, Hx, Burning/BurnUntil, Critical, Ecl/Eb); Det and Rf markers.

local Router = require(script.Parent.Dice.DiceRouter)
local MatchClock = require(script.Parent.Parent.MatchClock)
local HitCounter = require(script.Parent.HitCounter)
local AbilityText = require(script.Parent.AbilityText)
local DiceMoves = require(script.Parent.Dice.DiceMoves)
local DiceMovePlayer = require(script.Parent.Dice.DiceMovePlayer)
local PipTier = require(script.Parent.Dice.W1PipTier)
local IdleRegistry = require(script.Parent.Dice.IdleRegistry)
local Shared = game:GetService("ReplicatedStorage").Shared
local DiceOverhaul = require(Shared.DiceOverhaul)
local Display = require(Shared.Display)

local Wiring = {}

local MAX_PENDING = 240 -- landings + status timers waiting; over it the visuals are skipped, the hit sound still plays
local RING_PER_SECOND, RING_PER_SECOND_LOW = 3, 2 -- E04 / L07 event rings (R-021)
local HOLD_MS = 30000 -- hold statuses (hex marks, poison bubbles) live until cancel, safety stop below the 35 s clamp
local BADGE_MS = 1500 -- C14 xN badge over a Brute/Boss (no server duration exists)
local ECL_MS = 1200 -- XM02 enemy marker (schema 1)
local ECL_V2_S = 0.6 -- XM02 enemy marker (schema 2): each Ecl shot re-arms it
local REFRESH_BELOW = 0.35 -- seconds left before a slow / burn status is re-played for an extended end time
local LOOP_LAG_S = { C06 = 1.75, R05 = 2.65 } -- the slow loop starts after the status.start beat (its dur_ms) ends
-- stack rows replace status.loop (never both): ability index = base (+ shift on a Boss) + n, n <= max; R06 pop = 10 + n
local ROWS = { R06 = { base = 2, shift = 4, max = 4 }, R01 = { base = 1, shift = 3, max = 3 } }
local E03_CYCLE_S, E03_TELE_S = 6.6, 0.4 -- E07 first cycle = the pull period (later ones use the server Pn stamp); telegraph lead
local MARK_CAP_S = 10 -- XC10 mark-to-death loop cap (no death hook beyond CancelEnemy)

-- ids whose OLD merge cue the new profile replaces: CommonsFx / RareFx / MythicSecretFx (BoardView.mergeCues) plus the
-- E11-XE14 / XL08-XL11 / XS01 cues that EpicCues, LegendaryFx and MythicSecretFx gate on Handles(id, "merge")
local MERGE_OWNED = {
	C14 = true,
	C15 = true,
	XC10 = true,
	XC11 = true,
	R01 = true,
	R02 = true,
	XM02 = true,
	XS01 = true,
	XS02 = true,
	E11 = true,
	XE12 = true,
	XE13 = true,
	XE14 = true,
	XL08 = true,
	XL09 = true,
	XL10 = true,
	XL11 = true,
}
local HOLD_REFRESH_S = 30 -- board holds are re-run before the 35 s hold clamp
local LINK_REFRESH_S = 1.7 -- 2 s beams / highlights are replayed while their set lives
local SET_IDLE_S = 3 -- XE12 set expiry after the last record; XL09 web expiry (LegendaryFxLogic.WEB.expires = 5)
local WEB_IDLE_S = 5
local MAX_SETS = 6 -- link sets; holds are bounded by actual board slots
local CELLS = 15
-- record fields whose old drawing (RareFx.HexMark, MythicSecretFx.Boost) the new status replaces
local OWNED_FIELD = { Hx = "R01", Ecl = "XM02" }

local host = nil
local clock = 0
local pending = {} -- { at, fn, part, flying, cancel }
local statuses = {} -- part -> key -> { cancel, endsAt, n }
local ringTimes = {}
local world = {} -- accessors EnemyView / BoardView register (setWorld); nothing here is read from a game service
local holds = {} -- board die key "side:cell" -> name -> { run, cancel, refreshAt, n }
-- ONE persistent idle per board die (Dice/IdleRegistry): created when the die appears, anchored on its Body part, removed by dropKey /
-- Clear (sell, merge, boss wipe, swap, resync, match end); never re-run on a timer.
local idle = IdleRegistry.new(function()
	return clock
end)
local sets = {} -- link sets (XE12 tether, XL09 web, XR05 links): key -> { members, cancels, expireAt, nextAt, refresh, fade }
local seenBoard = {} -- side -> cell -> die id, last Board sync
local growth = {} -- key -> { gw, gp, density } (XL08 server multiplier / per-wave gain)
local mintPeriod, doom, forgeAt, lastWave = {}, {}, {}, nil
local copyFrom = {} -- E01: die key -> { cell, at } of the last server CopiedCell source (the merge beam reads it)
local FORK_HIT_S = 0.279 -- C04 fork blade hit frame (ability start_ms)
local mintRank = {} -- XE13 key -> the Mint's server rank on its board (Mk), picks its badge slot
local s01Pre = {} -- XS01 key -> the next trigger whose telegraph the previous marker already scheduled (Wf0)
local sweepAt = {} -- M04 lane (seat) -> clock of the last crit sweep (one per lane at a time)
local singAt = {} -- M04 side -> cell of the lone Twin Void (nil: none)
local gemShots = {} -- XL06 die key -> shots fired (cosmetic gem colour 1..5; the record carries no gem index)
local ownSeat -- the local player's seat (from the own Board sync); XM05 receiver juice only plays there
local riftCues -- L07 per-enemy slow marks and rewinds of one rift event (assigned with the event cues below)

local function defaultHost()
	local Dice = require(script.Parent.Dice)
	local function layersHost()
		return Dice.Layers.Host()
	end
	return {
		Get = Dice.Get,
		Play = Dice.Play,
		Forget = Dice.Forget,
		QualityKey = function() -- a quality / reduced-motion change rebuilds the idle (IdleRegistry sig)
			local q, reduced = require(script.Parent.Dice.Quality).current()
			return q .. (if reduced then "r" else "")
		end,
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
			return MatchClock.Now()
		end,
		Clock = os.clock,
		-- dice overhaul: ornament kicks ("Recoil" | "Cast" | "Glow" with a level) and the S04 oath blades on a die anchor part
		Ornament = function(kind, part, level)
			local player = require(script.Parent.Dice.OrnamentPlayer)
			local body = require(script.Parent.Dice.DiceBodyAnim) -- the die body itself (clip `die` track)
			if kind == "Recoil" then
				player.Recoil(part)
				body.Fire(part)
			elseif kind == "Cast" then
				player.Cast(part)
				body.Cast(part)
			elseif kind == "Glow" then
				player.SetGlow(part, level or 0)
			end
		end,
		BladeFlight = function(part, move, rec)
			local blades = require(script.Parent.Dice.OathBlades)
			local tier, reduced = require(script.Parent.Dice.Quality).current()
			blades.SetQuality(tier == "Low", reduced)
			blades.Flight(part, move, rec, world)
		end,
		Blades = function(part, oaths, pulse)
			local blades = require(script.Parent.Dice.OathBlades)
			if oaths ~= nil then
				blades.Set(part, oaths)
			end
			if pulse then
				blades.Pulse(part, pulse)
			end
		end,
		ClearBlades = function()
			require(script.Parent.Dice.OathBlades).Clear()
		end,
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

-- Dice overhaul (docs/DICE_OVERHAUL_WIRING.md): a die whose profile carries moveBeats and that DiceOverhaul.Active routes
-- its Mv markers through DiceMoves; the old per-record hooks are skipped for it. Flag off = the old behaviour.
local function overhaul(id: string, profile): boolean
	return profile ~= nil and profile.moveBeats ~= nil and DiceOverhaul.Routes(id)
end

-- Ornament / oath blade kick on the board die of a record (no-ops without the host hooks or the die).
local function ornament(kind: string, side: number, cell: number, level: number?)
	local h = H()
	local part = if h.Ornament and world.dieAt then world.dieAt(side, cell) else nil
	if part then
		h.Ornament(kind, part, level)
	end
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

-- Event ring gate (shared by E04 detonation and L07 rift): at most 3 per second, 2 on Low; over it the event is dropped.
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

-- Default muzzle: top-face centre of the die, MUZZLE_UP studs above it. Returns studs above the cell point
-- (Layout.CellPosition sits at Layout.Y). Profiles with a muzzle offset resolve it in Shot.
Wiring.MUZZLE_UP = 0.25

function Wiring.MuzzleLift(dieSize: number, padTop: number, layoutY: number): number
	return dieSize + Wiring.MUZZLE_UP + padTop - layoutY
end

function Wiring.Has(id: string): boolean
	return H().Get(id) ~= nil
end

-- True when the new status replaces the old per-record drawing (R01 hex mark, XM02 boost glow) for this F record.
function Wiring.Owns(rec, field: string): boolean
	return OWNED_FIELD[field] == rec.Type and rec.Distance ~= nil and rec.Flight ~= nil and H().Get(rec.Type) ~= nil
end

-- R06 poison / R01 hex: the held stack row for n stacks (ability[base + n], boss rows after the normal ones). Returns its cancel.
local function stackRow(id: string, n: number, boss: boolean, ctx, holdS: number)
	local row = ROWS[id]
	local index = row.base + (if boss then row.shift else 0) + math.clamp(n, 1, row.max)
	local _, cancel = H().Play(id, "ability", merged(ctx, { abilityIndex = index, holdS = holdS, statusMs = HOLD_MS }))
	return cancel
end

-- Schema-2 status router (W-049/W-061): per server `*Until` stamp, start beat on first sight, loop beat for the stamp's
-- remaining time (+ tail), stop beat at the stamp. A later stamp extends the loop without replaying start.
local function v2Status(id: string, rec, g, ctx, now: number)
	local h, part = H(), g.enemy.part
	for _, field in Router.STAMPS do
		if id == "R08" and field ~= "SlowUntil" then
			continue -- Bamboo's burn holds come from the actual move recipients.
		end
		local untilT = rec[field]
		local key = "v2:" .. id .. field
		local old = statuses[part] and statuses[part][key]
		local plan = Router.statusPlan(old and old.endsAt, untilT, now)
		if plan and id == "R05" and field == "FrozenUntil" then
			if plan == "start" then -- the freeze is ability[1] (no status of its own: SlowUntil carries the snow)
				h.Play(id, "ability", merged(ctx, { abilityIndex = 1, freezeMs = math.floor((untilT - now) * 1000) }))
			end
			setStatus(part, key, nil, untilT)
		elseif plan then
			local left = untilT - now
			local sctx = merged(ctx, { statusMs = math.floor(left * 1000), holdS = math.min(left + Router.TAIL_S, 35) })
			if plan == "start" then
				h.Play(id, "status", merged(sctx, { statusStage = "start" }))
				if (id == "C06" and field == "SlowUntil") or (id == "XC10" and field == "Rt") then
					h.Play(
						id,
						"ability",
						merged(sctx, {
							abilityIndex = 1,
							badgeText = if id == "C06" and rec.Sl then ("-%d%%"):format(rec.Sl) else nil, -- server slow percent
						})
					) -- C06 "slow" / XC10 "root", once per start
				elseif id == "R05" and field == "SlowUntil" then
					h.Play(id, "ability", merged(sctx, { abilityIndex = 2 }))
				end
			end
			if id == "XC10" and plan == "start" then
				clearStatus(part, "v2:XC10Mark") -- a new root replaces the old mark
			end
			-- no loop here for R06 (its stack row, see flags) and XC10 (its loop is the mark after the root ends); C06 / R05 loop after the start beat
			local cancel
			local t0 = if plan == "start" then clock else (old and old.at or -math.huge) -- extends keep the first start's time
			local lag = if field == "SlowUntil" and LOOP_LAG_S[id]
				then math.max(LOOP_LAG_S[id] - (clock - t0), 0)
				else 0
			if lag > 0 and left > lag and #pending < MAX_PENDING then
				local dead, live = false, nil
				later(lag, function()
					if not dead then
						local lctx =
							merged(sctx, { statusStage = "loop", holdS = math.min(left - lag + Router.TAIL_S, 35) })
						local _, c = h.Play(id, "status", lctx)
						live = c
					end
				end, part)
				cancel = function()
					dead = true
					stop({ cancel = live })
				end
			elseif lag == 0 and id ~= "R06" and id ~= "XC10" then
				local _, c = h.Play(id, "status", merged(sctx, { statusStage = "loop" }))
				cancel = c
			end
			local entry = setStatus(part, key, cancel, untilT)
			entry.at = t0
			if #pending < MAX_PENDING then
				later(left, function()
					if statuses[part] and statuses[part][key] == entry then
						clearStatus(part, key)
						h.Play(id, "status", merged(ctx, { statusStage = "stop" }))
						if id == "R06" then
							clearStatus(part, "poisonN") -- the stack row ends with the poison
						elseif id == "XC10" and part.Parent then -- the root ended: the mark stays until the enemy dies
							local mctx =
								merged(ctx, { statusStage = "loop", holdS = MARK_CAP_S, statusMs = MARK_CAP_S * 1000 })
							local _, mark = h.Play(id, "status", mctx)
							setStatus(part, "v2:XC10Mark", mark, nil)
						end
					end
				end, part)
			end
		end
	end
end

-- Papilio still has its original four poison-stack marks alongside its moveset.
local function papilioStacks(id: string, rec, ctx, part, now: number, boss: boolean)
	if not rec.PoisonStacks then
		return
	end
	local h = H()
	local old = statuses[part] and statuses[part].poisonN
	local changed = old == nil or old.n ~= rec.PoisonStacks
	local extended = rec.PoisonUntil and (old == nil or rec.PoisonUntil > (old.endsAt or 0) + 0.05)
	if not (changed or extended) then
		return
	end
	if changed then
		if old and old.n and rec.PoisonStacks < old.n then
			h.Play(id, "ability", merged(ctx, { abilityIndex = 10 + math.min(old.n, ROWS.R06.max) }))
		else
			h.Play(id, "ability", merged(ctx, { abilityIndex = 2 }))
		end
	end
	local left = if rec.PoisonUntil then (rec.PoisonUntil - now) / MatchClock.Mult() + Router.TAIL_S else 35
	local row = stackRow(id, rec.PoisonStacks, boss, ctx, math.clamp(left, 1, 35))
	setStatus(part, "poisonN", row, rec.PoisonUntil, rec.PoisonStacks)
end

-- Proc and status phases for one landed shot. ctx = the impact ctx (cf at the hit, enemy part, dieSize, parent, ageMs).
local function flags(id: string, profile, rec, g, ctx)
	local h = H()
	local part, now = g.enemy.part, h.Now()
	local boss = g.enemy.kind == "Boss"
	if overhaul(id, profile) then -- the moves play from their Mv markers; only a status beat follows the server stamps
		if id == "R06" then
			papilioStacks(id, rec, ctx, part, now, boss)
		end
		if profile.beats.status then
			v2Status(id, rec, g, ctx, now)
		end
		return
	end
	if Router.isV2(profile) then
		if
			id == "C02"
			or id == "C03"
			or id == "C04"
			or id == "C05"
			or id == "C15"
			or id == "XR02"
			or id == "R04"
			or id == "R02"
		then -- status.start = the hit mark (no *Until stamp)
			h.Play(id, "status", merged(ctx, { statusStage = "start" }))
			if id == "C02" and rec.Boosted then
				local text = if profile.procText then profile.procText(rec.ProcFlat) else nil
				h.Play(id, "ability", merged(ctx, { abilityIndex = 1, badgeText = text })) -- boosted: the server's flat proc
			elseif id == "C03" and (rec.Vs or 1) > 1 then
				h.Play(id, "ability", merged(ctx, { abilityIndex = 1, badgeText = profile.bonusText(rec.Vs) }))
			end
		end
		if id == "C15" and rec.Wg then
			h.Play(id, "ability", merged(ctx, { abilityIndex = 1, badgeText = tostring(rec.Wg) })) -- the roll numeral
			if g.launchCf then -- ability[2] settle: the die's top face, at damage time
				local settle =
					{ cf = g.launchCf, dieSize = ctx.dieSize, parent = ctx.parent, reducedMotion = ctx.reducedMotion }
				h.Play(id, "ability", merged(settle, { abilityIndex = if rec.Wg >= 5 then 3 else 2 })) -- 5-6: Pips5 variant
			end
		elseif id == "C14" and rec.Hv then
			h.Play(id, "status", merged(ctx, { statusStage = "start", badgeText = profile.badgeText(rec.Vs) }))
		end
		if id == "C01" then -- no status: status.start is the hit mark, proc = the server's per-hit bonus (rec.Vs)
			h.Play(id, "status", merged(ctx, { statusStage = "start" }))
			local label = profile.bonusText(rec.Vs)
			if label then
				h.Play(id, "proc", merged(ctx, { badgeText = label }))
			end
		end
		if id == "R06" and rec.PoisonStacks then
			papilioStacks(id, rec, ctx, part, now, boss)
		end
		if id == "C07" and rec.Boosted and rec.ChainTo and g.chain then
			local chain = g.chain()
			if chain then -- ability[1] arc; proc_extra_* play at ctx.cf = the chained enemy
				local cctx = {
					from = part,
					to = chain.part,
					boosted = true,
					chainTo = chain.part,
					cf = chain.cf,
					abilityIndex = 1,
				}
				h.Play(id, "ability", merged(ctx, cctx))
				h.Play(id, "impact", profile.extraHitCtx(ctx, chain.cf))
			end
		end
		if id == "XR02" and rec.ChainIds and world.enemy then
			-- chain: ability[1] per link (from/to/cf) + a smaller hit per server ChainIds entry. status.start (ground slashes): no server field, not played.
			local prev = part
			for i, step in profile.chainPlan(rec.ChainDistances) do
				local next = world.enemy(rec.ChainIds[i])
				if next and next.part and next.part.Parent then
					local from, to, at = prev, next.part, world.atPart(next.part)
					later(step.delayMs / 1000, function()
						h.Play(id, "ability", merged(ctx, { from = from, to = to, cf = at, abilityIndex = 1 }))
						h.Play(id, "impact", profile.hitCtx(ctx, at, step.hitScale))
						h.Play(id, "status", merged(ctx, { cf = at, enemy = to, statusStage = "start" })) -- ground cross per link
					end)
					prev = next.part
				end
			end
		end
		if id == "XC11" and rec.SpIds and world.enemy then -- ability[1] splash_victim per server victim id, swept outward
			for k, victimId in rec.SpIds do
				local victim = world.enemy(victimId)
				if victim and victim.part and victim.part.Parent then
					local at = world.atPart(victim.part)
					later(math.min(k, 8) / 8 * 0.18, function() -- ids are sorted by distance: rank stands in for d / 8
						h.Play(id, "ability", merged(ctx, { cf = at, enemy = victim.part, abilityIndex = 1 }))
					end)
				end
			end
		end
		if id == "XS01" and rec.PierceIds and world.enemy then -- ability[1] per victim (server sends PierceIds)
			for k = 1, math.min(#rec.PierceIds, profile.pierceCount(#rec.PierceIds)) do
				local victim = world.enemy(rec.PierceIds[k])
				if victim and victim.part.Parent then
					local at = world.atPart(victim.part)
					later(profile.pierceDelayMs(k) / 1000, function()
						h.Play(id, "ability", merged(ctx, { cf = at, enemy = victim.part, abilityIndex = 1 }))
					end)
				end
			end
		end
		if id == "R01" and rec.Hx then
			-- Hx has no Until stamp: start on the first Hx, loop held until CancelEnemy / death (stop beat then); stack_pop on every rise
			local old = statuses[part] and statuses[part].hexV2
			if old == nil or old.n ~= rec.Hx then
				h.Play(id, "ability", merged(ctx, { abilityIndex = 1, stacks = rec.Hx }))
			end
			if old == nil then -- the held hex row (ability[1 + n]) replaces status.loop
				h.Play(id, "status", merged(ctx, { holdS = 35, statusMs = HOLD_MS, statusStage = "start" }))
				local entry
				entry = setStatus(part, "hexV2", function()
					stop({ cancel = entry.row })
					if part.Parent then
						h.Play(id, "status", merged(ctx, { statusStage = "stop" }))
					end
				end, nil, rec.Hx)
				entry.row = stackRow(id, rec.Hx, boss, ctx, 35)
			elseif old.n ~= rec.Hx then
				stop({ cancel = old.row })
				old.row = stackRow(id, rec.Hx, boss, ctx, 35)
				old.n = rec.Hx
			end
		end
		if id == "XC10" then -- the root sits on the ground under the enemy; Rt is a STAMP (status start/loop/stop)
			ctx = merged(ctx, {
				cf = g.groundCf,
				rootChance = rec.Rc,
				badgeText = if rec.Rc then ("%d%%"):format(math.floor(rec.Rc * 100 + 0.5)) else nil,
			})
		end
		if id == "M04" and rec.Critical then -- ability[1] crit at the enemy; ability[2] sweep down the lane, one per lane
			local dmg = if type(rec.Damage) == "number" then tostring(math.floor(rec.Damage + 0.5)) else nil
			h.Play(id, "ability", merged(ctx, { abilityIndex = 1, badgeText = dmg })) -- crit_label
			local lane = rec.Seat or 1
			if g.from and g.to and world.lookAt and (sweepAt[lane] == nil or clock - sweepAt[lane] > 0.9) then
				sweepAt[lane] = clock -- shortcut: the sweep starts at the die (no point behind the enemy), not at the enemy
				h.Play(id, "ability", merged(ctx, { abilityIndex = 2, cf = world.lookAt(g.from, g.to) }))
			end
		elseif id == "XM02" and rec.Ecl then -- no *Until stamp: start once, loop while shots re-arm the marker, stop after
			local key = "v2:XM02Ecl"
			local old = statuses[part] and statuses[part][key]
			if old then
				old.exp = clock + ECL_V2_S
			else
				local sctx = merged(ctx, { statusMs = ECL_V2_S * 1000, holdS = 35 })
				h.Play(id, "status", merged(sctx, { statusStage = "start" }))
				h.Play(id, "ability", merged(ctx, { abilityIndex = if rec.Eb then 5 else 4 })) -- boost_up / boost_up_boss, with the start
				local _, loop = h.Play(id, "status", merged(sctx, { statusStage = "loop" }))
				local entry = setStatus(part, key, loop)
				entry.exp = clock + ECL_V2_S
				local function check()
					if statuses[part] and statuses[part][key] == entry then
						if entry.exp > clock + 1e-6 then
							later(entry.exp - clock, check, part)
						else
							clearStatus(part, key)
							h.Play(id, "status", merged(ctx, { statusStage = "stop" }))
						end
					end
				end
				later(ECL_V2_S, check, part)
			end
		elseif id == "XL09" and g.enemy.kind == "Boss" then -- bounce: ability[3], facing the die
			local at = if g.from and g.to and world.lookAt then world.lookAt(g.to, g.from) else ctx.cf
			h.Play(id, "ability", merged(ctx, { abilityIndex = 3, cf = at }))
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
	elseif id == "C14" and rec.Hv then
		h.Play(id, "status", merged(ctx, { statusMs = BADGE_MS, vsMult = rec.Vs }))
	elseif id == "XR02" and rec.ChainIds and world.enemy then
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
	elseif id == "XS01" and rec.PierceIds and world.enemy then
		for k = 1, math.min(#rec.PierceIds, profile.pierceCount(#rec.PierceIds)) do
			local victim = world.enemy(rec.PierceIds[k])
			if victim and victim.part.Parent then
				local at = world.atPart(victim.part)
				later(profile.pierceDelayMs(k) / 1000, function()
					h.Play(id, "pierce", merged(ctx, { cf = at, enemy = victim.part }))
				end)
			end
		end
	elseif id == "XL09" and g.enemy.kind == "Boss" then
		h.Play(id, "bounce", ctx) -- sparks only: a Boss is never linked
	elseif id == "XC10" and rec.Rt then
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
	elseif id == "M04" and rec.Critical then
		h.Play(id, "crit", merged(ctx, { damage = rec.Damage }))
	elseif id == "R06" and rec.PoisonStacks then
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
	elseif id == "R01" and rec.Hx then
		local old = statuses[part] and statuses[part].hex
		if old == nil or old.n ~= rec.Hx then
			local cancel = h.Run(
				profile.statusFor(profile.stacksOf(rec.Hx), boss),
				merged(ctx, { stacks = rec.Hx, holdS = 35, statusMs = HOLD_MS })
			)
			setStatus(part, "hex", cancel, nil, rec.Hx)
		end
	elseif id == "XM02" and rec.Ecl then
		h.Run(profile.statusFor(boss), merged(ctx, { bonus = rec.Eb, statusMs = ECL_MS }))
	end
	-- sustained marks keyed on the server clock (re-played only when nearly over, never per hit)
	if (id == "C06" or id == "R05") and rec.SlowUntil then
		local left = rec.SlowUntil - now
		local old = statuses[part] and statuses[part].slow
		if left > 0 and (old == nil or (old.endsAt or 0) - now < REFRESH_BELOW) then
			local _, cancel = h.Play(id, "status", merged(ctx, { statusMs = profile.statusMs(left) }))
			setStatus(part, "slow", cancel, rec.SlowUntil)
		end
	end
	if id == "R05" and rec.FrozenUntil and rec.FrozenUntil > now then
		h.Play(id, "proc", merged(ctx, { freezeMs = profile.freezeMs(rec.FrozenUntil - now) }))
	end
	if id == "E04" and rec.Burning and rec.BurnUntil then
		local left = rec.BurnUntil - now
		local old = statuses[part] and statuses[part].burn
		if left > 0 and (old == nil or (old.endsAt or 0) - now < REFRESH_BELOW) then
			local _, cancel = h.Play(id, "status", merged(ctx, { statusMs = math.floor(left * 1000) }))
			setStatus(part, "burn", cancel, rec.BurnUntil)
		end
	end
end

local function keyOf(side: number, cell: number): string
	return side .. ":" .. cell
end

local function shotKey(rec)
	local side, cell = rec.Seat or 1, rec.Cell
	if (side == 1 or side == 2) and type(cell) == "number" and cell >= 1 and cell <= CELLS and cell % 1 == 0 then
		return keyOf(side, cell)
	end
	return nil
end

local function land(id: string, profile, rec, g, ageMs: number, gem: number?)
	local h = H()
	local ctx = {
		dieKey = shotKey(rec),
		remote = ownSeat ~= nil and (rec.Seat or 1) ~= ownSeat,
		cf = g.impactCf,
		groundCf = g.groundCf,
		dieSize = g.dieSize,
		parent = g.parent,
		reducedMotion = g.reduced,
		ageMs = ageMs,
		impactOnly = rec.ImpactOnly,
		enemy = g.enemy.part,
		pips = PipTier.pips(rec.Pp), -- the shooter's pip count (server Pp) -> hit VFX tier
		tier = PipTier.tierOf(rec.Pp),
	}
	if Router.isV2(profile) then
		ctx.boss, ctx.heavy = Router.hitScale(g.enemy.kind, id, rec.Hv, rec.Critical) -- W-105; a crit is a heavy hit
		if id == "C15" and type(rec.Wg) == "number" and not ctx.boss then -- roll bucket: 1-3 normal, 4-5 heavy, 6 boss
			ctx.boss, ctx.heavy = rec.Wg >= 6, (rec.Wg >= 4 and rec.Wg < 6) or (rec.Critical == true and rec.Wg < 6)
			ctx.badgeText = tostring(rec.Wg) -- status_numeral (status.start merges this ctx)
		end
	end
	local v2 = Router.isV2(profile)
	if not v2 and id == "C15" and rec.Wg then
		h.Run(profile.impactFor(rec.Wg), ctx) -- the server roll bucket scales the burst
	elseif not v2 and id == "XC11" then
		h.Play(id, profile.impactPhase(h.Clock(), h.Low(g.reduced)), ctx) -- pooled ring cap, ring-less impactLite beyond it
	elseif not v2 and id == "C14" and rec.Hv then
		h.Play(id, "proc", ctx) -- the heavy hit replaces the normal impact
	elseif not v2 and id == "XL08" and (g.enemy.kind == "Brute" or g.enemy.kind == "Boss") then
		h.Play(id, if g.enemy.kind == "Boss" then "impact_boss" else "impact_heavy", ctx)
	else
		-- Dice.Play clones the context: this shared receipt silences a visual whose mesh loads after the impact.
		ctx.impactAudio = {}
		h.Play(id, "impact", ctx)
	end
	local receipt = ctx.impactAudio
	if receipt then
		receipt.closed = true
		ctx.impactAudio = nil
	end
	if g.onImpact then
		g.onImpact() -- the shared hit pop, together with the die's own sound
	end
	if rec.ImpactOnly then
		return
	end
	if v2 and id == "XM03" and ctx.boss then
		h.Play(id, "ability", merged(ctx, { abilityIndex = 9 })) -- boss_extra beside hit.boss
	elseif gem then
		h.Play(id, "ability", merged(ctx, { abilityIndex = 11 + 3 * gem })) -- XL06 gem_hit_n (14, 17, 20, 23, 26)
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
	if rec.ImpactOnly then
		land(id, profile, rec, g, 0)
		return true
	end
	local base = {
		dieKey = shotKey(rec),
		remote = ownSeat ~= nil and (rec.Seat or 1) ~= ownSeat,
		dieSize = g.dieSize,
		parent = g.parent,
		reducedMotion = g.reduced,
		pips = PipTier.pips(rec.Pp), -- shooter's pip count -> fire / flight VFX tier
		tier = PipTier.tierOf(rec.Pp),
	}
	local ov = overhaul(id, profile)
	local launchCf, travelFrom = g.launchCf, g.from
	if ov and profile.muzzleOffset and typeof(launchCf) == "CFrame" then
		-- Model-specific muzzle offsets are relative to the die centre,
		-- while the default projectile frame is already above the top face.
		local anchor = if rec.Cell and world.dieAt then world.dieAt(rec.Seat or 1, rec.Cell) else nil
		launchCf = if typeof(anchor) == "Instance" and anchor:IsA("BasePart")
			then anchor.CFrame
			else launchCf * CFrame.new(0, -g.dieSize / 2 - Wiring.MUZZLE_UP, 0)
		local tip = if rec.Lane == -1 and profile.secondMuzzleOffset
			then profile.secondMuzzleOffset
			else profile.muzzleOffset
		travelFrom = launchCf:PointToWorldSpace(Vector3.new(tip[1], tip[2], tip[3]) * (g.dieSize / 4))
		if DiceMoves.TOP_FRAME[id] then
			launchCf *= CFrame.new(0, g.dieSize / 2, 0)
		end
	end
	if not (id == "C04" and rec.Lane == -1 and Router.isV2(profile)) then -- twin shot: one bow draw, both orbs leave on it
		h.Play(id, "launch", merged(base, { cf = launchCf, enemy = g.enemy.part }))
	end
	if ov and rec.Cell then
		ornament("Recoil", rec.Seat or 1, rec.Cell) -- the floating ornament kicks with the shot
	end
	local gem = nil
	if Router.isV2(profile) and not ov then
		-- launch extras played beside the normal fire beat: the fire_special telegraphs (C02 / C07 Boosted, C03 Vs > 1, C14 Hv or
		-- a Brute / Boss target), the M04 singularity pulse (lone Astral), the XM03 decree pulse (Bm), the XL06 gem fire
		local kind = g.enemy.kind
		local extra = if (id == "C02" or id == "C07") and rec.Boosted
			then 2
			elseif id == "C03" and rec.Ar then 2 -- server Ar: the armoured-kind bonus applied
			elseif id == "C14" and (rec.Hv or kind == "Brute" or kind == "Boss") then 1
			elseif id == "M04" and rec.Sg then 6 -- server Sg: the lone Astral's singularity shot
			elseif id == "XM03" and rec.Bm then 10
			elseif
				(id == "L04" or id == "XL04") and (rec.Bm or 1) > 1
			then 5 -- boost_shot, at the launch (no projectile handle)
			else nil
		if id == "XL06" and rec.Cell then
			local gk = keyOf(rec.Seat or 1, rec.Cell)
			gemShots[gk] = (gemShots[gk] or 0) + 1
			gem = (gemShots[gk] - 1) % 5 + 1
			extra = 9 + 3 * gem -- gem_fire_n (12, 15, 18, 21, 24)
		end
		if extra then
			h.Play(id, "ability", merged(base, { cf = g.launchCf, abilityIndex = extra }))
		end
	end
	if id == "R04" and rec.Vo and Router.isV2(profile) and not ov then -- server Vo: the attack is a multi-bolt volley (flagged once)
		h.Play(id, "ability", merged(base, { cf = g.launchCf, abilityIndex = 1 }))
	end
	if id == "C04" and rec.Lane == -1 and not rec.SharedTarget and Router.isV2(profile) and not ov then
		-- fork: shot 2 (server Lane -1) hit a different enemy than shot 1 (no SharedTarget); blades land at ability start_ms 279
		local at = g.impactCf or g.launchCf
		later(g.flight - FORK_HIT_S, function()
			h.Play(id, "ability", merged(base, { cf = at, abilityIndex = 1 }))
		end, g.enemy.part)
	end
	if Router.isV2(profile) and (id == "C05" or id == "XC11") and not ov then
		-- C05 ability[1] = the lock reticle on the target; XC11 ability[2] = the splash telegraph at the aim point.
		-- XC11 ability[1] splash_victim: per rec.SpIds on landing (flags).
		h.Play(
			id,
			"ability",
			merged(
				base,
				{ cf = g.impactCf or g.launchCf, enemy = g.enemy.part, abilityIndex = if id == "C05" then 1 else 2 }
			)
		)
	end
	local travelCtx = merged(base, { from = travelFrom, to = g.to, flight = g.flight })
	if ov and id == "M04" and rec.Sg and type(g.dieSize) == "number" then
		-- A lone Twin Void fires a larger singularity. Keep the model's gem origin fixed.
		travelCtx.dieSize = g.dieSize * 1.35
	end
	local cancel
	if profile.travelFor then -- XS01: growth stages follow the server Flight stamp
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
		land(id, profile, rec, g, late, gem)
	end, g.enemy.part, true)
	entry.cancel = cancel
	return true
end

-- R death record of a poisoned enemy: the poison jumps to the nearest living enemy (server SpreadTo).
-- g = { dead = part, deadCf, receiver = {part, kind}, parent, reduced, dieSize? }
function Wiring.Kill(rec, g): boolean
	local h = H()
	local profile = h.Get("R06")
	if profile == nil or rec.SpreadTo == nil or g == nil or g.receiver == nil then
		return false
	end
	local ctx = { dieSize = g.dieSize, parent = g.parent, reducedMotion = g.reduced }
	local origin = if typeof(g.deadCf) == "CFrame" then g.deadCf.Position else g.dead
	h.Play("R06", "proc", merged(ctx, { from = origin, to = g.receiver.part, cf = g.deadCf }))
	if rec.PoisonStacks and Router.isV2(profile) then
		local part = g.receiver.part
		later(0.6, function() -- the poison lands as the spread orb arrives
			local now = h.Now()
			local endsAt = if type(rec.PoisonUntil) == "number" then rec.PoisonUntil else now + 4
			local left = endsAt - now
			if left <= 0 or left ~= left or left == math.huge then
				return
			end
			local realSeconds = left / MatchClock.Mult()
			local holdS = math.clamp(realSeconds + Router.TAIL_S, 0.1, 35)
			local sctx = merged(ctx, { cf = g.receiverCf, enemy = part, holdS = holdS })
			h.Play("R06", "status", merged(sctx, { statusStage = "start" }))
			local row = stackRow("R06", rec.PoisonStacks, g.receiver.kind == "Boss", sctx, holdS)
			local entry = setStatus(part, "poisonN", row, endsAt, rec.PoisonStacks)
			later(math.min(realSeconds, 35), function()
				if statuses[part] and statuses[part].poisonN == entry then
					clearStatus(part, "poisonN")
				end
			end, part)
		end, part)
	elseif rec.PoisonStacks then
		local part = g.receiver.part
		local cancel = h.Run(
			profile.statusFor(rec.PoisonStacks),
			merged(ctx, { cf = g.receiverCf, enemy = part, holdS = 35, statusMs = HOLD_MS })
		)
		setStatus(part, "poison", cancel, nil, rec.PoisonStacks)
	end
	return true
end

-- R02 Tithe: ability[1] payout on a PAYING kill of any seat (server Tt > 0), kills within 250 ms share one beat, max 6 per second.
-- g = { cf, enemy, dieSize?, parent, reduced, localSeat }. status.start has no server field: not played.
local payTimes = {}

function Wiring.Payout(rec, g): boolean
	local h = H()
	local profile = h.Get("R02")
	-- every seat's paying kill plays (the profile's shouldPlay is local-seat only; the MP flight stays local)
	if
		profile == nil
		or not Router.isV2(profile)
		or overhaul("R02", profile) -- the overhaul R02 pays from its Mv markers (stipend / bounty / freebie ...)
		or g == nil
		or type(rec.Tt) ~= "number"
		or rec.Tt <= 0
	then
		return false
	end
	local now = h.Clock()
	local keep = {}
	for _, t in payTimes do
		if now - t < 1 then
			table.insert(keep, t)
		end
	end
	payTimes = keep
	if #keep >= 6 or (keep[#keep] and now - keep[#keep] < 0.25) then
		return false
	end
	table.insert(payTimes, now)
	h.Play("R02", "ability", {
		cf = g.cf,
		enemy = g.enemy,
		dieSize = g.dieSize,
		parent = g.parent,
		reducedMotion = g.reduced,
		abilityIndex = 1,
	})
	return true
end

-- Id = 0 markers: E04 Det (detonation ring, ageMs catch-up), L07 Rf (rift ring). g = { cf (ground at the event), dieSize, parent, reduced }.
function Wiring.Marker(rec, g): boolean
	local h = H()
	local event, phaseFor, id = nil, nil, rec.Type
	local profile = h.Get(id)
	if profile == nil then
		return false
	end
	if rec.Det and id == "E04" then
		event, phaseFor = rec.Det, profile.detonationPhase
	elseif rec.Rf and id == "L07" then
		event, phaseFor = rec.Rf, profile.riftPhase
	else
		return false
	end
	if g == nil or g.cf == nil then
		return false
	end
	local ageMs = math.max(0, (h.Now() - (event.t or h.Now())) * 1000)
	if ageMs < 1500 and ringAllowed(g.reduced) then
		if phaseFor then
			h.Run(
				phaseFor(event.radius),
				{ cf = g.cf, dieSize = g.dieSize or 4, parent = g.parent, reducedMotion = g.reduced, ageMs = ageMs }
			)
		elseif id == "L07" or id == "E04" then -- schema 2: the rift / detonation is ability beat 1
			-- E04: the ring is authored for radius 10 (20 studs at k = 1): k = radius / 10 sizes it to 2 * event.radius
			local size = if id == "E04" then 4 * (event.radius or 10) / 10 else g.dieSize or 4 -- shortcut: scales the whole detonation, not only the ring
			h.Play(
				id,
				"ability",
				{ cf = g.cf, dieSize = size, parent = g.parent, reducedMotion = g.reduced, ageMs = ageMs }
			)
		end
	end
	if id == "L07" and riftCues then
		riftCues(event, ageMs)
	end
	return true
end

-- Event cues: board holds, link sets, record / marker routes ----------------------------------------------------------------
-- world = accessors EnemyView / BoardView register (setWorld), so this file still holds no geometry and no Instances:
--   parent, reduced(), size(id), cols, enemy(id) -> { part, kind, maxHp }?, dieAt(side, cell) -> BasePart?, restAt(side, cell) -> CFrame,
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

local function topCf(side: number, cell: number, arena, id: string, up: number?)
	return world.cellCf(side, cell, arena, sizeOf(id) + (up or 0))
end

local function baseCf(side: number, cell: number, arena)
	return world.cellCf(side, cell, arena, 0)
end

-- att_offset frame of the profile: die centre (overhaul default) or die top (C04 / C05, and every older die).
local function dieCf(id: string, side: number, cell: number, arena)
	local size = sizeOf(id)
	return topCf(side, cell, arena, id, if DiceMoves.TOP_FRAME[id] then 0 else -size / 2)
end

local function frameCf(id: string, profile, side: number, cell: number, arena)
	return if overhaul(id, profile) then dieCf(id, side, cell, arena) else topCf(side, cell, arena, id)
end

local moveEnvCache
local pendingVow = setmetatable({}, { __mode = "k" })
local holdAttach -- defined with the holds below; moveEnv needs it earlier
local function moveEnv()
	if moveEnvCache == nil then
		moveEnvCache = {
			play = play,
			later = function(delay, fn, part)
				later(delay, fn, part)
			end,
			clock = function()
				return clock
			end,
			now = function()
				return H().Now()
			end,
			mult = MatchClock.Mult,
			world = world,
			dieCf = dieCf,
			size = sizeOf,
			low = function()
				return H().Low(reducedNow())
			end,
			muzzle = function(id, i)
				local profile = H().Get(id)
				if profile then
					return if i % 2 == 0 and profile.secondMuzzleOffset
						then profile.secondMuzzleOffset
						else profile.muzzleOffset
				end
				return nil
			end,
			key = keyOf,
			holdAttach = holdAttach,
			holdDetach = function(k, name)
				local list = holds[k]
				if list then
					list[name] = nil
				end
			end,
			setStatus = setStatus,
			ornament = ornament,
			impact = function(id, move)
				return DiceMoves.impact(H().Get(id), DiceMoves.steps(id, move) or {})
			end,
			-- Ultimate accents of the two Secrets (Tap only): a short heavy shake and a 2-frame freeze; Feel gates both off on Reduced Motion.
			feel = function(name)
				local Feel = require(script.Parent.Feel)
				if name == "S04vow" then
					Feel.Shake(0.35, { Decay = 2.4 })
					Feel.HitStop(3)
				elseif name == "S03muster" then
					Feel.Shake(0.3, { Decay = 2 })
				else
					require(script.Parent.Dice.UltFeel).play(name) -- M01roar, L02collapse, L01apex
				end
			end,
			blades = function(rec, move)
				local h = H()
				if rec.Type ~= "S04" or not h.Blades or not world.dieAt then
					return
				end
				local part = world.dieAt(rec.Seat or 1, rec.Cell)
				if part == nil then
					return
				end
				local oaths = if rec.Mt then rec.Mt.oath else nil
				if h.BladeFlight then
					h.BladeFlight(part, move, rec)
				end
				if move == "crimsonvow" then -- the oath is spent: the blades go dark, then re-form for what is left
					pendingVow[part] = rec
					h.Blades(part, nil, "vow")
					later(0.4, function()
						if pendingVow[part] == rec then
							pendingVow[part] = nil
							h.Blades(part, oaths or 0, nil)
						end
					end)
				else
					if oaths ~= nil then
						pendingVow[part] = nil -- a newer meter wins over the delayed reset
					end
					h.Blades(part, oaths, if move == "oathedge" then "edge" else nil)
				end
			end,
		}
	end
	return moveEnvCache
end

-- Holds: effects that live as long as a board die / a server window. Re-run before the hold clamp; stopped on drop / Clear.
function holdAttach(k: string, name: string, cancel)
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

-- Auxiliary holds (locks, buffs) do not consume another die's board slot.
local function mayHold(k: string): boolean
	local cell = tonumber(k:match("^[12]:(%d+)$"))
	return cell ~= nil and cell >= 1 and cell <= CELLS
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
	if H().Forget then
		H().Forget(k)
		DiceMovePlayer.forget(H().Forget, k) -- the per-victim throttle slots of the overhaul moves
	end
	holdDrop(k)
	idle.Remove(k, "drop")
	dropSet("r05:" .. k)
	dropSet("e12:" .. k)
	dropSet("l09:" .. k)
	growth[k], mintPeriod[k], doom[k], gemShots[k], mintRank[k], s01Pre[k] = nil, nil, nil, nil, nil, nil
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

-- XE12 Tether: Tt = the set formed (member enemy ids). Threads are 2 s beams replayed while the set lives; marks are holds.
local function tetherSet(k: string, rec, flight: number)
	local profile = H().Get("XE12")
	local members = liveMembers(rec.Tt)
	dropSet("e12:" .. k)
	if #members < 2 or setCount() >= (if H().Low(reducedNow()) then 1 else MAX_SETS) then
		return
	end
	local edges = profile.edges(#members)
	local v2 = Router.isV2(profile) -- schema 2: form = proc[2], pulse = proc[1], death = proc[3], status start / loop / stop
	local s = { members = members, cancels = {}, armed = false, every = LINK_REFRESH_S, marksAt = 0 }
	s.expireAt, s.nextAt = clock + flight + SET_IDLE_S, clock + flight + LINK_REFRESH_S
	local function beams(age: number)
		for _, edge in edges do
			local a, b = members[edge[1]].part, members[edge[2]].part
			play("XE12", if v2 then "proc" else "form", {
				from = a,
				to = b,
				cf = world.mid(a, b),
				ageMs = age,
				abilityIndex = if v2 then 2 else nil,
			})
		end
	end
	local function marks(first: boolean?)
		local list = {}
		for _, m in members do
			local mctx = { cf = world.ground(m.part), enemy = m.part, holdS = 35 }
			if v2 and first then
				play("XE12", "status", merged(mctx, { statusStage = "start" }))
			end
			table.insert(list, { "XE12", "status", if v2 then merged(mctx, { statusStage = "loop" }) else mctx })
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
			play("XE12", if v2 then "proc" else "fade", {
				from = a,
				to = b,
				cf = world.mid(a, b),
				abilityIndex = if v2 then 3 else nil,
			})
		end
		if v2 then
			for _, m in members do
				if m.part.Parent then
					play("XE12", "status", { cf = world.ground(m.part), enemy = m.part, statusStage = "stop" })
				end
			end
		end
	end
	sets["e12:" .. k] = s
	later(flight, function()
		if sets["e12:" .. k] == s then
			s.armed = true
			beams(0)
			marks(true)
		end
	end)
end

-- Sh pairs ride the record of whatever die hit a tethered enemy: one pulse per paid member, at the landing.
local function tetherPulses(rec, flight: number)
	local profile = H().Get("XE12")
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
						local v2 = Router.isV2(profile)
						play("XE12", if v2 then "proc" else "pulse", {
							from = a,
							to = b,
							cf = world.lookAt(a, b),
							share = share,
							abilityIndex = if v2 then 1 else nil,
							badgeText = if v2 and profile.pulseText then profile.pulseText(share) else nil, -- pulse_text
						})
					end
				end)
			end
		end
	end
end

-- XL09 Nexus: Nx = web formed / changed (member ids), Nr = ids that got a relay. Aura + strands + member highlights replay.
local function webSet(k: string, rec, flight: number)
	local profile = H().Get("XL09")
	local v2 = Router.isV2(profile) -- schema 2: web_form / ripple / expire = ability[1] / [2] / [5], status start / loop / stop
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
				play("XL09", if v2 then "proc" elseif b.kind == "Brute" then "formThin" else "form", {
					from = a.part,
					to = b.part,
					cf = world.ground(b.part),
					ageMs = age,
					abilityIndex = if v2 then (if b.kind == "Brute" then 6 else 1) else nil, -- thin strand to a Brute
				})
			end
		end
		local function lights()
			for _, m in members do
				play("XL09", "status", { cf = world.ground(m.part), enemy = m.part }) -- 2 s highlight, replayed
			end
		end
		local function aura()
			if v2 then -- the status loop on each linked enemy, replayed before the hold clamp
				local marks = {}
				for _, m in members do
					local at = { statusStage = "loop", cf = world.ground(m.part), enemy = m.part, holdS = 35 }
					table.insert(marks, { "XL09", "status", at })
				end
				replayMarks(s, marks)
				return
			end
			local list = {}
			for _, m in members do
				table.insert(list, m.part)
			end
			replayMarks(s, { { "XL09", "aura", { cf = world.centroid(list), holdS = 35 } } })
		end
		s.refresh = function()
			strands(300)
			if not v2 then
				lights()
			end
			if clock >= s.marksAt then
				aura()
			end
		end
		s.fade = function()
			for _, edge in edges do
				local b = members[edge[2]]
				local at = { from = members[edge[1]].part, to = b.part, cf = world.ground(b.part) }
				play("XL09", if v2 then "proc" else "fade", merged(at, { abilityIndex = if v2 then 5 else nil }))
			end
			if v2 then
				for _, m in members do
					play("XL09", "status", { statusStage = "stop", cf = world.ground(m.part), enemy = m.part })
				end
			end
		end
		s.unlink = function(part)
			if v2 then
				play("XL09", "status", { statusStage = "stop", cf = world.ground(part), enemy = part })
			else
				play("XL09", "unlink", { enemy = part, cf = world.ground(part) })
			end
		end
		s.nextAt = clock + flight + LINK_REFRESH_S
		sets[key] = s
		later(flight, function()
			if sets[key] == s then
				s.armed = true
				strands(0)
				if v2 then
					for _, m in members do
						play("XL09", "status", {
							statusStage = "start",
							cf = world.ground(m.part),
							enemy = m.part,
							badgeText = if m.kind == "Brute" then "7.5%" else nil, -- the Brute's half share
						})
					end
				else
					lights()
				end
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
						local at = if v2 and world.lookAt then world.lookAt(a.part, b.part) else world.ground(b.part)
						play("XL09", if v2 then "proc" else "ripple", {
							from = a.part,
							to = b.part,
							cf = at,
							share = share,
							abilityIndex = if v2 then (if b.kind == "Brute" then 7 else 2) else nil,
							badgeText = if v2 and share > 0
								then ("%s%%"):format(tostring(math.floor(share * 1000 + 0.5) / 10)) -- rip_share / thin_share
								else nil,
						})
					end
				end)
			end
		end
	end
end

-- XR05 Beacon: the aura is persistent, so its links follow the board: one set per Beacon with an occupied orthogonal neighbour.
local function beaconLinks(side: number, board, arena)
	local cols = world.cols or 5
	for cell = 1, CELLS do
		local entry = board and board[cell]
		local k = keyOf(side, cell)
		local key = "r05:" .. k
		local s = sets[key]
		local want = {}
		if entry and entry.T == "XR05" and H().Get("XR05") then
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
				for n in s.links do
					holdStop(k, "halo" .. n)
				end
			end
			continue
		end
		local profile = H().Get("XR05")
		local v2 = Router.isV2(profile)
		if s == nil then
			if setCount() >= MAX_SETS or not mayHold(k) then
				continue
			end
			local every = profile.LINK_REPLAY_MS / 1000
			s = { cancels = {}, links = {}, every = every, nextAt = clock + every }
			s.refresh = function()
				for n, link in s.links do
					local cf = topCf(side, n, arena, "XR05")
					if v2 then
						play("XR05", "proc", { from = link.from, to = link.to, cf = cf, abilityIndex = 3 })
					else
						play("XR05", "status", { from = link.from, to = link.to, cf = cf })
					end
				end
			end
			sets[key] = s
			holdStart(k, "pre", function()
				local at = { cf = topCf(side, cell, arena, "XR05"), dieSize = sizeOf("XR05"), holdS = 35 }
				if v2 then
					at.abilityIndex = 2
					return play("XR05", "proc", at)
				end
				return play("XR05", "pre", at)
			end)
		end
		for n in s.links do
			if not want[n] then
				s.links[n] = nil -- the beam fades by itself within LINK_BEAM_MS
				if v2 then
					holdStop(k, "halo" .. n)
					play("XR05", "status", { cf = topCf(side, n, arena, "XR05"), statusStage = "stop" })
				end
			end
		end
		local from = world.dieAt(side, cell)
		for n in want do
			local to = world.dieAt(side, n)
			if s.links[n] == nil and from and to then
				s.links[n] = { from = from, to = to }
				local cf = topCf(side, n, arena, "XR05")
				play("XR05", "proc", { from = from, to = to, cf = cf, abilityIndex = if v2 then 1 else nil })
				if v2 then -- neighbour halo: start once, loop held until the link drops
					play("XR05", "status", { cf = cf, statusStage = "start" })
					holdStart(k, "halo" .. n, function()
						return play("XR05", "status", { cf = cf, statusStage = "loop", holdS = 35 })
					end)
				end
			end
		end
	end
end

-- L07 rift event: Sl = { { id, slowFraction, statusMs } } slowed enemies (the server's own numbers), Rw = rewound ids.
riftCues = function(event, ageMs: number)
	if not Wiring.Ready() or ageMs >= 1500 then
		return
	end
	for _, entry in event.Sl or {} do
		local e = world.enemy(entry.id)
		local left = entry.statusMs - ageMs
		if e and e.part.Parent and left > 0 then
			local at = { cf = world.ground(e.part), enemy = e.part, statusMs = left, slow = entry.slowFraction }
			local cancel
			if e.kind == "Boss" and Router.isV2(H().Get("L07")) then -- boss slow: slow_boss [5] then slow_boss_loop [6] held to the end
				-- the sheet's badge is the speed left ("70%" for the server's 30% slow)
				at.badgeText = ("%d%%"):format(math.floor(100 - entry.slowFraction * 100 + 0.5))
				play("L07", "proc", merged(at, { abilityIndex = 5 }))
				cancel = play("L07", "proc", merged(at, { abilityIndex = 6, holdS = math.min(left / 1000, 35) }))
			else
				cancel = play("L07", "status", at)
			end
			setStatus(e.part, "rift", cancel, nil) -- replaced by the next rift, ends with the enemy
		end
	end
	for _, id in event.Rw or {} do
		local e = world.enemy(id)
		if e and e.part.Parent then
			clearStatus(e.part, "rift")
			play("L07", "proc", { cf = world.ground(e.part), abilityIndex = 2 }) -- ability[2] = rewind (resolveBeat has no "rewind" phase)
		end
	end
end

-- Id = 0 marker records of events with no shot. True = the new profile drew it (the old cue must not).
-- XM03 Gavel / XM04 Harlequin / XM05 Marauder merge markers (schema 2). Offsets are visual only; the server already decided.
-- shortcut: XM03 plate beat is played on the target die (no carrier part flown along an arc), XM05 aim = the lane centre.
local function gavel(rec, side: number, arena, top, size: number)
	local gv, now = rec.Gv, H().Now()
	if gv.Decree == nil then -- Duel: locks on the opponent cells
		play("XM03", "proc", { cf = top, dieSize = size, abilityIndex = 1 })
		for _, cell in gv.Cells or {} do
			local k, cf = keyOf(gv.Seat, cell), topCf(gv.Seat, cell, arena, "XM03")
			play("XM03", "proc", { cf = cf, dieSize = size, abilityIndex = 2 }) -- the plate leaves with the merge
			later(0.35, function() -- the padlock lands while the plate is still in flight (was 0.9 s after the merge)
				play("XM03", "proc", { cf = cf, dieSize = size, abilityIndex = 3 })
				play("XM03", "status", { cf = cf, dieSize = size, statusStage = "start" })
			end)
			later(0.65, function()
				if mayHold(k) then
					holdStart(k, "m03lock", function()
						return play("XM03", "status", { cf = cf, dieSize = size, statusStage = "loop", holdS = 35 })
					end)
				end
			end)
			later(math.max(gv.Until - now, 0), function()
				if holds[k] and holds[k].m03lock then -- the die is still there
					holdStop(k, "m03lock")
					play("XM03", "status", { cf = cf, dieSize = size, statusStage = "stop" })
				end
			end)
		end
		return
	end
	local own = {} -- Co-op / Solo: the decree boosts every own die
	for cell, id in seenBoard[side] or {} do
		table.insert(own, { k = keyOf(side, cell), cf = topCf(side, cell, arena, id) })
	end
	play("XM03", "proc", { cf = top, dieSize = size, abilityIndex = 4 })
	later(0.3, function()
		play("XM03", "proc", { cf = top, dieSize = size, abilityIndex = 5 })
	end)
	later(0.9, function()
		for _, d in own do -- the screen tint inside [6] is dropped by the screen limiter after the first die
			play("XM03", "proc", { cf = d.cf, dieSize = size, abilityIndex = 6 })
		end
	end)
	later(1.4, function()
		for _, d in own do
			if mayHold(d.k) then
				holdStart(d.k, "m03decree", function()
					return play("XM03", "proc", { cf = d.cf, dieSize = size, abilityIndex = 7, holdS = 35 })
				end)
			end
		end
	end)
	later(math.max(gv.Until - now, 0), function()
		for _, d in own do
			if holds[d.k] and holds[d.k].m03decree then
				holdStop(d.k, "m03decree")
				play("XM03", "proc", { cf = d.cf, dieSize = size, abilityIndex = 8 })
			end
		end
	end)
end

local function harlequin(rec, side: number, arena, top, size: number)
	local hq = rec.Hq
	local tside = hq.Seat or side
	local duel = if rec.Arena then rec.Arena == "Duel" else tside ~= side -- a Co-op lift can land on the teammate's board
	local base = if duel then 0 else 4 -- Duel = ability [1]-[4], Co-op = [5]-[8], afterglow [9] (down) / [10] (up)
	play("XM04", "proc", { cf = top, dieSize = size, abilityIndex = base + 1 })
	for _, cell in hq.Cells or {} do
		local k, cf = keyOf(tside, cell), topCf(tside, cell, arena, "XM04")
		local from = if duel then world.dieAt(side, rec.Cell) else nil
		local to = if duel then world.dieAt(tside, cell) else nil
		local function at(delay: number, index: number, extra)
			later(delay, function()
				play("XM04", "proc", merged({ cf = cf, dieSize = size, abilityIndex = index }, extra or {}))
			end)
		end
		at(0.1, base + 2)
		at(0.3, base + 3, { from = from, to = to })
		at(0.8, base + 4)
		later(1.5, function()
			if mayHold(k) then
				holdStart(k, "m04glow", function()
					local i = if duel then 9 else 10
					return play("XM04", "proc", { cf = cf, dieSize = size, abilityIndex = i, holdS = 35 })
				end)
			end
		end)
		later(3.5, function()
			if holds[k] and holds[k].m04glow then -- the afterglow ends: Duel down [12], Co-op up [13] fade out
				holdStop(k, "m04glow")
				play("XM04", "proc", { cf = cf, dieSize = size, abilityIndex = if duel then 12 else 13 })
			end
		end)
	end
end

local function marauder(rec, arena, top, size: number)
	local mr = rec.Mr
	if mr.Seat then -- Duel raid into lane `Seat`: telegraph, portal, one pour per Grunt, close
		local lane = world.lane and world.lane(mr.Seat, arena)
		local cf = if lane then lane.centre else top
		play("XM05", "proc", { cf = top, dieSize = size, abilityIndex = 1 })
		if mr.Seat == ownSeat then -- receiver juice (ability[6], screen layer): the raided player's client only
			play("XM05", "proc", { cf = top, dieSize = size, abilityIndex = 6 })
		end
		local function at(delay: number, index: number)
			later(delay, function()
				play("XM05", "proc", { cf = cf, dieSize = size, abilityIndex = index })
			end)
		end
		at(0.4, 2)
		local grunts = math.min(mr.Grunts or 0, 10) -- class 15 sends 10
		for i = 1, grunts do
			at(math.max((i - 1) * 0.35, 0.4), 3) -- no server spawn times: uniform 350 ms, the first waits for the portal
		end
		at(math.max(1.85, 0.4 + math.max(grunts - 1, 0) * 0.35 + 0.1), 4) -- close after the last pour
	elseif mr.Mp then -- Co-op / Solo payout (the +Mp label and the MP counter pulse are HUD work, not played here)
		later(0.3, function()
			play("XM05", "proc", { cf = top, dieSize = size, abilityIndex = 5 })
		end)
	end
end

-- XS02 countdown for the strike due at rec.Dm: held status (schema 2) and the telegraph one second before it.
local function armDoom(rec, side: number, arena, k: string, centre, profile)
	local id, h = "XS02", H()
	local v2 = Router.isV2(profile) -- schema 2: telegraph = ability[1]; status start + held loop for the countdown
	doom[k] = { dm = rec.Dm, side = side, cell = rec.Cell, arena = arena, q = -1, v2 = v2 }
	if v2 and mayHold(k) then
		local sctx = { cf = topCf(side, rec.Cell, arena, id, 1.6), dieSize = sizeOf(id) }
		play(id, "status", merged(sctx, { statusStage = "start" }))
		holdStart(k, "doom", function()
			return play(id, "status", merged(sctx, { statusStage = "loop", holdS = 35 }))
		end)
	end
	later(math.max(rec.Dm - 1 - h.Now(), 0), function()
		play(id, if v2 then "proc" else "telegraph", { cf = centre, dieSize = 4, abilityIndex = if v2 then 1 else nil })
	end)
end

-- E07 Vortex (schema 2): fill = ability[2] over the pull period, restarted at summon and at each pull; telegraph = ability[3]
-- just before the next pull (the server stamp Pn, else the predicted summon + period). A newer cycle replaces the older one.
local function e03Cycle(k: string, top, size: number, nextPull: number?)
	holdAttach(k, "e03fill", play("E07", "proc", { cf = top, dieSize = size, abilityIndex = 2 }))
	local entry = holds[k].e03fill
	local total = if nextPull then math.max(nextPull - H().Now(), E03_TELE_S) else E03_CYCLE_S
	later(total - E03_TELE_S, function()
		if holds[k] and holds[k].e03fill == entry then
			play("E07", "proc", { cf = top, dieSize = size, abilityIndex = 3 })
		end
	end)
end

-- The enemy parts for server victim ids (XS01 Wf.Ids, XS02 Dv); no ids = the old lane-wide world.victims(rec).
local function victimParts(ids, rec)
	if ids == nil then
		return if world.victims then world.victims(rec) else {}
	end
	local list = {}
	for _, id in ids do
		local e = world.enemy(id)
		if e and e.part.Parent then
			table.insert(list, e.part)
		end
	end
	return list
end

local function marker(rec): boolean
	local id, h = rec.Type, H()
	local profile = h.Get(id)
	if profile and overhaul(id, profile) and type(rec.Zn) == "table" and rec.Zn.End then
		DiceMovePlayer.stopZone(rec.Zn.Id)
		return true
	end
	if profile == nil or rec.Cell == nil then
		return false
	end
	local mvId, mvMove = DiceMoves.parse(rec.Mv)
	if mvId == id and overhaul(id, profile) then -- dice overhaul: one moveset move = its ability beats (DiceMoves)
		return DiceMovePlayer.run(moveEnv(), rec, id, mvMove)
	end
	local side, arena = sideOf(rec), arenaOf(rec)
	local k, size = keyOf(side, rec.Cell), sizeOf(id)
	local top = topCf(side, rec.Cell, arena, id)
	if rec.Rf and id == "L07" and Router.isV2(profile) and mayHold(k) then -- ability[3] rift_cycle dial restarts at each rift
		holdStart(k, "cycle", function()
			return play(id, "proc", { cf = top, dieSize = size, abilityIndex = 3, holdS = 35 })
		end)
	end
	if rec.Det and id == "E04" and Router.isV2(profile) then
		-- E04 schema 2: fill = ability[3] from the detonation (cancelled by the next one), telegraph = ability[2] when the fill ends.
		-- The ring itself is drawn by Wiring.Marker; this does not claim the marker (returns false below).
		local det, now = rec.Det, h.Now()
		local ageMs = math.max(0, (now - (det.t or now)) * 1000)
		local fillMs = 5400 -- E04 ability[3] fill dur_ms
		local k20 = 4 * (det.radius or 10) / 10 -- same radius scale as the ring
		local burnKey = "v2:E04BurnUntil" -- same key as v2Status: the cash-in stops every burning enemy, re-ignited ones restart
		for part, list in statuses do
			if list[burnKey] and part.Parent then
				clearStatus(part, burnKey)
				play(id, "status", { cf = world.atPart(part), enemy = part, statusStage = "stop" })
			end
		end
		for _, enemyId in det.ids or {} do
			local e = det.burnUntil and world.enemy(enemyId)
			local left = if e then det.burnUntil - now else 0
			if e and e.part.Parent and left > 0 then
				local part, cf = e.part, world.atPart(e.part)
				local sctx = {
					cf = cf,
					enemy = part,
					statusMs = math.floor(left * 1000),
					holdS = math.min(left + Router.TAIL_S, 35),
				}
				play(id, "status", merged(sctx, { statusStage = "start" }))
				local entry =
					setStatus(part, burnKey, play(id, "status", merged(sctx, { statusStage = "loop" })), det.burnUntil)
				later(left, function()
					if statuses[part] and statuses[part][burnKey] == entry then
						clearStatus(part, burnKey)
						play(id, "status", { cf = cf, enemy = part, statusStage = "stop" })
					end
				end, part)
			end
		end
		holdAttach(k, "e01fill", play(id, "ability", { cf = top, dieSize = k20, abilityIndex = 3, ageMs = ageMs }))
		local entry = holds[k].e01fill
		later(math.max((fillMs - ageMs) / 1000, 0), function()
			if holds[k] and holds[k].e01fill == entry then -- not cancelled by a newer detonation / the die leaving
				play(id, "ability", { cf = top, dieSize = k20, abilityIndex = 2 })
			end
		end)
	end
	if rec.CopiedCell and id == "E01" and not overhaul(id, profile) then
		copyFrom[keyOf(side, rec.Cell)] = { cell = rec.CopiedCell, at = clock }
		play(id, "proc", {
			cf = top,
			dieSize = size,
			from = world.dieAt(side, rec.CopiedCell),
			to = world.dieAt(side, rec.Cell),
		})
		return true
	elseif rec.TransformedCell and id == "XL02" then
		forgeAt[side] = clock
		play(id, "merge", { cf = topCf(side, rec.TransformedCell, arena, id, 1.5), dieSize = size })
		if Router.isV2(profile) then -- schema 2: ability[1] = the pip fill on every forge merge ("n/4"), [2] = telegraph
			local count = if rec.FreeCell then rec.Fe else rec.Fp -- the free-die merge shows the full counter
			play(id, "ability", {
				cf = topCf(side, rec.Cell, arena, id),
				dieSize = size,
				abilityIndex = 1,
				badgeText = if count and rec.Fe then ("%d/%d"):format(count, rec.Fe) else nil,
			})
			if rec.FreeCell then -- the server picked the empty cell for the free pip-1 die
				play(id, "ability", { cf = baseCf(side, rec.FreeCell, arena), dieSize = size, abilityIndex = 2 })
			end
		end
		return true
	elseif rec.PullIds and id == "E07" then
		for _, enemyId in rec.PullIds do
			local e = world.enemy(enemyId)
			if e and e.part.Parent then
				play(id, "proc", { cf = world.ground(e.part), enemy = e.part })
				if e.kind == "Boss" then
					if rec.Pb and Router.isV2(profile) then -- ability[4] boss_rim at each Boss the server listed (Pb)
						play(id, "proc", { cf = world.ground(e.part), enemy = e.part, abilityIndex = 4 })
					end
					local at = { cf = world.ground(e.part), enemy = e.part, statusMs = profile.bossSlowMs }
					if Router.isV2(profile) then -- schema 2: stopwatch start, then its stop beat when the slow ends
						at.statusStage = "start"
						play(id, "status", at)
						later(profile.bossSlowMs / 1000, function()
							play(id, "status", { cf = at.cf, enemy = e.part, statusStage = "stop" })
						end)
					else
						play(id, "status", at)
					end
				end
			end
		end
		if Router.isV2(profile) and mayHold(k) then
			e03Cycle(k, top, size, rec.Pn) -- the pull restarts the fill; the next pull is the server stamp Pn
		end
		return true
	elseif rec.Su and rec.SuAt and id == "XE14" then
		local at = world.dieAt(side, rec.Su)
		local su = "su:" .. keyOf(side, rec.Su)
		local now = h.Now()
		local v2 = Router.isV2(profile) -- schema 2: ability[2] telegraph, [1] strike, [3] warn; status start / loop / stop
		local cancelPre = play(
			id,
			if v2 then "ability" else "pre",
			{ enemy = at, cf = baseCf(side, rec.Su, arena), abilityIndex = if v2 then 2 else nil }
		)
		later(profile.TELEGRAPH_MS / 1000, function()
			stop({ cancel = cancelPre })
			play(
				id,
				"proc",
				{ cf = topCf(side, rec.Su, arena, id), dieSize = size, abilityIndex = if v2 then 1 else nil }
			)
		end)
		later((profile.TELEGRAPH_MS + profile.STRIKE_MS) / 1000, function()
			local sctx = { enemy = at, cf = topCf(side, rec.Su, arena, id), speed = rec.Sp, holdS = 35 }
			if v2 then
				play(id, "status", merged(sctx, { statusStage = "start" }))
			end
			holdStart(su, "buff", function()
				return play(id, "status", if v2 then merged(sctx, { statusStage = "loop" }) else sctx)
			end)
		end)
		later(math.max(rec.SuAt - now - profile.WARN_MS / 1000, 0), function()
			play(id, if v2 then "ability" else "warn", {
				enemy = at,
				cf = topCf(side, rec.Su, arena, id),
				speed = rec.Sp,
				abilityIndex = if v2 then 3 else nil,
			})
		end)
		later(math.max(rec.SuAt - now, 0), function()
			holdStop(su, "buff")
			if v2 then
				play(id, "status", { enemy = at, cf = topCf(side, rec.Su, arena, id), statusStage = "stop" })
			end
		end)
		return true
	elseif rec.Mp and id == "XE13" then
		if Router.isV2(profile) then
			-- schema 2: payout = ability[1]; telegraph ability[2] 500 ms before the next MintAt; status start + held loop
			-- restart after each payout (stop beat first). No MintAt (extra Mints, rank > 3) = the payout only, no timer.
			play(id, "proc", {
				cf = top,
				dieSize = size,
				mp = rec.Mp,
				abilityIndex = 1,
				badgeText = if profile.mpText then profile.mpText(rec.Mp) else nil, -- "+N MP"
			})
			if rec.Mk and mintRank[k] ~= rec.Mk then -- the server rank picks the badge slot (replaces the held one)
				mintRank[k] = rec.Mk
				if mayHold(k) then
					local slot = 2 + math.clamp(rec.Mk, 1, 3)
					holdStart(k, "e13badge", function()
						return play(id, "proc", { cf = top, dieSize = size, abilityIndex = slot, holdS = 35 })
					end, slot)
				end
			end
			holdStop(k, "mint")
			play(id, "status", { cf = top, dieSize = size, statusStage = "stop" })
			if rec.MintAt then
				if mayHold(k) then
					play(id, "status", { cf = top, dieSize = size, statusStage = "start" })
					holdStart(k, "mint", function()
						return play(id, "status", { cf = top, dieSize = size, statusStage = "loop", holdS = 35 })
					end)
					holdAttach(k, "mintTele", nil)
					local tele = holds[k].mintTele
					later(math.max(rec.MintAt - h.Now() - (profile.TELEGRAPH_MS or 500) / 1000, 0), function()
						if holds[k] and holds[k].mintTele == tele then
							play(id, "proc", { cf = top, dieSize = size, abilityIndex = 2 })
						end
					end)
				end
			end
			return true
		end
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
	elseif rec.Pq and id == "XL10" then
		local v2 = Router.isV2(profile) -- schema 2: charge = ability[2]
		later(math.max(rec.Pq - 0.55 - h.Now(), 0), function()
			holdStop(k, "l10fill") -- the charge ends the cycle fill
			play(
				id,
				if v2 then "proc" else "charge",
				{ cf = top, dieSize = size, abilityIndex = if v2 then 2 else nil }
			)
		end)
		return true
	elseif rec.Pr and id == "XL10" then
		local pr, now = rec.Pr, h.Now()
		local v2 = Router.isV2(profile) -- schema 2: proc [1] on the neighbour, fan [3] per cell, trigger [4] on the source
		local lockMs = if v2 then (if pr.lk then (pr.lk[2] - pr.t) * 1000 else nil) else profile.lockMs(pr)
		for _, cell in if v2 then pr.cells else profile.cells(pr) do
			local from, to = world.dieAt(side, rec.Cell), world.dieAt(side, cell)
			local near = topCf(side, cell, arena, id)
			later(math.max(pr.t - 0.15 - now, 0), function()
				play(
					id,
					if v2 then "proc" else "fan",
					{ from = from, to = to, cf = top, abilityIndex = if v2 then 3 else nil }
				)
			end)
			later(math.max(pr.t - now, 0), function()
				play(id, "proc", { cf = near, abilityIndex = if v2 then 1 else nil })
			end)
		end
		if v2 then
			later(math.max(pr.t - now, 0), function()
				play(id, "proc", { cf = top, dieSize = size, abilityIndex = 4 })
				if mayHold(k) then -- cycle_fill (ability[5]) from each trigger until the Pq charge
					holdStart(k, "l10fill", function()
						return play(id, "proc", { cf = top, dieSize = size, abilityIndex = 5, holdS = 35 })
					end)
				end
			end)
		end
		if pr.lk and lockMs then
			local lock = "lock:" .. keyOf(side, pr.lk[1])
			local lockCf = topCf(side, pr.lk[1], arena, id)
			later(math.max(pr.t - now, 0), function()
				if v2 then
					local secs = math.floor(lockMs / 1000 + 0.5)
					play(id, "status", { cf = lockCf, statusStage = "start", badgeText = ("%d s"):format(secs) }) -- server lock window
				end
				holdStart(lock, "lock", function()
					return play(id, "status", {
						cf = lockCf,
						lockMs = lockMs,
						holdS = 35,
						statusStage = if v2 then "loop" else nil,
					})
				end)
			end)
			later(math.max(pr.lk[2] - now, 0), function()
				holdStop(lock, "lock")
				if v2 then
					play(id, "status", { cf = lockCf, statusStage = "stop" })
				end
			end)
		end
		return true
	elseif rec.Gv and id == "XM03" and Router.isV2(profile) then
		play(id, "merge", { cf = top, dieSize = size }) -- the merge re-rolls the die: the marker's type owns the beat
		gavel(rec, side, arena, top, size)
		return true
	elseif rec.Hq and id == "XM04" and Router.isV2(profile) then
		if if rec.Arena then rec.Arena == "Duel" else (rec.Hq.Seat or side) ~= side then -- Duel only
			play(id, "merge", { cf = top, dieSize = size })
		else
			play("XM04", "proc", { cf = top, dieSize = size, abilityIndex = 11 }) -- Co-op / Solo: the teal merge tint (ability[11])
		end
		harlequin(rec, side, arena, top, size)
		return true
	elseif rec.Mr and id == "XM05" and Router.isV2(profile) then
		play(id, "merge", { cf = top, dieSize = size })
		marauder(rec, arena, top, size)
		return true
	elseif rec.Pt and id == "XL11" then -- a Power Up was bought with the Vault discount: the tag beat on the die
		if Router.isV2(profile) then
			play(id, "proc", {
				cf = top,
				dieSize = size,
				abilityIndex = 3,
				badgeText = if type(rec.Pt) == "number" then ("-%d%%"):format(math.floor(rec.Pt * 100 + 0.5)) else nil,
			})
		end
		return true
	elseif rec.Va and id == "XL11" then
		play(id, "proc", {
			cf = top,
			dieSize = size,
			paid = rec.Va,
			abilityIndex = if Router.isV2(profile) then 1 else nil,
			badgeText = if type(rec.Va) == "number" then ("+%d"):format(math.floor(rec.Va + 0.5)) else nil,
		})
		if Router.isV2(profile) then -- the 2 s interest window re-syncs the optional cycle glow (ability[2])
			play(id, "proc", { cf = top, dieSize = size, abilityIndex = 2 })
		end
		return true
	elseif rec.Ec0 and id == "XM02" and Router.isV2(profile) then
		-- telegraph [1] now (server Ec0), active [2] at EcOn until EcOff, fade [3] at EcOff (the lane dim ends with the cancel)
		local now = h.Now()
		local at = baseCf(side, rec.Cell, arena)
		local ageMs = math.max(0, (now - rec.Ec0) * 1000)
		holdStop(k, "eclipse")
		play(id, "proc", { cf = at, dieSize = size, abilityIndex = 1, ageMs = ageMs })
		later(math.max((rec.EcOn or rec.Ec0) - now, 0), function()
			holdAttach(k, "eclipse", play(id, "proc", { cf = at, dieSize = size, abilityIndex = 2, holdS = 35 }))
		end)
		later(math.max((rec.EcOff or rec.Ec0) - now, 0), function()
			holdStop(k, "eclipse")
			play(id, "proc", { cf = at, dieSize = size, abilityIndex = 3 })
		end)
		return true
	elseif rec.Ec0 and id == "XM02" then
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
	elseif rec.Wf and id == "XS01" then
		local wf, now = rec.Wf, h.Now()
		local v2 = Router.isV2(profile) -- schema 2: pre = ability[2], trigger = [3], lane loop = [4] held, burn_end = [5]
		local lane = world.lane and world.lane(side, arena)
		local segs = if lane then lane.segments(profile.laneSegments(lane.length, h.Low(reducedNow()))) else {}
		local function pre()
			play(id, if v2 then "proc" else "pre", { cf = top, dieSize = size, abilityIndex = if v2 then 2 else nil })
		end
		if not (s01Pre[k] and math.abs(s01Pre[k] - wf.T) < 0.5) then -- not already scheduled by the previous marker (Wf0)
			later(math.max(wf.T - 0.3 - now, 0), pre)
		end
		s01Pre[k] = rec.Wf0
		if rec.Wf0 then -- the next trigger stamp: its telegraph plays 0.3 s ahead, before that marker arrives
			later(math.max(rec.Wf0 - 0.3 - now, 0), pre)
		end
		later(math.max(wf.T - now, 0), function()
			local age = math.max(0, (h.Now() - wf.T) * 1000)
			play(id, "proc", {
				cf = top,
				dieSize = size,
				pct = wf.Pct,
				ageMs = age,
				abilityIndex = if v2 then 3 else nil,
				badgeText = if v2 and profile.burnText then profile.burnText(wf.Pct) else nil, -- proc_label
			})
			local cancels = {}
			local stopped = false
			for i, cf in segs do -- segments run entrance -> exit: the fire front starts at the exit (profile.sweepDelay)
				local function ignite()
					if stopped then
						return
					end
					local cancel = if v2
						then play(id, "proc", {
							cf = cf,
							dieSize = size,
							ageMs = age,
							holdS = wf.Dur + 1,
							abilityIndex = 4,
							dieKey = k .. ":lane" .. i, -- Dice's per-key scene cap (225 live / 1 s) counted all 7 segments (~38 each) as one die
						})
						else runPhase(
							profile.lanePhase(wf.Dur),
							{ cf = cf, dieSize = size, ageMs = age, holdS = wf.Dur + 1 }
						)
					if cancel then
						table.insert(cancels, cancel)
					elseif h.Now() < wf.T + wf.Dur then
						-- Play is nil while ability 3 + other effects hold the play/live budget/emitter pool (real speed lights all 7
						-- inside 0.4 s; the entrance is last so it loses the race); keep retrying until the burn ends or is stopped
						later(0.05, ignite)
					end
				end
				local delay = if profile.sweepDelay then profile.sweepDelay(i, #segs) else 0
				if delay > 0 then
					later(delay, ignite)
				else
					ignite()
				end
			end
			holdAttach(k, "burn", function()
				stopped = true
				for _, cancel in cancels do
					cancel()
				end
			end)
			if v2 and profile.beats and profile.beats.status and (wf.Ids or world.victims) then
				-- the enemies the server listed (Ids) burn until T + Dur; without Ids, the lane at T (client-approximate)
				local skey = "v2:XS01Wf"
				for i, part in victimParts(wf.Ids, rec) do
					if i > 12 then
						break
					end
					local cf = world.atPart(part)
					local sctx = {
						cf = cf,
						enemy = part,
						statusMs = wf.Dur * 1000,
						holdS = wf.Dur + 0.35,
						badgeText = if profile.burnText then profile.burnText(wf.Pct) else nil, -- st_label
					}
					play(id, "status", merged(sctx, { statusStage = "start" }))
					local entry = setStatus(part, skey, play(id, "status", merged(sctx, { statusStage = "loop" })))
					later(math.max(wf.T + wf.Dur - h.Now(), 0), function()
						if statuses[part] and statuses[part][skey] == entry then
							clearStatus(part, skey)
							play(id, "status", { cf = cf, enemy = part, statusStage = "stop" })
						end
					end, part)
				end
			end
			later(math.max(wf.T + wf.Dur - h.Now(), 0), function()
				holdStop(k, "burn")
				for _, cf in segs do
					play(
						id,
						if v2 then "proc" else "burnEnd",
						{ cf = cf, dieSize = size, abilityIndex = if v2 then 5 else nil }
					)
				end
			end)
		end)
		return true
	elseif rec.Dm and id == "XS02" then
		local centre = baseCf(side, rec.Cell, arena) -- Doomsday is centred on the activating die's own cell, not the lane centre
		if rec.Ds == nil then -- countdown marker: telegraph one second before the strike, quarter status follows
			local v2 = Router.isV2(profile) -- schema 2: telegraph = ability[1]; status start + held loop for the countdown
			armDoom(rec, side, arena, k, centre, profile)
		else
			local v2 = Router.isV2(profile)
			if v2 then
				doom[k] = nil
				holdStop(k, "doom")
				play(
					id,
					"status",
					{ cf = topCf(side, rec.Cell, arena, id, 1.6), dieSize = sizeOf(id), statusStage = "stop" }
				)
			end
			play(id, "proc", { cf = centre, dieSize = 4, pct = rec.Dp, abilityIndex = if v2 then 2 else nil })
			if v2 and rec.Dm and rec.Dm > h.Now() then
				armDoom(rec, side, arena, k, centre, profile) -- the strike marker carries the next Dm: countdown + telegraph again
			end
			if rec.Dv or world.victims then
				for i, part in victimParts(rec.Dv, rec) do
					if i > 12 then
						break
					end
					play(id, if v2 then "proc" else "drain", {
						enemy = part,
						cf = world.atPart(part),
						abilityIndex = if v2 then 3 else nil,
						badgeText = if v2 and rec.Dp then ("-%d%%"):format(math.floor(rec.Dp * 100 + 0.5)) else nil, -- drain_label
					})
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
		local v2 = Router.isV2(profile)
		if rec.Chunk then
			local windup = { cf = topCf(side, rec.Cell, arena, id), dieSize = size }
			if v2 then
				windup.abilityIndex = 2 -- resolveBeat has no "windup" phase: ability[2] is the windup, ability[1] the chunk
				play(id, "proc", windup)
			else
				play(id, "windup", windup)
			end
			if at then
				local frac = profile.chunkFraction(rec.Chunk, e.maxHp)
				later(math.max(flight, profile.WINDUP_MS / 1000), function()
					play(id, "proc", {
						cf = at,
						enemy = e.part,
						chunkFrac = frac,
						badgeText = if profile.chunkText then profile.chunkText(frac) else nil, -- chunk_text "-N%"
					})
				end)
			end
		end
		if mayHold(k) then
			local cf = baseCf(side, rec.Cell, arena)
			if v2 then -- schema 2: status start on a new Reap count, loop held, stop beat on the reset
				local old = holds[k] and holds[k].reap
				if old == nil or old.n ~= rec.Reap then
					play(id, "status", { cf = cf, dieSize = size, statusStage = "start" })
					holdStart(k, "reap", function()
						return play(id, "status", { cf = cf, dieSize = size, statusStage = "loop", holdS = 35 })
					end, rec.Reap)
				end
			else
				holdStart(k, "reap", function()
					return runPhase(profile.statusFor(rec.Reap), { cf = cf, dieSize = size, holdS = 35 })
				end, rec.Reap)
			end
			if rec.Chunk then -- 4/4 shows until the chunk lands, then the ring resets
				later(flight + profile.RESET_MS / 1000, function()
					holdStop(k, "reap")
					if v2 then
						play(id, "status", { cf = cf, dieSize = size, statusStage = "stop" })
					end
				end)
			end
		end
	elseif id == "XE12" and rec.Tt then
		tetherSet(k, rec, flight)
	elseif id == "XE12" and sets["e12:" .. k] then
		sets["e12:" .. k].expireAt = clock + flight + SET_IDLE_S
	elseif id == "XL07" and rec.Sk then
		local top = topCf(side, rec.Cell, arena, id)
		local v2 = Router.isV2(profile) -- schema 2: windup = ability[3], crack = ability[1] / [2] on a Boss, status loop / stop
		local crack = rec.Sk == (rec.Se or profile.every)
		later(flight, function()
			local sctx = { cf = top, dieSize = size, sk = rec.Sk, every = rec.Se }
			if v2 then
				play(id, "status", merged(sctx, { statusStage = "start" }))
				if crack then
					holdStop(k, "sunder")
					play(id, "status", merged(sctx, { statusStage = "stop" }))
				else
					holdStart(k, "sunder", function()
						return play(id, "status", merged(sctx, { statusStage = "loop", holdS = 35 }))
					end)
				end
			else
				play(id, "status", sctx)
			end
		end)
		if crack and at then
			local frac = profile.chunkFraction(rec.Chunk, e.maxHp)
			local cancelPre
			later(math.max(flight - 0.3, 0), function()
				cancelPre = play(
					id,
					if v2 then "ability" else "pre",
					{ cf = at, dieSize = size, abilityIndex = if v2 then 3 else nil }
				)
			end)
			later(flight, function()
				stop({ cancel = cancelPre })
				play(id, "proc", {
					cf = at,
					enemy = e.part,
					chunkFrac = frac,
					abilityIndex = if v2 and e.kind == "Boss" then 2 else nil,
					badgeText = if v2 and frac > 0
						then ("%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
						else nil, -- ab_chunk
				})
			end)
		end
	elseif id == "XL08" and rec.Gw then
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
	elseif id == "XL09" and (rec.Nx or rec.Nr) then
		webSet(k, rec, flight)
	end
end

-- One F record (shot or marker) from EnemyView. Returns true when a marker was drawn by the new profile (the old
-- Projectiles.Marker flight / vortex then must not run).
-- The text over a die that merged, cast or procced (AbilityText). Procs only over your own dice, and never a flood of them.
local procAt = {}
local function sayWhatItDid(rec): boolean? -- true: it found nobody, draw nothing
	local text, missed = AbilityText.of(rec, function(id)
		local e = world.enemy(id)
		return if e then e.kind else nil
	end)
	local proc = text ~= nil and text.kind == "proc"
	if
		text == nil
		or rec.Cell == nil
		or world.cellCf == nil
		or (
			proc
			and not (world.own and world.own(rec.Seat) and AbilityText.due(procAt, text.key, os.clock(), text.line))
		)
	then
		return missed
	end
	local side = sideOf(rec)
	local at = dieCf(rec.Type, side, rec.Cell, arenaOf(rec))
	local color = Display.RarityColor[Display.Dice[rec.Type].Rarity]
	require(script.Parent.MergeCallout).Show(
		text.name,
		color,
		at,
		sizeOf(rec.Type),
		reducedNow(),
		text.chips,
		proc,
		text.kind == "ult"
	)
	return nil
end

function Wiring.Record(rec): boolean
	if not Wiring.Ready() or rec.Type == nil then
		return false
	end
	if (rec.Mv or rec.Did or rec.Chunk) and sayWhatItDid(rec) then
		return true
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

-- The die's one persistent idle: created once (a second call with the same die / quality / anchor does nothing), anchored on the die's
-- Body part so it moves with the die (drag, lift, merge lowering); the board resync calls it for every standing die.
local idleWait: { [string]: boolean } = {}
local function ensureIdle(k: string, side: number, cell: number, arena, id: string, profile)
	if not (mayHold(k) and Router.isV2(profile) and profile.beats.idle) then
		idle.Remove(k, "noidle")
		return
	end
	local anchor = if world.dieAt then world.dieAt(side, cell) else nil
	if typeof(anchor) ~= "Instance" then
		anchor = nil
	end
	-- A summoned die grows from MIN_DIE_SCALE: an idle anchored now would take a frame offset and attachment positions measured at ~0 size,
	-- and ScaleTo would then multiply them (the effect flies off). Build it once the die is full size; a merge never hits this (the idle
	-- already stands).
	if anchor and anchor.Size.Y < sizeOf(id) * 0.99 then
		if not idleWait[k] then
			idleWait[k] = true
			later(0.1, function()
				idleWait[k] = nil
				local row = seenBoard[side]
				if row and row[cell] == id then
					ensureIdle(k, side, cell, arena, id, profile)
				end
			end)
		end
		return
	end
	local sig = id .. "|" .. (if H().QualityKey then H().QualityKey() else "")
	idle.Create(k, sig, function()
		local ctx = { dieKey = k, cf = frameCf(id, profile, side, cell, arena), dieSize = sizeOf(id) }
		if anchor then
			local rel = world.restAt(side, cell):ToObjectSpace(ctx.cf) -- the die frame in the Body's own frame
			ctx.anchor = anchor
			ctx.anchorLocal = function()
				return rel
			end
			ctx.follow = function()
				return if anchor.Parent then anchor.CFrame * rel else nil
			end
		end
		return play(id, "idle", ctx)
	end, anchor)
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
	local forgeP = if forged and entry.P == 1 then H().Get("XL02") else nil -- the free pip-1 die after a Forge merge
	if forgeP and Router.isV2(forgeP) then -- schema 2 Forge: its spawn = ability[3] (no "free" phase)
		play("XL02", "ability", { cf = topCf(side, cell, arena, id), dieSize = size, abilityIndex = 3 })
	end
	if Router.isV2(profile) then -- schema 2: summon once on spawn (not on the first board sync), idle while it stands
		if fresh then
			play(id, "summon", { dieKey = k, cf = frameCf(id, profile, side, cell, arena), dieSize = size })
			if id == "E07" and mayHold(k) then
				e03Cycle(k, topCf(side, cell, arena, id), size) -- the first fill runs from the summon
			end
		end

		ensureIdle(k, side, cell, arena, id, profile)
		if id == "XL11" and mayHold(k) then -- held interest buff: status start, loop while owned
			local sctx = { cf = topCf(side, cell, arena, id), dieSize = size }
			play(id, "status", merged(sctx, { statusStage = "start" }))
			holdStart(k, "status", function()
				return play(id, "status", merged(sctx, { statusStage = "loop", holdS = 35 }))
			end)
		end
		if id == "XE13" and mayHold(k) then -- timer ring: start on spawn, loop held (restarted after each payout, see marker)
			local sctx = { cf = topCf(side, cell, arena, id), dieSize = size }
			play(id, "status", merged(sctx, { statusStage = "start" }))
			holdStart(k, "mint", function()
				return play(id, "status", merged(sctx, { statusStage = "loop", holdS = 35 }))
			end)
		end
		return
	end
	if forgeP and not Router.isV2(forgeP) then -- a die that appeared with a Forge merge: the free pip-1 die
		play("XL02", "free", { cf = topCf(side, cell, arena, id), dieSize = size })
	end
	if id == "XL08" and fresh then -- schema 1 XL08: the seedling sprouts (schema 2 dice summon above)
		play(id, "summon", { cf = baseCf(side, cell, arena), dieSize = size })
	end
	if not mayHold(k) then
		return
	end
	if id == "XL08" or id == "XL10" then
		holdStart(k, "accent", function()
			return play(id, "accent", { cf = topCf(side, cell, arena, id, 3.9), dieSize = size, holdS = 35 })
		end)
	elseif id == "XL11" then
		holdStart(k, "accent", function()
			return play(id, "accent", { cf = topCf(side, cell, arena, id, 4.3), dieSize = size, holdS = 35 })
		end)
		holdStart(k, "status", function()
			return play(id, "status", { cf = topCf(side, cell, arena, id, -size / 2), dieSize = size, holdS = 35 })
		end)
	elseif id == "XM02" then
		holdStart(k, "rings", function()
			return play(id, "pre", { cf = topCf(side, cell, arena, id, -size / 2), dieSize = size, holdS = 35 })
		end)
	elseif id == "XE13" then
		holdStart(k, "mint", function()
			local period = mintPeriod[k] or profile.periodSeconds(0)
			return runPhase(
				profile.statusPhase(period),
				{ cf = topCf(side, cell, arena, id), dieSize = size, holdS = 35 }
			)
		end)
	end
end

-- L04 Meridian rows are board-derived (no server event): full = every cell of a row holds a die and one is an L04.
-- Becomes full: ability[1] at the die that changed (beam = the row ends), ability[2] on all cells staggered 100 ms; while
-- full ability[3] is held on each die; breaks: held cancelled, ability[4] at the gap. Not on the first sync / a cleared board.
-- boost_shot (ability[5], Bm > 1) is NOT played: the projectile carrier part is internal to Layers, no client handle exists.
local rawBoard, rowFull = {}, {}

local function l03Rows(side: number, board, arena, firstSync: boolean)
	local profile, prev, cols = H().Get("L04"), rawBoard[side], world.cols or 5
	local raw = {}
	for cell = 1, CELLS do
		local entry = board and board[cell]
		raw[cell] = if entry then entry.T else false
	end
	rawBoard[side] = raw
	if profile == nil or not Router.isV2(profile) then
		return
	end
	local function ctxAt(cell: number, extra)
		local id = raw[cell] or "L04"
		return merged({ cf = topCf(side, cell, arena, id), dieSize = sizeOf(id) }, extra)
	end
	for row = 1, CELLS // cols do
		local first = (row - 1) * cols + 1
		local last = first + cols - 1
		local full, hasL03, changed = true, false, nil
		for cell = first, last do
			full = full and raw[cell] ~= false
			hasL03 = hasL03 or raw[cell] == "L04"
			if changed == nil and prev and prev[cell] ~= raw[cell] then
				changed = cell
			end
		end
		full = full and hasL03
		local key = side .. ":" .. row
		local was = rowFull[key] == true
		rowFull[key] = full
		local at = changed or first + cols // 2
		if full and not was and not firstSync then
			play(
				"L04",
				"proc",
				ctxAt(at, { abilityIndex = 1, from = world.dieAt(side, first), to = world.dieAt(side, last) })
			)
			for cell = first, last do
				later((cell - first) * 0.1, function()
					if rowFull[key] then
						play("L04", "proc", ctxAt(cell, { abilityIndex = 2 }))
					end
				end)
			end
		elseif was and not full and board then
			play(
				"L04",
				"proc",
				ctxAt(at, { abilityIndex = 4, from = world.dieAt(side, first), to = world.dieAt(side, last) })
			)
		end
		for cell = first, last do
			local k = keyOf(side, cell)
			if not full then
				holdStop(k, "l03row")
			elseif not (holds[k] and holds[k].l03row) and mayHold(k) then
				holdStart(k, "l03row", function()
					local mid = cell == first + cols // 2
					return play(
						"L04",
						"proc",
						ctxAt(cell, {
							abilityIndex = 3,
							holdS = 35,
							from = if mid then world.dieAt(side, first) else nil,
							to = if mid then world.dieAt(side, last) else nil,
						})
					)
				end)
			end
		end
	end
end

-- XL04 Pillar / XL05 Mosaic / XL06 Pantheon are board-derived too (same structure as l03Rows, own previous snapshot).
-- XL04: column of 3 with an XL04 full -> ability[1] at the completing die (beam = column ends), ability[2] per cell staggered
-- 150 ms, ability[3] held per die; break -> held cancelled, ability[4] at the gap. XL05: 14 -> 15 with an XL05 -> ability[1] at
-- the landed cell, ability[2] per die after dist / 12 st/s, ability[3] held; 15 -> 14 -> held cancelled, ability[4].
-- XL06: distinct die types (cap 5) with an XL06: count_up_n = ability[n], count_down_n = ability[5 + n], set_held = ability[11].
-- NOT played: XL04 boost_shot (no projectile handle), XL05 hit scale / 3 s tint de-dupe (tint lives inside board_on, which only
-- fires per fill), XL06 per-shot gem tint (no hook).
local ascPrev, colFull, mosaicFull, pantheonN = {}, {}, {}, {}

local function ascended(side: number, board, arena, firstSync: boolean)
	local prev = ascPrev[side]
	local raw, cols, filled, has5, kinds, n6, first6 = {}, world.cols or 5, 0, false, {}, 0, nil
	for cell = 1, CELLS do
		local entry = board and board[cell]
		raw[cell] = if entry then entry.T else false
		if raw[cell] then
			filled += 1
			has5 = has5 or raw[cell] == "XL05"
			if kinds[raw[cell]] == nil then
				kinds[raw[cell]] = true
				n6 += 1
			end
			first6 = first6 or (if raw[cell] == "XL06" then cell else nil)
		end
	end
	ascPrev[side] = raw
	local function ctxAt(id: string, cell: number, extra)
		local at = raw[cell] or id
		return merged({ cf = topCf(side, cell, arena, at), dieSize = sizeOf(at) }, extra)
	end
	local function changedIn(cells)
		for _, cell in cells do
			if prev and prev[cell] ~= raw[cell] then
				return cell
			end
		end
		return nil
	end
	local p4, p5, p6 = H().Get("XL04"), H().Get("XL05"), H().Get("XL06")
	if p4 and Router.isV2(p4) then
		for col = 1, cols do
			local cells = {}
			for r = 0, CELLS // cols - 1 do
				table.insert(cells, col + r * cols)
			end
			local full, has4 = true, false
			for _, cell in cells do
				full = full and raw[cell] ~= false
				has4 = has4 or raw[cell] == "XL04"
			end
			full = full and has4
			local key = side .. ":" .. col
			local was = colFull[key] == true
			colFull[key] = full
			local at = changedIn(cells) or cells[2]
			-- Beam ends are Vector3 at the stone-cap height (a die-part to die-part beam would hide inside the dice).
			local function capAt(cell: number)
				return topCf(side, cell, arena, raw[cell] or "XL04", 1.8).Position
			end
			local ends = { from = capAt(cells[#cells]), to = capAt(cells[1]) }
			if full and not was and not firstSync then
				play("XL04", "proc", ctxAt("XL04", at, merged(ends, { abilityIndex = 1 })))
				for i, cell in cells do
					later((#cells - i) * 0.15, function()
						if colFull[key] then
							play("XL04", "proc", ctxAt("XL04", cell, { abilityIndex = 2 }))
						end
					end)
				end
			elseif was and not full and board then
				play("XL04", "proc", ctxAt("XL04", at, merged(ends, { abilityIndex = 4 })))
			end
			for i, cell in cells do
				local k = keyOf(side, cell)
				if not full then
					holdStop(k, "l04col")
				elseif not (holds[k] and holds[k].l04col) and mayHold(k) then
					holdStart(k, "l04col", function()
						local mid = i == 2
						return play(
							"XL04",
							"proc",
							ctxAt("XL04", cell, {
								abilityIndex = 3,
								holdS = 35,
								from = if mid then ends.from else nil,
								to = if mid then ends.to else nil,
							})
						)
					end)
				end
			end
		end
	end
	if p5 and Router.isV2(p5) then
		local full = filled == CELLS and has5
		local was = mosaicFull[side] == true
		mosaicFull[side] = full
		if full ~= was and (full or board) and not (full and firstSync) then
			local at
			for cell = 1, CELLS do
				at = at or (if prev and prev[cell] ~= raw[cell] then cell else nil)
			end
			at = at or 8
			local ax, ay = (at - 1) % cols, (at - 1) // cols
			for cell = 1, CELLS do
				local dist = math.sqrt(((cell - 1) % cols - ax) ^ 2 + ((cell - 1) // cols - ay) ^ 2) * 6 -- shortcut: CELL_SIZE 6
				if full then
					later(dist / 12, function()
						if mosaicFull[side] then
							play("XL05", "proc", ctxAt("XL05", cell, { abilityIndex = 2 }))
						end
					end)
				elseif raw[cell] then
					play("XL05", "proc", ctxAt("XL05", cell, { abilityIndex = 4 }))
				end
			end
			if full then
				play("XL05", "proc", ctxAt("XL05", at, { abilityIndex = 1 }))
			end
		end
		for cell = 1, CELLS do
			local k = keyOf(side, cell)
			if not full then
				holdStop(k, "l05board")
			elseif not (holds[k] and holds[k].l05board) and mayHold(k) then
				holdStart(k, "l05board", function()
					return play("XL05", "proc", ctxAt("XL05", cell, { abilityIndex = 3, holdS = 35 }))
				end)
			end
		end
	end
	if p6 and Router.isV2(p6) then
		local count = if first6 then math.min(n6, 5) else 0
		local was = pantheonN[side] or 0
		pantheonN[side] = count
		local at = first6 or 1
		if count ~= was and not firstSync then
			for step = was + 1, count do
				play("XL06", "proc", ctxAt("XL06", at, { abilityIndex = step }))
			end
			for step = was, count + 1, -1 do
				play("XL06", "proc", ctxAt("XL06", at, { abilityIndex = 5 + step }))
			end
		end
		for cell = 1, CELLS do
			local k = keyOf(side, cell)
			if count < 5 or raw[cell] ~= "XL06" then
				holdStop(k, "l06set")
			elseif not (holds[k] and holds[k].l06set) and mayHold(k) then
				holdStart(k, "l06set", function()
					return play("XL06", "proc", ctxAt("XL06", cell, { abilityIndex = 11, holdS = 35 }))
				end)
			end
		end
	end
end

-- M04 Gajou singularity: no server field; the client counts them on a board. The die that becomes the only one gathers its
-- orbs once (ability[1]); its idle and larger shots carry the rest. Not on the first sync.
local function singularity(side: number, board, arena, firstSync: boolean)
	local profile = H().Get("M04")
	if profile == nil or not Router.isV2(profile) then
		return
	end
	local n, at = 0, nil
	for cell = 1, CELLS do
		local entry = board and board[cell]
		if entry and entry.T == "M04" then
			n += 1
			at = cell
		end
	end
	local lone = if n == 1 then at else nil
	if lone and singAt[side] ~= lone and not firstSync then
		play("M04", "proc", { cf = dieCf("M04", side, lone, arena), dieSize = sizeOf("M04"), abilityIndex = 1 })
	end
	singAt[side] = lone
end

-- XE13 Mint badge: each Mint holds ability[2 + n], n = that seat's Mints on the board (max 3 coin slots); replaced on a count change.
local function mintBadges(side: number, board, arena)
	if not Router.isV2(H().Get("XE13")) then
		return
	end
	local n = 0
	for cell = 1, CELLS do
		local entry = board and board[cell]
		n += if entry and entry.T == "XE13" then 1 else 0
	end
	for cell = 1, CELLS do
		local entry = board and board[cell]
		local k = keyOf(side, cell)
		local index = 2 + math.clamp(mintRank[k] or n, 1, 3) -- the server rank (Mk) once a payout named it, else the count
		if not (entry and entry.T == "XE13") then
			holdStop(k, "e13badge")
			mintRank[k] = nil
		elseif not (holds[k] and holds[k].e13badge and holds[k].e13badge.n == index) and mayHold(k) then
			holdStart(k, "e13badge", function()
				return play("XE13", "proc", {
					cf = topCf(side, cell, arena, "XE13"),
					dieSize = sizeOf("XE13"),
					abilityIndex = index,
					holdS = 35,
				})
			end, index)
		end
	end
end

-- Board snapshot (BoardView): holds follow the dice standing on a board; board nil clears that side.
-- g = { arena, wave?, own?, moved? = cells whose die only stepped there (no summon effect) }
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
				boardAdd(
					k,
					side,
					cell,
					arena,
					id,
					entry,
					forged and seen[cell] == nil,
					seenBoard[side] ~= nil and not (g.moved and g.moved[cell])
				)
			end
		end
		if id and seen[cell] == id then
			local profile = H().Get(id)
			ensureIdle(k, side, cell, arena, id, profile) -- idempotent: a rebuilt anchor or a quality change swaps it, nothing else does
		elseif not id then
			idle.Remove(k, "empty")
		end
		nextSeen[cell] = id
		-- The taps left on a boss lock (server LH), as a number above the die like the World 2 pillar counter.
		HitCounter.Set(
			"lock" .. k,
			if id and entry.LH then topCf(side, cell, arena, id, 1.4) else nil,
			if id then entry.LH else nil,
			require(game:GetService("ReplicatedStorage").Shared.Bosses).Ability.CursedKing.LockHits
		)
		if id == "XL08" and waveUp then -- wave clear: the server grows the die; the pop shows the server's per-wave gain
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
	l03Rows(side, board, arena, seenBoard[side] == nil)
	ascended(side, board, arena, seenBoard[side] == nil)
	singularity(side, board, arena, seenBoard[side] == nil)
	mintBadges(side, board, arena)
	seenBoard[side] = nextSeen
	if g and g.own then
		lastWave = if board then g.wave else nil
		ownSeat = if board then side else nil
	end
	beaconLinks(side, board, arena)
end

local function stepHolds()
	for _, list in holds do
		for _, entry in list do
			if entry.run and entry.refreshAt <= clock then
				-- Release our own old handles before competing for the renewal at capacity.
				stop(entry)
				entry.cancel = entry.run()
				entry.refreshAt = clock + (if entry.cancel then HOLD_REFRESH_S else 2)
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

-- XS02 countdown: the held fill steps once per quarter of the server period (the strike marker sets the next Dm).
local function stepDoom()
	local profile = H().Get("XS02")
	if profile == nil or next(doom) == nil then
		return
	end
	for k, st in doom do
		local period = if st.v2 then 0 else profile.periodSeconds(nil)
		local q = if st.v2 then st.q else profile.quarter(period - (st.dm - H().Now()), period)
		if not st.v2 and q ~= st.q and mayHold(k) then
			st.q = q
			holdStart(k, "doom", function()
				return runPhase(
					profile.statusPhase(q),
					{ cf = topCf(st.side, st.cell, st.arena, "XS02", 1.6), dieSize = sizeOf("XS02"), holdS = 35 }
				)
			end)
		end
	end
end

-- Board merge flourish for the dice whose old cue is in CommonsFx / RareFx / MythicSecretFx. True = played, skip the old one.
function Wiring.Merge(id: string, cf, reduced: boolean, size: number, key: string?, audioPips: number?): boolean
	local profile = H().Get(id)
	if profile == nil or not (MERGE_OWNED[id] or Router.isV2(profile)) then
		return false
	end
	if overhaul(id, profile) and not DiceMoves.TOP_FRAME[id] and typeof(cf) == "CFrame" then
		cf = cf * CFrame.new(0, -size / 2, 0) -- BoardView passes the die top; these profiles are authored on the die centre
	end
	if key then -- the server reset the die's counters: its ring / buff cues start over
		if H().Forget then
			H().Forget(key)
		end
		holdStop(key, "reap")
		holdStop("su:" .. key, "buff")
	end
	local ctx = { dieKey = key, cf = cf, dieSize = size, reducedMotion = reduced }
	local copy = if key then copyFrom[key] else nil
	if id == "E01" and key and copy and clock - copy.at < 1.5 and world.dieAt then -- beam from the copied-from die
		local side, cell = key:match("^(%d+):(%d+)$")
		if side and cell then
			ctx.from, ctx.to =
				world.dieAt(tonumber(side) :: number, copy.cell),
				world.dieAt(tonumber(side) :: number, tonumber(cell) :: number)
		end
	end
	ctx.audioPips = audioPips
	return (H().Play(id, "merge", ctx))
end

-- Seconds until the blow of a move marker lands on screen (0 when it has no effect of its own).
function Wiring.ImpactDelay(rec): number
	local id, move = DiceMoves.parse(rec.Mv)
	local profile = if id and Wiring.Ready() then H().Get(id) else nil
	local steps = if id and move then DiceMoves.steps(id, move) else nil
	return if profile and steps and overhaul(id, profile) then DiceMoves.impact(profile, steps) else 0
end

-- EnemyView timestamps displayed damage on this same render clock. Simulation
-- time can run faster and retire a one-shot enemy before its impact plays.
function Wiring.FlightClock(): number
	return clock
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
	idle.Step(clock)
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
	HitCounter.Clear()
	local h = H()
	if h.ClearBlades then
		h.ClearBlades()
	end
	table.clear(pendingVow)
	if host and host.Forget then
		host.Forget(nil)
	end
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
	table.clear(payTimes)
	idle.RemoveAll("clear")
	for k in holds do
		holdDrop(k)
	end
	for k in sets do
		dropSet(k)
	end
	table.clear(seenBoard)
	table.clear(idleWait)
	table.clear(growth)
	table.clear(mintPeriod)
	table.clear(doom)
	table.clear(forgeAt)
	table.clear(copyFrom)
	table.clear(mintRank)
	table.clear(s01Pre)
	table.clear(rawBoard)
	table.clear(rowFull)
	table.clear(ascPrev)
	table.clear(colFull)
	table.clear(mosaicFull)
	table.clear(pantheonN)
	table.clear(sweepAt)
	table.clear(singAt)
	table.clear(gemShots)
	DiceMovePlayer.clear()
	ownSeat = nil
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
	return { pending = #pending, statuses = marks, holds = held, sets = setCount(), idles = idle.Stats().live }
end

return Wiring
