--!nonstrict
-- Plays the ability beats of one moveset move marker (`rec.Mv`, Id = 0 record) for the overhaul dice. Geometry and
-- bookkeeping come from DiceWiring through `env` (so the headless spec drives it with fakes); the table of which beat plays
-- where is DiceMoves. Nothing here creates an Instance.
--   env.play(id, phase, ctx) -> cancel?        env.later(seconds, fn, part?)      env.clock() -> seconds
--   env.world                                  accessors of DiceWiring (enemy, atPart, ground, lookAt, apart, dieAt, lane)
--   env.dieCf(id, side, cell, arena) -> cf     env.size(id) -> studs              env.key(side, cell) -> "side:cell"
--   env.holdAttach(k, name, cancel)            env.setStatus(part, key, cancel, endsAt)
--   env.ornament(kind, side, cell, arg?)       "Cast" | "Glow" (arg = level)      (absent in specs)
--   env.blades(rec, move)                      S04 oath blade meter + pulses      (absent in specs)
--   env.impact(id, move) -> seconds            when the blow lands (DiceMoves.impact)             (absent in specs: 0)
--   env.feel(name)                             ultimate camera accent (Shake / HitStop)  (absent in specs)

local DiceMoves = require(script.Parent.DiceMoves)
local W1PipTier = require(script.Parent.W1PipTier)

local DiceMovePlayer = {}

local DEDUPE_S = 0.05 -- the same marker twice in one frame (a duplicated record) plays once
local lastMv = {} -- "side:cell:Mv" -> clock
local activeZones = {} -- server zone ID -> idempotent visual cancellation

function DiceMovePlayer.stopZone(id): boolean
	local cancel = activeZones[id]
	if cancel then
		cancel()
		return true
	end
	return false
end

function DiceMovePlayer.clear()
	for _, cancel in activeZones do
		cancel()
	end
	table.clear(activeZones)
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
local function victims(env, rec, max, victimsOnly, ids)
	local out, seen = {}, {}
	local function add(enemyId)
		if seen[enemyId] then
			return
		end
		seen[enemyId] = true
		local e = live(env, enemyId)
		if e then
			table.insert(out, e)
		end
	end
	if rec.Tg and not victimsOnly then
		add(rec.Tg)
	end
	for _, enemyId in ids or rec.Ids or {} do
		if #out >= max then
			break
		end
		add(enemyId)
	end
	return out
end

local CROWD = 14 -- studs: enemies this close share one big effect
local MARKS, MARKS_LOW = 6, 2

-- `cf` turned so that its X runs along the row these parts stand in, from the viewer's left to the right (down the screen on a road that leads there).
local function alongRow(cf, parts)
	local row = Vector3.xAxis
	local widest = 1
	for i, a in parts do
		for j = i + 1, #parts do
			local d = (parts[j].Position - a.Position) * Vector3.new(1, 0, 1)
			if d.Magnitude > widest then
				row, widest = d.Unit, d.Magnitude
			end
		end
	end
	if row.X + row.Z * 0.3 < 0 then
		row = -row
	end
	return CFrame.lookAlong(cf.Position, Vector3.yAxis:Cross(row))
end

