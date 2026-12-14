--!nonstrict
-- Glacial Armor (Avalanche King, World 2). Runtime API: Assets/Models/World2/Enemies/Boss/_job/runtime_api.md.
-- Returns function(ctx) -> update(t, dt). ctx.kind "Cast" (t 0..2.2: B1 anticipation, B2 swing, B3 impact, B4 plates)
-- and "Shell" (persistent host from t = 1: B5 shell, B6 reinforce, B7 cracks, B8 break). Client-only visuals driven by
-- the existing boss event; nothing here reads or changes gameplay. Layer list: _job/GlacialArmor/layers.json.
local Data = require(script.Parent.BossFxData)

local M = Enum.Material

-- manifest.json: { expectedSizeStuds, pivotToCenter } per original W2 mesh (pivot space, Roblox axes).
local META = {
	W2_DomeShell = { Vector3.new(13.5924, 10.4, 13.5924), Vector3.new(-0.1147, 5.2, 0.0137) },
	W2_DomeReinforced = { Vector3.new(13.9818, 10.59, 13.9819), Vector3.new(-0.118, 5.295, 0.01415) },
	W2_FrostRing = { Vector3.new(10, 0.04, 10), Vector3.new(0, 0.02, 0) },
	W2_DestinationMarker = { Vector3.new(10, 0.02, 10), Vector3.new(0, 0.01, 0) },
	W2_AirStreakArc = { Vector3.new(6.4, 2.3162, 1.076), Vector3.new(3.2, 0.2127, 0) },
	W2_IcePlateA = { Vector3.new(1.8198, 4.48, 0.7708), Vector3.new(-0.6648, 2.24, -0.1471) },
	W2_IcePlateB = { Vector3.new(1.7062, 3.86, 0.8729), Vector3.new(0.7653, 1.93, 0.10795) },
	W2_IcePlateC = { Vector3.new(1.3763, 4.12, 0.7396), Vector3.new(-0.19695, 2.06, 0.1494) },
	W2_IcePlateD = { Vector3.new(1.3688, 3.19, 0.7813), Vector3.new(0.1619, 1.595, 0.14375) },
	W2_IcePlateE = { Vector3.new(1.5056, 3.61, 0.8841), Vector3.new(-0.5808, 1.805, -0.26575) },
	W2_FloorSpikeL = { Vector3.new(1.2813, 3.44, 1.2042), Vector3.new(-0.10015, 1.72, -0.0757) },
	W2_FloorSpikeM = { Vector3.new(1.1759, 2.41, 0.9355), Vector3.new(-0.30225, 1.205, 0.04525) },
	W2_FloorSpikeS = { Vector3.new(0.9256, 1.29, 0.8133), Vector3.new(-0.3381, 0.645, 0.03365) },
	W2_ShellShardA = { Vector3.new(1.117, 1.93, 0.4974), Vector3.new(0, 0, 0) },
	W2_ShellShardB = { Vector3.new(0.5663, 1.29, 0.4212), Vector3.new(0, 0, 0) },
	W2_ShellShardC = { Vector3.new(0.7669, 1.01, 0.5679), Vector3.new(0, 0, 0) },
	W2_ShellShardD = { Vector3.new(0.5874, 1.65, 0.3846), Vector3.new(0, 0, 0) },
}

local HEAD_LOCAL = 4.35 -- grip -> hammer head centre along the shaft (asbuilt.json: grip z 2.95, head z 7.3)
local HEAD_HALF = 1.05 -- half head width along local X
local BOSS_H = 9 -- crown to sole, studs

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

local function quartOut(u: number): number
	return 1 - (1 - clamp01(u)) ^ 4
end

local function ramp(a: Color3, b: Color3, c: Color3)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

local function modelScale(ctx): number
	local ok, s = pcall(function()
		return ctx.model:GetScale()
	end)
	return if ok and type(s) == "number" and s > 0.05 then s else 1
end

