-- "The Fire Arrow": the film of S02 Sokuno (storyboard: docs/DROP_CUTSCENES.md). He strolls down a ruined street, cuts it apart with two fingers,
-- opens his domain over it, and looses an arrow of fire into the last tower. The die falls out of the smoke.
-- Studs from the middle of the stage; the road runs down -Z to the tower. Built and played by Play/RaidDropShow.
local Effects = script.Parent.Parent.Parent.Effects
local Quality = require(Effects.Dice.Quality)
local Fx = require(script.Parent.Parent.RaidDropFx)
local Kit = require(script.Parent.Kit)
local Meshes = require(script.Parent.Meshes)

local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rgb = Color3.fromRGB
local ramp, path = Kit.ramp, Kit.path
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local FIRE, EMBER, AMBER, BLOOD = rgb(255, 120, 30), rgb(255, 84, 20), rgb(255, 168, 60), rgb(200, 22, 30)
local HOT, LAMP_LIGHT = rgb(214, 74, 14), rgb(206, 112, 34) -- of Neon, which burns brighter than its colour
local SKIN = rgb(196, 134, 108)
local NEON = Enum.Material.Neon

local Film = {
	Total = 28.6,
	Scene = "FilmSceneS02",
	Score = "FilmScoreS02",
	Land = 25.25, -- the die lies still: a tap before that jumps here
}

-- The shots, by the second they begin.
local STROLL, FLICK, SIGN, DOMAIN, DRAW, FLIGHT, TOWER, DIE = 0, 4, 7.5, 10.5, 14.5, 18, 21, 23.5
local SNAP = FLICK + 1.17 -- his fingers; a full second later the street falls apart
local LINES = { SNAP + 1, SNAP + 1.12, SNAP + 1.28 } -- lamp, shop, tower
local BREATH, STORM = DOMAIN + 2.35, DOMAIN + 2.75 -- everything holds; then the cuts
local LOOSE = DRAW + 3.44
local ENTERS, GLOWS, BURSTS, BANG = TOWER + 0.3, TOWER + 0.75, TOWER + 1.35, TOWER + 1.85 -- light first, the bang half a second later
local TOWER_AT, TOWER_SIZE = V3(0, 0, -560), V3(14, 23, 14)
local DIE_SIZE = 5

-- The light of each shot (Kit.Grade), and its sky: the colour high up and the glow on the horizon. The street's textures are painted dark:
-- they need a full ambient.
Film.Light = {
	{
		Sky = rgb(8, 10, 34),
		Glow = rgb(66, 50, 88),
		Ambient = rgb(198, 194, 232),
		Fog = rgb(42, 38, 84),
		Density = 0.17,
		Cloud = rgb(84, 80, 136),
		Moon = { 1, 84, 268, 92, rgb(236, 232, 255) },
	},
	{
		Sky = rgb(8, 10, 36),
		Glow = rgb(92, 54, 84),
		Ambient = rgb(200, 192, 226),
		Fog = rgb(42, 38, 84),
		Density = 0.15,
		Cloud = rgb(112, 80, 132),
		Moon = { 2, -58, 292, 62, rgb(244, 226, 236) },
	},
	{
		Sky = rgb(26, 0, 3),
		Glow = rgb(92, 6, 12),
		Ambient = rgb(112, 74, 80),
		Density = 0,
		Contrast = 0.12,
		Bloom = 0.35,
		Focus = 7,
		Sharp = 6,
		Cloud = rgb(120, 8, 14),
	},
	{
		Sky = rgb(60, 0, 6),
		Glow = rgb(190, 24, 20),
		Ambient = rgb(182, 128, 128),
		Density = 0,
		Cloud = rgb(216, 44, 30),
		Moon = { 2, 0, 222, 168, rgb(12, 0, 2), rgb(255, 92, 36) },
	},
	{
		Sky = rgb(8, 6, 18),
		Glow = rgb(52, 32, 48),
		Ambient = rgb(128, 120, 146),
		Fog = rgb(40, 32, 50),
		Density = 0.05,
		Bloom = 0.35,
		Focus = 12,
		Sharp = 9,
		Cloud = rgb(170, 74, 34),
	},
	{
		Sky = rgb(16, 10, 34),
		Glow = rgb(112, 50, 62),
		Ambient = rgb(208, 184, 206),
		Fog = rgb(64, 38, 66),
		Density = 0.15,
		Bloom = 0.35,
		Cloud = rgb(170, 70, 64),
	},
	{
		Sky = rgb(8, 10, 34),
		Glow = rgb(88, 54, 84),
		Ambient = rgb(196, 186, 220),
		Fog = rgb(42, 38, 84),
		Density = 0.15,
		Cloud = rgb(92, 80, 130),
		Moon = { 1, 262, 420, 104, rgb(236, 232, 255) },
	},
	{
		Sky = rgb(26, 14, 22),
		Glow = rgb(150, 68, 40),
		Ambient = rgb(188, 168, 184),
		Density = 0,
		Focus = 10,
		Sharp = 6,
		Blur = 0.7,
		Cloud = rgb(186, 78, 40),
	},
}

-- One tower or office as its chunks: { key, level, chunk }.
local function chunks(piece, prop: string)
	local list = {}
	for key in Meshes do
		local level = key:match(`^{prop}(%d)`)
		if level then
			table.insert(list, { key = key, level = tonumber(level), piece = piece(key) })
		end
	end
	table.sort(list, function(a, b)
		return a.key < b.key
	end)
	return list
end

-- The way the upper part slides off a cut tilted by `roll` degrees (tools/film/cut_street.py).
local function slope(roll: number): Vector3
	return V3(-math.sign(roll) * math.cos(rad(roll)), -math.abs(math.sin(rad(roll))), 0)
end

Film.Cast = { "RB1" } -- the figures in it

