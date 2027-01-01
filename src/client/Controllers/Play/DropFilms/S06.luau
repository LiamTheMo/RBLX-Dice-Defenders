-- "The Mountain Wakes": the drop film of S06 (storyboard: docs/DROP_CUTSCENES.md; pictures: Assets/Models/Enemies/_v2/_heroes/Jagu_film.png).
-- A snowy valley at night, nothing moves but a thread of smoke over a hill. A snowflake comes down on a warm stone and melts, and the stone opens an eye.
-- He breaks out of the snow, shakes it off, puts both hands on the ground, and his fire runs through the whole land. He gets up and four mountains get up
-- with him. Then he holds one hand to the sky and pulls it down. The valley lies there without a sound while a new sun stands up behind it. In the end he
-- sits by a ball of black glass, takes his hand off it, and there is the die; he looks at it, and then at us, very pleased with himself.
-- He looks to -Z; most shots stand there and look at him, so the right of the picture is -X. Set: tools/dice_props/VLC.py.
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
local LAVA, PALE = rgb(255, 138, 30), rgb(255, 214, 160)
local HOT = rgb(206, 88, 12) -- lava that glows by itself: neon shows a colour much brighter than it is
local SNOW, STEAM = rgb(196, 210, 240), rgb(190, 176, 186)
local ICE = rgb(66, 77, 106)

local Film = {
	Total = 40.6,
	Scene = "FilmSceneS06",
	Score = "FilmScoreS06",
	Land = 36.2, -- the die is out: a tap before that jumps here
}

-- The shots, by the second they begin.
local VALLEY, EYE, RISE, HANDS, CONES, CALLS, DOME, GIFT = 0, 5.2, 9.6, 14.4, 19.2, 23.8, 29.2, 33.4
local LANDS, OPENS = EYE + 1.5, EYE + 2.12 -- the flake; his eye
local BREAKS, SHAKES = RISE + 0.9, RISE + 1.72 -- out of the snow; shakes it off
local PRESSES = HANDS + 0.86
local ERUPTS = CONES + 2.6
local PULLS = CALLS + 4.5
local SPLITS = GIFT + 1.5 -- his hand comes off the ball

local K = 1.266 -- he is 13 high
local HUGE = 9 -- for the hill he is a part of, and close up
local DIE_SIZE, BALL, BALL_AT = 2.9, 0.8, V3(5, 2.9, -5.8)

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
		if a[name] ~= nil and (type(value) == "number" or typeof(value) == "Color3") then
			out[name] = if type(value) == "number" then a[name] + (value - a[name]) * u else a[name]:Lerp(value, u)
		end
	end
	return out
end

local MOON, RING = rgb(214, 226, 250), rgb(110, 140, 210)
local NIGHT = {
	Sky = rgb(4, 7, 22),
	Glow = rgb(26, 40, 78),
	Ambient = rgb(78, 88, 124),
	Fog = rgb(28, 42, 80),
	Density = 0.12,
	Contrast = 0.04,
	Saturation = 0,
	Bloom = 0.5,
	Cloud = rgb(46, 66, 120),
	Thin = 0.35,
	Dry = true,
}
local DUSK = light(NIGHT, { -- his fire is in the air
	Sky = rgb(12, 9, 26),
	Glow = rgb(120, 48, 34),
	Ambient = rgb(112, 100, 122),
	Fog = rgb(74, 46, 70),
	Cloud = rgb(92, 56, 74),
})
local LIGHT = {
	valley = light(NIGHT, { Moon = { 1, -250, 330, 96, MOON, RING }, Bare = true }),
	eye = light(NIGHT, {
		Sky = rgb(6, 6, 14),
		Glow = rgb(20, 22, 44),
		Ambient = rgb(88, 78, 100),
		Density = 0.02,
		Focus = 22,
		Sharp = 7,
		Blur = 0.45,
		Cloud = false,
	}),
	rise = light(DUSK, { Density = 0.06 }),
	hands = light(NIGHT, { Ambient = rgb(104, 104, 140), Density = 0.05 }),
	cones = light(DUSK, { Glow = rgb(56, 40, 74), Ambient = rgb(112, 98, 126), Density = 0.1 }),
	calls = light(DUSK, {
		Sky = rgb(34, 14, 20),
		Glow = rgb(190, 84, 36),
		Ambient = rgb(140, 100, 112),
		Fog = rgb(130, 56, 36),
		Density = 0.05,
		Cloud = rgb(196, 98, 52),
		Thin = 0,
	}),
	dome = light(NIGHT, {
		Sky = rgb(22, 8, 14),
		Glow = rgb(150, 50, 22),
		Ambient = rgb(70, 52, 74),
		Fog = rgb(96, 36, 24),
		Density = 0.1,
		Cloud = false,
	}),
	gift = light(
		DUSK,
		{ Sky = rgb(8, 6, 14), Glow = rgb(74, 28, 26), Ambient = rgb(104, 84, 104), Density = 0.04, Cloud = false }
	),
}
Film.Light = {
	LIGHT.valley,
	LIGHT.eye,
	LIGHT.rise,
	LIGHT.hands,
	LIGHT.cones,
	LIGHT.calls,
	LIGHT.dome,
	LIGHT.gift,
}

Film.Cast = { "RB16" } -- the figures in it

