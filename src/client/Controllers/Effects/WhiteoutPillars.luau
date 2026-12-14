-- Blizzard Shaman "Whiteout Pillars" (World 2 boss ability). Client-only art; no gameplay, damage or rewards depend on it.
-- One module, two hosts (see FrostHosts): ctx.kind == "Cast" runs the clip (B1 marker, B2 staff charge, B3 projection,
-- B4 impact, B10 fizzle); ctx.kind == "Pillar" is the persistent pillar (B4 rise, B5 links, B6 counter, B7 hits,
-- B8 shatter, B9 link drop). The pillar never reads ctx.model / ctx.rig, so it survives the Shaman (B11) and ends at
-- match end through Player.Clear (B12). Layer keys for ctx.visible / lab solo are listed in _job/WhiteoutPillars/layers.json.
local Meshes = require(script.Parent.FxMeshes)

local UP = Vector3.yAxis
local BOSS_H = 9.57 -- Shaman height to pom (asbuilt.json)
local CRYSTAL = Vector3.new(0.107, 4.03, -1.009) -- crystal head in HandS part space (staff axis at rest, rig.json pivot)
local TAU = math.pi * 2

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function quartOut(u: number): number
	return 1 - (1 - clamp01(u)) ^ 4
end

local function backOut(u: number): number
	u = clamp01(u) - 1
	return 1 + 2.2 * u ^ 3 + 1.2 * u ^ 2
end

local function ramp(a: Color3, b: Color3, c: Color3)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

local function native(key: string): Vector3
	return Meshes[key].Size
end

-- Flat look toward the camera (yaw only) from pos; plate and pillar front are local -Z.
local function faceCamera(pos: Vector3): (CFrame, Vector3)
	local cam = workspace.CurrentCamera
	local flat = if cam
		then Vector3.new(cam.CFrame.Position.X - pos.X, 0, cam.CFrame.Position.Z - pos.Z)
		else Vector3.zAxis
	if flat.Magnitude < 0.1 then
		flat = Vector3.zAxis
	end
	flat = flat.Unit
	return CFrame.lookAt(pos, pos + flat), flat
end

-- AirStreakArc: tip at the pivot, tail along local +X, so local X points opposite to travel.
local function streakCF(tip: Vector3, dir: Vector3, scale: number): CFrame
	local xv = -dir.Unit
	local yv = (UP - xv * xv:Dot(UP))
	yv = if yv.Magnitude < 1e-3 then Vector3.zAxis else yv.Unit
	local cf = CFrame.fromMatrix(tip, xv, yv, xv:Cross(yv))
	return cf * CFrame.new(3.2 * scale, 0.2127 * scale, 0)
end

local function place(part: BasePart?, cf: CFrame, size: Vector3, tr: number)
	if part then
		part.Size = size
		part.CFrame = cf
		part.Transparency = math.clamp(tr, 0, 1)
	end
end

-- Flat mesh lying on the floor: ground-centre pivot, diameter in studs.
local function flatRing(part: BasePart?, key: string, pos: Vector3, diameter: number, spin: number, tr: number)
	if part then
		local h = native(key).Y
		place(
			part,
			CFrame.new(pos + Vector3.new(0, h / 2 + 0.04, 0)) * CFrame.Angles(0, spin, 0),
			Vector3.new(diameter, h, diameter),
			tr
		)
	end
end

local function skin(part: BasePart?, uri: string)
	if part and part:IsA("MeshPart") then
		part.TextureID = uri
	end
end

------------------------------------------------------------------------------------------------------ Cast host