-- Where most of the enemies stand (ground CFrame): the big effect of a move that hits the lane lands on them, not on the boards.
local function crowdCf(env, enemies)
	local best
	if not env.world.centroid then
		return nil
	end
	for _, e in enemies do
		local near = {}
		for _, other in enemies do
			if (other.part.Position - e.part.Position).Magnitude <= CROWD then
				table.insert(near, other.part)
			end
		end
		if best == nil or #near > #best then
			best = near
		end
	end
	return if best then env.world.centroid(best) else nil, best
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
	if lastMv[stamp] and now - lastMv[stamp] < (DiceMoves.REPEAT_GAP[rec.Mv] or DEDUPE_S) then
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
	local target = live(env, rec.Tg)
		or live(env, rec.Ids and rec.Ids[1])
		or live(env, rec.VisualIds and rec.VisualIds[1])
	local others = victims(env, rec, 12)
	local hurt = victims(env, rec, DiceMoves.EACH_MAX * 4, true, rec.Hi or {})
	local crowd, row -- one place for all beats of this cast, and the enemies that stand there
	local marked = {} -- enemies a beat plays on; the other damaged ones get the die's own hit
	-- Damage may remove a recipient before a staged one-shot lands. Capture only actual
	-- recipients now, and use their live parts whenever they still exist.
	local victimSnapshots, eachSnapshots, visualSnapshots, targetSnapshot
	local function snapshot(e)
		return {
			enemy = e,
			cf = env.world.atPart(e.part),
			groundCf = if env.world.ground then env.world.ground(e.part) else nil,
		}
	end
	local function snapshots(recipients)
		local out = {}
		for _, e in recipients do
			table.insert(out, snapshot(e))
		end
		return out
	end
	for _, step in steps do
		if not step.loop then
			if step.at == "victims" and not victimSnapshots then
				victimSnapshots = snapshots(victims(env, rec, DiceMoves.EACH_HARD_MAX, true))
			elseif step.at == "each" and not eachSnapshots then
				eachSnapshots = snapshots(others)
			elseif step.at == "visual" and not visualSnapshots then
				visualSnapshots = snapshots(victims(env, rec, DiceMoves.EACH_HARD_MAX, true, rec.VisualIds or {}))
			elseif
				target
				and (step.at == "tgt" or step.at == "tgtc" or step.at == "ground")
				and step.ms
				and not targetSnapshot
			then
				targetSnapshot = snapshot(target)
			end
		end
	end

	local function startLoop(step, ctx, idx, key, part)
		local holdS = ctx.holdS or step.loop
		local cancel = env.play(id, "ability", merge(ctx, { abilityIndex = idx, holdS = holdS }))
		if ctx.zoneId then
			local zoneId = ctx.zoneId
			local zoneKey = "zone:" .. zoneId
			DiceMovePlayer.stopZone(zoneId)
			local stop
			stop = function()
				if activeZones[zoneId] ~= stop then
					return
				end
				activeZones[zoneId] = nil
				if cancel then
					cancel()
				end
				if env.holdDetach then
					env.holdDetach(k, zoneKey)
				end
			end
			activeZones[zoneId] = stop
			env.holdAttach(k, zoneKey, stop)
			env.later(holdS + 0.5, stop)
			return
		end
		if part then
			env.setStatus(part, key, cancel, now + holdS) -- CancelEnemy / Clear stop it with the enemy
		else
			env.holdAttach(k, key, cancel) -- the die leaving the board stops it (holdDrop)
		end
	end

	local function play(step, ctx, part, kind, n)
		ctx.moveId = moveId
		ctx.markerDelayMs = step.ms or 0
		ctx.castOrigin = step.at == "die"
		local idx = DiceMoves.index(step, kind, n)
		local key = "mv" .. step.idx
		if step.loop then
			startLoop(step, ctx, idx, key .. ":" .. id, part)
		else
			env.play(id, "ability", merge(ctx, { abilityIndex = idx }))
		end
	end

	local function fromDie(i)
		local source = if env.world.dieAt then env.world.dieAt(side, cell) else nil
		if typeof(source) == "Instance" and source:IsA("BasePart") and source.Parent then
			-- Match the basic shot origin. Multi-muzzle dice alternate their baked tips.
			local offset = if env.muzzle then env.muzzle(id, i) else nil
			if offset then
				return source.CFrame:PointToWorldSpace(Vector3.new(offset[1], offset[2], offset[3]) * (size / 4))
			end
			return source
		end
		-- A merge or board refresh can remove the caster before a staged bolt.
		return dieCf and dieCf.Position
	end

	local function perEnemy(step, e, i, previous, sample, priorSample)
		marked[e] = true
		local part = if e.part.Parent then e.part else nil
		if not part and (not sample or step.loop) then
			return
		end
		local endpoint = part or sample.cf.Position
		local prior = if previous and previous.part.Parent
			then previous.part
			elseif priorSample then priorSample.cf.Position
			else nil
		local ctx = merge(base, {
			dieKey = k .. "#" .. i,
			cf = if part then env.world.atPart(part) else sample.cf,
			groundCf = if not part then sample.groundCf elseif env.world.ground then env.world.ground(part) else nil,
			enemy = part,
		})
		if step.from == "die" then
			ctx.from, ctx.to = fromDie(i), endpoint
		elseif step.from == "trigger" then
			local trigger = live(env, rec.Tg)
			if trigger and trigger.part ~= e.part then
				ctx.from, ctx.to = trigger.part, endpoint
			end
		elseif step.from == "tgt" and target and target.part.Parent and target.part ~= e.part then
			ctx.from, ctx.to = target.part, endpoint
		elseif
			step.from == "origin"
			and type(rec.FxFrom) == "table"
			and type(rec.FxFrom.At) == "number"
			and env.world.zoneCf
		then
			local origin = env.world.zoneCf(rec.FxFrom.Seat or side, arena, rec.FxFrom.At)
			ctx.from, ctx.to = origin.Position + Vector3.yAxis * 2, endpoint
		elseif step.from == "chain" then
			ctx.from, ctx.to = prior or fromDie(i), endpoint
		elseif step.from == "prior" and prior then
			ctx.from, ctx.to = prior, endpoint
		end
		play(step, ctx, part, e.kind, i)
	end

	local function snapshotHit(step, sample, i, previous)
		perEnemy(step, sample.enemy, i, previous and previous.enemy, sample, previous)
	end

	local function execute(step)
		local at = step.at
		if at == "die" then
			local floor = if env.world.cellCf then env.world.cellCf(side, cell, arena, 0) else nil
			play(
				step,
				merge(base, { dieKey = k, cf = dieCf, groundCf = floor }),
				nil,
				rec.Tk or (if target then target.kind else nil)
			)
		elseif at == "tgt" or at == "tgtc" or at == "tgtonly" then
			local tg = if at == "tgtonly" then live(env, rec.Tg) else target
			if tg then
				marked[tg] = true
			end
			if tg and tg.part.Parent then
				local ctx = merge(base, {
					dieKey = k,
					cf = env.world.atPart(tg.part),
					groundCf = if env.world.ground then env.world.ground(tg.part) else nil,
					enemy = tg.part,
				})
				if step.from == "die" then
					ctx.from, ctx.to = fromDie(1), tg.part
				elseif step.from == "tgt" then
					local second = others[2]
					ctx.from, ctx.to = tg.part, if second then second.part else tg.part
				end
				play(step, ctx, tg.part, tg.kind)
			elseif tg and targetSnapshot and not step.loop then
				play(
					step,
					merge(base, { dieKey = k, cf = targetSnapshot.cf, groundCf = targetSnapshot.groundCf }),
					nil,
					tg.kind
				)
			elseif at == "tgtc" and env.world.lane then
				local lane = env.world.lane(side, arena)
				if lane then
					play(step, merge(base, { dieKey = k, cf = lane.centre }))
				end
			end
		elseif at == "ground" then
			if target then
				marked[target] = true
			end
			if target and target.part.Parent then
				play(
					step,
					merge(base, { dieKey = k, cf = env.world.ground(target.part), enemy = target.part }),
					target.part,
					target.kind
				)
			elseif targetSnapshot and not step.loop then
				play(step, merge(base, { dieKey = k, cf = targetSnapshot.groundCf }), nil, target.kind)
			end
		elseif at == "each" or at == "victims" or at == "visual" then
			local cap = DiceMoves.EACH_MAX
			if step.max and not (env.low and env.low()) then
				cap = math.clamp(math.floor(step.max), 1, DiceMoves.EACH_HARD_MAX)
			end
			local samples = if step.loop
				then nil
				elseif at == "victims" then victimSnapshots
				elseif at == "each" then eachSnapshots
				else visualSnapshots
			if samples then
				for n, sample in samples do
					if n > cap then
						break
					end
					local delay = (n - 1) * DiceMoves.EACH_GAP_MS / 1000
					if delay > 0 then
						env.later(delay, function()
							snapshotHit(step, sample, n, samples[n - 1])
						end)
					else
						snapshotHit(step, sample, n, samples[n - 1])
					end
				end
			else
				local recipients = if at == "visual"
					then victims(env, rec, cap, true, rec.VisualIds or {})
					elseif at == "victims" then victims(env, rec, cap, true)
					else others
				for n, e in recipients do
					if n > cap then
						break
					end
					local delay = (n - 1) * DiceMoves.EACH_GAP_MS / 1000
					if delay > 0 then
						env.later(delay, function()
							perEnemy(step, e, n, recipients[n - 1])
						end, e.part)
					else
						perEnemy(step, e, n, recipients[n - 1])
					end
				end
			end
		elseif at == "cells" then
			-- Mender's stitch can land on the other player's board.
			local recipientSide = rec.ClSeat or side
			local cells = if step.cells == "Sw"
				then (if type(rec.Sw) == "table" then { rec.Sw.A, rec.Sw.B } else {})
				else rec.Cl
			local seen, n = {}, 0
			for _, recipient in if type(cells) == "table" then cells else {} do
				if n >= DiceMoves.EACH_MAX then
					break
				end
				if
					type(recipient) == "number"
					and recipient % 1 == 0
					and recipient >= 1
					and recipient <= 15
					and not seen[recipient]
					and env.world.cellCf
				then
					seen[recipient] = true
					n += 1
					play(
						step,
						merge(base, {
							dieKey = k .. "#" .. n,
							cf = env.world.cellCf(recipientSide, recipient, arena, size / 2),
							groundCf = env.world.cellCf(recipientSide, recipient, arena, 0),
						})
					)
				end
			end
			-- Stitch still grants haste when every recipient is capped or locked.
			if n == 0 and id == "C19" and moveId == "stitch" then
				play(step, merge(base, { dieKey = k, cf = dieCf }))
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
			local floor = if env.world.cellCf then env.world.cellCf(side, cell, arena, 0) else nil
			if typeof(floor) == "CFrame" and typeof(cf) == "CFrame" then
				local forward = cf.LookVector * Vector3.new(1, 0, 1)
				if forward.Magnitude > 0.001 then
					floor = CFrame.lookAt(floor.Position, floor.Position + forward)
				end
			end
			play(
				step,
				merge(base, {
					dieKey = k,
					cf = cf,
					groundCf = floor,
					enemy = if target then target.part else nil,
					reach = if dieAnchor
							and target
							and env.world.apart
						then env.world.apart(dieAnchor, target.part)
						else nil,
				})
			)
		elseif at == "finishes" and env.world.zoneCf and type(rec.ExecAt) == "table" then
			for i, point in ipairs(rec.ExecAt) do
				if i > DiceMoves.EACH_MAX then
					break
				end
				if type(point) == "table" and type(point.At) == "number" and math.abs(point.At) < math.huge then
					local seat = if point.Seat == 1 or point.Seat == 2 then point.Seat else side
					local cf = env.world.zoneCf(seat, arena, point.At)
					play(step, merge(base, { dieKey = k .. "#" .. i, cf = cf, groundCf = cf }))
				end
			end
		elseif at == "zone" then
			local zone = rec.Zn
			if
				type(zone) == "table"
				and not zone.End
				and type(zone.At) == "number"
				and zone.At == zone.At
				and math.abs(zone.At) < math.huge
				and type(zone.Radius) == "number"
				and zone.Radius > 0
				and zone.Radius <= 30
				and env.world.zoneCf
			then
				local mult = if env.mult then env.mult() else 1
				if type(mult) ~= "number" or mult <= 0 or mult ~= mult or mult == math.huge then
					mult = 1
				end
				local holdS = if step.loop then math.clamp(step.loop / mult, 0.1, 35) else nil
				if
					step.loop
					and type(zone.Until) == "number"
					and zone.Until == zone.Until
					and zone.Until < math.huge
					and env.now
				then
					holdS = (zone.Until - env.now()) / mult
					if holdS <= 0 then
						return -- already expired when a late marker arrives
					end
					holdS = math.clamp(holdS, 0.1, 35)
				end
				local zoneSeat = if zone.Seat == 1 or zone.Seat == 2 then zone.Seat else side
				local cf = env.world.zoneCf(zoneSeat, arena, zone.At)
				local zoneId = if type(zone.Id) == "number"
						and zone.Id >= 1
						and zone.Id % 1 == 0
						and zone.Id < math.huge
					then zone.Id
					else nil
				play(
					step,
					merge(base, {
						dieKey = k,
						cf = cf,
						groundCf = cf,
						dieSize = 4 * zone.Radius / 6,
						zoneId = zoneId,
						holdS = holdS,
					})
				)
			end
		elseif at == "origin" then
			local origin = rec.FxFrom
			local cf
			if
				type(origin) == "table"
				and type(origin.At) == "number"
				and origin.At == origin.At
				and math.abs(origin.At) < math.huge
				and env.world.zoneCf
			then
				cf = env.world.zoneCf(
					if origin.Seat == 1 or origin.Seat == 2 then origin.Seat else side,
					arena,
					origin.At
				)
			else
				local trigger = live(env, rec.Tg)
				if trigger and env.world.ground then
					cf = env.world.ground(trigger.part)
				end
			end
			if cf then
				play(step, merge(base, { dieKey = k, cf = cf, groundCf = cf }))
			end
		elseif at == "centre" then
			local lane = env.world.lane and env.world.lane(side, arena)
			if crowd == nil then
				crowd, row = crowdCf(
					env,
					if #hurt > 0
						then hurt
						elseif #others > 0 then others
						else victims(env, rec, 12, true, rec.VisualIds or {})
				)
				crowd = crowd or (lane and lane.centre)
			end
			if crowd then
				local cf = if step.along and typeof(crowd) == "CFrame" then alongRow(crowd, row or {}) else crowd
				play(step, merge(base, { dieKey = k, cf = cf }))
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
	-- Every enemy the move damaged shows it: those without a beat of their own get the die's hit when the blow lands.
	if #hurt > 0 then
		local samples = snapshots(hurt)
		env.later(if env.impact then env.impact(id, moveId) else 0, function()
			local most, n = if env.low and env.low() then MARKS_LOW else MARKS, 0
			for _, sample in samples do
				if n == most then
					break
				end
				if not marked[sample.enemy] then
					n += 1
					local part = if sample.enemy.part.Parent then sample.enemy.part else nil
					env.play(
						id,
						"impact",
						merge(base, {
							dieKey = k .. "#h" .. n,
							cf = if part then env.world.atPart(part) else sample.cf,
							groundCf = sample.groundCf,
							enemy = part,
							boss = sample.enemy.kind == "Boss",
							impactAudio = { closed = true }, -- the ability has its own sound
						})
					)
				end
			end
		end)
	end
	return true
end

-- Frees the per-victim throttle slots of a board die (DiceWiring.dropKey).
function DiceMovePlayer.forget(forget, k: string)
	for move in DiceMoves.REPEAT_GAP do
		lastMv[k .. ":" .. move] = nil
	end
	for i = 1, DiceMoves.EACH_HARD_MAX do
		forget(k .. "#" .. i)
	end
	for i = 1, MARKS do
		forget(k .. "#h" .. i)
	end
end

return DiceMovePlayer
