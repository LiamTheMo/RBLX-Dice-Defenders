--!strict
-- Ice Dragon "Whiteout Dive" cast effect. Built by FrostHosts against the FrostKit ctx (ctx.mesh / ctx.emit / ctx.pulse).
-- Pure presentation: every layer is a function of the clip time t, so a frozen lab clock reproduces any frame. Nothing here
-- decides movement, damage or rewards.
--   B1 0.00 marker + crouch mist     B2 0.50 wings-up charge + updraft   B3 1.00 launch burst
--   B4 1.00-1.35 streak + shadow     B5 1.22-1.35 streak thins          B6 1.35 landing   B7 1.35-1.80 settle, residue to 2.0
--   B8 Info.NoJump: no marker, no jump (the whole effect is skipped).
-- Layer solo keys: see _job/WhiteoutDive/layers.json.

local K = 7 -- standing boss height H in studs (about 1.4 dice)
local LAUNCH, LAND, SETTLE = 1.0, 1.35, 1.8
local TRIP = LAND - LAUNCH
local SP0, R0, FADE_END = 1.28, 1.3, 2.2 -- landing meshes start growing before contact so the 1.35 s frame shows them mid-growth
local STALE = 0.2 -- a beat that is more than this late is skipped, never played stale

-- Pivot-to-bounding-box-centre offsets from mesh_review/manifest.json (Roblox axes, unit scale).
local OFF: { [string]: Vector3 } = {
	W2_DestinationMarker = Vector3.new(0, 0.01, 0),
	W2_DestinationRing = Vector3.new(0, 0.019, 0),
	W2_FrostRing = Vector3.new(0, 0.02, 0),
	W2_UpdraftHelixA = Vector3.new(-0.06425, 2.69, 0.25935),
	W2_UpdraftHelixB = Vector3.new(0.2936, 2.4997, -0.6465),
	W2_AirStreakArc = Vector3.new(3.2, 0.2127, 0),
	W2_FloorSpikeL = Vector3.new(-0.10015, 1.72, -0.0757),
	W2_FloorSpikeM = Vector3.new(-0.30225, 1.205, 0.04525),
	W2_FloorSpikeS = Vector3.new(-0.3381, 0.645, 0.03365),
}

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end
local function seg(t: number, a: number, b: number): number
	return clamp01((t - a) / (b - a))
end
local function outQuart(u: number): number
	return 1 - (1 - u) ^ 4
end
local function outExpo(u: number): number
	return if u >= 1 then 1 else 1 - 2 ^ (-10 * u)
end
local function ramp(a: Color3, b: Color3, c: Color3, u: number): Color3
	return if u < 0.5 then a:Lerp(b, u * 2) else b:Lerp(c, (u - 0.5) * 2)
end

type Mesh = { p: BasePart, base: Vector3, off: Vector3 }

