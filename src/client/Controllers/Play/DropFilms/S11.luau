-- "The Eighth Gate": the drop film of S11 (storyboard: docs/DROP_CUTSCENES.md), the answer to "Seven Gates" (S09). Every night she walks out to her
-- island and locks seven gates, alone. This night a petal falls down to her from the world above. Then the black flood comes: she plants her staff, the
-- seven gates slide round to her and stand as one wall, seven keys turn, and the flood falls as ash. The petal flies on to a gate that was never there
-- and that she has no key for. It opens by itself, and her sister stands in the light. An owl carries the open lock to us: it is the die.
-- The world lies to +Z of her island (the way, the lamps, the flood); a shot that looks to -Z turns it round (AWAY). Set: tools/dice_props/KUR.py.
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
local PALE = rgb(206, 220, 246)
local CYAN, COLD = rgb(120, 226, 240), rgb(40, 140, 165) -- COLD is for Neon, which burns brighter than its colour
local PINK, WARM = rgb(255, 150, 200), rgb(255, 206, 140)
local GOLD, EYES = rgb(218, 122, 28), rgb(216, 128, 26) -- for Neon: the light of the keys, the eyes of the owls
local RED, ASH = rgb(200, 30, 54), rgb(150, 160, 170)
local DOWN = Enum.NormalId.Bottom

