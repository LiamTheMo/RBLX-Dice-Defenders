local Dice = require(script.Parent.Parent.Parent.Config.Dice)
local Formulas = require(script.Parent.Parent.Formulas)

local Registry = require(script.Parent.TimerRegistry)
-- XM02 Eclipse (Mythic) and XS02 Doomsday (Secret) rules. Hooks are documented in Rules/NewDice. All state lives on the die
-- (eclT0/eclOn/eclOff/eclBonus/eclBoss, doomAt) or on the enemy (doomT/doomN), so selling or merging a die ends its effect.
--
-- Eclipse: cycle = telegraph 0.4 s (no bonus) + window 5.0 s + fade 0.5 s (visual) + cooldown, 15 s start to start at the
-- default. The first cycle starts `every` s after the summon. While any Eclipse window is open, shots deal x(1+bonus) to
-- enemies (bosses x(1+bossBonus)); windows of several Eclipses never stack: union, strongest bonus wins. Only shot damage
-- is boosted (Amount), never DoTs or percent-of-hp hits such as Doomsday.
-- Doomsday: fixed period from the summon, strike at t0+every: every reachable enemy loses `pct` of its CURRENT hp (bosses
-- `bossPct`), at least 1 hp and never the last hp (it cannot kill); at most 3 chunks per enemy per second across dice.
--
-- Compact client fields, on F records. Marker records (Damage = 0, Id = 0, Type = die id, Cell/Seat of the die) are
-- emitted at the cycle start / countdown start / strike and carry:
--   Ec0, EcOn, EcOff   Eclipse: telegraph start, window start, window end (server clock)
--   Dm, Ds             Doomsday: next strike time (telegraph = Dm - 1, countdown starts one period earlier);
--                      Ds = victims hit, Dv = their ids (<= 12), present only on the strike marker
-- Boosted shots also carry Ecl = true and Eb = the bonus fraction applied. Doomsday markers also carry Dp / Dpb (pct, bossPct);
-- XS01 Wyvern marker { Wf = { T, Dur, Pct, Every, Nx, Ids }, Wf0 } at each Wyrmfire trigger (Nx = Wf0 = the next trigger, Ids = burning enemies).

local TELEGRAPH = 0.4
local CHUNKS_PER_SECOND = 3

local MythicSecret = {}

-- Prism contract (XL10): Prism owns the 10 s gap (it stamps die.nextAt.relayAt and refuses before calling); this only
-- restarts the clock so Timers starts a fresh cycle on its next check and waits a full `every` again.
Registry.eclipse = function(die, ab, now: number): boolean
	if not ab.eclipse or die.eclNext == nil then
		return false -- not an Eclipse, or its first cycle has not been armed yet
	end
	die.eclNext = now
	return true
end

local function locate(state, die): (number, number)
	for cell, d in state.board do
		if d == die then
			return cell, 1
		end
	end
	if state.partner then
		for cell, d in state.partner.board do
			if d == die then
				return cell, 2
			end
		end
	end
	return 0, 1
end

local function marker(state, die, fields)
	local cell, seat = locate(state, die)
	local rec = {
		Cell = cell,
		Seat = seat,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = 0,
		Type = die.type,
		Damage = 0,
	}
	for key, value in fields do
		rec[key] = value
	end
	table.insert(state.out.F, rec)
end

function MythicSecret.Timers(env, state, die, ab, now: number, reach)
	local wf = die.wyrmFx
	if wf then
		die.wyrmFx = nil
		marker(state, die, { Wf = wf, Wf0 = wf.Nx }) -- Wf0 = the next trigger (telegraph lead)
	end
	local e = ab.eclipse
	if e then
		local start = die.eclNext
		if start == nil then
			die.eclNext = now + e.every
		elseif now >= start then
			die.eclNext = math.max(start + e.every, now + 0.001)
			die.eclOn, die.eclOff = now + TELEGRAPH, now + TELEGRAPH + e.duration
			die.eclBonus, die.eclBoss = e.bonus, e.bossBonus
			marker(state, die, { Ec0 = now, EcOn = die.eclOn, EcOff = die.eclOff })
		end
	end
end

-- Doomsday: every `every`-th attack of the die (die.hits, reset on summon/merge) drains every reachable enemy.
function MythicSecret.OnAttack(env, state, die, ab, _first, amount, reach, _rec)
	local d = ab.doom
	if not d or die.hits % d.every ~= 0 then
		return
	end
	local now = state.lastNow
	local hit = 0
	local victims = {} -- Dv: the drained enemies' ids, at most 12
	for _, enemy in state.enemies do
		if reach(enemy) then
			if enemy.doomT == nil or now - enemy.doomT >= 1 then
				enemy.doomT, enemy.doomN = now, 0
			end
			local chunk = math.max(1, math.floor(enemy.hp * (if enemy.kind == "Boss" then d.bossPct else d.pct) + 1e-9))
			if d.cap and amount > 0 then
				chunk = math.min(chunk, math.max(1, math.floor(d.cap * amount))) -- at most cap x the hit that carried it
			end
			chunk = math.min(chunk, math.ceil(enemy.hp) - 1) -- never the last hp
			if chunk > 0 and enemy.doomN < CHUNKS_PER_SECOND then
				enemy.doomN += 1
				env.damage(state, enemy, chunk)
				hit += 1
				if #victims < 12 then
					table.insert(victims, enemy.id)
				end
			end
		end
	end
	marker(state, die, { Dm = now, Ds = hit, Dv = victims, Dp = d.pct, Dpb = d.bossPct })
end

-- Astral's Singularity: a lone Astral attacks (1 + speed)x as fast (damage lives in Formulas.HitDamage).
function MythicSecret.Speed(die, _now, seat, _cell): number
	local s = Dice.Types[die.type].singularity
	if s and seat and Formulas.HasSingularity(seat.board) then
		return s.speed
	end
	return 0
end

function MythicSecret.Amount(_env, state, _die, _ab, target, amount: number, extra)
	local now = state.lastNow
	local boards = if state.mode == "Duel"
		then { if target.seat == 2 then state.partner.board else state.board }
		else { state.board, if state.partner then state.partner.board else nil }
	local bonus = 0
	for _, board in boards do
		for _, die in board do
			if die and Dice.Types[die.type].eclipse and die.eclOn and now >= die.eclOn and now < die.eclOff then
				bonus = math.max(bonus, if target.kind == "Boss" then die.eclBoss else die.eclBonus)
			end
		end
	end
	if bonus > 0 then
		extra.Ecl, extra.Eb = true, bonus
		return math.max(1, math.floor(amount * (1 + bonus) + 1e-9))
	end
	return amount
end
return MythicSecret
