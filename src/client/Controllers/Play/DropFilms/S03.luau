-- "The Kneeling Army": the drop film of S03 (storyboard: docs/DROP_CUTSCENES.md; pictures: Assets/Models/Enemies/_v2/_heroes/Jino_film.png).
-- A battlefield long after the battle. He strolls over it with his hands in his pockets, and his shadow opens its eyes. Out of the mist comes an iron giant
-- with antlers and lifts its mace. The blow falls, but he already stands behind it: two lines of light, and the giant comes apart. He holds his hand over the
-- field and pulls. Up to the horizon they rise, helmet after helmet. The giant stands among them, goes on one knee before him, and then all of them kneel.
-- In the end the die hangs over his open hand, and he nearly smiles.
-- He looks to -Z; most shots stand there and look at him, so the right of the picture is -X. Set: tools/dice_props/KNL.py, tools/film/shades.py.
local Effects = script.Parent.Parent.Parent.Effects
local Quality = require(Effects.Dice.Quality)
local Fx = require(script.Parent.Parent.RaidDropFx)
local Kit = require(script.Parent.Kit)
local Meshes = require(script.Parent.Meshes)

local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rgb, turned = Color3.fromRGB, CFrame.Angles
local ramp, path = Kit.ramp, Kit.path
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local VIOLET, PALE, MIST = rgb(158, 92, 255), rgb(222, 204, 255), rgb(92, 108, 160)
local HOT = rgb(98, 50, 200) -- what burns violet: neon shows a colour much brighter than it is
local MOON, RING = rgb(222, 232, 255), rgb(130, 160, 230)

local Film = {
	Total = 43.4,
	Scene = "FilmSceneS03",
	Score = "FilmScoreS03",
	Land = 39, -- the die hangs over his hand: a tap before that jumps here
}

-- The shots, by the second they begin.
local STROLL, BOOTS, GIANT, CUT, HAND, ARMY, KNEEL, GIFT = 0, 5.8, 10, 14.9, 19.8, 24.4, 29.6, 35.8
local OPENS = BOOTS + 1.9 -- the eyes of his shadow
local STOPS = GIANT + 2
local FIRST, SECOND = CUT + 0.55, CUT + 0.8 -- the two lines
local FALLS = CUT + 3.1
local PULLS = HAND + 3
local COMES = ARMY + 0.15
local KNEE = KNEEL + 1.85 -- the giant's knee is on the ground
local ALL = KNEE + 0.55 -- and theirs

local K, GK = 1.266, 4.5 -- he is 14 high, the giant 51 when it stands before him
local CK, NK = 3.8, 2.9 -- its size when it is cut, and when it kneels
local DIE_SIZE = 2.7

local function light(base, more)
	local out = table.clone(base)
	for name, value in more do
		out[name] = if value == false then nil else value
	end
	return out
end

local NIGHT = {
	Sky = rgb(9, 13, 34),
	Glow = rgb(66, 88, 146),
	Ambient = rgb(112, 118, 160),
	Fog = rgb(50, 66, 112),
	Density = 0.12,
	Contrast = 0.04,
	Saturation = 0,
	Bloom = 0.5,
	Cloud = rgb(58, 76, 126),
	Thin = 0.3,
}
local LIGHT = {
	stroll = light(NIGHT, { Moon = { 1, 190, 392, 190, MOON, RING }, Density = 0.16 }),
	boots = light(NIGHT, {
		Sky = rgb(10, 13, 32),
		Glow = rgb(46, 58, 104),
		Ambient = rgb(140, 140, 184),
		Density = 0.03,
		Focus = 15,
		Sharp = 9,
		Blur = 0.4,
		Cloud = false,
	}),
	giant = light(NIGHT, { Glow = rgb(80, 102, 160), Density = 0.17, Fog = rgb(62, 80, 130) }),
	cut = light(NIGHT, { Glow = rgb(76, 98, 154), Density = 0.1, Fog = rgb(58, 74, 122) }),
	hand = light(NIGHT, { Glow = rgb(48, 58, 108), Density = 0.05, Focus = 13, Sharp = 6, Blur = 0.35 }),
	army = light(NIGHT, {
		Sky = rgb(14, 9, 36),
		Glow = rgb(92, 58, 170),
		Ambient = rgb(104, 92, 150),
		Fog = rgb(70, 42, 134),
		Density = 0.2,
		Cloud = rgb(70, 46, 130),
	}),
	kneel = light(NIGHT, { Glow = rgb(78, 96, 158), Ambient = rgb(108, 112, 158), Density = 0.1 }),
	gift = light(NIGHT, { Glow = rgb(44, 42, 96), Ambient = rgb(120, 114, 158), Density = 0.04, Cloud = false }),
}
Film.Light = { LIGHT.stroll, LIGHT.boots, LIGHT.giant, LIGHT.cut, LIGHT.hand, LIGHT.army, LIGHT.kneel, LIGHT.gift }

Film.Cast = { "RB18", "RB20", "RB21", "RB22" } -- the figures in it

