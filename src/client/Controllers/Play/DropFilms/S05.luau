-- "The Promise": the drop film of S05 (storyboard: docs/DROP_CUTSCENES.md; pictures: Assets/Models/Enemies/_v2/_heroes/Yotta_film.png).
-- Rain at the foot of a long stair. He sits under a lamp, his sword wrapped in cloth, and turns a ring in his fingers; through the ring one sees a white
-- hand come down on his shoulder, very lightly. He gets up, and the dark on the stair opens hundreds of eyes. The cloth comes off the sword. Behind him she
-- rises, as tall as the night, and closes her hands round him without touching him. One cut, and the rain stands still, halved. Then the two of them pour a
-- light up the stair and no eye is left. In the end it only rains. Her hands open like a nest, the die lies in them, and he smiles up at her.
-- He looks to -Z; most shots stand there and look at him, so the right of the picture is -X. Set: tools/dice_props/VOW.py.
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
local VIOLET, PALE, LAMP = rgb(168, 96, 255), rgb(226, 206, 255), rgb(255, 186, 104)
local RAIN, MIST = rgb(150, 140, 206), rgb(112, 84, 168)
local HOT = rgb(122, 74, 204) -- what burns violet: neon shows a colour much brighter than it is
local EYES = rgb(132, 66, 220)

local Film = {
	Total = 42,
	Scene = "FilmSceneS05",
	Score = "FilmScoreS05",
	Land = 37.9, -- her hands are open: a tap before that jumps here
}

-- The shots, by the second they begin.
local LAMPLIT, RING, WATCHED, DRAW, SHE, CUT, POUR, GIFT = 0, 5.6, 10, 14.6, 19.4, 25, 29.4, 34.4
local LAYS = RING + 1.7 -- her hand is on him
local OPEN = WATCHED + 1.2 -- the first eyes
local BIG = WATCHED + 3 -- the last two
local SWINGS, POINTS = DRAW + 1.4, DRAW + 1.62
local RISES = SHE + 0.2
local SLICE = CUT + 0.55
local FALLS = CUT + 3.55 -- the rain goes on
local FIRES = POUR + 0.82

local K = 1.266 -- he is 12 high
local FIST = V3(1.8, 4.15, -0.12) -- where his swords are held, in their own measure
local STAIR = V3(0.62, 1, 1)
local DIE_SIZE = 2.7

local function light(base, more)
	local out = table.clone(base)
	for name, value in more do
		out[name] = if value == false then nil else value
	end
	return out
end

local NIGHT = {
	Sky = rgb(11, 8, 28),
	Glow = rgb(70, 46, 124),
	Ambient = rgb(108, 90, 140),
	Fog = rgb(46, 32, 84),
	Density = 0.1,
	Contrast = 0.04,
	Saturation = 0,
	Bloom = 0.5,
	Cloud = rgb(72, 52, 122),
	Thin = 0.3,
}
local LIGHT = {
	lamp = light(NIGHT, { Glow = rgb(92, 60, 158), Ambient = rgb(128, 108, 162), Density = 0.07 }),
	ring = light(NIGHT, { Ambient = rgb(116, 102, 144), Density = 0, Focus = 23, Sharp = 6, Blur = 0.45 }),
	watched = light(NIGHT, { Sky = rgb(4, 3, 12), Glow = rgb(24, 14, 50), Density = 0.04, Cloud = false }),
	draw = light(NIGHT, { Ambient = rgb(110, 100, 150), Density = 0.08 }),
	she = light(
		NIGHT,
		{ Glow = rgb(92, 58, 160), Ambient = rgb(106, 94, 150), Fog = rgb(66, 44, 116), Density = 0.06 }
	),
	cut = light(NIGHT, { Glow = rgb(44, 30, 86), Ambient = rgb(112, 102, 152), Density = 0.05 }),
	pour = light(NIGHT, { Ambient = rgb(124, 104, 166), Density = 0.03 }),
	gift = light(NIGHT, { Glow = rgb(58, 40, 104), Ambient = rgb(116, 104, 154), Density = 0.03, Cloud = false }),
}
Film.Light = { LIGHT.lamp, LIGHT.ring, LIGHT.watched, LIGHT.draw, LIGHT.she, LIGHT.cut, LIGHT.pour, LIGHT.gift }

Film.Cast = { "RB17", "RB19" } -- the figures in it

function Film.Keys(): { string }
	local keys = {}
	for key in Meshes do
		if key:match("^Vow") then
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

