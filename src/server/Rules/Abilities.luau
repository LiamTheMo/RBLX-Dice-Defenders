-- Die abilities beyond plain damage (docs/DICE_REBALANCE_PROPOSAL.md): status effects on enemies, per-die timers and the
-- merge/summon hooks. Data lives in Config/Dice; Match owns the clock, the enemy list and speed bookkeeping, and hands
-- the few helpers this module needs in through `env`: { damage, refreshSpeed, updateEnemy, pathLength }.
-- Guardrails: slows cap at 60% (bosses 50%), bosses never freeze or rewind, one enemy rewinds at most `maxRewinds`
-- times, and a proc never triggers another proc (chains and pierce only deal damage).
local Dice = require(script.Parent.Parent.Config.Dice)
local Formulas = require(script.Parent.Formulas)

local Abilities = {}

local SLOW_CAP, BOSS_SLOW_CAP = 0.60, 0.50

-- Mirror: on summon or merge the die takes the highest pip count on the board minus `mirror.under` (never fewer than it already has).
-- Returns the cell it copied from (client link effect) or nil when nothing changed.
function Abilities.Copy(board, cell: number, _now: number): number?
	local die = board[cell]
	local own = die and Dice.Types[die.type]
	if not (own and own.mirror) then
		return nil
	end
	local source
	for other, neighbour in board do
		if other ~= cell and neighbour and neighbour.pip - own.mirror.under > die.pip then
			die.pip = neighbour.pip - own.mirror.under
			source = other
		end
	end
	return source
end

-- Enemy status helpers ------------------------------------------------------------

-- shortcut: the strongest slow wins and lasts until the latest end; a weaker slow still running is not restored.
function Abilities.Slow(env, state, enemy, fraction: number, duration: number, now: number)
	local cap = if enemy.kind == "Boss" then BOSS_SLOW_CAP else SLOW_CAP
	local mul = 1 - math.min(fraction, cap)
	if enemy.slowMul == nil or mul < enemy.slowMul then
		enemy.slowMul = mul
		env.refreshSpeed(state, enemy, now)
	end
	enemy.slowUntil = math.max(enemy.slowUntil or 0, now + duration)
end

function Abilities.Freeze(env, state, enemy, duration: number, now: number)
	if enemy.kind == "Boss" or enemy.unstoppable then
		return
	end
	enemy.frozen = true
	enemy.frozenUntil = math.max(enemy.frozenUntil or 0, now + duration)
	env.refreshSpeed(state, enemy, now)
end

-- Pushes an enemy back along the lane by `fraction` of its length (the client re-derives dist from SpawnAt).
local PULL_ICON = 1.5 -- seconds the Pull status icon shows after a pull / rewind
local PULL_IMMUNITY = 3 -- seconds an enemy is safe from another Gravity pull (stops a spawn-portal stun lock)

function Abilities.Rewind(env, state, enemy, fraction: number, now: number)
	if enemy.unstoppable then -- held for too long already (Balance.HoldLimit)
		return
	end
	local dist = math.max(0, enemy.speed * (now - enemy.spawnAt) - fraction * env.pathLength(state))
	enemy.spawnAt = now - dist / enemy.speed
	enemy.dist = dist
	enemy.pullUntil = now + PULL_ICON -- status icon (H record Pl), sent by the updateEnemy below
	env.updateEnemy(state, enemy)
end

-- The one place a DoT is created: the die's Affliction trait (die.tDot, set by Match each step) multiplies every DoT it applies.
local function addDot(enemy, key: string, dps: number, endsAt: number, die)
	enemy.dots = enemy.dots or {}
	enemy.dots[key] = { dps = dps * (1 + (die.tDot or 0)), endsAt = endsAt }
end

-- Per-hit effects --------------------------------------------------------------------

