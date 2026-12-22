-- Layered seals, airborne accents and released attacks for the later worlds.
-- All positions and cancellations are driven by EnemyView's existing records.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Art = require(script.Parent.WorldBossArt)
local Patterns = require(script.Parent.WorldBossPatterns)
local Abilities = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib).Abilities
local Fx = require(Effects.FxLib)
local Ornaments = require(script.Parent.BossOrnaments)
local Clips = require(Effects.Parent.BossClipLogic)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Settings = require(Effects.Parent.Settings.SettingsLogic)
local Layers = require(Effects.EmitterLayers)
local Core = require(Effects.FxCore)
local Counter = require(Effects.HitCounter)
local Data = require(Effects.BossFxData)

local World = {}
local up = Vector3.yAxis
local actors, objects, charges, transient = {}, {}, {}, {}

local function reduced()
	return Settings.get("reducedMotion") == true
end

local function floor(p)
	return Vector3.new(p.X, Layout.Y + 0.22, p.Z)
end

local function stop(h)
	if h then
		h.cancel()
	end
end

-- Persistent layers use an explicit lease. Short bursts release themselves, and
-- are also cancellable on match end without clearing unrelated dice effects.
local function play(spec, pos, anchor, persistent)
	if Core.switchedOff("FxNoBoss") then
		return
	end
	if reduced() then
		for _, layer in spec do
			layer.rotSpeed = 0
		end
	end
	local cf = CFrame.new(pos)
	local h = Layers.Play(spec, cf, reduced(), 1, anchor, "Boss", nil, Clock.Mult(), function(part)
		return part.CFrame:ToObjectSpace(cf)
	end)
	if not persistent and h then
		for old in transient do
			if old.isDone() then
				transient[old] = nil
			end
		end
		transient[h] = true
	end
	return h
end

local function seal(sprite, color, diameter, transparency, spin, held)
	local still = reduced()
	return {
		texture = "FxTex_" .. sprite,
		burst = 1,
		lifetime = if held then 2 else 0.78,
		color = color,
		lightEmission = 0.48,
		flash = true,
		size = if held or still
			then diameter
			else { { 0, diameter * 0.28 }, { 0.32, diameter * 0.92 }, { 1, diameter } },
		speed = 0.04,
		orientation = "VelocityPerpendicular",
		rotSpeed = if still then 0 else spin,
		transparency = { { 0, 1 }, { 0.1, transparency }, { 0.82, transparency }, { 1, 1 } },
		steady = if held then { life = 2, period = 1.74 } else nil,
		lockedToPart = held,
	}
end

local function spray(sprite, color, width, count)
	return {
		texture = "FxTex_" .. sprite,
		burst = count,
		lifetime = { 0.48, 0.92 },
		spark = true,
		color = color,
		lightEmission = 0.72,
		speed = { width * 0.65, width * 1.45 },
		spread = 76,
		drag = 2.4,
		rotation = { -45, 45 },
		rotSpeed = { -135, 135 },
		size = { { 0, width * 0.06 }, { 0.16, width * 0.14 }, { 1, 0 } },
		transparency = { { 0, 0.15 }, { 0.55, 0.32 }, { 1, 1 } },
	}
end

-- A dark haze keeps the narrow luminous edge legible over the bright floor.
local function release(art, pos, mark, diameter)
	local rim = seal("Shockwave", art.accent, diameter * 1.23, 0.31, -20, false)
	rim.at, rim.low = 0.08, "skip"
	local glow = seal("SoftGlow", art.main, diameter, 0.64, 0, false)
	glow.lightEmission = 0.1
	local emblem = seal(mark, art.accent, diameter * 0.68, 0.12, 0, false)
	emblem.at = 0.05
	local smoke = spray("CurlSmoke2", art.main:Lerp(Color3.new(), 0.73), diameter, 6)
	smoke.size, smoke.lightEmission, smoke.low = diameter * 0.42, 0, "skip"
	smoke.transparency = { { 0, 0.92 }, { 0.23, 0.62 }, { 1, 1 } }
	play({
		seal(art.seal, art.main, diameter, 0.16, 38, false),
		emblem,
		glow,
		rim,
		smoke,
		spray(art.mote, art.accent, diameter, 14),
	}, pos)
end

