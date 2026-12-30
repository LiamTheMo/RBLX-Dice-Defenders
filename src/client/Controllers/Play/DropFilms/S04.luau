-- "The Oath": the drop film of S04 (storyboard: docs/DROP_CUTSCENES.md). A knight has knelt before an empty throne for a hundred years. A petal
-- wakes him, he draws his sword, the candles go out, and one cut takes the whole hall apart. Then he kneels to us and gives us the sword.
-- He stands in the middle of the stage and looks down -Z, where we come in; the hall (tools/dice_props/OAT.py) is measured in units of U studs.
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
local FLAME, FLAME2 = rgb(226, 120, 30), rgb(236, 158, 58) -- of Neon, which burns brighter than its colour
local MOON, CLOUDED = rgb(98, 132, 214), rgb(9, 11, 26)
local ROSE, OFF, RED, GOLD = rgb(168, 16, 40), rgb(14, 4, 8), rgb(255, 26, 34), rgb(255, 196, 92)
local PALE, PETALS, DUST = rgb(170, 194, 255), rgb(226, 24, 54), rgb(96, 104, 158)

local U = 0.78 -- the hall is built for a man of 12, he is 9 tall

local Film = {
	Total = 30.4,
	Scene = "FilmSceneS04",
	Score = "FilmScoreS04",
	Land = 27.5, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local HALL, PETAL, RISE, CANDLES, CUT, SHEATH, OATH, DIE = 0, 5, 8, 11.5, 14.8, 16.3, 21.1, 26.3
local LANDS, WAKES = PETAL + 1.3, PETAL + 1.95 -- the petal; his eyes
local DRAWN = RISE + 2.3
local LINE = CUT + 0.3 -- black, then the one red line
local CLICK, FALL = SHEATH + 1.7, SHEATH + 2.3 -- the sword is home; for half a second only the cuts glow
local LEAVES = OATH + 3.5 -- he turns to petals, from the feet up
local CROWN = Film.Land + 0.85
local DIE_SIZE = 4.6

local NIGHT = {
	Sky = rgb(4, 5, 16),
	Glow = rgb(16, 20, 52),
	Ambient = rgb(80, 80, 126),
	Fog = rgb(20, 24, 58),
	Density = 0.18,
	Contrast = 0.06,
	Bloom = 0.22,
}
local OPEN = { -- the roof is gone
	Sky = rgb(10, 16, 54),
	Glow = rgb(58, 84, 170),
	Ambient = rgb(158, 168, 226),
	Fog = rgb(52, 70, 140),
	Density = 0.07,
	Contrast = 0.06,
	Bloom = 0.24,
	Cloud = rgb(120, 140, 214),
	Moon = { 1, -100, 300, 300, rgb(244, 248, 255), rgb(150, 184, 255) },
}
local function light(base, more)
	local out = table.clone(base)
	for name, value in more do
		out[name] = value
	end
	return out
end
Film.Light = {
	NIGHT,
	light(NIGHT, { Ambient = rgb(108, 76, 66), Focus = 7.6, Sharp = 4, Blur = 0.75, Density = 0 }),
	NIGHT,
	NIGHT,
	{ Sky = BLACK, Glow = BLACK, Ambient = BLACK, Density = 0, Contrast = 0.1, Bloom = 0 },
	light(OPEN, { Ambient = rgb(74, 80, 138), Fog = rgb(16, 20, 50) }),
	OPEN,
	light(OPEN, { Focus = 21, Sharp = 7, Blur = 0.6, Density = 0 }),
}
local DARK = { Ambient = rgb(7, 7, 16), Fog = BLACK, Density = 0.2 }
local function between(a, b, u: number)
	return light(a, {
		Ambient = a.Ambient:Lerp(b.Ambient, u),
		Fog = a.Fog:Lerp(b.Fog, u),
		Density = a.Density + (b.Density - a.Density) * u,
	})
end

Film.Cast = { "W1B3" } -- the figures in it

function Film.Keys(): { string }
	local keys = {}
	for key in Meshes do
		if key:match("^Oat") then
			table.insert(keys, key)
		end
	end
	return keys
end

-- The way the upper part slides off a cut tilted by `roll` degrees (tools/dice_props/OAT.py).
local function slope(roll: number): Vector3
	return V3(-math.sign(roll) * math.cos(rad(roll)), -math.abs(math.sin(rad(roll))), 0)
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	stage.folder.Dark.Transparency = 1

	local sky = kit.sky({ { 0, 900, 180 }, { 0, -500, 0 }, { -900, 160, 90 }, { 900, 160, -90 } })
	local above = kit.block(V3(1900, 1, 1900), OPEN.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), BLACK)
	local under = kit.block(V3(1800, 1, 1800), rgb(3, 3, 9))
	local floor = kit.block(V3(1800, 0.4, 1800), rgb(9, 10, 24), nil, { Transparency = 0.34 })

	-- The set: rows of { piece, cf, scale }.
	local halls, highs, rays, ruins = {}, {}, {}, {} -- what stays, what is cut off, the shafts of moonlight, what lies about after it
	local function add(list, key: string, x: number, y: number, z: number, yaw: number, scale: number, props, seen)
		local at, turn, s = V3(x, y, z) * U, turned(0, rad(yaw), 0), scale * U
		local p = kit.piece(key, props)
		table.insert(list, { p, CF(at) * turn, s })
		if seen and not low then -- in the polished floor
			table.insert(list, { kit.piece(key, props), CF(at * V3(1, -1, 1)) * turn * turned(0, 0, math.pi), s })
		end
		return p
	end
	local function show(...)
		for _, list in { ... } do
			for _, s in list do
				s[1].put(s[2], s[3])
			end
		end
	end
	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end

	local cuts, panes, hot = {}, {}, {} -- what comes down; the glass; the hot rims
	local function cut(name, x, y, z, yaw, scale, c)
		c.cf, c.s = CF(V3(x, y, z) * U) * turned(0, rad(yaw), 0), scale * U
		c.high *= c.s
		c.far = math.sqrt(x * x + z * z) -- the cut runs outwards from him
		local falls, stays = "Top", "Low"
		if c.hangs then
			falls, stays = stays, falls
		end
		local rest = add(if c.hangs then highs else halls, name .. stays, x, y, z, yaw, scale, nil, true)
		local top = add(highs, name .. falls, x, y, z, yaw, scale, nil, true)
		c.tops = { top }
		c.way = slope(c.roll)
		if c.hangs then -- to the wall, not through the picture
			c.way *= V3(-math.sign(x), 1, 1)
			table.insert(cuts, { -- what it hung on is gone too
				cf = c.cf,
				s = c.s,
				high = 0,
				far = c.far + 40,
				way = Vector3.zero,
				turn = -14 * math.sign(x),
				tip = 12,
				tops = { rest },
			})
		end
		table.insert(cuts, c)
		table.insert(hot, { add({}, name .. "Edge", x, y, z, yaw, scale, lit(RED)), c })
		return c
	end
	local function pane(key, x, y, z, yaw, colour)
		table.insert(panes, { add(highs, key, x, y, z, yaw, 1, lit(colour), true), colour })
	end
	local groups = {} -- candles that go out together: { z, glow = { pieces }, at = { places } }
	local function burn(key, x, y, z, yaw, scale, high)
		local piece = add(if key == "OatLight" then highs else halls, key, x, y, z, yaw, scale, nil, true)
		local g = groups[z] or { z = z, glow = {}, at = {} }
		groups[z] = g
		local rows = {}
		add(rows, key .. "Glow", x, y, z, yaw, scale, lit(FLAME), true)
		table.insert(g.at, V3(x, y + high * scale, z) * U)
		for _, r in rows do
			table.insert(g.glow, r)
		end
		return piece
	end
	for side = -1, 1, 2 do
		for i = 0, 5 do
			local bay, post = -108 + 36 * i, -126 + 36 * i
			local close = math.abs(post) < 30 -- nothing comes down on him
			local inwards = if side > 0 then 0 else 180
			cut("OatPillar", side * 26, 0, post, if close then 180 - inwards else inwards, 1, {
				roll = 27,
				high = 17,
				turn = if close then 34 else 26,
				tip = 6 * (i % 3 - 1),
			})
			local wall = cut("OatWall", side * 50, 0, bay, 90 * side, 1, { roll = -13, high = 27, turn = -4, tip = 26 })
			wall.glass = V3(side * 47, 34, bay) * U
			pane("OatGlassLow", side * 50, 0, bay, 90 * side, MOON)
			pane("OatGlassTop", side * 50, 0, bay, 90 * side, MOON)
			pane("OatGlassRose", side * 50, 0, bay, 90 * side, ROSE)
			cut(
				"OatBanner",
				side * 20.6,
				50,
				post - 1,
				0,
				0.85,
				{ roll = 24, high = -21, turn = 34 * side, tip = -30, hangs = true }
			)
			add(halls, "OatStatue", side * 38, 0, bay, 90 * side, 1.5, nil, true)
			add(halls, "OatRoses", side * 26, 0, post, 70 * i + 90 * side, 1)
			if bay < 60 then
				add(halls, "OatSwords", side * 26.5, 0, bay, 60 * i * side, 1, nil, true)
			end
			local s0 = (50 - 6) * U -- a shaft of moonlight from every window
			local a, b = V3(side * s0, 36 * U, bay * U), V3(side * 8 * U, 0, (bay - 12) * U)
			local ray = kit.block(
				V3((a - b).Magnitude, 8, 8),
				MOON,
				NEON,
				{ Transparency = 0.985, Shape = Enum.PartType.Cylinder }
			)
			table.insert(rays, { ray, CFrame.lookAt((a + b) / 2, b) * turned(0, math.pi / 2, 0), 1 })
		end
		for z = -90, 36, 18 do
			burn("OatStand", side * (if z == 0 then 20 else 15), 0, z, 0, 0.82, 16.4)
			burn("OatCandles", side * 18.4, 0, z + 8, 40 * z, 0.8, 4)
		end
		burn("OatCandles", side * 10, 6, 53, 20, 0.8, 4) -- on the steps of the throne
		burn("OatCandles", side * 17, 3.6, 50, 200, 0.7, 4)
		add(halls, "OatSwords", side * 30, 0, 58, 40 * side, 1.2)
	end
	for i = 0, 5 do
		local post = -126 + 36 * i
		for _, half in { "A", "B" } do -- the ribs of the vault just drop
			local piece = add(highs, "OatVault" .. half, 0, 0, post, 0, 1)
			table.insert(cuts, {
				cf = CF(0, 0, post * U),
				s = U,
				high = 75 * U,
				far = math.abs(post) + 14,
				way = Vector3.zero,
				turn = if half == "A" then 22 else -22,
				tip = 8,
				tops = { piece },
				gone = if post == -18 then 1.2 else nil, -- that one hangs right over the camera
			})
		end
		add(halls, "OatRug", 0, 0, -108 + 36 * i, 0, 1)
		add(halls, "OatTiles", 0, 0, -108 + 36 * i, 0, 1)
	end
	cut("OatThrone", 0, 0, 64, 0, 1, { roll = 24, high = 21, turn = 40, tip = 6 })
	local wall = cut("OatEnd", 0, 0, 92, 0, 1, { roll = -19, high = 33, turn = -5, tip = 24 })
	wall.glass = V3(0, 47, 88) * U
	pane("OatMoonLow", 0, 0, 92, 0, MOON)
	pane("OatMoonTop", 0, 0, 92, 0, MOON)
	pane("OatMoonRose", 0, 0, 92, 0, ROSE)
	add(highs, "OatDoor", 0, 0, -128, 0, 1)
	add(halls, "OatSeal", 0, 0.1, 0, 0, 0.8)
	local bed = add(halls, "OatPetalBed", 0, 0.2, 0, 0, 1)
	for _, z in { -72, 36 } do
		table.insert(cuts, { -- the chandeliers come down with the roof
			cf = CF(V3(0, 44, z) * U),
			s = U,
			high = 0,
			far = math.abs(z),
			way = Vector3.zero,
			turn = 9,
			tip = 14,
			tops = { burn("OatLight", 0, 44, z, 0, 1, 5) },
		})
	end
	local roof = kit.block(V3(130, 1, 250) * U, rgb(3, 4, 10))
	do -- and the big one, down on him
		local a, b = V3(0, 47, 86) * U, V3(0, -2, -6) * U
		for i, r in { 20, 11 } do
			local ray = kit.block(
				V3((a - b).Magnitude, r, r),
				MOON,
				NEON,
				{ Transparency = 0.98 - 0.007 * i, Shape = Enum.PartType.Cylinder }
			)
			table.insert(rays, { ray, CFrame.lookAt((a + b) / 2, b) * turned(0, math.pi / 2, 0), 1 })
		end
	end
	-- after the cut
	for i, r in
		{
			{ -24, 34, 30 },
			{ 25, 40, 160 },
			{ -34, 4, 80 },
			{ 36, 10, 250 },
			{ 4, 76, 10 },
			{ -40, 60, 200 },
			{ 42, 66, 330 },
			{ 27, -26, 100 },
			{ -29, -30, 20 },
		}
	do
		add(ruins, "OatRubble", r[1], 0, r[2], r[3], 0.8 + 0.12 * (i % 3), nil, true)
	end
	for _, r in { { -13, 3, 40, 64, 86 }, { 20, 3.4, 66, -40, 94 }, { -40, 3, -12, 100, 88 } } do -- fallen pillars
		local p = kit.piece("OatPillarTop")
		table.insert(ruins, {
			p,
			CF(V3(r[1], r[2], r[3]) * U) * turned(0, rad(r[4]), 0) * turned(rad(r[5]), 0, 0) * CF(0, -36 * U, 0),
			U,
		})
	end
	local realm = add(ruins, "OatRealm", 60, -22, 330, 0, 0.66, { TextureID = "", Color = rgb(30, 38, 88) })
	add(ruins, "OatRealmGlow", 60, -22, 330, 0, 0.66, lit(rgb(214, 128, 46)))
	add(ruins, "OatRealm", -230, -26, 430, 0, 0.8, { TextureID = "", Color = rgb(46, 58, 122) })

	-- loose petals: whole clouds of them, sinking slowly
	local clouds = {}
	for i = 1, if low then 2 else 4 do
		clouds[i] = kit.piece("OatPetals")
	end
	local function drift(t: number, high: number, spread: number)
		for i, c in clouds do
			c.put(
				CF((i % 2 * 2 - 1) * spread, high + 5 * (i % 3) - 1.5 * t, -14 + 13 * i)
					* turned(0.05 * t, i * 1.7 + 0.12 * t, 0),
				0.8
			)
		end
	end

	-- him
	local knight = kit.actor("W1B3")
	local k = (knight.tall or 9.07) / 9.07
	local eyes, edge = kit.piece("OatEyes", lit(OFF)), kit.piece("OatEdge", lit(RED))
	local sheath = kit.piece("OatSheath")
	local petal = kit.piece("OatPetal")
	local glare, streak = kit.card("SoftGlow", RED), kit.card("SoftGlow", rgb(255, 90, 80))
	local function look(open: number, glow: number, wide: number?) -- his eyes: 0 dark .. 1 alight
		local head = knight.on("Head")
		eyes.part.Color = OFF:Lerp(RED, open)
		eyes.put(head, k)
		local at = head * (V3(0, 6.8, -1.15) * k)
		local w = (wide or 1) * k
		glare(at, 2.4 * w, 1.1 * w, 0, open * glow)
		streak(at, 5.5 * w, 0.2 * w, 0, open * glow)
	end
	local function sheathed(out: number) -- the scabbard on his blade; out = how far it still has to go
		sheath.put(knight.bone("Sword") * CF(0, out * k, 0), V3(0.6, 1, 0.58) * k)
	end

	-- light
	local lamps = {} -- of the candles
	for i = 1, 6 do
		local z = ({ 40, 4, -32 })[(i + 1) // 2]
		local lamp, put = kit.lamp(rgb(255, 150, 64), 34)
		lamps[i] = { lamp, put, V3((i % 2 * 2 - 1) * 15, 15, z) * U, z }
	end
	local key, keyAt = kit.lamp(rgb(255, 226, 204), 40)
	local rim, rimAt = kit.lamp(RED, 40)
	local function candlelight(t: number, power)
		for _, l in lamps do
			l[2](l[3])
			l[1].Brightness = power(l[4]) * (0.4 + 0.06 * math.sin(t * 9 + l[4]))
		end
		for _, g in groups do
			for i, r in g.glow do
				r[1].part.Color = FLAME:Lerp(FLAME2, 0.5 + 0.5 * math.sin(t * (8 + i % 3) + g.z + i))
			end
		end
	end
	local function always()
		return 1
	end
	local order = {}
	for z in groups do
		table.insert(order, z)
	end
	table.sort(order, function(a, b)
		return a > b
	end)
	local far = #order -- they go out from the throne to us
	for i, z in order do
		groups[z].out = if z < -44 then CANDLES else CANDLES + 0.4 + 2.1 * (i / far) ^ 0.8
	end

	-- particles, by the clock
	local rows = {
		{ LANDS + 0.02, "Halo", V3(0, 5, -2.6), Color = ROSE, Scale = 0.12 },
		{ DRAWN, "Spray", V3(1.5, 0.3, -1.5), Color = PALE, Scale = 0.5 },
		{ DRAWN, "Grit", V3(1.5, 0.3, -1.5), Color = DUST, Scale = 0.6 },
		{ RISE + 0.8, "Dust", V3(0, 0, 0), Color = DUST, Scale = 0.7, N = 0.5 },
		{ RISE + 0.9, "Petals", V3(0, 1, 2), Color = PETALS, Scale = 0.5, Wide = V3(16, 1, 10), N = 0.8 },
		{ LINE, "Sparks", V3(0, 6, -3), Color = RED, Scale = 1.4 },
		{ LINE + 0.03, "Petals", V3(0, 6, -4), Color = PETALS, Scale = 0.7, Wide = V3(30, 1, 2) },
		{ CLICK, "Halo", V3(0, 5, -2), Color = PALE, Scale = 0.4 },
		{ FALL, "Petals", V3(0, 1, 6), Color = PETALS, Scale = 1, Wide = V3(40, 1, 40), To = OATH, N = 0.7 },
		{ OATH, "Smoke", V3(0, -5, 44), Color = DUST, Wide = V3(110, 1, 40), Scale = 1.3, To = DIE, N = 0.7 },
		{ DIE, "Smoke", V3(0, -5, 44), Color = DUST, Wide = V3(110, 1, 40), Scale = 1.3, To = Film.Total, N = 0.7 },
		{ OATH + 1.95, "Dust", V3(0, 0, -5), Color = DUST, Scale = 0.6, N = 0.5 },
		{ OATH + 4.75, "Nova", V3(0, 3.8, -6.8), Color = GOLD, Scale = 0.22 },
		{ DIE, "Petals", V3(0, 9, -5), Color = PETALS, Scale = 0.6, Wide = V3(26, 6, 14), To = Film.Total, N = 0.5 },
		{ Film.Land, "Halo", V3(0, 4, -6), Color = GOLD, Scale = 0.5 },
		{ CROWN, "Strike", V3(0, 6.6, -6), Color = GOLD, Scale = 0.3 },
		{ CROWN, "Dome", V3(0, 7, -6), Color = GOLD, Scale = 0.35, N = 0.7 },
	}
	for _, r in { { HALL, PETAL }, { PETAL, RISE }, { RISE, CANDLES }, { DIE, Film.Total } } do -- dust in the moonlight
		table.insert(
			rows,
			{ r[1], "Embers", V3(0, 0, -10), Color = PALE, Wide = V3(34, 1, 90), Scale = 0.35, To = r[2], N = 0.8 }
		)
	end
	for z, g in groups do
		if z > -44 then
			for _, at in g.at do
				table.insert(rows, { g.out, "Smoke", at, Color = rgb(120, 126, 160), Scale = 0.22, N = 0.12 })
			end
		end
	end
	for _, c in cuts do
		c.from = FALL + math.min(c.far / 150, 1) * 0.55
		local at = (c.cf * CF(0, c.high, 0)).Position
		if c.roll and at.Z > -50 then
			if not c.hangs then
				table.insert(rows, { c.from, "Grit", at, Color = DUST, Scale = 1.4 })
				table.insert(rows, { c.from + 0.85, "Dust", at * V3(0.8, 0, 0.9), Color = DUST, Scale = 2, N = 0.8 })
			end
			if c.glass then
				table.insert(rows, { c.from + 0.05, "Sparks", c.glass, Color = PALE, Scale = 1.5 })
				table.insert(rows, { c.from + 0.05, "Grit", c.glass, Color = PALE, Scale = 1.8 })
			end
		end
	end
	local particles = Fx.Build(stage, rows)
	local debris = { kit.piece("OatChunks"), kit.piece("OatChunks"), kit.piece("OatChunks") }

	-- how he leaves
	local HERE = CF(0, 0, -5) -- where he kneels to us
	local slices = {}
	for i = 1, 8 do
		slices[i] = { kit.piece(`OatKnight{i}`), kit.piece(`OatPetalMan{i}`), LEAVES + 0.13 * i }
	end
	local blade = kit.piece("OatBlade")
	local bladeLight = kit.piece("OatBlade", lit(rgb(255, 214, 150)))

	-- the die
	local REST = V3(0, 1, -6)
	local heap, crown = kit.piece("OatPetalHeap"), kit.piece("OatCrown")
	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.71), UDim2.fromScale(0.8, 0.055), CROWN + 0.2)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.8), UDim2.fromScale(0.8, 0.12), CROWN + 0.5)
	stage.at(LINE, function()
		stage.flash(rgb(255, 40, 50), 0.5, 0.25)
	end)
	for i = 0, 3 do
		stage.at(FALL + 0.3 + 0.35 * i, function()
			stage.shake(1 - 0.18 * i)
		end)
	end
	stage.at(OATH + 1.95, function()
		stage.shake(0.2)
	end)

	-- one cut-off part, tau seconds after it began to slide
	local function fall(c, tau: number)
		local slid, drop, a = 1.1 * tau + 11 * tau * tau, 26 * math.max(tau - 0.5, 0) ^ 2, tau ^ 1.7
		local cf = CF(0, -drop * U, 0)
			* c.cf
			* CF(c.way * slid * U)
			* CF(0, c.high, 0)
			* turned(rad(c.tip) * a, if c.hangs then a * 0.9 else 0, rad(c.turn) * a)
			* CF(0, -c.high, 0)
		for _, p in c.tops do
			if c.gone and tau > c.gone then
				p.hide()
			else
				p.put(cf, c.s)
			end
		end
	end

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function hold(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local function ground()
		above.put(CF(0, 690, 0))
		below.put(CF(0, -640, 0))
		under.put(CF(0, -90, 0))
		floor.put(CF(0, -0.2, 0))
	end
	local function hall() -- as it has stood for a hundred years
		ground()
		show(halls, highs, rays)
		roof.put(CF(0, 93 * U, -20 * U))
		for _, p in panes do
			p[1].part.Color = p[2]
		end
		for _, g in groups do
			show(g.glow)
		end
	end
	local function ruin()
		ground()
		show(halls, ruins)
		bed.hide()
		for _, h in hot do
			if not h[2].hangs then
				h[1].part.Color = rgb(120, 22, 16)
				h[1].put(h[2].cf, h[2].s)
			end
		end
	end

	local held: CFrame? = nil
	local sheet = kit.block(V3(200, 120, 1), BLACK, NEON)
	local shots = {
		{ -- 1: the hall
			from = HALL,
			enter = hall,
			step = function(t)
				knight.stand(CF(0, 0, 0), "FilmKneel", 0.75 - 0.75 * math.cos(t * 1.5))
				look(0, 0)
				drift(t, 24, 9)
				candlelight(t, always)
				keyAt(V3(2, 11, -6))
				key.Brightness = 1.1
				rim.Color = PALE
				rimAt(V3(0, 10, 6))
				rim.Brightness = 1.1
				local c = hold(t, 0, PETAL)
				cam(
					path({ { -0.4, V3(0, 19, -118) }, { 5.3, V3(0, 5.2, -27) } }, c),
					path({ { -0.4, V3(0, 17, 0) }, { 5.3, V3(0, 7.6, 0) } }, c),
					path({ { 0, 50 }, { 5.3, 42 } }, c)
				)
			end,
		},
		{ -- 2: the petal
			from = PETAL,
			enter = hall,
			step = function(t)
				local s = t - PETAL
				knight.stand(CF(0, 0, 0), "FilmKneel", s)
				local wake = ramp(t, WAKES, WAKES + 0.5)
				look(wake * (0.9 + 0.1 * math.sin(t * 17)), 0.5 + 0.5 * math.max(1 - 2 * (t - WAKES), 0))
				local hand = knight.bone("Hand_L").Position + V3(-0.1, 0.5, -0.2) * k
				local left = 1 - ramp(t, PETAL, LANDS)
				petal.put(
					CF(path({
						{ -0.3, hand + V3(-1.8, 4.4, -1.6) },
						{ 0.35, hand + V3(0.7, 2.9, -1.2) },
						{ 0.85, hand + V3(-0.7, 1.3, -0.7) },
						{ 1.3, hand },
						{ 1.6, hand },
					}, s))
						* turned(1.6 * left * math.sin(s * 5), 0.6 + s * 1.4 * left, 1.2 * left * math.cos(s * 4)),
					0.72 * k
				)
				drift(s, 16, 12)
				candlelight(t, always)
				keyAt(V3(-5, 8.5, 3)) -- the moon on his shoulders
				key.Brightness = 1.1
				rim.Color = FLAME2:Lerp(RED, wake)
				rimAt(V3(3.5, 5, -6))
				rim.Brightness = 0.8
				local c = hold(s, 0, 3)
				cam(
					path({
						{ 0, V3(-3.2, 3.9, -9) * k },
						{ 1.4, V3(-2.7, 3.9, -8.4) * k },
						{ 3.2, V3(-1, 4.5, -8.2) * k },
					}, c),
					path(
						{ { 0, V3(-1, 4.1, -1.5) * k }, { 1.4, V3(-0.9, 4.1, -1.5) * k }, { 2.7, V3(0, 5.1, -1) * k } },
						c
					),
					38
				)
			end,
		},
		{ -- 3: he rises
			from = RISE,
			enter = hall,
			step = function(t)
				local s = t - RISE
				knight.stand(CF(0, 0, 0), "FilmRise", s)
				look(0.92 + 0.08 * math.sin(t * 13), 0.5)
				edge.part.Color = OFF:Lerp(RED, ramp(t, DRAWN, DRAWN + 0.7))
				if t > DRAWN then
					edge.put(knight.on("Sword"), k)
				end
				drift(s, 20, 10)
				candlelight(t, always)
				keyAt(V3(-5, 9, -8))
				key.Brightness = 1
				rim.Color = PALE
				rimAt(V3(2, 12, 5))
				rim.Brightness = 1.2
				local c = hold(s, 0, 3.5)
				cam(
					path({ { 0, V3(-3.4, 0.9, -15) }, { 3.6, V3(-1.8, 0.8, -18) } }, c),
					path({ { 0.2, V3(0, 5, 0) }, { 1.7, V3(0, 7.4, 0) }, { 3.6, V3(0, 7.6, 0) } }, c),
					path({ { 0, 46 }, { 3.6, 50 } }, c)
				)
			end,
		},
		{ -- 4: the candles
			from = CANDLES,
			enter = hall,
			step = function(t)
				local s = t - CANDLES
				knight.stand(CF(0, 0, 0), "FilmRise", 3.3 + 0.2 * math.sin(s * 2))
				local shut = ramp(t, CUT - 0.16, CUT - 0.04)
				local gone = ramp(s, 0.3, 2.5)
				look((0.92 + 0.08 * math.sin(t * 13)) * (1 - shut), 0.6 + 0.4 * gone, 1 + 1.3 * gone)
				edge.part.Color = RED:Lerp(OFF, shut)
				edge.put(knight.on("Sword"), k)
				for _, g in groups do
					if t >= g.out then
						for _, r in g.glow do
							r[1].hide()
						end
					end
				end
				candlelight(t, function(z)
					return 1 - ramp(z, 40 - 90 * gone, 60 - 90 * gone)
				end)
				for _, p in panes do -- a cloud goes over the moon
					p[1].part.Color = p[2]:Lerp(CLOUDED, gone ^ 0.7)
				end
				for _, r in rays do
					r[1].part.Transparency = 0.985 + 0.015 * gone
				end
				Kit.Grade(between(NIGHT, DARK, gone))
				drift(s, 16, 12)
				keyAt(V3(1, 13, -3))
				key.Brightness = 0.7 * (1 - gone)
				rim.Color = PALE:Lerp(RED, gone)
				rimAt(V3(0, 11, 5))
				rim.Brightness = 1.1 - 0.7 * gone
				cam(V3(0, 5.4, -29), V3(0, 8.6, 0), 50)
			end,
		},
		{ -- 5: the cut
			from = CUT,
			enter = function() end,
			step = function(t)
				local s = t - LINE
				if s < 0 then
					cam(V3(0, 5, -19), V3(0, 6, 0), 50)
					return
				end
				knight.stand(CF(0, 0, 3), "FilmCut", s)
				look(1, 1)
				edge.part.Color = RED
				edge.put(knight.on("Sword"), k)
				local fade = ramp(s, 0.55, 1.15)
				sheet.part.Color = rgb(196, 0, 12):Lerp(BLACK, fade)
				sheet.put(CF(0, 0, 40)) -- he is a black shape on it
				streak(V3(2, 6.1, -3), 90 * math.min(s / 0.09, 1), 2.6 * (1 - 0.8 * ramp(s, 0, 0.3)), 0, 1 - fade)
				glare(V3(0, 5, 12), 34, 20, 0, 0.55 * (1 - fade))
				key.Brightness, rim.Brightness = 0, 0
				cam(V3(0, 5, -19 - 0.6 * s), V3(0, 6, 0), 50)
			end,
		},
		{ -- 6: the sword goes home
			from = SHEATH,
			enter = function()
				hall()
				show(ruins)
				for _, r in ruins do
					if r[1] ~= realm and r[2].Position.Z < 200 then
						r[1].hide()
					end
				end
				for _, g in groups do
					for _, r in g.glow do
						r[1].hide()
					end
				end
				for _, r in rays do
					r[1].hide()
				end
				if not low then -- the floor shows only what stays
					for i = 2, #highs do
						if highs[i][2].UpVector.Y < 0 then
							highs[i][1].hide()
						end
					end
				end
			end,
			step = function(t)
				local s = t - SHEATH
				knight.stand(CF(0, 0, 0), "FilmSheath", s)
				look(0.9, 0.4 * (1 - ramp(t, FALL, FALL + 1)))
				local hands = (knight.bone("Hand_L").Position - knight.bone("Hand_R").Position)
				sheathed(math.max(hands:Dot(knight.bone("Sword").UpVector) / k - 0.52, 0))
				local flood = path({ { 0, 0 }, { 1.4, 1 }, { 1.6, 1 } }, t - FALL - 0.15)
				for i, p in panes do
					p[1].part.Color = CLOUDED:Lerp(p[2], 0.25 + 0.3 * ramp(t, CLICK, FALL))
					if t > FALL + 0.3 + 0.01 * (i % 9) then
						p[1].hide()
					end
				end
				for _, h in hot do -- all his cuts light up at once, from him outwards
					local since = t - CLICK - 0.12 - h[2].far / 600
					if since > 0 and not (h[2].hangs and t > h[2].from) then
						h[1].part.Color = rgb(255, 120, 90):Lerp(rgb(150, 26, 18), ramp(since, 0.1, 1.6))
						h[1].put(h[2].cf, h[2].s)
					else
						h[1].hide()
					end
				end
				for _, c in cuts do
					fall(c, math.max(t - c.from, 0))
				end
				if t > FALL + 0.1 then
					roof.hide()
				end
				for i, d in debris do
					local age = t - FALL - 0.25 * i
					if age > 0 then
						d.put(
							CF(V3(({ -30, 32, 4 })[i], 58 - 16 * age - 15 * age * age, ({ 44, 52, 76 })[i]) * U)
								* turned(age * 0.6, i * 2 + age, age * 0.4),
							0.5 + 0.35 * age
						)
					else
						d.hide()
					end
				end
				Kit.Grade(between(Film.Light[6], OPEN, flood))
				drift(s, 20, 12)
				keyAt(V3(-5, 14, -8))
				key.Brightness = 0.4 + 0.5 * flood
				rimAt(V3(0, 12, 9))
				rim.Color = RED:Lerp(PALE, flood)
				rim.Brightness = 0.7 + 0.5 * flood
				local c = hold(s, 0, 4.2)
				local a = path({ { -0.3, rad(-66) }, { 5.1, rad(20) } }, c) -- half a circle round him
				local r = path({ { 0, 12.5 }, { 1.7, 12 }, { 5, 16.5 } }, c)
				cam(
					V3(math.sin(a) * r, path({ { 0, 5.4 }, { 1.7, 5 }, { 5, 3.6 } }, c), -math.cos(a) * r),
					path({ { 0, V3(0, 5.6, 0) }, { 1.8, V3(0, 5.8, 0) }, { 5, V3(0, 9.4, 4) } }, c),
					path({ { 0, 46 }, { 1.8, 46 }, { 5, 58 } }, c)
				)
			end,
		},
		{ -- 7: the oath
			from = OATH,
			enter = ruin,
			step = function(t)
				local s = t - OATH
				local z = path({ { -0.5, 4.5 }, { 1.35, -5 }, { 1.7, -5 } }, s)
				local bow = ramp(s, 1.0, 1.5) -- out of the last step into the bow
				if t < LEAVES then
					knight.walk(CF(0, 0, z), 4.5 - z, "FilmOffer", s - 0.95, bow)
					look(0.9 * (1 - ramp(s, 1.6, 2.6)), 0.3)
					sheathed(0)
				else
					if held == nil then -- where the sword lies on his hands
						knight.stand(HERE, "FilmOffer", 4)
						held = knight.bone("Sword")
						look(0, 0)
						eyes.hide()
						knight.hide()
					end
					local lift = 0.7 * ramp(t, LEAVES + 1, LEAVES + 2)
					for i, p in slices do
						local age = t - p[3]
						if age < 0 then
							p[1].put(HERE, k)
						else
							p[1].hide()
							p[2].part.Transparency = ramp(age, 0.35, 1.3)
							p[2].put(
								HERE
									* CF(
										1.6 * age * age * (i % 2 * 2 - 1) + 1.2 * age,
										0.6 * age + 2.6 * age * age,
										1.8 * age * age
									)
									* turned(0, 0.5 * age, 0),
								k * (1 + 0.5 * age)
							)
						end
					end
					local glow = ramp(t, LEAVES + 1.1, LEAVES + 1.55)
					blade.put(HERE * CF(0, lift, 0), k)
					sheath.put(CF(0, lift, 0) * held, V3(0.6, 1, 0.58) * k)
					if glow > 0 and t < DIE - 0.12 then
						bladeLight.part.Transparency = 1 - glow
						bladeLight.put(HERE * CF(0, lift, 0) * CF(0, -0.02, 0), k * 1.004)
					end
				end
				drift(s, 22, 12)
				keyAt(V3(-4, 12, -13))
				key.Brightness = 0.8
				rim.Color = PALE
				rimAt(V3(0, 12, 6))
				rim.Brightness = 1
				local c = hold(s, 0, 5.2)
				cam(
					path({ { 0, V3(0.4, 6.4, -20) }, { 1.6, V3(0.6, 5.4, -18.5) }, { 5.4, V3(0, 4.6, -15.4) } }, c),
					path({ { 0, V3(0, 8, 2) }, { 1.9, V3(0, 6.4, -5) }, { 5.4, V3(0, 6.2, -5) } }, c),
					50
				)
			end,
		},
		{ -- 8: the die
			from = DIE,
			enter = function()
				ruin()
				heap.put(CF(0, 0, -6), 0.86)
			end,
			step = function(t)
				local s = t - DIE
				local down = path({ { -0.3, 5.5 }, { Film.Land - DIE, 0 }, { Film.Land - DIE + 0.3, 0 } }, s)
				local at = CF(REST + V3(0, DIE_SIZE / 2 + down, 0)) * turned(0, rad(34) - 0.5 * down, 0)
				cube:PivotTo(stage.origin * at)
				local fell =
					path({ { Film.Land - DIE - 0.5, 9 }, { CROWN - DIE - 0.12, 0.5 }, { CROWN - DIE, 0 }, { 9, 0 } }, s)
				local size = DIE_SIZE / 8.6
				if s > Film.Land - DIE - 0.5 then
					crown.put(
						at * CF(0, DIE_SIZE / 2 + fell - 0.12, 0) * turned(0.05 * fell, 0.35 * fell, 0.04 * fell),
						size
					)
				end
				for i, p in slices do -- the last of him comes down round it
					local a = i * 0.8 + 0.5 * s
					p[2].part.Transparency = 0
					p[2].put(
						CF(V3(4.5 * math.sin(a), 3.4 - 1.15 * s - 0.3 * i, -4 + 3 * math.cos(a)))
							* turned(0.4 * s, a, 0.3 * s),
						0.9
					)
				end
				drift(s, 12, 9)
				keyAt(V3(-4, 10, -13))
				key.Brightness = 0.8
				rim.Color = PALE
				rimAt(V3(2, 12, 3))
				rim.Brightness = 1.2
				local c = hold(s, 0, 4.1)
				cam(
					path({ { 0, V3(3.2, 3.4, -29) }, { 4.2, V3(2, 3.7, -26) } }, c),
					path({ { 0, V3(0, 6.4, -6) }, { 1.4, V3(0, 5, -6) }, { 4.2, V3(0, 4.6, -6) } }, c),
					42
				)
			end,
		},
	}
	local step = kit.shots(Film, sky, shots, particles)
	return function(t: number)
		if t < DIE then
			cube:PivotTo(CF(0, -3000, 0))
		end
		step(t)
	end
end

return Film
