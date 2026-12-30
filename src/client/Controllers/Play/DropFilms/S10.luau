-- "The Clay Wakes": the drop film of S10 (storyboard: docs/DROP_CUTSCENES.md). Rain falls on a dry plain, and a mound of clay turns out to be somebody
-- asleep. Where he lays his hands the earth grows green and clay animals stand up out of it. He runs with them to the city, where a king waits on the
-- road. His one blow is caught by one hand. A mountain stands up behind him, golden ripples open in the air behind the king, and in the crack of his fist a flower
-- grows. Nobody wins, and a lump of clay that breaks off the fist rolls down the green: it is the die.
-- He runs to -X (right on the screen: the cameras look to +Z). Set: tools/dice_props/CLY.py, the city: URK.py, the king's treasury: GIL.py.
local Effects = script.Parent.Parent.Parent.Effects
local Quality = require(Effects.Dice.Quality)
local Fx = require(script.Parent.Parent.RaidDropFx)
local Kit = require(script.Parent.Kit)
local Meshes = require(script.Parent.Meshes)

local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rgb, turned = Color3.fromRGB, CFrame.Angles
local ramp, path = Kit.ramp, Kit.path
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON = Enum.Material.Neon
local LIME, SAP = rgb(190, 240, 90), rgb(104, 150, 34) -- SAP is for Neon, which burns brighter than its colour
local GOLD, PALE, DUST = rgb(255, 196, 92), rgb(190, 210, 255), rgb(158, 112, 84)
local RAINY = rgb(120, 140, 190)

