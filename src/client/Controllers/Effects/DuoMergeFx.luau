-- The Co-op Duo Merge (Balance.DuoMerge) in the world: a gold arc joins the two merged dice, both burst, a blue and an orange die crash
-- together over the middle in a gold star, and one wide gold wave rolls over the arena from there. DuoMergeFx.Play(posA, posB, still); still = Reduced Motion (only the bursts).
local EmitterLayers = require(script.Parent.EmitterLayers)
local Fx = require(script.Parent.FxLib)
local P = require(script.Parent.Dice.PropMotion)
local PropShow = require(script.Parent.PropShow)

local GOLD, WHITE = Color3.fromRGB(255, 206, 72), Color3.fromRGB(255, 246, 214)
local ARC, WAVE, WAVE_AT, WAVE_R = 0.9, 0.8, 0.45, 44 -- seconds, seconds, seconds, studs
local CLASH = 1.5 -- seconds of the two dice; they meet at 0.3 of it, with the wave

local function rush(side: number)
	return P.keys({
		{ 0, { x = side * 16, y = 7, lean = 0.5, yaw = side * 1.6, s = 1 } },
		{ 0.3, { x = side * 2.7, y = 9, yaw = side * 0.5, s = 1.6 }, "in" },
		{ 0.4, { x = side * 3.4, yaw = side * 0.7 } },
		{ 0.75, { x = side * 3 }, "line" },
		{ 1, { y = 11, s = 1.3 }, "in" },
	}, 0.05, 0.8)
end
local CLASH_PROPS = {
	{ "MrgDuoBlue", rush(1) },
	{ "MrgDuoRed", rush(-1) },
	{
		"MrgDuoStar",
		P.keys({
			{ 0.28, { y = 9.5, z = 2, lean = 0.6, s = 0.2 } },
			{ 0.42, { s = 1.9 }, "back" },
			{ 1, { roll = 0.5, s = 1.6 }, "line" },
		}, 0.06, 0.6),
	},
	{ "MrgDuoRing", P.spread(0.4, 0.4, 3.2, { at = 0.28, turn = 1 }) },
}

local DuoMergeFx = {}

local BURST = {
	{
		texture = "star",
		color = { { 0, WHITE }, { 0.3, GOLD }, { 1, GOLD } },
		size = { { 0, 1.6 }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
		lifetime = { 0.5, 0.9 },
		speed = { 14, 26 },
		drag = 3,
		accel = Vector3.new(0, -18, 0),
		spread = 180,
		burst = 26,
	},
	{
		texture = "glow",
		color = GOLD,
		size = { { 0, 4 }, { 1, 11 } },
		transparency = { { 0, 0.25 }, { 1, 1 } },
		lifetime = 0.45,
		speed = 0,
		burst = 1,
	},
}

local function ring(at: Vector3, radius: number, seconds: number, late: number, root: Instance)
	local part = Fx.Part("Fx_Ring", {
		Parent = root,
		Color = GOLD,
		Material = Enum.Material.Neon,
		Size = Vector3.new(0.4, 0.1, 0.4),
		CFrame = CFrame.new(at),
		Transparency = 1,
	})
	if not part then
		return
	end
	local age = -late
	local handle = Fx.Run(function(dt: number): boolean
		age += dt
		local u = math.clamp(age / seconds, 0, 1)
		local d = radius * 2 * (1 - (1 - u) ^ 2) + 0.4
		part.Size = Vector3.new(d, 0.1 + d * 0.01, d)
		part.Transparency = if age < 0 then 1 else 0.05 + 0.95 * u * u
		return u >= 1
	end, function()
		Fx.Release(part)
	end)
	if not handle then
		Fx.Release(part)
	end
end

function DuoMergeFx.Play(a: Vector3, b: Vector3, still: boolean)
	local root = workspace:FindFirstChild("ClientWorld") or workspace
	for _, at in { a, b } do
		EmitterLayers.Play(BURST, CFrame.new(at + Vector3.yAxis * 3), still, 1)
	end
	if still then
		return
	end
	ring(a, 9, 0.5, 0, root)
	ring(b, 9, 0.5, 0, root)
	ring((a + b) / 2, WAVE_R, WAVE, WAVE_AT, root)
	PropShow.Play((a + b) / 2, CLASH, CLASH_PROPS)
	local ends = {}
	for i, at in { a, b } do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = "DuoArc", true, false, false, false
		p.Transparency, p.Size = 1, Vector3.one * 0.2
		p.CFrame = CFrame.lookAt(at + Vector3.yAxis * 3, at + Vector3.yAxis * 4) -- the curve leaves both dice upwards
			* CFrame.Angles(0, math.pi / 2, 0)
		p.Parent = root
		ends[i] = p
	end
	local rise = (a - b).Magnitude * 0.45
	local arc =
		Fx.Beam(ends[1], ends[2], { Color = GOLD, Width0 = 0.1, Segments = 24, CurveSize0 = -rise, CurveSize1 = rise })
	local age = 0
	local function clean()
		Fx.ReleaseBeam(arc)
		for _, p in ends do
			p:Destroy()
		end
	end
	local handle = arc
		and Fx.Run(function(dt: number): boolean
			age += dt
			local u = math.min(age / ARC, 1)
			local width = 2.4 * math.sin(math.pi * u ^ 0.6)
			arc.beam.Width0, arc.beam.Width1 = width, width
			return u >= 1
		end, clean)
	if not handle then
		clean()
	end
end

return DuoMergeFx
