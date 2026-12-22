-- Joint-driven accents for the W1 and W2 ability modules. The existing modules
-- own gameplay telegraphs, counters, sustained status visuals and hit timing.
local Effects = script.Parent.Parent
local Art = require(script.Parent.RiftCourtArt)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local HIT_HEIGHT = Layout.PadTop + 4.15 - Layout.Y -- CellPosition is on the route plane, not the top of a die
local Joint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Clips = require(Effects.Parent.BossClipLogic)
local Settings = require(Effects.Parent.Settings.SettingsLogic)
local Fx = require(Effects.FxLib)
local Core = require(Effects.FxCore)
local Court = {}

local cf, rot, v = CFrame.new, CFrame.Angles, Vector3.new
local tau, pi = math.pi * 2, math.pi
local up = Vector3.yAxis
local limiter = Fx.Limiter(14)
local active, charges, actors = {}, {}, {}
local arcs = "Fx_E11_ScytheArc"
local ring = "FxShared_RingThin"
local spike = "FxShared_Spike"
local diamond = "Fx_L02_Diamond"
local plate = "W2_IcePlateA"
local segment = "Fx_E11_RingSeg"

local function floor(p)
	return v(p.X, Layout.Y + 0.26, p.Z)
end

local function stop(h)
	if h then
		h.cancel()
	end
end

-- Stable slots per composition. Trails are returned before their parent parts.
-- Missing templates and scene limits just omit this secondary layer.
local function scene(model, seconds, draw, onEnd)
	if Core.switchedOff("FxNoBoss") or Settings.get("reducedMotion") == true or Fx.Tier(false) == "Low" then
		return nil
	end
	local parts, trails = {}, {}
	local elapsed, slot = 0, 0
	local h
	local function mesh(key, at, size, color, opacity, ribbon)
		slot += 1
		local part = parts[slot]
		if not part then
			part = Fx.Part(key, { Material = Enum.Material.Neon, Transparency = 1, Parent = workspace })
			if not part then
				return
			end
			parts[slot] = part
		end
		part.Size = size
		part.CFrame = at
		part.Color = color
		part.Transparency = 1 - math.clamp(opacity, 0, 0.88)
		if ribbon and trails[slot] == nil then
			trails[slot] = Fx.Trail(
				part,
				{ Width = ribbon, Color = color, Lifetime = 0.12, Transparency = 0.45, LightEmission = 0.45 }
			) or false
		end
	end
	local function finish()
		for _, trail in trails do
			if trail then
				Fx.ReleaseTrail(trail)
			end
		end
		for _, part in parts do
			Fx.Release(part)
		end
		if h then
			active[h] = nil
		end
		if onEnd then
			onEnd(h)
		end
	end
	h = Fx.Run(function(dt)
		if model and not model.Parent then
			return true
		end
		elapsed += dt * Clock.Mult()
		if not seconds and (Settings.get("reducedMotion") == true or Core.switchedOff("FxNoBoss")) then
			return true
		end
		slot = 0
		local u = if seconds then math.min(1, elapsed / seconds) else 0
		draw(mesh, u, elapsed)
		return u >= 1
	end, finish, limiter)
	if h then
		active[h] = model or true
	end
	return h
end

local function joint(rig, key, origin, side)
	return Joint.Position(rig, key) or origin + v(side * 2.5, 4.6, 0)
end

local function radial(at, yaw, r, y)
	return cf(at) * rot(0, yaw, 0) * cf(0, y, -r)
end

local function glow(u)
	return math.min(1, u * 6, (1 - u) * 3.5)
end

