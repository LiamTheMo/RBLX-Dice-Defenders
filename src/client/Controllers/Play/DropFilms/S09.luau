-- "Seven Gates": the drop film of S09 (storyboard: docs/DROP_CUTSCENES.md). She walks down into the earth with seven small stars round her head. Every
-- gate takes one of them as its toll. Behind the last gate no light is left, and in that dark she finds out that she is the light. She flies back up
-- through all seven gates, stands over the morning, and what falls from her into the meadow is the die.
-- The way down runs to -Z: gate n at z = -62 - 18 (n - 1), 3 studs lower each time. Set: tools/dice_props/GTE.py.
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
local GOLD, WARM = rgb(255, 196, 92), rgb(206, 122, 40) -- WARM is for Neon, which burns brighter than its colour
local BIG = rgb(168, 112, 44)
local COLD, EYES = rgb(46, 40, 62), rgb(184, 92, 14)
local ROSE, PALE, DUST = rgb(255, 130, 168), rgb(214, 200, 220), rgb(124, 106, 98)

local Film = {
	Total = 35.4,
	Scene = "FilmSceneS09",
	Score = "FilmScoreS09",
	Land = 31.9, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local STAIR, TOLL, DOWN, LAST, DARK, BURST, SKY, FALL = 0, 4.8, 8.8, 16, 19.4, 23.2, 26.2, 30
local GIVES, LOCKED = TOLL + 1.75, TOLL + 2.55 -- the first star leaves her hand; it is in the lock
local FREES, SHUT = LAST + 1.25, LAST + 2.15 -- the last one
local SPARK = DARK + 1.9 -- the light in her
local PACE, FROM = 11.7, -70 -- down the passage: studs a second, where she is at the cut
local DIE_SIZE = 4.6
local DIE = V3(0, 0, -34)
local FAR = 200 -- how far the hill stands back when the die falls
local GAP = 18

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

local EVENING = {
	Sky = rgb(74, 34, 62),
	Glow = rgb(255, 146, 62),
	Ambient = rgb(92, 72, 80),
	Fog = rgb(84, 42, 36),
	Density = 0.08,
	Contrast = 0.07,
	Saturation = 0.06,
	Bloom = 0.36,
	Cloud = rgb(255, 150, 96),
	Thin = 0.25,
}
local HALL = {
	Sky = rgb(8, 6, 9),
	Glow = rgb(16, 10, 10),
	Ambient = rgb(84, 70, 76),
	Fog = rgb(20, 13, 16),
	Density = 0.05,
	Contrast = 0.07,
	Saturation = 0.05,
	Bloom = 0.36,
}
local DEEP = light(HALL, { Ambient = rgb(40, 36, 52) })
local WALK = light(HALL, { Ambient = rgb(66, 54, 60) })
local BLIND = light(HALL, { Sky = BLACK, Glow = BLACK, Ambient = rgb(26, 22, 32), Fog = BLACK, Density = 0 })
local NIGHT = {
	Sky = rgb(10, 14, 50),
	Glow = rgb(56, 58, 136),
	Ambient = rgb(98, 104, 164),
	Fog = rgb(36, 42, 98),
	Density = 0.08,
	Contrast = 0.06,
	Saturation = 0.06,
	Bloom = 0.32,
	Cloud = rgb(70, 78, 160),
}
local MORNING = {
	Sky = rgb(108, 120, 214),
	Glow = rgb(255, 170, 150),
	Ambient = rgb(212, 188, 180),
	Fog = rgb(236, 170, 176),
	Density = 0.08,
	Contrast = 0.05,
	Saturation = 0.08,
	Bloom = 0.32,
	Cloud = rgb(255, 206, 214),
}

Film.Light = {
	EVENING,
	light(HALL, { Ambient = rgb(64, 52, 58), Focus = 25, Sharp = 14, Blur = 0.5 }),
	HALL,
	light(DEEP, { Ambient = rgb(60, 52, 60), Fog = rgb(22, 18, 30), Density = 0.06 }),
	BLIND,
	light(HALL, { Ambient = rgb(100, 82, 82), Density = 0, Sky = NIGHT.Sky, Glow = NIGHT.Glow }),
	NIGHT,
	light(MORNING, {
		Density = 0.05,
		Thin = 0.25,
		Dry = true,
		Moon = { 1, -330, 128, 130, rgb(255, 246, 206), rgb(255, 196, 104) },
	}),
}

Film.Cast = { "RB11" } -- the figures in it

function Film.Keys(): { string }
	local keys = { "UrkStars", "UrkHills", "UrkHillsB" }
	for key in Meshes do
		if key:match("^Gte") then
			table.insert(keys, key)
		end
	end
	return keys
end

local function rise(u: number): number -- up fast, and settles
	return 1 - (1 - u) ^ 3
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	stage.folder.Dark.Transparency = 1

	local sky = kit.sky({ { 0, 900, 180 }, { 0, -900, 0 }, { -900, 0, 90 }, { 900, 0, -90 } })
	local above = kit.block(V3(1900, 1, 1900), NIGHT.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), BLACK)
	local land = kit.block(V3(1800, 2, 1800), rgb(70, 96, 72))
	local roof = kit.block(V3(60, 4, 200), rgb(18, 13, 14))

	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end
	-- Pieces that stand still, in named groups: { piece, cf, scale }.
	local groups = {}
	local function add(group: string, key: string, x: number, y: number, z: number, yaw: number?, scale: any?, props)
		local list = groups[group] or {}
		groups[group] = list
		local row = { kit.piece(key, props), CF(x, y, z) * turned(0, rad(yaw or 0), 0), scale or 1 }
		table.insert(list, row)
		return row
	end
	local function show(...)
		for _, name in { ... } do
			for _, s in groups[name] do
				s[1].put(s[2], s[3])
			end
		end
	end

	-- the way down
	local function deep(n: number): number
		return -3 * (n - 1)
	end
	local function at(n: number): number
		return -62 - GAP * (n - 1)
	end
	local function ground(z: number): number -- the floor under her feet
		if z > -2.8 then
			return path({ { -7.5, 25.4 }, { -2, 24.7 }, { 2.8, 24.05 } }, -z)
		elseif z > at(1) then
			return math.max(24 - 1.5 * (-2.8 - z) / 2.2, 0)
		end
		local n = math.floor((at(1) - z) / GAP) + 1
		return deep(n) - 3 * ramp(at(n) - z, 11.6, 17.6)
	end
	add("stair", "GteStair", 0, 0, -38)
	add("mouth", "GteMouth", 0, 25, 10)
	for i = 0, 1 do
		add("landing", "GteFlat", 0, 0, -44 - 12 * i)
	end
	local lines = {} -- the small stars over the frieze: they live as long as she has light
	for side = -1, 1, 2 do
		local wall = if side > 0 then "right" else "left"
		for n = 0, 8 do
			local z, y = at(1) + 15 - GAP * n, -3 * math.max(n - 0.6, 0)
			add(wall, if (n + side) % 2 == 0 then "GteWallA" else "GteWallB", 11 * side, y, z, 90 * side)
			if side > 0 or not low then
				lines[#lines + 1] = add(wall, "GteWallGlow", 11 * side, y, z, 90 * side, 1, lit(WARM))
				lines[#lines].z = z
			end
		end
	end
	for n = 1, 9 do
		add("floor", "GteFloor", 0, deep(n), at(n))
	end
	local owls = {}
	for i = 1, 14 do
		owls[i] = { kit.piece("GteOwl"), kit.piece("GteOwlEyes", lit(EYES)) }
	end
	local function owl(i: number, cf: CFrame, open: number, scale: number?, shape: boolean?)
		local k = scale or 1
		if shape ~= false then
			owls[i][1].put(cf, k)
		end
		if open > 0.02 then -- they blink by their height
			owls[i][2].put(cf * CF(0, 4.05 * k * (1 - open), 0), V3(k, k * open, k))
		else
			owls[i][2].hide()
		end
	end
	local function blink(i: number, t: number): number
		local u = (t * 0.45 + i * 0.37) % 1
		return if u > 0.94 then math.abs(u - 0.97) / 0.03 else 1
	end

	local gates = {}
	for n = 1, 6 do
		gates[n] = {
			frame = kit.piece("GteGate"),
			star = kit.piece("GteGateGlow", lit(WARM)),
			L = kit.piece("GteDoorL"),
			R = kit.piece("GteDoorR"),
			lockL = kit.piece("GteDoorGlowL", lit(WARM)),
			lockR = kit.piece("GteDoorGlowR", lit(WARM)),
			glow = kit.card("SoftGlow", rgb(255, 170, 78)), -- the light that stands in its opening
		}
	end
	-- open = 0..1, lock and star = how much their light burns; k = scale; fly = its doors are gone
	local function gate(
		g,
		cf: CFrame,
		open: number,
		lock: number,
		star: number,
		k: number?,
		cold: number?,
		fly: boolean?, -- its doors are gone
		half: boolean? -- without the leaf on the camera's side
	)
		local s = k or 1
		g.frame.put(cf, s)
		if star > 0 then
			g.star.part.Color = WARM:Lerp(COLD, cold or 0)
			g.star.part.Transparency = 1 - star
			g.star.put(cf, s)
		else
			g.star.hide()
		end
		for i, side in { 1, -1 } do
			local hinge = cf * CF(5.5 * s * side, 0, 0) * turned(0, rad(-96 * open * side), 0)
			local leaf, lamp = if i == 1 then g.L else g.R, if i == 1 then g.lockL else g.lockR
			if fly or half and i == 2 then
				leaf.hide()
				lamp.hide()
				continue
			end
			leaf.put(hinge, s)
			if lock > 0 then
				lamp.part.Color = WARM:Lerp(COLD, cold or 0)
				lamp.part.Transparency = 1 - lock
				lamp.put(hinge, s)
			else
				lamp.hide()
			end
		end
	end

	-- the last hall
	for i = 0, 3 do
		for side = -1, 1, 2 do
			add("hall", "GteColumn", (34 + 5 * (i % 2)) * side, 0, 24 - 26 * i, 0, 1)
		end
	end
	for x = -2, 2 do
		for z = -3, 2 do
			add("hallfloor", "GteFlat", 52 * x, 0, 24 * z, 0, V3(2, 1, 2))
		end
	end
	local last = gates[1] -- the seventh gate is the first one, larger

	-- the world above
	add("hill", "GteHill", 0, -1, 4)
	add("hill", "GteMouth", 0, 1.8, 0)
	add("ridge", "UrkHills", 0, -2, 330, 0, V3(1.4, 1.2, 1))
	add("ridge", "UrkHillsB", -440, -2, 260, -20, 1.4)
	add("ridge", "UrkHillsB", 440, -2, 260, 20, 1.5)
	add("stars", "UrkStars", 0, 60, 850, 0, 2.4, lit(rgb(150, 170, 230)))
	for i, p in { { -36, -40 }, { 42, -44 }, { -40, -118 }, { 40, -122 } } do
		add("meadow", "GteMeadow", p[1], 0, p[2], 90 * i)
	end
	add("meadow", "GtePath", 0, 0, -42)
	add("meadow", "GtePath", 0, 0, -101)
	for _, z in { 17, 76, 135, 172 } do
		add("road", "GtePath", 0, 0, z)
	end
	local pit = kit.block(V3(16, 23, 1), BLACK)
	for i, c in
		{
			{ -150, 78, 190, 1.5 },
			{ 170, 96, 220, 1.7 },
			{ -260, 130, 260, 1.8 },
			{ 60, 150, 300, 1.4 },
			{ 300, 60, 260, 1.6 },
			{ -70, 60, 280, 1.2 },
		}
	do
		if not low or i < 4 then
			add("clouds", if i % 2 == 0 then "GteCloudA" else "GteCloudB", c[1], c[2], c[3], 0, c[4])
		end
	end
	local garden = {} -- flowers, by how far they stand from where the die comes down: { piece, cf, studs, scale }
	for i = 1, 9 do -- a ring close round it
		local a = rad(40 * i + 12)
		garden[i] = {
			kit.piece(if i % 3 == 0 then "GteFlowersB" else "GteFlowersA"),
			CF(DIE + V3(8.6 * math.cos(a), 0, 8.2 * math.sin(a))) * turned(0, 2 * i, 0),
			7,
			0.62,
		}
	end
	for i = 1, if low then 12 else 26 do
		local a, r = i * 2.4, 13 + 1.3 * i
		local x, z = DIE.X + r * math.cos(a), DIE.Z + r * math.sin(a) * 0.9
		if math.abs(x) > 5 or z > DIE.Z + 12 or z < DIE.Z - 12 then
			if z < -12 then
				table.insert(garden, {
					kit.piece(if i % 2 == 0 then "GteFlowersA" else "GteFlowersB"),
					CF(x, 0, z) * turned(0, i, 0),
					r,
					1,
				})
			end
		end
	end

	-- she, and her seven stars
	local lady = kit.actor("RB11")
	local jewels = {} -- the lights she wears go out with the rest
	if lady.model then
		for _, p in lady.model:GetDescendants() do
			if p:IsA("BasePart") and p.Material == NEON then
				jewels[p] = p.Color
			end
		end
	end
	local function jewel(on: number)
		for p, colour in jewels do
			p.Color = rgb(16, 30, 40):Lerp(colour, on)
		end
	end
	local tolls, glints = {}, {}
	for i = 1, 7 do
		tolls[i] = kit.piece("GteToll", lit(WARM))
		glints[i] = kit.card("Flare", GOLD)
	end
	local function toll(i: number, pos: Vector3, size: number, t: number)
		tolls[i].put(CF(pos) * turned(0, 1.4 * t + i, 0.3 * math.sin(t + i)), size)
		glints[i](pos, 5 * size, 5 * size, 0.4 * t + i, 0.75)
	end
	local function ring(i: number, middle: Vector3, wide: number, t: number): Vector3
		local a = i / 7 * 2 * math.pi + 0.9 * t
		return middle + V3(wide * math.cos(a), 0.9 * math.sin(2 * a + 1), 0.8 * wide * math.sin(a))
	end
	local core, shine, beam =
		kit.card("SoftGlow", GOLD), kit.card("Flare", rgb(255, 226, 170)), kit.card("SoftGlow", WHITE)
	local great, small = kit.piece("GteStarBig", lit(WARM)), kit.piece("GteStarShort", lit(rgb(222, 104, 130)))
	local shards = {}
	for n = 1, 6 do
		shards[n] = kit.piece("GteShards", lit(rgb(196, 104, 26)))
	end
	local dawnStar = kit.piece("GteDawn")
	local stoles = {
		kit.piece("GteStoleA"),
		kit.piece("GteStoleB"),
	}
	local gaze, brow = kit.piece("GteGaze", lit(rgb(204, 98, 12))), kit.piece("GteBrow", { Color = rgb(120, 104, 104) })
	local silks = { kit.piece("GteSilkA"), kit.piece("GteSilkB") }
	local function star(pos: Vector3, scale: number, t: number, look: CFrame?) -- the star she is: upright, its face to the camera
		local cf = CF(pos) * (look or CF())
		great.put(cf * turned(0, 0, 0.12 * t), scale)
		small.put(cf * CF(0, 0, 1) * turned(0, 0, -0.18 * t), scale * 1.15)
	end

	-- light
	local lamp, lampAt = kit.lamp(rgb(255, 190, 110), 46)
	local rim, rimAt = kit.lamp(PALE, 50)
	local door, doorAt = kit.lamp(rgb(255, 176, 96), 60)

	-- where she is in the passage, and the seconds at which she comes to a gate
	local function walks(t: number): number
		return FROM - PACE * (t - DOWN)
	end
	local meets = {}
	for n = 2, 6 do
		meets[n] = DOWN + (FROM - at(n) - 6.5) / PACE
	end
	local passes = {} -- on her way back up: the second each gate bursts
	local function flies(t: number): number -- z of the star
		return path({ { 0, -176 }, { 0.5, -163 }, { 2.5, -46 }, { 3.2, 8 } }, t - BURST)
	end
	for n = 6, 1, -1 do
		local lo, hi = BURST, SKY
		for _ = 1, 20 do
			local m = (lo + hi) / 2
			if flies(m) < at(n) - 12 then
				lo = m
			else
				hi = m
			end
		end
		passes[n] = lo
	end
	local function height(z: number): number -- of the star over the floor
		return ground(math.clamp(z, -170, -3)) + 9
	end

	local PLACE = V3(0, 88, -50) -- where she stands in the sky
	local rowsFx = {
		{ STAIR, "Embers", V3(0, 4, -40), Color = GOLD, Wide = V3(20, 14, 30), Scale = 0.3, To = TOLL, N = 0.7 },
		{
			STAIR,
			"Drift",
			V3(0, 16, -20),
			Color = rgb(255, 180, 190),
			Wide = V3(16, 16, 30),
			Scale = 0.8,
			To = TOLL,
			N = 0.5,
		},
		{ TOLL, "Embers", V3(-4, 1, -54), Color = GOLD, Wide = V3(18, 10, 14), Scale = 0.26, To = DOWN, N = 0.6 },
		{ LOCKED, "Nova", V3(0, 8.2, -60.6), Color = GOLD, Scale = 0.35 },
		{ LOCKED, "Sparks", V3(0, 8.2, -60.4), Color = GOLD, Scale = 0.7 },
		{ LOCKED + 0.6, "Dust", V3(0, 0, -62), Color = DUST, Scale = 0.7, N = 0.6 },
		{ LAST, "Embers", V3(0, 2, -10), Color = PALE, Wide = V3(60, 24, 60), Scale = 0.4, To = DARK, N = 0.8 },
		{ SHUT, "Nova", V3(0, 19.7, -56), Color = GOLD, Scale = 0.8 },
		{ SHUT + 0.4, "Dust", V3(0, 0, -58), Color = DUST, Scale = 2, N = 0.6 },
		{ DARK, "Embers", V3(0, 2, -4), Color = PALE, Wide = V3(26, 12, 14), Scale = 0.2, To = SPARK, N = 0.5 },
		{ SPARK, "Inward", V3(0, 5.5, -2.8), Color = GOLD, Scale = 0.35, To = BURST - 0.6, N = 0.7 },
		{ SPARK + 0.2, "Embers", V3(0, 2, -4), Color = GOLD, Wide = V3(16, 8, 10), Scale = 0.35, To = BURST, N = 1.4 },
		{ SPARK + 1.35, "Halo", V3(0, 5.5, -2), Color = GOLD, Scale = 0.6 },
		-- the sky
		{ SKY + 0.1, "Nova", V3(0, 12, -6), Color = GOLD, Scale = 1.2 },
		{ SKY + 0.1, "Dust", V3(0, 2, -10), Color = DUST, Scale = 2, N = 0.7 },
		{ SKY + 1.6, "Flash", PLACE + V3(0, 6, 4), Color = GOLD, Scale = 1.6 },
		{ SKY + 1.6, "Halo", PLACE + V3(0, 6, 4), Color = GOLD, Scale = 1.6 },
		{ SKY + 1.6, "Sparks", PLACE + V3(0, 6, 0), Color = ROSE, Scale = 3 },
		{
			SKY + 1.5,
			"Petals",
			PLACE + V3(0, 16, -8),
			Color = ROSE,
			Wide = V3(60, 10, 30),
			Scale = 0.8,
			To = FALL,
			N = 1.6,
		},
		{
			SKY + 0.6,
			"Embers",
			PLACE + V3(0, -14, 0),
			Color = GOLD,
			Wide = V3(50, 30, 30),
			Scale = 0.8,
			To = FALL,
			N = 1.6,
		},
		-- the meadow
		{
			FALL,
			"Embers",
			V3(0, 0, -30),
			Color = rgb(255, 224, 170),
			Wide = V3(60, 1, 40),
			Scale = 0.36,
			To = Film.Total,
			N = 0.8,
		},
		{ Film.Land, "Slam", DIE, Color = GOLD, Scale = 0.5 },
		{ Film.Land, "Nova", DIE + V3(0, 2.4, 0), Color = GOLD, Scale = 0.5 },
		{
			Film.Land + 0.1,
			"Petals",
			DIE + V3(0, 9, 4),
			Color = ROSE,
			Wide = V3(40, 6, 26),
			Scale = 0.6,
			To = Film.Total,
			N = 1.6,
		},
		{ Film.Land + 0.5, "Dome", DIE + V3(0, 5.5, 0), Color = ROSE, Scale = 0.4, N = 0.7 },
	}
	for n = 2, 6 do
		local y, z = deep(n), at(n)
		table.insert(rowsFx, { meets[n] + 0.1, "Sparks", V3(0, y + 8.2, z + 1.4), Color = GOLD, Scale = 0.6 })
	end
	table.insert(rowsFx, {
		DOWN,
		"Embers",
		V3(0, 2, -110),
		Color = GOLD,
		Wide = V3(16, 12, 110),
		Scale = 0.3,
		To = LAST,
		N = 1.2,
	})
	for n, when in passes do
		local p = V3(0, deep(n) + 8.5, at(n))
		table.insert(rowsFx, { when, "Sparks", p, Color = GOLD, Scale = 2 })
		table.insert(rowsFx, { when, "Chunks", p, Color = rgb(226, 156, 58), Scale = 0.8, N = 0.7 })
		table.insert(rowsFx, { when + 0.02, "Dust", p - V3(0, 7, 0), Color = DUST, Scale = 1.1, N = 0.6 })
	end
	local particles = Fx.Build(stage, rowsFx)

	-- the die
	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), Film.Land + 0.5)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), Film.Land + 0.8)
	stage.at(LOCKED, function()
		stage.shake(0.12)
	end)
	stage.at(SHUT, function()
		stage.shake(0.25)
	end)
	stage.at(BURST - 0.12, function()
		stage.flash(rgb(255, 232, 190), 0.9, 0.5)
	end)
	for _, when in passes do
		stage.at(when, function()
			stage.shake(0.45)
		end)
	end
	stage.at(SKY - 0.08, function()
		stage.flash(rgb(255, 232, 190), 0.75, 0.4)
	end)
	stage.at(SKY + 1.6, function()
		stage.flash(ROSE, 0.35, 0.4)
		stage.shake(0.4)
	end)
	stage.at(Film.Land, function()
		stage.flash(GOLD, 0.45, 0.35)
		stage.shake(0.5)
	end)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function hold(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local function closed()
		above.put(CF(0, 690, 0))
		below.put(CF(0, -690, 0))
	end
	local function outside(colour: Color3)
		closed()
		land.part.Color = colour
		land.put(CF(0, -1, 0))
	end

	local shots = {
		{ -- 1: she comes down
			from = STAIR,
			enter = function()
				closed()
				above.part.Color = EVENING.Sky
				show("stair", "mouth", "landing", "left", "right")
				roof.put(CF(0, 34, -140))
			end,
			step = function(t)
				local z = path({ { 0, 7 }, { 0.8, 7 }, { 4.9, -31 }, { 6, -41 } }, t)
				lady.walk(CF(0, ground(z), z), 7 - z, "FilmWait", t, 1 - ramp(t, 0.6, 1.3))
				jewel(1)
				local head = V3(0, ground(z) + 10.4, z)
				for i = 1, 7 do
					toll(i, ring(i, head, 5, t), 0.62, t)
				end
				for i, side in { -1, 1 } do -- two of them sit below and look up at her
					owl(i, CF(8.6 * side, 3, -43.5) * turned(0, rad(180 + 14 * side), 0), blink(i, t))
				end
				lampAt(head + V3(0, -2, -3))
				lamp.Brightness = 0.6
				rim.Color = GOLD
				rimAt(V3(0, 41, 5))
				rim.Brightness = 1.8
				core(V3(0, 38, 14), 34, 44, 0, 0.85) -- the evening stands in the door like a pillar of light
				beam(V3(0, 39, 12), 3.4, 46, 0, 0.9)
				shine(V3(0, 42.6, 9), 17, 17, 0, 0.95)
				local c = hold(t, 0, 4.8)
				cam(
					path({ { -0.5, V3(-1.6, 2.6, -61) }, { 5.2, V3(-1, 3.4, -55) } }, c),
					path({ { -0.5, V3(0, 27, 0) }, { 1, V3(0, 26, 0) }, { 5.2, V3(0, 9.5, -30) } }, c),
					path({ { 0, 40 }, { 5, 50 } }, c)
				)
			end,
		},
		{ -- 2: the first gate takes the first star
			from = TOLL,
			enter = function()
				closed()
				show("stair", "landing", "right", "floor")
				roof.put(CF(0, 34, -140))
			end,
			step = function(t)
				local s = t - TOLL
				lady.stand(CF(0.6, 0, -53.6) * turned(0, rad(46), 0), "FilmGive", s)
				jewel(1)
				local head = V3(0.6, 10.4, -53.6)
				local palm = lady.bone("Fingers_L").Position + V3(0, 1.3, -0.2)
				local lock = V3(0, 8.2, -61)
				for i = 1, 7 do
					local p = ring(i, head, 4.6, t)
					if i == 1 then
						p = p:Lerp(palm, rise(ramp(s, 0.35, 1.25)))
						local u = ramp(t, GIVES, LOCKED)
						p = p:Lerp(lock, u) + V3(0, 1.6 * u * (1 - u) * 4 * 0.5, 0)
					end
					if i > 1 or t < LOCKED then
						toll(i, p, if i == 1 then 0.8 else 0.62, t)
					else
						tolls[1].hide()
						glints[1](lock, 0, 0, 0, 0)
					end
				end
				local on = ramp(t, LOCKED, LOCKED + 0.2)
				gate(
					gates[1],
					CF(0, 0, at(1)),
					rise(ramp(t, LOCKED + 0.55, LOCKED + 1.5)),
					on,
					ramp(t, LOCKED + 0.25, LOCKED + 0.6)
				)
				core(lock, 13 * on, 13 * on, 0, 0.5 * on * (1 - 0.5 * ramp(t, LOCKED, LOCKED + 0.8)))
				lampAt(head + V3(-3, -1, -2))
				lamp.Brightness = 0.42
				doorAt(V3(-2, 9, -58.5))
				door.Brightness = 0.4 * on
				rim.Color = PALE
				rimAt(V3(6, 13, -48))
				rim.Brightness = 0.4
				local c = hold(s, 0, 4)
				cam(
					path({ { -0.2, V3(-24, 8.6, -46) }, { 4.2, V3(-21, 9.2, -47) } }, c),
					path({ { -0.2, V3(0, 8.2, -56.6) }, { 1.8, V3(0, 8.2, -57) }, { 4.2, V3(0, 9, -59) } }, c),
					path({ { 0, 33 }, { 1.8, 31 }, { 4.2, 36 } }, c)
				)
			end,
		},
		{ -- 3: gate after gate
			from = DOWN,
			enter = function()
				closed()
				show("right", "floor", "landing")
				roof.put(CF(0, 34, -140))
			end,
			step = function(t)
				local z = walks(t)
				lady.walk(CF(0, ground(z), z), FROM - z)
				jewel(1)
				local head = V3(0, ground(z) + 10.4, z)
				local left = 6 -- stars she still has
				for n = 2, 6 do
					left -= ramp(t, meets[n], meets[n] + 0.1)
				end
				for i = 2, 7 do -- star i belongs to gate i
					local when = meets[i]
					if when == nil or t < when then
						local p = ring(i, head, 4.6, t)
						if when then
							p = p:Lerp(V3(0, deep(i) + 8.2, at(i) + 1), ramp(t, when - 0.4, when) ^ 2)
						end
						toll(i, p, 0.62, t)
					else
						tolls[i].hide()
						glints[i](head, 0, 0, 0, 0)
					end
				end
				tolls[1].hide()
				for n = 1, 6 do
					local when = meets[n] or DOWN - 1
					local open = rise(ramp(t, when + 0.06, when + 0.42))
					local shuts = ramp(t, when + 1.25, when + 1.7) ^ 2
					local cold = ramp(t, when + 0.9, when + 2)
					local on = ramp(t, when, when + 0.08)
					gate(
						gates[n],
						CF(0, deep(n), at(n)),
						open * (1 - shuts),
						on * (1 - 0.75 * cold),
						on,
						1,
						cold,
						nil,
						true
					)
					local warm = on * (1 - cold)
					gates[n].glow(V3(0, deep(n) + 8, at(n) - 1.6), 17, 25, 0, 0.55 * warm)
					if when <= t and n > 1 then
						door.Color = rgb(255, 170, 84)
						doorAt(V3(0, deep(n) + 9, at(n) - 3))
						door.Brightness = 0.75 * warm
					end
					if n > 1 then
						owl(
							n,
							CF(8.8, deep(n) - 1.6 + 20, at(n) - 9)
								* turned(0, rad(90 + math.clamp(4 * (z - at(n) + 9), -40, 40)), 0),
							blink(n, t)
						)
					end
				end
				for _, r in lines do -- the wall goes dark behind her
					local near = 1 - ramp(math.abs(r.z - z), 6, 30)
					r[1].part.Color = COLD:Lerp(WARM, near * (0.35 + 0.1 * left))
				end
				local now = mix(WALK, DEEP, 1 - (left - 1) / 5)
				Kit.Grade(now)
				lampAt(head + V3(-4, -1, -2))
				lamp.Brightness = 0.1 + 0.05 * left
				rim.Color = PALE
				rimAt(head + V3(-6, 4, 12))
				rim.Brightness = 0.4
				local c = walks(hold(t, DOWN, LAST))
				local floor = 3 * (c - at(1)) / GAP
				-- she walks at the left of the picture, the gates to come stand in a row before her
				cam(V3(-41, floor + 9.2, c - 1), V3(0, floor + 9.4, c - 17.5), 43)
			end,
		},
		{ -- 4: the last star
			from = LAST,
			enter = function()
				closed()
				show("hall", "hallfloor")
			end,
			step = function(t)
				local s = t - LAST
				local z = path({ { 2.1, 0 }, { 2.4, -1 }, { 4, -14 } }, math.max(s, 2.1))
				lady.walk(CF(0, 0, z), -z, "FilmLast", s, 1 - ramp(s, 2.1, 2.5))
				jewel(1 - 0.8 * ramp(t, SHUT, SHUT + 1))
				local palm = lady.bone("Fingers_L").Position + V3(0, 1.5, -0.3)
				local lock = V3(0, 19.7, -57.4)
				local u = ramp(t, FREES, SHUT)
				local p = palm:Lerp(lock, u * u * (3 - 2 * u)) + V3(0, 7 * u * (1 - u), 0)
				if t < SHUT then
					toll(7, p, 1 + u, t)
				else
					tolls[7].hide()
					glints[7](lock, 0, 0, 0, 0)
				end
				local on, dies = ramp(t, SHUT, SHUT + 0.15), ramp(t, SHUT + 0.45, SHUT + 1.2)
				gate(
					last,
					CF(0, 0, -60),
					rise(ramp(t, SHUT + 0.35, SHUT + 1.25)),
					on * (1 - dies),
					on * (1 - 0.8 * dies),
					2.4,
					dies
				)
				core(if t < SHUT then p else lock, 9 + 26 * on, 9 + 26 * on, 0, 0.45 * (1 - dies))
				local eyes = ramp(s, 0.3, 1)
				for i = 1, 8 do
					local side = i % 2 * 2 - 1
					owl(
						i,
						CF((28 + 3 * (i % 3)) * side, 7 + 6 * ((i * 5) % 4), 14 - 9 * i)
							* turned(0, rad(180 + 50 * side), 0),
						eyes * blink(i, t),
						1.3,
						false
					)
				end
				lampAt(p + V3(0, 0, 1.5))
				lamp.Brightness = (0.9 + 0.3 * on) * (1 - dies)
				rim.Color = PALE
				rimAt(V3(10, 16, 10))
				rim.Brightness = 0.5 - 0.3 * dies
				local c = hold(s, 0, 3.4)
				cam(
					path({ { -0.2, V3(6, 4.4, 26) }, { 3.6, V3(2, 5, 31) } }, c),
					path({ { -0.2, V3(-1, 11, -20) }, { 3.6, V3(-1, 15, -24) } }, c),
					path({ { 0, 46 }, { 3.6, 52 } }, c)
				)
			end,
		},
		{ -- 5: no light is left
			from = DARK,
			enter = function()
				closed()
				above.part.Color = BLACK
			end,
			step = function(t)
				local s = t - DARK
				lady.stand(CF(), "FilmDark", s)
				local on =
					path({ { SPARK - DARK, 0 }, { 2.9, 0.4 }, { 3.35, 0.65 }, { 3.8, 1 } }, math.max(s, SPARK - DARK))
				jewel(on)
				local chest = V3(0, 5.5, -2.8)
				local flick = 1 + 0.06 * math.sin(t * 21)
				core(chest, (2 + 15 * on ^ 1.6) * flick, (2 + 15 * on ^ 1.6) * flick, 0, 0.85 * ramp(on, 0, 0.12))
				shine(chest, (1 + 9 * on) * flick, (1 + 9 * on) * flick, 0.5 * t, ramp(on, 0, 0.1))
				for i = 1, 12 do -- they open one after another, and are gone when it gets light
					local side = i % 2 * 2 - 1
					local open = ramp(s, 0.2 + 0.11 * i, 0.4 + 0.11 * i) * (1 - ramp(s, 2.7 + 0.03 * i, 3))
					owl(
						i,
						CF(side * (6 + 2 * i), -4 + 3.4 * ((i * 7) % 5), 12 + 3 * (i % 4))
							* turned(0, rad(-6 * side), 0),
						open * blink(i, t),
						1,
						false
					)
				end
				local look = ramp(s, 0.5, 1.15) * (1 - ramp(s, 2.7, 3.05)) -- and one that is larger than all of them
				if look > 0.02 then
					gaze.put(CF(0, 19 + 0.4 * math.sin(0.9 * t), 17), V3(0.72, 0.72 * look, 0.72))
					brow.put(CF(0, 19.4 - 0.7 * look, 17.6), 0.72)
				else
					gaze.hide()
					brow.hide()
				end
				lampAt(chest + V3(0, 0.4, -1.6))
				lamp.Brightness = 1.7 * on
				rim.Color = rgb(170, 150, 230)
				rimAt(V3(5, 13, 6))
				rim.Brightness = 0.75
				doorAt(V3(-6, 11, 5))
				door.Color = rgb(170, 150, 230)
				door.Brightness = 0.4
				local c = hold(s, 0, 3.8)
				cam(
					path({
						{ -0.2, V3(-2.6, 10.4, -24) },
						{ 1.6, V3(-2, 8.4, -21.5) },
						{ 3.2, V3(-1.6, 6.8, -17.5) },
						{ 4, V3(-1.4, 6.6, -16.2) },
					}, c),
					path({
						{ -0.2, V3(0, 11, 0) },
						{ 1.6, V3(0, 10.8, 0) },
						{ 3.2, V3(0, 8.8, 0) },
						{ 4, V3(0, 7.8, 0) },
					}, c),
					40
				)
			end,
		},
		{ -- 6: all seven gates
			from = BURST,
			enter = function()
				closed()
				above.part.Color = EVENING.Sky
				show("stair", "mouth", "landing", "left", "right", "floor")
				great.part.Color = WARM
				roof.put(CF(0, 34, -140))
				for _, r in lines do
					r[1].part.Color = WARM
				end
			end,
			step = function(t)
				local z = flies(t)
				local y = height(z)
				local here = V3(0, y, z)
				for n = 1, 6 do
					local age = t - passes[n]
					gate(
						gates[n],
						CF(0, deep(n), at(n)),
						0,
						ramp(age, -0.35, -0.05),
						math.max(0.25, ramp(age, 0, 0.1)),
						1,
						1 - ramp(age, -0.05, 0.1),
						age > 0
					)
				end
				for n, piece in shards do -- what was a door flies ahead of her, all round
					local age = t - passes[n]
					if age > 0 and age < 0.8 then
						local side = if n % 2 == 0 then 1 else -1 -- past her, so that she stays in sight
						piece.put(
							CF(side * (5 + 12 * age), deep(n) + 11 + 6 * age, at(n) + 26 * age)
								* turned(1.6 * age, 0, 2 * side * age),
							0.35 + 0.75 * rise(age / 0.8)
						)
					else
						piece.hide()
					end
				end
				star(here, 0.12, t * 6)
				core(here, 26, 26, 0, 0.75)
				shine(here, 15, 15, 2 * t, 1)
				for i, silk in silks do -- her ribbons fly behind her
					silk.put(CF(here - V3(0, 0, 5)) * turned(math.pi / 2, 5 * t + 3 * i, 0), 0.26)
				end
				lampAt(here + V3(0, 1, -3))
				lamp.Brightness = 0.9
				rim.Color = GOLD
				rimAt(here - V3(0, 0, 26))
				rim.Brightness = 0.4
				local c = hold(t, BURST, SKY)
				local back = flies(c - 0.1) - 22
				cam(
					V3(2.4 * math.sin(c * 2), height(back) + 2.4, back),
					V3(0, height(flies(c) + 20) - 0.5, flies(c) + 20),
					path({ { 0, 58 }, { 3, 72 } }, c - BURST)
				)
			end,
		},
		{ -- 7: the morning star
			from = SKY,
			enter = function()
				outside(rgb(38, 56, 74))
				great.part.Color, small.part.Color = BIG, rgb(176, 66, 98) -- brighter light out here
				show("hill", "ridge", "stars", "meadow", "clouds")
				pit.put(CF(0, 12, 9))
			end,
			step = function(t)
				local s = t - SKY
				local dawn = ramp(s, 1.2, 3.3)
				local now = mix(NIGHT, MORNING, dawn)
				sky(now)
				Kit.Grade(now)
				above.part.Color = now.Sky
				land.part.Color = rgb(38, 56, 74):Lerp(rgb(86, 124, 84), dawn)
				for _, r in groups.stars do
					r[1].part.Transparency = 0.9 * dawn
				end
				for i, r in groups.clouds do
					r[1].put(r[2] * CF((if i % 2 == 0 then 2 else -2) * s, 0, 0), r[3])
				end
				local u = ramp(s, 0.05, 1.5)
				local up = path({
					{ 0, V3(0, 11, 2) },
					{ 0.35, V3(-3, 15, -22) },
					{ 1, V3(0, 78, -48) },
					{ 1.5, PLACE + V3(0, 6, 0) },
				}, math.min(s, 1.5))
				local open = rise(ramp(s, 1.55, 2.2))
				if s > 1.1 then
					lady.stand(CF(if s < 1.5 then up - V3(0, 6, 0) else PLACE), "FilmRise", s - 0.1)
					jewel(1)
				end
				local c = hold(s, 1.6, 3.8)
				local eye = path({
					{ -0.1, V3(-20, 5, -92) },
					{ 0.4, V3(-20, 6, -92) },
					{ 1.6, V3(-7, 86, -96) },
					{ 1.75, V3(-7, 86.4, -96) },
					{ 3.9, V3(-4, 90, -89) },
				}, c)
				cam(
					eye,
					path({
						{ -0.1, V3(0, 14, 0) },
						{ 0.35, V3(-1, 17, -10) },
						{ 1, V3(0, 71, -46) },
						{ 1.5, PLACE + V3(0, 6.4, 0) },
						{ 1.6, PLACE + V3(0, 6.4, 0) },
						{ 3.9, PLACE + V3(0, 6.4, 0) },
					}, c),
					path({ { 0, 54 }, { 1.6, 40 }, { 3.9, 36 } }, c)
				)
				local behind = PLACE + V3(0, 6, 0) + (PLACE + V3(0, 6, 0) - eye).Unit * 66
				if s < 1.55 then
					star(up, 0.1, t * 1.5)
				else -- the morning star, cut like a jewel, stands behind her
					great.hide()
					small.hide()
					dawnStar.put(CFrame.lookAt(behind, eye) * turned(0, 0, 0.05 * (s - 1.6)), 0.05 + 0.57 * open)
				end
				core(if s < 1.5 then up else behind - V3(0, 0, 8), 18 + 90 * open, 18 + 90 * open, 0, 0.7 - 0.25 * open)
				shine(up, 26 * (1 - open), 26 * (1 - open), 3 * t, 1 - open)
				for i = 1, 7 do -- all seven are hers again
					local p = ring(i, PLACE + V3(0, 6, 0), 11, t * 1.3)
					if open > 0 then
						toll(i, (PLACE + V3(0, 6, 0)):Lerp(p, open), 1.1, t)
					end
				end
				for i, stole in stoles do -- one to each side, never across her
					if open > 0 then
						local side = if i == 1 then 1 else -1
						stole.put(
							CF(PLACE + V3(1.4 * side, 6.4, 1.8))
								* turned(
									0,
									rad(7 * side + 5 * math.sin(1.3 * t + i)),
									rad(5 * math.sin(1.7 * t + 2 * i))
								),
							V3(0.1 + 0.54 * open, 0.64 * (0.4 + 0.6 * open), 0.6)
						)
					end
				end
				lampAt(up + V3(0, 0, -6))
				lamp.Brightness = 1 - 0.5 * open
				door.Color = rgb(255, 190, 110)
				if open > 0 then -- lights the face of the star
					doorAt(behind + (eye - behind).Unit * 34)
					door.Brightness = 1.1 * open
				else
					doorAt(V3(0, 12, -3))
					door.Brightness = 0.8 * (1 - 0.4 * u)
				end
				rim.Color = ROSE
				rimAt(PLACE + V3(10, 12, 12))
				rim.Brightness = 0.8 * open
			end,
		},
		{ -- 8: what falls into the meadow
			from = FALL,
			enter = function()
				outside(rgb(98, 138, 90))
				great.part.Color, small.part.Color = BIG, rgb(176, 66, 98)
				above.part.Color = MORNING.Sky
				show("ridge", "meadow", "road", "clouds")
				for _, h in groups.hill do -- further away, so that her star stands over it
					h[1].put(CF(0, 0, FAR) * h[2], h[3])
				end
				pit.put(CF(0, 12, FAR + 9))
			end,
			step = function(t)
				local s = t - FALL
				local home = V3(-48, 72, 262) -- she stays up there
				star(home, 0.46 + 0.02 * math.sin(3 * t), t)
				core(home - V3(0, 0, 4), 56, 56, 0, 0.6)
				local u = ramp(t, FALL + 0.35, Film.Land)
				local falls = home:Lerp(DIE + V3(0, 2.4, 0), u * u)
				if t < Film.Land then
					shine(falls, 7 + 5 * u, 7 + 5 * u, 6 * t, ramp(s, 0.2, 0.4))
					beam(falls + (home - DIE).Unit * 4, 9, 9, 0, 0.6 * ramp(s, 0.3, 0.5))
					tolls[1].put(CF(falls) * turned(0, 9 * t, 5 * t), 1.6)
				else
					tolls[1].hide()
					local age = t - Film.Land
					beam(DIE + V3(0, 3.4, 1), 26, 26, 0, 0.5 * (1 - ramp(age, 0, 1.2)))
					shine(DIE + V3(0, 3, -3), 0, 0, 0, 0)
				end
				for i, f in garden do -- the meadow opens round it
					local g = ramp(t, Film.Land + 0.05 + (f[3] - 6) / 34, Film.Land + 0.65 + (f[3] - 6) / 34)
					if g > 0 then
						local k = 1 + 2.7 * (g - 1) ^ 3 + 1.7 * (g - 1) ^ 2 -- a little too far, and back
						f[1].put(
							f[2] * turned(rad(2 * math.sin(1.6 * t + i)), 0, rad(2 * math.sin(1.3 * t + 2 * i))),
							f[4] * math.max(k, 0.02)
						)
					else
						f[1].hide()
					end
				end
				local stand = 1 - rise(ramp(t, Film.Land, Film.Land + 0.4))
				cube:PivotTo(
					if t < Film.Land
						then CF(0, -3000, 0)
						else stage.origin * CF(
							DIE + V3(0, DIE_SIZE / 2 + 1.6 * stand * math.abs(math.cos((t - Film.Land) * 9)), 0)
						) * turned(0, rad(34) + 1.4 * stand, 0)
				)
				lamp.Color = rgb(255, 214, 160)
				lampAt(if t < Film.Land then falls + V3(0, 2, -3) else DIE + V3(-5, 9, -8))
				lamp.Brightness = 0.6
				local c = hold(s, 2.4, 5.4)
				cam(
					path({
						{ 0, DIE + V3(-6, 3.6, -24) },
						{ 1.7, DIE + V3(-6, 4, -24) },
						{ 3.4, DIE + V3(-4.8, 5.6, -22) },
						{ 5.6, DIE + V3(-4.2, 6, -21.4) },
					}, c),
					path({
						{ 0, V3(-24, 38, 262) },
						{ 0.5, V3(-24, 38, 262) },
						{ 1.6, V3(-3, 9, 0) },
						{ 2.4, DIE + V3(0.2, 4, 0) },
						{ 5.6, DIE + V3(0.2, 3.7, 0) },
					}, c),
					path({ { 0, 42 }, { 2.4, 52 }, { 5.6, 50 } }, c)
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