local function idle(e, art, phase)
	local d = math.clamp(e.size, 8, 15) * (0.58 + phase * 0.1)
	if Patterns.Actors[art.look] then
		return play(Patterns.Idle(art, d, phase), floor(e.part.Position), e.part, true)
	end
	local rim = seal("RingThin", art.accent, d * 1.05, 0.52, 0, true)
	rim.low = "skip"
	return play({ seal(art.seal, art.main, d, 0.56, 9 * phase, true), rim }, floor(e.part.Position), e.part, true)
end

function World.Spawned(e)
	local art = Art.Looks[e.look]
	local phase = Clips.PhaseOf(e.hp, e.maxHp)
	local state = { phase = phase, aura = idle(e, art, phase) }
	actors[e] = state
	if not Core.switchedOff("FxNoBoss") then
		state.ornaments = Ornaments.Attach(e, art, reduced())
	end
	if Clock.Now() - e.spawnAt < 3 then
		if Patterns.Actors[e.look] then
			play(Patterns.Milestone(art, "entry"), floor(e.part.Position))
		else
			release(art, floor(e.part.Position), "Star8", 14)
		end
	end
end

function World.Hp(e)
	local state = actors[e]
	if not state or e.hp <= 0 then
		return
	end
	local phase = Clips.PhaseOf(e.hp, e.maxHp)
	if phase <= state.phase then
		return
	end
	local art = Art.Looks[e.look]
	stop(state.aura)
	state.phase, state.aura = phase, idle(e, art, phase)
	if Patterns.Actors[e.look] then
		play(Patterns.Milestone(art, phase), floor(e.part.Position))
	else
		release(art, floor(e.part.Position), if phase == 2 then "Star8" else "Star12", 10 + phase * 2)
	end
end

local function stopCharge(id)
	stop(charges[id])
	charges[id] = nil
end
World.Cancel = stopCharge

function World.Removed(e)
	local state = actors[e]
	if state then
		stop(state.aura)
		stop(state.ornaments)
		if state.id then
			stopCharge(state.id)
		end
		actors[e] = nil
	end
end

function World.Killed(e)
	World.Removed(e)
	local art = Art.Looks[e.look]
	if Patterns.Actors[e.look] then
		play(Patterns.Milestone(art, "death"), floor(e.part.Position))
		return
	end
	release(art, floor(e.part.Position), "CK_CrackWeb", 15)
	local shards = spray(art.mote, art.accent, 15, 22)
	shards.accel = Vector3.new(0, -42, 0)
	play({ shards }, e.part.Position)
end

-- Short, pooled world-space strands. No surviving references to a destroyed rig.
local function link(a, b, tint, bend, width)
	if reduced() or Core.switchedOff("FxNoBoss") or Fx.Tier(false) == "Low" then
		return
	end
	local thread = Fx.Beam(workspace.Terrain, workspace.Terrain, {
		Color = tint, Width0 = width, Width1 = width * 0.58, Segments = 10,
		CurveSize0 = bend, CurveSize1 = -bend, LightEmission = 0.42, Transparency = 0.25,
	})
	if not thread then
		return
	end
	thread.a0.WorldCFrame = CFrame.new(a) * CFrame.Angles(0, 0, math.pi / 2)
	thread.a1.WorldCFrame = CFrame.new(b) * CFrame.Angles(0, 0, math.pi / 2)
	local age = 0
	local h = Fx.Run(function(dt)
		age += dt * Clock.Mult()
		local t = math.min(age / 0.52, 1)
		thread.beam.Width0 = width * (1 - t * t)
		thread.beam.Width1 = thread.beam.Width0 * 0.58
		return t >= 1
	end, function()
		Fx.ReleaseBeam(thread)
	end)
	if h then
		transient[h] = true
	else
		Fx.ReleaseBeam(thread)
	end
end