-- Keep each ability's tell on the live hand, blade, wing or foot even as
-- the animation bends. Lock its cast frame once so it can leave the rig.
local function pose(mesh, mode, left, right, base, tint, edge, u, release)
	local p = if release then 1 - (1 - u) ^ 3 else u
	local opacity = if release then 0.77 * (1 - u * u) else 0.3 + 0.44 * p
	local angle = if release then 2.7 * p else 1.4 * p
	local spread = if release then 2.9 * p else 1.25 * (1 - p)
	local mid = (left + right) * 0.5
	local root = base + up * 4.3
	for i, origin in { left, right } do
		local side = if i == 1 then -1 else 1
		local a = side * angle + (i - 1) * pi
		local c = if i == 1 then tint else edge
		if mode == "wing" or mode == "lift" then
			-- Split vane with a trailing contour at the pinion.
			local axis = cf(origin) * rot(0, side * (0.4 + angle * 0.48), side * (0.15 + p * 0.55))
			local rise = if mode == "lift" then 3 * p else 0.75 * p
			mesh("W2_AirStreakArc", axis * cf(side * (1 + spread), rise, 0), v(5.2, 1.15, 0.36), c, opacity, 0.35)
			mesh(arcs, axis * cf(side * (1.2 + spread), rise - 0.8, 0.3), v(3.6, 0.12, 1), edge, opacity * 0.68)
		elseif mode == "cocoon" or mode == "carapace" then
			local center = if mode == "cocoon" then mid - up * (if release then 2.2 * p else 0.3) else root
			local span = if mode == "cocoon" then 1.7 else 3.2
			for n = 0, 1 do
				local frame = radial(center, a + n * pi / 2, span * (1.2 - 0.55 * p), 0) * rot(-0.32, 0, side * 0.12)
				mesh(
					"W2_ShellShardA",
					frame,
					v(span * 0.73, span * 1.8, 0.55),
					if n == 0 then tint else edge,
					opacity * 0.8
				)
			end
		elseif mode == "drain" or mode == "well" then
			local node = if mode == "drain" then mid else origin
			local radius = if mode == "drain" then 3.6 * (1 - p) + 0.18 else 1.7 + spread * 0.32
			local at = radial(node, angle * 2 + (i - 1) * pi, radius, math.sin(p * pi))
			mesh("FxShared_Orb", at, v(0.72, 0.72, 0.72), c, opacity, 0.45)
			mesh("Fx_E03_Vortex", cf(node) * rot(0.4 * side, a, 0), v(radius * 2, 0.09, radius * 2), c, opacity * 0.52)
		elseif mode == "rake" or mode == "kick" or mode == "gyre" then
			local hub = if mode == "gyre" then root else origin
			local r = if mode == "gyre" then 4.7 + spread else 1 + spread
			local axis = radial(hub, angle * 1.5 + pi * (i - 1), r, 0.15) * rot(side * 0.4, 0, side * 0.4)
			mesh(arcs, axis, v(4.4 + p, 0.17, 1.55), tint, opacity, 0.45)
			mesh(arcs, axis * cf(0, -0.26, 0.43), v(3.8, 0.1, 1.25), edge, opacity * 0.75)
		elseif mode == "meteor" or mode == "venom" then
			local head = origin + up * (if release then 1 + 4 * p else 0.5 + 1.2 * p)
			mesh(
				if mode == "meteor" then "FxShared_RockChipA" else "Fx_R04_Drop",
				cf(head) * rot(0, a, 0),
				v(1.25, 1.65, 1.25),
				tint,
				opacity,
				0.4
			)
			mesh(ring, cf(head) * rot(side * 0.63, a, 0), v(2.4, 0.13, 2.4), edge, opacity * 0.8)
		elseif mode == "horn" or mode == "rank" or mode == "brand" then
			local point = if mode == "brand" then origin else base + v(side * (3 + spread), 1.8, 0)
			local length = if mode == "horn" then 2.4 else 4.2
			local frame = cf(point + up * p) * rot(0, a, if mode == "horn" then side * 0.44 else 0)
			mesh(spike, frame, v(0.64, length, 0.48), c, opacity)
			mesh(ring, frame * cf(0, -0.25 * length, 0), v(1.8, 0.13, 1.8), edge, opacity * 0.84)
		elseif mode == "ward" or mode == "knot" or mode == "mirror" then
			local face = radial(root, angle + pi * (i - 1), 3.6 + 0.25 * spread, 0.3)
			if mode == "knot" then
				mesh("FxShared_ChainLink", face * rot(pi * 0.5, 0, side * 0.72), v(2.2, 0.39, 3.5), c, opacity)
			else
				mesh(if mode == "mirror" then plate else diamond, face, v(1.5, 3.6, 0.32), c, opacity * 0.74)
			end
			mesh(segment, face * rot(0, 0.8, 0), v(3.1, 0.11, 3.1), edge, opacity * 0.78)
		elseif mode == "chime" or mode == "hammer" or mode == "stride" then
			local d = 1.1 + spread
			local axis = cf(origin) * rot(if mode == "hammer" then 1.2 else 0, 0, 0.25 * side)
			mesh(ring, axis, v(d, 0.14, d), c, opacity)
			mesh(ring, axis * cf(0, 0.5 + p * 0.6, 0), v(d * 0.72, 0.11, d * 0.72), tint, opacity * 0.8)
		elseif mode == "compass" or mode == "needle" then
			for n = 0, 1 do
				local at = radial(origin, a + pi * n, 1 + 0.4 * spread, 0.4 + p)
				mesh(
					diamond,
					at * rot(if mode == "compass" then pi / 2 else 0, 0, 0.11 * side),
					v(0.43, 2.5, 0.28),
					if n == 0 then tint else edge,
					opacity
				)
			end
		elseif mode == "fan" or mode == "lotus" or mode == "garden" then
			for j = -1, 1 do
				local axis = cf(origin + up * (if release then 2.7 * p else 0.25))
					* rot(0.25 * side, angle * 0.4, j * (0.18 + p * 0.66))
				mesh(
					if mode == "fan" then spike else plate,
					axis * cf(0, 1.1 + spread * 0.48, 0),
					v(0.56, 2.6, 0.28),
					if j == 0 then edge else tint,
					opacity * 0.85
				)
			end
		end
	end