return function(ctx: any)
	local P = ctx.palette
	local smokeMid = P.Shadow:Lerp(P.Cyan, 0.45)
	local meshes: { Mesh } = {}
	local rng = Random.new(1357)
	local flags = { b1 = false, h = false, b2 = false, b3 = false, m6 = false, b6 = false }
	local baseY: number? = nil
	local light: PointLight? = nil
	local lightPart: Part? = nil

	local function dead(): boolean
		return ctx.fields ~= nil and ctx.fields.NoJump == true
	end

	local function mk(layer: string, key: string, color: Color3, material: Enum.Material, mask: string?): Mesh?
		local part = ctx.mesh(layer, key, color, material)
		if not part then
			return nil
		end
		if mask and mask ~= "" and part:IsA("MeshPart") then
			(part :: MeshPart).TextureID = mask
		end
		local m: Mesh = { p = part, base = part.Size, off = OFF[key] or Vector3.zero }
		table.insert(meshes, m)
		return m
	end
	local function put(m: Mesh?, pivot: CFrame, scale: Vector3, transparency: number, color: Color3?)
		if not m then
			return
		end
		local s = Vector3.new(math.max(scale.X, 0.001), math.max(scale.Y, 0.001), math.max(scale.Z, 0.001))
		m.p.Size = m.base * s
		m.p.CFrame = pivot * CFrame.new(m.off * s)
		m.p.Transparency = clamp01(transparency)
		if color then
			m.p.Color = color
		end
	end
	local function hide(m: Mesh?)
		if m then
			m.p.Transparency = 1
		end
	end
	local function floorT(x: number): number -- Reduced motion keeps flashes at or below 0.6 opacity
		return if ctx.reduced then math.max(x, 0.4) else x
	end

	-- A hidden layer or a missing texture falls back to a static sprite, never a blank square.
	local function sheet(layer: any, key: string, grid: string, fps: number): any
		if not ctx.low and ctx.texture(key) ~= "" then
			layer.texture = key
			layer.flipbook = { layout = grid, mode = "OneShot", fps = fps }
		end
		return layer
	end

	-- Dragon tracking: horizontal position from the real model pivot, height from the pivot's rise over its crouch value,
	-- falling back to the analytic arc when the model is gone (lab, streaming).
	local function bodyAt(t: number): (Vector3, number, number)
		local o: Vector3, l: Vector3 = ctx.origin, ctx.landing
		local u = seg(t, LAUNCH, LAND)
		local ground = o:Lerp(l, u)
		local px, pz, dy = ground.X, ground.Z, 4.9 * 4 * u * (1 - u)
		local model = ctx.model
		if model and model.Parent then
			local p = model:GetPivot().Position
			if baseY == nil and t < LAUNCH - 0.05 then
				baseY = p.Y
			end
			if baseY then
				px, pz, dy = p.X, p.Z, math.max(0, p.Y - baseY)
			end
		end
		return Vector3.new(px, ground.Y, pz), dy, u
	end
	local function flatDir(): Vector3
		local d: Vector3 = ctx.landing - ctx.origin
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude < 0.5 then
			local model = ctx.model
			local look = if model and model.Parent then model:GetPivot().LookVector else Vector3.new(0, 0, -1)
			d = Vector3.new(look.X, 0, look.Z)
			if d.Magnitude < 0.01 then
				d = Vector3.new(0, 0, -1)
			end
		end
		return d.Unit
	end

	-- ===== B1: marker on the lane and crouch mist =====
	local marker: Mesh?, markerRing: Mesh?, markerOutline: Mesh? = nil, nil, nil
	local function initMarker()
		marker = mk("Marker", "Fx_Orb", P.Wing, Enum.Material.Neon, nil) -- soft glowing disc, no square quad
		markerOutline = mk(
			"MarkerOutline",
			"W2_DestinationRing",
			P.Scale,
			Enum.Material.SmoothPlastic,
			ctx.texture("FxTex_W2FrostRing")
		)
		markerRing =
			mk("MarkerRing", "W2_DestinationRing", P.Wing, Enum.Material.Neon, ctx.texture("FxTex_W2FrostRing"))
	end
	local function updMarker(t: number)
		local at: Vector3 = ctx.landing + Vector3.new(0, 0.04, 0)
		local gone = if t >= LAND then seg(t, LAND, LAND + 0.08) else 0
		local near = seg(t, 0, LAND) -- brighter as the dragon approaches
		local pulse = 0.5 + 0.5 * math.sin(t * 7)
		if marker then
			local d = K * 1.3 * (1 + 0.05 * pulse)
			put(
				marker,
				CFrame.new(at),
				Vector3.new(d / marker.base.X, 0.05 / marker.base.Y, d / marker.base.Z),
				lerp(lerp(0.5, 0.25, near) + 0.1 * pulse, 1, gone),
				P.Wing:Lerp(P.Cyan, near)
			)
		end
		if markerOutline then
			local d = lerp(K * 1.95, K * 1.5, near)
			put(
				markerOutline,
				CFrame.new(at + Vector3.new(0, -0.02, 0)) * CFrame.Angles(0, -t * 0.4, 0),
				Vector3.new(d / 10, 1, d / 10),
				lerp(0.2, 1, gone)
			)
		end
		if markerRing then
			local d = lerp(K * 1.75, K * 1.3, near) -- the narrow inner band contracts toward contact
			put(
				markerRing,
				CFrame.new(at + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, t * 0.6, 0),
				Vector3.new(d / 10, 1, d / 10),
				lerp(lerp(0.2, 0.02, near) + 0.08 * pulse, 1, gone),
				P.Wing:Lerp(P.Blue, 0.4 * (1 - near)):Lerp(P.Ice, pulse * 0.25)
			)
		end
	end

	-- ===== B2: updraft helices =====
	local helix: { Mesh? } = {}
	local HLATE = { 0, 0.1, 0.05, 0.15 }
	local HWIDTH = { 1.2, 1.05, 1.0, 0.9 }
	local HHIGH = { 1.7, 1.4, 1.3, 1.1 }
	local function initHelix()
		local mask = ctx.texture("FxTex_W2Updraft")
		local keys = { "W2_UpdraftHelixA", "W2_UpdraftHelixB", "W2_UpdraftHelixB", "W2_UpdraftHelixA" }
		local cols = { P.Wing, P.Cyan, P.Wing, P.Cyan }
		for i = 1, (if ctx.low then 2 else 4) do
			helix[i] = mk("Helix", keys[i], cols[i], Enum.Material.Neon, mask)
		end
	end
	local function updHelix(t: number)
		local o: Vector3 = ctx.origin + Vector3.new(0, 0.05, 0)
		local fadeOut = seg(t, LAUNCH, LAUNCH + 0.5)
		for i = 1, 4 do
			local m = helix[i]
			if m then
				local late = HLATE[i]
				local tau = math.max(0, t - 0.3 - late)
				local spin = (if i % 2 == 1 then 1 else -1.3) * (4 * i + 10 * tau + 14 * tau * tau)
					+ (if i > 2 then 3.1 else 0)
				local rise = seg(t, 0.3 + late, LAUNCH)
				local tr = lerp(lerp(1, 0.15, outQuart(seg(t, 0.3 + late, 0.45 + late))), 1, fadeOut)
				put(
					m,
					CFrame.new(o) * CFrame.Angles(0, spin, 0),
					Vector3.new(HWIDTH[i], lerp(0.4, HHIGH[i], rise), HWIDTH[i]),
					if t < 0.3 + late then 1 else tr,
					(if i % 2 == 1 then P.Wing else P.Cyan):Lerp(P.Ice, rise * 0.3)
				)
			end
		end
	end

	-- ===== B3-B5: launch ring, streaks and travelling shadow =====
	local launchRing: Mesh?, shadow: Mesh? = nil, nil
	local streaks: { Mesh? } = {}
	local function initLaunch()
		launchRing = mk("LaunchRing", "W2_FrostRing", P.Ice, Enum.Material.Neon, ctx.texture("FxTex_W2FrostRing"))
		local mask = ctx.texture("FxTex_W2Streak")
		streaks[1] = mk("Streak", "W2_AirStreakArc", P.Ice, Enum.Material.Neon, mask)
		streaks[2] = mk("Streak", "W2_AirStreakArc", P.Cyan, Enum.Material.Neon, mask)
		if not ctx.low then
			streaks[3] = mk("Streak", "W2_AirStreakArc", P.Wing, Enum.Material.Neon, mask)
		end
		shadow = mk("Shadow", "Fx_Orb", P.Scale:Lerp(P.Shadow, 0.4), Enum.Material.SmoothPlastic, nil)
	end
	local function updLaunch(t: number)
		local o: Vector3 = ctx.origin
		if launchRing then
			local u = seg(t, LAUNCH, LAUNCH + 0.3)
			local d = lerp(0.5 * K, 2.2 * K, outExpo(u))
			local tr = lerp(0.05, 1, seg(t, LAUNCH + 0.05, LAND))
			put(
				launchRing,
				CFrame.new(o + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, t * 1.5, 0),
				Vector3.new(d / 10, 1, d / 10),
				if t < LAUNCH then 1 else tr,
				ramp(P.Ice, P.Wing, P.Blue, seg(t, LAUNCH, LAND))
			)
		end
		if t < LAUNCH or t > LAND + 0.08 then
			for _, m in streaks do
				hide(m)
			end
			hide(shadow)
			return
		end
		local body, dy, u = bodyAt(t)
		local dir = flatDir()
		local trip = (ctx.landing - ctx.origin) * Vector3.new(1, 0, 1)
		local flat = trip.Magnitude
		-- analytic tangent: horizontal speed along the lane plus the arc's vertical speed
		local tangent = dir * (flat / TRIP) + Vector3.new(0, 19.6 * (1 - 2 * u) / TRIP, 0)
		if tangent.Magnitude < 0.01 then
			tangent = Vector3.yAxis
		end
		local back = -tangent.Unit
		local up = Vector3.yAxis - back * Vector3.yAxis:Dot(back)
		up = if up.Magnitude < 0.01 then Vector3.xAxis else up.Unit
		local tip = body + Vector3.new(0, 3 + dy, 0)
		local thin = 1 - 0.5 * seg(t, 1.22, LAND) -- B5: the streak tightens as the shadow reaches the marker
		local shorten = 1 - 0.3 * seg(t, 1.22, LAND)
		local length = math.clamp(flat * 1.2 + 8, 11, 20) / 6.4
		local fadeIn = 0.25 * (1 - seg(t, LAUNCH, LAUNCH + 0.04))
		local fadeOut = seg(t, 1.36, LAND + 0.08)
		local widths = { 2.4, 1.6, 1.2 }
		local rolls = { 0, 0.7, -0.75 }
		local lens = { 1, 0.8, 0.65 }
		local tint = { ramp(P.Wing, P.Cyan, P.Blue, u), P.Cyan:Lerp(P.Wing, u), P.Cyan:Lerp(P.Blue, u) }
		for i = 1, 3 do
			put(
				streaks[i],
				CFrame.fromMatrix(tip, back, up) * CFrame.Angles(rolls[i], 0, 0),
				Vector3.new(length * lens[i] * shorten, widths[i] * thin, widths[i] * thin),
				0.04 + 0.96 * math.max(fadeIn, fadeOut) + 0.06 * (i - 1),
				tint[i]
			)
		end
		if shadow then
			local apex = 1 - (2 * u - 1) ^ 2
			local d = K * 1.5 * (0.65 + 0.35 * (1 - apex))
			local yaw = math.atan2(-dir.X, -dir.Z)
			local tr = lerp(0.6, 0.15 + 0.3 * apex, seg(t, LAUNCH, LAUNCH + 0.03))
			local at = Vector3.new(body.X, body.Y + 0.05, body.Z)
			put(
				shadow,
				CFrame.new(at) * CFrame.Angles(0, yaw, 0),
				Vector3.new(
					d / shadow.base.X,
					if shadow.base.Y > 0.5 then 0.04 / shadow.base.Y else 1,
					d * 0.8 / shadow.base.Z
				),
				tr + seg(t, LAND, LAND + 0.08) * (1 - tr)
			)
		end
	end

	-- ===== B6-B7: landing spikes, shards, rings, ground crack, light =====
	type Spike = { m: Mesh?, at: Vector3, tilt: CFrame, size: number, delay: number, k: number }
	local spikes: { Spike } = {}
	type Shard = { m: Mesh?, p0: Vector3, v: Vector3, axis: Vector3, spin: number, size: number }
	local shards: { Shard } = {}
	local shock: Mesh?, crack: Mesh? = nil, nil
	local function initLand()
		local dir = flatDir()
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local l: Vector3 = ctx.landing
		-- two side fans, central silhouette clear; unequal lengths, offsets and tilts. The first three are the Low set.
		local plan = {
			{ side = 1, lat = 2.6, fwd = -0.8, tilt = 22, key = "L", size = 1.0, delay = 0, color = P.Wing },
			{ side = -1, lat = 3.0, fwd = 0.6, tilt = 26, key = "M", size = 1.05, delay = 0.02, color = P.Cyan },
			{ side = 1, lat = 3.6, fwd = 0.7, tilt = 40, key = "S", size = 1.1, delay = 0.04, color = P.Cyan },
			{ side = -1, lat = 3.8, fwd = -1.0, tilt = 35, key = "L", size = 0.85, delay = 0.03, color = P.Cyan },
			{ side = 1, lat = 4.2, fwd = 1.4, tilt = 48, key = "M", size = 0.8, delay = 0.05, color = P.Cyan },
			{ side = -1, lat = 2.5, fwd = 1.5, tilt = 30, key = "S", size = 1.0, delay = 0.06, color = P.Cyan },
		}
		for i, s in plan do
			if ctx.low and i > 3 then
				break
			end
			local at = l + side * (s.side * s.lat * 1.8) + dir * (s.fwd * 1.8) + Vector3.new(0, 0.02, 0)
			table.insert(spikes, {
				m = mk("Spikes", "W2_FloorSpike" .. s.key, s.color, Enum.Material.Neon, nil),
				k = if s.key == "L" then 2.0 elseif s.key == "M" then 2.2 else 3.0,
				at = at,
				tilt = CFrame.fromAxisAngle(dir, s.side * math.rad(s.tilt))
					* CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
				size = s.size,
				delay = s.delay,
			})
		end
		local shardKeys = {
			"W2_ShellShardA",
			"W2_ShellShardB",
			"W2_ShellShardC",
			"W2_ShellShardD",
			"W2_ShellShardA",
			"W2_ShellShardC",
		}
		local shardColors = { P.Ice, P.Wing, P.Ice, P.Cyan, P.Ice, P.Wing }
		for i = 1, (if ctx.low then 3 else 5) do
			local a = rng:NextNumber(0, 6.28)
			local h = rng:NextNumber(6, 11)
			table.insert(shards, {
				m = mk("Shards", shardKeys[i], shardColors[i], Enum.Material.Neon, nil),
				p0 = l + Vector3.new(math.cos(a) * 1.5, 0.6, math.sin(a) * 1.5),
				v = Vector3.new(math.cos(a) * h, rng:NextNumber(10, 15), math.sin(a) * h),
				axis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit,
				spin = rng:NextNumber(6, 12) * (if i % 2 == 0 then 1 else -1),
				size = rng:NextNumber(0.9, 1.4),
			})
		end
		shock = mk("ShockRing", "W2_FrostRing", P.Ice, Enum.Material.Neon, ctx.texture("FxTex_W2FrostRing"))
		if not ctx.low and ctx.visible("Light") then
			local part = Instance.new("Part")
			part.Name = "DiveLight"
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow =
				true, false, false, false, false
			part.Transparency = 1
			part.Size = Vector3.one * 0.2
			part.Position = l + Vector3.new(0, 2.5, 0)
			local pl = Instance.new("PointLight")
			pl.Color, pl.Range, pl.Brightness, pl.Shadows = P.Ice, 14, 0, false
			pl.Parent = part
			part.Parent = ctx.folder
			lightPart, light = ctx.own(part), pl
		end
	end
	local function updLand(t: number)
		local l: Vector3 = ctx.landing
		local age = t - R0
		local fall = seg(t, 1.9, FADE_END)
		for _, s in spikes do
			local g = outQuart(seg(t, SP0 + s.delay, SP0 + s.delay + 0.12))
			local w = s.size * s.k * (0.6 + 0.4 * g)
			put(
				s.m,
				CFrame.new(s.at) * s.tilt,
				Vector3.new(w, s.size * s.k * g * (1 - 0.4 * fall), w),
				if t < SP0 + s.delay then 1 else lerp(0.12, 1, fall)
			)
		end
		for _, s in shards do
			local tau = math.max(0, age)
			local pos = s.p0 + s.v * tau + Vector3.new(0, -24 * tau * tau, 0)
			put(
				s.m,
				CFrame.new(pos) * CFrame.fromAxisAngle(s.axis, s.spin * tau),
				Vector3.one * s.size,
				if age < 0 or age > 0.8 then 1 else lerp(0.05, 1, seg(age, 0.55, 0.8))
			)
		end
		local function lingerTr(a: number, b: number): number
			return if t < 1.6 then lerp(a, b, seg(t, R0, 1.6)) else lerp(b, 1, seg(t, 1.6, FADE_END))
		end
		if shock then
			local d = lerp(0.7 * K, 2.3 * K, outExpo(seg(t, R0, R0 + 0.35)))
			put(
				shock,
				CFrame.new(l + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, t * 0.9, 0),
				Vector3.new(d / 10, 1, d / 10),
				if t < R0 then 1 else floorT(lingerTr(0.05, 0.25)),
				ramp(P.Ice, P.Wing, P.Blue, seg(t, R0, FADE_END))
			)
		end
		if crack then
			local d = K * 2.1 * lerp(0.8, 1, outQuart(seg(t, R0, R0 + 0.1)))
			put(
				crack,
				CFrame.new(l + Vector3.new(0, 0.06, 0)),
				Vector3.new(d / 10, 1, d / 10),
				if t < R0 then 1 else floorT(lingerTr(0.15, 0.3)),
				P.Wing:Lerp(P.Cyan, seg(t, R0, FADE_END))
			)
		end
		if light then
			local u = seg(t, LAND, LAND + 0.18)
			if u >= 1 and lightPart then
				light.Brightness = 0
				light.Enabled = false
			else
				light.Brightness = if t < LAND then 0 else 1.2 * (1 - u) ^ 2
			end
		end
	end

	-- ===== emitter beats =====
	-- The board is watched from about 50 studs: scale particle size, speed and shape radius up.
	local function fire(name: string, at: Vector3, layer: any)
		if layer.size then
			local out = {}
			for i, e in layer.size do
				out[i] = { e[1], e[2] * 1.8 }
			end
			layer.size = out
		end
		local sp = layer.speed
		if type(sp) == "number" then
			layer.speed = sp * 1.4
		elseif sp then
			layer.speed = { sp[1] * 1.4, sp[2] * 1.4 }
		end
		if layer.shapeRadius then
			layer.shapeRadius *= 1.8
		end
		ctx.emit(name, CFrame.new(at), { layer })
	end

	local function beat1()
		local o: Vector3 = ctx.origin + Vector3.new(0, 0.3, 0)
		fire("FootMist", o, {
			texture = "FxTex_W2ColdMist",
			burst = 8,
			rate = 14,
			window = { 0, 0.25 },
			lifetime = { 0.2, 0.25 },
			speed = { 1.5, 3.2 },
			rotation = { -180, 180 },
			rotSpeed = { -40, 40 },
			spread = 12,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			shapeRadius = 3.5,
			accel = Vector3.new(0, 0.6, 0),
			color = { { 0, P.Shadow }, { 0.5, smokeMid }, { 1, P.Shadow } },
			size = { { 0, 0.6 }, { 0.4, 1.6 }, { 1, 2.2 } },
			transparency = { { 0, 0.7 }, { 0.2, 0.4 }, { 1, 1 } },
			lightEmission = 0,
		})
		fire("FootChips", o, {
			texture = "FxTex_W2IceSpark",
			burst = 6,
			lifetime = { 0.25, 0.4 },
			speed = { 3, 6 },
			rotation = { -35, 35 },
			rotSpeed = { -60, 60 },
			spread = 70,
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			size = { { 0, 0.25 }, { 0.3, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			lightEmission = 0.6,
			spark = true,
			low = "skip",
		})
		fire("MarkerGlints", ctx.landing + Vector3.new(0, 0.2, 0), {
			texture = "FxTex_W2IceGlint",
			burst = 1,
			rate = 7,
			window = { 0, 0.8 },
			lifetime = { 0.4, 0.5 },
			speed = { 4, 6 },
			rotation = { -20, 20 },
			rotSpeed = { -30, 30 },
			spread = 12,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeRadius = 3.6,
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			size = { { 0, 0.1 }, { 0.3, 0.55 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			lightEmission = 1,
			spark = true,
		})
	end

	local function beat2()
		local o: Vector3 = ctx.origin + Vector3.new(0, 0.6, 0)
		fire("UpdraftWind", o, {
			texture = "FxTex_W2ShardA",
			burst = 1,
			rate = 20,
			window = { 0, 0.3 },
			lifetime = { 0.15, 0.2 },
			speed = { 5, 9 },
			rotation = { -35, 35 },
			rotSpeed = { -90, 90 },
			spread = 40,
			color = { { 0, P.Ice }, { 0.5, P.Cyan }, { 1, P.Wing } },
			size = { { 0, 0.3 }, { 0.3, 0.7 }, { 1, 0.05 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			lightEmission = 0.7,
			spark = true,
		})
		fire("ChargeGlow", ctx.origin + Vector3.new(0, 3.2, 0), {
			texture = "FxTex_W2SoftGlow",
			burst = 1,
			lifetime = 0.45,
			speed = 0,
			size = { { 0, 0.5 }, { 0.7, 3.2 }, { 1, 3.8 } },
			transparency = { { 0, 1 }, { 0.5, 0.35 }, { 1, 1 } },
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			lightEmission = 1,
			flash = true,
			low = "skip",
		})
	end

	local function beat3()
		local o: Vector3 = ctx.origin + Vector3.new(0, 0.3, 0)
		fire(
			"LaunchBurst",
			o,
			sheet({
				texture = "FxTex_W2GroundFrost",
				burst = 1,
				lifetime = 0.3,
				speed = 0,
				rotation = { -25, 25 },
				size = { { 0, 2 }, { 0.35, 4.5 }, { 1, 5.2 } },
				transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
				color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
				lightEmission = 1,
				flash = true,
			}, "FxTex_W2GroundFrostSheet", "Grid4x4", 40)
		)
		fire("LaunchPuffs", o, {
			texture = "FxTex_W2ColdMist",
			burst = 3,
			lifetime = { 0.25, 0.3 },
			speed = { 3, 6 },
			rotation = { -180, 180 },
			rotSpeed = { -50, 50 },
			spread = 85,
			color = { { 0, P.Shadow }, { 0.5, smokeMid }, { 1, P.Shadow } },
			size = { { 0, 0.8 }, { 0.5, 1.8 }, { 1, 2.6 } },
			transparency = { { 0, 0.7 }, { 0.3, 0.5 }, { 1, 1 } },
			lightEmission = 0,
		})
		fire("LaunchChips", o, {
			texture = "FxTex_W2ShardB",
			burst = 8,
			lifetime = { 0.2, 0.28 },
			speed = { 6, 11 },
			rotation = { -90, 90 },
			rotSpeed = { -200, 200 },
			spread = 75,
			accel = Vector3.new(0, -14, 0),
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			size = { { 0, 0.3 }, { 0.4, 0.4 }, { 1, 0.05 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			lightEmission = 0.5,
			spark = true,
			low = "skip",
		})
		fire("LaunchGlints", ctx.origin + Vector3.new(0, 1.5, 0), {
			texture = "FxTex_W2IceGlint",
			burst = 5,
			lifetime = { 0.15, 0.25 },
			speed = { 4, 9 },
			rotation = { -20, 20 },
			spread = 25,
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			size = { { 0, 0.2 }, { 0.3, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			lightEmission = 1,
			spark = true,
			low = "skip",
		})
	end

	local function beat6()
		local l: Vector3 = ctx.landing + Vector3.new(0, 0.3, 0)
		fire(
			"LandFlash",
			l + Vector3.new(0, 1.2, 0),
			sheet({
				texture = "FxTex_W2ImpactFlash",
				burst = 1,
				lifetime = 0.12,
				speed = 0,
				rotation = { -20, 20 },
				size = { { 0, 3 }, { 0.4, 4 }, { 1, 4.5 } },
				transparency = { { 0, 0.3 }, { 0.4, 0.5 }, { 1, 1 } },
				color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
				lightEmission = 1,
				flash = true,
			}, "FxTex_W2ImpactFlashSheet", "Grid2x2", 33)
		)
		fire(
			"LandBurst",
			l,
			sheet({
				texture = "FxTex_W2FrostBurst",
				burst = 1,
				lifetime = 0.32,
				speed = 0,
				rotation = { -30, 30 },
				size = { { 0, 4 }, { 0.5, 10 }, { 1, 12 } },
				transparency = { { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } },
				color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
				lightEmission = 1,
			}, "FxTex_W2FrostBurstSheet", "Grid4x4", 40)
		)
		-- dark smoke under the bright glow; the same layer carries the B7 residue and is gone by 2.0 s
		fire(
			"LandMist",
			l,
			sheet({
				texture = "FxTex_W2ColdMist",
				burst = 5,
				rate = 20,
				window = { 0.05, 0.45 },
				lifetime = { 0.2, 0.3 },
				speed = { 2, 5 },
				rotation = { -180, 180 },
				rotSpeed = { -40, 40 },
				spread = 80,
				color = { { 0, P.Shadow }, { 0.5, smokeMid }, { 1, P.Shadow } },
				size = { { 0, 1.4 }, { 0.5, 2.8 }, { 1, 3.6 } },
				transparency = { { 0, 0.6 }, { 0.4, 0.45 }, { 1, 1 } },
				lightEmission = 0,
			}, "FxTex_W2ColdMistSheet", "Grid4x4", 30)
		)
		fire("LandChips", l, {
			texture = "FxTex_W2ShardA",
			burst = 20,
			lifetime = { 0.35, 0.55 },
			speed = { 7, 15 },
			rotation = { -90, 90 },
			rotSpeed = { -300, 300 },
			spread = 60,
			accel = Vector3.new(0, -30, 0),
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			size = { { 0, 0.28 }, { 0.5, 0.9 }, { 1, 0.1 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			lightEmission = 0.5,
			spark = true,
			low = "skip",
		})
		fire("LandSparkles", l, {
			texture = "FxTex_W2IceSpark",
			burst = 6,
			rate = 12,
			window = { 0.1, 0.38 },
			lifetime = { 0.2, 0.26 },
			speed = { 1, 3 },
			rotation = { -35, 35 },
			spread = 90,
			accel = Vector3.new(0, 4, 0),
			color = { { 0, P.Ice }, { 0.5, P.Wing }, { 1, P.Blue } },
			size = { { 0, 0.1 }, { 0.3, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			lightEmission = 1,
			spark = true,
			low = "skip",
		})
	end

	local function due(beat: number, t: number, needsCast: boolean): boolean
		return t >= beat and t - beat <= STALE and (not needsCast or ctx.casted == true)
	end

	return function(t: number, _dt: number)
		if dead() then
			for _, m in meshes do
				hide(m)
			end
			return
		end
		if not flags.b1 then
			flags.b1 = true
			initMarker()
			if due(0, t, false) then
				beat1()
			end
		end
		if not flags.h and t >= 0.3 then
			flags.h = true
			initHelix()
		end
		if not flags.b2 and t >= 0.5 then
			flags.b2 = true
			if due(0.5, t, false) then
				beat2()
			end
		end
		if not flags.b3 and due(LAUNCH, t, false) then
			flags.b3 = true
			initLaunch()
			beat3()
		end
		if not flags.m6 and ctx.casted == true and t >= SP0 and t - SP0 <= STALE + 0.07 then
			flags.m6 = true
			initLand()
		end
		if not flags.b6 and due(LAND, t, true) then
			flags.b6 = true
			beat6()
			ctx.pulse(0.4)
		end
		updMarker(t)
		updHelix(t)
		if flags.b3 then
			updLaunch(t)
		end
		if flags.m6 then
			updLand(t)
		end
	end
end
