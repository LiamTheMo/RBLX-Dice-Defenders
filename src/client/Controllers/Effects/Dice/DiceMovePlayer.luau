--!nonstrict
-- Plays the ability beats of one moveset move marker (`rec.Mv`, Id = 0 record) for the overhaul dice. Geometry and
-- bookkeeping come from DiceWiring through `env` (so the headless spec drives it with fakes); the table of which beat plays
-- where is DiceMoves. Nothing here creates an Instance.
--   env.play(id, phase, ctx) -> cancel?        env.later(seconds, fn, part?)      env.clock() -> seconds
--   env.world                                  accessors of DiceWiring (enemy, atPart, ground, lookAt, dieAt, lane)
--   env.dieCf(id, side, cell, arena) -> cf     env.size(id) -> studs              env.key(side, cell) -> "side:cell"
--   env.holdAttach(k, name, cancel)            env.setStatus(part, key, cancel, endsAt)
--   env.ornament(kind, side, cell, arg?)       "Cast" | "Glow" (arg = level)      (absent in specs)
--   env.blades(rec, move)                      S04 oath blade meter + pulses      (absent in specs)
--   env.feel(name)                             ultimate camera accent (Shake / HitStop)  (absent in specs)

local DiceMoves = require(script.Parent.DiceMoves)
local W1PipTier = require(script.Parent.W1PipTier)

local DiceMovePlayer = {}

local DEDUPE_S = 0.05 -- the same marker twice in one frame (a duplicated record) plays once
local lastMv = {} -- "side:cell:Mv" -> clock

function DiceMovePlayer.clear()
	table.clear(lastMv)
end

local function live(env, enemyId)
	local e = enemyId and env.world.enemy and env.world.enemy(enemyId)
	if e and e.part and e.part.Parent then
		return e
	end
	return nil
end

local function merge(a, b)
	local out = table.clone(a)
	for k, v in b do
		out[k] = v
	end
	return out
end

-- The marker's enemies: target first, then rec.Ids (no duplicates), at most `max`.
local function victims(env, rec, max)
	local out, seen = {}, {}
	local list = {}
	if rec.Tg then
		table.insert(list, rec.Tg)
	end
	for _, enemyId in rec.Ids or {} do
		table.insert(list, enemyId)
	end
	for _, enemyId in list do
		local e = not seen[enemyId] and live(env, enemyId)
		if e then
			seen[enemyId] = true
			table.insert(out, e)
			if #out >= max then
				break
			end
		end
	end
	return out
end

-- Runs the steps of `moveId` for the marker. Returns true when the die is an overhaul die with a table for the move.
function DiceMovePlayer.run(env, rec, id, moveId): boolean
	local steps = DiceMoves.steps(id, moveId)
	if steps == nil or rec.Cell == nil then
		return false
	end
	local side, arena, cell = rec.Seat or 1, rec.Arena or rec.PlayerCount, rec.Cell
	local k = env.key(side, cell)
	local now = env.clock()
	local stamp = k .. ":" .. rec.Mv
	if lastMv[stamp] and now - lastMv[stamp] < DEDUPE_S then
		return true
	end
	lastMv[stamp] = now
	local size = env.size(id)
	local dieCf = env.dieCf(id, side, cell, arena)
	local base = { dieSize = size, pips = W1PipTier.pips(rec.Pp), tier = W1PipTier.tierOf(rec.Pp) } -- marker Pp: the caster's pip count
	if env.ornament then
		env.ornament("Cast", side, cell)
	end
	if env.blades then
		env.blades(rec, moveId)
	end
	local target = live(env, rec.Tg) or live(env, rec.Ids and rec.Ids[1])
	local others = victims(env, rec, 12)

	local function startLoop(step, ctx, idx, key, part)
		local cancel = env.play(id, "ability", merge(ctx, { abilityIndex = idx, holdS = step.loop }))
		if part then
			env.setStatus(part, key, cancel, now + step.loop) -- CancelEnemy / Clear stop it with the enemy
		else
			env.holdAttach(k, key, cancel) -- the die leaving the board stops it (holdDrop)
		end
	end

	local function play(step, ctx, part, kind)
		local idx = DiceMoves.index(step, kind)
		local key = "mv" .. step.idx
		if step.loop then
			startLoop(step, ctx, idx, key .. ":" .. id, part)
		else
			env.play(id, "ability", merge(ctx, { abilityIndex = idx }))
		end
	end

	local function perEnemy(step, e, i)
		local ctx = merge(base, {
			dieKey = k .. "#" .. i,
			cf = env.world.atPart(e.part),
			enemy = e.part,
		})
		if step.from == "tgt" and target and target.part ~= e.part then
			ctx.from, ctx.to = target.part, e.part
		end
		play(step, ctx, e.part, e.kind)
	end

	local function execute(step)
		local at = step.at
		if at == "die" then
			play(step, merge(base, { dieKey = k, cf = dieCf }), nil, if target then target.kind else nil)
		elseif at == "tgt" or at == "tgtc" or at == "tgtonly" then
			local tg = if at == "tgtonly" then live(env, rec.Tg) else target
			if tg then
				local ctx = merge(base, { dieKey = k, cf = env.world.atPart(tg.part), enemy = tg.part })
				if step.from == "tgt" then
					local second = others[2]
					ctx.from, ctx.to = tg.part, if second then second.part else tg.part
				end
				play(step, ctx, tg.part, tg.kind)
			elseif at == "tgtc" and env.world.lane then
				local lane = env.world.lane(side, arena)
				if lane then
					play(step, merge(base, { dieKey = k, cf = lane.centre }))
				end
			end
		elseif at == "ground" then
			if target then
				play(
					step,
					merge(base, { dieKey = k, cf = env.world.ground(target.part), enemy = target.part }),
					target.part,
					target.kind
				)
			end
		elseif at == "each" then
			for n, e in others do
				if n > DiceMoves.EACH_MAX then
					break
				end
				local delay = (n - 1) * DiceMoves.EACH_GAP_MS / 1000
				if delay > 0 then
					env.later(delay, function()
						perEnemy(step, e, n)
					end, e.part)
				else
					perEnemy(step, e, n)
				end
			end
		elseif at == "second" then
			local e = others[2] or others[1]
			if e then
				perEnemy(step, e, 2)
			end
		elseif at == "lane" then
			local dieAnchor = env.world.dieAt and env.world.dieAt(side, cell)
			local cf = dieCf
			if dieAnchor and target and env.world.lookAt then
				cf = env.world.lookAt(dieAnchor, target.part)
			end
			play(step, merge(base, { dieKey = k, cf = cf, enemy = if target then target.part else nil }))
		elseif at == "centre" then
			local lane = env.world.lane and env.world.lane(side, arena)
			if lane then
				play(step, merge(base, { dieKey = k, cf = lane.centre }))
			end
		end
		if step.feel and env.feel then
			env.feel(step.feel)
		end
		if step.glow and env.ornament then
			env.ornament("Glow", side, cell, 1)
			env.later(step.glow, function()
				env.ornament("Glow", side, cell, 0)
			end)
		end
	end

	for _, step in steps do
		if (step.ms or 0) > 0 then
			env.later(step.ms / 1000, function()
				execute(step)
			end, nil)
		else
			execute(step)
		end
	end
	return true
end

-- Frees the per-victim throttle slots of a board die (DiceWiring.dropKey).
function DiceMovePlayer.forget(forget, k: string)
	for i = 1, DiceMoves.EACH_MAX do
		forget(k .. "#" .. i)
	end
end

return DiceMovePlayer