-- Called after a shot damaged `target`. Returns true when a slow was applied (for the shot record).
function Abilities.OnHit(env, state, die, ab, target, now: number): boolean
	if target.hp <= 0 then
		return false
	end
	local slowed = false
	if
		ab.slow
		and ab.slow > 0
		and (ab.slowKinds == nil or ab.slowKinds[target.kind])
		and (ab.slowChance == nil or state.rng:NextNumber() < ab.slowChance)
	then
		Abilities.Slow(env, state, target, ab.slow, ab.slowDuration, now)
		slowed = true
		die.did = if ab.slowChance then "Slow" else nil -- client info: a proc to name (Match: the shot's Did)
	end
	if ab.freezeEvery and die.hits % ab.freezeEvery == 0 then
		die.did = "Freeze"
		Abilities.Freeze(env, state, target, ab.freezeFor, now)
	end
	if ab.poison then
		local key = "p" .. die.id
		local dot = target.dots and target.dots[key]
		local stacks = math.min(ab.poison.maxStacks, (if dot then dot.stacks else 0) + 1)
		addDot(target, key, ab.poison.dps * stacks * Formulas.PipDamage(state, die.pip), now + ab.poison.duration, die)
		target.dots[key].stacks = stacks
		target.dots[key].poison = true
	end
	if ab.burn then
		addDot(target, "burn", ab.burn.dps * Formulas.PipDamage(state, die.pip), now + ab.burn.duration, die)
		target.dots.burn.burn = true
	end
	return slowed
end

-- client info only: the extra enemies a shot hurt (Hi) and what each lost (Ha), shown when the shot lands, and `Did` = the proc's name
-- for the text over the die (client AbilityText).
local function also(env, state, rec, enemy, amount: number, did: string?)
	local before = enemy.hp
	env.damage(state, enemy, amount)
	if rec then
		rec.Hi, rec.Ha = rec.Hi or {}, rec.Ha or {}
		table.insert(rec.Hi, enemy.id)
		table.insert(rec.Ha, math.floor(before - enemy.hp + 0.5))
		rec.Did = rec.Did or did
	end
end

-- Called once per attack after its shots: chain lightning and piercing damage.
function Abilities.OnAttack(env, state, die, ab, first, amount: number, reach, rec)
	local enemies = state.enemies
	if ab.chainEvery and die.hits % ab.chainEvery == 0 then
		local pool = {}
		for _, e in enemies do
			if e ~= first and reach(e) then
				table.insert(pool, e)
			end
		end
		for _ = 1, math.min(ab.chainCount, #pool) do
			local at = state.rng:NextInteger(1, #pool)
			also(env, state, rec, pool[at], math.max(1, math.floor(amount * ab.chainMul)), "Chain")
			if rec and rec.ChainTo == nil then -- client info only: the chained enemy's id; Boosted rides along when the shot is not otherwise flagged
				rec.ChainTo, rec.Boosted = pool[at].id, true
			end
			pool[at] = pool[#pool]
			pool[#pool] = nil
		end
	end
	if ab.cascade then
		local behind = {}
		for _, e in enemies do
			if e ~= first and reach(e) and e.dist <= first.dist then
				table.insert(behind, e)
			end
		end
		table.sort(behind, function(a, b)
			return a.dist > b.dist
		end)
		for i = 2, math.min(#ab.cascade, #behind + 1) do
			also(env, state, rec, behind[i - 1], math.max(1, math.floor(amount * ab.cascade[i])))
			if rec then -- client info only: where the lightning lands (path distance), for the Arc chain beams
				rec.ChainDistances = rec.ChainDistances or {}
				table.insert(rec.ChainDistances, behind[i - 1].dist)
				rec.ChainIds = rec.ChainIds or {} -- same order (front to back)
				table.insert(rec.ChainIds, behind[i - 1].id)
			end
		end
	end
	if ab.pierce then
		local behind = {}
		for _, e in enemies do
			if e ~= first and reach(e) and e.dist <= first.dist then
				table.insert(behind, e)
			end
		end
		table.sort(behind, function(a, b)
			return a.dist > b.dist
		end)
		for i = 1, math.min(ab.pierce, #behind) do
			also(env, state, rec, behind[i], amount)
			if rec then -- client info only: the pierced victims, front to back (XS01 pierce bursts)
				rec.PierceIds = rec.PierceIds or {}
				table.insert(rec.PierceIds, behind[i].id)
			end
		end
	end
end

-- Timers -------------------------------------------------------------------------------

local function due(die, key: string, every: number, now: number): boolean
	die.nextAt = die.nextAt or {}
	local at = die.nextAt[key]
	if at == nil then
		die.nextAt[key] = now + every
		return false
	end
	if now >= at then
		die.nextAt[key] = math.max(at + every, now + 0.001)
		return true
	end
	return false
end

local function lane(state, reach)
	local list = {}
	for _, e in state.enemies do
		if reach(e) then
			table.insert(list, e)
		end
	end
	return list
end

function Abilities.Timers(env, state, die, ab, now: number, reach)
	if ab.detonate and due(die, "detonate", ab.detonate.every, now) then
		local blasted, ignited, hurt = {}, {}, {}
		for _, e in lane(state, reach) do
			local burn = e.dots and e.dots.burn
			if burn then
				also(env, state, hurt, e, math.floor(burn.dps * math.max(0, burn.endsAt - now)))
				e.dots.burn = nil
				table.insert(blasted, e.dist)
			end
		end
		local burn = ab.burn or Dice.Types.E04.burn
		for _, e in lane(state, reach) do
			for _, at in blasted do
				if math.abs(e.dist - at) <= ab.detonate.radius then
					addDot(e, "burn", burn.dps, now + burn.duration, die)
					e.dots.burn.burn = true
					env.updateEnemy(state, e)
					table.insert(ignited, e.id)
					break
				end
			end
		end
		if #blasted > 0 then
			die.detonated = ab.detonate.radius -- client info: the next shot carries Detonated (NewDice/Epics.Amount)
			-- client info: timestamped detonation event for NewDice/Epics.Timers (pos = lead blasted path distance)
			die.blast = {
				t = now,
				radius = ab.detonate.radius,
				pos = math.max(table.unpack(blasted)),
				ids = ignited,
				burnUntil = now + burn.duration,
				hurt = hurt,
			}
		end
	end
	if ab.pull and due(die, "pull", ab.pull.every, now) then
		local normal = {}
		die.pulled = {} -- client info: ids pulled / slowed, announced by a marker record (NewDice/Epics.Timers)
		for _, e in lane(state, reach) do
			if e.kind == "Boss" then
				Abilities.Slow(env, state, e, ab.pull.bossSlow, ab.pull.bossSlowFor, now)
				env.updateEnemy(state, e)
				table.insert(die.pulled, e.id)
			elseif (e.pullImmuneUntil or 0) <= now then -- a pulled enemy cannot be pulled again for PULL_IMMUNITY
				table.insert(normal, e)
			end
		end
		table.sort(normal, function(a, b)
			return a.dist > b.dist
		end)
		for i = 1, math.min(ab.pull.count, #normal) do
			Abilities.Rewind(env, state, normal[i], ab.pull.back, now)
			normal[i].pullImmuneUntil = now + PULL_IMMUNITY
			table.insert(die.pulled, normal[i].id)
		end
	end
	if ab.rift and due(die, "rift", ab.rift.every, now) then
		local list = lane(state, reach)
		local lead
		for _, e in list do
			if e.kind ~= "Boss" and (lead == nil or e.dist > lead.dist) then
				lead = e
			end
		end
		lead = lead or list[1]
		if lead then
			die.rifts = (die.rifts or 0) + 1
			-- client info: rift event for NewDice/Legendaries.Timers; S = {id, slow fraction, statusMs, ...}, Rw = rewound ids
			local fx = { t = now, radius = ab.rift.radius, pos = lead.dist, S = {}, Rw = {}, Sl = {} }
			die.riftFx = fx
			local rewind = die.rifts % ab.rift.rewindEvery == 0
			for _, e in list do
				if math.abs(e.dist - lead.dist) <= ab.rift.radius then
					Abilities.Slow(
						env,
						state,
						e,
						if e.kind == "Boss" then ab.rift.bossSlow else ab.rift.slow,
						ab.rift.duration,
						now
					)
					env.updateEnemy(state, e)
					table.insert(fx.S, e.id)
					table.insert(fx.S, 1 - e.slowMul)
					table.insert(fx.S, math.floor((e.slowUntil - now) * 1000 + 0.5))
					table.insert(fx.Sl, { id = e.id, slowFraction = 1 - e.slowMul, statusMs = fx.S[#fx.S] })
					if rewind and e.kind ~= "Boss" and (e.rewinds or 0) < ab.rift.maxRewinds then
						e.rewinds = (e.rewinds or 0) + 1
						Abilities.Rewind(env, state, e, ab.rift.rewind, now)
						table.insert(fx.Rw, e.id)
					end
				end
			end
		end
	end
	if ab.wyrmfire and due(die, "wyrmfire", ab.wyrmfire.every, now) then
		-- client info: trigger block for NewDice/MythicSecret.Timers (Pct = the normal-enemy share)
		-- Nx = the next trigger stamp, Ids = the burning enemies (at most 12); every burn ends at T + Dur
		local fx = { T = now, Dur = ab.wyrmfire.duration, Pct = ab.wyrmfire.pct, Every = ab.wyrmfire.every, Ids = {} }
		die.wyrmFx = fx
		fx.Nx = die.nextAt.wyrmfire
		for _, e in lane(state, reach) do
			local pct = if e.kind == "Boss" then ab.wyrmfire.bossPct else ab.wyrmfire.pct
			addDot(e, "w" .. die.id, pct * e.maxHp * (e.pctMul or 1), now + ab.wyrmfire.duration, die)
			e.dots["w" .. die.id].burn = true
			env.updateEnemy(state, e)
			if #fx.Ids < 12 then
				table.insert(fx.Ids, e.id)
			end
		end
	end
end

-- Damage over time -----------------------------------------------------------------------

-- Applies every DoT for `dt` seconds (whole HP only; the fraction is carried) and drops the ended ones.
function Abilities.Tick(env, state, now: number, dt: number)
	for _, e in state.enemies do
		local dots = e.dots
		if dots and e.hp > 0 then
			local total = 0
			for key, dot in dots do
				total += dot.dps * dt
				if now >= dot.endsAt then
					dots[key] = nil
				end
			end
			total += e.dotCarry or 0
			local whole = math.floor(total)
			e.dotCarry = total - whole
			if whole > 0 then
				env.damage(state, e, whole)
			end
			if next(dots) == nil then
				e.dots = nil
			end
		end
	end
end

-- A poisoned enemy died: its poison stacks jump to the nearest living enemy on the same lane.
-- Returns the receiver and the stacks moved (client info only), nil when nothing moved.
function Abilities.SpreadPoison(dead, alive: { any }, now: number): (any?, number?)
	local best, gap
	for _, e in alive do
		if e.hp > 0 and e.seat == dead.seat and e.road == dead.road then
			local d = math.abs(e.dist - dead.dist)
			if gap == nil or d < gap then
				best, gap = e, d
			end
		end
	end
	local moved
	if best then
		for key, dot in dead.dots do
			if dot.poison and now < dot.endsAt then
				best.dots = best.dots or {}
				best.dots[key] = { dps = dot.dps, endsAt = dot.endsAt, stacks = dot.stacks, poison = true }
				moved = dot.stacks
			end
		end
	end
	if moved then
		return best, moved
	end
	return nil, nil
end

require(script.Parent.NewDice).Attach(Abilities) -- new dice rule groups (Rules/NewDice)

return Abilities