local function tread(z: number): number -- how high the stair is there
	return z / 3 * 1.7
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	stage.folder.Dark.Transparency = 1

	local sky = kit.sky({ { 0, 900, 180 }, { 0, -500, 0 }, { -900, 160, 90 }, { 900, 160, -90 } })
	local above = kit.block(V3(1900, 1, 1900), NIGHT.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), rgb(4, 3, 10))
	local floor = kit.block(V3(1800, 0.4, 1800), rgb(20, 16, 40))
	local function world(now, clear: number) -- clear = how far one sees the sky in the wet ground
		above.part.Color = now.Sky
		above.put(CF(0, 690, 0))
		below.put(CF(0, -640, 0))
		floor.put(CF(0, -0.2, 0))
		floor.part.Transparency = clear
		floor.part.Color = rgb(20, 16, 40)
	end
	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end

	-- the place
	local stair, shine = kit.piece("VowStair"), kit.piece("VowShine", lit(rgb(104, 62, 168)))
	local gate, gateGlow = kit.piece("VowGate"), kit.piece("VowGateGlow", lit(HOT))
	local ruins = { kit.piece("VowRuins"), kit.piece("VowRuinsB"), kit.piece("VowRuins") }
	local pillars, bowls, glints = {}, {}, {}
	for i = 1, 4 do
		pillars[i] = { kit.piece("VowPillar"), kit.piece("VowBanner") }
		glints[i] = kit.piece("VowGlints", lit(rgb(120, 70, 190)))
	end
	for i = 1, 10 do
		bowls[i] = {
			kit.piece("VowBowl"),
			kit.piece("VowFlame", lit(rgb(128, 78, 208))),
			kit.piece("VowFlameB", lit(rgb(112, 60, 196))),
		}
	end
	local post, lantern, seat =
		kit.piece("VowLamp"), kit.piece("VowLampGlow", lit(rgb(190, 94, 58))), kit.piece("VowSeat")
	local function pillar(i: number, at: Vector3, yaw: number)
		local cf = CF(at) * turned(0, yaw, 0)
		pillars[i][1].put(cf)
		pillars[i][2].put(cf * CF(0, 37.4, -7.2))
	end
	local function steps(at: Vector3)
		stair.put(CF(at), STAIR)
		shine.put(CF(at), STAIR)
		shine.part.Color = rgb(116, 72, 190)
	end
	local function glint(i: number, x: number, z: number, colour: Color3, scale: Vector3?)
		glints[i].put(CF(x, 0.02, z), scale)
		glints[i].part.Color = colour
	end
	local function bowl(i: number, at: Vector3, scale: number, t: number?) -- t = it burns
		bowls[i][1].put(CF(at), scale)
		if t then
			local flick = 1 + 0.12 * math.sin(t * 11 + 2 * i)
			local a, b = 0.3 * math.sin(t * 5 + i), 0.05 * math.sin(t * 7 + i)
			bowls[i][2].put(CF(at + V3(0, 8.6 * scale, 0)) * turned(0, a, b), V3(1, flick, 1) * 1.1 * scale)
			bowls[i][3].put(
				CF(at + V3(0, 8.6 * scale, -0.4)) * turned(0, -a, -b),
				V3(0.8, 1.7 - 0.8 * flick, 0.8) * scale
			)
		end
	end

	-- where the rain meets the ground
	local rings = {}
	for i = 1, if low then 5 else 14 do
		rings[i] = kit.disc("Ripple", 1, rgb(150, 130, 220))
	end
	local function wet(t: number, middle: Vector3, wide: number, deep: number)
		if still then
			return
		end
		for i, ring in rings do
			local life = 0.7 + 0.3 * noise(i, 9)
			local n = math.floor(t / life + noise(i, 8))
			local u = (t / life + noise(i, 8)) % 1
			ring.put(
				CF(middle + V3((noise(i + 31 * n, 1) - 0.5) * wide, 0.08, (noise(i + 31 * n, 2) - 0.5) * deep))
					* turned(math.pi / 2, 0, 0),
				(1 + 3 * noise(i, 3)) * (0.2 + 0.8 * u),
				0.45 * (1 - u)
			)
		end
	end

	-- him and her
	local yotta, rikka = kit.actor("RB17", K), kit.actor("RB19", 5.3)
	local near, touch = kit.actor("RB17", 5), kit.actor("RB19", 3.7) -- for what one sees through the ring
	local gives = kit.actor("RB19", 3.4)
	local wrapped, sword, edge = kit.piece("VowWrapped"), kit.piece("VowSword"), kit.piece("VowBlade", lit(HOT))
	local function armed(t: number, bright: number) -- the bare sword in his hand; bright 0..1
		local cf = yotta.on("Hand_R")
		sword.put(cf, K)
		if bright > 0 then
			edge.put(cf, K)
			edge.part.Color = rgb(84, 50, 160):Lerp(rgb(146, 104, 226), bright * (0.9 + 0.1 * math.sin(t * 13)))
		end
		return cf * (FIST * K), (cf * ((FIST + V3(0, 0, -5.9)) * K)) -- his fist, and the point
	end
	local ring, fingers = kit.piece("VowRing"), kit.piece("VowFingers")

	-- the cloth, once it is off
	local strips = {}
	for i, s in
		{
			{ "VowClothA", 0, 1.1, 1 },
			{ "VowClothB", 2.4, 0.9, -1 },
			{ "VowClothC", 4.2, 1, 1 },
			{ "VowClothB", 1.2, 0.7, 1 },
		}
	do
		strips[i] = { piece = kit.piece(s[1]), turn = s[2], size = s[3], way = s[4] }
	end
	local function cloth(s: number, at: Vector3) -- s = seconds since it came off
		for i, c in strips do
			if s <= 0 or (low and i > 2) then
				c.piece.hide()
				continue
			end
			local out = rise(ramp(s, 0, 0.7))
			local round = c.turn + c.way * (2.6 * out + 0.5 * s)
			c.piece.put(
				CF(at + V3(0.8 * i - 2, 1.2 * out + 0.5 * s * (i % 2) + 0.3 * math.sin(2 * s + i), 3 * out + 0.4 * i))
					* turned(0.2 * math.sin(1.7 * s + i), round, 0.16 * math.sin(1.3 * s + 2 * i)),
				V3(1, 0.4 + 0.5 * out, 1) * c.size * (0.25 + 0.95 * out + 0.05 * s)
			)
		end
	end

	-- the eyes on the stair, from the bottom up
	local eyes = {}
	for i = 1, if low then 8 else 14 do
		local z = 8 + 11 * i
		eyes[i] = {
			piece = kit.piece(({ "VowEyesA", "VowEyesB", "VowEyesC" })[i % 3 + 1], lit(EYES)),
			at = V3(5 * (noise(i, 1) - 0.5), tread(z) + 4 + 3 * noise(i, 2), z),
			size = 1.15 + 0.085 * i,
			from = OPEN + 0.1 * i + 0.5 * noise(i, 3),
			blink = 2 + 1.5 * noise(i, 4),
		}
	end
	local great = kit.piece("VowEyesBig", lit(rgb(150, 92, 230)))
	local GREAT = V3(0, 106, 150)
	local function lids(piece, at: Vector3, size: number, open: number)
		if open <= 0.02 then
			piece.hide()
		else
			piece.put(CF(at), V3(size, size * open, size))
		end
	end

	-- the rain that stands still
	local drops = {}
	for i = 1, if low then 22 else 58 do
		local cutThrough = i % 4 == 0
		local z = -7 + 17 * noise(i, 3)
		local size = 0.22 + 0.62 * noise(i, 4) ^ 2
		drops[i] = {
			whole = kit.piece("VowDrop", { Transparency = 0.3 }),
			top = if cutThrough then kit.piece("VowDropTop", { Transparency = 0.25 }) else nil,
			bottom = if cutThrough then kit.piece("VowDropLow", { Transparency = 0.25 }) else nil,
			at = V3(-4.6 - 11 * noise(i, 1), if cutThrough then 0 else 2.6 + 11.6 * noise(i, 2), z),
			size = size,
			tilt = 0.24 * (noise(i, 5) - 0.5),
			from = 0.012 * i,
		}
	end
	local line = kit.block(V3(1, 1, 1), rgb(170, 120, 240), NEON)
	local lineGlow = kit.block(V3(1, 1, 1), HOT, NEON, { Transparency = 0.7 })

	-- the light they pour
	local burning, edges = kit.piece("VowTreadsIn", lit(HOT)), kit.piece("VowTreadsOut", lit(rgb(112, 58, 176)))
	local beam = kit.block(V3(1, 1, 1), rgb(236, 214, 255), NEON)
	local beamGlow = kit.block(V3(1, 1, 1), rgb(126, 82, 214), NEON, { Transparency = 0.6 })

	-- light
	local glowA, glowB = kit.card("SoftGlow", VIOLET), kit.card("SoftGlow", VIOLET)
	local warmth = kit.card("SoftGlow", LAMP)
	local key, keyAt = kit.lamp(LAMP, 40)
	local back, backAt = kit.lamp(VIOLET, 46)

	local rowsFx = {

		{ LAMPLIT, "Steam", V3(10, 0.6, -14), Color = MIST, Wide = V3(40, 0.4, 24), Scale = 1, To = RING, N = 0.8 },
		-- close

		{ LAYS, "Embers", V3(-4, 0, 14), Color = PALE, Wide = V3(8, 3, 6), Scale = 0.24, To = WATCHED, N = 0.6 },
		-- the eyes

		{ OPEN, "Smoke", V3(0, 12, 40), Color = rgb(30, 14, 56), Wide = V3(60, 10, 40), Scale = 2, To = DRAW, N = 0.5 },
		-- the sword

		{ SWINGS, "Spray", V3(1, 5, -3), Color = PALE, Wide = V3(6, 6, 3), Scale = 0.35, N = 1.6 },
		{ POINTS, "Halo", V3(1.6, 7.6, -3), Color = VIOLET, Scale = 0.35 },
		{ POINTS, "Sparks", V3(1.8, 7.4, -4), Color = VIOLET, Scale = 0.3, N = 1 },
		{ POINTS, "Dust", V3(0, 0.6, 0), Color = MIST, Scale = 0.8, N = 0.8 },
		{ POINTS, "Embers", V3(3, 5, -5), Color = VIOLET, Wide = V3(6, 4, 5), Scale = 0.2, To = SHE, N = 0.8 },
		-- she

		{ RISES, "Dust", V3(0, 0.6, 8), Color = MIST, Wide = V3(30, 0.4, 14), Scale = 1.8, N = 1.4 },
		{ RISES + 0.5, "Billow", V3(0, 1, 10), Color = MIST, Wide = V3(50, 1, 14), Scale = 1.6, N = 1.4 },
		{ RISES, "Steam", V3(0, 0.6, 6), Color = MIST, Wide = V3(76, 0.4, 16), Scale = 2, To = CUT, N = 2.4 },
		{ RISES + 0.4, "Embers", V3(0, 2, 4), Color = VIOLET, Wide = V3(60, 1, 14), Scale = 0.5, To = CUT, N = 1.6 },
		-- the cut

		{ SLICE, "Sparks", V3(-4.6, 8.9, -1), Color = VIOLET, Scale = 0.35, N = 1.4 },
		{
			SLICE + 0.2,
			"Embers",
			V3(-8, 8.9, 0),
			Color = PALE,
			Wide = V3(14, 0.4, 4),
			Scale = 0.16,
			To = FALLS,
			N = 0.8,
		},

		{ FALLS + 0.2, "Spray", V3(-8, 3, 0), Color = PALE, Wide = V3(16, 1, 8), Scale = 0.3, N = 1.6 },
		-- the light

		{ POUR, "Inward", V3(0, 8, -14), Color = VIOLET, Scale = 0.7, To = FIRES, N = 1 },
		{ FIRES, "Nova", V3(0, 8, -8), Color = VIOLET, Scale = 0.6 },
		{ FIRES, "Wave", V3(0, 0.8, -10), Color = VIOLET, Scale = 0.8 },
		{ FIRES, "Dust", V3(0, 0.6, -8), Color = MIST, Scale = 2, N = 1.4 },
		{ FIRES + 0.2, "Embers", V3(0, 40, 60), Color = VIOLET, Wide = V3(50, 60, 120), Scale = 1, To = GIFT, N = 2.4 },
		{ FIRES, "Steam", V3(-28, 30, 30), Color = MIST, Wide = V3(4, 20, 60), Scale = 2.4, To = GIFT, N = 2.4 },
		{ FIRES, "Steam", V3(28, 30, 30), Color = MIST, Wide = V3(4, 20, 60), Scale = 2.4, To = GIFT, N = 2.4 },
		-- the gift

		{ GIFT, "Embers", V3(4, 3, -1), Color = PALE, Wide = V3(14, 2, 8), Scale = 0.16, To = Film.Total, N = 0.8 },
		{ GIFT + 2, "Sparks", V3(3.4, 7.6, -2), Color = VIOLET, Scale = 0.2, N = 0.6 },
		{ Film.Land, "Nova", V3(3.4, 8.3, -2), Color = VIOLET, Scale = 0.2 },
	}
	for _, r in -- the rain: from, to, where it starts, over how much, how large, how many clouds of it
		{
			{ LAMPLIT, RING, V3(0, 50, -30), V3(70, 2, 40), 0.4, 3 },
			{ LAMPLIT, RING, V3(-20, 90, 60), V3(170, 2, 90), 0.8, 3 },
			{ RING, WATCHED, V3(0, 34, 12), V3(50, 2, 24), 0.3, 3 },
			{ WATCHED, DRAW, V3(0, 46, -34), V3(56, 2, 30), 0.35, 2 },
			{ WATCHED, DRAW, V3(0, 90, 40), V3(130, 2, 80), 0.7, 2 },
			{ DRAW, SHE, V3(0, 44, 0), V3(50, 2, 24), 0.35, 3 },
			{ DRAW, SHE, V3(0, 70, 50), V3(120, 2, 40), 0.7, 2 },
			{ SHE, CUT, V3(0, 56, -10), V3(80, 2, 34), 0.45, 4 },
			{ CUT, SLICE, V3(-4, 40, 2), V3(36, 2, 20), 0.35, 3 },
			{ FALLS, POUR, V3(-4, 40, 2), V3(36, 2, 20), 0.35, 4 },
			{ POUR, GIFT, V3(0, 110, -20), V3(130, 2, 110), 0.7, 3 },
			{ GIFT, Film.Total, V3(0, 40, 12), V3(50, 2, 20), 0.3, 2 },
		}
	do
		for _ = 1, r[6] do
			table.insert(rowsFx, {
				r[1],
				"Lines",
				r[3],
				Color = RAIN,
				Wide = r[4],
				Scale = r[5],
				To = r[2],
				Dir = Enum.NormalId.Bottom,
			})
		end
	end
	local particles = Fx.Build(stage, rowsFx)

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
	hit(LAYS, 0.1)
	hit(BIG, 0.3)
	hit(POINTS, 0.7, 0.3, VIOLET)
	hit(RISES + 0.3, 0.5)
	hit(RISES + 1.1, 0.5)
	hit(SHE + 3, 0.35)
	hit(SLICE, 0.5, 0.35, PALE)
	hit(FALLS + 0.25, 0.4)
	hit(FIRES, 1.2, 0.45, PALE)
	for i = 1, 5 do
		hit(FIRES + 0.5 * i, 0.5)
	end
	hit(GIFT - 0.12, 0, 0.8, PALE)
	hit(Film.Land, 0.12, 0.2, VIOLET)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function slow(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end

	local SEAT = V3(7, 0, -24)
	local HIM = CF(SEAT + V3(0, 2.7, -3.6)) * turned(0, rad(34), 0)
	local PLACE = CF(6.6, -38, 16) * turned(0, math.pi, 0) -- him, large, his right shoulder behind the ring
	local BY = CF(-0.2, 1.2, 14.4)
		* turned(0, -math.pi / 2, 0)
		* turned(0, 0, rad(24))
		* turned(rad(-26), 0, 0)
		* CF(V3(1.25, 6.85, -3.5) * -3.7) -- her hand on it

	local film = {
		{ -- under the lamp
			from = LAMPLIT,
			enter = function()
				world(LIGHT.lamp, 0.4)
				steps(V3(-36, 0, 14))
				gate.put(CF(-36, 95, 200))
				gateGlow.put(CF(-36, 95, 200))
				ruins[1].put(CF(90, 0, 80), 1.1)
				ruins[2].put(CF(60, 0, 150), 1.5)
				ruins[3].put(CF(-190, 0, 130), 1.4)
				pillar(1, V3(52, 0, 18), rad(-20))
				post.put(CF(SEAT + V3(13.4, 0, 9)))
				lantern.put(CF(SEAT + V3(13.4, 0, 9)))
				seat.put(CF(SEAT), V3(0.8, 1.67, 1))
				glint(1, -32, 12, rgb(116, 72, 190), V3(2.4, 1, 1))
				glint(2, 3, -30, rgb(160, 92, 34), V3(1.2, 1, 0.4))
			end,
			step = function(t)
				yotta.stand(HIM, "FilmSit", t)
				local held = yotta.bone("FingersB_R").Position + V3(0, 0.3, -0.95)
				ring.put(CF(held) * turned(0, 0.5 + 0.5 * math.sin(t * 2), 0), 0.06)
				glowB(held + V3(0, 0, -0.4), 2.2, 2.2, 0, 0.3 + 0.12 * math.sin(t * 3))
				wrapped.put(
					CFrame.lookAlong((HIM * CF(V3(-1.5, 4.5, -2.9) * K)).Position, HIM.Rotation * V3(-1.3, -4.4, -2.9))
						* CF(FIST * -K),
					K
				)
				local flick = 1 + 0.06 * math.sin(t * 9) + 0.04 * math.sin(t * 23)
				local lampAt = SEAT + V3(3.9, 19.6, 8)
				warmth(lampAt + V3(0, 0, -3), 26 * flick, 24 * flick, 0, 0.32)
				glowA(V3(-36, 112, 186), 150, 90, 0, 0.3)
				key.Color = LAMP
				keyAt(lampAt + V3(-1, -2, -6))
				key.Brightness = 0.8 * flick
				back.Color = VIOLET
				backAt(V3(-10, 12, -10))
				back.Brightness = 0.2
				wet(t, V3(-2, 0, -38), 40, 24)
				local c = slow(t, 2.4, 5.6)
				cam(
					path({ { -0.3, V3(-5, 10, -62) }, { 5.8, V3(0, 8, -49) } }, c),
					path({ { -0.3, V3(-6, 17.6, 0) }, { 5.8, V3(-2.4, 13.4, 0) } }, c),
					path({ { 0, 52 }, { 5.6, 48 } }, c)
				)
			end,
		},
		{ -- through the ring
			from = RING,
			enter = function()
				world(LIGHT.ring, 0)
				floor.hide()
				fingers.put(CFrame.identity)
			end,
			step = function(t)
				local s = t - RING
				ring.put(turned(0.05 * math.sin(s * 1.3), 0.14 * math.sin(s * 0.9 + 0.4), 0))
				near.stand(PLACE, "FilmTouch", s)
				touch.stand(BY, "FilmTouch", s)
				key.Color = LAMP
				keyAt(V3(16, 4, -12))
				key.Brightness = 0.5
				back.Color = VIOLET
				backAt(V3(-13, 10, -8))
				back.Brightness = 0.4 + 0.3 * ramp(t, LAYS - 0.4, LAYS + 0.4)
				local c = slow(s, 2.2, 4.4)
				local turn = path({ { 0.9, 23 }, { 1.7, 37 }, { 9, 37 } }, s)
				Kit.Grade(light(LIGHT.ring, { Focus = turn, Sharp = path({ { 0.9, 6 }, { 1.7, 15 }, { 9, 15 } }, s) }))
				cam(
					path({ { -0.3, V3(1.6, 1, -25) }, { 4.6, V3(0.2, 0.2, -20) } }, c),
					path({ { -0.3, V3(0.2, 0, 0) }, { 4.6, V3(0, 0, 0) } }, c),
					path({ { 0, 44 }, { 4.4, 41 } }, c)
				)
			end,
		},
		{ -- the dark has eyes
			from = WATCHED,
			enter = function()
				world(LIGHT.watched, 0.3)
				steps(V3(0, 0, 0))
				stair.part.Color = rgb(150, 144, 176)
				shine.part.Color = rgb(66, 38, 112)
				pillar(1, V3(37, 0, -5), 0)
				pillar(2, V3(-37, 0, -5), 0)
				glint(1, 0, 0, rgb(92, 52, 150), V3(1.6, 1, 1))
				glint(2, 24, -10, HOT, V3(0.6, 1, 0.5))
				glint(3, -24, -10, HOT, V3(0.6, 1, 0.5))
			end,
			step = function(t)
				local s = t - WATCHED
				yotta.stand(CF(0, 0, -40) * turned(0, math.pi, 0), "FilmFaces", s)
				wrapped.put(yotta.on("Hand_R"), K)
				for i, e in eyes do
					local open = rise(ramp(t, e.from, e.from + 0.22))
					local shut = (s + e.blink) % e.blink
					lids(e.piece, e.at, e.size, open * (if shut < 0.12 and t > e.from + 0.6 then 0.15 else 1))
				end
				local wide = rise(ramp(t, BIG, BIG + 0.35))
				lids(great, GREAT, 2, wide)
				glowA(GREAT + V3(0, 1, -4), 80 * wide, 34 * wide, 0, 0.3 * wide)
				local fires = if t > OPEN then t else nil
				bowl(1, V3(23, 0, -9), 0.9, fires)
				bowl(2, V3(-23, 0, -9), 0.9, fires)
				key.Color = VIOLET
				keyAt(V3(0, 15, -30))
				key.Brightness = 0.3 * ramp(t, OPEN, OPEN + 0.8) + 0.4 * wide
				back.Color = PALE
				backAt(V3(8, 14, -52))
				back.Brightness = 0.14
				wet(t, V3(0, 0, -22), 46, 26)
				local c = slow(s, 2.4, 4.6)
				cam(
					path({ { -0.3, V3(1.6, 10, -52.6) }, { 4.8, V3(0, 9, -57) } }, c),
					path({ { -0.3, V3(0, 15, 4) }, { 4.8, V3(0, 17, 4) } }, c),
					52
				)
			end,
		},
		{ -- the cloth comes off
			from = DRAW,
			enter = function()
				world(LIGHT.draw, 0.3)
				ruins[1].put(CF(30, 0, 90), 1.2)
				ruins[2].put(CF(-90, 0, 120), 1.5)
				ruins[3].put(CF(120, 0, 130), 1.6)
				pillar(1, V3(26, 0, 38), rad(10))
				pillar(2, V3(-30, 0, 46), rad(-10))
				glint(1, -16, 24, HOT, V3(1, 1, 0.5))
				glint(2, 15, 24, HOT, V3(1, 1, 0.5))
			end,
			step = function(t)
				local s = t - DRAW
				yotta.stand(CFrame.identity, "FilmDraw", s)
				local gone = t - SWINGS
				if gone < 0 then
					wrapped.put(yotta.on("Hand_R"), K)
				else
					wrapped.hide()
					local fist, point = armed(t, ramp(t, SWINGS, POINTS))
					glowA(fist:Lerp(point, 0.6), 7, 5, 0, 0.25)
				end
				cloth(gone, V3(0, 5.6, 0.6))
				local flash = if t > POINTS then 1 - ramp(t, POINTS, POINTS + 0.8) else 0
				key.Color = VIOLET
				keyAt(V3(4, 6, -8))
				key.Brightness = 0.5 * ramp(t, SWINGS, POINTS) + 0.6 * flash
				back.Color = PALE
				backAt(V3(-8, 13, -9))
				back.Brightness = 0.22
				wet(t, V3(0, 0, -2), 26, 16)
				local c = slow(s, 3, 4.8)
				cam(
					path({
						{ -0.3, V3(-5.4, 5.4, -19) },
						{ 1.3, V3(-4.4, 5.2, -19.6) },
						{ 1.9, V3(-2.6, 5.2, -18) },
						{ 5, V3(-1, 5.6, -16.6) },
					}, c),
					path({ { -0.3, V3(0.4, 7, 0) }, { 1.3, V3(0.6, 7.8, 0) }, { 5, V3(1.3, 7.6, 0) } }, c),
					path({ { 0, 46 }, { 1.4, 48 }, { 5, 45 } }, c)
				)
			end,
		},
		{ -- she
			from = SHE,
			enter = function()
				world(LIGHT.she, 0)
				ruins[1].put(CF(70, 0, 90), 1.3)
				ruins[2].put(CF(-90, 0, 100), 1.5)
				pillar(1, V3(36, 0, 24), rad(8))
				pillar(2, V3(-36, 0, 24), rad(-8))
				glint(1, 0, 0, rgb(130, 78, 200), V3(0.8, 1, 0.5))
				glint(2, 17, -2, rgb(112, 66, 176), V3(0.9, 1, 0.5))
				glint(3, -17, -2, rgb(112, 66, 176), V3(0.9, 1, 0.5))
			end,
			step = function(t)
				local s = t - SHE
				yotta.stand(CFrame.identity, "FilmStands", s)
				armed(t, 0.8)
				local up = ease(ramp(s, 0.2, 2.2))
				rikka.stand(CF(0, -72 + 45 * up + 0.5 * math.sin(s * 1.7), 9), "FilmHolds", s)
				glowA(V3(0, 16, 26), 90 * up, 60 * up, 0, 0.3 * up)
				key.Color = VIOLET
				keyAt(V3(0, 9, -9))
				key.Brightness = 0.35 + 0.25 * up
				back.Color = PALE
				backAt(V3(0, 26, -10))
				back.Brightness = 0.5 * up
				wet(t, V3(0, 0, -12), 50, 20)
				local c = slow(s, 3.2, 5.6)
				cam(
					path({ { -0.3, V3(0, 4.4, -28) }, { 1.8, V3(0, 3.8, -38) }, { 5.8, V3(0, 4.4, -42) } }, c),
					path({ { -0.3, V3(0, 7.6, 0) }, { 1.8, V3(0, 11.4, 0) }, { 5.8, V3(0, 11.8, 0) } }, c),
					path({ { 0, 48 }, { 5.6, 50 } }, c)
				)
			end,
		},
		{ -- one cut
			from = CUT,
			enter = function()
				world(LIGHT.cut, 0.3)
				ruins[1].put(CF(-20, 0, 120), 1.2)
				ruins[2].put(CF(90, 0, 150), 1.5)
			end,
			step = function(t)
				local s = t - CUT
				yotta.stand(CF(1.4, 0, 0) * turned(0, math.pi / 2, 0), "FilmCut", s)
				local fist = armed(t, 0.9)
				local since = t - SLICE
				if since > 0 then -- the line it leaves in the air
					local long = 60 * rise(ramp(since, 0, 0.16))
					local thin = 1 - ramp(t, FALLS - 0.3, FALLS + 0.15)
					local at = CF(fist + V3(-7 - long / 2, 0, 0))
					if thin > 0.01 then
						line.put(at, V3(long, 0.13 * thin + 0.3 * (1 - ramp(since, 0, 0.3)), 0.13 * thin))
						lineGlow.put(at, V3(long, 0.6 * thin, 0.5 * thin))
					else
						line.hide()
						lineGlow.hide()
					end
					glowA(fist + V3(-5, 0, 0.6), 20, 5 * thin, 0, 0.3 * thin)
				end
				for _, d in drops do
					if since < d.from * 0.3 then
						continue
					end
					local come = d.size * ramp(since, d.from * 0.3, d.from * 0.3 + 0.12)
					local down = math.max(t - FALLS - 0.2 * d.size, 0)
					local y = -32 * down * down
					local at = d.at + V3(0, 0.12 * math.sin(since * 1.1 + d.at.X), 0)
					if at.Y + y < -3 then
						d.whole.hide()
					elseif d.top then
						local apart = 0.09 + 0.14 * ramp(since, 0.1, 2.4) + 0.9 * ramp(t, FALLS, FALLS + 0.6)
						local mid = CF(at.X, fist.Y + y, at.Z)
						d.top.put(mid * CF(0, apart, 0) * turned(0, 0, d.tilt * 2 * ramp(since, 0.1, 2.4)), come * 1.4)
						d.bottom.put(
							mid * CF(0, -apart, 0) * turned(0, 0, -d.tilt * 2 * ramp(since, 0.1, 2.4)),
							come * 1.4
						)
					else
						d.whole.put(CF(at + V3(0, y, 0)) * turned(0, 0, d.tilt), come)
					end
				end
				key.Color = VIOLET
				keyAt(fist + V3(-3, 0.6, -5))
				key.Brightness = 0.3 + 0.7 * (if since > 0 then 1 - ramp(since, 0, 0.7) else 0)
				back.Color = PALE
				backAt(V3(2, 13, -10))
				back.Brightness = 0.25
				local c = slow(s, 2.4, 4.4)
				cam(
					path({
						{ -0.3, V3(-1.4, 8.6, -20) },
						{ 0.5, V3(-2.2, 8.6, -19) },
						{ 0.9, V3(-7, 9.2, -16.6) },
						{ 4.6, V3(-8, 9.2, -15.4) },
					}, c),
					path({
						{ -0.3, V3(-0.6, 7.6, 0) },
						{ 0.5, V3(-1.2, 7.8, 0) },
						{ 0.9, V3(-4.4, 8.6, 0) },
						{ 4.6, V3(-4.8, 8.6, 0) },
					}, c),
					path({ { 0, 42 }, { 4.4, 40 } }, c)
				)
			end,
		},
		{ -- a light up the stair
			from = POUR,
			enter = function()
				world(LIGHT.pour, 0)
				floor.part.Color = rgb(46, 38, 84)
				steps(V3(0, 0, 6))
				stair.part.Color = WHITE
				shine.part.Color = rgb(66, 38, 112)
				gate.put(CF(0, 95, 194))
				pillar(1, V3(40, 0, -10), 0)
				pillar(2, V3(-40, 0, -10), 0)
				glint(1, 22, 4, HOT, V3(0.6, 1, 0.8))
				glint(2, -22, 4, HOT, V3(0.6, 1, 0.8))
			end,
			step = function(t)
				local s = t - POUR
				local AT = V3(0, 0, -14)
				yotta.stand(CF(AT) * turned(0, math.pi, 0), "FilmCast", s)
				armed(t, 0.8)
				gives.stand(CF(AT + V3(0, -14, 9)) * turned(0, math.pi, 0), "FilmPours", s)
				local since = t - FIRES
				local go = rise(ramp(since, 0, 0.45))
				local calm = 1 - ramp(since, 3.2, 3.8)
				if since > 0 then
					local from, to = V3(0, 9, -8), V3(0, 103, 176)
					local tip = from:Lerp(to, go)
					local long = (tip - from).Magnitude
					local beat = 1 + 0.1 * math.sin(t * 31) + 0.06 * math.sin(t * 47)
					local cf = CFrame.lookAlong((from + tip) / 2, to - from)
					beam.put(cf, V3(4.6 * beat, 3, long) * V3(calm + 0.02, calm + 0.02, 1))
					beamGlow.put(cf, V3(10.5 * beat, 5, long) * V3(calm + 0.02, calm + 0.02, 1))
					burning.put(CF(0, 0.03, 6), V3(0.62, 1, go))
					burning.part.Transparency = 1 - (0.75 + 0.1 * math.sin(t * 19)) * calm
					edges.put(CF(0, 0.03, 6), V3(0.62, 1, 1))
					edges.part.Transparency = 1 - 0.8 * ramp(since, 0.2, 0.6) * (0.3 + 0.7 * calm)
					glowA(from + V3(0, 1, -4), 44, 36, 0, 0.5)
					glowB(V3(0, 60, 80), 70, 170, 0, 0.3 * go)
				else
					burning.part.Transparency = 1
					edges.part.Transparency = 1
					glowA(V3(0, 9, -16), 26 * ramp(s, 0, 0.7), 20 * ramp(s, 0, 0.7), 0, 0.4)
				end
				for _, e in eyes do
					local gone = ramp(since, 0.1 + 0.0026 * e.at.Z, 0.3 + 0.0026 * e.at.Z)
					lids(e.piece, e.at + V3(0, 0, 6), 0.9, 1 - gone)
				end
				for i = 1, 5 do
					for side = -1, 1, 2 do
						local n = 2 * i + (side - 1) // 2
						local z = if i == 1 then -16 else 21 * (i - 1) - 0.5
						local y = if i == 1 then 0 else tread(z - 10.5) + 20.4
						bowl(n, V3(side * (if i == 1 then 23 else 28), y, z), if i == 1 then 0.9 else 0.62, t)
					end
				end
				key.Color = PALE
				keyAt(V3(0, 16, -4))
				key.Brightness = if since > 0 then 1.2 * calm else 0.4
				back.Color = VIOLET
				backAt(V3(0, 40, 40))
				back.Brightness = if since > 0 then 1 * calm else 0.1
				local c = slow(s, 3, 5)
				cam(
					path({
						{ -0.3, V3(0, 24, -46) },
						{ 0.8, V3(0, 27, -52) },
						{ 1.8, V3(0, 66, -84) },
						{ 5.2, V3(0, 78, -90) },
					}, c),
					path({
						{ -0.3, V3(0, 12, 0) },
						{ 0.8, V3(0, 12, 0) },
						{ 1.8, V3(0, 18, 24) },
						{ 5.2, V3(0, 20, 26) },
					}, c),
					path({ { 0, 46 }, { 0.8, 48 }, { 5, 50 } }, c)
				)
			end,
		},
		{ -- it only rains
			from = GIFT,
			enter = function()
				world(LIGHT.gift, 0.2)
				ruins[1].put(CF(-40, 0, 110), 1.1)
			end,
			step = function(t)
				local s = t - GIFT
				yotta.stand(CF(-3.6, 0, 0) * turned(0, -math.pi / 2, 0), "FilmGift", s)
				gives.stand(CF(11, -15.6 + 0.2 * math.sin(s * 1.5), 9.6) * turned(0, rad(35), 0), "FilmGives", s)
				-- the die lies in her hands, and comes up a little
				local up = ease(ramp(s, 1.6, 3.5))
				local open = ramp(s, 1.7, 2.7)
				local at = V3(3.4, 5.4 + 2.9 * up + 0.12 * math.sin(s * 1.6) * up, -1.8)
				cube:PivotTo(
					stage.origin * CF(at) * turned(rad(-18), rad(-36) - 1.6 * (1 - up) + 0.1 * math.sin(s * 0.9), 0)
				)
				glowA(at + V3(0, 0.3, 2.4), 13 * open + 3, 11 * open + 3, 0, 0.1 + 0.24 * open)
				key.Color = PALE
				keyAt(at + V3(-1, 1, -4))
				key.Brightness = 0.06 + 0.34 * open
				back.Color = VIOLET
				backAt(V3(-9, 13, -6))
				back.Brightness = 0.3
				local c = slow(s, 4.4, 7)
				cam(
					path({ { -0.3, V3(1.6, 8.8, -20) }, { 7.8, V3(0.4, 9, -16.4) } }, c),
					path({ { -0.3, V3(1, 7.4, 0) }, { 7.8, V3(0.4, 8.2, 0) } }, c),
					path({ { 0, 42 }, { 7.6, 41 } }, c)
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