end

-- A single, thin follow-through per real pad, centered at the top of the die.
-- Mark glyphs remain open in the middle until the server's separate strike.
local function contacts(spec, info, tint, edge)
	local mode = spec.impact
	if not mode then
		return
	end
	local pads = {}
	for _, cell in Art.cells(info.Info or {}, Layout.COLS * Layout.ROWS) do
		table.insert(pads, Layout.CellPosition(cell, info.Seat, info.Arena) + up * HIT_HEIGHT)
	end
	if #pads == 0 then
		return
	end
	scene(nil, spec.delay + 0.56, function(mesh, _, t)
		for i, pad in pads do
			local u = math.clamp((t - spec.delay - 0.024 * (i - 1)) / 0.45, 0, 1)
			local alpha = 0.83 * glow(u)
			local side = if i % 2 == 0 then 1 else -1
			local c = if mode == "swap" and side == 1 then edge else tint
			local at = cf(pad)
			if mode == "cut" or mode == "gust" or mode == "fan" then
				local sweep = at * rot(0.21 * side, side * (u * 2.8 - 0.7), 0.34 * side) * cf(0, math.sin(u * pi), -1.5)
				mesh(if mode == "gust" then "W2_AirStreakArc" else arcs, sweep, v(4.3, 0.23, 1.45), c, alpha)
			elseif mode == "needle" or mode == "brand" or mode == "ember" then
				local d = 4.5 - 2.2 * u
				mesh(
					if mode == "brand" then "Fx_C02_RimFrame" else ring,
					at * rot(0, side * u, 0),
					v(d, 0.13, d),
					if mode == "needle" then edge else tint,
					alpha
				)
			elseif mode == "garden" or mode == "lotus" or mode == "venom" then
				local axis = at * rot(0.16, side * u * 3, 0.2)
				mesh("W2_UpdraftHelixB", axis * cf(0, u * 2, 0), v(3.7, 1.65, 3.7), c, alpha * 0.68)
			elseif mode == "well" then
				mesh("Fx_E03_Vortex", at * rot(0, -4 * u, 0), v(4.3 - 3 * u, 0.09, 4.3 - 3 * u), c, alpha)
			else
				mesh(
					if mode == "hammer" then "FxShared_Star8" else segment,
					at * rot(0.27, side * u * 4, 0),
					v(2 + u * 2, 0.14, 2 + u * 2),
					c,
					alpha
				)
			end
		end
	end)
end

function Court.Cancel(id)
	stop(charges[id])
	charges[id] = nil
end

function Court.Ability(id, hook, model, rig, info)
	local spec = Art.Cues[id]
	if not spec or (hook ~= "Windup" and hook ~= "Cast") then
		return
	end
	Court.Cancel(info.Id)
	if info.Info and info.Info.Cancelled then
		return
	end
	local tint, edge = Color3.fromHex(spec.tint), Color3.fromHex(spec.edge)
	local base = floor(info.Position)
	if hook == "Windup" then
		local remaining = math.clamp(info.CastAt - Clock.Now(), 0, 5)
		if remaining < 0.05 then
			return
		end
		charges[info.Id] = scene(model, remaining, function(mesh, u)
			local l = joint(rig, spec.left, base, -1)
			local r = joint(rig, spec.right, base, 1)
			pose(mesh, spec.motion, l, r, base, tint, edge, u, false)
		end, function(h)
			if charges[info.Id] == h then
				charges[info.Id] = nil
			end
		end)
	else
		local l = joint(rig, spec.left, base, -1)
		local r = joint(rig, spec.right, base, 1)
		scene(model, 0.48, function(mesh, u)
			pose(mesh, spec.motion, l, r, base, tint, edge, u, true)
		end)
		contacts(spec, info, tint, edge)
	end