function Film.Keys(): { string }
	local keys = {}
	for key in Meshes do
		if key:match("^Vlc") then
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
	local below = kit.block(V3(1900, 1, 1900), rgb(150, 165, 200))
	local function world(now, floor: number)
		above.part.Color = now.Sky
		above.put(CF(0, 690, 0))
		below.put(CF(0, floor, 0))
	end
	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end

	-- the land
	local field, plain, hill = kit.piece("VlcField"), kit.piece("VlcPlain"), kit.piece("VlcHill")
	local river = kit.piece("VlcRiver", lit(ICE))
	local high, far = kit.piece("VlcRangeA"), kit.piece("VlcRangeB")
	local more = kit.piece("VlcRangeB")
	local peak, burning = kit.piece("VlcPeak"), kit.piece("VlcPeakGlow", lit(rgb(200, 84, 16)))
	local rocks = { kit.piece("VlcRocks"), kit.piece("VlcRocks") }
	local stones, woods = {}, {}
	for i = 1, 4 do
		stones[i] = kit.piece("VlcStone")
		woods[i] = kit.piece(if i % 2 == 0 then "VlcFirsB" else "VlcFirs")
	end
	local AROUND = turned(0, math.pi, 0)
	local function mountains(down: number) -- as one sees them from the front
		high.put(CF(262, -6 - down, 330), 1.1)
		peak.put(CF(-300, -6 - down, 300), 1.05)
		burning.put(CF(-300, -6 - down, 300), 1.05)
		far.put(CF(-60, -6 - down, 420))
	end
	local function shade(colour: Color3) -- how much light the mountains get
		for _, p in { high, far, more, peak } do
			p.part.Color = colour
		end
	end

	-- him, and him as a part of the hill
	local jagu, giant = kit.actor("RB16", K), kit.actor("RB16", K * HUGE)

	-- the flake and its stone
	local ledge, flake = kit.piece("VlcLedge"), kit.piece("VlcFlake", lit(rgb(110, 90, 84)))

	-- the snow he lies under, and what flies
	local bank = kit.piece("VlcBank")
	local coats = {
		{ kit.piece("VlcCoatR"), "Mantle_R", SHAKES, 1 },
		{ kit.piece("VlcCoatL"), "Mantle_L", SHAKES + 0.24, -1 },
		{ kit.piece("VlcCoatHead"), "Head", SHAKES + 0.46, 0.2 },
	}
	local lumps = {}
	for i = 1, if low then 16 else 40 do
		local a = i * 2.39996
		local out = 3 + 12 * noise(i, 1)
		lumps[i] = {
			piece = kit.piece(if i % 2 == 0 then "VlcLumpA" else "VlcLumpB"),
			from = V3(2.6 * math.cos(a), 1.5 + 1.5 * noise(i, 2), 2.6 * math.sin(a)),
			speed = V3(out * math.cos(a), 15 + 17 * noise(i, 3), out * math.sin(a)),
			size = 0.3 + 1.1 * noise(i, 4) ^ 2,
			spin = V3(5 * noise(i, 5), 6 * noise(i, 6) - 3, 5 * noise(i, 7)),
		}
	end
	local function heap(t: number) -- the lumps lie over him, tremble, and fly
		local s = t - BREAKS
		for i, l in lumps do
			if s < 0 then
				local shiver = 0.12 * ramp(t, RISE, BREAKS) * math.sin(t * 50 + 2 * i)
				local a = i * 2.39996
				local r = 5.4 * math.sqrt((i - 0.5) / #lumps)
				l.piece.put(
					CF(r * math.cos(a), 3.6 - 0.09 * r * r + shiver + 0.5 * ramp(t, RISE, BREAKS), r * math.sin(a))
						* turned(l.spin.X, l.spin.Y, l.spin.Z),
					2.1
				)
			else
				local p = l.from + l.speed * s - V3(0, 24 * s * s, 0)
				if p.Y < 0.2 and s > 0.2 then
					l.piece.hide()
				else
					l.piece.put(CF(p) * turned(l.spin.X * s * 2, l.spin.Y * s, l.spin.Z * s * 2), l.size)
				end
			end
		end
	end

	-- the cracks: seven rings of them, from his hands to the mountains
	local cracks = {}
	for i, after in { 0, 0.1, 0.24, 0.44, 0.72, 1.08, 1.5 } do
		cracks[i] = {
			line = kit.piece(`VlcCrack{i}`, lit(HOT)),
			haze = if low and i > 4 then nil else kit.piece(`VlcHaze{i}`, lit(rgb(214, 96, 30))),
			from = PRESSES + 0.04 + after,
		}
	end
	local function veins(t: number, cool: number, near: number?) -- cool 0..1: the fire goes down again; near = only that many rings
		for i, c in cracks do
			local u = ramp(t, c.from, c.from + 0.16)
			if u <= 0 or i > (near or 9) then
				c.line.hide()
				if c.haze then
					c.haze.hide()
				end
				continue
			end
			local beat = 0.5 + 0.5 * math.sin(3.4 * t - 0.9 * i)
			local flash = 1 - ramp(t, c.from, c.from + 0.6)
			c.line.put(CF(0, 0.12 * flash, 0), V3(0.94 + 0.06 * u, 1, 0.94 + 0.06 * u))
			c.line.part.Transparency = math.max(2 * cool - 1, 0)
			c.line.part.Color = HOT:Lerp(PALE, 0.5 * flash):Lerp(rgb(150, 40, 8), cool * 0.7 + 0.18 * beat)
			if c.haze then
				c.haze.put(CFrame.identity)
				c.haze.part.Transparency = 1 - (0.05 + 0.3 * flash) * u * (1 - cool)
			end
		end
	end

	-- the four mountains that get up with him
	local cones = {}
	for i, c in
		{
			{ V3(23, -0.4, 5), 0.5, 20, 0.5, 1.9 },
			{ V3(-24, -0.4, 3), 0.52, -30, 0.62, 2.0 },
			{ V3(36, -0.4, 66), 1, 75, 0.95, 2.3 },
			{ V3(-38, -0.4, 64), 1, 160, 1.1, 2.45 },
		}
	do
		cones[i] = {
			rock = kit.piece("VlcCone"),
			glow = kit.piece("VlcConeGlow", lit(HOT)),
			at = c[1],
			size = c[2],
			turn = rad(c[3]),
			from = CONES + c[4],
			to = CONES + c[5],
		}
	end

	-- what he calls
	local crust = kit.piece("VlcMeteor", { Material = NEON, Color = rgb(150, 140, 140) }) -- it burns from inside
	local core = kit.block(V3(188, 188, 188), rgb(200, 74, 12), NEON, { Shape = Enum.PartType.Ball })

	-- the ball of black glass
	local bowl = kit.piece("VlcBowl")
	local seams = { kit.piece("VlcSeamsLow", lit(HOT)), kit.piece("VlcSeamsTop", lit(HOT)) }
	local shards = {}
	for i = 1, 12 do
		local centre = Meshes[`VlcShard{i}`].Centre
		shards[i] = {
			piece = kit.piece(`VlcShard{i}`),
			centre = centre * BALL,
			speed = centre.Unit * (4 + 3 * noise(i, 1)) + V3(0, 5, 1),
			spin = V3(8 * noise(i, 2) - 4, 8 * noise(i, 3) - 4, 8 * noise(i, 4) - 4),
		}
	end

	-- light
	local shine = kit.card("SoftGlow", LAVA)
	local flare = kit.card("SoftGlow", LAVA)
	local key, keyAt = kit.lamp(LAVA, 46)
	local back, backAt = kit.lamp(LAVA, 46)

	local TOP = V3(-60, 47, 36) -- the smoke of the hill
	local rowsFx = {
		-- a still night
		{
			VALLEY,
			"Ash",
			V3(-10, 110, -210),
			Color = SNOW,
			Wide = V3(240, 60, 150),
			Scale = 0.9,
			To = EYE,
			N = 2.2,
			Dir = Enum.NormalId.Bottom,
		},
		{ VALLEY, "Steam", TOP, Color = rgb(170, 128, 116), Scale = 2.2, To = EYE, N = 1.4 },
		{ VALLEY, "Embers", TOP, Color = LAVA, Scale = 0.6, To = EYE, N = 0.4 },
		-- close to it
		{
			EYE,
			"Ash",
			V3(2, 13, 14),
			Color = SNOW,
			Wide = V3(30, 2, 14),
			Scale = 0.2,
			To = RISE,
			N = 0.8,
			Dir = Enum.NormalId.Bottom,
		},
		{ LANDS + 0.1, "Steam", V3(5.6, 1.4, 17), Color = STEAM, Scale = 0.3, To = RISE, N = 1 },
		{ LANDS, "Embers", V3(5.6, 0.6, 17), Color = SNOW, Wide = V3(3, 0.2, 1), Scale = 0.1, To = LANDS + 0.4, N = 1 },
		{ OPENS + 1.1, "Embers", V3(-8, 0, 28), Color = LAVA, Wide = V3(12, 4, 2), Scale = 0.3, To = RISE, N = 0.8 },
		-- out of the snow
		{ RISE, "Steam", V3(0, 4, 0), Color = STEAM, Wide = V3(6, 1, 6), Scale = 0.8, To = BREAKS, N = 1.6 },
		{ BREAKS, "Dust", V3(0, 1, 0), Color = SNOW, Scale = 1.1, N = 1.8 },
		{ BREAKS, "Billow", V3(0, 3, 0), Color = SNOW, Wide = V3(9, 3, 9), Scale = 0.7, N = 1.6 },
		{ BREAKS, "Ash", V3(0, 10, 0), Color = SNOW, Wide = V3(18, 6, 12), Scale = 0.5, N = 1.6 },
		{ BREAKS, "Embers", V3(0, 12, 0), Color = LAVA, Scale = 0.6, N = 1 },
		{ BREAKS + 0.2, "Steam", V3(0, 9.4, 0), Color = rgb(196, 140, 120), Scale = 0.7, To = HANDS, N = 1.6 },
		{ SHAKES, "Ash", V3(0, 8, -1), Color = SNOW, Wide = V3(12, 4, 6), Scale = 0.4, To = SHAKES + 0.9, N = 2.4 },
		{
			RISE,
			"Ash",
			V3(0, 16, -4),
			Color = SNOW,
			Wide = V3(40, 4, 24),
			Scale = 0.3,
			To = HANDS,
			N = 0.8,
			Dir = Enum.NormalId.Bottom,
		},
		-- his hands
		{ PRESSES, "Dust", V3(0, 0.6, -5), Color = SNOW, Scale = 1.1, N = 1.4 },
		{ PRESSES, "Slam", V3(0, 0.6, -5), Color = LAVA, Scale = 0.3 },
		{ PRESSES, "Steam", V3(0, 9, -5), Color = rgb(196, 140, 120), Scale = 0.7, To = CONES, N = 1.6 },
		{
			PRESSES + 0.3,
			"Embers",
			V3(0, 0.6, -4),
			Color = LAVA,
			Wide = V3(60, 0.4, 50),
			Scale = 0.5,
			To = CONES,
			N = 2.2,
		},
		{
			PRESSES + 0.7,
			"Steam",
			V3(0, 0.6, 6),
			Color = STEAM,
			Wide = V3(110, 0.4, 80),
			Scale = 1.6,
			To = CONES,
			N = 1.6,
		},
		-- four mountains
		{ CONES, "Embers", V3(0, 0.6, 24), Color = LAVA, Wide = V3(90, 0.4, 50), Scale = 0.5, To = CALLS, N = 1.6 },
		{ CONES, "Steam", V3(0, 13, 0), Color = rgb(196, 140, 120), Scale = 0.7, To = CALLS, N = 1.6 },
		{ ERUPTS, "Wave", V3(0, 0.6, 0), Color = LAVA, Scale = 0.9 },
		{ ERUPTS, "Dust", V3(0, 0.6, 0), Color = SNOW, Scale = 1, N = 0.8 },
		{
			ERUPTS,
			"Ash",
			V3(0, 34, 10),
			Color = LAVA,
			Wide = V3(90, 10, 60),
			Scale = 0.6,
			To = CALLS,
			N = 1.4,
			Dir = Enum.NormalId.Bottom,
		},
		-- the sky
		{ CALLS, "Embers", V3(0, 1, -24), Color = LAVA, Wide = V3(70, 0.4, 40), Scale = 0.5, To = DOME, N = 2 },
		{ CALLS, "Steam", V3(0, 13, 0), Color = rgb(196, 140, 120), Scale = 0.7, To = PULLS - 1, N = 1.6 },
		{
			CALLS + 1.6,
			"Ash",
			V3(0, 60, -70),
			Color = LAVA,
			Wide = V3(160, 30, 90),
			Scale = 1.1,
			To = DOME,
			N = 2.4,
			Dir = Enum.NormalId.Bottom,
		},
		{
			PULLS,
			"Lines",
			V3(0, 90, -110),
			Color = LAVA,
			Wide = V3(170, 2, 80),
			Scale = 1.5,
			To = DOME,
			N = 1,
			Dir = Enum.NormalId.Bottom,
		},
		-- the new sun: at last its wind is here
		{
			DOME + 2.7,
			"Drift",
			V3(0, 40, -230),
			Color = SNOW,
			Wide = V3(120, 40, 2),
			Scale = 1.6,
			To = GIFT,
			N = 3,
			Dir = Enum.NormalId.Front,
		},
		{
			DOME + 2.8,
			"Billow",
			V3(0, 20, -230),
			Color = rgb(120, 66, 58),
			Wide = V3(150, 12, 20),
			Scale = 2.4,
			To = GIFT,
			N = 1.4,
			Dir = Enum.NormalId.Front,
		},
		-- the gift
		{ GIFT, "Embers", V3(0, 0.6, -2), Color = LAVA, Wide = V3(30, 0.4, 14), Scale = 0.24, To = Film.Total, N = 1 },
		{ GIFT + 1.1, "Sparks", BALL_AT, Color = LAVA, Scale = 0.24, N = 0.6 },
		{ SPLITS, "Flash", BALL_AT, Color = LAVA, Scale = 0.5 },
		{ SPLITS, "Halo", BALL_AT, Color = LAVA, Scale = 0.3 },
		{ SPLITS, "Sparks", BALL_AT, Color = LAVA, Scale = 0.5, N = 1.4 },
		{ SPLITS, "Grit", BALL_AT, Color = rgb(60, 54, 66), Scale = 0.4 },
		{ SPLITS + 0.1, "Embers", BALL_AT, Color = LAVA, Wide = V3(4, 1, 4), Scale = 0.3, To = Film.Total, N = 1.2 },
		{ Film.Land, "Nova", BALL_AT + V3(0, 1, 0), Color = LAVA, Scale = 0.22 },
	}
	for _, c in cones do
		local mouth = c.at + V3(0, 30 * c.size, 0)
		local s = c.size
		table.insert(rowsFx, { c.from, "Dust", c.at + V3(0, 1, 0), Color = SNOW, Scale = 2.4 * s, N = 1 })
		table.insert(rowsFx, { c.from + 0.5, "Dust", c.at + V3(0, 1, 0), Color = STEAM, Scale = 2.8 * s, N = 0.8 })
		table.insert(rowsFx, {
			c.from + 0.1,
			"Chunks",
			c.at + V3(0, 3, 0),
			Color = rgb(60, 54, 66),
			Wide = V3(12, 1, 12),
			Scale = 1.2 * s,
			N = 1.6,
		})
		table.insert(rowsFx, { ERUPTS, "Flash", mouth, Color = LAVA, Scale = 1.6 * s })
		table.insert(rowsFx, { ERUPTS, "Bombs", mouth, Color = LAVA, Scale = 0.55 * s, N = 1 })
		table.insert(rowsFx, { ERUPTS, "Fountain", mouth, Color = LAVA, Scale = 0.8 * s, To = CALLS, N = 1.2 })
		table.insert(rowsFx, {
			c.to - 0.5,
			"Steam",
			mouth,
			Color = rgb(206, 150, 134),
			Wide = V3(5, 1, 5) * s,
			Scale = 3.4 * s,
			To = CALLS,
			N = 1.6,
		})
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
	hit(VALLEY + 3.7, 0.15)
	hit(OPENS + 1.1, 0.12)
	hit(BREAKS, 0.8, 0.3, SNOW)
	hit(PRESSES, 1, 0.3, LAVA)
	for i = 1, 4 do
		hit(PRESSES + 0.4 * i, 0.35)
	end
	for _, c in cones do
		hit(c.from, 0.35)
	end
	hit(ERUPTS, 1.1, 0.35, LAVA)
	hit(CALLS + 1.7, 0.3)
	hit(CALLS + 3, 0.45)
	hit(PULLS + 0.05, 1.2)
	hit(DOME + 2.75, 0.9)
	hit(GIFT + 1.1, 0.12)
	hit(SPLITS, 0.4, 0.3, LAVA)
	hit(Film.Land, 0.15, 0.25, LAVA)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function slow(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local FEET = CF(0, -4.2, 0) -- up to his belt in the snow
	giant.stand(CFrame.identity, "FilmSleep", 3)
	local LOOK = CFrame.new(V3(-11, 4.6, 34)) * turned(0, rad(-12), rad(-9)) -- where the eye is, close up
	local eyeOf = giant.bone("Eye").Position
	local EYE_FEET = LOOK * CF(-eyeOf)
	giant.hide()

	local film = {
		{ -- a hill, and a thread of smoke
			from = VALLEY,
			enter = function()
				world(LIGHT.valley, -8)
				field.put(CFrame.identity)
				river.put(CF(0, 0.2, 0))
				river.part.Color = ICE
				hill.put(CF(-60, 0, 40))
				mountains(0)
				shade(WHITE)
				rocks[1].put(CF(60, 16, -262), 1.5)
				rocks[2].put(CF(-62, 14, -258), 1.6)
				woods[1].put(CF(-44, 1, -186) * turned(0, 0.4, 0))
				woods[2].put(CF(64, 5, -176))
				woods[3].put(CF(26, 0, -150) * turned(0, 2, 0))
				woods[4].put(CF(-120, 6, -120) * turned(0, 1, 0))
			end,
			step = function(t)
				local breath = 0.5 + 0.5 * math.sin(t * 1.9)
				local wakes = ramp(t, 3.6, 3.9)
				giant.stand(CF(-60, -60 + 0.8 * ease(wakes), 66), "FilmSleep", 0.4)
				shine(TOP + V3(0, 1, -6), 56 + 24 * wakes, 30 + 14 * wakes, 0, 0.12 + 0.05 * breath + 0.16 * wakes)
				key.Color = LAVA
				keyAt(TOP + V3(0, 4, -12))
				key.Brightness = 0.12 + 0.1 * breath + 0.4 * wakes
				local c = slow(t, 2.4, 5.2)
				cam(
					path({ { -0.3, V3(4, 40, -346) }, { 5.4, V3(-14, 52, -292) } }, c),
					path({ { -0.3, V3(4, 64, 0) }, { 5.4, V3(-26, 58, 0) } }, c),
					path({ { 0, 41 }, { 5.2, 37 } }, c)
				)
			end,
		},
		{ -- a flake falls on a stone
			from = EYE,
			enter = function()
				world(LIGHT.eye, -300)
				ledge.put(CF(8, -1.5, 18))
			end,
			step = function(t)
				local s = t - EYE
				giant.stand(EYE_FEET, "FilmSleep", s)
				local down, melts = ramp(t, EYE, LANDS), ramp(t, LANDS + 0.5, OPENS + 1.5)
				local y = 1.6 + 9 * (1 - down) ^ 1.15
				flake.put(
					CF(5.6 + 1.6 * (1 - down) * math.sin(s * 3.1), y - 1.5 * melts, 17)
						* turned(0.15, 0.9 * (1 - down), 0.5 + 1.4 * (1 - down)),
					2.1 * (1 - 0.8 * melts)
				)
				flake.part.Color = rgb(80, 88, 116):Lerp(rgb(176, 104, 64), ramp(t, LANDS, OPENS + 0.6))
				if melts >= 1 then
					flake.hide()
				end
				local open = 0.4 * ramp(t, OPENS, OPENS + 0.3) + 0.6 * ramp(t, OPENS + 1.05, OPENS + 1.2)
				key.Color = LAVA
				keyAt(LOOK.Position + V3(3, 0, -9))
				key.Brightness = 0.3 * open
				back.Color = LAVA
				backAt(V3(4, -1, 12))
				back.Brightness = 0.08 * ramp(t, LANDS, LANDS + 0.6) + 0.1 * open
				shine(LOOK.Position + V3(0, 0, -3), 34 * open, 22 * open, 0, 0.12 * open)
				local c = slow(s, 2, 4.4)
				Kit.Grade(light(LIGHT.eye, {
					Focus = path({ { 0, 23 }, { 1.8, 23 }, { 2.6, 40 } }, s),
					Sharp = path({ { 1.8, 7 }, { 2.6, 16 } }, s),
				}))
				cam(
					path({ { -0.3, V3(3.4, 5.6, -5.6) }, { 1.6, V3(2, 3.4, -5) }, { 4.6, V3(-0.6, 3, -2.4) } }, c),
					path({ { -0.3, V3(2.4, 5.2, 18) }, { 1.6, V3(-0.4, 2.8, 18) }, { 4.6, V3(-3.2, 2.6, 22) } }, c),
					path({ { 0, 40 }, { 4.4, 38 } }, c)
				)
			end,
		},
		{ -- he gets up
			from = RISE,
			enter = function()
				world(LIGHT.rise, -300)
				hill.put(CF(0, -44.6, 10))
				mountains(30)
				bank.put(CFrame.identity, V3(1.55, 0.72, 1.55))
				stones[1].put(CF(9.5, -0.8, -9) * turned(0, 0.4, 0), 0.32)
				stones[2].put(CF(-11, -1, -8) * turned(0, 2, 0), 0.36)
			end,
			step = function(t)
				local s = t - RISE
				jagu.stand(FEET, "FilmRise", s)
				heap(t)
				for _, c in coats do
					local gone = t - c[3]
					if t < BREAKS - 0.1 or gone > 0.9 then
						c[1].hide()
					else
						gone = math.max(gone, 0)
						c[1].put(
							CF(2.2 * c[4] * gone, -11 * gone * gone, -2 * gone)
								* jagu.on(c[2])
								* turned(0, 0, -0.5 * c[4] * gone),
							K
						)
					end
				end
				local out = ramp(t, BREAKS, BREAKS + 0.3)
				key.Color = PALE
				keyAt(V3(0, 11.4, -5))
				key.Brightness = 0.14 * out + 0.02 * math.sin(t * 11)
				back.Color = LAVA
				backAt(V3(-12, 9, 8))
				back.Brightness = 0.16 * out
				shine(V3(0, 9.4, 1.5), 15 * out, 10 * out, 0, 0.2 * out)
				local c = slow(s, 3, 4.8)
				cam(
					path({
						{ -0.3, V3(4.4, 3.2, -17) },
						{ 0.86, V3(3.6, 3, -16.4) },
						{ 1.4, V3(2.6, 3.4, -20.4) },
						{ 5, V3(-1.8, 3.6, -19) },
					}, c),
					path(
						{ { -0.3, V3(0, 3.6, 0) }, { 0.86, V3(0, 3.8, 0) }, { 1.3, V3(0, 6, 0) }, { 5, V3(0, 5.7, 0) } },
						c
					),
					path({ { 0, 44 }, { 0.86, 42 }, { 1.4, 46 }, { 5, 44 } }, c)
				)
			end,
		},
		{ -- both hands on the ground
			from = HANDS,
			enter = function()
				world(LIGHT.hands, -300)
				plain.put(CFrame.identity)
				woods[1].put(CF(80, 2, 24))
				woods[2].put(CF(-58, 0, 100))
				woods[3].put(CF(66, 0, 96) * turned(0, 2, 0))
				woods[4].put(CF(-100, 0, -34) * turned(0, 1, 0))
				far.put(CF(0, -8, 300))
			end,
			step = function(t)
				local s = t - HANDS
				jagu.stand(CFrame.identity, "FilmHands", s)
				veins(t, 0)
				local hot = ramp(t, PRESSES, PRESSES + 0.1)
				key.Color = LAVA
				keyAt(V3(0, 2.6, -7.5))
				key.Brightness = hot * (0.1 + 0.7 * (1 - ramp(t, PRESSES, PRESSES + 0.6)) + 0.02 * math.sin(t * 9))
				back.Color = LAVA
				backAt(V3(0, 12, -2))
				back.Brightness = 0.05
				shine(V3(0, 1, -6), 34 * hot, 22 * hot, 0, 0.14 * hot)
				local c = slow(s, 3.4, 4.8)
				cam(
					path({
						{ -0.3, V3(8, 5, -19) },
						{ 0.86, V3(7, 6, -20) },
						{ 1.5, V3(4, 21, -27) },
						{ 3, V3(0, 36, -29) },
						{ 5, V3(-2, 45, -34) },
					}, c),
					path(
						{ { -0.3, V3(0, 9, 0) }, { 0.86, V3(0, 6, -2) }, { 1.5, V3(0, 1, -4) }, { 5, V3(0, 0, -2) } },
						c
					),
					path({ { 0, 48 }, { 0.86, 50 }, { 5, 52 } }, c)
				)
			end,
		},
		{ -- and four mountains
			from = CONES,
			enter = function()
				world(LIGHT.cones, -300)
				plain.put(CFrame.identity)
				far.put(CF(20, -14, 330), V3(1.1, 1.25, 1))
				stones[1].put(CF(10.5, -0.6, -15) * turned(0, 0.4, 0), 0.5)
				stones[2].put(CF(-10.5, -0.6, -16) * turned(0, 2, 0), 0.46)
				stones[3].put(CF(13, -0.4, -6) * turned(0, 4, 0), 0.3)
				stones[4].put(CF(-9.5, -0.4, -8) * turned(0, 1, 0), 0.26)
			end,
			step = function(t)
				local s = t - CONES
				jagu.stand(CFrame.identity, "FilmLifts", s)
				veins(t, 0.4 + 0.6 * ramp(s, 0, 2.2), 4)
				local burst = if t > ERUPTS then 1 - ramp(t, ERUPTS, ERUPTS + 0.8) else 0
				for i, c in cones do
					local u = ramp(t, c.from, c.to)
					if u <= 0 then
						continue
					end
					local up = 1 - (1 - u) ^ 1.7
					local shiver = 0.5 * math.sin(t * 47 + i) * (1 - u)
					local cf = CF(c.at + V3(shiver, -34 * c.size * (1 - up), 0)) * turned(0, c.turn, 0)
					c.rock.put(cf, c.size)
					c.glow.put(CF(c.at + V3(shiver, -34 * c.size * (1 - up), 0)), c.size)
					c.glow.part.Color = rgb(140, 50, 8):Lerp(HOT, u):Lerp(PALE, 0.55 * burst)
				end
				key.Color = LAVA
				keyAt(V3(0, 15.6, -4))
				key.Brightness = 0.1 + 0.35 * burst
				back.Color = LAVA
				backAt(V3(0, 3, 12))
				back.Brightness = 0.25 + 0.7 * burst
				shine(V3(0, 13, 1.4), 14, 8, 0, 0.12)
				flare(V3(0, 24, 80), 200, 90, 0, 0.12 * ramp(s, 1, 2.4) + 0.3 * burst)
				local c = slow(s, 3.4, 4.6)
				cam(
					path({ { -0.3, V3(4, 3, -21) }, { 2.4, V3(1, 2.6, -31) }, { 4.8, V3(0, 3, -34.5) } }, c),
					path({ { -0.3, V3(0, 5.4, 0) }, { 2.4, V3(0, 10.4, 0) }, { 4.8, V3(0, 11.2, 0) } }, c),
					path({ { 0, 48 }, { 4.6, 50 } }, c)
				)
			end,
		},
		{ -- he calls something down
			from = CALLS,
			enter = function()
				world(LIGHT.calls, -300)
				above.part.Color = rgb(66, 40, 36) -- neon swallows dark colours, and here one sees it
				hill.put(CF(0, -44.4, 0))
				high.put(CF(-330, -60, -430) * AROUND, 1.1)
				far.put(CF(330, -50, -420) * AROUND, 1.25)
				more.put(CF(0, -70, -560) * AROUND, 1.3)
				stones[1].put(CF(-13, -1.6, 9) * turned(0, 3.4, 0), 0.4)
				stones[2].put(CF(15, -2, 7) * turned(0, 2, 0), 0.46)
				stones[3].put(CF(-23, -2.4, -4) * turned(0, 4, 0), 0.4)
				stones[4].put(CF(24, -2.6, -6) * turned(0, 1, 0), 0.36)
			end,
			step = function(t)
				local s = t - CALLS
				jagu.stand(CF(0, -0.6, 0), "FilmCalls", s)
				local come, fall = ease(ramp(s, 0.7, 4.3)), ramp(t, PULLS + 0.04, DOME) ^ 2
				local at = V3(0, 720, -470):Lerp(V3(4, 322, -380), come):Lerp(V3(8, 170, -380), fall)
				local spin = turned(0.05 * s, 0.5 + 0.06 * s, 0.03 * s)
				crust.put(CF(at) * spin, 2.4)
				core.put(CF(at), 2.4)
				local heat = 0.5 + 0.5 * math.sin(t * 2.3)
				core.part.Color = rgb(196, 70, 10):Lerp(rgb(216, 92, 18), 0.4 * heat + 0.6 * fall)
				flare(V3(at.X, at.Y, at.Z + 30) * 0.92, 900, 760, 0, 0.34 * come + 0.3 * fall)
				local warm = come * 0.8 + 0.2 * fall
				Kit.Grade(mix(light(LIGHT.calls, { Ambient = rgb(84, 74, 112) }), LIGHT.calls, warm))
				key.Color = LAVA
				keyAt(V3(5, 24, -13))
				key.Brightness = 0.9 * warm
				back.Color = LAVA
				backAt(V3(0, 15.6, -3))
				back.Brightness = 0.15
				shine(V3(-0.4, 13, -1), 13, 8, 0, 0.12)
				local c = slow(s, 3, 4.6)
				cam(
					path({
						{ -0.3, V3(-7, 6, 26) },
						{ 2, V3(-5, 3, 33) },
						{ 4.5, V3(-3.4, 1.8, 38) },
						{ 5.6, V3(-3.4, 1.9, 39) },
					}, c),
					path(
						{ { -0.3, V3(0.6, 8, 0) }, { 2, V3(1, 12, 0) }, { 4.5, V3(1, 15, 0) }, { 5.6, V3(1, 13, 0) } },
						c
					),
					path({ { 0, 46 }, { 4.5, 55 }, { 5.4, 57 } }, c)
				)
			end,
		},
		{ -- far away, without a sound
			from = DOME,
			enter = function()
				world(LIGHT.dome, -8)
				field.put(CFrame.identity)
				river.put(CF(0, 0.2, 0))
				high.put(CF(262, -30, 330), V3(1.1, 0.8, 1.1))
				far.put(CF(-60, -10, 420), V3(1, 1.1, 1))
				more.put(CF(-330, -10, 330), V3(1, 1.3, 1))
				rocks[1].put(CF(64, 21, -262), 1.5)
				rocks[2].put(CF(-68, 19, -258), 1.6)
				shade(rgb(112, 92, 108))
				woods[1].put(CF(-44, 1, -186) * turned(0, 0.4, 0))
				woods[2].put(CF(64, 5, -176))
				woods[3].put(CF(26, 0, -150) * turned(0, 2, 0))
				woods[4].put(CF(-86, 3, -200) * turned(0, 1, 0))
			end,
			step = function(t)
				local s = t - DOME
				local grow = 1 - (1 - ramp(s, 0, 3.4)) ^ 3
				local wide = 120 + 1064 * grow
				sky(light(LIGHT.dome, {
					Moon = {
						1,
						-10,
						60 - 288 * grow,
						2 * wide, -- the wall draws it at half its size
						rgb(255, 214, 150):Lerp(rgb(236, 122, 28), ramp(s, 0, 1.6)),
					},
					Bare = true,
				}))
				flare(V3(0, 60, 700), 1.7 * wide, 1.1 * wide, 0, 0.16)
				local warm = ramp(s, 0, 0.5) * (1 - 0.35 * ramp(s, 0.8, 3))
				Kit.Grade(
					mix(LIGHT.dome, light(LIGHT.dome, { Ambient = rgb(96, 62, 64), Fog = rgb(160, 66, 34) }), warm)
				)
				river.part.Color = rgb(60, 34, 44):Lerp(rgb(190, 82, 18), rise(ramp(s, 0.1, 0.9)))
				local gust = ramp(s, 2.7, 3)
				for i = 1, 3 do -- the trees bend when it comes
					local spots = { V3(-44, 1, -186), V3(64, 5, -176), V3(26, 0, -150) }
					woods[i].put(CF(spots[i]) * turned(-0.2 * gust * (1 + 0.3 * math.sin(t * 17 + i)), 0.8 * i, 0))
				end
				local c = slow(s, 2, 4)
				cam(
					path({ { -0.3, V3(-6, 48, -330) }, { 4.4, V3(-6, 46, -346) } }, c),
					path({ { -0.3, V3(-6, 70, 0) }, { 4.4, V3(-6, 68, 0) } }, c),
					path({ { 0, 38 }, { 4.2, 40 } }, c)
				)
			end,
		},
		{ -- look what he has made
			from = GIFT,
			enter = function()
				world(LIGHT.gift, -300)
				plain.put(CF(0, -0.1, 0))
				far.put(CF(0, -30, 300))
				shade(rgb(130, 110, 130))
				stones[1].put(CF(-9, -0.6, -7) * turned(0, 0.4, 0), 0.24)
			end,
			step = function(t)
				local s = t - GIFT
				jagu.stand(CF(0.4, 0, 0) * turned(0, rad(-6), 0), "FilmGift", s)
				local shiver = 0.05 * ramp(s, 0.6, 1.4) * math.sin(t * 60) * (if t < SPLITS then 1 else 0)
				local ball = CF(BALL_AT + V3(shiver, 0, 0)) * turned(0, 1.41, 0) -- its low side is in front
				local after = t - SPLITS
				bowl.put(ball, BALL)
				local heat = 0.25 + 0.2 * math.sin(t * 3) + 0.55 * ramp(s, 0.9, 1.4)
				for i, seam in seams do
					if i == 2 and after > 0 then
						seam.hide()
					else
						seam.put(ball, BALL)
						seam.part.Color = rgb(160, 70, 10)
							:Lerp(HOT, math.min(heat, 1))
							:Lerp(PALE, if after > 0 then 0.35 * (1 - ramp(after, 0, 1)) else 0)
					end
				end
				for _, h in shards do
					if after <= 0 then
						h.piece.put(ball, BALL)
					else
						local p = h.centre + h.speed * after - V3(0, 15 * after * after, 0)
						if p.Y < -4 then
							h.piece.hide()
						else
							h.piece.put(
								ball
									* CF(p)
									* turned(h.spin.X * after, h.spin.Y * after, h.spin.Z * after)
									* CF(-h.centre),
								BALL
							)
						end
					end
				end
				-- the die floats up out of it
				if after > -0.4 then
					local up = ease(ramp(t, SPLITS + 0.1, Film.Land))
					local y = -0.5 + 1.5 * up + 0.12 * math.sin(t * 1.6) * up
					cube:PivotTo(
						stage.origin
							* CF(BALL_AT + V3(0, y, 0))
							* turned(rad(-22), rad(-40) - 2.2 * (1 - up) + 0.1 * math.sin(t * 0.9), 0)
					)
				else
					cube:PivotTo(CF(0, -3000, 0))
				end
				local open = ramp(after, 0, 0.12)
				shine(BALL_AT + V3(0, 0.4, 2), 15, 12, 0, 0.08 * heat + 0.24 * open * (1 - 0.5 * ramp(after, 0.2, 1.4)))
				key.Color = LAVA
				keyAt(BALL_AT + V3(-1.6, 2, -3))
				key.Brightness = 0.06 * heat + 0.16 * open
				back.Color = PALE
				backAt(V3(-5, 12, -10))
				back.Brightness = 0.25
				local c = slow(s, 4.4, 6)
				cam(
					path({
						{ -0.3, V3(6, 5.4, -18.4) },
						{ 1.4, V3(5.2, 5.4, -18.6) },
						{ 2.4, V3(3, 5.6, -20.6) },
						{ 7.4, V3(2.4, 5.6, -20) },
					}, c),
					path({
						{ -0.3, V3(4, 4.8, -4) },
						{ 1.4, V3(3.6, 4.9, -4) },
						{ 2.4, V3(2.4, 5, -4) },
						{ 7.4, V3(2.3, 5, -4) },
					}, c),
					path({ { 0, 40 }, { 1.4, 38 }, { 2.4, 42 }, { 7.2, 41 } }, c)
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