local Film = {
	Total = 38.6,
	Scene = "FilmSceneS11",
	Score = "FilmScoreS11",
	Land = 35.4, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local WALK, LOCKS, PETAL, HEARS, WINGS, HOLDS, GOES, OPENS, FALL = 0, 4.6, 9, 13.5, 17, 20.5, 24.9, 28.3, 32.8
local KNOCK = LOCKS + 0.85 -- her staff on the stone; the first gate shuts half a second later
local CAUGHT = PETAL + 3 -- the petal in her hand
local PLANT = WINGS + 1.6 -- the cloak opens
local BREAKS = HOLDS + 0.5 -- the flood on the gates
local TURN = HOLDS + 3.2 -- seven keys
local LANDS = OPENS + 1.15 -- the petal on the lock
local SWINGS = OPENS + 1.75 -- the eighth gate opens
local DROPS = FALL + 1.45 -- the owl lets go
local DIE_SIZE = 4.6
local RING, LOCK, HALF = 30, 7.6, 5 -- of the gates: how far from her, the lock's height, half the opening
local AWAY = turned(0, math.pi, 0)
local FRONT = CF(0, 0, -16) * AWAY -- the last shot looks from the other side: +Z is the eighth gate
local TEETH = turned(math.pi / 2, 0, 0) -- a key points along the look vector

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

local CAVE = {
	Sky = rgb(4, 7, 16),
	Glow = rgb(12, 26, 42),
	Ambient = rgb(92, 102, 140),
	Fog = rgb(14, 26, 44),
	Density = 0.1,
	Contrast = 0.08,
	Saturation = -0.08,
	Bloom = 0.34,
	Cloud = rgb(26, 42, 64),
	Thin = 0.6,
}
local FLOOD = light(CAVE, {
	Sky = rgb(12, 3, 8),
	Glow = rgb(70, 10, 24),
	Ambient = rgb(108, 82, 108),
	Fog = rgb(40, 10, 22),
	Cloud = rgb(80, 16, 30),
	Thin = 0.3,
	Saturation = 0,
})
local QUIET = light(CAVE, { -- afterwards: ash in the air
	Sky = rgb(12, 14, 22),
	Glow = rgb(40, 42, 54),
	Ambient = rgb(92, 92, 112),
	Fog = rgb(34, 36, 48),
	Density = 0.1,
	Saturation = -0.02,
	Cloud = rgb(52, 56, 72),
})
local LIT = light(CAVE, { -- a morning comes in through a gate
	Sky = rgb(22, 18, 24),
	Glow = rgb(132, 88, 50),
	Ambient = rgb(132, 114, 106),
	Fog = rgb(104, 74, 50),
	Density = 0.1,
	Saturation = 0.06,
	Cloud = rgb(120, 84, 62),
})

Film.Light = {
	CAVE,
	light(CAVE, { Density = 0.07 }),
	light(CAVE, { Density = 0.05, Focus = 14, Sharp = 9, Blur = 0.55 }),
	light(CAVE, { Density = 0.06 }),
	light(FLOOD, { Density = 0.05 }),
	light(FLOOD, { Density = 0.05 }),
	QUIET,
	light(QUIET, { Density = 0.08 }),
	light(LIT, { Density = 0.05, Focus = 21, Sharp = 13, Blur = 0.4 }),
}

Film.Cast = { "RB13", "RB11" } -- the figures in it

function Film.Keys(): { string }
	local keys = { "GteOwl", "GteOwlEyes", "GteFlowersA", "GteFlowersB" }
	for key in Meshes do
		if key:match("^Kur") then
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
	local above = kit.block(V3(1900, 1, 1900), CAVE.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), BLACK)
	local water = kit.block(V3(1800, 2, 1800), rgb(5, 9, 16), nil, { Reflectance = 0.06 })
	local ripples = kit.skin(water, "Water", 90)
	ripples.Transparency = 0.86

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

	add("isle", "KurIsle", 0, 0, 0)
	for _, w in { { 0, 300, 0, 1.5 }, { 250, 60, 90, 1.4 }, { -250, 60, -90, 1.4 } } do
		add("cave", "KurCliff", w[1], -6, w[2], w[3], w[4])
		add("cave", "KurCliffGlow", w[1], -6, w[2], w[3], w[4], lit(rgb(30, 96, 116)))
	end
	add("cave", "KurTeeth", 0, 118, 90, 0, 1.6)
	add("cave", "KurTeeth", -20, 132, 190, 160, 2)
	for i, p in { { 104, 150, 1.1 }, { -112, 122, 1 }, { -58, 236, 1.3 }, { 52, 262, 1.2 }, { 176, 214, 1.3 } } do
		if not low or i <= 3 then
			add("cave", if i % 2 == 0 then "KurSpireB" else "KurSpireA", p[1], -4, p[2], 70 * i, p[3])
		end
	end
	for side = -1, 1, 2 do
		add("guards", "GteOwl", 9.6 * side, 0, 36.4, 14 * side, 1.3)
		add("guards", "GteOwlEyes", 9.6 * side, 0, 36.4, 14 * side, 1.3, lit(EYES))
	end
	-- the way and the small lamps on the water: { flames, where, how far out }
	local fires = {}
	local LAND = if low then 2 else 3
	for n = 0, LAND do
		add("way", "KurWay", 0, 0, 55 + 44 * n)
		table.insert(fires, { kit.piece("KurWayFlames", lit(COLD)), CF(0, 0, 55 + 44 * n), 55 + 44 * n })
	end
	for n = 0, if low then 1 else 2 do
		for side = -1, 1, 2 do
			local at = CF(80 * side, -1.5, 66 + 64 * n) * turned(0, if side > 0 then 0 else math.pi, 0)
			table.insert(groups.way, { kit.piece("KurLamps"), at, 1 })
			table.insert(fires, { kit.piece("KurLampsFlames", lit(COLD)), at, 66 + 64 * n })
		end
	end
	local function burn(t: number, at: CFrame, alive: (number) -> number) -- alive: 0..1 by how far out they are
		for i, f in fires do
			local k = alive(f[3])
			if k > 0.02 then
				f[1].put(at * f[2], V3(1, k * (1 + 0.07 * math.sin(t * 9 + i * 2)), 1))
			else
				f[1].hide()
			end
		end
	end

	-- the seven gates, on a ring round her
	local gates = {}
	for i = 1, 7 do
		gates[i] = {
			frame = kit.piece("KurGate"),
			left = kit.piece("KurDoorL"),
			right = kit.piece("KurDoorR"),
			lock = kit.piece("KurLock"),
			glow = kit.piece("KurLockGlow", lit(COLD)),
			key = kit.piece("KurKey"),
			seam = kit.block(V3(0.4, 14.6, 0.5), GOLD, NEON),
			spill = kit.card("SoftGlow", rgb(255, 170, 74)),
		}
	end
	-- turn: where on the ring (0 = the side of the flood); open 1 = its leaves stand out; lock 0..1 = the lock has sprung over the crack
	local function gate(i: number, turn: number, lift: number, open: number, lock: number, colour: Color3?): CFrame
		local g = gates[i]
		local at = turned(0, turn, 0) * CF(0, lift, RING)
		g.frame.put(at)
		g.left.put(at * CF(HALF, 0, 0) * turned(0, 1.8 * open, 0))
		g.right.put(at * CF(-HALF, 0, 0) * turned(0, -1.8 * open, 0))
		if lock > 0.02 then
			g.lock.put(at * CF(0, LOCK, 0), lock)
			g.glow.put(at * CF(0, LOCK, 0), lock)
			g.glow.part.Color = colour or COLD
		else
			g.lock.hide()
			g.glow.hide()
		end
		g.key.hide()
		return at
	end
	local function glows(i: number, at: CFrame, much: number) -- the light that comes through the crack once its key has turned
		local g = gates[i]
		g.seam.put(at * CF(0, 7.5, -0.75), V3(1, math.min(much, 1), 1)) -- from the lock up and down
		g.spill(at * V3(0, 7, -2.2), 9 * much, 22 * much, 0, 0.42 * math.min(much, 1))
	end
	local function apart(i: number): number -- all round her
		return rad(360 / 7 * (i - 4))
	end
	local function wall(i: number): number -- shoulder to shoulder, towards the flood
		return rad(32.4 * (i - 4))
	end

	-- the flood: tar, what burns in it, and what it turns into
	local tar, veins, ash =
		kit.piece("KurWave"), kit.piece("KurWaveVeins", lit(rgb(170, 14, 36))), kit.piece("KurWaveAsh")
	local tar2 = kit.piece("KurWave")

	-- owls that fly
	local birds = {}
	for i = 1, if low then 4 else 8 do
		birds[i] =
			{ kit.piece("KurOwl"), kit.piece("KurWingL"), kit.piece("KurWingR"), kit.piece("GteOwlEyes", lit(EYES)) }
	end
	local function bird(i: number, cf: CFrame, flap: number, size: number)
		local b = birds[i]
		if b == nil then
			return
		end
		local a = 0.18 + 0.72 * flap
		local up = cf * CF(0, -0.35 * flap * size, 0)
		b[1].put(up, size)
		b[2].put(up * CF(-0.45 * size, 0.25 * size, 0) * turned(0, 0, -a), size)
		b[3].put(up * CF(0.45 * size, 0.25 * size, 0) * turned(0, 0, a), size)
		b[4].put(up * CF(0, -1.86 * size, -0.86 * size), 0.6 * size)
	end
	local function gone(i: number)
		for _, piece in birds[i] do
			piece.hide()
		end
	end
	local perched, eyes = kit.piece("GteOwl"), kit.piece("GteOwlEyes", lit(EYES))

	-- the eighth gate and the morning behind it
	local eighth, leafL, leafR = kit.piece("KurEighth"), kit.piece("KurEighthL"), kit.piece("KurEighthR")
	local morning = kit.block(V3(14.6, 19, 0.4), BLACK, NEON)
	local horizon = kit.card("SoftGlow", rgb(255, 232, 184)) -- the gold over the hills
	local ridge = lit(BLACK)
	ridge.DoubleSided = true
	local hills = kit.piece("KurHills", ridge)
	local cracks = {}
	for i, size in { V3(0.24, 15, 0.5), V3(9.8, 0.22, 0.5), V3(9.8, 0.22, 0.5) } do
		cracks[i] = kit.block(size, WARM, NEON)
	end
	local blooms = {}
	for i = 1, 6 do
		blooms[i] = kit.piece(if i % 2 == 0 then "GteFlowersA" else "GteFlowersB")
	end
	local function door(at: CFrame, open: number, shine: number) -- its front to -Z of at; the leaves open towards us
		eighth.put(at)
		leafL.put(at * CF(HALF, 0, 0) * turned(0, -2.2 * open, 0))
		leafR.put(at * CF(-HALF, 0, 0) * turned(0, 2.2 * open, 0))
		morning.part.Color = BLACK:Lerp(rgb(150, 116, 84), shine)
		morning.put(at * CF(0, 9, 8))
		horizon(at * V3(0, 7.6, 6.4), 34, 20, 0, 0.7 * shine)
		hills.put(at * CF(0, -5.8, 7.2), V3(1.2, 1.76, 1))
		hills.part.Color = BLACK:Lerp(rgb(136, 84, 52), shine)
		for i, c in cracks do
			c.part.Color = GOLD
			c.part.Transparency = math.max(open, 1 - shine)
			c.put(at * CF(0, if i == 1 then 7.6 elseif i == 2 then 15.2 else 0.12, if i == 1 then -0.75 else -0.3))
		end
	end

	local her, sister = kit.actor("RB13"), kit.actor("RB11")
	local pinions = { kit.piece("KurPinionL"), kit.piece("KurPinionR") }
	local function spread(at: CFrame, u: number, t: number) -- her wings: 0 = shut behind her, 1 = wide open
		for n, wing in pinions do
			local side = if n == 1 then -1 else 1
			local beat = 0.05 * math.sin(t * 2.3) * u
			wing.put(
				at * CF(0.9 * side, 7.6, 1.5) * turned(0, 0.95 * side * (1 - u), (0.12 - 1.15 * (1 - u) + beat) * side),
				V3(0.35 + 0.65 * u, 0.6 + 0.4 * u, 1)
			)
		end
	end
	local petal, padlock =
		kit.piece("KurPetal", { Color = rgb(255, 150, 200), TextureID = "", DoubleSided = true }),
		kit.piece("KurPadlock")
	local halo, shaft, dread =
		kit.card("SoftGlow", WHITE), kit.card("SoftGlow", PINK), kit.card("SoftGlow", rgb(255, 40, 60))
	local beam, sunny = kit.card("SoftGlow", rgb(120, 176, 226)), kit.card("SoftGlow", rgb(255, 188, 104)) -- from above; out of the gate
	local key, keyAt = kit.lamp(CYAN, 46)
	local back, backAt = kit.lamp(CYAN, 40)
	local function palm(): Vector3 -- over her left hand
		return her.bone("Hand_L").Position + V3(-0.3, 0.8, -0.9)
	end
	local function drift(at: Vector3, t: number, size: number) -- the petal turns over as it flies
		petal.put(CF(at) * turned(0.6 * math.sin(t * 2.1), t * 1.3, 0.7 * math.sin(t * 2.7)), size)
		halo(at, 5 * size, 5 * size, 0, 0.4)
	end

	local rowsFx = {
		-- ash falls all the time
		{
			WALK,
			"Ash",
			V3(-8, 14, -78),
			Color = ASH,
			Wide = V3(70, 34, 60),
			Scale = 0.3,
			To = LOCKS,
			N = 2,
			Dir = DOWN,
		},
		{
			LOCKS,
			"Ash",
			V3(0, 22, -20),
			Color = ASH,
			Wide = V3(80, 44, 90),
			Scale = 0.34,
			To = PETAL,
			N = 2,
			Dir = DOWN,
		},
		{
			PETAL,
			"Ash",
			V3(0, 12, 6),
			Color = ASH,
			Wide = V3(30, 16, 20),
			Scale = 0.16,
			To = HEARS,
			N = 1.2,
			Dir = DOWN,
		},
		{
			HEARS,
			"Ash",
			V3(0, 20, 0),
			Color = ASH,
			Wide = V3(70, 40, 60),
			Scale = 0.34,
			To = WINGS,
			N = 1.6,
			Dir = DOWN,
		},
		-- the staff on the stone
		{ KNOCK, "Ring", V3(-1.5, 0.5, -1.6), Color = CYAN, Scale = 1.3 },
		{ KNOCK, "Dust", V3(-1.5, 0.4, -1.6), Color = ASH, Scale = 0.6, N = 0.6 },
		{ KNOCK, "Spray", V3(-1.5, 0.4, -1.6), Color = CYAN, Scale = 0.5 },
		-- in her hand
		{ CAUGHT, "Halo", V3(-1.4, 7.6, -3.6), Color = PINK, Scale = 0.12 },
		{ PETAL + 1, "Embers", V3(-1.4, 6, -2), Color = PINK, Wide = V3(3, 1, 3), Scale = 0.12, To = HEARS, N = 0.4 },
		-- the flood far away
		{ HEARS + 1.4, "Embers", V3(0, 4, 90), Color = RED, Wide = V3(180, 10, 60), Scale = 1.2, To = WINGS, N = 1.6 },
		{
			HEARS + 1.6,
			"Smoke",
			V3(0, 10, 120),
			Color = rgb(60, 14, 24),
			Wide = V3(220, 10, 20),
			Scale = 2.2,
			To = WINGS,
			N = 0.8,
		},
		-- wings
		{ PLANT, "Slam", V3(1.5, 0.5, 6), Color = CYAN, Scale = 0.8 },
		{ PLANT, "Feathers", V3(0, 8, 3), Color = ASH, Scale = 1.1, N = 1.6 },
		{ PLANT + 0.1, "Feathers", V3(0, 12, -8), Color = ASH, Wide = V3(30, 8, 8), Scale = 0.8, To = HOLDS, N = 1 },
		{ WINGS, "Embers", V3(0, 1, 10), Color = RED, Wide = V3(40, 1, 24), Scale = 0.4, To = HOLDS, N = 1.2 },
		-- it breaks on the gates
		{ BREAKS, "Slam", V3(0, 4, 32), Color = RED, Scale = 2.2 },
		{ BREAKS, "Chunks", V3(0, 26, 34), Color = rgb(30, 34, 40), Wide = V3(60, 6, 4), Scale = 2, N = 2 },
		{ BREAKS + 0.05, "Spray", V3(0, 24, 32), Color = RED, Wide = V3(60, 4, 4), Scale = 1.6, N = 1.6 },
		{
			BREAKS + 0.1,
			"Chunks",
			V3(0, 30, 30),
			Color = rgb(20, 24, 30),
			Wide = V3(70, 8, 4),
			Scale = 1.4,
			To = TURN,
			N = 1.4,
		},
		{ BREAKS, "Embers", V3(0, 20, 30), Color = RED, Wide = V3(70, 30, 6), Scale = 0.9, To = TURN, N = 2 },
		-- seven keys
		{ TURN, "Nova", V3(0, LOCK, 27), Color = WARM, Scale = 1 },
		{ TURN, "Wave", V3(0, 14, 34), Color = WARM, Scale = 2 },
		{ TURN + 0.2, "Dust", V3(0, 26, 40), Color = ASH, Wide = V3(110, 30, 10), Scale = 3, N = 2 },
		{
			TURN + 0.2,
			"Ash",
			V3(0, 40, 20),
			Color = rgb(206, 214, 222),
			Wide = V3(110, 40, 60),
			Scale = 0.8,
			To = GOES,
			N = 2.4,
			Dir = DOWN,
		},
		{
			TURN + 0.3,
			"Smoke",
			V3(0, 24, 40),
			Color = rgb(170, 180, 190),
			Wide = V3(130, 20, 10),
			Scale = 2.4,
			To = GOES,
			N = 1.4,
		},
		-- quiet
		{
			GOES,
			"Ash",
			V3(0, 14, 4),
			Color = rgb(200, 208, 216),
			Wide = V3(44, 26, 34),
			Scale = 0.24,
			To = OPENS,
			N = 2,
			Dir = DOWN,
		},
		{
			OPENS,
			"Ash",
			V3(0, 14, -10),
			Color = rgb(200, 208, 216),
			Wide = V3(50, 26, 44),
			Scale = 0.24,
			To = FALL,
			N = 1.6,
			Dir = DOWN,
		},
		-- the eighth gate
		{ LANDS, "Halo", V3(0, LOCK, -30), Color = PINK, Scale = 0.6 },
		{ LANDS, "Sparks", V3(0, LOCK, -30), Color = PINK, Scale = 0.6 },
		{ LANDS + 0.72, "Grit", V3(0, 0.6, -29), Color = ASH, Scale = 0.6 },
		{
			SWINGS + 0.2,
			"Petals",
			V3(0, 9, -32),
			Color = PINK,
			Wide = V3(9, 12, 2),
			Scale = 1,
			To = FALL,
			N = 1.6,
			Dir = Enum.NormalId.Back,
		},
		{ SWINGS + 0.1, "Embers", V3(0, 5, -31), Color = WARM, Wide = V3(10, 12, 2), Scale = 0.6, To = FALL, N = 1.2 },
		-- the die
		{ FALL, "Petals", V3(0, 12, -28), Color = PINK, Wide = V3(30, 10, 10), Scale = 0.5, To = Film.Total, N = 1 },
		{ FALL, "Embers", V3(0, 1, -20), Color = WARM, Wide = V3(40, 1, 24), Scale = 0.3, To = Film.Total, N = 0.9 },
		{ DROPS + 0.42, "Grit", V3(0, 0.6, -8), Color = ASH, Scale = 0.6 },
		{ DROPS + 0.5, "Inward", V3(0, 2, -8), Color = CYAN, Scale = 0.24, To = Film.Land, N = 0.9 },
		{ Film.Land, "Nova", V3(0, 2.5, -8), Color = CYAN, Scale = 0.32 },
		{ Film.Land, "Feathers", V3(0, 4, -8), Color = ASH, Scale = 0.6 },
		{ Film.Land + 0.5, "Dome", V3(0, 6.5, -8), Color = PINK, Scale = 0.4, N = 0.7 },
	}
	local function shuts(i: number): number -- the second gate i falls shut
		return KNOCK + 0.5 + 0.33 * (i - 1)
	end
	for i = 1, 7 do
		local at = turned(0, apart(i), 0) * V3(0, 0, RING)
		table.insert(rowsFx, { shuts(i), "Dust", at + V3(0, 0.4, 0), Color = ASH, Scale = 0.7, N = 0.5 })
		table.insert(rowsFx, { shuts(i) + 0.08, "Halo", at + V3(0, LOCK, 0), Color = CYAN, Scale = 0.3 })
		local w = turned(0, wall(i), 0) * V3(0, 0, RING - 2)
		table.insert(rowsFx, { TURN - 0.72 + 0.08 * i, "Strike", w + V3(0, LOCK, 0), Color = CYAN, Scale = 0.5 })
		table.insert(rowsFx, { HOLDS + 0.02 * i, "Dust", w + V3(0, 0.4, 0), Color = ASH, Scale = 0.8, N = 0.5 })
	end
	local particles = Fx.Build(stage, rowsFx)

	-- the die
	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), Film.Land + 0.5)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), Film.Land + 0.8)
	stage.at(KNOCK, function()
		stage.shake(0.25)
	end)
	for i = 1, 7 do
		stage.at(shuts(i), function()
			stage.shake(0.14)
		end)
	end
	stage.at(PLANT, function()
		stage.flash(CYAN, 0.35, 0.25)
		stage.shake(0.6)
	end)
	stage.at(BREAKS, function()
		stage.shake(1)
	end)
	stage.at(TURN, function()
		stage.flash(rgb(255, 226, 176), 0.5, 0.35)
		stage.shake(0.8)
	end)
	stage.at(SWINGS, function()
		stage.shake(0.15)
	end)
	stage.at(Film.Land, function()
		stage.flash(CYAN, 0.35, 0.3)
		stage.shake(0.3)
	end)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function hold(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local function ground(top: Color3)
		above.part.Color = top
		above.put(CF(0, 690, 0))
		below.put(CF(0, -690, 0))
		water.put(CF(0, -2.5, 0))
		show("isle")
	end
	local function weather(now) -- a light that changes inside a shot
		sky(now)
		Kit.Grade(now)
		above.part.Color = now.Sky
	end
	local function all(): number
		return 1
	end

	local shots = {
		{ -- 1: she walks out to her island
			from = WALK,
			enter = function()
				ground(CAVE.Sky)
				show("cave")
				show("way", AWAY)
				show("guards", AWAY)
			end,
			step = function(t)
				ripples.OffsetStudsU, ripples.OffsetStudsV = 1.4 * t, 0.8 * t
				burn(t, AWAY, all)
				for i = 1, 7 do
					gate(i, apart(i) + math.pi, 0, 1, 0)
				end
				local z = -70 + 2.7 * t
				her.walk(CF(0, 0.1, z) * AWAY, 2.7 * t)
				local u = t / 5
				bird(
					1,
					CFrame.lookAt(V3(-17 + 26 * u, 17 + 6 * u, -98 + 62 * u), V3(12, 24, -30))
						* turned(0, 0, 0.12 * math.sin(t)),
					0.5 * math.sin(t * 5.2) * (1 - ramp(t, 2.4, 3.2)),
					1.1
				)
				beam(V3(6, 46, -44), 44, 120, 0.16, 0.42)
				key.Color = PALE
				keyAt(V3(-5, 12, z - 8))
				key.Brightness = 0.6
				back.Color = CYAN
				backAt(V3(0, 9, z + 10))
				back.Brightness = 0.5
				local c = hold(t, 0, 4.6)
				cam(
					path({ { -0.5, V3(-25, 3.4, -118) }, { 5, V3(-19, 5.4, -104) } }, c),
					path({ { -0.5, V3(1, 15, -20) }, { 5, V3(0, 14, -20) } }, c),
					path({ { 0, 46 }, { 5, 44 } }, c)
				)
			end,
		},
		{ -- 2: seven gates, every night
			from = LOCKS,
			enter = function()
				ground(CAVE.Sky)
				show("cave")
				show("way")
				show("guards")
			end,
			step = function(t)
				local s = t - LOCKS
				ripples.OffsetStudsU, ripples.OffsetStudsV = 1.4 * t, 0.8 * t
				burn(t, CFrame.identity, all)
				her.stand(CF(0, 0.1, 0), "FilmKnock", s + 0.1)
				for i = 1, 7 do
					local at = shuts(i)
					local swing = ramp(t, at - 0.36, at)
					local flash = 1 - ramp(t, at + 0.06, at + 0.5)
					gate(
						i,
						apart(i),
						0,
						1 - swing * swing,
						pop(ramp(t, at + 0.02, at + 0.3)),
						COLD:Lerp(WHITE, 0.8 * flash)
					)
				end
				key.Color = PALE
				keyAt(V3(-7, 13, -11))
				key.Brightness = 0.9
				back.Color = CYAN
				backAt(V3(4, 11, 9))
				back.Brightness = 0.6
				local c = hold(s, 3, 4.4)
				cam(
					path({
						{ -0.3, V3(-5.4, 5.4, -19) },
						{ 0.95, V3(-4.6, 5.8, -18.4) },
						{ 1.8, V3(-1, 17, -34) },
						{ 3.2, V3(-4, 42, -76) },
						{ 4.7, V3(-6, 47, -80) },
					}, c),
					path({
						{ -0.3, V3(0, 7.6, 0) },
						{ 0.95, V3(0, 6.8, 0) },
						{ 1.8, V3(0, 5, 0) },
						{ 3.2, V3(0, 4, 6) },
						{ 4.7, V3(0, 4, 8) },
					}, c),
					path({ { 0, 44 }, { 4.7, 46 } }, c)
				)
			end,
		},
		{ -- 3: something falls down to her
			from = PETAL,
			enter = function()
				ground(CAVE.Sky)
				show("cave")
				show("way")
				show("guards")
				for i = 1, 7 do
					gate(i, apart(i), 0, 0, 1)
				end
			end,
			step = function(t)
				local s = t - PETAL
				burn(t, CFrame.identity, all)
				her.stand(CF(0, 0.1, 0), "FilmPetal", s)
				local fall = ramp(s, 0.5, 3)
				local hand = palm()
				if s < 3 then
					local y = path({ { 0.5, 21 }, { 3, hand.Y } }, s)
					local sway = (1 - fall) * 1.7
					drift(V3(hand.X + sway * math.sin(s * 3.1), y, hand.Z + 0.6 * sway * math.cos(s * 2.3)), t, 0.8)
				else
					petal.put(CF(hand) * turned(-0.75, 0.5, 0.25), 0.62)
					halo(hand, 5, 5, 0, 0.35 + 0.1 * math.sin(s * 3))
				end
				shaft(V3(hand.X, 20, hand.Z + 1), 7, 46, 0, 0.16 * ramp(s, 0.2, 1.4))
				key.Color = PALE
				keyAt(V3(7, 13, -11))
				key.Brightness = 0.7
				back.Color = PINK
				backAt(hand + V3(0, 1.4, -1.6))
				back.Brightness = 0.5 * ramp(s, 1.6, 3)
				local c = hold(s, 2.4, 4.6)
				cam(
					path({ { -0.3, V3(-7.4, 7.2, -14.6) }, { 4.8, V3(-5.4, 8.2, -11.8) } }, c),
					path({
						{ -0.3, V3(-0.4, 8.2, 0) },
						{ 1.9, V3(-0.5, 9.4, 0) },
						{ 3, V3(-0.6, 8.7, -0.6) },
						{ 4.8, V3(-0.6, 8.4, -0.8) },
					}, c),
					path({ { 0, 44 }, { 4.8, 40 } }, c)
				)
			end,
		},
		{ -- 4: she hears it before it can be seen
			from = HEARS,
			enter = function()
				ground(CAVE.Sky)
				show("cave")
				show("way")
				show("guards")
				for i = 1, 7 do
					gate(i, apart(i), 0, 0, 1)
				end
			end,
			step = function(t)
				local s = t - HEARS
				weather(mix(Film.Light[4], light(FLOOD, { Density = 0.06 }), 0.85 * ramp(s, 1.2, 3.2)))
				local z = 320 - 175 * ramp(s, 1, 3.8)
				burn(t, CFrame.identity, function(out)
					return ramp(z - 60 - out, 0, 22)
				end)
				her.stand(CF(0, 0.1, 0), "FilmHears", s)
				if s < 2 then
					local hand = palm()
					petal.put(CF(hand) * turned(-0.75, 0.5, 0.25), 0.62)
					halo(hand, 5, 5, 0, 0.3)
				else
					petal.hide()
					halo(Vector3.zero, 1, 1, 0, 0)
				end
				shaft(V3(0, 6, z - 24), 460, 34, 0, 0.32 * ramp(s, 1, 2.6))
				dread(V3(0, 40, z + 90), 760, 230, 0, 0.85 * ramp(s, 1, 2.6))
				local up = 1.1 + 0.08 * math.sin(t * 3)
				tar.put(CF(0, -4, z), V3(2.6, up, 1.5))
				veins.put(CF(0, -4, z), V3(2.6, up, 1.5))
				tar2.put(CF(30, -4, z + 60) * turned(0, 0.06, 0), V3(-3, 1.5 * up, 1.6))
				key.Color = PALE
				keyAt(V3(-7, 13, -11))
				key.Brightness = 0.8
				back.Color = RED
				backAt(V3(0, 14, 16))
				back.Brightness = 0.9 * ramp(s, 1.4, 3.2)
				local c = hold(s, 2.8, 3.6)
				cam(
					path({
						{ -0.3, V3(-5.6, 8, -13.4) },
						{ 1.4, V3(-5.2, 8.2, -13) },
						{ 2.7, V3(-1.6, 31, -47) },
						{ 3.8, V3(-1, 32.5, -50) },
					}, c),
					path({
						{ -0.3, V3(-0.4, 8.6, 0) },
						{ 1.4, V3(-0.2, 8.8, 0) },
						{ 2.7, V3(0, 13, 40) },
						{ 3.8, V3(0, 14, 40) },
					}, c),
					path({ { 0, 42 }, { 1.4, 42 }, { 2.7, 50 }, { 3.8, 50 } }, c)
				)
			end,
		},
		{ -- 5: wings
			from = WINGS,
			enter = function()
				ground(FLOOD.Sky)
				show("cave", AWAY)
			end,
			step = function(t)
				local s = t - WINGS
				her.stand(CF(0, 0.1, 4) * AWAY, "FilmWings", s + 0.1)
				if t > PLANT - 0.12 then
					spread(CF(0, 0.1, 4) * AWAY, pop(ramp(t, PLANT - 0.12, PLANT + 0.75)), t)
					beam(V3(0, 24, -8), 44, 74, 0, 0.3 * ramp(t, PLANT, PLANT + 0.8))
				end
				local slide = rise(ramp(t, PLANT + 0.4, HOLDS + 0.1))
				for i = 1, 7 do
					local a = apart(i) + (wall(i) - apart(i)) * slide
					if math.abs(a) > rad(60) then -- the others would stand behind the camera
						local grind = 0.08 * math.sin(t * 60 + i) * (1 - slide) * (if slide > 0 then 1 else 0)
						gate(i, a, grind, 0, 1, COLD:Lerp(CYAN, slide))
					end
				end
				for i in birds do -- they start from the dark behind her
					local u = ramp(t, PLANT + 0.05 * i, PLANT + 0.05 * i + 1.7)
					if u > 0 and u < 1 then
						local side = if i % 2 == 0 then 1 else -1
						local from, to =
							V3(side * (4 + 2.2 * i), 2 + noise(i, 1) * 6, -16 - i),
							V3(side * (3 + 2.4 * i), 24 + 5 * noise(i, 2), 30)
						local where = from:Lerp(to, u ^ 1.3) + V3(0, 3 * math.sin(u * math.pi), 0)
						bird(i, CFrame.lookAt(where, where + (to - from) * V3(1, 0.2, 1)), math.sin(t * 17 + i), 1.15)
					else
						gone(i)
					end
				end
				key.Color = RED
				keyAt(V3(3, 4, 22))
				key.Brightness = 0.5 + 0.7 * ramp(s, 0, 2.6)
				back.Color = CYAN
				backAt(V3(-1, 13, -5))
				back.Brightness = 0.5 + 1.2 * (if t > PLANT then 1 - 0.6 * ramp(t, PLANT, PLANT + 0.9) else 0)
				local c = hold(s, 2.2, 3.6)
				cam(
					path({
						{ -0.3, V3(3.6, 5.4, 18) },
						{ 1.6, V3(3, 4, 17.6) },
						{ 1.9, V3(2.4, 3.6, 24) },
						{ 3.8, V3(2.8, 3.2, 27.4) },
					}, c),
					path({
						{ -0.3, V3(0, 8.6, 4) },
						{ 1.6, V3(0, 9, 4) },
						{ 1.9, V3(0, 9, 4) },
						{ 3.8, V3(0, 9.8, 4) },
					}, c),
					path({ { 0, 46 }, { 1.6, 48 }, { 1.9, 58 }, { 3.8, 58 } }, c)
				)
			end,
		},
		{ -- 6: the gates hold
			from = HOLDS,
			enter = function()
				ground(FLOOD.Sky)
				show("cave")
			end,
			step = function(t)
				local s, hit, after = t - HOLDS, t - BREAKS, t - TURN
				local clean = ramp(after, 0, 0.9)
				if after > 0 then
					weather(mix(Film.Light[6], light(QUIET, { Density = 0.08 }), clean))
				end
				her.stand(CF(0, 0.1, -2) * AWAY, "FilmHolds", s)
				for i = 1, 7 do
					local knock = if hit > 0 then 0.9 * math.sin(hit * 26 + i) * math.exp(-5 * hit) else 0
					local push = if hit > 0 and after < 0 then 0.12 * math.sin(t * 47 + 2 * i) else 0
					local colour = COLD:Lerp(RED, if after < 0 and hit > 0 then 0.35 + 0.25 * math.sin(t * 19) else 0)
					if after > 0 then
						colour = WHITE:Lerp(GOLD, ramp(after, 0, 0.5))
					end
					local at = gate(i, wall(i), math.max(knock, 0) * 0.5, 0.05 * math.max(knock, push), 1, colour)
					if after > 0 then
						glows(i, at, ramp(after, 0.03 * i, 0.3 + 0.03 * i) * (1.1 + 0.06 * math.sin(t * 5 + i)))
					end
					-- its key: from her belt, in an arch, into the lock
					local goes, comes = TURN - 1.25 + 0.05 * i, TURN - 0.72 + 0.08 * i
					local u = ramp(t, goes, comes)
					if u > 0 then
						local lock = (at * CF(0, LOCK, 0)).Position
						local home = (at * CF(0, LOCK, -3.1)).Position
						local from = V3(1.2, 7, 0)
						local where = from:Lerp(home, u * u) + V3(0, 7 * math.sin(math.pi * u), 0)
						local roll = if after > -0.05 then rad(-90) * rise(ramp(after, -0.05, 0.12)) else (1 - u) * 9
						gates[i].key.put(
							CFrame.lookAt(where, lock + V3(0, 0, (1 - u) * 0.01)) * turned(0, 0, roll) * TEETH,
							0.3 + 0.75 * u
						)
					end
				end
				-- it comes, breaks, leans over the wall; then it is ash and falls
				local z = path({ { 0, 96 }, { 0.5, 45 }, { 0.8, 49 }, { 1.6, 44 }, { 3.2, 43 }, { 9, 43 } }, s)
				local tall =
					path({ { 0, 0.9 }, { 0.5, 1.15 }, { 0.8, 1.3 }, { 1.6, 1.12 }, { 3.2, 1.22 }, { 9, 1.22 } }, s)
				local at = CF(0, -3 + 0.4 * math.sin(t * 7), z)
				if after < 0 then
					tar.put(at, V3(1.5, tall, 1.2))
					veins.put(at, V3(1.5, tall, 1.2))
				else
					tar.hide()
					veins.hide()
					local down = ramp(after, 0.35, 1.5) ^ 2
					ash.put(CF(0, -3 - 8 * down, 43 + 22 * down), V3(1.5, 1.22 - 0.14 * down, 1.2)) -- it sinks back behind the wall
				end
				dread(V3(0, 34, z + 34), 230, 120, 0, if after < 0 then 0.6 else 0)
				sunny(V3(0, 26, 46), 150, 60, 0, if after < 0 then 0 else 0.3 * (1 - clean))
				key.Color = if after < 0 then RED else WARM
				keyAt(V3(0, 16, 20))
				key.Brightness = if after < 0 then 0.9 else 1.4 - 0.7 * clean
				back.Color = CYAN
				backAt(V3(-4, 12, -12))
				back.Brightness = 0.9
				local c = hold(s, 2.4, 4)
				cam(
					path({
						{ -0.2, V3(-9, 5, -33) },
						{ 0.5, V3(-8.6, 5, -32) },
						{ 1.9, V3(-9.6, 6.4, -30) },
						{ 4.6, V3(-7, 8, -27) },
					}, c),
					path({
						{ -0.2, V3(1, 17, 26) },
						{ 0.5, V3(1, 17, 26) },
						{ 1.9, V3(2, 13, 26) },
						{ 4.6, V3(1, 13, 26) },
					}, c),
					path({ { 0, 58 }, { 4.6, 54 } }, c)
				)
			end,
		},
		{ -- 7: is it still there?
			from = GOES,
			enter = function()
				ground(QUIET.Sky)
				show("cave")
				for i = 1, 7 do
					glows(i, gate(i, wall(i), 0, 0, 1, GOLD), 0.8)
				end
				ash.put(CF(0, -11, 65), V3(1.5, 1.08, 1.2))
			end,
			step = function(t)
				local s = t - GOES
				local warm = ramp(s, 2, 3.4)
				weather(mix(QUIET, light(LIT, { Density = 0.1 }), 0.5 * warm))
				her.stand(CF(0, 0.1, 0), "FilmGoes", s + 0.1)
				local hand = palm()
				local from = 1.35
				if s < from then
					petal.put(CF(hand) * turned(-0.75, 0.5, 0.25), 0.62)
					halo(hand, 5, 5, 0, 0.3)
				else
					local at = path({
						{ from, hand },
						{ 2, hand + V3(-0.4, 1.5, -0.6) },
						{ 2.7, V3(-3.2, 9.6, -6.4) },
						{ 3.5, V3(-9.4, 11, -10.6) },
					}, s)
					drift(at, t, 0.8)
				end
				key.Color = WARM
				keyAt(V3(-1, 9, -14))
				key.Brightness = 0.35 + 0.8 * warm
				back.Color = WARM
				backAt(V3(0, 9, 18))
				back.Brightness = 0.6
				local c = hold(s, 1.4, 3.2)
				cam(
					path({ { -0.3, V3(-3, 7, -13.4) }, { 3.7, V3(-4.6, 7.8, -14.6) } }, c),
					path({ { -0.3, V3(0, 7.8, 0) }, { 1.6, V3(-0.2, 8, 0) }, { 3.7, V3(-0.7, 8.6, 0) } }, c),
					path({ { 0, 42 }, { 3.7, 45 } }, c)
				)
			end,
		},
		{ -- 8: the eighth gate
			from = OPENS,
			enter = function()
				ground(QUIET.Sky)
				show("cave", AWAY)
			end,
			step = function(t)
				local s = t - OPENS
				local open = ramp(t, SWINGS, SWINGS + 1.7)
				open = open * open * (3 - 2 * open)
				local shine = 0.45 + 0.55 * ramp(t, LANDS, SWINGS + 1)
				weather(mix(Film.Light[8], LIT, ramp(t, LANDS, SWINGS + 1.6)))
				local at = CF(0, 0, -30) * AWAY
				door(at, open, shine)
				for i, b in blooms do
					local side = if i % 2 == 0 then 1 else -1
					local u = pop(ramp(t, SWINGS + 0.15 * i, SWINGS + 0.15 * i + 0.6))
					if t > SWINGS + 0.15 * i then
						b.put(CF(side * (4.4 + 2.1 * i), 0.1, -28.5 + 1.5 * i) * turned(0, i, 0), 0.75 * u)
					end
				end
				her.stand(CF(-3.4, 0.1, -2), "FilmLight", math.max(s - 1.3, 0))
				if open > 0.05 then
					sister.stand(
						CF(1.4, 0.2, -31.6) * AWAY,
						"FilmGive",
						math.min(0.5 + 0.45 * math.max(t - SWINGS, 0), 1.6)
					)
				end
				local lock = V3(0, 5.4, -28.2)
				if s < LANDS - OPENS then
					drift(
						path({ { 0, V3(-1, 11, -8) }, { 0.5, V3(1.6, 10.4, -16) }, { 1.15, V3(0, 8, -27.4) } }, s),
						t,
						1
					)
				else
					petal.hide()
					halo(V3(0, 8, -27), 34, 34, 0, 0.35 * (1 - ramp(t, LANDS, LANDS + 0.9)))
				end
				local since = t - LANDS - 0.35
				if since < 0 then
					padlock.put(CF(lock) * AWAY, 0.95)
				else -- it springs open and falls
					local y = math.max(
						5.4 - 34 * since * since,
						0.25 + 0.7 * math.abs(math.sin(since * 9)) * math.exp(-4 * since)
					)
					padlock.put(
						CF(0.8 * math.min(since, 0.5), y, -28 + 2 * math.min(since, 0.6))
							* turned(0, math.pi, math.min(since * 3.4, 1.4)),
						0.95
					)
				end
				sunny(V3(0, 8, -30), 36, 36, 0, 0.26 * open)
				key.Color = WARM
				keyAt(V3(0, 9, -24))
				key.Brightness = 0.2 + 0.4 * open
				back.Color = CYAN
				backAt(V3(4, 12, 7))
				back.Brightness = 0.7
				local c = hold(s, 3.4, 4.4)
				cam(
					path({ { -0.3, V3(4.6, 8.4, 15) }, { 4.8, V3(3.4, 9, 9.6) } }, c),
					path({ { -0.3, V3(-0.4, 9.6, -26) }, { 4.8, V3(-0.2, 9, -26) } }, c),
					path({ { 0, 44 }, { 4.8, 42 } }, c)
				)
			end,
		},
		{ -- 9: an owl brings the lock
			from = FALL,
			enter = function()
				ground(LIT.Sky)
				show("cave", AWAY)
			end,
			step = function(t)
				local s = t - FALL
				door(FRONT * CF(0, 0, 14), 1, 1)
				for i, b in blooms do
					local side = if i % 2 == 0 then 1 else -1
					b.put(CF(side * (4.4 + 2.1 * i), 0.1, -28.5 + 1.5 * i) * turned(0, i, 0), 0.75)
				end
				her.stand(FRONT * CF(-3.9, 0.1, 11.6) * turned(0, rad(-90), 0), "FilmLight", math.min(3 + 0.3 * s, 3.7))
				sister.stand(
					FRONT * CF(3.9, 0.1, 11.6) * turned(0, rad(90), 0),
					"FilmGive",
					math.min(1.2 + 0.2 * s, 1.75)
				)
				-- the owl: out of the light, over the stone, and down beside it
				local down = DROPS + 0.95
				if t < down then
					local where = path({
						{ 0, V3(0, 14.4, 16) },
						{ 0.7, V3(0.3, 14, 4) },
						{ DROPS - FALL, V3(0, 7.6, -8) },
						{ DROPS - FALL + 0.45, V3(-4.4, 6.6, -10.4) },
						{ down - FALL, V3(-5.4, 1.6, -7.6) },
					}, s)
					local ahead = path({
						{ 0, V3(0, 14, 6) },
						{ 0.7, V3(0, 11, -8) },
						{ DROPS - FALL, V3(-4, 7, -14) },
						{ DROPS - FALL + 0.45, V3(-7, 6, -14) },
						{ down - FALL, V3(-5.4, 2.4, -16) },
					}, s)
					local fast = 0.35 + 0.65 * ramp(t, DROPS - 0.3, DROPS)
					bird(1, FRONT * CFrame.lookAt(where, ahead), fast * math.sin(t * 15), 1.25)
					if t < DROPS then
						padlock.put(
							FRONT
								* CF(where + V3(0, -5.6, 0))
								* turned(0.25 * math.sin(s * 5), 0.4, 0.2 * math.sin(s * 4)),
							0.9
						)
					end
				else
					gone(1)
					local u = pop(ramp(t, down, down + 0.3))
					local at = FRONT
						* CF(-5.6, 0.1, -7.4)
						* turned(0, rad(-24) - 0.3 * ramp(t, Film.Land + 0.4, Film.Land + 0.8), 0)
					perched.put(at, V3(1, 0.8 + 0.2 * u, 1) * 1.12)
					eyes.put(at, V3(1, 0.8 + 0.2 * u, 1) * 1.12)
				end
				local age = t - Film.Land
				if t >= DROPS and age < 0 then
					local since = t - DROPS
					local y = math.max(
						2 - 30 * since * since,
						0.2 + 0.8 * math.abs(math.sin(since * 9)) * math.exp(-4 * since)
					)
					local swell = ramp(t, Film.Land - 0.65, Film.Land)
					local shiver = 0.07 * math.sin(t * 60) * swell
					padlock.put(
						FRONT * CF(shiver, y + 0.2 * swell, -8) * turned(0, 0.4, 0.06 * math.sin(t * 44) * swell),
						0.9 + 0.12 * swell
					)
					halo(FRONT * V3(0, 2.6, -8), 16 * swell, 16 * swell, 0, 0.45 * swell)
				elseif age >= 0 then
					padlock.hide()
					halo(FRONT * V3(0, 4, -7), 30, 30, 0, 0.5 * (1 - ramp(age, 0, 1.2)))
				end
				local stand = 1 - rise(ramp(t, Film.Land, Film.Land + 0.4))
				cube:PivotTo(
					if age < 0
						then CF(0, -3000, 0)
						else stage.origin * FRONT * CF(
							0,
							0.2 + DIE_SIZE / 2 + 1.6 * stand * math.abs(math.cos(age * 9)),
							-8
						) * turned(0, rad(34) + 1.4 * stand, 0)
				)
				sunny(FRONT * V3(0, 9, 13), 44, 40, 0, 0.3)
				key.Color = rgb(220, 236, 255)
				keyAt(FRONT * V3(-6, 11, -18))
				key.Brightness = 0.4
				back.Color = WARM
				backAt(FRONT * V3(0, 9, 5))
				back.Brightness = 0.7
				local c = hold(s, 3, 5.7)
				cam(FRONT * path({
					{ -0.2, V3(-1, 6.4, -31) },
					{ 1.6, V3(-1.6, 6, -29) },
					{ 3, V3(-2.2, 6.6, -28.6) },
					{ 6, V3(-1.6, 7.4, -28) },
				}, c), FRONT * path({
					{ -0.2, V3(0, 7.6, 0) },
					{ 1.6, V3(0, 5.6, -4) },
					{ 3, V3(0, 4.6, -8) },
					{ 6, V3(0, 4.4, -8) },
				}, c), path({ { 0, 46 }, { 3, 48 }, { 6, 47 } }, c))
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