function Film.Keys(): { string }
	local keys = {}
	for key in Meshes do
		if key:match("^Knl") then
			table.insert(keys, key)
		end
	end
	return keys
end

local function rise(u: number): number -- up fast, and settles
	return 1 - (1 - u) ^ 3
end

local function ease(u: number): number
	return u * u * (3 - 2 * u)
end

local function noise(i: number, salt: number): number -- 0..1, the same every time
	return (math.sin(i * 12.99 + salt * 78.23) * 43758.55) % 1
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	stage.folder.Dark.Transparency = 1

	local sky = kit.sky({ { 0, 900, 180 }, { 0, -900, 0 }, { -900, 0, 90 }, { 900, 0, -90 } })
	local above = kit.block(V3(1900, 1, 1900), NIGHT.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), rgb(4, 5, 14))
	local floor = kit.block(V3(1800, 0.4, 1800), rgb(14, 18, 40))
	local function world(now, clear: number, ground: Color3?) -- clear = how far one sees the sky in the wet ground
		above.part.Color = now.Sky
		above.put(CF(0, 690, 0))
		below.put(CF(0, -640, 0))
		floor.put(CF(0, -0.2, 0))
		floor.part.Transparency = clear
		floor.part.Color = ground or rgb(14, 18, 40)
	end
	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end

	-- the field
	local helm, ridge = kit.piece("KnlHelm"), kit.piece("KnlRidge")
	local flags = { kit.piece("KnlFlags"), kit.piece("KnlFlagsB") }
	local banners, spears = {}, {}
	for i = 1, 4 do
		banners[i], spears[i] = kit.piece("KnlBanner"), kit.piece("KnlSpearStuck")
	end
	local rubble = { kit.piece("KnlRubble"), kit.piece("KnlRubbleB"), kit.piece("KnlRubble") }
	local ground = kit.piece("KnlGround")
	local gleams = { kit.piece("KnlGleam", lit(rgb(58, 70, 126))), kit.piece("KnlGleam", lit(rgb(84, 56, 150))) }

	-- where drops still fall into the puddles
	local rings = {}
	for i = 1, if low then 4 else 9 do
		rings[i] = kit.disc("Ripple", 1, rgb(120, 140, 210))
	end
	local function wet(t: number, middle: Vector3, wide: number, deep: number)
		if still then
			return
		end
		for i, ring in rings do
			local life = 1.4 + 0.6 * noise(i, 9)
			local n = math.floor(t / life + noise(i, 8))
			local u = (t / life + noise(i, 8)) % 1
			ring.put(
				CF(middle + V3((noise(i + 31 * n, 1) - 0.5) * wide, 0.06, (noise(i + 31 * n, 2) - 0.5) * deep))
					* turned(math.pi / 2, 0, 0),
				(1.5 + 3 * noise(i, 3)) * (0.2 + 0.8 * u),
				0.3 * (1 - u)
			)
		end
	end

	-- him, the giant and the army
	local jino, image = kit.actor("RB18", K), kit.actor("RB18", K)
	image.mirror(true)
	local giant, kneeler = kit.actor("RB22", GK), kit.actor("RB22", NK)
	local spearA, spearB, guard = kit.actor("RB20", K), kit.actor("RB20", K), kit.actor("RB21", K)
	for _, part in (if giant.model then giant.model:GetDescendants() else {}) do
		if part:IsA("BasePart") and part.Material == NEON then
			part.Transparency = 1 -- while it lives nothing burns on it
		end
	end
	local stare = kit.piece("KnlGiantEyes", lit(rgb(210, 26, 16)))
	local apart = {}
	for i, name in { "KnlGiantLow", "KnlGiantMid", "KnlGiantTop" } do
		apart[i] = { kit.piece(name), kit.piece(name .. "Cut", lit(HOT)) }
	end
	local topEyes = kit.piece("KnlGiantTopEyes", lit(rgb(210, 26, 16)))

	-- the soldiers of the rows: standing, going down, on one knee
	local soldiers = {}
	for i = 1, 24 do
		local kind = if i % 3 == 0 then "KnlGuard" else "KnlSpear"
		local s = {}
		for k, pose in { "Stand", "Half", "Knee" } do
			s[k] = { kit.piece(kind .. pose), kit.piece(kind .. pose .. "Glow", lit(rgb(84, 42, 180))) }
		end
		soldiers[i] = s
	end
	local function soldier(i: number, cf: CFrame, pose: number)
		for k, pair in soldiers[i] do
			for _, piece in pair do
				if k == pose then
					piece.put(cf, K)
				else
					piece.hide()
				end
			end
		end
	end
	local crowds = {}
	for r, n in if low then { 3, 4, 5 } else { 3, 4, 5, 6, 7 } do -- n of them side by side in row r
		for c = 1, n do
			local kind = if (r + c) % 2 == 0 then "KnlCrowd" else "KnlCrowdB"
			table.insert(crowds, {
				kit.piece(kind),
				kit.piece(kind .. "Glow", lit(rgb(90, 46, 186))),
				at = V3((c - (n + 1) / 2) * 58, 0, 34 + 32 * r),
				row = r,
			})
		end
	end

	-- his shadow, the lines, the splinters
	local shadow = kit.piece("KnlShadow", { Transparency = 0.12, TextureID = "", Color = rgb(4, 3, 10) })
	local shadowEyes = kit.piece("KnlShadowEyes", lit(rgb(104, 54, 210)))
	local lines = {
		{ kit.piece("KnlCut", lit(rgb(196, 160, 255))), FIRST, 5.55, -1 },
		{ kit.piece("KnlCut", lit(rgb(196, 160, 255))), SECOND, 6.75, 1 },
	}
	local shards = {}
	for i = 1, if low then 8 else 20 do
		shards[i] = kit.piece(({ "KnlPlateA", "KnlPlateB", "KnlPlateC" })[i % 3 + 1])
	end

	-- light
	local glowA, glowB = kit.card("SoftGlow", VIOLET), kit.card("SoftGlow", VIOLET)
	local haze, veil = kit.card("SoftGlow", rgb(120, 146, 220)), kit.card("SoftGlow", rgb(88, 110, 172))
	local shafts = {}
	for i = 1, 3 do
		shafts[i] = kit.block(V3(1, 1, 1), rgb(120, 146, 214), NEON, { Transparency = 0.94 })
	end
	local smoke = { kit.stream(if low then 16 else 34), kit.stream(if low then 16 else 34) }
	for _, ribbon in smoke do
		ribbon.paint(rgb(110, 60, 200))
	end
	local key, keyAt = kit.lamp(VIOLET, 40)
	local back, backAt = kit.lamp(rgb(170, 190, 255), 46)
	local near, nearAt = kit.lamp(rgb(150, 150, 255), 14) -- what is close to the lens

	local particles = Fx.Build(stage, {
		{ STROLL, "Steam", V3(0, 0.6, 10), Color = MIST, Wide = V3(110, 0.4, 40), Scale = 2, To = BOOTS, N = 1.6 },
		{ STROLL, "Ash", V3(0, 34, -10), Color = MIST, Wide = V3(80, 2, 50), Scale = 0.3, To = BOOTS, N = 0.6 },
		-- his shadow

		{ OPENS, "Embers", V3(6, 0.3, 2), Color = VIOLET, Wide = V3(7, 0.2, 3), Scale = 0.12, To = GIANT, N = 0.7 },
		-- the giant

		{ GIANT, "Steam", V3(10, 0.6, -20), Color = MIST, Wide = V3(110, 0.4, 20), Scale = 3, To = CUT, N = 2.4 },
		{ GIANT, "Steam", V3(0, 0.6, 8), Color = MIST, Wide = V3(60, 0.4, 10), Scale = 1.4, To = CUT, N = 1.2 },
		{ GIANT + 4.1, "Dust", V3(6, 0.6, -30), Color = MIST, Scale = 2.4, N = 1 },
		-- the cut

		{ CUT, "Dust", V3(-26, 0.6, 14), Color = MIST, Scale = 2.4, N = 1.2 },
		{ CUT, "Steam", V3(-6, 0.6, 14), Color = MIST, Wide = V3(100, 0.4, 14), Scale = 2.6, To = HAND, N = 2 },
		{ FIRST, "Sparks", V3(-8, 21, 8), Color = VIOLET, Scale = 1, N = 0.8 },
		{ SECOND, "Sparks", V3(-10, 26, 8), Color = VIOLET, Scale = 1.2, N = 1 },
		{
			SECOND + 0.2,
			"Embers",
			V3(-10, 23, 8),
			Color = VIOLET,
			Wide = V3(24, 8, 4),
			Scale = 0.7,
			To = HAND,
			N = 1.4,
		},
		{
			FALLS,
			"Smoke",
			V3(-10, 24, 18),
			Color = rgb(74, 58, 136),
			Wide = V3(22, 26, 8),
			Scale = 3,
			To = HAND,
			N = 0.9,
		},
		-- his hand

		{ HAND + 1, "Embers", V3(1, 4, -3), Color = VIOLET, Wide = V3(9, 1, 5), Scale = 0.16, To = ARMY, N = 1.2 },
		{ PULLS, "Fountain", V3(1.6, 3, -3), Color = VIOLET, Scale = 0.2, N = 0.8 },
		-- they come

		{
			COMES,
			"Flames",
			V3(0, 0, -2),
			Color = rgb(96, 48, 220),
			Wide = V3(50, 0.4, 14),
			Scale = 0.6,
			To = KNEEL,
			N = 1.4,
		},
		{ COMES, "Embers", V3(0, 4, 10), Color = VIOLET, Wide = V3(90, 2, 60), Scale = 0.5, To = KNEEL, N = 2 },
		{ COMES, "Dust", V3(0, 0.6, 0), Color = rgb(70, 44, 130), Scale = 2, N = 1.2 },
		{
			COMES,
			"Steam",
			V3(0, 0.6, 40),
			Color = rgb(90, 60, 170),
			Wide = V3(160, 0.4, 40),
			Scale = 3,
			To = KNEEL,
			N = 1.6,
		},
		-- they kneel

		{ KNEEL, "Steam", V3(0, 0.6, 16), Color = MIST, Wide = V3(110, 0.4, 20), Scale = 2, To = GIFT, N = 1.6 },
		{ KNEE, "Dust", V3(-14, 0.6, 2), Color = rgb(50, 58, 104), Scale = 1.8, N = 1.4 },
		{ KNEE, "Grit", V3(-14, 0.6, 0), Color = rgb(60, 62, 120), Scale = 1, N = 0.8 },
		{ ALL, "Dust", V3(22, 0.6, 4), Color = rgb(50, 58, 104), Wide = V3(20, 0.4, 30), Scale = 1, N = 0.8 },
		{ ALL, "Dust", V3(-30, 0.6, 4), Color = rgb(50, 58, 104), Wide = V3(16, 0.4, 30), Scale = 1, N = 0.8 },
		{ ALL, "Embers", V3(0, 3, 8), Color = VIOLET, Wide = V3(80, 2, 40), Scale = 0.36, To = GIFT, N = 1.4 },
		-- the gift

		{ GIFT, "Embers", V3(3, 5, -2), Color = VIOLET, Wide = V3(12, 2, 6), Scale = 0.16, To = Film.Total, N = 0.9 },
		{ GIFT + 1.4, "Inward", V3(3.9, 12.6, -3), Color = VIOLET, Scale = 0.2, To = Film.Land, N = 0.8 },
		{ Film.Land, "Nova", V3(3.9, 12.6, -3), Color = VIOLET, Scale = 0.18 },
	})

	-- the die
	local cube = stage.die(die.Id, DIE_SIZE, die.Light).model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), Film.Land + 0.5)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), Film.Land + 0.8)
	local function hit(at: number, shake: number, flash: number?, colour: Color3?)
		stage.at(at, function()
			if flash then
				stage.flash(colour or PALE, flash, 0.3)
			end
			stage.shake(shake)
		end)
	end
	hit(OPENS, 0.12)
	hit(GIANT + 1, 0.5)
	hit(GIANT + 2.2, 0.35)
	hit(CUT - 0.06, 0.9, 0.7, PALE)
	hit(FIRST, 0.25, 0.25, VIOLET)
	hit(SECOND, 0.35, 0.35, VIOLET)
	hit(FALLS + 0.9, 0.8)
	hit(PULLS, 0.3)
	for i = 0, 4 do
		hit(COMES + 0.5 * i, 0.5)
	end
	hit(KNEE, 0.9)
	hit(ALL + 0.35, 0.6)
	hit(GIFT - 0.1, 0, 0.6, rgb(20, 14, 40))
	hit(Film.Land, 0.12, 0.2, VIOLET)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function slow(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local PACE = 3.8 -- studs a second at a stroll

	local BROKEN = CF(-11, 0, 22) * turned(0, rad(125), 0) -- the giant, seen from behind
	local ROW = {} -- the kneeling rows: left and right of the lane
	for i = 1, 24 do
		local side = if i % 2 == 0 then 1 else -1
		local n = (i - 1) // 2
		local r, c = n // 3, n % 3
		local x = side * ((if side > 0 then 21 else 33) + 8 * c + 1.5 * (r % 2) - (if r == 0 then 0 else 1.5))
		ROW[i] = {
			cf = CF(x, 0, -5 + 12 * r + 3 * noise(i, 1)) * turned(0, side * rad(74 + 22 * noise(i, 2)), 0),
			wait = 0.05 * c + 0.09 * r + 0.16 * noise(i, 3),
		}
	end

	local film = {
		{ -- the field after the battle
			from = STROLL,
			enter = function()
				world(LIGHT.stroll, 0.35)
				ridge.put(CF(0, -1, 210), V3(1.6, 1, 1))
				flags[1].put(CF(6, 0, 92))
				flags[2].put(CF(-20, 0, 140), 1.15)
				helm.put(CF(18, -1.4, -26) * turned(0, rad(24), 0) * turned(rad(-9), 0, rad(10)), 0.84)
				banners[1].put(CF(-24, -1, -14) * turned(0, rad(12), rad(-9)), 0.66)
				banners[2].put(CF(33, 0, 40) * turned(0, rad(-16), rad(7)), 0.62)
				spears[1].put(CF(24, 0, 10) * turned(0, 0, rad(-9)), 0.8)
				spears[2].put(CF(-27, 0, 26) * turned(rad(6), 0, rad(12)), 0.8)
				spears[3].put(CF(-13, 0, 40) * turned(0, 0, rad(-6)), 0.8)
				rubble[1].put(CF(-22, -0.6, -16) * turned(0, rad(20), 0), 0.8)
				rubble[2].put(CF(27, -0.6, -6) * turned(0, rad(-14), 0), 0.8)
				rubble[3].put(CF(18, -0.6, 44), 1)
				gleams[1].put(CF(0, 0.02, -8), 1)
				gleams[2].put(CF(0, 0.03, -24) * turned(0, 2.2, 0), V3(0.3, 1, 0.4))
			end,
			step = function(t)
				local z = 18 - PACE * t
				jino.walk(CF(0, 0, z), PACE * t)
				image.walk(CF(0, 0, z), PACE * t)
				haze(V3(0, 12, 150), 260, 70, 0, 0.3)
				glowA(V3(0, 3, z + 1), 12, 7, 0, 0.2)
				key.Color = VIOLET
				keyAt(V3(0, 2.4, z - 4))
				key.Brightness = 0.35
				backAt(V3(-7, 17, z + 6))
				back.Brightness = 0.7
				near.Range = 34
				nearAt(V3(3, 15, -42))
				near.Brightness = 1
				wet(t, V3(0, 0, -30), 40, 26)
				local c = slow(t, 2.6, 5.8)
				cam(
					path({ { -0.3, V3(1.6, 4.2, -66) }, { 6, V3(-0.6, 3.6, -52) } }, c),
					path({ { -0.3, V3(-1, 15, 0) }, { 6, V3(-0.6, 12.4, 0) } }, c),
					path({ { 0, 46 }, { 5.8, 44 } }, c)
				)
			end,
		},
		{ -- his shadow looks up
			from = BOOTS,
			enter = function()
				world(LIGHT.boots, 0, rgb(24, 28, 56))
				rubble[1].put(CF(22, -0.6, 46), 1)
				flags[1].put(CF(10, 0, 90))
				ground.put(CF(0, 0.05, 0))
				gleams[1].put(CF(4, 0.06, 2) * turned(0, 0.3, 0), V3(0.6, 1, 0.6))
				gleams[2].put(CF(-4, 0.07, -4) * turned(0, 1.7, 0), V3(0.3, 1, 0.3))
			end,
			step = function(t)
				local s = t - BOOTS
				local z = 9 - PACE * s
				local x = -2.6
				jino.walk(CF(x, 0, z), 22 + PACE * s)
				shadow.put(CF(x + 0.4, 0.12, z + 0.4) * turned(0, rad(-101), 0), V3(0.86, 1, 0.42))
				local open = rise(ramp(t, OPENS, OPENS + 0.3)) * (if s % 1.9 < 0.1 and t > OPENS + 1 then 0.1 else 1)
				if open > 0.02 then
					shadowEyes.put(
						CF(x + 10.4, 0.34, z + 2) * turned(rad(-24), 0, 0) * turned(0, math.pi, 0),
						V3(0.56, 1, 1.15 * open)
					)
				else
					shadowEyes.hide()
				end
				glowA(V3(x + 10.2, 0.8, z + 2), 7 * open, 3 * open, 0, 0.35 * open)
				glowB(V3(x, 5, z + 1.4), 9, 7, 0, 0.22)
				key.Color = VIOLET
				keyAt(V3(x + 1.5, 2.6, z - 3.4))
				key.Brightness = 0.5
				backAt(V3(x - 6, 7, z - 5))
				back.Brightness = 0.8
				near.Range = 26
				nearAt(V3(6, 7, z - 2))
				near.Brightness = 0.9
				local c = slow(s, 2, 4.2)
				cam(
					path({ { -0.3, V3(2.2, 3.2, -13) }, { 4.5, V3(3, 5, -13.6) } }, c) + V3(0, 0, z),
					path({ { -0.3, V3(1.3, 2.7, 0) }, { 4.5, V3(2.6, 1.9, 0) } }, c) + V3(0, 0, z),
					36
				)
			end,
		},
		{ -- out of the mist
			from = GIANT,
			enter = function()
				world(LIGHT.giant, 0.2)
				gleams[1].put(CF(0, 0.02, 0))
			end,
			step = function(t)
				local s = t - GIANT
				local z = path({ { 0, 6 }, { 1.4, 0.7 }, { STOPS - GIANT + 0.5, -1.4 }, { 5, -1.4 } }, s)
				jino.walk(CF(-10.5, 0, z), 40 + 6 - z, "FilmLord", s - 1, ramp(s, 1.4, 2.3))
				giant.stand(CF(7, 0, -40) * turned(0, math.pi - 0.1, 0), "FilmLooms", s + 0.05)
				local wake = rise(ramp(s, 0.7, 1.1))
				stare.put(giant.on("Head"), GK)
				stare.part.Transparency = 1 - wake
				local eyes = (giant.on("Head") * CF(V3(0, 8.83, -0.9) * GK)).Position
				haze(V3(7, 34, -70), 170, 130, 0, 0.4)
				-- the mist before it tears
				veil(V3(6, 24, -18), 110, 84, 0, path({ { 0, 0.95 }, { 0.7, 0.85 }, { 2.6, 0.2 }, { 5, 0.1 } }, s))
				key.Color = rgb(255, 60, 40)
				keyAt(eyes + V3(0, 1, 6))
				key.Brightness = 0.25 * wake
				backAt(V3(-6, 14, 9))
				back.Brightness = 0.5

				wet(t, V3(-6, 0, 10), 30, 14)
				local c = slow(s, 2.4, 4.9)
				cam(
					path({ { -0.3, V3(-5, 5, 30) }, { 5.2, V3(-3, 3.4, 27) } }, c),
					path({ { -0.3, V3(0, 18, -20) }, { 5.2, V3(0.6, 23.4, -20) } }, c),
					path({ { 0, 51 }, { 5, 57 } }, c)
				)
			end,
		},
		{ -- two lines
			from = CUT,
			enter = function()
				world(LIGHT.cut, 0.2)
				gleams[1].put(CF(8, 0.02, -14))
			end,
			step = function(t)
				local s = t - CUT
				jino.stand(CF(17.5, 0, -8) * turned(0, -math.pi / 2, 0), "FilmDone", s)
				-- the three pieces slide along the cuts, hang, and go down
				local slip = ease(ramp(t, SECOND + 0.15, FALLS + 0.4))
				local fall = ramp(t, FALLS, FALLS + 1.8) ^ 2
				local gone = ramp(t, FALLS + 0.3, FALLS + 1.7)
				local moves = {
					BROKEN * CF(0, -9 * fall, 0),
					CF(-2.6 * slip - 5 * fall, 1.3 * slip - 15 * fall, 0)
						* BROKEN
						* turned(0, 0, -0.04 * slip - 0.2 * fall),
					CF(2 * slip + 7 * fall, 3.6 * slip - 26 * fall, 0)
						* BROKEN
						* turned(0.05 * slip + 0.3 * fall, 0, 0.05 * slip),
				}
				for i, cf in moves do
					apart[i][1].put(cf, CK)
					apart[i][1].part.Transparency = gone
					if slip > 0 then
						apart[i][2].put(cf, CK)
						apart[i][2].part.Transparency = gone
					end
				end
				topEyes.put(moves[3], CK)
				topEyes.part.Color = rgb(210, 26, 16):Lerp(HOT, ramp(t, FIRST, SECOND + 0.6))
				topEyes.part.Transparency = gone
				for i, line in lines do
					local since = t - line[2]
					if since > 0 then
						local long = rise(ramp(since, 0, 0.14))
						local thin = (0.24 + 1.8 * (1 - ramp(since, 0, 0.7))) * (1 - ramp(t, FALLS - 0.2, FALLS + 0.8))
						line[1].put(
							CF(-11 + line[4] * 26 * (1 - long), line[3] * CK + 0.6, 8) * turned(0, 0, rad(-13)),
							V3(0.84 * long, math.max(thin, 0.01) * 1.5, 1)
						)
						line[1].part.Transparency = ramp(t, FALLS, FALLS + 0.8)
					else
						line[1].hide()
					end
				end
				for i, shard in shards do
					local since = t - SECOND - 0.1 - 0.2 * noise(i, 5)
					if since > 0 then
						local out = rise(ramp(since, 0, 1.6))
						local a = 2 * math.pi * noise(i, 1)
						local far = (7 + 17 * noise(i, 2)) * out + 0.6 * since
						shard.put(
							CF(
								-11 + 1.25 * far * math.cos(a),
								23.5 + 0.6 * far * math.sin(a) - 40 * fall * noise(i, 6),
								8 + 8 * noise(i, 3)
							) * turned(2 * i + 0.5 * since, i + 0.7 * since * (noise(i, 4) - 0.3), i),
							0.5 + 1.1 * noise(i, 7) ^ 2
						)
						shard.part.Transparency = gone
					else
						shard.hide()
					end
				end
				local flare = if t > SECOND then 1 - ramp(t, SECOND, FALLS) else 0
				glowA(V3(-11, 23, 16), 70, 40, 0, 0.12 + 0.3 * flare)
				haze(V3(-6, 26, 80), 220, 120, 0, 0.35)
				key.Color = VIOLET
				keyAt(V3(-6, 23, 2))
				key.Brightness = 1.2 * flare
				backAt(V3(22, 13, -14))
				back.Brightness = 0.7
				wet(t, V3(14, 0, -18), 30, 10)
				local c = slow(s, 2.4, 4.9)
				cam(
					path({ { -0.3, V3(5, 4, -41) }, { 5.2, V3(3.6, 4.4, -45) } }, c),
					path({ { -0.3, V3(4.4, 15, 0) }, { 5.2, V3(2.6, 16, 0) } }, c),
					path({ { 0, 48 }, { 4.9, 51 } }, c)
				)
			end,
		},
		{ -- his hand over the field
			from = HAND,
			enter = function()
				world(LIGHT.hand, 0)
				floor.hide()
			end,
			step = function(t)
				local s = t - HAND
				jino.stand(CFrame.identity, "FilmOrders", s + 0.35)
				local come = ramp(s, 1.2, 3.4)
				glowA(V3(0.8, 3.5, 4), 26 * come + 4, 15 * come + 2, 0, 0.12 + 0.4 * come)
				haze(V3(-8, 16, 30), 70, 50, 0, 0.3)
				key.Color = VIOLET
				keyAt(V3(1.4, 5, -6))
				key.Brightness = 0.1 + 0.75 * come
				near.Range = 9
				local fingers = jino.bone("Fingers_R").Position
				nearAt(fingers + V3(1.2, -1, -2.6))
				glowB(fingers + V3(0.2, -0.4, 1.4), 7, 7, 0, 0.16 + 0.4 * come)
				near.Brightness = 1.6 + 2 * come
				backAt(V3(-6, 15, 5))
				back.Brightness = 0.6
				local c = slow(s, 2.4, 4.6)
				cam(
					path({ { -0.3, V3(-0.2, 6, -12) }, { 4.9, V3(-0.8, 5.2, -10.4) } }, c),
					path({ { -0.3, V3(0.6, 9.8, 0) }, { 4.9, V3(0.7, 10.3, 0) } }, c),
					path({ { 0, 42 }, { 4.6, 40 } }, c)
				)
			end,
		},
		{ -- up to the horizon
			from = ARMY,
			enter = function()
				world(LIGHT.army, 0, rgb(14, 9, 30))
				ridge.put(CF(0, -2, 330), V3(3, 1.4, 1))
			end,
			step = function(t)
				local s = t - ARMY
				local function up(wait: number): number
					return ease(ramp(s, wait, wait + 1.3))
				end
				spearA.stand(CF(7.6, -13 * (1 - up(0)), -10) * turned(0, 0.1, 0), "FilmRises", s)
				spearB.stand(CF(-7.2, -13 * (1 - up(0.12)), -11) * turned(0, -0.1, 0), "FilmRises", s - 0.1)
				guard.stand(CF(-19, -13 * (1 - up(0.3)), -2) * turned(0, -0.2, 0), "FilmRises", s - 0.25)
				for i = 1, 20 do
					local r, c = (i - 1) // 5, (i - 1) % 5
					local wait = 0.35 + 0.2 * r + 0.25 * noise(i, 4)
					local cf = CF(
						(c - 2) * 12.5 + (if r % 2 == 0 then 0 else 6) + 3 * (noise(i, 1) - 0.5),
						-14 * (1 - up(wait)),
						3 + 11 * r + 3 * (noise(i, 2) - 0.5)
					) * turned(0, 0.4 * (noise(i, 3) - 0.5), 0)
					soldier(i, cf, 1)
				end
				for i, crowd in crowds do
					local cf = CF(crowd.at + V3(0, -18 * (1 - up(0.7 + 0.35 * crowd.row + 0.15 * noise(i, 1))), 0))
					crowd[1].put(cf, K)
					crowd[2].put(cf, K)
				end
				local come = ramp(s, 0.4, 3)
				glowA(V3(0, 16, 230), 420, 90, 0, 0.3 + 0.3 * come)
				glowB(V3(0, 4, 6), 60, 22, 0, 0.2 * come)
				key.Color = VIOLET
				keyAt(V3(0, 4, -4))
				key.Brightness = 0.5 + 0.6 * come
				back.Color = rgb(170, 150, 255)
				backAt(V3(0, 20, -16))
				back.Brightness = 0.35
				local c = slow(s, 3, 5.2)
				cam(
					path({ { -0.3, V3(0, 9, -29) }, { 5.5, V3(0, 17, -30) } }, c),
					path({ { -0.3, V3(0, 9.4, 20) }, { 5.5, V3(0, 11, 20) } }, c),
					path({ { 0, 48 }, { 5.2, 50 } }, c)
				)
			end,
		},
		{ -- they kneel
			from = KNEEL,
			enter = function()
				world(LIGHT.kneel, 0.3)
				flags[1].put(CF(0, 0, 110))
				banners[1].put(CF(38, 0, 30) * turned(0, 0.2, 0), 0.62)
				banners[2].put(CF(-52, 0, 34) * turned(0, -0.2, 0), 0.62)
				banners[3].put(CF(30, 0, 58) * turned(0, 0.1, 0), 0.62)
				banners[4].put(CF(-44, 0, 64) * turned(0, -0.1, 0), 0.62)
				gleams[1].put(CF(0, 0.02, -12), V3(0.7, 1, 0.6))
				gleams[2].put(CF(4, 0.03, -14) * turned(0, 2.4, 0), V3(0.3, 1, 0.3))
			end,
			step = function(t)
				local s = t - KNEEL
				local HIM = CF(8.6, 0, -2) * turned(0, math.pi / 2, 0)
				jino.stand(HIM, "FilmLord", s)
				image.stand(HIM, "FilmLord", s)
				kneeler.stand(CF(-13, 0, 4) * turned(0, rad(-66), 0), "FilmKneels", s + 2.15)
				spearB.stand(CF(26, 0, -17) * turned(0, rad(62), 0), "FilmKneels", t - ALL + 0.7)
				guard.stand(CF(-32, 0, -16) * turned(0, rad(-58), 0), "FilmKneels", t - ALL + 0.55)
				for i, row in ROW do
					local down = t - ALL - row.wait
					soldier(i, row.cf, if down < 0 then 1 elseif down < 0.22 then 2 else 3)
				end
				for i = 1, 4 do -- the rows behind them are far: they only sink
					local crowd = crowds[i]
					local cf = CF((i - 2.5) * 62, -5 * ease(ramp(t, ALL + 0.4, ALL + 1)), 84)
					crowd[1].put(cf, K)
					crowd[2].put(cf, K)
				end
				local shine = ramp(t, KNEE + 0.4, KNEE + 2.4)
				for i, shaft in shafts do
					shaft.put(
						CF(-14 + 11 * i, 34, 14 + 3 * i) * turned(0, 0, rad(-7 + 5 * i)),
						V3(7 + 3 * (i % 2), 80, 3)
					)
					shaft.part.Transparency = 0.975 - 0.05 * shine
				end
				haze(V3(2, 42, 40), 110, 80, 0, 0.3 + 0.25 * shine)
				glowA(V3(-8, 12, 6), 26, 18, 0, 0.16)
				key.Color = VIOLET
				keyAt(V3(2, 7, -7))
				key.Brightness = 0.5
				backAt(V3(6, 21, -5))
				back.Brightness = 0.5 + 0.7 * shine
				back.Color = rgb(170, 190, 255)
				wet(t, V3(2, 0, -16), 26, 10)
				local c = slow(s, 3.6, 6.2)
				cam(
					path({ { -0.3, V3(-3, 6.4, -39) }, { 6.5, V3(-1, 5.2, -44) } }, c),
					path({ { -0.3, V3(-4, 15, 0) }, { 6.5, V3(-2, 13, 0) } }, c),
					path({ { 0, 45 }, { 6.2, 47 } }, c)
				)
			end,
		},
		{ -- the gift
			from = GIFT,
			enter = function()
				world(LIGHT.gift, 0)
				floor.hide()
			end,
			step = function(t)
				local s = t - GIFT
				jino.stand(turned(0, rad(-24), 0), "FilmGift", s)
				local grown = rise(ramp(s, 1.95, 2.75)) -- the smoke closes into a die
				local up = ease(ramp(s, 2.2, Film.Land - GIFT + 0.2))
				local open = ramp(s, 1.3, 2.4)
				local palm = jino.bone("Fingers_R").Position
				local at = palm + V3(0.5, 2 + up + 0.14 * math.sin(s * 1.6) * up, 0.1)
				if grown > 0 then
					cube:ScaleTo(math.max(grown, 0.05))
					cube:PivotTo(
						stage.origin * CF(at) * turned(rad(-40), rad(-36) - 2 * (1 - up) + 0.12 * math.sin(s * 0.9), 0)
					)
				else
					cube:PivotTo(CF(0, -3000, 0))
				end
				for i, ribbon in smoke do -- it winds up round the die
					local turn = 2.2 * i + 0.5 * s
					ribbon.put(function(u)
						local a = turn + 5.4 * u
						local r = (1 + 1.7 * math.sin(math.pi * u) + 0.2 * i) * (0.4 + 0.6 * open)
						return at + V3(r * math.cos(a), -5.4 + 10.6 * u, 0.7 * r * math.sin(a) + 0.8)
					end, function(u)
						return 0.06 + 0.26 * math.sin(math.pi * u)
					end, function(u)
						return 0.7 * open * math.sin(math.pi * u) ^ 1.5
					end)
				end
				glowA(at + V3(0, 0, 2.2), 12 * open + 2, 11 * open + 2, 0, 0.08 + 0.3 * open)
				haze(V3(-10, 14, 30), 70, 50, 0, 0.2)
				key.Color = VIOLET
				keyAt(at + V3(-1.4, 0, -3.4))
				key.Brightness = 0.35 + 0.4 * open
				near.Range = 9
				nearAt(palm + V3(1.6, 0.6, -3))
				near.Brightness = 2 + open
				backAt(V3(-7, 15, -5))
				back.Brightness = 0.45
				local c = slow(s, 4.4, 7.4)
				cam(
					path({ { -0.3, V3(2.6, 9.4, -18.4) }, { 7.8, V3(1.8, 9.8, -15.2) } }, c),
					path({ { -0.3, V3(1.6, 10.2, 0) }, { 7.8, V3(1.6, 10.9, 0) } }, c),
					path({ { 0, 42 }, { 7.6, 40 } }, c)
				)
			end,
		},
	}
	local step = kit.shots(Film, sky, film, particles)
	return function(t: number)
		if t < GIFT then
			cube:PivotTo(CF(0, -3000, 0))
		end
		step(t)
	end
end

return Film