-- Boss floor position, flat facing and yaw-only CFrame; falls back to the last good frame when the model is gone.
local function bossFrame(ctx, last)
	local ok, cf = pcall(function()
		return ctx.model:GetPivot()
	end)
	local pos = if ok and cf then cf.Position else (if last then last.pos else ctx.origin)
	local okHip, hip = pcall(function()
		return ctx.rig.motors.Hips.Part1.Position
	end)
	if ok and okHip and typeof(hip) == "Vector3" and Vector3.new(hip.X - pos.X, 0, hip.Z - pos.Z).Magnitude < 3 then
		pos = Vector3.new(hip.X, pos.Y, hip.Z) -- body centre, so plates and dome ring the boss itself
	end
	local look = if ok and cf then cf.LookVector else (if last then last.look else Vector3.new(0, 0, -1))
	look = Vector3.new(look.X, 0, look.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	pos = Vector3.new(pos.X, ctx.origin.Y, pos.Z)
	return { pos = pos, look = look, yaw = CFrame.lookAt(Vector3.zero, look) }
end

local function place(part, key: string, pivot: CFrame, sx: number, sy: number, sz: number)
	local m = META[key]
	part.Size = Vector3.new(m[1].X * sx, m[1].Y * sy, m[1].Z * sz)
	part.CFrame = pivot * CFrame.new(m[2].X * sx, m[2].Y * sy, m[2].Z * sz)
end

local function setT(part, v: number)
	if part then
		part.Transparency = math.clamp(v, 0, 1)
	end
end

-- Streak mesh: tip at `tip`, tail (local +X) toward `tail`, length scaled to the span.
local function streak(part, tip: Vector3, tail: Vector3, width: number, alpha: number): boolean
	local d = tail - tip
	local len = d.Magnitude
	if len < 0.3 then
		setT(part, 1)
		return false
	end
	local x = d / len
	local z = x:Cross(Vector3.yAxis)
	z = if z.Magnitude > 1e-3 then z.Unit else x:Cross(Vector3.xAxis).Unit
	local y = z:Cross(x)
	place(part, "W2_AirStreakArc", CFrame.fromMatrix(tip, x, y, z), math.clamp(len / 6.4, 0.25, 1.1), width, width)
	setT(part, 1 - alpha)
	return true
end

-- Cast host ------------------------------------------------------------------------------------------------------

local PLATES = { -- { key, angle deg (even ring, boss centred), radius, size, lean deg }
	{ "A", 0, 6.9, 1.7, 12 },
	{ "B", 45, 7.0, 1.9, 10 },
	{ "C", 90, 6.9, 1.7, 14 },
	{ "D", 135, 7.0, 1.9, 11 },
	{ "E", 180, 6.9, 1.7, 12 },
	{ "A", 225, 7.0, 1.9, 10 },
	{ "B", 270, 6.9, 1.7, 14 },
	{ "C", 315, 7.0, 1.9, 11 },
}
local SPIKES = { -- the part budget leaves one floor spike: { key, side, sideDist, fwd, lean deg, scale }
	{ "L", 1, 0.0, 0.6, 0, 2.2 },
}

local function castFx(ctx)
	local pal = ctx.palette or Data.Palette.AvalancheKing
	local sc = modelScale(ctx)
	local low, reduced = ctx.low, ctx.reduced
	local folder = ctx.folder or workspace

	local function sprite(sheetKey: string, staticKey: string, fps: number)
		if not low and ctx.texture(sheetKey) ~= "" then
			return sheetKey, { layout = "Grid4x4", mode = "OneShot", fps = fps }
		end
		return staticKey, nil
	end
	local function emit(name: string, cf: CFrame, layer, anchor)
		if ctx.emit then
			ctx.emit(name, cf, { layer }, anchor)
		end
	end

	-- hammer head tracking (ctx.rig.motors.Hammer.Part1, pivot at the grip)
	local okH, hammer = pcall(function()
		return ctx.rig.motors.Hammer.Part1
	end)
	hammer = if okH and typeof(hammer) == "Instance" and hammer:IsA("BasePart") then hammer else nil
	local headLen = math.min(HEAD_LOCAL * sc, 5.9)
	local function head(): Vector3?
		if hammer and hammer.Parent then
			return hammer.CFrame:PointToWorldSpace(Vector3.new(0, headLen, 0))
		end
		return nil
	end

	-- meshes (budget 12: plates 5, ring 1, crack quad 1, arc/ribbon 1, spikes 4)
	local plates = {}
	local plateColor = { pal.Core, pal.Light, pal.Core, pal.Glow, pal.Light, pal.Glow, pal.Core, pal.Light }
	for i, p in PLATES do
		if low and i % 2 == 0 then
			continue -- Low keeps four plates
		end
		plates[i] = ctx.mesh("B4_Plates", "W2_IcePlate" .. p[1], plateColor[i], M.Neon)
	end
	local ring = ctx.mesh("B3_FrostRing", "W2_FrostRing", pal.Glow, M.Neon)

	local crackTex = ctx.texture("FxTex_W2GroundCrack")
	local crack = if crackTex ~= "" then ctx.mesh("B3_GroundCrack", "W2_DestinationMarker", pal.Light, M.Neon) else nil
	if crack then
		crack.TextureID = crackTex
	end
	local hasStreak = ctx.texture("FxTex_W2Streak") ~= ""
	local arcOn, ribOn =
		ctx.visible("B2_SwingArc") and not low and hasStreak, ctx.visible("B4_Ribbon") and not low and hasStreak
	local arc = if arcOn or ribOn
		then ctx.mesh(if arcOn then "B2_SwingArc" else "B4_Ribbon", "W2_AirStreakArc", pal.Glow, M.Neon)
		else nil
	if arc then
		arc.TextureID = ctx.texture("FxTex_W2Streak")
	end
	local spikes = {}
	do
		for i, s in SPIKES do
			if low and i > 2 then
				break
			end
			spikes[i] =
				ctx.mesh("B3_FloorSpikes", "W2_FloorSpike" .. s[1], if i % 2 == 1 then pal.Core else pal.Light, M.Neon)
		end
	end

	local frame = bossFrame(ctx, nil)
	local b1, b2, ended = false, false, false
	local tImp, sawPre, fresh, contact = nil, nil, true, nil
	local hist = {} -- hammer head samples { t, pos } for the swing arc
	local light, lightPart

	local function finish()
		ended = true
		for _, p in plates do
			setT(p, 1)
		end
		setT(ring, 1)
		setT(crack, 1)
		setT(arc, 1)
		for _, p in spikes do
			setT(p, 1)
		end
		if light then
			light.Enabled = false
		end
	end

	local function impact(t: number)
		frame = bossFrame(ctx, frame)
		local feet = frame.pos
		local h = head()
		contact = if h then Vector3.new(h.X, feet.Y, h.Z) else feet + frame.look * 3.2
		if (contact - feet).Magnitude > 6 * sc then
			contact = feet + frame.look * 3.2 * sc
		end
		if not fresh then
			return -- stale (host created after the beat): meshes play from absolute time, no bursts
		end
		local at = contact + Vector3.new(0, 0.15, 0)
		local inward = Vector3.new(feet.X - contact.X, 0, feet.Z - contact.Z)
		local cf = if inward.Magnitude > 0.05 then CFrame.lookAt(at, at + inward.Unit) else CFrame.new(at) * frame.yaw
		local S = sc
		local cLight, cCore, cDeep, cFrost, cShell, cGlow, cGlacier =
			pal.Light, pal.Core, pal.Deep, pal.Frost, pal.Shell, pal.Glow, pal.Glacier

		local tex, fb = sprite("FxTex_W2FrostBurstSheet", "FxTex_W2FrostBurst", 40)
		emit("B3_FrostBurst", cf, {
			texture = tex,
			flipbook = fb,
			flash = true,
			burst = 1,
			lifetime = 0.5,
			speed = 0,
			rotation = { 0, 0 },
			attOffset = { 0, 1.5 * S, 0 },
			color = ramp(cGlacier, cGlow, cCore),
			lightEmission = 1,
			size = { { 0, 9 * S }, { 0.2, 12 * S }, { 1, 14 * S } },
			transparency = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
		})
		emit("B3_Chips", cf, {
			texture = "FxTex_W2ShardB",
			spark = true,
			burst = 12,
			lifetime = { 0.45, 0.75 },
			speed = { 7, 19 },
			rotation = { 0, 360 },
			rotSpeed = { -320, 320 },
			spread = 75,
			accel = Vector3.new(0, -55, 0),
			color = ramp(cLight, cGlacier, cCore),
			lightEmission = 0.5,
			size = { { 0, 1.9 * S }, { 0.5, 1.5 * S }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
		})
		emit("B3_Surge", cf, {
			texture = "FxTex_W2IceGlint",
			low = "skip",
			burst = 6,
			lifetime = { 0.5, 0.8 },
			speed = { 11, 22 },
			rotation = { -12, 12 },
			rotSpeed = { -20, 20 },
			spread = 12,
			attOffset = { 0, 0, -2.6 * S },
			color = ramp(cLight, cGlow, cCore),
			lightEmission = 0.9,
			size = { { 0, 1.8 * S }, { 0.4, 4.5 * S }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
		})
		emit("B3_DarkPuff", cf, {
			texture = "FxTex_W2ColdMist",
			low = "skip",
			burst = 5,
			lifetime = { 0.7, 1.0 },
			speed = { 3, 6 },
			rotation = { 0, 360 },
			rotSpeed = { -30, 30 },
			spread = 85,
			color = ramp(cDeep, cFrost, cShell),
			lightEmission = 0,
			size = { { 0, 3 * S }, { 1, 7 * S } },
			transparency = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
		})
		if not reduced and ctx.pulse then
			ctx.pulse(0.4)
		end
		if not low and not reduced and ctx.visible("B3_Light") then
			lightPart = ctx.own(Instance.new("Part"))
			lightPart.Anchored, lightPart.CanCollide, lightPart.CanQuery, lightPart.CanTouch = true, false, false, false
			lightPart.CastShadow, lightPart.Transparency, lightPart.Size = false, 1, Vector3.one * 0.2
			lightPart.Position = contact + Vector3.new(0, 3.5 * S, 0)
			lightPart.Parent = folder
			light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = cGlow, 9 * S, 3, false
			light.Parent = lightPart
		end
	end

	return function(t: number, dt: number)
		if ended then
			return
		end
		if sawPre == nil then
			sawPre = not (ctx.casted and t >= 1)
		end

		-- B1 anticipation 0..0.5: frost gathers at the feet, dark underlayer under bright inward motes
		if not b1 then
			b1 = true
			if t < 0.3 and not low then
				frame = bossFrame(ctx, frame)
				local at = frame.pos + Vector3.new(0, 0.6, 0)
				local cf = CFrame.new(at)
				local tex, fb = sprite("FxTex_W2ColdMistSheet", "FxTex_W2ColdMist", 24)
				emit("B1_FootMist", cf, {
					texture = tex,
					flipbook = fb,
					low = "skip",
					burst = 2,
					rate = 9,
					window = { 0, 0.5 },
					lifetime = { 0.3, 0.4 },
					speed = { 0.3, 1.2 },
					rotation = { 0, 360 },
					rotSpeed = { -40, 40 },
					spread = 180,
					accel = Vector3.new(0, 0.4, 0),
					shape = "Disc",
					shapeStyle = "Surface",
					shapeInOut = "Inward",
					shapeRadius = 2.6 * sc,
					color = ramp(pal.Deep, pal.Frost, pal.Shell),
					lightEmission = 0,
					size = { { 0, 1.8 * sc }, { 0.5, 3.2 * sc }, { 1, 4 * sc } },
					transparency = { { 0, 0.75 }, { 0.35, 0.45 }, { 1, 1 } },
				})
				emit("B1_Gather", cf, {
					texture = "FxTex_W2IceSpark",
					spark = true,
					low = "skip",
					burst = 4,
					rate = 16,
					window = { 0.05, 0.5 },
					lifetime = { 0.3, 0.45 },
					speed = { 2, 5 },
					rotation = { 0, 360 },
					rotSpeed = { -60, 60 },
					spread = 180,
					shape = "Disc",
					shapeStyle = "Surface",
					shapeInOut = "Inward",
					shapeRadius = 2.8 * sc,
					color = ramp(pal.Frost, pal.Light, pal.Glow),
					lightEmission = 1,
					size = { { 0, 0.9 * sc }, { 0.5, 1.2 * sc }, { 1, 0 } },
					transparency = { { 0, 0.1 }, { 1, 1 } },
				})
			end
		end

		-- hammer head history for the swing arc
		local hp = head()
		if hp then
			table.insert(hist, { t, hp })
			while #hist > 1 and t - hist[1][1] > 0.45 do
				table.remove(hist, 1)
			end
		end

		-- B2 hammer raised 0.25..0.7: chips peel off the head, glow tightens on the striking edge
		if not b2 and t >= 0.25 then
			b2 = true
			if t < 0.5 and hammer and not low then
				local off = { 0, headLen, 0 }
				emit("B2_Chips", CFrame.new(hammer.Position), {
					texture = "FxTex_W2IceSpark",
					spark = true,
					low = "skip",
					burst = 2,
					rate = 20,
					window = { 0, 0.45 },
					lifetime = { 0.2, 0.3 },
					speed = { 1, 3 },
					rotation = { 0, 360 },
					rotSpeed = { -90, 90 },
					spread = 180,
					attOffset = { -HEAD_HALF * sc, off[2], 0 },
					color = ramp(pal.Glacier, pal.Light, pal.Core),
					lightEmission = 0.8,
					size = { { 0, 1.0 * sc }, { 0.3, 0.8 * sc }, { 1, 0 } },
					transparency = { { 0, 0.1 }, { 1, 1 } },
				}, hammer)
				emit("B2_HeadGlow", CFrame.new(hammer.Position), {
					texture = "FxTex_W2SoftGlow",
					low = "skip",
					lockedToPart = true,
					burst = 1,
					rate = 12,
					window = { 0, 0.4 },
					lifetime = { 0.25, 0.3 },
					speed = { 0, 0.3 },
					rotation = { 0, 360 },
					spread = 180,
					attOffset = { HEAD_HALF * sc, off[2], 0 },
					color = ramp(pal.Frost, pal.Light, pal.Glow),
					lightEmission = 1,
					size = { { 0, 1.4 * sc }, { 1, 4.5 * sc } },
					transparency = { { 0, 0.5 }, { 0.5, 0.3 }, { 1, 1 } },
				}, hammer)
			end
		end

		-- B2 swing arc 0.2..0.9: tapered additive streak trailing the head
		if arc and arcOn and t >= 0.05 and t <= 0.85 and not tImp then
			local past = hist[1] and hist[1][2]
			if hp and past then
				local a = clamp01((t - 0.05) / 0.1) * clamp01((0.85 - t) / 0.2)
				streak(arc, hp, past, BOSS_H * 0.07 * sc / 2.3, a * 0.9)
			else
				setT(arc, 1)
			end
		end

		-- B3 gate: server cast landed and the 1.0 s beat reached; late casts play fresh from the real moment
		if not tImp and ctx.casted and t >= 1 then
			tImp = if t <= 1.2 then 1 else t
			fresh = sawPre or t - tImp <= 0.2
			impact(t)
			if arc and arcOn and not ribOn then
				setT(arc, 1)
			end
		end

		if tImp and contact then
			local d = t - tImp
			local feet = frame.pos
			local S = sc

			-- frost ring: .25H -> 1.54H outward fast then slow, offset a third of the way to the contact
			if ring then
				local dia = BOSS_H * S * (1.0 + 0.8 * quartOut(d / 0.12))
				local c = feet:Lerp(contact, 0.3)
				place(
					ring,
					"W2_FrostRing",
					CFrame.new(c.X, feet.Y + 0.04, c.Z) * CFrame.Angles(0, d * 2.2, 0),
					dia / 10,
					1,
					dia / 10
				)
				setT(ring, 0.02 + 0.98 * clamp01((d - 0.55) / 0.5))
			end
			-- ground crack: spokes run out in 0.1 s, fade by 0.3 s
			if crack then
				local g = (0.6 + 0.4 * quartOut(d / 0.08)) * 1.5 * S
				place(
					crack,
					"W2_DestinationMarker",
					CFrame.new(contact.X, feet.Y + 0.03, contact.Z) * frame.yaw,
					g,
					1,
					g
				)
				setT(crack, 0.1 + 0.9 * clamp01((d - 0.5) / 0.5))
			end
			-- floor spikes: two side fans, punch up in 0.08 s, retire as the shell forms
			local side = frame.look:Cross(Vector3.yAxis)
			for i, p in spikes do
				local s = SPIKES[i]
				local rise = 0.3 + 0.7 * quartOut((d - i * 0.01) / 0.06)
				local sink = clamp01((d - 0.6) / 0.35)
				local k = s[6] * S * rise * (1 - sink)
				local out = side * s[2]
				local pos = contact + out * s[3] * S + frame.look * s[4] * S
				place(
					p,
					"W2_FloorSpike" .. s[1],
					CFrame.lookAt(pos, pos + out) * CFrame.Angles(-math.rad(s[5]), 0, 0),
					k,
					k,
					k
				)
				setT(p, if k < 0.02 then 1 else 0.12 + 0.5 * sink)
			end
			-- B4 plates 0..0.3 staggered 0.035 s, lean in, hand off to the shell dome by 0.35
			for i, p in plates do
				local c = PLATES[i]
				local e = 0.35 + 0.65 * quartOut((d - (i - 1) * 0.03) / 0.25)
				local radial = CFrame.Angles(0, math.rad(c[2]), 0):VectorToWorldSpace(Vector3.zAxis)
				local base = feet + radial * c[3] * S
				local k = c[4] * S
				place(
					p,
					"W2_IcePlate" .. c[1],
					CFrame.lookAt(base, base + radial) * CFrame.Angles(math.rad(c[5] * (0.5 + 0.5 * e)), 0, 0),
					k,
					k * e,
					k
				)
				setT(p, 0.4 - 0.25 * clamp01(d / 0.3) + 0.6 * clamp01((d - 0.65) / 0.3))
			end
			-- B4 circling frost ribbon (reuses the swing-arc part): 270 degrees round the waist in 0.3 s
			if arc and ribOn and d <= 0.6 then
				local a = 0 + 6.28 * 0.75 * quartOut(d / 0.5)
				local r = 7.4 * S
				local tip = feet + Vector3.new(math.cos(a) * r, (1.2 + 3.4 * d / 0.5) * S, math.sin(a) * r)
				local tangent = Vector3.new(-math.sin(a), 0.18, math.cos(a))
				local alpha = clamp01(d / 0.05) * clamp01((0.6 - d) / 0.12)
				streak(arc, tip, tip - tangent * 7 * S, 0.5 * S, alpha * 0.85)
			elseif arc and ribOn and d > 0.6 then
				setT(arc, 1)
			end
			-- light decays quartic over 0.14 s
			if light then
				local u = d / 0.14
				light.Brightness = 3 * (1 - clamp01(u)) ^ 4
				if u >= 1 then
					light.Enabled = false
				end
			end
		end

		if t >= 2.15 then
			finish()
		end
	end
end

-- Shell host -----------------------------------------------------------------------------------------------------

local CRACK_T = { 1, 0.4, 0.22, 0.04 } -- overlay transparency by crack stage 0..3
local SHARDS = { "A", "B", "C", "D", "A", "B", "C", "D" }
local DIRS = { -- unit-ish break directions (upper hemisphere), fixed so every break reads the same
	{ 0.9, 0.35, 0.2 },
	{ 0.3, 0.7, 0.8 },
	{ -0.5, 0.6, 0.7 },
	{ -0.9, 0.3, -0.1 },
	{ -0.4, 0.8, -0.7 },
	{ 0.5, 0.5, -0.8 },
	{ 0.1, 1.0, 0.1 },
	{ 0.8, 0.9, -0.3 },
}

local function shellFx(ctx)
	local pal = ctx.palette or Data.Palette.AvalancheKing
	local sc = modelScale(ctx)
	local low, reduced = ctx.low, ctx.reduced

	local dome = ctx.mesh("B5_Dome", "W2_DomeShell", pal.Core, M.Neon)
	local reinf = ctx.mesh("B5_Facets", "W2_DomeReinforced", pal.Glacier, M.Neon)
	local rim = ctx.mesh("B5_Rim", "W2_FrostRing", pal.Glow, M.Neon)
	local veinTex = ctx.texture("FxTex_W2CrackVein")
	local veins = if veinTex ~= "" then ctx.mesh("B7_Cracks", "W2_DomeShell", pal.Glacier, M.Neon) else nil
	local facet = ctx.texture("FxTex_W2Facet")
	if reinf and facet ~= "" then
		reinf.TextureID = facet
	else
		reinf = nil
	end -- edge lines only: a textured dome body would vanish where the mask is clear
	if veins then
		veins.TextureID = veinTex
	end
	if rim then
		rim.TextureID = ctx.texture("FxTex_W2FrostRing")
	end
	local shards = {}
	for i = 1, if low then 6 else 8 do
		shards[i] =
			ctx.mesh("B8_Shards", "W2_ShellShard" .. SHARDS[i], if i % 2 == 1 then pal.Glow else pal.Core, M.Neon)
	end

	local frame, tForm, reinforced, lastRa, rT = nil, nil, false, nil, -10
	local lastStage, stageAt, lastHit, hitAt = 0, -10, nil, -10
	local snow, nextTry, mistDone, brokeAt = nil, 0, false, nil
	local lastT = 0
	local W = 13.6 / 2 * sc * 1.1 -- dome radius at the skirt

	local function snowLayer()
		local l = {
			texture = "FxTex_W2Snowflake",
			burst = 1,
			rate = 32,
			window = { 0, 30 },
			lifetime = { 0.8, 1.2 },
			speed = { 0.2, 0.7 },
			rotation = { 0, 360 },
			rotSpeed = { -40, 40 },
			spread = 180,
			accel = Vector3.new(0, -0.6, 0),
			color = ramp(pal.Glacier, pal.Light, pal.Shell),
			lightEmission = 1,
			size = { { 0, 0.6 * sc }, { 0.5, 0.8 * sc }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.1 }, { 1, 1 } },
		}
		if dome then
			l.shape, l.shapeStyle, l.shapeInOut = "Cylinder", "Volume", "Outward"
		end
		return l
	end

	local function shape(part, key: string, pivot: CFrame, k: number, ky: number)
		if part then
			place(part, key, pivot, k, ky, k)
		end
	end

	return function(t: number, dt: number)
		frame = bossFrame(ctx, frame)
		local pos = frame.pos
		local pivot = CFrame.new(pos) * frame.yaw
		if tForm == nil then
			tForm = if t <= 1.15 then 1 else t - 0.3
			lastRa = ctx.reinforcedAt
			reinforced = lastRa ~= nil
		end
		local form = clamp01((t - tForm) / 0.3)
		local fe = quartOut(form)
		local st = ctx.state or {}
		local stage = math.clamp(math.floor(st.Stage or 0), 0, 3)

		-- B6 recast: the same host swaps to the thicker dome over 0.3 s; a hoop crest travels up the hemisphere once
		local ra = ctx.reinforcedAt
		if ra ~= nil and ra ~= lastRa then
			lastRa, reinforced, rT = ra, true, math.min(ra, t)
		end
		local sw = if reinforced then clamp01((t - rT) / 0.3) else 0

		-- B7 stage up / hit ripple pulses (0.12 s)
		if stage > lastStage then
			stageAt = t
		end
		lastStage = stage
		if ctx.hitAt ~= nil and ctx.hitAt ~= lastHit then
			lastHit, hitAt = ctx.hitAt, t
		end
		local sp = clamp01(1 - (t - stageAt) / 0.12)
		local hp = clamp01(1 - (t - hitAt) / 0.12)

		-- B8 break: everything fades over ~0.4 s, shards scatter, mist puff
		local bAt = ctx.brokenAt
		local tb = if bAt then clamp01((t - bAt) / 0.42) else 0
		if bAt and not brokeAt then
			brokeAt = bAt
			if snow then
				snow.cancel()
				snow = nil
			end
		end
		local alive = 1 - tb

		local rp = if reinforced then clamp01(1 - (t - rT) / 0.4) else 0
		local base = 0.82 - 0.1 * hp - 0.12 * rp -- dome transparency: see-through so the shell never hides the boss or the board
		local a = (1 - base) * fe * alive
		local breath = 0.015 * math.sin(t * 1.7)
		local sxz, sy = lerp(0.62, 1.1, fe) * (1 + 0.06 * quartOut(tb)), lerp(0.18, 1.2, fe) * (1 + breath)
		shape(dome, "W2_DomeShell", pivot, sxz * sc, sy * sc)
		shape(reinf, "W2_DomeReinforced", pivot, sxz * sc, sy * sc)
		setT(dome, 1 - a)
		setT(reinf, 1 - (a * (0.4 + 0.3 * sw + 0.45 * rp)))

		-- B7 cracks: additive veins grow by stage, pulse once per stage change, rotate to fresh facets
		if veins then
			local k = sxz * sc * 1.012
			place(veins, "W2_DomeShell", pivot * CFrame.Angles(0, math.rad(stage * 100), 0), k, sy * sc * 1.012, k)
			local vt = CRACK_T[stage + 1]
			setT(veins, if stage == 0 then 1 else (lerp(1, vt, fe) - 0.35 * sp * (1 - vt)) * alive + tb)
		end

		-- B5 rim: dark-edged additive hoop at the skirt breathing slowly; B6 crest overrides it for one pass
		if rim then
			local cu = (t - rT) / 0.35
			if reinforced and cu >= 0 and cu < 1 then
				local y = 7.4 * sc * quartOut(cu)
				local rr = W * (if reinforced then 1.03 else 1) * math.sqrt(math.max(0.02, 1 - (y / (10.5 * sc)) ^ 2))
				place(
					rim,
					"W2_FrostRing",
					CFrame.new(pos.X, pos.Y + y, pos.Z) * CFrame.Angles(0, t * 1.4, 0),
					rr / 5,
					1,
					rr / 5
				)
				setT(rim, 0.02 + 0.98 * cu * cu)
			else
				local rr = W * (if reinforced then 1.04 else 1) * lerp(0.4, 1, fe) * (1 + 0.5 * quartOut(tb))
				place(rim, "W2_FrostRing", pivot * CFrame.Angles(0, t * 0.35, 0), rr / 5, 1, rr / 5)
				local rt = lerp(0.2, 0.22 + 0.06 * math.sin(t * 2), fe) - 0.12 * hp - 0.2 * rp
				setT(rim, rt + (1 - rt) * tb ^ 2)
			end
		end

		-- B8 shards: ballistic, tumbling about their own centres, shrink and fade with the host
		if bAt then
			local tt = t - bAt
			for i, p in shards do
				local dv = DIRS[i]
				local dir = Vector3.new(dv[1], dv[2], dv[3]).Unit
				local p0 = pos + Vector3.new(dir.X * W * 0.8, 1.2 * sc + dir.Y * 6.5 * sc, dir.Z * W * 0.8)
				local v = dir * (6 + (i % 3) * 2.2) * sc + Vector3.new(0, 3, 0)
				local pp = p0 + v * tt - Vector3.new(0, 14 * tt * tt, 0)
				pp = Vector3.new(pp.X, math.max(pp.Y, pos.Y + 0.3), pp.Z)
				local k = (2.6 + (i % 4) * 0.35) * sc * (1 - 0.5 * tb ^ 3)
				local spin = CFrame.fromAxisAngle(Vector3.new(dv[3], 1, -dv[1]).Unit, tt * (5 + i))
				local m = META["W2_ShellShard" .. SHARDS[i]]
				p.Size = m[1] * k
				p.CFrame = CFrame.new(pp) * spin
				setT(p, 0.05 + 0.95 * tb ^ 3)
			end
		end

		-- B5 snow: one emitter on the dome, renewed after its 30 s window; broken hosts stop it
		if not bAt and dome and not snow and t >= tForm + 0.25 and t >= nextTry then
			nextTry = t + 1
			if ctx.emit then
				snow = ctx.emit("B5_Snow", CFrame.new(pos + Vector3.new(0, 5.2 * sc, 0)), { snowLayer() }, dome)
			end
		elseif snow and snow.isDone() then
			snow = nil
		end
		-- B8 mist: one ColdMist burst once the snow handle has been released
		if bAt and not mistDone and ctx.emit and t - bAt < 0.2 then
			local h = ctx.emit("B8_Sparkles", CFrame.new(pos + Vector3.new(0, 0.5, 0)), {
				{
					texture = "FxTex_W2IceGlint",
					spark = false,
					burst = 18,
					lifetime = { 0.3, 0.42 },
					speed = { 4, 12 },
					rotation = { 0, 360 },
					rotSpeed = { -30, 30 },
					spread = 90,
					color = ramp(pal.Glacier, pal.Glow, pal.Core),
					lightEmission = 1,
					size = { { 0, 1.6 * sc }, { 0.5, 2.2 * sc }, { 1, 0 } },
					transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				},
			})
			mistDone = h ~= nil
		end
		lastT = t
	end
end

return function(ctx)
	if ctx.kind == "Shell" then
		return shellFx(ctx)
	end
	return castFx(ctx)
end