local function buildCast(ctx: any)
	local pal = ctx.palette
	local Neon, Glass = Enum.Material.Neon, Enum.Material.Glass
	local hand = ctx.rig and ctx.rig.motors and ctx.rig.motors.HandS and ctx.rig.motors.HandS.Part1
	local terrain = workspace.Terrain

	local function crystalPos(): Vector3
		if hand and hand.Parent then
			return hand.CFrame:PointToWorldSpace(CRYSTAL)
		end
		local pivot = if ctx.model and ctx.model.Parent then ctx.model:GetPivot().Position else ctx.origin
		return pivot + Vector3.new(0, 7.8, 0)
	end

	local function mk(layer: string, key: string, color: Color3, material: Enum.Material, mask: string)
		local part = ctx.mesh(layer, key, color, material)
		skin(part, if mask ~= "" then ctx.texture(mask) else "")
		return part
	end

	-- Texture keys with a sheet fall back to the static sprite when the sheet is not uploaded.
	local function sheetOr(sheet: string, static: string): (string, any)
		if ctx.texture(sheet) ~= "" then
			return sheet, { layout = "Grid4x4", mode = "OneShot", fps = 40 }
		end
		return static, nil
	end

	local marker, summon, impactRing, streak, helixA, helixB
	local orbit, projA0, projA1, projBeam = {}, nil, nil, nil
	local rays = {}
	local built, helicesBuilt, streakBuilt = false, false, false
	local seen = 0
	local fizzleRing, fizzlePos
	local socketPos: Vector3? = nil
	local chargeFired, impactFired, fizzleFired = false, false, false
	local streakFrom: Vector3? = nil
	local light: PointLight? = nil
	local lightAtt: Attachment? = nil
	local lightOnSocket = false

	local function fl(tr: number): number
		return if ctx.reduced then math.max(tr, 0.4) else tr
	end

	local function buildMarker()
		built = true
		seen = ctx.age()
		marker = mk("FloorMarker", "W2_FrostRing", pal.Ice, Neon, "FxTex_W2FrostRing")
		summon = mk("SummonRing", "W2_SummonRing", pal.Ice, Neon, "FxTex_W2SummonRing")
		impactRing = mk("ImpactRing", "W2_DestinationRing", pal.Bright, Neon, "FxTex_W2FrostRing")
		if not ctx.low then
			for i, key in { "W2_FloorSpikeS", "W2_FloorSpikeM" } do
				rays[i] = mk("SocketRays", key, pal.Bright, Glass, "")
			end
		end
	end

	local function buildHelices()
		helicesBuilt = true
		if ctx.low then
			return
		end
		helixA = mk("CastHelixA", "W2_UpdraftHelixA", pal.Ice, Neon, "FxTex_W2Updraft")
		helixB = mk("CastHelixB", "W2_UpdraftHelixB", pal.Bright, Neon, "FxTex_W2Updraft")
		for i, key in { "W2_ShellShardA", "W2_ShellShardC", "W2_ShellShardD" } do
			orbit[i] = mk("StaffShards", key, pal.Bright, Glass, "")
		end
	end

	local function setLight(parent: Attachment, range: number, brightness: number)
		if not light then
			return
		end
		if light.Parent ~= parent then
			light.Parent = parent
		end
		light.Range = range
		light.Brightness = brightness
		light.Enabled = brightness > 0.01
	end

	local function stepLight(t: number)
		if ctx.low or not ctx.visible("StaffLight") then
			return
		end
		if not light then
			lightAtt = ctx.own(Instance.new("Attachment"))
			lightAtt.Parent = if hand then hand else terrain
			lightAtt.Position = if hand then CRYSTAL else Vector3.zero
			light = ctx.own(Instance.new("PointLight"))
			light.Name = "WhiteoutLight"
			light.Shadows = false
			light.Color = pal.Ice
			light.Enabled = false
			light.Parent = lightAtt
		end
		if not impactFired or not socketPos then
			local g = quartOut((t - 0.12) / 0.88)
			if hand == nil and lightAtt then
				lightAtt.WorldPosition = crystalPos()
			end
			if t < 1.0 then
				setLight(lightAtt :: Attachment, 5.3 * g, 1.4 * g)
			else
				setLight(lightAtt :: Attachment, 0, 0)
			end
			return
		end
		if not lightOnSocket then
			lightOnSocket = true
			local a = ctx.own(Instance.new("Attachment"))
			a.Parent = terrain
			a.WorldPosition = (socketPos :: Vector3) + Vector3.new(0, 2, 0)
			lightAtt = a
		end
		local u = clamp01((t - 1.0) / 0.15)
		setLight(lightAtt :: Attachment, 9.5 * (0.4 + 0.6 * quartOut(u)), 3 * (1 - u) ^ 2)
	end

	local function fireCharge(t: number)
		chargeFired = true
		if t > 0.9 then
			return
		end
		local anchor = if hand and hand.Parent then hand else nil
		local off = if anchor then { CRYSTAL.X, CRYSTAL.Y, CRYSTAL.Z } else nil
		local cf = CFrame.new(crystalPos())
		local function lay(layer: any)
			layer.attOffset = off
			return layer
		end
		ctx.emit("StaffCharge", cf, {
			lay({ -- cold diffuse puff under the glow (dark -> blue), alpha blended
				texture = "FxTex_W2ColdMist",
				burst = 1,
				rate = 8,
				window = { 0.1, 1.0 },
				lifetime = { 0.4, 0.6 },
				speed = { 0.3, 1.2 },
				spread = 180,
				rotation = { 0, 360 },
				rotSpeed = { -30, 30 },
				color = ramp(pal.Counter, pal.Blue, pal.Scarf),
				size = { { 0, 1.2 }, { 0.4, 2.8 }, { 1, 3.4 } },
				transparency = { { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } },
				lightEmission = 0.1,
				zOffset = -0.5,
				low = "skip",
			}),
			lay({ -- bright crystal halo, .38H wide, grows with the charge
				texture = "FxTex_W2SoftGlow",
				burst = 1,
				rate = 10,
				window = { 0.1, 1.0 },
				lifetime = { 0.45, 0.6 },
				speed = 0,
				color = ramp(pal.Ice, pal.Bright, pal.Blue),
				size = { { 0, 1.2 }, { 0.35, 5.6 }, { 1, 4.4 } },
				transparency = { { 0, 0.9 }, { 0.2, 0.35 }, { 1, 1 } },
				lightEmission = 1,
				tween = { Rate = { { 0.1, 4 }, { 1.0, 14 } } },
				flash = true,
			}),
			lay({ -- organic snow flecks spiralling up
				texture = "FxTex_W2Snowflake",
				burst = 1,
				rate = 13,
				window = { 0.18, 1.0 },
				lifetime = { 0.28, 0.4 },
				speed = { 1, 3.5 },
				spread = 180,
				accel = Vector3.new(0, 5, 0),
				rotation = { 0, 360 },
				rotSpeed = { -120, 120 },
				color = ramp(pal.Bright, pal.Ice, pal.Blue),
				size = { { 0, 0.15 }, { 0.25, 0.7 }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				lightEmission = 0.6,
				spark = true,
				low = "skip",
			}),
		}, anchor)
	end

	local function fireImpact(at: Vector3)
		local flashKey, flipbook = sheetOr("FxTex_W2ImpactFlashSheet", "FxTex_W2ImpactFlash")
		ctx.emit("ImpactBurst", CFrame.new(at + Vector3.new(0, 0.3, 0)), {
			{ -- low angular fan flash (.13 s class), first frame visible
				texture = flashKey,
				flipbook = flipbook,
				burst = 1,
				lifetime = { 0.16, 0.22 },
				speed = 0,
				rotation = { -20, 20 },
				color = ramp(pal.Rim, pal.Bright, pal.Ice),
				size = { { 0, 2.4 }, { 0.3, 6.5 }, { 1, 7.5 } },
				transparency = { { 0, 0.15 }, { 0.6, 0.5 }, { 1, 1 } },
				lightEmission = 1,
				flash = true,
			},
			{ -- ice chips (rhombi) thrown to ~.4H, fall under gravity
				texture = "FxTex_W2ShardA",
				burst = 8,
				lifetime = { 0.25, 0.45 },
				speed = { 6, 14 },
				spread = 70,
				accel = Vector3.new(0, -22, 0),
				rotation = { 0, 360 },
				rotSpeed = { -300, 300 },
				color = ramp(pal.Rim, pal.Ice, pal.Blue),
				size = { { 0, 0.45 }, { 0.3, 0.7 }, { 1, 0.1 } },
				transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
				lightEmission = 0.4,
			},
			{ -- dark puff the bright layers sit on
				texture = "FxTex_W2ColdMist",
				burst = 3,
				lifetime = { 0.5, 0.8 },
				speed = { 1.5, 4 },
				spread = 80,
				rotation = { 0, 360 },
				rotSpeed = { -40, 40 },
				color = ramp(pal.Counter, pal.Blue, pal.Counter),
				size = { { 0, 1 }, { 0.5, 3.2 }, { 1, 4 } },
				transparency = { { 0, 0.4 }, { 0.6, 0.7 }, { 1, 1 } },
				lightEmission = 0,
				spark = true,
				low = "skip",
			},
		})
	end

	local function fireFizzle(at: Vector3)
		ctx.emit("FizzleSparks", CFrame.new(at + Vector3.new(0, 0.5, 0)), {
			{
				texture = "FxTex_W2IceSpark",
				burst = 4,
				lifetime = { 0.1, 0.16 },
				speed = { 2, 5 },
				spread = 180,
				rotation = { 0, 360 },
				color = ramp(pal.Violet, pal.Scarf, pal.Counter),
				size = { { 0, 0.25 }, { 1, 0 } },
				transparency = { { 0, 0.3 }, { 1, 1 } },
				lightEmission = 0.6,
				spark = true,
			},
			{
				texture = "FxTex_W2ColdMist",
				burst = 2,
				lifetime = { 0.4, 0.6 },
				speed = { 0.5, 1.5 },
				spread = 90,
				color = ramp(pal.Counter, pal.Scarf, pal.Counter),
				size = { { 0, 0.8 }, { 1, 2.8 } },
				transparency = { { 0, 0.5 }, { 1, 1 } },
				lightEmission = 0.1,
			},
		})
	end

	local function hideAll()
		for _, p in { marker, summon, impactRing, streak, helixA, helixB } do
			p.Transparency = 1
		end
		for _, p in rays do
			p.Transparency = 1
		end
	end

	return function(t: number, _dt: number)
		socketPos = ctx.socket
		local socket: Vector3? = socketPos
		local d = ctx.diameter or 4
		if not chargeFired then
			fireCharge(t)
		end
		if not helicesBuilt then
			buildHelices()
		end
		if socket and not built and t < 2.0 then
			buildMarker()
		end

		-- Impact: only after the server cast flag and the 1.0 s clock, never stale.
		if not impactFired and ctx.casted and t >= 1 then
			impactFired = true
			if t <= 1.2 then
				if socket then
					fireImpact(socket)
					ctx.pulse(0.7)
				elseif not fizzleFired then
					fizzleFired = true
					local root = if ctx.model and ctx.model.Parent then ctx.model:GetPivot() else CFrame.new(ctx.origin)
					local ahead = root.Position + root.LookVector * 6
					fizzlePos = Vector3.new(ahead.X, ctx.origin.Y, ahead.Z)
					fizzleRing = mk("FizzleRing", "W2_FrostRing", pal.Violet, Neon, "FxTex_W2FrostRing")
					fireFizzle(fizzlePos)
				end
			end
		end
		stepLight(t)
		if fizzleRing and fizzlePos then
			local fu = clamp01((t - 1.0) / 0.6)
			flatRing(fizzleRing, "W2_FrostRing", fizzlePos, 1 + 2.2 * quartOut(fu), 0, fl(0.2 + 0.8 * fu))
		end

		-- B1 floor target marker, double ring, rays; retires after the pillar rises (host owns the persistent ring).
		if built and socket then
			local fadeIn = clamp01((t - seen) / 0.15)
			local fadeOut = 1 - clamp01((t - 1.7) / 0.25)
			local a = fadeIn * fadeOut
			local pulse = 0.8 + 0.2 * math.sin(t * 9)
			local dia = math.max(d * 1.5, 9) * (0.65 + 0.35 * quartOut(t - seen))
			flatRing(marker, "W2_FrostRing", socket, dia * 0.64, -t * 1.1, fl(1 - 0.9 * a * pulse))
			flatRing(summon, "W2_SummonRing", socket, dia * 0.94, t * 1.6, fl(1 - 0.95 * a))

			local rayA = fadeIn * (1 - clamp01((t - 0.95) / 0.1))
			for i, ray in rays do
				local ang = (i - 1) * TAU / 2 + t * 0.6
				local grow = clamp01(t / 0.3) * (0.7 + 0.5 * math.sin(t * 8 + i * 2))
				local sy = 4 * grow / native("W2_FloorSpikeS").Y
				local base = socket + Vector3.new(math.cos(ang) * d * 0.36, 0.04, math.sin(ang) * d * 0.36)
				place(
					ray,
					CFrame.new(base + Vector3.new(0, 0.645 * sy * native("W2_FloorSpikeS").Y, 0)),
					Vector3.new(0.5, 4 * grow + 0.05, 0.5),
					1 - 0.55 * rayA
				)
			end
			-- B4 expanding flash ring (<= 4 studs across), then retired
			local u = clamp01((t - 1.0) / 0.5)
			if impactFired and u < 1 then
				flatRing(
					impactRing,
					"W2_DestinationRing",
					socket,
					math.max(d * 2, 9) * (0.4 + 0.6 * quartOut(u)),
					0,
					fl(0.2 + 0.8 * u)
				)
			elseif impactRing then
				impactRing.Transparency = 1
			end
		elseif built then
			hideAll()
		end

		for i, sh in orbit do
			local ang = t * 7 + i * TAU / 3
			local r = 1.2 + 0.5 * math.sin(t * 3 + i)
			local c = crystalPos() + Vector3.new(math.cos(ang) * r, 0.6 * math.sin(t * 3 + i), math.sin(ang) * r)
			local al = clamp01((t - 0.1) / 0.2) * (1 - clamp01((t - 1.0) / 0.1))
			place(sh, CFrame.new(c) * CFrame.Angles(t * 3, t * 4 + i, 0), native(sh.Name) * 0.9, 1 - 0.85 * al)
		end
		-- B2 swirl ribbons around the caster, rising and fading before the cast
		if helixA and helixB then
			local root = if ctx.model and ctx.model.Parent then ctx.model:GetPivot().Position else ctx.origin
			local base = Vector3.new(root.X, ctx.origin.Y + 0.1, root.Z)
			local u = clamp01((t - 0.05) / 1.1)
			local a = math.sin(math.pi * u)
			local function band(
				part: BasePart,
				key: string,
				dia: number,
				high: number,
				spin: number,
				lift: number,
				alpha: number
			)
				local n = native(key)
				local size = Vector3.new(dia, high, dia)
				local sy = high / n.Y
				place(
					part,
					CFrame.new(base + Vector3.new(0, 2.69 * sy + lift * u, 0)) * CFrame.Angles(0, spin, 0),
					size,
					1 - alpha * a
				)
			end
			band(helixA, "W2_UpdraftHelixA", 5.5, 7, t * 3.2, 1.4, 0.9)
			band(helixB, "W2_UpdraftHelixB", 8, 5.5, -t * 2.4, 0.9, 0.7)
		end

		-- B3 crystal -> socket projection, tip arrives at the socket at 1.0 s
		if t >= 0.8 and t <= 1.12 and socket then
			if not streakBuilt then
				streakBuilt = true
				streak = mk("CastStreak", "W2_AirStreakArc", pal.Ice, Neon, "FxTex_W2Streak")
				streakFrom = crystalPos()
				if ctx.visible("CastStreak") then
					projA0 = ctx.own(Instance.new("Attachment"))
					projA1 = ctx.own(Instance.new("Attachment"))
					projA0.Parent, projA1.Parent = terrain, terrain
					projBeam = ctx.own(Instance.new("Beam"))
					projBeam.Attachment0, projBeam.Attachment1 = projA0, projA1
					projBeam.Color = ColorSequence.new(pal.Ice)
					projBeam.LightEmission, projBeam.LightInfluence = 1, 0
					projBeam.FaceCamera = true
					projBeam.Width0, projBeam.Width1 = 0.9, 0.5
					projBeam.Enabled = false
					projBeam.Parent = ctx.folder
				end
			end
			if streak and streakFrom then
				local target = socket + Vector3.new(0, 1.2, 0)
				local e = clamp01((t - 0.8) / 0.2) ^ 2
				local tip = streakFrom:Lerp(target, e)
				local dir = target - streakFrom
				local aIn, aOut = clamp01((t - 0.8) / 0.04), 1 - clamp01((t - 1.0) / 0.1)
				if projBeam and projA0 and projA1 then
					projA0.WorldPosition = crystalPos()
					projA1.WorldPosition = tip
					projBeam.Transparency = NumberSequence.new(fl(1 - 0.9 * aIn * aOut))
					projBeam.Enabled = true
				end
				place(streak, streakCF(tip, dir, 1.6), native("W2_AirStreakArc") * 1.6, fl(1 - 0.85 * aIn * aOut))
			end
		elseif streak then
			streak.Transparency = 1
			if projBeam then
				projBeam.Enabled = false
			end
		end
	end
end

------------------------------------------------------------------------------------------------------ Pillar host

local PIVOT_BODY = Vector3.new(0.185, 4.09, 0.0985) -- W2_IcePillar pivotToCenter (ground centre pivot)
local RIM_Z = -0.1205

local function stageOf(hits: number): number
	for _, th in { 1, 2, 4, 6, 8, 10 } do
		if hits <= th then
			return th
		end
	end
	return 10
end

local function buildPillar(ctx: any)
	local pal = ctx.palette
	local Neon, Glass = Enum.Material.Neon, Enum.Material.Glass
	local terrain = workspace.Terrain
	local socket: Vector3 = ctx.socket
	local d = ctx.diameter or 4
	local H = if d < 3 then 11 else 15
	local sx = 1.5 * d / 6.99
	local sy = H / 8.18
	local ps = if d < 3 then 1.4 else 1.8 -- counter plate scale
	local frontOff = 0.4 * d
	local nat = native("W2_IcePillar")
	local rng = Random.new(7)
	local linkN = if ctx.low then 2 else 4

	local function mk(layer: string, key: string, color: Color3, material: Enum.Material, mask: string)
		local part = ctx.mesh(layer, key, color, material)
		skin(part, if mask ~= "" then ctx.texture(mask) else "")
		return part
	end

	local body = mk("PillarBody", "W2_IcePillar", pal.Ice, Neon, "")
	local glow = mk("Cracks", "W2_IcePillar", pal.Rim, Neon, "")
	local crackOn = false

	-- Mesh-independent tall cyan light column (a FaceCamera Beam), so the pillar silhouette never depends on the
	-- W2_IcePillar mesh streaming or rendering. Plus straight crack lines whose count grows with each stage.
	local colA0, colA1, colBeam
	local cracks: { any } = {}
	local CRACK_PATHS = {
		{ { 0, 0.95 }, { -0.1, 0.75 }, { 0.05, 0.55 } },
		{ { 0.2, 0.8 }, { 0.3, 0.6 }, { 0.15, 0.4 } },
		{ { -0.25, 0.7 }, { -0.3, 0.45 }, { -0.15, 0.25 } },
		{ { 0, 0.5 }, { 0.1, 0.3 }, { -0.05, 0.12 } },
		{ { 0.3, 0.45 }, { 0.35, 0.2 }, { 0.25, 0.05 } },
		{ { -0.35, 0.35 }, { -0.2, 0.1 }, { -0.3, 0.02 } },
	}
	local CRACK_COUNT = { [10] = 0, [8] = 1, [6] = 2, [4] = 3, [2] = 5, [1] = 6 }
	if ctx.visible("PillarBody") then
		colA0 = ctx.own(Instance.new("Attachment"))
		colA1 = ctx.own(Instance.new("Attachment"))
		colA0.Parent, colA1.Parent = terrain, terrain
		colBeam = ctx.own(Instance.new("Beam"))
		colBeam.Attachment0, colBeam.Attachment1 = colA0, colA1
		colBeam.Color = ColorSequence.new(pal.Ice, pal.Bright)
		colBeam.LightEmission, colBeam.LightInfluence = 1, 0
		colBeam.FaceCamera = true
		colBeam.Width0, colBeam.Width1 = 2.2, 0.8
		colBeam.Transparency = NumberSequence.new(if ctx.reduced then 0.5 else 0.35, 0.25)
		colBeam.Enabled = false
		colBeam.Parent = ctx.folder
	end
	if ctx.visible("Cracks") then
		for i, path in CRACK_PATHS do
			local c = { atts = {}, path = path }
			local beams = {}
			for j = 1, #path do
				local at = ctx.own(Instance.new("Attachment"))
				at.Parent = terrain
				c.atts[j] = at
				if j > 1 then
					local b = ctx.own(Instance.new("Beam"))
					b.Attachment0, b.Attachment1 = c.atts[j - 1], at
					b.Color = ColorSequence.new(pal.Rim)
					b.LightEmission, b.LightInfluence = 1, 0
					b.FaceCamera = true
					b.Width0, b.Width1 = 1.0, 0.7
					b.Transparency = NumberSequence.new(0.05)
					b.Enabled = false
					b.Parent = ctx.folder
					beams[j - 1] = b
				end
			end
			c.beams = beams
			cracks[i] = c
		end
	end
	local dbgDone = false
	-- Dark footprint disc so the pale-blue crystal separates from the snow floor (plain part, not a mesh).
	local disc = ctx.own(Instance.new("Part"))
	disc.Name = "PillarFootprint"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CanTouch, disc.CanQuery, disc.CastShadow = true, false, false, false, false
	disc.Material = Enum.Material.SmoothPlastic
	disc.Color = pal.Counter
	disc.Transparency = 1
	disc.Size = Vector3.new(0.12, d * 1.7, d * 1.7)
	disc.CFrame = CFrame.new(socket + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Parent = ctx.folder
	local plate = mk("CounterPlate", "W2_CounterPlate", pal.Counter, Enum.Material.SmoothPlastic, "")
	local rim = mk("CounterRim", "W2_CounterRim", pal.Bright, Neon, "")
	local residue = if ctx.low then nil else mk("SummonResidue", "W2_SummonRing", pal.Ice, Neon, "FxTex_W2SummonRing")
	local label = ctx.label("CounterText", plate)
	local gui: BillboardGui? = if label then label.Parent :: BillboardGui else nil
	local baseGui = nil
	if gui and label then
		gui.Enabled = false
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		local cam = workspace.CurrentCamera
		local pk = if cam and cam.ViewportSize.Y < 500 then 0.7 else 1 -- phones: smaller, same rule as EnemyView bars
		gui.Size = UDim2.fromOffset(math.round(72 * pk), math.round(26 * pk))
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = pal.Counter
		frame.BackgroundTransparency = 0.05
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = pal.Bright
		stroke.Thickness = 3
		stroke.Parent = frame
		frame.Parent = gui
		label.Parent = frame
		baseGui = gui.Size
	end

	local markers: { [number]: BasePart? } = {}
	local links: { [number]: any } = {}
	local slotCell: { [number]: number? } = {}
	local linkColors = { pal.Ice, pal.Bright, pal.Blue }
	local swing: BasePart? = nil
	local shards: { any } = {}
	local shardsBuilt, brokenDone = false, false
	local lastHitAt: number? = ctx.hitAt
	local stage = -1
	local loopH, burstH: any = nil, nil
	local hitParity = 1
	local flashAt = -10

	local function fl(tr: number): number
		return if ctx.reduced then math.max(tr, 0.4) else tr
	end

	local function setStage(hits: number)
		local th = stageOf(hits)
		if th == stage then
			return
		end
		stage = th
		local tex = if th == 10 then "" else ctx.texture("FxTex_W2Pillar" .. th)
		crackOn = tex ~= ""
		skin(glow, tex)
	end

	local function snowLayer()
		return {
			texture = "FxTex_W2Snowflake",
			burst = 1,
			rate = 7,
			window = { 0, 30 },
			lifetime = { 0.6, 0.8 },
			speed = { 0.4, 1.4 },
			spread = 180,
			accel = Vector3.new(0, 0.8, 0),
			rotation = { 0, 360 },
			rotSpeed = { -60, 60 },
			color = ramp(pal.Bright, pal.Ice, pal.Blue),
			size = { { 0, 0.3 }, { 0.3, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			lightEmission = 0.45,
		}
	end

	local function stepEmitters(t: number)
		if burstH and burstH.isDone() then
			burstH = nil
		end
		if loopH and loopH.isDone() then
			loopH = nil
		end
		if not burstH and not loopH and t >= 1.0 and not ctx.brokenAt then
			loopH = ctx.emit("PillarSnow", CFrame.new(socket + Vector3.new(0, 1.2, 0)), { snowLayer() })
		end
	end

	-- The persistent host owns a single emitter handle, so a burst replaces the snow loop until it finishes.
	local function burst(name: string, cf: CFrame, layer: any)
		if loopH then
			loopH.cancel()
			loopH = nil
		end
		if burstH then
			burstH.cancel()
			burstH = nil
		end
		burstH = ctx.emit(name, cf, { layer })
	end

	local function startPoint(slot: number, curH: number): Vector3
		local th = slot * TAU / 3 + 0.5
		local frac = ({ 0.68, 0.78, 0.88 })[slot]
		return socket + Vector3.new(math.cos(th) * 0.18 * d, frac * curH, math.sin(th) * 0.18 * d)
	end

	local function makeLink(cell: number, slot: number, t: number)
		local link: any = { cell = cell, slot = slot, atts = {}, beams = {} }
		link.born = if t <= 1.4 then 1.06 + 0.02 * (slot - 1) else t
		link.dur = if t <= 1.4 then 0.2 else 0.25
		link.to = ctx.cell(cell) + Vector3.new(0, 0.35, 0)
		if ctx.visible("Tethers") then
			for j = 0, linkN do
				local a = ctx.own(Instance.new("Attachment"))
				a.Parent = terrain
				link.atts[j] = a
			end
			link.cores = {}

			for j = 1, linkN do
				local b = ctx.own(Instance.new("Beam"))
				b.Attachment0, b.Attachment1 = link.atts[j - 1], link.atts[j]
				b.Color = ColorSequence.new(linkColors[slot])
				b.LightEmission = 1
				b.LightInfluence = 0
				b.FaceCamera = true
				b.Segments = 1
				b.Width0 = 0.9 * (1 - 0.35 * (j - 1) / linkN)
				b.Width1 = 0.9 * (1 - 0.35 * j / linkN)
				b.Transparency = NumberSequence.new(fl(0.05))
				b.Enabled = false
				b.Parent = ctx.folder
				link.beams[j] = b
				local c = ctx.own(Instance.new("Beam"))
				c.Attachment0, c.Attachment1 = link.atts[j - 1], link.atts[j]
				c.Color = ColorSequence.new(pal.Rim)
				c.LightEmission, c.LightInfluence = 1, 0
				c.FaceCamera = true
				c.Segments = 1
				c.Width0 = 0.35 * (1 - 0.35 * (j - 1) / linkN)
				c.Width1 = 0.35 * (1 - 0.35 * j / linkN)
				c.Enabled = false
				c.Parent = ctx.folder
				link.cores[j] = c
			end
		end
		if not markers[slot] then
			local m = mk("DieMarkers", "W2_DestinationMarker", pal.Ice, Neon, "FxTex_W2Destination")
			markers[slot] = m
		end
		links[cell] = link
		slotCell[slot] = cell
	end

	local function dropLink(cell: number)
		local link = links[cell]
		if not link then
			return
		end
		for _, b in link.beams do
			b:Destroy()
		end
		for _, c in link.cores do
			c:Destroy()
		end
		for _, a in link.atts do
			a:Destroy()
		end
		local m = markers[link.slot]
		if m then
			m.Transparency = 1
		end
		slotCell[link.slot] = nil
		links[cell] = nil
	end

	local function syncLinks(t: number)
		local want = {}
		for i, cell in ctx.state.Cells do
			if i > 3 then
				break
			end
			want[cell] = true
		end
		for cell in table.clone(links) do
			if not want[cell] then
				dropLink(cell)
			end
		end
		for cell in want do
			if not links[cell] then
				for slot = 1, 3 do
					if not slotCell[slot] then
						makeLink(cell, slot, t)
						break
					end
				end
			end
		end
	end

	local function stepLinks(t: number, curH: number, sever: number?)
		for _, link in links do
			local g = quartOut((t - link.born) / link.dur)
			local S, E = startPoint(link.slot, curH), link.to
			local M = (S + E) / 2 + Vector3.new(0, 0.38 * (E - S).Magnitude + 1.5, 0)
			for j = 0, linkN do
				local u = g * j / linkN
				local p = S * (1 - u) ^ 2 + M * (2 * (1 - u) * u) + E * (u * u)
				local a = link.atts[j]
				if a then
					a.WorldPosition = p
				end
			end
			for _, b in link.beams do
				b.Enabled = g > 0.02 and (not sever or sever < 0.5)
				if sever then
					b.Transparency = NumberSequence.new(clamp01(sever * 2))
				end
			end
			for j, c in link.cores do
				c.Enabled = g > 0.02 and (not sever or sever < 0.5)
				c.Transparency = NumberSequence.new(
					if sever then clamp01(sever * 2) else fl(0.05 + 0.4 * (0.5 + 0.5 * math.sin(t * 10 - j * 1.3)))
				)
			end
			local m = markers[link.slot]
			if m then
				local appear = clamp01((t - (link.born + link.dur * 0.6)) / 0.15)
				local k, tr = 1, 1 - 0.85 * appear * (0.75 + 0.25 * math.sin(t * 6 + link.slot * 2.1))
				local fu = (t - (link.born + link.dur)) / 0.25
				if fu >= 0 and fu < 1 then
					k, tr = 1 + 0.5 * (1 - fu), 0.05
				end
				if sever then
					k = 1 + 0.6 * sever
					tr = 0.1 + 0.9 * sever
				end
				local jump = math.floor(t * 6) + link.slot * 3
				local spin = jump * 0.82 -- stepped rotation reads as scrambled targeting
				local dia = 6 * k
				if appear > 0 or sever then
					local mc = ctx.cell(link.cell)
					flatRing(m, "W2_DestinationMarker", mc, dia, spin, fl(tr))
					m.Color = pal.Violet:Lerp(pal.Ice, 0.5 + 0.5 * math.sin(t * 3 + link.slot * 2.1))
				else
					m.Transparency = 1
				end
			end
		end
	end

	local function stepShatter(t: number)
		local bt = t - ctx.brokenAt
		if not brokenDone then
			brokenDone = true
			if body then
				body.Transparency = 1
			end
			if plate then
				plate.Transparency = 1
			end
			if rim then
				rim.Transparency = 1
			end
			if gui then
				gui.Enabled = false
			end
			if swing then
				swing.Transparency = 1
			end
			burst("ShatterBurst", CFrame.new(socket + Vector3.new(0, 1.5, 0)), {
				texture = "FxTex_W2ShardB",
				burst = 18,
				lifetime = { 0.25, 0.4 },
				speed = { 5, 12 },
				spread = 90,
				accel = Vector3.new(0, -20, 0),
				rotation = { 0, 360 },
				rotSpeed = { -300, 300 },
				color = ramp(pal.Rim, pal.Ice, pal.Blue),
				size = { { 0, 0.9 }, { 0.3, 1.6 }, { 1, 0.1 } },
				transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
				lightEmission = 0.5,
				spark = true,
			})
			if ctx.visible("ShatterShards") and not shardsBuilt then
				shardsBuilt = true
				for i, key in { "W2_ShellShardA", "W2_ShellShardB", "W2_ShellShardD" } do
					local part = mk("ShatterShards", key, if i == 2 then pal.Ice else pal.Bright, Glass, "")
					if part then
						local ang = rng:NextNumber(0, TAU)
						table.insert(shards, {
							part = part,
							p0 = socket + Vector3.new(0, H * rng:NextNumber(0.25, 0.6), 0),
							v = Vector3.new(
								math.cos(ang) * rng:NextNumber(4, 9),
								rng:NextNumber(8, 15),
								math.sin(ang) * rng:NextNumber(4, 9)
							),
							axis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit,
							spin = rng:NextNumber(6, 14),
							scale = rng:NextNumber(3.5, 6.5),
						})
					end
				end
			end
		end
		local u = clamp01(bt / 0.4)
		for _, s in shards do
			local pos = s.p0 + s.v * bt + Vector3.new(0, -11 * bt * bt, 0)
			s.part.Size = native(s.part.Name) * s.scale
			s.part.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(s.axis, s.spin * bt)
			s.part.Transparency = fl(0.05 + 0.95 * u ^ 3)
		end
		-- ring flash then fade last (counts as the low bright burst); markers flash once at their endpoints
		if residue then
			flatRing(
				residue,
				"W2_SummonRing",
				socket,
				d * (1.5 + 1.0 * quartOut(bt / 0.2)),
				t * 1.2,
				fl(0.05 + 0.95 * u)
			)
		end
		stepLinks(t, H, clamp01(bt / 0.3))
	end

	local function stepHit(t: number, cf0: CFrame, flat: Vector3)
		if ctx.hitAt ~= lastHitAt then
			lastHitAt = ctx.hitAt
			hitParity = -hitParity
			flashAt = ctx.hitAt or t
			if ctx.visible("HitSparks") then
				burst("HitSparks", CFrame.new(socket + Vector3.new(0, 0.5 * H, 0) + flat * 1.2), {
					texture = "FxTex_W2IceSpark",
					burst = 6,
					lifetime = { 0.15, 0.3 },
					speed = { 5, 11 },
					spread = 80,
					accel = Vector3.new(0, -20, 0),
					rotation = { 0, 360 },
					rotSpeed = { -200, 200 },
					color = ramp(pal.Rim, pal.Ice, pal.Blue),
					size = { { 0, 0.8 }, { 0.3, 1.4 }, { 1, 0.05 } },
					transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
					lightEmission = 0.8,
					flash = true,
				})
			end
		end
		local hu = (t - flashAt) / 0.14
		if hu >= 0 and hu < 1 and not ctx.low and ctx.visible("HitSwing") then
			if not swing then
				swing = mk("HitSwing", "W2_AirStreakArc", pal.Bright, Neon, "FxTex_W2Streak")
			end
			if swing then
				local right = flat:Cross(UP)
				local sweep = (-1 + 2 * quartOut(hu)) * hitParity * 2.2
				local tip = socket + Vector3.new(0, 0.5 * H, 0) + flat * (frontOff + 0.9) + right * sweep
				place(
					swing,
					streakCF(tip, right * hitParity, 0.75),
					native("W2_AirStreakArc") * 0.75,
					fl(0.2 + 0.8 * hu)
				)
			end
		elseif swing then
			swing.Transparency = 1
		end
	end

	return function(t: number, _dt: number)
		local hits = ctx.state.Hits
		setStage(hits)
		local text = ("Hits %d/10"):format(hits) -- hits still needed, counts down 10 -> 0
		if label and text ~= label.Text then
			label.Text = text
		end
		if ctx.brokenAt then
			if colBeam then
				colBeam.Enabled = false
			end
			for _, c in cracks do
				for _, b in c.beams do
					b.Enabled = false
				end
			end
			stepShatter(t)
			return
		end
		stepEmitters(t)
		syncLinks(t)

		local riseU = clamp01((t - 1.0) / 0.3)
		local cf0, flat = faceCamera(socket)
		if t >= 1.0 and body then
			local rs = quartOut(riseU)
			local wx = sx * (0.7 + 0.3 * rs)
			local hy = sy * math.max(rs, 0.02)
			local pulse = 0.5 + 0.5 * math.sin(t * 2.4)
			local flashU = clamp01((t - flashAt) / 0.18)
			local tint = Color3.fromHex("#5CCDFD"):Lerp(Color3.fromHex("#8FE3FF"), 0.5 * pulse)
			if flashU < 1 and ctx.visible("HitFlash") then
				tint = pal.Rim:Lerp(tint, if ctx.reduced then 0.5 + 0.5 * flashU else flashU)
			end
			local bcf = cf0 * CFrame.new(PIVOT_BODY.X * wx, PIVOT_BODY.Y * hy, PIVOT_BODY.Z * wx)
			local th = stageOf(hits)
			if th < 10 then
				tint = tint:Lerp(pal.Blue, 0.7 * (1 - th / 10))
			end
			body.Color = tint
			local bsize = Vector3.new(nat.X * wx, nat.Y * hy, nat.Z * wx)
			place(body, bcf, bsize, 0.6 - 0.5 * rs + 0.03 * pulse)
			if glow then
				local gtr = if th == 10
					then 1
					elseif crackOn then 0.45 - 0.4 * (1 - th / 10)
					else 0.85 - 0.55 * (1 - th / 10)
				place(glow, bcf, bsize * 1.03, if rs < 1 then 1 else fl(gtr))
			end
		end
		local curH = H * quartOut(riseU)
		disc.Transparency = if t >= 1.0 then fl(0.45 - 0.2 * quartOut(riseU)) else 1
		if colBeam and colA0 and colA1 then
			colA0.WorldPosition = socket + Vector3.new(0, 0.2, 0)
			colA1.WorldPosition = socket + Vector3.new(0, math.max(curH * 0.95, 0.3), 0)
			colBeam.Enabled = t >= 1.0
		end
		if #cracks > 0 and t >= 1.0 then
			local want = CRACK_COUNT[stageOf(hits)] or 0
			local width = nat.X * sx * 0.4 -- half the visible pillar width
			for i, c in cracks do
				local on = i <= want and riseU >= 1
				for _, b in c.beams do
					b.Enabled = on
				end
				if on then
					for j, p in c.path do
						local local3 = Vector3.new(p[1] * width * 2, p[2] * H, -0.3 * d)
						c.atts[j].WorldPosition = (cf0 * CFrame.new(local3)).Position
					end
				end
			end
		end
		if not dbgDone and t >= 1.3 and ctx.folder then
			dbgDone = true -- read these attributes on the Pillar folder in a capture
			ctx.folder:SetAttribute("DbgPartCount", #ctx.folder:GetChildren())
			ctx.folder:SetAttribute("DbgBodyIsMesh", body ~= nil and body:IsA("MeshPart"))
			ctx.folder:SetAttribute("DbgBodyNil", body == nil)
			if body then
				ctx.folder:SetAttribute("DbgBodyTransparency", body.Transparency)
				ctx.folder:SetAttribute("DbgBodySize", tostring(body.Size))
				ctx.folder:SetAttribute("DbgBodyPos", tostring(body.Position))
				ctx.folder:SetAttribute("DbgBodyParented", body.Parent == ctx.folder)
			end
		end

		if residue and t >= 1.0 then
			flatRing(
				residue,
				"W2_SummonRing",
				socket,
				d * 1.5,
				t * 0.35,
				0.3 + 0.1 * math.sin(t * 2) + 0.2 * (1 - clamp01((t - 1.0) / 0.3))
			)
		end

		-- B6 counter plate: appears at 1.3 s, always faces the camera, live text on a BillboardGui
		if plate and rim and t >= 1.3 then
			local k = ps * (0.4 + 0.6 * backOut((t - 1.3) / 0.12))
			local ppos = socket + Vector3.new(0, H + 2.5, 0) -- counter floats above the pillar top, clear of the silhouette
			local cam = workspace.CurrentCamera
			local pcf = if cam then CFrame.lookAt(ppos, cam.CFrame.Position) else faceCamera(ppos)
			-- 3D plate/rim stay invisible anchors: the counter is the pixel-sized BillboardGui (constant on-screen size, like enemy HP bars)
			place(plate, pcf, native("W2_CounterPlate") * k, 1)
			place(rim, pcf * CFrame.new(0, 0, RIM_Z * k), native("W2_CounterRim") * k, 1)
			if gui and baseGui then
				gui.Enabled = true
				local punch = 1 + 0.25 * (1 - clamp01((t - flashAt) / 0.12))
				gui.Size = UDim2.fromOffset(baseGui.X.Offset * punch, baseGui.Y.Offset * punch)
			end
		end

		stepLinks(t, curH, nil)
		stepHit(t, cf0, flat)
	end
end

return function(ctx: any)
	if ctx.kind == "Pillar" then
		if not ctx.socket then
			return function() end
		end
		return buildPillar(ctx)
	end
	return buildCast(ctx)
end