-- Swaps carry ordered pairs. Compound effects can select a pad twice, so
-- deduplicate the individual marks while keeping the original pair order.
local function targets(info, art)
	local data, id, seen = info.Info or {}, info.Ability, {}
	local function cells(list)
		for i, cell in list or {} do
			if seen[cell] then
				continue
			end
			seen[cell] = true
			local p = Layout.CellPosition(cell, info.Seat, info.Arena)
			play(Patterns.Target(art, id), p)
			if id == "StitchSwap" and list == data.Cells and i % 2 == 0 then
				local prev = Layout.CellPosition(list[i - 1], info.Seat, info.Arena)
				link(prev + up * 3, p + up * 3, art.accent, 3.5, 0.26)
			elseif id == "AbductionBeam" then
				link(p + up * 10, p + up, art.accent, 0, 0.3)
			elseif id == "GazeLock" or id == "CurseTalisman" or id == "RootBind" then
				link(info.Position, p + up * 2.4, art.main, if id == "RootBind" then -1.8 else 3, 0.19)
			end
		end
	end
	cells(data.Cells)
	for _, result in data.Also or {} do
		cells(result.Cells)
	end
end

local function followThrough(info, art)
	local data, id = info.Info or {}, info.Ability
	local action = Patterns.Moves[id].action
	local op = Abilities[id].Ops[1]
	if action == "summon" and data.Distance then
		local origin = floor(Layout.PositionAt(data.Distance, info.Seat, info.Arena))
		for i = 1, math.min(data.Count or 0, #op.Kinds) do
			play(Patterns.Follow(art, id, i, op.Gap), origin)
		end
	elseif action == "dash" and data.From and data.Distance then
		-- Sample along the route, including turns, rather than cutting through the board.
		for i = 1, 3 do
			local dist = data.From + (data.Distance - data.From) * i / 3
			play(Patterns.Follow(art, id, i, 0.09), floor(Layout.PositionAt(dist, info.Seat, info.Arena)))
		end
	end
end

-- Charge along the actual swinging bones. The effects share the windup lease
-- so interrupts release every attachment before EnemyView destroys the rig.
local function limbCharge(spec, rig, art, id, duration)
	local actor = Patterns.Actors[art.look]
	local names = if actor then actor.joints elseif id == "FaultlineKick" then { "Foot_R" } else { "Hand_L", "Hand_R" }
	for i, name in names do
		local joint = RigJoint.Anchor(rig, name)
		if actor and not joint then
			local side = if i == 1 then "_L" else "_R"
			joint = RigJoint.Anchor(rig, "Hand" .. side) or RigJoint.Anchor(rig, "Fist" .. side) or RigJoint.Anchor(rig, "UpperArm" .. side)
		end
		if not joint then
			continue
		end
		local color = if i == 1 then art.main else art.accent
		local spark = spray(if actor then actor.hand else art.mote, color, 4, 2)
		spark.rate, spark.window = 12, { 0, duration }
		spark.lifetime, spark.speed, spark.spread = { 0.17, 0.36 }, { 1, 3 }, 110
		spark.size = { { 0, 1.15 }, { 0.28, 1.55 }, { 1, 0 } }
		spark.low, spark.lightEmission = "skip", 0.62
		-- effectCf and effectPart are expressed in the same space. Their
		-- relative transform is identity for a local bone or a motor part.
		if actor then
			spark.lockedToPart = true
			spark.size = { { 0, 1 }, { 0.32, 2.35 }, { 1, 0 } }
			spark.rotSpeed = if i == 1 then -160 else 160
		end
		spark.effectPart, spark.effectCf = joint, joint.CFrame
		table.insert(spec, spark)
	end
end

function World.Ability(id, hook, model, rig, info)
	local look = Art.ByAbility[id]
	local art = Art.Looks[look]
	local mark = art.marks[id]
	local pos = floor(info.Position)
	if hook == "Windup" then
		stopCharge(info.Id)
		local anchor
		for e, state in actors do
			if e.rig and e.rig.model == model then
				anchor, state.id = e.part, info.Id
				break
			end
		end
		local duration = math.clamp(info.CastAt - Clock.Now(), 0.1, 5)
		local spec
		if Patterns.Actors[look] then
			spec = Patterns.Charge(art, id, duration)
		else
			local sign = seal(mark, art.accent, 6, 0.16, 0, true)
			sign.orientation, sign.attOffset = "FacingCamera", { 0, 5, 0 }
			local sparks = spray(art.mote, art.accent, 8, 4)
			sparks.rate, sparks.window = 9, { 0, duration }
			sparks.low = "skip"
			spec = { seal(art.seal, art.main, 14, 0.23, -48, true), sign, sparks }
		end
		if anchor and not reduced() then
			limbCharge(spec, rig, art, id, duration)
		end
		local h = play(spec, pos, anchor, true)
		charges[info.Id] = h
		-- Recover from a lost cast record without cancelling a newer channel.
		if h then
			task.delay(duration / math.max(1, Clock.Mult()) + 0.5, function()
				if charges[info.Id] == h then
					stopCharge(info.Id)
				end
			end)
		end
	elseif hook == "Cast" then
		stopCharge(info.Id)
		if info.Info and info.Info.Cancelled then
			return
		end
		if Patterns.Actors[look] then
			play(Patterns.Cast(art, id), pos)
			followThrough(info, art)
		else
			release(art, pos, mark, if info.Config.CastAt >= 3 then 18 else 13)
		end
	elseif hook == "Impact" and look:sub(1, 2) ~= "W2" and not (info.Info and info.Info.Cancelled) then
		targets(info, art)
	end
end

local function removeObject(id)
	local obj = objects[id]
	if not obj then
		return
	end
	stop(obj.aura)
	obj.core:Destroy()
	Counter.Set("obj" .. id, nil, nil, nil)
	objects[id] = nil
end

function World.Object(record)
	local info = record.Info
	local id = info.ObjectId
	local obj = objects[id]
	local art = Art.Looks[Art.ByAbility[record.Ability]]
	if info.Op == "spawn" then
		removeObject(id)
		local pos = if info.Dist
			then Layout.PositionAt(info.Dist, info.Seat, info.Arena)
			elseif info.Cell then Layout.CellPosition(info.Cell, info.Seat, info.Arena)
			else Data.Socket(info.Arena, info.Seat, info.Socket)
		if not pos then
			return
		end
		-- The counter and solid gem remain readable even when the particle pool is exhausted.
		local core = Instance.new("Part")
		core.Name = "BossObject_" .. info.Kind
		core.Anchored, core.CanCollide, core.CanTouch, core.CanQuery, core.CastShadow = true, false, false, false, false
		core.Material, core.Color, core.Transparency = Enum.Material.Neon, art.main, 0.38
		core.Size = Vector3.one * 1.9
		if info.Kind == "Eye" or info.Kind == "Eyeball" then
			core.Shape, core.Color, core.Transparency = Enum.PartType.Ball, Color3.fromHex("2C112C"), 0.1
		elseif info.Kind == "Talisman" then
			core.Size = Vector3.new(1.45, 2.3, 0.28)
		elseif info.Kind == "BeamPylon" or info.Kind == "Vent" then
			core.Size = Vector3.new(1.25, 2.65, 1.25)
		end
		core.CFrame = CFrame.new(pos + up * (if info.Cell then 5.6 else 3)) * CFrame.Angles(0.65, 0.15, 0.78)
		core.Parent = workspace
		local sign = seal(if info.Kind == "Talisman" then "SealTag" else art.marks[record.Ability], art.accent, 3.7, 0.19, 0, true)
		sign.orientation, sign.zOffset = "FacingCamera", 1.4
		local aura = play({ sign, seal(art.seal, art.main, 4.9, 0.3, 28, true) }, core.Position, core, true)
		obj = { core = core, aura = aura }
		objects[id] = obj
		local function expire()
			if objects[id] ~= obj then
				return
			end
			local remaining = info.ExpireAt - Clock.Now()
			if remaining < -0.75 then
				removeObject(id)
			else
				task.delay(math.max(0.5, remaining / math.max(1, Clock.Mult())), expire)
			end
		end
		expire()
	elseif not obj then
		return
	elseif info.Op == "hit" then
		play({ spray(art.mote, art.accent, 5, 5) }, obj.core.Position)
	else
		if info.Op == "break" then
			play({ seal("RingThin", art.accent, 6, 0.24, 0, false), spray(art.mote, art.accent, 6, 9) }, obj.core.Position)
		end
		removeObject(id)
		return
	end
	if objects[id] then
		Counter.Set("obj" .. id, CFrame.new(obj.core.Position + up * 2.65), info.Hits, info.MaxHits)
	end
end

function World.Clear()
	for e in actors do
		World.Removed(e)
	end
	for id in objects do
		removeObject(id)
	end
	for id in charges do
		stopCharge(id)
	end
	for h in transient do
		stop(h)
	end
	table.clear(transient)
end

return World
