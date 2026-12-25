-- The scenery of a boss-drop cutscene (RaidDropShow): puts the pieces and lamps of RaidDropData on the stage and moves them. Client-only.
--   Set.Load(pieces, seconds)                 yields until their meshes are here (or the time is up)
--   Set.Build(stage, pieces, lamps, burst) -> step(t)
local Effects = script.Parent.Parent.Effects
local Fx = require(Effects.FxLib)
local Ease = require(Effects.FxCore).Easing
local Props = require(Effects.Dice.PropMeshes)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local rad, tau = math.rad, math.pi * 2
local GONE = CFrame.new(0, -400, 0)
local BLOCKS = {
	Glow = Enum.Material.Neon,
	Block = Enum.Material.SmoothPlastic,
}

local Set = {}

function Set.Load(pieces, seconds: number)
	local keys, seen = {}, {}
	for _, piece in pieces do
		if not BLOCKS[piece.Key] and not seen[piece.Key] and not Fx.Ready(piece.Key) then
			seen[piece.Key] = true
			table.insert(keys, piece.Key)
		end
	end
	Fx.Warm(keys)
	local untilTime = os.clock() + seconds
	for _, key in keys do
		while not Fx.Ready(key) and os.clock() < untilTime do
			task.wait()
		end
	end
end

local function build(stage, piece): (BasePart?, Vector3)
	local material = BLOCKS[piece.Key]
	if material then
		return make("Part", {
			Name = piece.Key,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = material,
			Color = piece.Color,
			Size = piece.Size,
			CFrame = GONE,
		}, stage.folder),
			Vector3.zero
	end
	local pooled = Fx.Part(piece.Key)
	if pooled == nil then
		return nil, Vector3.zero -- not loaded in time: the show goes on without it
	end
	local part = pooled:Clone() -- a copy: it dies with the stage, the pool keeps its own
	Fx.Release(pooled)
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = GONE
	part.Parent = stage.folder
	return part, Vector3.new(table.unpack(Props[piece.Key].Centre))
end

function Set.Build(stage, pieces, lamps, burst: number)
	local moving = {}
	for _, piece in pieces do
		local part, centre = build(stage, piece)
		if part then
			table.insert(moving, { p = piece, part = part, centre = centre, size = part.Size, on = false })
		end
	end
	local lights = {}
	for i, lamp in lamps do
		local host = make("Part", {
			Name = "Lamp",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Transparency = 1,
			Size = Vector3.one,
			CFrame = stage.origin * CFrame.new(lamp.At),
		}, stage.folder)
		lights[i] = make(
			"PointLight",
			{ Color = lamp.Color, Range = lamp.Range, Brightness = lamp.Bright, Shadows = false, Enabled = false },
			host
		)
	end
	local still = stage.reduced

	return function(t: number)
		for i, lamp in lamps do
			lights[i].Enabled = t >= (lamp.From or 0) and t < (lamp.To or burst)
		end
		for _, m in moving do
			local p, part = m.p, m.part
			local from, to = p.From or 0, p.To or burst
			if t < from or t >= to then
				if m.on then
					m.on = false
					part.CFrame = GONE
				end
				continue
			end
			m.on = true
			local age = t - from
			local slow = if still then 0 else age -- nothing drifts or turns with reduced motion
			local u = if p.Grow or p.Rise then math.min(age / (p.Secs or 0.5), 1) else 1
			local pos = p.At
			local yaw, roll, lean = rad(p.Yaw or 0), rad(p.Roll or 0), rad(p.Lean or 0)
			local orbit = p.Orbit
			if orbit then
				local a = orbit[3] + tau * orbit[2] * slow
				pos += Vector3.new(
					math.sin(a) * orbit[1],
					(orbit[4] or 0) * math.sin(slow * 1.3 + orbit[3] * 3),
					math.cos(a) * orbit[1]
				)
			end
			if p.Rise then
				pos -= Vector3.yAxis * p.Rise * (1 - Ease.cubicOut(u))
			end
			if p.Bob then
				pos += Vector3.yAxis * p.Bob * math.sin(slow * 1.8 + p.At.X)
			end
			if p.Fly then
				local f = p.Fly
				local k = Ease.quadIn(math.min(age / f[4], 1))
				pos = pos:Lerp(Vector3.new(f[1], f[2], f[3]), k)
				roll += (rad(f[5] or 0) - roll) * (if f[5] == nil then 0 else k)
				lean += (rad(f[6] or 0) - lean) * (if f[6] == nil then 0 else k)
			end
			local drop = p.Drop
			if drop and t > drop[1] then
				local k = Ease.quadIn(math.min((t - drop[1]) / 1.1, 1))
				pos += Vector3.new(drop[2], drop[3], drop[4]) * k
				roll += rad(drop[5]) * k
			end
			yaw += (p.Turn or 0) * slow
			roll += (p.Spin or 0) * slow
			local s = (p.Scale or 1) * (if p.Grow then math.max(if still then u else Ease.backOut(u), 0.01) else 1)
			local size = m.size * s
			if p.Fade then -- a streak burns out thinner and thinner
				local left = 1 - age / (to - from)
				size = Vector3.new(size.X, size.Y * left, size.Z * left)
				part.Transparency = 0.6 * (1 - left)
			end
			part.Size = size
			part.CFrame = stage.origin
				* CFrame.new(pos)
				* CFrame.Angles(0, 0, roll)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean, 0, 0)
				* CFrame.new(m.centre * s)
		end
	end
end

return Set