local Film = {
	Total = 37.2,
	Scene = "FilmSceneS10",
	Score = "FilmScoreS10",
	Land = 34, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local RAIN, HAND, RISE, TOUCH, RUN, MEET, CLASH, SMILE, FALL = 0, 4.4, 7.8, 12.2, 17, 20.8, 24.4, 28.8, 31.5
local BREAKS_OUT, BLOOMS = HAND + 1.3, HAND + 2.2 -- his fist; the flower on it
local ANSWER = TOUCH + 2.1 -- the green leaves his hands
local LEAPS, HIT = CLASH + 0.35, CLASH + 1.5 -- his feet leave the ground; fist in palm
local STANDS_UP = HIT + 0.35 -- the mountain, and the ripples
local DROPS = SMILE + 1.9 -- the lump leaves his fist
local STOPS = FALL + 1.6 -- it lies still
local DIE_SIZE = 4.6
local PACE = 20 -- studs a second he runs
local LEFT, RIGHT = turned(0, rad(90), 0), turned(0, rad(-90), 0) -- faces -X (he); faces +X (the king)
local AWAY = turned(0, math.pi, 0)
local ARMS = { { "GilSpear", 8.25 }, { "GilSword", 6.06 }, { "GilAxe", 6.47 } } -- what looks out of the ripples, and how long it is
local TIP = turned(-math.pi / 2, 0, 0) -- they are modelled upright: point first along the look vector
local ROAD = 0.62 -- its surface: over the green
local SPREAD = 38 -- studs a second the green runs

local function light(base, more)
	local out = table.clone(base)
	for name, value in more do
		out[name] = if value == false then nil else value
	end
	return out
end
local function mix(a, b, u: number)
	local out = table.clone(a)
	for name, value in b do
		if a[name] ~= nil and name ~= "Moon" then
			out[name] = if type(value) == "number" then a[name] + (value - a[name]) * u else a[name]:Lerp(value, u)
		end
	end
	return out
end

local STORM = {
	Sky = rgb(8, 11, 30),
	Glow = rgb(44, 54, 96),
	Ambient = rgb(92, 98, 140),
	Fog = rgb(34, 42, 76),
	Density = 0.16,
	Contrast = 0.07,
	Saturation = 0.02,
	Bloom = 0.32,
	Cloud = rgb(70, 82, 126),
	Thin = 0,
}
local FLASHED = light(STORM, {
	Sky = rgb(76, 90, 150),
	Glow = rgb(190, 204, 255),
	Ambient = rgb(190, 200, 240),
	Cloud = rgb(200, 212, 255),
})
local CLEAR = { -- the clouds open: moonlight
	Sky = rgb(10, 16, 50),
	Glow = rgb(62, 84, 150),
	Ambient = rgb(108, 118, 168),
	Fog = rgb(40, 54, 104),
	Density = 0.1,
	Contrast = 0.07,
	Saturation = 0.05,
	Bloom = 0.32,
	Cloud = rgb(96, 116, 184),
	Thin = 0.35,
	Moon = { 1, -300, 330, 170, rgb(246, 248, 255), rgb(160, 190, 255) },
}
local EARLY = { -- before the sun
	Sky = rgb(52, 60, 118),
	Glow = rgb(214, 138, 112),
	Ambient = rgb(134, 128, 146),
	Fog = rgb(126, 124, 160),
	Density = 0.08,
	Contrast = 0.06,
	Saturation = 0.08,
	Bloom = 0.3,
	Cloud = rgb(214, 170, 190),
	Thin = 0.35,
}
local DAWN = { -- violet above, gold where the sun comes up
	Sky = rgb(112, 92, 160),
	Glow = rgb(255, 160, 72),
	Ambient = rgb(186, 154, 136),
	Fog = rgb(240, 160, 100),
	Density = 0.07,
	Contrast = 0.06,
	Saturation = 0.06,
	Bloom = 0.34,
	Cloud = rgb(255, 170, 118),
	Thin = 0.2,
	Moon = { 1, 190, 132, 180, rgb(255, 240, 190), rgb(255, 180, 80) }, -- the sun
}
local MORNING = { -- the same hour, a little later
	Sky = rgb(124, 116, 178),
	Glow = rgb(255, 188, 108),
	Ambient = rgb(200, 172, 150),
	Fog = rgb(250, 190, 130),
	Density = 0.06,
	Contrast = 0.05,
	Saturation = 0.06,
	Bloom = 0.32,
	Cloud = rgb(255, 196, 150),
	Thin = 0.15,
}

Film.Light = {
	STORM,
	light(STORM, { Density = 0.06, Ambient = rgb(98, 104, 146) }),
	light(STORM, { Density = 0.08 }),
	light(CLEAR, { Moon = false }),
	DAWN,
	light(DAWN, { Moon = { 3, -120, 90, 190, rgb(255, 238, 196), rgb(255, 196, 110) } }),
	light(DAWN, { Density = 0.03, Moon = false }),
	light(DAWN, { Density = 0.03, Moon = false, Focus = 16, Sharp = 12, Blur = 0.6 }),
	light(MORNING, { Density = 0.05, Focus = 24, Sharp = 30, Blur = 0.25 }),
}

Film.Cast = { "RB12", "RB10" } -- the figures in it

function Film.Keys(): { string }
	local keys = { "UrkHills", "UrkHillsB", "UrkStars", "UrkCity", "UrkCityGlow", "UrkRoad", "UrkBanner", "AstRing" }
	for key in Meshes do
		if
			key:match("^Cly")
			or key:match("^Gil[RSA]")
			or key:match("^UrkGate[T%d]")
			or key:match("^UrkTower[T%d]")
			or key:match("^UrkBay[T%d]")
		then
			table.insert(keys, key)
		end
	end
	return keys
end

local function rise(u: number): number -- up fast, and settles
	return 1 - (1 - u) ^ 3
end

local function pop(u: number): number -- pops a little too large, and settles
	u = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end

local function noise(i: number, salt: number): number -- 0..1, the same every time
	return (math.sin(i * 12.99 + salt * 78.23) * 43758.55) % 1
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	stage.folder.Dark.Transparency = 1

	local sky = kit.sky({ { 0, 900, 180 }, { 0, -900, 0 }, { -900, 0, 90 }, { 900, 0, -90 } })
	local above = kit.block(V3(1900, 1, 1900), STORM.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), BLACK)
	local land = kit.block(V3(1800, 2, 1800), rgb(70, 44, 34))

	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end
	-- Pieces that stand still, in named groups: { piece, cf, scale }.
	local groups = {}
	local function add(group: string, key: string, x: number, y: number, z: number, yaw: number?, scale: any?, props)
		local list = groups[group] or {}
		groups[group] = list
		table.insert(list, { kit.piece(key, props), CF(x, y, z) * turned(0, rad(yaw or 0), 0), scale or 1 })
	end
	local function show(name: string, at: CFrame?)
		for _, s in groups[name] do
			s[1].put((at or CFrame.identity) * s[2], s[3])
		end
	end

	add("plain", "ClyPlain", 0, 0, 0, 0, 1)
	add("plain", "ClyPlain", 0, -0.05, 132, 180, 1)
	for side = -1, 1, 2 do
		add("wide", "ClyPlain", 134 * side, -0.05, 4, 180, 1)
		if not low then
			add("wide", "ClyPlain", 134 * side, -0.1, 136, 90, 1)
		end
	end
	add("ridge", "UrkHills", 0, -2, 430, 0, V3(1.7, 1.2, 1))
	add("ridge", "UrkHillsB", -470, -2, 400, -20, 1.3)
	add("ridge", "UrkHillsB", 480, -2, 400, 20, 1.3)
	add("city", "UrkCity", -70, -1, 330, 0, 0.8)
	add("windows", "UrkCityGlow", -70, -1, 330, 0, 0.8, lit(rgb(222, 150, 66)))
	add("stars", "UrkStars", 0, 90, 850, 0, 2, lit(rgb(150, 170, 230)))
	-- the green world: five discs, none of them level with another
	for i, p in { { 0, 6 }, { -114, 14 }, { 112, 0 }, { 26, 118 }, { -92, 122 } } do
		add("green", "ClyTurf", p[1], 0.03 * i, p[2], 77 * i, V3(1.06, 1, 1.06))
	end
	add("road", "UrkRoad", 0, ROAD, 0)
	add("road", "UrkRoad", 0, ROAD, 118)
	-- the gate of the city, its front to -Z
	for i = 1, 4 do
		add("wall", "UrkGate" .. i, 0, 0, 0)
	end
	add("wall", "UrkGateTop", 0, 0, 0)
	for side = -1, 1, 2 do
		for n = 0, if low then 0 else 1 do
			for i = 1, 5 do
				add("wall", "UrkTower" .. i, side * (34 + 64 * n), 0, 0)
			end
			add("wall", "UrkTowerTop", side * (34 + 64 * n), 0, 0)
		end
		for i = 1, 4 do
			add("wall", "UrkBay" .. i, side * 66, 0, 0)
		end
		add("wall", "UrkBayTop", side * 66, 0, 0)
		add("wall", "UrkBanner", side * 52.7, 58, -10.4)
		add("wall", "UrkBanner", side * 79.3, 58, -10.4)
	end

	-- the mound: five shells round a core of light, all with one origin
	local core = kit.piece("ClyCore", lit(SAP))
	local shells = {}
	for i = 1, 5 do
		local a = rad(72 * i - 36)
		shells[i] = { kit.piece("ClyShell" .. i), math.atan2(math.cos(a), -math.sin(a)) }
	end
	local function mound(breath: number, open: number) -- open 1: the shells have fallen outwards
		for i, s in shells do
			local out = turned(0, s[2], 0)
			s[1].put(
				out
					* CF(0, -0.8 * open, -10 - 0.35 * breath - 1.5 * open)
					* turned(rad(-96 * open * (0.9 + 0.04 * i)), 0, 0)
					* CF(0, 0, 10)
					* turned(0, -s[2], 0)
			)
		end
	end

	-- grass that comes up where it is told to
	local tufts = {}
	for i = 1, if low then 26 else 60 do
		tufts[i] = {
			piece = kit.piece(({ "ClyTuftA", "ClyTuftB", "ClyTuftC" })[i % 3 + 1]),
			turn = turned(0, noise(i, 5) * 6.28, 0),
			size = 0.8 + 0.7 * noise(i, 3),
		}
	end
	local function tuft(i: number, x: number, z: number, u: number, lean: CFrame?)
		local t = tufts[i]
		if u <= 0 then
			t.piece.hide()
		else
			t.piece.put(CF(x, 0.4, z) * (lean or CFrame.identity) * t.turn, t.size * pop(u))
		end
	end
	local function meadow(
		x: number,
		z: number,
		wide: number,
		deep: number,
		free: (number, number) -> boolean,
		lean: ((number, number) -> CFrame)?
	)
		for i in tufts do
			local a, b = x + (noise(i, 1) - 0.5) * wide, z + (noise(i, 2) - 0.5) * deep
			tuft(i, a, b, if free(a, b) then 1 else 0, lean and lean(a, b))
		end
	end
	local discs = {}
	for i = 1, 5 do
		discs[i] = kit.piece("ClyTurf")
	end

	-- the animals: a body and four legs of two joints
	local function beast(ox: boolean)
		local body = kit.piece(if ox then "ClyOx" else "ClyGazelle")
		local legs = {}
		for i = 1, 4 do
			legs[i] = { kit.piece("ClyThigh"), kit.piece("ClyShin") }
		end
		local hip, fore, hind = 4.1, -1.9, 2.2
		local thick, side, long = 1, 0.55, 2.1
		if ox then
			hip, fore, hind, side, long = 4.5, -2.6, 3, 1, 2.3
			thick = 1.9
		end
		local size = V3(thick, long / 2.1, thick)
		-- step: how many bounds it has run (nil: it stands); power: 1 = it gallops
		return function(at: CFrame, step: number?, power: number?)
			local p = (step or 0) * math.pi * 2
			local go = if step then power or 1 else 0
			local cf = at
				* CF(0, go * 1.5 * math.max(math.sin(p + 0.6), 0), 0)
				* turned(rad(go * 9 * math.cos(p + 0.6)), 0, 0)
			body.put(cf)
			for i, leg in legs do
				local front, right = i <= 2, i % 2 == 0
				local q = p + (if front then 0 else 2.7) + (if right then 0.5 else 0)
				local swing = rad(go * (if front then 46 else 40) * math.sin(q))
				local fold = rad(-go * (8 + 74 * math.max(math.cos(q), 0)))
				local joint = cf
					* CF(if right then side else -side, hip, if front then fore else hind)
					* turned(swing, 0, 0)
				leg[1].put(joint, size)
				leg[2].put(joint * CF(0, -long, 0) * turned(fold, 0, 0), size)
			end
		end
	end
	local herd = {}
	for i = 1, if low then 4 else 7 do
		herd[i] = beast(i % 4 == 0)
	end

	-- the two
	local him, king = kit.actor("RB12"), kit.actor("RB10")
	him.stand(LEFT, "FilmBlow", 0.8)
	king.stand(RIGHT, "FilmHold", 0.72)
	local fist, palm = him.bone("Hand_R").Position + V3(-2.7, 0, 0), king.bone("Hand_L").Position + V3(1.1, 1.4, 0)
	local KING = V3(-5, 0, 0)
	local TOUCHES = KING + palm -- where they meet
	local STRUCK = V3(TOUCHES.X - fist.X, 0, TOUCHES.Z - fist.Z) -- where he stands then
	local START = STRUCK + V3(19, 0, 0)

	local ring = kit.piece("AstRing", lit(SAP)) -- the edge of the green, as it runs outwards
	local sunny = kit.card("SoftGlow", rgb(255, 176, 84)) -- the sun in the gate
	local inside = kit.block(V3(30, 40, 0.4), rgb(176, 114, 66), NEON)
	local arm, bloom = kit.piece("ClyArm"), kit.piece("ClyBloom")
	local giant, eyes = kit.piece("ClyGiant"), kit.piece("ClyGiantEyes", lit(rgb(150, 200, 40)))
	local lump, sprout, clods = kit.piece("ClyClodB"), kit.piece("ClySprout"), {}
	for i = 1, 6 do
		clods[i] = kit.piece(if i % 2 == 0 then "ClyClodA" else "ClyClodB")
	end
	-- the king's ripples, a fan behind him
	local gates = {}
	for n = 1, if low then 5 else 9 do
		local kind = ARMS[n % 3 + 1]
		gates[n] = {
			ripple = kit.ripple(),
			arm = kit.piece(kind[1]),
			long = kind[2],
		}
	end
	local function gate(n: number, size: number, turn: number, out: number)
		local g = gates[n]
		if size < 0.02 then
			g.ripple.hide()
			g.arm.hide()
			return
		end
		local inner = if low then 2 else 4
		local far = n > inner
		local i, count = if far then n - inner else n, if far then #gates - inner else inner
		local a, r = rad(6 + 92 * (i - 0.5) / count), if far then 62 else 36
		local at = CFrame.lookAt(V3(-10 - r * math.cos(a), 4 + 0.92 * r * math.sin(a), 26), V3(60, 18, -70))
		local q = (if far then 2.7 else 2.1) * size
		g.ripple.put(at * turned(0, 0, turn), 1.1 * q)
		if out > 0.01 then
			g.arm.put(at * CF(0, 0, g.long * 0.8 * q * (0.5 - out) - 0.2 * q) * TIP, 0.8 * q)
		else
			g.arm.hide()
		end
	end

	-- light
	local halo = kit.card("SoftGlow", LIME)
	local key, keyAt = kit.lamp(PALE, 46)
	local back, backAt = kit.lamp(LIME, 40)

	local function runs(t: number): number -- his X
		return 40 - PACE * (t - RUN)
	end
	-- where the animals stand up: x, z, turn
	local places = {
		{ -15, -7, 40 },
		{ 15, -10, -34 },
		{ -23, 9, 16 },
		{ 13, 17, -22 },
		{ 25, 5, -58 },
		{ -30, -6, 66 },
		{ -8, 21, 8 },
	}
	local function wakes(x: number, z: number): number -- the second the green gets there
		return ANSWER + math.sqrt(x * x + z * z) / SPREAD
	end

	local rowsFx = {
		{
			RAIN + 1.1,
			"Dust",
			V3(-4, 0.4, -20),
			Color = DUST,
			Wide = V3(40, 0.2, 26),
			Scale = 0.16,
			To = HAND,
			N = 1.2,
		},
		{ RAIN + 2.35, "Bolts", V3(150, 120, 520), Color = PALE, Scale = 6 },
		{ HAND - 0.9, "Bolts", V3(-190, 120, 520), Color = PALE, Scale = 5 },
		-- his fist
		{ BREAKS_OUT, "Chunks", V3(0, 6.6, 0), Color = DUST, Scale = 0.55, N = 1.4 },
		{ BREAKS_OUT, "Grit", V3(0, 6.4, 0), Color = DUST, Scale = 0.5 },
		{ BREAKS_OUT, "Dust", V3(0, 6, 0), Color = DUST, Scale = 0.6, N = 0.8 },
		{ BREAKS_OUT, "Embers", V3(0, 5.6, 0), Color = LIME, Wide = V3(5, 1, 5), Scale = 0.3, To = RISE, N = 0.6 },
		{ BLOOMS + 0.1, "Halo", V3(0, 11, 0), Color = LIME, Scale = 0.12 },
		-- he gets up
		{ RISE + 0.45, "Dust", V3(0, 0.6, 0), Color = DUST, Wide = V3(24, 1, 24), Scale = 1.2, N = 1.4 },
		{ RISE + 0.45, "Chunks", V3(0, 3, 0), Color = DUST, Scale = 0.9 },
		{ RISE + 0.5, "Embers", V3(0, 0.5, 0), Color = LIME, Wide = V3(16, 1, 16), Scale = 0.4, To = TOUCH, N = 0.9 },
		{ RISE + 2.2, "Embers", V3(0, 2, 10), Color = PALE, Wide = V3(60, 12, 30), Scale = 0.3, To = TOUCH, N = 0.6 },
		-- the earth answers
		{ ANSWER, "Halo", V3(0, 0.8, -3), Color = LIME, Scale = 0.5 },
		{ ANSWER, "Ring", V3(0, 0.9, -3), Color = LIME, Scale = 1.6 },
		{ ANSWER + 0.1, "Embers", V3(0, 0.5, 0), Color = LIME, Wide = V3(60, 1, 50), Scale = 0.5, To = RUN, N = 1.8 },
		{
			ANSWER + 0.6,
			"Petals",
			V3(0, 12, 0),
			Color = rgb(255, 214, 236),
			Wide = V3(60, 6, 50),
			Scale = 0.6,
			To = RUN,
			N = 0.8,
		},
		-- they run
		{
			RUN,
			"Drift",
			V3(-40, 6, -4),
			Color = rgb(255, 226, 170),
			Wide = V3(4, 14, 40),
			Scale = 0.8,
			To = MEET,
			N = 0.7,
			Dir = Enum.NormalId.Right,
		},
		{
			RUN,
			"Embers",
			V3(4, 0.6, 4),
			Color = rgb(255, 224, 150),
			Wide = V3(110, 2, 40),
			Scale = 0.4,
			To = MEET,
			N = 1.4,
		},
		{
			RUN,
			"Petals",
			V3(10, 8, 0),
			Color = rgb(255, 214, 236),
			Wide = V3(100, 8, 30),
			Scale = 0.6,
			To = MEET,
			N = 1,
		},
		-- face to face
		{
			MEET,
			"Petals",
			V3(8, 12, 0),
			Color = rgb(255, 226, 214),
			Wide = V3(60, 8, 30),
			Scale = 0.5,
			To = CLASH,
			N = 0.6,
		},
		{ MEET, "Embers", V3(4, 0.6, 0), Color = GOLD, Wide = V3(50, 1, 30), Scale = 0.3, To = CLASH, N = 0.7 },
		-- fist in palm
		{ LEAPS, "Dust", START, Color = DUST, Scale = 0.8, N = 0.8 },
		{ LEAPS, "Chunks", START + V3(0, 0.5, 0), Color = DUST, Scale = 0.5 },
		{ HIT, "Nova", TOUCHES, Color = LIME, Scale = 0.9 },
		{ HIT, "Slam", V3(TOUCHES.X, 0.8, TOUCHES.Z), Color = GOLD, Scale = 1.1 },
		{ HIT + 0.05, "Sparks", TOUCHES, Color = GOLD, Scale = 1.4 },
		{ STANDS_UP, "Dust", V3(74, 0, 34), Color = DUST, Wide = V3(100, 2, 30), Scale = 4, N = 1.8 },
		{ STANDS_UP, "Smoke", V3(74, 0, 26), Color = DUST, Wide = V3(100, 2, 20), Scale = 1.2, To = SMILE, N = 0.5 },
		{ STANDS_UP + 0.1, "Chunks", V3(74, 16, 24), Color = DUST, Wide = V3(80, 20, 10), Scale = 2.4, N = 1.6 },
		{ STANDS_UP, "Embers", V3(-40, 10, 20), Color = GOLD, Wide = V3(60, 60, 10), Scale = 1.1, To = SMILE, N = 1.4 },
		{ STANDS_UP, "Embers", V3(60, 4, 10), Color = LIME, Wide = V3(80, 50, 10), Scale = 1.1, To = SMILE, N = 1.4 },
		{
			HIT + 0.3,
			"Petals",
			V3(0, 18, 0),
			Color = rgb(255, 214, 236),
			Wide = V3(90, 20, 40),
			Scale = 1,
			To = SMILE,
			N = 1.6,
		},
		-- the flower
		{ SMILE + 0.45, "Halo", TOUCHES + V3(1.4, 2.4, -0.6), Color = LIME, Scale = 0.1 },
		{
			SMILE,
			"Petals",
			TOUCHES + V3(0, 7, 2),
			Color = rgb(255, 226, 236),
			Wide = V3(20, 3, 8),
			Scale = 0.26,
			To = FALL,
			N = 0.7,
		},
		{
			SMILE,
			"Embers",
			TOUCHES + V3(0, -6, 0),
			Color = GOLD,
			Wide = V3(20, 1, 10),
			Scale = 0.18,
			To = FALL,
			N = 0.8,
		},
		{ DROPS, "Grit", TOUCHES + V3(1.6, -1.6, -1), Color = DUST, Scale = 0.2 },
		-- morning
		{
			FALL,
			"Embers",
			V3(0, 0.6, 6),
			Color = rgb(255, 230, 160),
			Wide = V3(60, 1, 40),
			Scale = 0.35,
			To = Film.Total,
			N = 0.9,
		},
		{
			FALL,
			"Petals",
			V3(0, 14, 0),
			Color = rgb(255, 226, 236),
			Wide = V3(50, 8, 30),
			Scale = 0.45,
			To = Film.Total,
			N = 0.7,
		},
		{ STOPS + 0.35, "Inward", V3(0, 2, -8), Color = LIME, Scale = 0.24, To = Film.Land, N = 0.9 },
		{ Film.Land, "Nova", V3(0, 2.5, -8), Color = LIME, Scale = 0.32 },
		{ Film.Land, "Chunks", V3(0, 2, -8), Color = DUST, Scale = 0.6, N = 1.3 },
		{ Film.Land, "Dust", V3(0, 0.6, -8), Color = DUST, Scale = 0.8, N = 0.6 },
		{ Film.Land + 0.5, "Dome", V3(0, 6.5, -8), Color = LIME, Scale = 0.4, N = 0.7 },
	}
	-- rain: { x, z, wide, deep, scale }; an emitter gives 100 drops a second at most
	for _, a in
		{
			{ -6, -24, 26, 12, 0.13 },
			{ 4, -14, 34, 14, 0.17 },
			{ -4, 2, 60, 20, 0.22 },
			{ 6, 24, 90, 24, 0.3 },
			{ 0, 60, 150, 40, 0.42 },
		}
	do
		local wide = V3(a[3], 1, a[4])
		for first = 0, if low or a[5] > 0.2 then 0 else 1 do
			table.insert(rowsFx, {
				RAIN + 1 + 0.5 * first,
				"Lines",
				V3(a[1], 40 + 8 * first, a[2]),
				Color = RAINY,
				Wide = wide,
				Scale = a[5],
				To = RISE + 1.9,
				N = 1.1,
				Dir = Enum.NormalId.Bottom,
			})
		end
	end
	for i in herd do -- where one stands up
		local p = places[i]
		local at = wakes(p[1], p[2])
		table.insert(rowsFx, { at, "Dust", V3(p[1], 0.8, p[2]), Color = DUST, Scale = 0.8, N = 0.7 })
		table.insert(rowsFx, { at, "Chunks", V3(p[1], 1.4, p[2]), Color = DUST, Scale = 0.6, N = 0.8 })
	end
	for i = 0, math.floor((MEET - RUN) / 0.3) - 1 do -- his steps
		local at = RUN + 0.05 + 0.3 * i
		table.insert(rowsFx, { at, "Grit", V3(runs(at), 0.6, 0), Color = DUST, Scale = 0.3, N = 0.6 })
	end
	local particles = Fx.Build(stage, rowsFx)

	-- the die
	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), Film.Land + 0.5)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), Film.Land + 0.8)
	stage.at(BREAKS_OUT, function()
		stage.shake(0.3)
	end)
	stage.at(RISE + 0.45, function()
		stage.shake(0.35)
	end)
	stage.at(ANSWER, function()
		stage.shake(0.15)
	end)
	stage.at(HIT, function()
		stage.flash(rgb(236, 255, 200), 0.6, 0.3)
		stage.shake(1)
	end)
	stage.at(STANDS_UP + 0.2, function()
		stage.shake(0.7)
	end)
	stage.at(Film.Land, function()
		stage.flash(LIME, 0.35, 0.3)
		stage.shake(0.3)
	end)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function hold(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local function ground(colour: Color3, top: Color3)
		above.part.Color = top
		above.put(CF(0, 690, 0))
		below.put(CF(0, -690, 0))
		land.part.Color = colour
		land.put(CF(0, -1, 0))
	end
	local function weather(now) -- a light that changes inside a shot
		sky(now)
		Kit.Grade(now)
		above.part.Color = now.Sky
	end
	local EARTH, GREEN = rgb(64, 40, 32), rgb(72, 104, 44)
	local function beats(t: number): number -- something in there breathes, once in 1.5 seconds
		return math.max(math.sin(t * 4.2), 0) ^ 3
	end
	local function lightning(t: number): number
		local f = 0
		for _, at in { RAIN + 2.35, RAIN + 2.52, HAND - 0.9 } do
			if t >= at then
				f = math.max(f, 1 - (t - at) / 0.3)
			end
		end
		return if still then 0 else f
	end

	local shots = {
		{ -- 1: rain on a dry plain
			from = RAIN,
			enter = function()
				ground(EARTH, STORM.Sky)
				show("plain")
				show("wide")
				show("ridge")
				show("city")
				show("windows")
				core.put(CFrame.identity, 0.94)
			end,
			step = function(t)
				local f = lightning(t)
				weather(mix(STORM, FLASHED, f))
				local b = beats(t)
				mound(0.6 + 0.6 * b, 0)
				core.part.Color = BLACK:Lerp(SAP, 0.5 + 0.4 * b)
				halo(V3(0, 4, 1), 30, 18, 0, 0.16 + 0.2 * b)
				for i, c in clods do
					c.put(CF(-26 + 11 * i, 0.1, -16 + 9 * (i % 3)) * turned(0, i, 0), 0.3 + 0.12 * (i % 3))
				end
				key.Color = PALE
				keyAt(V3(-16, 16, -20))
				key.Brightness = 1.1 + 0.8 * f
				back.Color = LIME
				backAt(V3(0, 8, 0))
				back.Brightness = 0.2 + 0.3 * b
				local c = hold(t, 0, 4.4)
				cam(
					path({ { -0.6, V3(-9, 2.4, -58) }, { 5, V3(-4, 4.2, -30) } }, c),
					path({ { -0.6, V3(-3, 10, 0) }, { 5, V3(-1, 5.6, 0) } }, c),
					path({ { 0, 46 }, { 5, 42 } }, c)
				)
			end,
		},
		{ -- 2: a fist
			from = HAND,
			enter = function()
				ground(EARTH, STORM.Sky)
				show("plain")
				show("ridge")
				show("city")
				show("windows")
				core.put(CFrame.identity, 0.94)
			end,
			step = function(t)
				local out = t - BREAKS_OUT
				local b = if out < 0 then beats(t * 1.5) else 1
				mound(0.6 + 0.6 * b + 1.2 * rise(ramp(out, 0, 0.2)), 0)
				core.part.Color = BLACK:Lerp(SAP, 0.5 + 0.35 * b)
				local u = rise(ramp(out, 0, 0.32))
				local shiver = math.sin(out * 46) * math.max(1 - out * 1.4, 0) * 0.05
				if out < 0 then
					arm.hide()
				else
					arm.put(CF(shiver, 5.1 - 6.4 * (1 - u), 0) * turned(rad(-4), rad(150), rad(5 + 40 * shiver)), 1)
				end
				local grown = pop(ramp(t, BLOOMS, BLOOMS + 0.7))
				if t > BLOOMS then
					bloom.put(CF(0.1, 10, -0.2) * turned(0.1, 0.2, 0.08 * math.sin(t * 3)), 0.72 * grown)
				end
				halo(V3(0, 6.5, 0.6), 16, 10, 0, 0.16 + 0.14 * b)
				key.Color = PALE
				keyAt(V3(-7, 14, -10))
				key.Brightness = 0.75
				back.Color = LIME
				backAt(V3(2.5, 7, -2.5))
				back.Brightness = 0.22
				local c = hold(t - HAND, 1, 3.4)
				cam(
					path({ { -0.4, V3(-3, 6, -21) }, { 3.8, V3(-1.6, 8.2, -14.4) } }, c),
					path({
						{ -0.4, V3(0, 6.6, 0) },
						{ 1.3, V3(0, 7.4, 0) },
						{ 2.4, V3(0, 9, 0) },
						{ 3.8, V3(0, 9.3, 0) },
					}, c),
					path({ { 0, 42 }, { 3.8, 36 } }, c)
				)
			end,
		},
		{ -- 3: somebody gets up
			from = RISE,
			enter = function()
				ground(EARTH, STORM.Sky)
				show("plain")
				show("ridge")
				show("stars")
			end,
			step = function(t)
				local s = t - RISE
				local clear = ramp(s, 1.9, 3.4)
				weather(mix(Film.Light[3], light(CLEAR, { Moon = false }), clear))
				groups.stars[1][1].part.Transparency = 1 - clear
				him.stand(CFrame.identity, "FilmWake", s + 0.15)
				mound(1.5, rise(ramp(s, 0.25, 1.15)) * 0.98)
				core.hide()
				halo(V3(0, 2, 2), 30, 14, 0, 0.32 * (1 - ramp(s, 0.6, 2.6)))
				key.Color = PALE
				keyAt(V3(-9, 15, -13))
				key.Brightness = 0.7 + 0.7 * clear
				back.Color = LIME
				backAt(V3(3, 2.5, -6))
				back.Brightness = 0.6 * (1 - 0.8 * ramp(s, 0.8, 3))
				local c = hold(s, 1.6, 4.4)
				cam(
					path({ { -0.3, V3(-4, 2.6, -26) }, { 1.6, V3(-3.4, 3.2, -22) }, { 4.8, V3(-2.4, 7.6, -16) } }, c),
					path({ { -0.3, V3(0, 4.2, 0) }, { 1.6, V3(0, 5.4, 0) }, { 4.8, V3(0, 8.3, 0) } }, c),
					path({ { 0, 44 }, { 4.8, 42 } }, c)
				)
			end,
		},
		{ -- 4: the earth answers
			from = TOUCH,
			enter = function()
				ground(EARTH, CLEAR.Sky)
				show("plain")
				show("wide")
				show("ridge")
				show("stars")
				show("city")
				show("windows")
			end,
			step = function(t)
				local s, after = t - TOUCH, t - ANSWER
				local dawn = ramp(s, 1.8, 4.8)
				weather(mix(light(CLEAR, { Moon = false }), EARLY, dawn))
				groups.stars[1][1].part.Transparency = dawn
				him.stand(CFrame.identity, "FilmTouch", s + 0.1)
				if after > 0 then
					local k = math.min(after * SPREAD / 62, 1)
					discs[1].put(CF(0, 0, -1) * turned(0, 0.4 * k, 0), V3(k, math.min(0.4 + k, 1), k))
					if after < 2.4 then
						local wide = math.min(after * SPREAD, 58 + 3 * after) / 11.55 -- the mesh is that wide
						ring.part.Transparency = ramp(after, 1.5, 2.4)
						ring.put(CF(0, 1.1, -1), V3(wide, 5, wide))
					else
						ring.hide()
					end
				end
				for i in tufts do -- in rings, as the green gets there
					local a, r = i * 2.4, 9 + 44 * math.sqrt(noise(i, 4))
					local x, z = r * math.sin(a), r * math.cos(a)
					tuft(i, x, z, ramp(t, wakes(x, z), wakes(x, z) + 0.45))
				end
				for i, one in herd do
					local p = places[i]
					local u = ramp(t, wakes(p[1], p[2]), wakes(p[1], p[2]) + 0.9)
					if u > 0 then
						local up = rise(u)
						one(
							CF(p[1], 0.5 - 9.5 * (1 - up), p[2])
								* turned(0, rad(p[3]), rad(5 * math.sin(u * 14) * (1 - u)))
						)
					end
					if clods[i] then
						local swell = ramp(t, wakes(p[1], p[2]) - 0.5, wakes(p[1], p[2]) + 0.1)
						local gone = 1 - ramp(u, 0.1, 0.6)
						if swell * gone > 0.02 then
							clods[i].put(
								CF(p[1], 0, p[2]) * turned(0, i, 0),
								V3(1, 0.8, 1) * (0.4 + 0.8 * swell) * gone
							)
						else
							clods[i].hide()
						end
					end
				end
				local reach = ramp(after, 0, 1.6)
				halo(
					V3(0, 1.2, -3),
					26 + 40 * reach,
					12,
					0,
					0.4 * (1 - reach) * math.min(after * 9 + 1, 1) * (if after > 0 then 1 else 0)
				)
				key.Color = PALE
				keyAt(V3(-10, 16, -14))
				key.Brightness = 1.2 - 0.4 * dawn
				back.Color = LIME
				backAt(V3(0, 3.5, -7))
				back.Brightness = if after > 0 then 1.4 * (1 - 0.7 * ramp(after, 0.2, 2)) else 0.2
				local c = hold(s, 2.6, 4.8)
				cam(
					path({
						{ -0.2, V3(-5, 6.4, -20) },
						{ 1.7, V3(-3.6, 4.6, -17) },
						{ 3.5, V3(-4, 22, -50) },
						{ 5, V3(-5, 19, -54) },
					}, c),
					path(
						{ { -0.2, V3(0, 6, 0) }, { 1.7, V3(0, 3.8, -1) }, { 3.5, V3(0, 5, 4) }, { 5, V3(0, 7, 4) } },
						c
					),
					path({ { 0, 44 }, { 1.6, 42 }, { 3.4, 46 }, { 5, 46 } }, c)
				)
			end,
		},
		{ -- 5: he runs with them
			from = RUN,
			enter = function()
				ground(EARTH, DAWN.Sky)
				show("plain")
				show("wide")
				show("ridge")
			end,
			step = function(t)
				local s = t - RUN
				local x = runs(t)
				him.stand(CF(x, 0.4, 0) * LEFT, "FilmRun", s % 0.6)
				-- { ahead of him, z, bounds a second, size of its sway }
				for i, one in herd do
					local p = ({
						{ 9, -9, 1.55 },
						{ -9, -12, 1.4 },
						{ 15, 8, 1.5 },
						{ -5, 13, 1.1 },
						{ -16, 7, 1.45 },
						{ 24, -3, 1.6 },
						{ 5, 20, 1.5 },
					})[i]
					local ahead = p[1] + (if i == 1 then 3 * s else 1.5 * math.sin(s * 0.9 + i))
					one(CF(x - ahead, 0.4, p[2]) * LEFT, s * p[3] + 0.23 * i)
				end
				for i, d in discs do -- the green keeps up with him
					local at = 62 - 24 * i
					local k = math.clamp((at + 6 - x) / 62, 0, 0.62)
					if k > 0.02 then
						d.put(CF(at, 0.03 * i, 5) * turned(0, i, 0), V3(k, math.min(0.3 + k, 1), k))
					else
						d.hide()
					end
				end
				for i in tufts do
					local a = 58 - 118 * (i / #tufts)
					local z = -15 + 42 * noise(i, 2)
					tuft(i, a, if math.abs(z) < 3 then z + 6 else z, ramp(a - x, -2, 7))
				end
				key.Color = rgb(255, 214, 150)
				keyAt(V3(x - 8, 14, -14))
				key.Brightness = 0.7
				back.Color = GOLD
				backAt(V3(x - 10, 9, 12))
				back.Brightness = 0.8
				local c = hold(s, 0, 3.8)
				local by = if still then x else runs(RUN) - PACE * s
				cam(
					V3(by, 0, 0)
						+ path({ { -0.3, V3(4, 3, -25) }, { 1.6, V3(-7, 3.6, -25) }, { 4.2, V3(-17, 5, -23) } }, c),
					V3(by, 0, 0)
						+ path({ { -0.3, V3(-1, 6.4, 0) }, { 1.6, V3(-2, 6.4, 0) }, { 4.2, V3(-2, 6.6, 0) } }, c),
					path({ { 0, 50 }, { 4.2, 54 } }, c)
				)
			end,
		},
		{ -- 6: a king on the road
			from = MEET,
			enter = function()
				ground(GREEN, DAWN.Sky)
				show("green")
				show("ridge")
				show("road", RIGHT)
				show("wall", CF(-150, 0, 0) * RIGHT)
				meadow(8, 14, 90, 76, function(_, z)
					return z > 15 or z < -15 and z > -21
				end)
			end,
			step = function(t)
				local s = t - MEET
				him.stand(CF(START + V3(0, ROAD, 0)) * LEFT, "FilmMeet", s)
				king.stand(CF(KING + V3(0, ROAD, 0)) * RIGHT, "FilmPalm", s - 1.2)
				for i, one in herd do -- they have stopped behind him
					one(CF(START.X + 9 + 7 * (i % 3), 0.4, 13 + 5 * i) * turned(0, rad(70 + 9 * i), 0))
				end
				key.Color = rgb(255, 206, 140)
				keyAt(V3(4, 13, -14))
				key.Brightness = 0.45
				back.Color = GOLD
				backAt(V3(KING.X - 6, 12, 6))
				back.Brightness = 0.35
				local c = hold(s, 1.2, 3.6)
				cam(
					path({ { -0.3, V3(33, 9.5, -9) }, { 1.2, V3(32, 9, -11) }, { 3.9, V3(12, 5.6, -35) } }, c),
					path({ { -0.3, V3(-12, 7.4, 0) }, { 1.2, V3(-8, 7.2, 0) }, { 3.9, V3(8, 7, 0) } }, c),
					path({ { 0, 46 }, { 3.9, 48 } }, c)
				)
			end,
		},
		{ -- 7: fist in palm
			from = CLASH,
			enter = function()
				ground(GREEN, DAWN.Sky)
				show("green")
				show("ridge")
				show("road", RIGHT)
				show("city")
			end,
			step = function(t)
				local s, hit = t - CLASH, t - HIT
				-- he hangs in the air for a moment
				local clip = path({ { 0, 0.05 }, { 0.35, 0.16 }, { 0.62, 0.42 }, { 1.36, 0.62 }, { 1.5, 0.78 } }, s)
				local go = path({ { 0.35, 0 }, { 0.62, 0.5 }, { 1.36, 0.8 }, { 1.5, 1 }, { 9, 1 } }, s)
				local arch = 2.4 * math.sin(math.pi * math.min(go, 1))
				local pushed = V3(-0.35 * rise(ramp(hit, 0, 0.4)), 0, 0)
				him.stand(
					CF(START:Lerp(STRUCK, go) + V3(0, ROAD + arch, 0) + (if hit > 0 then pushed else Vector3.zero))
						* LEFT,
					"FilmBlow",
					if hit > 0 then 0.78 + hit else clip
				)
				king.stand(
					CF(KING + V3(0, ROAD, 0) + (if hit > 0 then pushed else Vector3.zero)) * RIGHT,
					"FilmHold",
					if hit > 0 then 0.7 + 0.3 * hit else 0.3
				)
				meadow(0, 6, 150, 130, function(_, z)
					return z > 15 or z < -30
				end, function(x, z) -- the grass lies down as the blow passes
					local d = math.sqrt(x * x + z * z)
					local bent = path({ { 0, 0 }, { 0.12, 1 }, { 1.5, 0.35 }, { 2.8, 0.12 } }, hit - d / 90)
					local yaw = math.atan2(-x, -z)
					return turned(0, yaw, 0) * turned(rad(-68 * bent), 0, 0) * turned(0, -yaw, 0)
				end)
				-- what stands behind them
				local up = t - STANDS_UP
				local g = rise(ramp(up, 0, 1.5))
				if up > 0 then
					local shake = V3(0.6 * math.sin(up * 41), 0, 0) * (1 - ramp(up, 0.6, 1.6))
					local at =
						CFrame.lookAt(V3(80, -92 * (1 - g) - 3, 50) + shake, V3(-10, -92 * (1 - g) - 3, -84) + shake)
					giant.put(at, 0.92)
					eyes.part.Transparency = 1 - ramp(up, 1, 1.4)
					eyes.put(at, 0.92)
				end
				for n in gates do
					local since = up - 0.1 * n
					gate(
						n,
						pop(ramp(since, 0, 0.35)) * (if since > 0 then 1 else 0),
						0.3 * up * (if n % 2 == 0 then 1 else -1),
						0.6 * rise(ramp(since, 0.6, 1.1))
					)
				end
				local burst = if hit > 0 then 1 - ramp(hit, 0, 2.4) else 0
				halo(TOUCHES + V3(0, 0, -1), 60 * burst, 44 * burst, 0, 0.5 * burst)
				key.Color = GOLD
				keyAt(V3(-12, 18, -16))
				key.Brightness = 0.3 + 0.3 * g
				back.Color = LIME
				backAt(V3(20, 16, -14))
				back.Brightness = 0.6 * g
				local c = hold(s, 2.4, 4.4)
				cam(
					path({
						{ 0, V3(15, 3.4, -33) },
						{ 1.5, V3(5, 3.8, -31) },
						{ 1.8, V3(5, 3.9, -32) },
						{ 3.3, V3(6, 9, -142) },
						{ 4.6, V3(3, 10, -150) },
					}, c),
					path({
						{ 0, V3(11, 9, 0) },
						{ 1.5, V3(2, 9, 0) },
						{ 1.8, V3(2, 9, 0) },
						{ 3.3, V3(8, 30, 0) },
						{ 4.6, V3(8, 31, 0) },
					}, c),
					path({ { 0, 50 }, { 1.5, 48 }, { 1.8, 48 }, { 3.3, 46 }, { 4.6, 45 } }, c)
				)
			end,
		},
		{ -- 8: a flower
			from = SMILE,
			enter = function()
				ground(GREEN, DAWN.Sky)
				show("green")
				show("ridge")
				show("road", RIGHT)
				show("city")
				meadow(0, 26, 80, 60, function(_, z)
					return z > 15
				end)
			end,
			step = function(t)
				local s = t - SMILE
				him.stand(CF(STRUCK + V3(-0.35, ROAD, 0)) * LEFT, "FilmPeace", s)
				king.stand(CF(KING + V3(-0.35, ROAD, 0)) * RIGHT, "FilmHold", 1.5 + s)
				local grown = pop(ramp(s, 0.35, 1.05))
				local hand = him.bone("Hand_R").Position
				if s > 0.35 then
					bloom.put(
						CF(hand + path({ { 1.8, V3(-1.5, 1.3, -0.9) }, { 2.7, V3(-2.4, 0.9, -0.4) } }, s))
							* turned(rad(-14), rad(10), rad(8 + 4 * math.sin(s * 3))),
						0.62 * grown
					)
				end
				local since = t - DROPS
				local from = TOUCHES + V3(0.9, -1.1, -1.4)
				if since > 0 then
					lump.put(CF(from - V3(0, 22 * since * since, 0.6 * since)) * turned(-3 * since, 1, 2 * since), 0.26)
				end
				key.Color = rgb(255, 214, 160)
				keyAt(TOUCHES + V3(-1, 5, -9))
				key.Brightness = 0.55
				back.Color = LIME
				backAt(hand + V3(-0.6, 3, -2))
				back.Brightness = 0.35 * math.min(grown, 1)
				local c = hold(s, 1.6, 2.7)
				cam(TOUCHES + path({
					{ -0.2, V3(-2.6, 1.6, -9.6) },
					{ 1, V3(-1.8, 1.6, -9.8) },
					{ 2.2, V3(-9.4, 2.6, -12.6) },
					{ 3, V3(-10, 2.6, -12.8) },
				}, c), TOUCHES + path({
					{ -0.2, V3(0.6, 0.7, 0) },
					{ 1, V3(0.6, 0.8, 0) },
					{ 2.2, V3(2.6, 0.9, 0) },
					{ 3, V3(2.6, 0.7, 0) },
				}, c), path({ { 0, 40 }, { 1, 40 }, { 2.3, 44 }, { 3, 44 } }, c))
			end,
		},
		{ -- 9: a lump of clay
			from = FALL,
			enter = function()
				ground(GREEN, MORNING.Sky)
				show("green")
				show("ridge")
				show("road", CF(-9, 0, 60))
				show("wall", CF(-9, 0, 190))
				meadow(-4, 14, 90, 60, function(x, z)
					return math.abs(x + 9) > 15 and (math.abs(x) > 8 or z > 4) or z < -8 and x < -12
				end)
				for i = 1, 8 do -- where the road ends
					tuft(i, -21 + 2.9 * i, 0.4 + noise(i, 3), 0.62)
				end
			end,
			step = function(t)
				local s = t - FALL
				local gone = 2.4 * s
				king.walk(CF(-13.6, ROAD, 44 + gone) * AWAY, gone)
				him.walk(CF(-4.4, ROAD, 46 + gone) * AWAY, gone + 1)
				herd[1](CF(9, 0.4, 42 + gone) * AWAY, 0.55 * s, 0.4)
				inside.put(CF(-9, 16, 204))
				sunny(V3(-9, 12, 172), 50, 50, 0, 0.6)
				-- it rolls down to us and lies still; then it has corners
				local u = ramp(s, 0, STOPS - FALL)
				local roll = 1 - (1 - u) ^ 2
				local where = V3(9 * (1 - roll), 1.7 + 1.2 * math.abs(math.sin(roll * 9)) * (1 - roll), 6 - 14 * roll)
				local age = t - Film.Land
				if age < 0 then
					local swell = ramp(t, STOPS + 0.35, Film.Land)
					local shiver = 0.06 * math.sin(t * 60) * swell
					local cf = CF(where + V3(shiver, 0.2 * swell, 0))
					lump.put(cf * turned(-6 * (1 - roll), 0.5, 3 * (1 - roll)) * CF(0, -1.8, 0), 0.78 + 0.22 * swell)
					if t > STOPS then
						sprout.put(CF(where + V3(0, 1.4, 0)), 0.9 * pop(ramp(t, STOPS, STOPS + 0.5)))
					end
					halo(where, 16 * swell, 16 * swell, 0, 0.45 * swell)
				else
					lump.hide()
					sprout.put(
						CF(-0.9, DIE_SIZE + 0.55, -8.6) * turned(0, 0.4, 0.05 * math.sin(t * 2.4)),
						0.95 * pop(ramp(age, 0.35, 0.9))
					)
					halo(V3(0, 4, -7), 30, 30, 0, 0.5 * (1 - ramp(age, 0, 1.2)))
				end
				local stand = 1 - rise(ramp(t, Film.Land, Film.Land + 0.4))
				cube:PivotTo(
					if age < 0
						then CF(0, -3000, 0)
						else stage.origin * CF(
							0,
							0.6 + DIE_SIZE / 2 + 1.6 * stand * math.abs(math.cos(age * 9)),
							-8
						) * turned(0, rad(34) + 1.4 * stand, 0)
				)
				key.Color = rgb(255, 232, 190)
				keyAt(V3(-6, 11, -17))
				key.Brightness = 0.45
				back.Color = rgb(255, 214, 150)
				backAt(V3(3, 13, 8))
				back.Brightness = 0.5
				local c = hold(s, 2.4, 5.7)
				cam(
					path({
						{ -0.2, V3(-1, 3, -26) },
						{ 1.6, V3(-1.4, 3.4, -25) },
						{ 3, V3(-2.4, 7.6, -29) },
						{ 5.9, V3(-1.8, 8.4, -28.4) },
					}, c),
					path({
						{ -0.2, V3(0, 6, 0) },
						{ 1.6, V3(-0.8, 4, -8) },
						{ 3, V3(-0.8, 3.9, -8) },
						{ 5.9, V3(-0.8, 3.8, -8) },
					}, c),
					path({ { 0, 50 }, { 3, 48 }, { 5.9, 47 } }, c)
				)
			end,
		},
	}
	local step = kit.shots(Film, sky, shots, particles)
	return function(t: number)
		if t < FALL then
			cube:PivotTo(CF(0, -3000, 0))
		end
		step(t)
	end
end

return Film