end

-- W2 persistent silhouette. Only two meshes, each bound to a real joint.
-- The shared ground seal stays clear for the next ability's warning.
local function idle(e, state)
	local spec = Art.Looks[e.look]
	return scene(e.rig.model, nil, function(mesh, _, t)
		local root = floor(e.part.Position)
		for i, key in { spec.left, spec.right } do
			local side = if i == 1 then -1 else 1
			local origin = joint(e.rig, key, root, side)
			local pulse = 0.36 + state.phase * 0.075 + 0.08 * math.sin(2 * t)
			if e.look == "W2B1" then
				mesh(
					arcs,
					cf(origin) * rot(0.4, t * 0.75 + pi * i, side * 0.36),
					v(2.75, 0.12, 0.85),
					state.main,
					pulse
				)
			elseif e.look == "W2B2" then
				mesh(
					ring,
					cf(origin) * rot(0.72 + math.sin(t) * 0.32, 0, side * 0.45),
					v(1.65, 0.09, 1.65),
					if i == 1 then state.main else state.edge,
					pulse
				)
			else
				mesh(
					plate,
					cf(origin + v(side * 0.62, 0.4 * math.sin(t * 2) + 0.8, 0)) * rot(0, t, side * 0.42),
					v(0.64, 1.8, 0.24),
					state.main,
					pulse
				)
			end
		end
	end)
end

-- Spawn opens around the silhouette, a phase change pulls inward, and death
-- leaves the detached shapes at the captured position after rig removal.
local function moment(e, state, kind)
	local p = floor(e.part.Position)
	local dying = kind == "death"
	local count = if kind == "phase" then 4 else 6
	scene(if dying then nil else e.rig.model, if dying then 0.93 else 0.78, function(mesh, u)
		local alpha = glow(u)
		local progress = 1 - (1 - u) ^ 3
		local r = if dying
			then 1.4 + 5.6 * progress
			elseif kind == "phase" then 6 - 4 * progress
			else 1.1 + 3.8 * progress
		local h = if dying then 4 + 3 * math.sin(u * pi) - 4 * u else 0.6 + 2 * math.sin(u * pi)
		for i = 1, count do
			local a = tau * i / count
			local c = if i % 2 == 1 then state.main else state.edge
			if e.look == "W2B1" then
				local blade = radial(p, a + progress * 3.8, r, h + i % 2) * rot(u * 0.55, 0, 0.35)
				mesh(
					if i % 2 == 1 then arcs else "Fx_R04_Drop",
					blade,
					if i % 2 == 1 then v(4, 0.16, 1.24) else v(0.68, 1.3, 0.68),
					c,
					alpha * 0.78
				)
			elseif e.look == "W2B2" then
				local ray = radial(p, a - progress * 2, r, h * 0.48) * rot(pi / 2, 0, 0)
				mesh(diamond, ray, v(0.7, 3.6, 0.42), c, alpha * 0.82)
			else
				local flower = radial(p, a + progress, r * 0.78, h) * rot(-0.25 - u * 0.95, 0, 0.15)
				mesh(if dying then "W2_ShellShardA" else plate, flower, v(1.28, 4, 0.46), c, alpha * 0.71)
			end
		end
	end)
end

function Court.Spawned(e)
	local spec = Art.Looks[e.look]
	if not spec or actors[e] or not e.rig or not e.rig.model then
		return
	end
	local state =
		{ phase = Clips.PhaseOf(e.hp, e.maxHp), main = Color3.fromHex(spec.main), edge = Color3.fromHex(spec.edge) }
	actors[e] = state
	state.idle = idle(e, state)
	if Clock.Now() - e.spawnAt < 3 then
		moment(e, state, "spawn")
	end
end

function Court.Hp(e)
	local state = actors[e]
	if not state or e.hp <= 0 then
		return
	end
	local phase = Clips.PhaseOf(e.hp, e.maxHp)
	if phase > state.phase then
		state.phase = phase
		moment(e, state, "phase")
	end
end

function Court.Removed(e)
	actors[e] = nil
	local model = e.rig and e.rig.model
	if not model then
		return
	end
	for h, owner in active do
		if owner == model then
			h.cancel()
		end
	end
end

function Court.Killed(e)
	local state = actors[e]
	Court.Removed(e)
	if state then
		moment(e, state, "death")
	end
end

function Court.Clear()
	for h in active do
		h.cancel()
	end
	table.clear(actors)
	table.clear(charges)
end

return Court