function Film.Keys(): { string }
	local keys = {}
	for key in Meshes do
		if key:match("^Flm") or key:match("^Jag") or key:match("^Street") or key:match("^Cty") then
			table.insert(keys, key)
		end
	end
	return keys
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	local rng = Random.new(6)
	stage.folder.Dark.Transparency = 1

	local sky = kit.sky({ { 0, -900, 0 }, { 0, 420, 180 }, { -900, -240, 90 }, { 900, -240, -90 } })
	kit.block(V3(1900, 1, 1400), BLACK).put(CF(0, -698, -240)) -- closes the set below: the wet road is see-through
	local road = kit.block(V3(1800, 0.4, 1800), rgb(13, 11, 17), Enum.Material.SmoothPlastic, { Transparency = 0.6 })
	local asphalt, ripples = kit.skin(road, "Road", 84), kit.skin(road, "Water", 150)
	local function ground(flooded: boolean?)
		road.put(CF(0, -0.2, 0))
		asphalt.Transparency, ripples.Transparency = if flooded then 1 else 0.12, if flooded then 0.4 else 1
	end

	local made = {} -- everything a shot can put on the set: it all goes away at a cut
	local function piece(key: string, props)
		local p = kit.piece(key, props)
		table.insert(made, p)
		return p
	end
	local function block(size, colour, material, props)
		local p = kit.block(size, colour, material, props)
		table.insert(made, p)
		return p
	end
	local function lamplight(key: string, colour)
		return piece(key .. "Glow", { Material = NEON, Color = colour, TextureID = "" })
	end
	local street, near, rubble = {}, {}, {} -- { piece, cf, scale }
	local city, behind, far, farBehind, domain, ashes, wreck = {}, {}, {}, {}, {}, {}, {}
	local function stand(list, key, at: Vector3, yaw: number, scale, props)
		local cf = CF(at) * CFrame.Angles(0, rad(yaw), 0)
		table.insert(list, { piece(key, props), cf, scale })
		if not low then -- in the wet road
			table.insert(
				list,
				{ piece(key, props), CF(at * V3(1, -1, 1)) * CFrame.Angles(0, rad(yaw), math.pi), scale }
			)
		end
	end
	-- rows of { mesh, x, y, z, turn, size, colour of its light? }
	local function dress(list, rows)
		for _, r in rows do
			stand(list, r[1], V3(r[2], r[3], r[4]), r[5], r[6])
			if r[7] then
				stand(
					list,
					r[1] .. "Glow",
					V3(r[2], r[3], r[4]),
					r[5],
					r[6],
					{ Material = NEON, Color = r[7], TextureID = "" }
				)
			end
		end
	end
	local function wires(list, x: number, z: number, n: number) -- n power poles from z on, and what hangs between them
		for i = 0, n - 1 do
			stand(list, "CtyPole", V3(x, 0, z + 90 * i), 0, 1)
			if i < n - 1 then
				stand(list, "CtyCables", V3(x, 0, z + 90 * i), 0, 1)
			end
		end
	end
	local function skyline(list, key: string, at: Vector3, yaw: number, scale: number, colour: Color3, windows: Color3)
		local cf = CF(at) * CFrame.Angles(0, rad(yaw), 0)
		table.insert(list, { piece(key, { TextureID = "", Color = colour }), cf, scale })
		table.insert(list, { lamplight(key, windows), cf, scale })
	end
	local function box(list, size: Vector3, at: Vector3, colour, material)
		table.insert(list, { block(size, colour, material), CF(at), 1 })
	end
	for side = -1, 1, 2 do
		box(street, V3(16, 2.4, 1300), V3(side * 40, 0, -300), rgb(38, 33, 42))
		for i = 0, 11 do
			local z = -34 - i * 45
			local tall = 4.2 + rng:NextNumber(0, 1.9)
			local key = if (i + side) % 3 == 0 then "StreetTower" else "StreetOffice"
			stand(
				if z > -130 then near else street,
				key,
				V3(side * (48 + 4.4 * tall), 0, z + rng:NextNumber(-3, 3)),
				-side * -90 + rng:NextNumber(-4, 4),
				tall
			)
		end
	end
	for i, x in { 74, -96, 118 } do -- behind him in the second shot
		stand(near, if i == 2 then "StreetTower" else "StreetOffice", V3(x, 0, 96 + 26 * i), i * 7 - 10, 5.4 + i * 0.4)
	end
	for i = 0, 13 do -- lane marks
		box(street, V3(1.1, 0.06, 12), V3(0, 0.2, -26 - i * 38), rgb(120, 108, 104))
	end
	for i, r in
		{
			{ "StreetRubble", 27, -6, 40, 1.7 },
			{ "StreetRubble", -30, -24, 200, 2.1 },
			{ "StreetFacade", 44, -58, -70, 2.6 },
			{ "StreetFacade", -48, -76, 80, 2.8 },
			{ "StreetRock", -15, 5, 20, 1.5 },
			{ "StreetRock", 15, -20, 120, 1.9 },
			{ "StreetRock", 17, 12, 250, 1.3 },
			{ "StreetRubble", 34, 34, 10, 2 },
			{ "StreetRubble", -36, 38, 90, 2.3 },
			{ "StreetFacade", -46, -120, 95, 3 },
			{ "StreetFacade", 50, -112, -84, 3 },
		}
	do
		stand(rubble, r[1], V3(r[2], -0.3, r[3]), r[4], r[5])
	end
	-- the street, lived in until an hour ago
	local PINK, CYAN, GOLD, COLD = rgb(196, 34, 70), rgb(34, 132, 168), rgb(190, 96, 24), rgb(132, 168, 196)
	wires(city, 36, -394, 6)
	if not low then
		wires(city, -36, -394, 6)
	end
	dress(city, {
		{ "CtyCar", 23, 0, -42, 172, 1 },
		{ "CtyVan", -23, 0, -84, 7, 1 },
		{ "CtyVend", -41, 1.2, -20, -90, 1, COLD },
		{ "CtyVend", -41, 1.2, -27, -90, 1, COLD },
		{ "CtySign", 44, 15, -66, 180, 1.2, CYAN },
		{ "CtySign", -44, 17, -108, 180, 1.3, GOLD },
		{ "CtySign", 43, 14, -156, 180, 1.4, PINK },
		{ "CtySign", -43, 16, -220, 180, 1.4, CYAN },
		{ "CtySign", 43, 18, -300, 180, 1.5, GOLD },
	})
	dress(near, {
		{ "CtyCone", 12, 0, -15, 20, 1 },
		{ "CtyCone", 16, 0, -20, 60, 1 },
		{ "CtyCone", -11, 0, -17, 140, 1 },
		{ "CtyLitter", -17, 0, -8, 0, 1 },
		{ "CtyLitter", 19, 0, -30, 80, 1 },
		{ "CtyLitter", -13, 0, -56, 170, 1.1 },
	})
	for i = -4, 4 do -- a crossing
		box(near, V3(3.6, 0.06, 13), V3(i * 7, 0.2, -23), rgb(116, 108, 116))
	end
	-- and what is behind him when we look back
	wires(behind, 31, -24, 3)
	wires(behind, -21, 64, 2)
	dress(behind, {
		{ "CtyLitter", 21, 0, 16, 230, 1 },
		{ "CtyCar", 15, 0, 58, 24, 1 },
		{ "CtyVan", -11, 0, 92, -168, 1 },
		{ "CtySign", -21, 3, 13, 0, 0.85, CYAN },
		{ "CtySign", 13, 14, 128, 0, 1.3, PINK },
	})
	skyline(far, "CtySkyA", V3(-190, -6, -700), 180, 1.3, rgb(38, 35, 70), HOT)
	skyline(far, "CtySkyB", V3(210, -6, -690), 180, 1.3, rgb(34, 31, 62), HOT)
	skyline(farBehind, "CtySkyB", V3(-40, -6, 320), 0, 1, rgb(44, 34, 62), HOT)
	if not low then
		skyline(far, "CtySkyB", V3(-20, -8, -800), 180, 1.9, rgb(52, 46, 88), LAMP_LIGHT)
		skyline(farBehind, "CtySkyA", V3(150, -6, 370), 0, 1.25, rgb(62, 46, 80), LAMP_LIGHT)
		skyline(farBehind, "CtySkyA", V3(-240, -6, 372), 0, 1.25, rgb(62, 46, 80), LAMP_LIGHT)
	end
	-- the city he has turned to ash
	skyline(ashes, "CtySkyA", V3(-250, -8, 10), -90, 0.8, rgb(30, 14, 16), HOT)
	skyline(ashes, "CtySkyB", V3(-330, -8, -90), -90, 1.1, rgb(58, 26, 24), HOT)
	dress(ashes, {
		{ "CtyPole", -58, -3, -34, 20, 0.8 },
		{ "CtyCar", -34, -0.4, -22, 60, 1 },
		{ "CtySign", -40, -2, 12, -70, 1, PINK },
	})
	dress(wreck, {
		{ "CtyCar", -21, -0.4, 16, 64, 1 },
		{ "CtyVan", 34, 0, 40, -30, 1 },
		{ "CtyPole", 27, -1, 24, 0, 1 },
		{ "CtyPole", -34, 0, 60, 0, 1 },
		{ "CtyLitter", 15, 0, -9, 30, 0.8 },
		{ "CtyLitter", -17, 0, -4, 120, 0.8 },
		{ "CtyLitter", 2, 0, 26, 200, 1 },
		{ "CtyCone", 12.5, 0, -14, 40, 1 },
		{ "CtySign", 46, -1, 66, 20, 1.3, GOLD },
	})
	local signal = piece("StreetSignalGlow", { Material = NEON, Color = LAMP_LIGHT })
	local SIGNAL = CF(-27, 0, -38) * CFrame.Angles(0, math.pi, 0)
	stand(near, "StreetSignal", SIGNAL.Position, 180, 3.3)
	local TUBES = CF(-43, 13, -34) * CFrame.Angles(0, math.pi, 0)
	stand(city, "CtySign", TUBES.Position, 180, 1.1)
	local tubes = lamplight("CtySign", PINK) -- they flicker
	-- what the wind of the arrow throws about: { piece, side, z, turn, when it comes by }
	local thrown = {
		{ piece("CtyCar"), 1, -155, 176, FLIGHT + 0.9 },
		{ piece("CtyVan"), -1, -263, 8, FLIGHT + 1.55 },
		{ piece("CtyCar"), 1, -380, 170, FLIGHT + 2.3 },
	}
	local function throw(t: number)
		for i, c in thrown do
			local age = math.max(t - c[5], 0)
			local away = 15 * (1 - math.exp(-3 * age))
			c[1].put(
				CF(
					c[2] * (21 + away),
					math.max(20 * age - 26 * age * age, 0) + 4 * math.min(age * 4, 1),
					c[3] - 16 * age
				)
					* CFrame.Angles(age * 2.2, rad(c[4]) + age * c[2], -c[2] * age * (3 + i % 2))
					* CF(0, -4 * math.min(age * 4, 1), 0),
				1
			)
		end
	end
	local lamps = {} -- along the flight; they bend away from the arrow
	for i = 0, 8 do
		local side = if i % 2 == 0 then 1 else -1
		lamps[i + 1] = {
			at = CF(side * 33, 1.2, -150 - i * 44) * CFrame.Angles(0, if side > 0 then 0 else math.pi, 0),
			side = side,
			post = piece("StreetLamp"),
			light = piece("FlmLampGlow", { Material = NEON, Color = LAMP_LIGHT }),
		}
	end
	local function show(...)
		for _, list in { ... } do
			for _, s in list do
				s[1].put(s[2], s[3])
			end
		end
	end

	-- what he cuts
	local shop, lamp, tower, office =
		chunks(piece, "FlmShop"), chunks(piece, "FlmLamp"), chunks(piece, "FlmTower"), chunks(piece, "FlmOffice")
	local office2 = chunks(piece, "FlmOffice")
	local lampGlow = piece("FlmLampGlow", { Material = NEON, Color = LAMP_LIGHT })
	local edges = {
		piece("FlmLampEdge", { Material = NEON, Color = LAMP_LIGHT }),
		piece("FlmShopEdge", { Material = NEON, Color = LAMP_LIGHT }),
		piece("FlmTowerEdge", { Material = NEON, Color = LAMP_LIGHT }),
	}
	local blades = {} -- the lines his cuts leave in the air
	for i = 1, if low then 26 else 48 do
		blades[i] = block(V3(1, 1, 1), WHITE, NEON)
	end

	-- the domain
	local shrine = piece("JagShrine")
	local shrineLight = piece("JagShrineGlow", { Material = NEON, Color = HOT, TextureID = "" })
	local skull = piece("JagSkull")
	local skullLight = piece("JagSkullGlow", { Material = NEON, Color = HOT, TextureID = "" })
	local sideSkulls = { piece("JagSkull"), piece("JagSkull") }
	local sideLights = {}
	for i = 1, 2 do
		sideLights[i] = piece("JagSkullGlow", { Material = NEON, Color = HOT, TextureID = "" })
	end
	local causeway = piece("JagCauseway")
	local rope = piece("CtyRope")
	local gates, lanterns = {}, {}
	for i = 1, 4 do
		gates[i] = piece("CtyTorii")
	end
	for i = 0, 7 do -- in pairs along the path, one pair after the other catches fire
		lanterns[i + 1] = {
			at = CF((i % 2 * 2 - 1) * 21, 0, 18 + 40 * (i // 2)),
			lit = DOMAIN + 1.4 + 0.15 * (i // 2),
			glow = lamplight("CtyLantern", AMBER),
		}
		stand(domain, "CtyLantern", lanterns[i + 1].at.Position, 0, 1.5)
	end
	dress(domain, {
		{ "CtySkulls", 64, -3, 118, -20, 1.2 },
		{ "CtySkulls", -66, -3, 132, 24, 1.3 },
		{ "CtySkulls", 40, -4, 60, 30, 0.8 },
		{ "CtySkulls", -42, -4, 46, -40, 0.8 },
		{ "StreetTower", -196, -26, 150, 34, 6 }, -- what is left of the city sinks into the black water
		{ "StreetOffice", 190, -22, 176, -24, 6.4 },
		{ "StreetOffice", -170, -34, 268, 12, 7.4 },
		{ "StreetTower", 166, -30, 282, 200, 7 },
		{ "StreetOffice", 128, -30, -24, 70, 5 },
	})
	local bits = { piece("CtyDebris"), piece("CtyDebris"), piece("CtyDebris") }
	local blaze = {
		piece("CtyDebris", { Material = NEON, Color = FIRE, TextureID = "" }),
		piece("CtyDebris", { Material = NEON, Color = AMBER, TextureID = "" }),
	}
	local ribs = {}
	for i = 1, 8 do
		ribs[i] = piece("JagRib")
	end

	-- him
	local jagu = kit.actor("RB1")
	local image = kit.actor("RB1")
	image.mirror(true)
	local k = (jagu.tall or 12) / 10.3 -- his model was posed 10.3 tall
	local palms = piece("JagPalms", { TextureID = "", Color = SKIN })
	local two = piece("JagTwo", { TextureID = "", Color = SKIN })
	local bow = piece("JagBow", { Material = NEON, Color = HOT, TextureID = "" })
	local bowFire = piece("CtyBowFire", { Material = NEON, Color = rgb(224, 128, 36), TextureID = "" })
	local arrow = piece("JagArrow", { Material = NEON, Color = rgb(214, 96, 20), TextureID = "" })
	local heart = piece("CtyArrowCore", { Material = NEON, Color = rgb(226, 178, 104), TextureID = "" }) -- the white heat inside it
	local shell =
		piece("CtyArrowFire", { Material = NEON, Color = rgb(214, 74, 12), TextureID = "", Transparency = 0.3 })
	local function shoot(cf: CFrame, scale: number, t: number) -- the arrow in flight, its flames never still
		arrow.put(cf, scale)
		heart.put(cf, V3(1.25, 1.25, 0.96) * scale)
		shell.put(cf * CFrame.Angles(0, 0, t * 5), V3(0.8, 0.8, 1 + 0.12 * math.sin(t * 31)) * scale)
	end
	local crater, cracks = piece("CtyCrater"), lamplight("CtyCrater", HOT)
	local veins = {} -- the same cracks on the die's faces
	for i, turn in
		{
			CFrame.identity,
			CFrame.Angles(math.pi / 2, 0, 0),
			CFrame.Angles(-math.pi / 2, 0, 0),
			CFrame.Angles(0, 0, math.pi / 2),
			CFrame.Angles(0, 0, -math.pi / 2),
		}
	do
		veins[i] = { lamplight("CtyCrater", HOT), turn * CFrame.Angles(0, i * 1.3, 0) * CF(0, DIE_SIZE * 0.505, 0) }
	end
	local wire, torn = piece("CtyCables"), piece("CtyCablesCut") -- the ones the third cut goes through
	local vend, vendLight = piece("CtyVend"), lamplight("CtyVend", COLD)
	local board, boardLight = piece("CtySign"), lamplight("CtySign", GOLD) -- comes off the wall
	local strings = {
		block(V3(0.09, 0.09, 1), rgb(220, 120, 40), NEON),
		block(V3(0.09, 0.09, 1), rgb(220, 120, 40), NEON),
	}
	local eyes = {} -- (one card each; a card also hands back its beam)
	for i = 1, 2 do
		eyes[i] = stage.card("SoftGlow", rgb(255, 214, 60))
	end
	local blast = {}
	for i, colour in { rgb(255, 96, 22), rgb(255, 196, 96) } do
		blast[i] = stage.card("SoftGlow", colour)
	end

	-- light that moves with the story
	local function lampAt(colour, range, bright)
		local host = block(Vector3.one * 0.2, BLACK, nil, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = colour, range, bright, false
		light.Parent = host.part
		return light, host
	end
	local key, keyAt = lampAt(AMBER, 60, 0)
	local rim, rimAt = lampAt(BLOOD, 60, 0)

	-- the arrow's fire: emitters that ride on it, and a tail
	local tail = {}
	for i, e in
		{
			{
				"S01_FlameTongue",
				54,
				{
					Size = NumberSequence.new(3.6, 0.8),
					Speed = NumberRange.new(2, 9),
					Lifetime = NumberRange.new(0.18, 0.42),
				},
			},
			{
				"Smoke2",
				26,
				{
					Size = NumberSequence.new(4, 11),
					Speed = NumberRange.new(2, 8),
					Lifetime = NumberRange.new(0.4, 0.9),
				},
			},
			{
				"Ember",
				80,
				{
					Size = NumberSequence.new(1.1, 0),
					Speed = NumberRange.new(6, 26),
					Lifetime = NumberRange.new(0.5, 1.4),
				},
			},
		}
	do
		local emitter = stage.emitter(e[1], e[3])
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 190, 90)),
			ColorSequenceKeypoint.new(0.4, FIRE),
			ColorSequenceKeypoint.new(1, rgb(120, 20, 8)),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.62),
			NumberSequenceKeypoint.new(0.6, 0.8),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Rate = if low then e[2] / 2 else e[2]
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.Parent = arrow.part
		tail[i] = emitter
	end
	for i, w in { 5.4, 2.4 } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V3(-w / 2, 0, -2), V3(w / 2, 0, -2)
		a.Parent, b.Parent = arrow.part, arrow.part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.FaceCamera, trail.LightEmission, trail.LightInfluence = true, 1, 0
		trail.Lifetime = 0.34 * i
		trail.Color = ColorSequence.new(if i == 1 then FIRE else rgb(255, 214, 130), rgb(140, 24, 8))
		trail.Transparency = NumberSequence.new(0.25, 1)
		trail.WidthScale = NumberSequence.new(1, 0.1)
		trail.Enabled = false
		trail.Parent = arrow.part
		table.insert(tail, trail)
	end
	local fuse = block(V3(0.7, 0.7, 0.7), BLACK, nil, { Transparency = 1 }) -- the fire that runs along his arm
	local licks = stage.emitter("S01_FlameTongue", {
		Size = NumberSequence.new(1.5, 0.2),
		Speed = NumberRange.new(2, 5),
		Lifetime = NumberRange.new(0.2, 0.45),
		Rate = 55,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(25, 25),
		Transparency = NumberSequence.new(0.35, 1),
		Color = ColorSequence.new(rgb(255, 176, 80), rgb(200, 40, 10)),
	})
	licks.Parent = fuse.part
	local burning = {} -- the bow
	for i, e in
		{
			{
				"S01_FlameTongue",
				70,
				{
					Size = NumberSequence.new(1.9, 0.3),
					Speed = NumberRange.new(2, 6),
					Lifetime = NumberRange.new(0.25, 0.5),
				},
			},
			{
				"Ember",
				40,
				{
					Size = NumberSequence.new(0.4, 0),
					Speed = NumberRange.new(3, 9),
					Lifetime = NumberRange.new(0.5, 1.2),
				},
			},
		}
	do
		local emitter = stage.emitter(e[1], e[3])
		emitter.Color = ColorSequence.new(rgb(255, 170, 70), rgb(210, 40, 10))
		emitter.Transparency = NumberSequence.new(0.35, 1)
		emitter.Rate = if low then e[2] / 2 else e[2]
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.SpreadAngle = Vector2.new(20, 20)
		emitter.Parent = bow.part
		burning[i] = emitter
	end
	local function flying(on: boolean)
		for _, e in tail do
			e.Enabled = on
		end
	end

	-- particles, by the clock
	local function flight(t: number): number -- where the arrow is on the road
		return path({ { LOOSE, -8 }, { FLIGHT + 0.5, -96 }, { FLIGHT + 1.9, -320 }, { TOWER, -462 } }, t)
	end
	local rows = {
		{ 0, "Embers", V3(0, 2, -120), Color = EMBER, Wide = V3(120, 1, 160), To = SIGN, N = 0.7 },
		{ 1.62, "Spray", V3(-1.2, 0.2, 1.5), Color = rgb(150, 170, 220), Scale = 0.3 },
		{ 0, "Plume", V3(46, 0, -170), Color = EMBER, Scale = 2.4, To = FLICK },
		{ 0, "Plume", V3(-60, 0, -240), Color = EMBER, Scale = 3, To = FLICK },
		{ 0, "Flames", V3(44, 1, -168), Color = FIRE, Scale = 2.2, To = FLICK },
		{ 0, "Smoke", V3(-13, 0, -34), Color = rgb(96, 92, 140), Scale = 0.6, To = SIGN, N = 0.6 }, -- steam out of the ground
		{ 0, "Smoke", V3(17, 0, -78), Color = rgb(96, 92, 140), Scale = 0.8, To = SIGN, N = 0.6 },
		{
			0,
			"Scraps",
			V3(0, 5, -70),
			Color = rgb(196, 188, 180),
			Scale = 0.6,
			Wide = V3(60, 4, 90),
			To = FLICK,
			N = 0.25,
		},
		{ 0, "Plume", V3(-120, 40, -560), Color = EMBER, Scale = 6, To = FLICK },
		{ FLICK, "Plume", V3(60, 20, 260), Color = EMBER, Scale = 4, To = SIGN },
		{ FLICK, "Plume", V3(-14, 0, 190), Color = EMBER, Scale = 2.4, To = SIGN },
		{ FLICK, "Flames", V3(-12, 1, 186), Color = FIRE, Scale = 2.4, Wide = V3(10, 1, 4), To = SIGN },
		{ LINES[2], "Strike", V3(22, 6, 0), Color = COLD, Scale = 0.4 },
		{
			LINES[3] + 0.11,
			"Spray",
			V3(-21, 52, 20),
			Color = rgb(150, 190, 255),
			Scale = 0.6,
			To = LINES[3] + 0.55,
			Dir = Enum.NormalId.Bottom,
		},
		{ FLICK + 3.08, "Strike", V3(17, 0.5, -8), Color = AMBER, Scale = 0.6 },
		{ SIGN, "Embers", V3(0, -4, 14), Color = rgb(255, 52, 30), Wide = V3(44, 1, 24), To = DOMAIN },
		{
			SIGN,
			"Smoke",
			V3(0, -6, 34),
			Color = rgb(170, 20, 24),
			Wide = V3(80, 1, 6),
			To = DOMAIN,
			Scale = 1.4,
			N = 1.4,
		},
		{
			DOMAIN,
			"Smoke",
			V3(0, -4, 150),
			Color = rgb(190, 40, 34),
			Wide = V3(320, 1, 60),
			To = DRAW,
			Scale = 3,
			N = 1.6,
		},
		{ DRAW, "Fire", V3(-64, -1, -30), Color = HOT, Scale = 3, Wide = V3(4, 1, 16), To = FLIGHT },
		{ DRAW, "Fire", V3(-80, -1, 22), Color = HOT, Scale = 3.6, Wide = V3(4, 1, 20), To = FLIGHT },
		{ DRAW, "Plume", V3(-120, 0, -20), Color = EMBER, Scale = 5, Wide = V3(4, 1, 90), To = FLIGHT },
		{ DRAW + 1.3, "Inward", V3(0, 8.6, -5), Color = FIRE, Scale = 0.36, To = LOOSE - 0.1, N = 1.2 },
		{
			BANG,
			"Scraps",
			V3(0, 4, -70),
			Color = rgb(210, 180, 160),
			Scale = 1.6,
			Wide = V3(70, 6, 20),
			To = DIE,
			N = 2,
			Dir = Enum.NormalId.Back,
		},
		{ BANG, "Dust", V3(0, 0, -30), Color = rgb(170, 90, 60), Scale = 2.4, To = DIE, N = 2 },
		{ DIE, "Plume", V3(-90, 0, 260), Color = EMBER, Scale = 6, Wide = V3(120, 1, 4), To = Film.Total, N = 1.5 },
		{ LINES[1], "Grit", V3(29, 13, 6), Color = AMBER, Scale = 0.7 },
		{ LINES[2], "Grit", V3(36, 14, 2), Color = AMBER },
		{ LINES[3], "Grit", V3(-46, 32, 12), Color = AMBER, Scale = 1.6 },
		{ LINES[3] + 0.35, "Dust", V3(36, 1, 6), Color = rgb(120, 100, 104), Scale = 2 },
		{ LINES[3] + 0.6, "Dust", V3(-46, 1, 16), Color = rgb(120, 100, 104), Scale = 3 },
		{ DOMAIN + 0.1, "Dust", V3(0, 0, 130), Color = rgb(120, 40, 44), Scale = 7, To = BREATH - 0.3, N = 0.6 },
		{ DOMAIN + 0.1, "Drift", V3(0, 40, 60), Color = BLOOD, Wide = V3(260, 80, 200), To = DRAW, N = 0.7 },
		{ DRAW, "Embers", V3(-12, 0, -4), Color = EMBER, Wide = V3(40, 1, 60), To = FLIGHT, N = 1.2 },
		{ DRAW, "Smoke", V3(-34, 0, -10), Color = rgb(120, 60, 50), Wide = V3(30, 1, 60), To = FLIGHT, N = 0.7 },
		{ DIE, "Fire", V3(-30, 0, 40), Color = HOT, Scale = 2.6, Wide = V3(14, 0.4, 6), To = Film.Total },
		{ DIE, "Fire", V3(26, 0, 52), Color = HOT, Scale = 3, Wide = V3(16, 0.4, 6), To = Film.Total },
		{ DIE, "Embers", V3(0, 0, 0), Color = EMBER, Wide = V3(70, 1, 90), To = Film.Total, N = 1.1 },
		{
			DIE,
			"Smoke",
			V3(0, 0, 58),
			Color = rgb(150, 70, 50),
			Wide = V3(90, 1, 20),
			Scale = 1.5,
			To = Film.Total,
			N = 1.4,
		},
	}
	local function fx(at, effect, pos, colour, scale, more)
		local r = { at, effect, pos, Color = colour, Scale = scale }
		for name, v in more or {} do
			r[name] = v
		end
		table.insert(rows, r)
	end
	for i, z in { -70, -30, 10, 60 } do -- the city becomes dust under the cuts
		for side = -1, 1, 2 do
			fx(STORM + 0.1 * i, "Dust", V3(side * (86 + 8 * i), 6, z), rgb(150, 60, 56), 3.4, { N = 0.7 })
			fx(STORM + 0.12 * i + 0.2, "Grit", V3(side * (86 + 8 * i), 26, z), rgb(190, 90, 70), 3)
		end
	end
	do -- windows burst as the arrow goes by
		local n = 0
		for t = FLIGHT + 0.25, TOWER - 0.2, if low then 0.24 else 0.12 do
			n += 1
			local side = if n % 2 == 0 then 1 else -1
			fx(t, "Sparks", V3(side * 46, 16 + 9 * (n % 3), flight(t) - 6), AMBER, 0.9, { N = 0.5 })
			fx(t + 0.02, "Grit", V3(side * 46, 14 + 10 * (n % 3), flight(t) - 6), FIRE, 1.3)
		end
	end
	for i = 0, if low then 3 else 7 do -- the fire it leaves along both kerbs
		local t = FLIGHT + 0.2 + (if low then 0.75 else 0.36) * i
		for side = -1, 1, 2 do
			local bed = { To = TOWER, Wide = V3(3, 0.4, 34) }
			fx(t, "Flames", V3(side * 26, 0, flight(t)), FIRE, 1.5, bed)
			fx(t, "Bed", V3(side * 26, 0, flight(t)), EMBER, 2, bed)
		end
	end
	for _, t in { FLIGHT + 0.45, FLIGHT + 1.15, FLIGHT + 1.85, FLIGHT + 2.55 } do -- the air cracks round it
		fx(t, "Ring", V3(0, 12, flight(t)), AMBER, 1.1, { Dir = Enum.NormalId.Back })
		fx(t, "Dust", V3(0, 0, flight(t)), rgb(170, 90, 60), 1.4)
	end
	local HEART = TOWER_AT + V3(0, 120, 0)
	fx(ENTERS, "Spikes", TOWER_AT + V3(0, 90, 72), rgb(255, 214, 140), 2)
	for i = 0, 5 do -- floor by floor its windows burst
		local at, window = GLOWS + 0.1 * i, TOWER_AT + V3(if i % 2 == 0 then 34 else -30, 30 + 52 * i, 80)
		fx(at, "Flash", window, FIRE, 2.4)
		fx(at, "Sparks", window, AMBER, 4, { N = 0.6 })
		fx(at, "Fire", window, EMBER, 5, { To = BURSTS + 0.1, Wide = V3(60, 2, 2) })
	end
	fx(BURSTS, "Flash", HEART, FIRE, 16)
	fx(BURSTS, "Billow", HEART + V3(0, 60, 0), FIRE, 17, { N = 2 })
	fx(BURSTS + 0.12, "Billow", HEART + V3(0, 150, 0), EMBER, 15, { N = 2 })
	fx(BURSTS + 0.05, "Billow", HEART - V3(0, 50, 0), EMBER, 18, { N = 2 })
	fx(BURSTS, "Sparks", HEART, AMBER, 13)
	fx(BURSTS, "Dome", HEART, AMBER, 12, { N = 2 })
	fx(BURSTS + 0.1, "Plume", HEART - V3(0, 60, 0), FIRE, 16, { To = DIE, N = 1.8 })
	fx(BURSTS + 0.05, "Fire", TOWER_AT + V3(0, 10, 30), FIRE, 16, { To = DIE, Wide = V3(110, 1, 20) })
	fx(BANG, "Dust", V3(0, 1, -60), rgb(150, 80, 60), 3, { N = 1.6 })
	fx(BANG, "Grit", V3(0, 6, -40), FIRE, 2)
	local BED = V3(0, 0, -18) -- where the die comes to rest
	fx(DIE + 0.72, "Strike", BED + V3(-2, 0.4, -5), EMBER, 0.7)
	fx(DIE + 1.17, "Strike", BED + V3(-1, 0.4, -2.4), EMBER, 0.5)
	fx(Film.Land + 0.3, "Ignite", BED + V3(0, DIE_SIZE, 0), FIRE, 0.55)
	fx(Film.Land + 0.3, "Fire", BED + V3(0, DIE_SIZE * 0.9, 0), FIRE, 0.62, { To = Film.Total, Wide = V3(4, 0.4, 4) })
	fx(Film.Land + 0.3, "Fountain", BED + V3(0, DIE_SIZE, 0), FIRE, 0.4, { N = 0.4 })
	local particles = Fx.Build(stage, rows)

	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	local twin = if low then nil else stage.die(die.Id, DIE_SIZE, die.Light).model
	cube:PivotTo(CF(0, -3000, 0))
	stage.at(Film.Land + 0.35, function()
		body.idle(BED + V3(0, DIE_SIZE / 2, 0))
	end)
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.71), UDim2.fromScale(0.8, 0.055), Film.Land + 0.55)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.8), UDim2.fromScale(0.8, 0.12), Film.Land + 0.85)
	for _, line in LINES do
		stage.at(line, function()
			stage.shake(0.12)
		end)
	end
	stage.at(STORM, function()
		stage.shake(1.6)
	end)
	stage.at(LOOSE, function()
		stage.flash(rgb(255, 190, 110), 0.7, 0.3)
		stage.shake(0.8)
	end)
	stage.at(BANG, function()
		stage.shake(2.2)
	end)

	local function clear()
		for _, b in blades do
			b.part.Transparency = 0
		end
		for _, p in made do
			p.hide()
		end
		road.hide()
		jagu.hide()
		image.hide()
		licks.Enabled = false
		for _, e in burning do
			e.Enabled = false
		end
		flying(false)
		cube:PivotTo(CF(0, -3000, 0))
		if twin then
			twin:PivotTo(CF(0, -3000, 0))
		end
		key.Brightness, rim.Brightness = 0, 0
	end

	-- the upper levels of a cut thing slide down the cut; under the first line, whole
	local function slice(list, cf: CFrame, scale, above: number, way: Vector3, tau: number, turn: number)
		local s = if tau <= 0 then 0 else 1.5 * tau + 24 * tau * tau
		for _, c in list do
			if c.level >= above and s > 0 then
				c.piece.put(cf * CF(way * s) * CFrame.Angles(0, 0, rad(turn) * tau * tau), scale)
			else
				c.piece.put(cf, scale)
			end
		end
	end

	-- a building cut to dice: its pieces part, hang for a moment, and fall to dust
	local function dice(list, cf: CFrame, scale: number, tau: number)
		for i, c in list do
			local centre = c.piece.part and Meshes[c.key].Centre * scale
			local out = (centre * V3(1, 0, 1)).Unit
			local age = math.max(tau - 0.05 * (i % 5), 0)
			local gap = out * (4 * math.min(age * 6, 1) + 26 * age) + V3(0, 8 * age - 46 * age * age, 0)
			c.piece.put(
				cf * CF(centre + gap) * CFrame.Angles(age * (i % 3 - 1), age * 0.8, age * (i % 4 - 1.5)) * CF(-centre),
				scale
			)
		end
	end

	-- a storm of cuts: every blade shows for a few frames somewhere else
	local function storm(t: number, power: number, middle: Vector3, wide: Vector3)
		for i, b in blades do
			local beat = 0.1 + 0.012 * (i % 7)
			local cell = math.floor(t / beat + i * 0.37)
			local u = (t / beat + i * 0.37) % 1
			local r = Random.new(cell * 97 + i)
			if r:NextNumber() < power then
				local long = r:NextNumber(70, 190)
				local at = middle
					+ V3(r:NextNumber(-1, 1) * wide.X, r:NextNumber(-1, 1) * wide.Y, r:NextNumber(-1, 1) * wide.Z)
				b.part.Color = if i % 4 == 0 then rgb(255, 90, 80) else WHITE
				b.put(
					CF(at) * CFrame.Angles(0, r:NextNumber(-0.5, 0.5), r:NextNumber(-1.3, 1.3)),
					V3(long * math.min(u * 4, 1), 0.34 * (1 - u) + 0.04, 0.34 * (1 - u) + 0.04)
				)
			else
				b.hide()
			end
		end
	end

	local function cam(at: Vector3, to: Vector3, fov: number, roll: number?)
		stage.camera(at, to, fov, roll)
	end
	local function hold(
		t: number,
		from: number,
		to: number
	): number -- reduced motion: the camera stands in the middle of its move
		return if still then (from + to) / 2 else t
	end

	local LAMP, SHOP, TALL = CF(29, 0, 6), CF(38, 0, 14), CF(-50, 0, 36) * CFrame.Angles(0, rad(18), 0)
	local shots = {
		{ -- 1: the stroll
			from = STROLL,
			enter = function()
				ground()
				show(street, near, rubble, city, far)
				throw(0)
				key.Color, key.Range, rim.Color, rim.Range = AMBER, 60, rgb(255, 120, 60), 50
			end,
			step = function(t)
				local z = 6 - 2.3 * t
				jagu.walk(CF(0, 0, z), 2.3 * t)
				image.walk(CF(0, 0, z), 2.3 * t + 1.5)
				local on = (t + 0.2) % 1.1 < 0.6
				if on then
					signal.put(SIGNAL, 3.3)
				else
					signal.hide()
				end
				if
					(t > 1.25 and t < 1.31)
					or (t > 1.38 and t < 1.46)
					or (t > 2.7 and t < 2.76)
					or (t > 2.84 and t < 2.9)
				then
					tubes.hide()
				else
					tubes.put(TUBES, 1.1)
				end
				keyAt.put(CF(-9, 19, -36))
				key.Brightness = if on then 1 else 0.25
				rimAt.put(CF(9, 10, z - 8))
				rim.Brightness = 0.6
				local c = if still then 3.5 else t -- reduced motion: from over his shoulder, he walks into the picture
				cam(
					path({ { 0.4, V3(2.2, 0.9, 13) }, { 1.7, V3(2.3, 1, 9.4) }, { 4.2, V3(5.4, 9.6, 6.6) } }, c),
					path({ { 0.4, V3(-0.6, 2.2, -8) }, { 1.7, V3(-0.6, 2.4, -10) }, { 4.2, V3(-4, 7.6, -40) } }, c),
					48
				)
			end,
		},
		{ -- 2: two fingers
			from = FLICK,
			enter = function()
				ground()
				show(street, near, behind, farBehind)
				key.Color, key.Range, rim.Color, rim.Range = AMBER, 60, AMBER, 60
			end,
			step = function(t)
				local at = CF(0, 0, -6)
				jagu.stand(at, "FilmFlick", t - FLICK)
				image.stand(at, "FilmFlick", t - FLICK)
				local up = ramp(t, FLICK + 0.35, FLICK + 0.7)
				if up > 0 then
					two.put(jagu.bone("Hand_R") * CF(0, 1.1 * k, 0), k * up)
				end
				slice(lamp, LAMP, 2.9, 2, slope(28), t - LINES[1] - 0.12, -30)
				slice(shop, SHOP, 3.6, 2, slope(-15), t - LINES[2] - 0.14, 6)
				slice(tower, TALL, 4.8, 3, slope(-20), t - LINES[3] - 0.16, 7)
				local fall = math.max(t - LINES[1] - 0.12, 0)
				lampGlow.put(
					LAMP * CF(slope(28) * (1.5 * fall + 24 * fall * fall)) * CFrame.Angles(0, 0, rad(-30) * fall * fall),
					2.9
				)
				-- the machine goes dark, the board comes off its wall, the cables part and whip away
				local dead = t - LINES[2]
				local stood = CF(21, 0.4, -1)
					* CFrame.Angles(0, 0, rad(-9) * path({ { 0, 0 }, { 0.12, 1 }, { 0.3, 0.7 } }, dead))
				vend.put(stood, 1.05)
				if dead < 0 or (dead > 0.05 and dead < 0.09) then
					vendLight.put(stood, 1.05)
				else
					vendLight.hide()
				end
				local tip = ramp(t, FLICK + 2.62, FLICK + 3.08) ^ 2
				local bounce = 0.12 * math.max(math.sin(ramp(t, FLICK + 3.08, FLICK + 3.3) * math.pi), 0)
				local hung = CF(17, 9 - 8 * tip, 3 - 3 * tip)
					* CFrame.Angles(rad(-88) * (tip - bounce), 0, rad(7) * tip)
				board.put(hung, 0.8)
				if tip == 0 or (tip < 1 and t % 0.13 < 0.1) then
					boardLight.put(hung, 0.8)
				else
					boardLight.hide()
				end
				local snapped = t - LINES[3] - 0.11
				if snapped < 0 then
					wire.put(CF(-21, 0, -26), 1)
				else
					wire.hide()
					local swing = 0.5 * math.exp(-1.6 * snapped) * math.cos(snapped * 7)
					torn.put(CF(-21, 0, 64) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(swing, 0, swing * 0.4), 1)
				end
				keyAt.put(CF(19, 19, 2))
				key.Brightness = if fall > 0.25 then 0.2 else 0.9
				rimAt.put(CF(-14, 16, -20))
				rim.Brightness = 0.5
				for i, line in LINES do -- one line of light through each, then its hot rim
					local u = (t - line) / 0.16
					local cf, scale = ({ LAMP, SHOP, TALL })[i], ({ 2.9, 3.6, 4.8 })[i]
					local roll, high = ({ 28, -15, -20 })[i], ({ 4.6, 4, 6.6 })[i]
					if u >= 0 and u < 1 then
						blades[i].part.Color = WHITE
						blades[i].put(
							cf * CF(0, high * scale, -4 * scale) * CFrame.Angles(0, 0, rad(-roll)),
							V3(({ 30, 62, 92 })[i] * math.min(u * 3, 1), 0.34 * (1 - u), 0.2)
						)
					else
						blades[i].hide()
					end
					local hot = t - line
					if hot > 0.04 then
						edges[i].part.Color = LAMP_LIGHT:Lerp(rgb(90, 16, 8), ramp(hot, 0.2, 1))
						edges[i].put(cf, scale)
					else
						edges[i].hide()
					end
				end
				local closer = ramp(t, SNAP, LINES[1]) -- he has snapped and nothing happens: closer and closer, until the cut
				cam(V3(0, 4.2, -43 + 3.4 * closer), V3(0, 14.6, 0), 56 - 2 * closer)
			end,
		},
		{ -- 3: the sign
			from = SIGN,
			enter = function()
				key.Color, key.Range, rim.Color, rim.Range = rgb(255, 190, 150), 26, rgb(255, 20, 24), 30
			end,
			step = function(t)
				local s = t - SIGN
				jagu.stand(CF(0, 0, 0), "FilmSign", s)
				local hands = (jagu.bone("Hand_L").Position + jagu.bone("Hand_R").Position) / 2
				palms.put(CF(hands + V3(0, -0.15, -0.7) * k), 0.82 * k)
				keyAt.put(CF(-5 * k, 4.4 * k, -6 * k))
				key.Brightness = 0.35 + 0.35 * ramp(s, 1, 2.6)
				rimAt.put(CF(4 * k, 9 * k, 3 * k))
				rim.Brightness = 1.4
				local head = jagu.bone("Head").Position
				local c = hold(s, 0, 3)
				local open = ramp(s, 1.7, 2.4)
				rope.put(CF(0, 27, 30) * CFrame.Angles(0, 0, 0.02 * math.sin(s * 1.7)), 0.9)
				for i = 1, 2 do -- and in the dark behind him two far bigger pairs of eyes open with his
					local cf = CF((i * 2 - 3) * 33, 1.5, 50) * CFrame.Angles(0, rad((i * 2 - 3) * 14), 0)
					sideSkulls[i].put(cf, 1.05)
					sideLights[i].part.Color = rgb(20, 0, 2):Lerp(HOT, open * (0.85 + 0.15 * math.sin(s * 21)))
					sideLights[i].put(cf, 1.05)
				end
				for i, eye in eyes do
					local x = if i == 1 then -0.38 else 0.38
					eye(head + V3(x, 0.8, -1.15) * k, 1.1 * k, 0.55 * k, 0, open * 0.6)
				end
				cam(
					path(
						{ { 0, V3(0.5, 6.3, -7.4) * k }, { 3.2, V3(0, 7.5, -5.3) * k }, { 3.4, V3(0, 7.5, -5.3) * k } },
						c
					),
					path({ { 0, V3(0, 6.1, 0) * k }, { 1.4, V3(0, 6.9, 0) * k }, { 3.2, V3(0, 7.7, 0) * k } }, c),
					path({ { 0, 40 }, { 3.2, 34 } }, c)
				)
			end,
		},
		{ -- 4: the domain
			from = DOMAIN,
			enter = function()
				ground(true)
				causeway.put(CF(0, 0.2, 172), 1)
				show(domain)
				for i = 1, 2 do
					sideLights[i].part.Color = HOT
				end
				key.Color, key.Range, rim.Color, rim.Range = FIRE, 60, rgb(255, 40, 30), 60
			end,
			step = function(t)
				local rise = path({ { DOMAIN + 0.05, 0 }, { BREATH - 0.35, 1 }, { BREATH, 1 } }, t)
				local base = CF(0, -150 * (1 - rise), 226)
				shrine.put(base, 1)
				shrineLight.put(base, 1)
				local gate = base * CF(0, 9, -38)
				skull.put(gate, 1.3)
				skullLight.put(gate, 1.3)
				for i = 1, 2 do
					local cf = base * CF((i * 2 - 3) * 52, 6, -44)
					sideSkulls[i].put(cf, 0.72)
					sideLights[i].put(cf, 0.72)
				end
				for i, rib in ribs do
					local side = if i % 2 == 0 then 1 else -1
					local n = math.ceil(i / 2)
					local u = path({ { DOMAIN + 0.2 + 0.2 * n, 0 }, { DOMAIN + 1.3 + 0.2 * n, 1 } }, t)
					rib.put(
						CF(side * (34 + 5 * n), -56 * (1 - u), 172 - 40 * n)
							* CFrame.Angles(0, if side > 0 then math.pi else 0, 0),
						1
					)
				end
				for i, gate in gates do -- they shoot up out of the water, one behind the other
					local at = DOMAIN + 0.25 + 0.25 * i
					gate.put(
						CF(
							0,
							path({ { at - 0.24, -54 }, { at, 2.4 }, { at + 0.14, 0 }, { at + 0.3, 0 } }, t),
							40 * i - 8
						),
						0.92
					)
				end
				for _, l in lanterns do
					if t > l.lit then
						l.glow.put(l.at, 1.5 * (1 + 0.5 * math.max(1 - 6 * (t - l.lit), 0)))
					end
				end
				ripples.OffsetStudsV = t * 5
				jagu.stand(CF(0, 1.4, 4), "FilmSign", 3)
				two.hide()
				local after = t - STORM
				dice(office, CF(104, -4, 34) * CFrame.Angles(0, rad(-70), rad(6)), 5, after)
				dice(office2, CF(-112, -6, 12) * CFrame.Angles(0, rad(84), rad(-8)), 5.6, after - 0.15)
				dice(tower, CF(-96, -6, 104) * CFrame.Angles(0, rad(40), rad(5)), 5, after - 0.3)
				for i, b in bits do -- what flies out of them
					local age = after - 0.15 * (i - 1)
					if age > 0 then
						local at = ({ V3(104, 26, 34), V3(-112, 30, 12), V3(-96, 24, 104) })[i]
						b.put(
							CF(at + V3(0, 16 * age - 22 * age * age, 0))
								* CFrame.Angles(age * 0.5, i * 2 + age * 0.7, 0),
							1.2 + 2.2 * age
						)
					end
				end
				storm(t, if after < 0 then 0 else 0.35 + 0.6 * ramp(after, 0, 0.8), V3(0, 60, 90), V3(170, 62, 90))
				keyAt.put(CF(0, 12, 12))
				key.Brightness = 0.8
				rimAt.put(CF(0, 18, 172))
				rim.Brightness = 2 * rise
				if not still and t < BREATH - 0.2 and t > DOMAIN + 0.2 then
					stage.shake(0.22)
				end
				local c = hold(t, DOMAIN, DRAW)
				cam(
					path({
						{ DOMAIN, V3(0, 7.5, -17) },
						{ DOMAIN + 0.6, V3(0, 8.4, -22) },
						{ BREATH, V3(0, 46, -118) },
						{ DRAW, V3(0, 58, -140) },
					}, c),
					path({
						{ DOMAIN, V3(0, 9, 4) },
						{ DOMAIN + 0.6, V3(0, 10, 10) },
						{ BREATH, V3(0, 46, 150) },
						{ DRAW, V3(0, 50, 170) },
					}, c),
					path({ { DOMAIN, 50 }, { BREATH, 58 }, { DRAW, 58 } }, c)
				)
			end,
		},
		{ -- 5: the bow
			from = DRAW,
			enter = function()
				ground()
				show(rubble, ashes)
				key.Color, key.Range, rim.Color, rim.Range = FIRE, 34, EMBER, 40
			end,
			step = function(t)
				local s = t - DRAW
				jagu.stand(CF(0, 0, 0), "FilmDraw", s)
				bits[1].put(CF(-52, 20 - 0.7 * s, -16) * CFrame.Angles(0.06 * s, 0.09 * s, 0), 0.9) -- still in the air
				bits[2].put(CF(-84, 34 - 0.9 * s, 26) * CFrame.Angles(0, 2 - 0.07 * s, 0.05 * s), 1.3)
				local fist, pull = jagu.bone("Hand_L").Position, jagu.bone("Hand_R").Position
				local grip = fist + V3(0, 0, -0.55) * k
				local run = ramp(s, 0.1, 0.8)
				fuse.put(
					CF(
						jagu.bone("UpperArm_L").Position
							:Lerp(jagu.bone("Forearm_L").Position, math.min(run * 2, 1))
							:Lerp(fist, math.max(run * 2 - 1, 0))
					)
				)
				licks.Enabled = s > 0.1 and s < 3.3
				local open = path({ { 0.75, 0 }, { 1.35, 1 }, { 1.5, 1 } }, s)
				local size = 0.62 * k
				if open > 0.01 then
					local held = CF(grip) * CFrame.Angles(0, 0, 0.02 * math.sin(t * 9))
					bow.put(held, V3(size, size * open, size))
					bowFire.put(held, V3(1.5, open * (1 + 0.05 * math.sin(t * 27)), 1 + 0.14 * math.sin(t * 19)) * size)
				end
				for _, e in burning do
					e.Enabled = open > 0.3
				end
				local grow = path({ { 1.3, 0 }, { 2.3, 1 }, { 2.5, 1 } }, s)
				local gone = s >= 3.44
				local nock = if gone then grip + V3(0, 0, 2.4 * k) else pull + V3(0, 0, -0.35) * k
				for i, str in strings do
					if open > 0.4 then
						local tip = grip + V3(0, (i * 2 - 3) * 7.5 * size * open, 3.4 * size)
						local mid = (tip + nock) / 2
						str.put(CFrame.lookAt(mid, nock), V3(1, 1, (tip - nock).Magnitude))
					else
						str.hide()
					end
				end
				if grow > 0.01 then
					local long = (nock - grip).Magnitude + 2.6 * k
					local fly = if gone then 170 * (s - 3.44) else 0
					arrow.put(
						CFrame.lookAt(nock, if gone then nock - V3(0, 0, 1) else grip) * CF(0, 0, -long / 2 - fly),
						V3(0.13 * k, 0.17 * k, long / 21.4 * grow)
					)
					for i = 1, 3 do
						tail[i].Enabled = i == 3
					end
				end
				local heat = math.max(open * 0.5, grow)
				eyes[1](jagu.bone("Head").Position + V3(0.62, 0.8, -1.2) * k, 1.3 * k, 0.6 * k, 0, 0.75 * grow) -- the flame in his eye
				keyAt.put(CF(grip + V3(1.5, 0.4, 0.4) * k))
				key.Brightness = 1.5 * heat + 0.2 * heat * math.sin(t * 23)
				rimAt.put(CF(-3 * k, 11 * k, 5 * k))
				rim.Brightness = 0.8
				local c = hold(s, 0, 3.5)
				cam(
					path({
						{ 0, V3(13.2, 6.6, -3.2) * k },
						{ 3.3, V3(11.2, 7.1, -2.6) * k },
						{ 3.6, V3(11.2, 7.1, -2.6) * k },
					}, c),
					path({ { 0, V3(0, 6.9, -2.1) * k }, { 3.3, V3(0, 7.4, -1.9) * k } }, c),
					path({ { 0, 46 }, { 3.3, 42 } }, c)
				)
			end,
		},
		{ -- 6: the flight, one shot
			from = FLIGHT,
			enter = function()
				ground()
				show(street, near, rubble, city, far, farBehind)
				tubes.put(TUBES, 1.1)
				slice(tower, CF(TOWER_AT), TOWER_SIZE, 9, Vector3.zero, 0, 0) -- waits at the end of the road
				flying(true)
				key.Color, key.Range, rim.Color, rim.Range = FIRE, 60, AMBER, 60
			end,
			step = function(t)
				local z = flight(t)
				local at = V3(0, 12 + 1.2 * math.sin(t * 5), z)
				jagu.stand(CF(0, 0, 0), "FilmDraw", 3.5 + t - FLIGHT)
				shoot(CF(at) * CFrame.Angles(0, 0, 0.5 * math.sin(t * 6)), 1, t)
				throw(t)
				keyAt.put(CF(at + V3(0, 3, 4)))
				key.Brightness = 2
				rimAt.put(CF(at + V3(0, 6, 26)))
				rim.Brightness = 2
				for _, l in lamps do -- the wind throws the lamps over
					local lean = 0.9 * path({ { 0, 0 }, { 16, 1 }, { 40, 0.75 } }, l.at.Z - z)
					local cf = l.at * CFrame.Angles(rad(-46) * lean * l.side, 0, rad(30) * lean * -1)
					l.post.put(cf, 3)
					l.light.put(cf, 3)
				end
				for i = 1, if still then 0 else 14 do -- streaks of air
					local u = (t * 2.6 + i * 0.37) % 1
					local side = if i % 2 == 0 then 1 else -1
					blades[i].part.Color, blades[i].part.Transparency = rgb(170, 96, 64), 0.6
					blades[i].put(CF(side * (17 + 3 * (i % 5)), 5 + 4 * (i % 6), z - 90 + 150 * u), V3(0.07, 0.07, 22))
				end
				if still then
					cam(V3(24, 9, -110), V3(0, 13, -190), 60) -- it comes past early and flies away to the tower
					return
				end
				local c = t - FLIGHT
				cam(
					at
						+ path({
							{ -0.1, V3(15, 1, -13) },
							{ 0.7, V3(17, 1.5, -10) },
							{ 1.3, V3(17, 3, 9) },
							{ 1.9, V3(9, 5.5, 30) },
							{ 2.5, V3(5, 4.2, 22) },
							{ 3, V3(4, 4, 30) },
						}, c),
					at
						+ path(
							{ { 0, V3(0, 0, 4) }, { 0.8, V3(0, 0, 3) }, { 1.6, V3(0, 1, -10) }, { 3, V3(0, 5, -40) } },
							c
						),
					path({ { 0, 58 }, { 1.6, 70 }, { 3, 62 } }, c),
					path({ { 0, 0.05 }, { 1.2, -0.1 }, { 2.2, 0.04 }, { 3, 0 } }, c)
				)
			end,
		},
		{ -- 7: the tower
			from = TOWER,
			enter = function()
				ground()
				show(street, rubble, city, far)
				tubes.put(TUBES, 1.1)
				throw(0)
				key.Color, key.Range, rim.Color, rim.Range = FIRE, 60, FIRE, 60
			end,
			step = function(t)
				local at = CF(0, 0, 0)
				jagu.stand(at, "FilmWatch", 1.55 + (t - BANG))
				image.stand(at, "FilmWatch", 1.55 + (t - BANG))
				if t < ENTERS then
					local u = ramp(t, TOWER, ENTERS)
					shoot(CF(0, 20 + 60 * u, -200 + (TOWER_AT.Z + 260) * u), 1.6, t)
					flying(true)
				else
					arrow.hide()
					heart.hide()
					shell.hide()
					flying(false)
				end
				local blow = t - BURSTS
				local lit = ramp(t, GLOWS, BURSTS)
				for i, c in tower do
					local centre = Meshes[c.key].Centre * TOWER_SIZE
					local out = (V3(centre.X, 0, centre.Z).Unit + V3(0, 0.25 + 0.12 * c.level, 0))
						* (0.7 + 0.5 * ((i * 7) % 5) / 4)
					local age = math.max(blow - 0.03 * math.abs(c.level - 3), 0)
					local far = 150 * (1 - math.exp(-1.9 * age)) + 20 * age
					local pos = centre + out * far - V3(0, 46 * age * age, 0)
					c.piece.put(
						CF(TOWER_AT + pos)
							* CFrame.Angles(age * ((i % 3) - 1) * 1.4, age * 0.6, age * ((i % 4) - 1.5) * 1.1)
							* CF(-centre),
						TOWER_SIZE
					)
				end
				for i, b in bits do
					local age = blow - 0.04 * i
					if age > 0 then
						b.put(
							CF(TOWER_AT + V3((i - 2) * 40, 90 * i - 20 + 60 * age - 60 * age * age, 30))
								* CFrame.Angles(age * 0.6, i * 2, age * (i - 2)),
							2 + 7 * (1 - math.exp(-1.6 * age))
						)
					end
				end
				if blow > 0 then
					local wide = 1 - math.exp(-5 * blow)
					local from = TOWER_AT + V3(0, 118 + 26 * blow, 40)
					for i, b in blaze do
						local left = 1 - ramp(blow, 0.35 + 0.12 * i, 1.15)
						if left > 0 then
							b.put(
								CF(from) * CFrame.Angles(blow * 0.8, i * 1.9 + blow, blow * (i - 1.5)),
								(1.4 + (5.4 - 1.6 * i) * wide) * left
							)
						else
							b.hide()
						end
					end
					local close = V3(-9, 3.2, 38):Lerp(from, 0.27) -- too far off, a card is not drawn
					blast[1](close, 60 + 130 * wide, 56 + 116 * wide, 0, 0.95 * math.exp(-1.4 * blow))
					blast[2](close, 36 + 60 * wide, 33 + 54 * wide, 0, math.exp(-3 * blow))
				end
				local hit = math.max(t - BANG - 0.1, 0) -- the wave shoves a wreck across the road and cracks the tarmac at his feet
				local shoved = 1 - math.exp(-4 * hit)
				board.put(
					CF(16 + 12 * shoved, 0.6 + 3 * math.max(math.sin(math.min(hit * 5, math.pi)), 0), -14 + 12 * shoved)
						* CFrame.Angles(rad(-88), 0.6 + 2.4 * shoved, 0),
					0.8
				)
				keyAt.put(CF(0, 14, -30))
				key.Brightness = if blow > 0 then 3 * math.exp(-0.7 * blow) else 0.6 * lit
				rimAt.put(CF(14, 14, 10))
				rim.Brightness = 0.5
				sky(Film.Light[7], if blow > 0 then 0.8 * math.exp(-1.7 * blow) else 0.12 * lit)
				cam(V3(-9, 3.2, 38), V3(-1, 27, -80), 50)
			end,
		},
		{ -- 8: the die
			from = DIE,
			enter = function()
				ground()
				show(rubble, wreck, farBehind)
				key.Color, key.Range, rim.Color, rim.Range = FIRE, 40, rgb(255, 120, 70), 60
			end,
			step = function(t)
				local s = t - DIE
				local z = 12 + 2.6 * s
				jagu.walk(CF(15, 0, z) * CFrame.Angles(0, math.pi, 0), 2.6 * s)
				image.walk(CF(15, 0, z) * CFrame.Angles(0, math.pi, 0), 2.6 * s + 1.5)
				-- falls, bounces twice, rolls up to the lens
				local half = DIE_SIZE / 2
				local way = path({
					{ 0, V3(-3, 0, -2) },
					{ 0.72, V3(-2.2, 0, -8) },
					{ 1.17, V3(-1, 0, -13) },
					{ 1.75, V3(0, 0, -18) },
					{ 2, V3(0, 0, -18) },
				}, s)
				local high = if s < 0.72
					then 46 * (1 - (s / 0.72) ^ 2)
					elseif s < 1.17 then 5.4 * (1 - ((s - 0.945) / 0.225) ^ 2)
					elseif s < 1.45 then 1.5 * (1 - ((s - 1.31) / 0.14) ^ 2)
					else 0
				local left = 1 - path({ { 0, 0 }, { 1.45, 0.86 }, { 1.75, 1 }, { 2, 1 } }, s)
				local spin = CFrame.Angles(0, rad(38), 0) * CFrame.Angles(-math.pi * 3 * left, 0, math.pi * 1.5 * left)
				local lift = half * (1 + 0.42 * math.abs(math.sin(math.pi * 3 * left)))
				cube:PivotTo(stage.origin * CF(way + V3(0, high + lift, 0)) * spin)
				if twin then -- upside down in the wet road
					twin:PivotTo(stage.origin * CF(way - V3(0, high + lift, 0)) * CFrame.Angles(0, 0, math.pi) * spin)
				end
				if s > 0.72 then -- where it first came down the road is broken, and fire runs through the cracks from there
					local up = math.min((s - 0.72) * 9, 1)
					crater.put(CF(-1.6, -1.4 + 1.2 * up, -8), V3(0.9, 1.2 * up, 0.9))
					local run = path({ { 0.72, 0.1 }, { 1.4, 0.8 }, { 2.4, 1.15 }, { 2.6, 1.15 } }, s)
					cracks.put(CF(-1.6, 0.09, -10) * CFrame.Angles(0, 0.4, 0), V3(run, 1, run))
					cracks.part.Color = HOT:Lerp(LAMP_LIGHT, 0.5 + 0.5 * math.sin(t * 7))
				end
				local lit = ramp(t, Film.Land + 0.3, Film.Land + 0.45)
				local open = path({ { 0, 0 }, { 0.5, 1 }, { 0.7, 1 } }, t - Film.Land - 0.2)
				if open > 0.02 then
					local at = stage.origin:ToObjectSpace(cube:GetPivot())
					for i, v in veins do
						v[1].part.Color = HOT:Lerp(LAMP_LIGHT, 0.4 + 0.4 * math.sin(t * 5 + i))
						v[1].put(at * v[2], V3(0.098 * open, 0.4, 0.125 * open))
					end
				end
				keyAt.put(CF(BED + V3(-2, DIE_SIZE + 3, -4)))
				key.Brightness = 0.5 + 1.4 * lit + 0.25 * lit * math.sin(t * 19)
				rimAt.put(CF(0, 14, 44))
				rim.Brightness = 1.5
				local c = hold(s, 0, 5)
				cam(
					path({ { 0, V3(2.4, 1.5, -34) }, { 1.75, V3(2.4, 1.6, -33.4) }, { 5.2, V3(1.7, 2, -31.4) } }, c),
					path({ { 0, V3(0.4, 4.6, -10) }, { 1.75, V3(0.3, 2.4, -18) }, { 5.2, V3(0, 1.7, -18) } }, c),
					46
				)
			end,
		},
	}

	local current = nil
	return function(t: number)
		local n = 1
		while shots[n + 1] and t >= shots[n + 1].from do
			n += 1
		end
		if current ~= n then
			if current and shots[current].leave then
				shots[current].leave()
			end
			current = n
			clear()
			for _, cards in { eyes, blast } do
				for _, card in cards do
					card(Vector3.zero, 0, 0, 0, 0)
				end
			end
			sky(Film.Light[n])
			Kit.Grade(Film.Light[n])
			shots[n].enter()
		end
		particles(t)
		shots[n].step(t)
	end
end

return Film
