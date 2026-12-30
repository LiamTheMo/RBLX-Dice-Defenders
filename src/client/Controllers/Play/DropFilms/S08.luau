-- "The King Stands Up": the drop film of S08 (storyboard: docs/DROP_CUTSCENES.md; pictures: Assets/Models/Dice/_overhaul_v3/uruk/S08_film_a.png, _b.png).
-- A king on a throne over a red plain, bored to death, a golden cup in his fingers. An army comes. He drops the cup, and the air swallows it like water:
-- golden ripples, first one, then a sky full of them, and out of every one hangs a treasure of his. One hand falls and the army is gone. Then something
-- as tall as a tower gets up out of the dust, and the fist it brings down hangs in golden chains over his hair. For that one he stands up. He draws the
-- only blade he owns that is not gold, and there is a hole in the sky. He sits down again, gets his cup back out of the air, and looks at us: the last
-- thing that falls out of a ripple is the die. Everything is night and red; the only light is his gold.
-- He looks to -Z, where the army comes from; his left, the hand that acts, is -X. Set: tools/dice_props/THR.py, his treasury: GIL.py and S08.py.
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
local GOLD, PALE = rgb(255, 172, 66), rgb(255, 214, 164)
local HOT = rgb(176, 112, 40) -- gold that glows by itself: neon shows a colour much brighter than it is
local RED, EYE = rgb(255, 44, 52), rgb(210, 20, 24) -- EYE is for Neon, which burns brighter than its colour
local ASH, SMOKE = rgb(92, 52, 50), rgb(150, 74, 60)

local Film = {
	Total = 42,
	Scene = "FilmSceneS08",
	Score = "FilmScoreS08",
	Land = 38.8, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local SIT, ARMY, CUP, WELL, SKY, HAND, RAIN, GIANT, FIST, STANDS, SPLIT, GIFT =
	0, 4.6, 8, 8.95, 11.6, 15.4, 16.9, 20.9, 23.5, 26.9, 31.9, 35.8
local LETS_GO, SINKS = CUP + 0.55, CUP + 2 -- the cup leaves his fingers; it is at the ripple
local FALLS = HAND + 1.17 -- his hand
local STRIKES = RAIN + 1.7 -- the first sword is in the ground
local STOPPED = FIST + 0.6 -- the fist hangs in the chains
local CRACKS = FIST + 2.75
local DRAWS, HIGH = STANDS + 2.75, STANDS + 4.25 -- the blade comes out of its ripple; it points at the sky
local HIT = SPLIT + 1.08
local CAUGHT = GIFT + 1.08
local OPENS = GIFT + 2.05 -- the last ripple

local SEAT = CF(0, 1.15, 0) -- where his feet stand: a step before the throne
local TIP = turned(-math.pi / 2, 0, 0) -- things are modelled upright: point first along the look vector
local PLAIN = -51 -- its height: the top of the tower is 0
local DIE_SIZE, DIE_AT = 4.4, V3(0, 0, -12.4)
local LAST = V3(0, 11.4, -12.4) -- the last ripple
local ARMS =
	{ { "GilSword", 6.06 }, { "GilSpear", 8.25 }, { "GilAxe", 6.47 }, { "GilGlaive", 8.7 }, { "GilTrident", 8.6 } } -- and how long they are
local BLADE, GRIP = 1.15, 3.1 -- the scale of the red blade; from its middle to the hand
local BIG, FAR = 1.1, 1.9 -- the giant: over the throne, and seen from far away
local RIPPLE = V3(-5.6, 8.7, -4.3) -- what he draws the blade from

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
		if a[name] ~= nil and name ~= "Moon" and name ~= "Dry" then
			out[name] = if type(value) == "number" then a[name] + (value - a[name]) * u else a[name]:Lerp(value, u)
		end
	end
	return out
end

local HALO = rgb(255, 92, 40)
local SUN, RIM = rgb(236, 44, 34), rgb(170, 18, 14)
local NIGHT = {
	Sky = rgb(12, 1, 4),
	Glow = rgb(120, 12, 14),
	Ambient = rgb(74, 50, 48),
	Fog = rgb(70, 7, 9),
	Density = 0.06,
	Contrast = 0.04,
	Saturation = 0,
	Bloom = 0.42,
	Cloud = rgb(126, 14, 18),
	Thin = 0.1,
	Dry = true,
}
local FIELD = light(NIGHT, { Glow = rgb(164, 18, 18), Fog = rgb(110, 12, 12), Density = 0.1 }) -- over the plain: red dust, black figures in it
local PIT =
	{ Sky = BLACK, Glow = BLACK, Ambient = rgb(34, 20, 18), Fog = BLACK, Density = 0, Contrast = 0.04, Bloom = 0.6 } -- nothing but the cup
local STORM = light(NIGHT, { -- while the red blade is out
	Sky = rgb(20, 1, 5),
	Glow = rgb(96, 8, 14),
	Ambient = rgb(70, 42, 44),
	Cloud = rgb(150, 14, 20),
})

local LIGHT = {
	sit = light(NIGHT, { Glow = rgb(40, 5, 8), Density = 0.03, Focus = 4.6, Sharp = 2.6, Blur = 0.42 }),
	army = light(FIELD, { Ambient = rgb(46, 24, 24), Density = 0.07, Moon = { 2, -70, 190, 640, SUN, RIM } }),
	cup = light(NIGHT, { Glow = rgb(40, 5, 8), Density = 0.03 }),
	well = PIT,
	sky = light(NIGHT, { Glow = rgb(150, 18, 14), Density = 0.04 }),
	hand = light(NIGHT, { Glow = rgb(80, 9, 10), Density = 0.03, Focus = 9.5, Sharp = 7, Blur = 0.3 }),
	rain = light(FIELD, { Moon = { 2, 20, 110, 460, SUN, RIM } }),
	giant = light(
		FIELD,
		{ Glow = rgb(190, 22, 20), Density = 0.07, Moon = { 2, -610, 90, 300, SUN, RIM }, Bare = true }
	),
	fist = light(NIGHT, { Glow = rgb(60, 6, 9), Density = 0.03 }),
	stands = light(NIGHT, { Density = 0.03 }),
	split = light(
		STORM,
		{ Glow = rgb(150, 16, 18), Density = 0.05, Moon = { 4, -560, 50, 240, SUN, RIM }, Bare = true }
	),
	gift = light(NIGHT, { Glow = rgb(70, 8, 11), Density = 0.03 }),
}
Film.Light = {
	LIGHT.sit,
	LIGHT.army,
	LIGHT.cup,
	LIGHT.well,
	LIGHT.sky,
	LIGHT.hand,
	LIGHT.rain,
	LIGHT.giant,
	LIGHT.fist,
	LIGHT.stands,
	LIGHT.split,
	LIGHT.gift,
}

Film.Cast = { "RB10" } -- the figures in it

function Film.Keys(): { string }
	local keys = { "GilBlade", "GilRing", "UrkHillsB" }
	for key in Meshes do
		if key:match("^Thr") then
			table.insert(keys, key)
		end
	end
	for _, arm in ARMS do
		table.insert(keys, arm[1])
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
	local above = kit.block(V3(1900, 1, 1900), NIGHT.Sky, NEON) -- close the set: the walls of the sky end there
	local below = kit.block(V3(1900, 1, 1900), BLACK)
	local land = kit.block(V3(1800, 2, 1800), rgb(58, 14, 14))
	local wet = kit.skin(land, "Water", 90) -- from far away the plain shines like black water
	wet.Color3 = rgb(190, 30, 26)

	local hills = {}
	for i = 1, 3 do
		hills[i] = kit.piece("UrkHillsB", { Color = rgb(52, 8, 10), TextureID = "" })
	end
	local function range() -- dark hills where the plain ends
		for i, h in hills do
			h.put(CF(520 * (i - 2), PLAIN - 4, -820) * turned(0, 0, 0), V3(1.25, if i == 2 then 1.1 else 1.7, 1))
		end
	end

	local function lit(colour: Color3)
		return { Material = NEON, Color = colour, TextureID = "" }
	end

	-- the tower: throne, step and landing, bowls of fire, flags
	local fixed = {
		{ kit.piece("ThrTower"), CFrame.identity },
		{ kit.piece("ThrThrone"), CFrame.identity },
		{ kit.block(V3(5.6, 0.95, 3.7), rgb(214, 150, 40)), CF(0, 0.48, -3.55) },
		{ kit.block(V3(4.8, 0.2, 3.1), rgb(150, 18, 34)), CF(0, 1.05, -3.45) },
		{ kit.block(V3(12.8, 1.2, 8.4), rgb(96, 22, 34)), CF(0, -0.63, -12.6) },
		{ kit.block(V3(13.2, 0.5, 8.8), rgb(214, 150, 40)), CF(0, -0.5, -12.6) },
	}
	for side = -1, 1, 2 do
		table.insert(fixed, { kit.piece("ThrBowl"), CF(12.2 * side, 1.4, -6.2) })
	end
	local fires, flags = {}, {}
	for side = -1, 1, 2 do
		table.insert(fires, { kit.piece("ThrBowlFire", lit(rgb(206, 104, 26))), 12.2 * side })
		table.insert(flags, { kit.piece("ThrFlag"), 12.6 * side, kit.piece("ThrPole") })
	end
	local function tower()
		for _, s in fixed do
			s[1].put(s[2])
		end
	end
	local function weather(t: number, wind: number, bare: boolean?) -- what moves up here all the time; wind 0..1; bare = without his flags
		for i, f in fires do
			local q = 1 + 0.12 * math.sin(t * 9 + i)
			f[1].put(CF(f[2], 1.4, -6.2) * turned(wind * 0.5, t * 2.2 + i, 0), V3(1, q, 1))
		end
		for i, f in flags do
			if bare then
				continue
			end
			f[3].put(CF(f[2], 0, 9))
			f[1].put(
				CF(f[2], 20.6, 9)
					* turned(rad(8 + 46 * wind + 7 * math.sin(t * 2.6 + i)), rad(9 * math.sin(t * 1.9 + 2 * i)), 0)
			)
		end
	end

	-- the army: near ranks, one by one, and far masses
	local ranks = {}
	for i = 1, if low then 12 else 24 do
		ranks[i] = {
			body = kit.piece("ThrRank"),
			eyes = kit.piece("ThrRankEyes", lit(EYE)),
			at = V3(-40.5 + 27 * ((i - 1) % 4) + 3 * math.sin(i * 1.7), PLAIN, -106 - 18.5 * math.floor((i - 1) / 4)),
		}
	end
	local function rank(i: number, at: Vector3, turn: CFrame?)
		local cf = CF(at) * (turn or CFrame.identity)
		ranks[i].body.put(cf)
		ranks[i].eyes.put(cf)
	end
	local AHEAD = turned(0, math.pi, 0) -- they look at him: +Z
	local hosts = {}
	for i = 1, if low then 15 else 30 do
		local side, far = (i - 1) % 5 - 2, math.floor((i - 1) / 5)
		hosts[i] = {
			kit.piece("ThrHost"),
			kit.piece("ThrHostEyes", lit(EYE)),
			V3(98 * side + 9 * math.sin(i * 2.1), PLAIN - 0.4, -246 - 62 * far),
		}
	end
	local function host(at: CFrame?, march: number?)
		for i, h in hosts do
			local cf = (at or CFrame.identity)
				* CF(h[3] + V3(0, 0.4 * math.sin((march or 0) * 7 + i), march or 0))
				* AHEAD
			h[1].put(cf)
			h[2].put(cf)
		end
	end
	local banners = {}
	for i = 1, 8 do
		banners[i] = kit.piece("ThrWarFlag")
	end

	-- his ripples lie in the sky, over the throne and far behind it; out of each hangs a weapon
	local gates = {}
	local COUNT = if low then 18 else 44
	for n = 1, COUNT do
		local kind = ARMS[if n == 1 then 1 else (n * 2) % #ARMS + 1]
		local at, size = V3(0, 66, -12), 9 -- the first one is the largest, right over him
		if n > 1 then
			local q, a = math.sqrt((n - 0.6) / COUNT), n * 2.39996
			at = V3(250 * q * math.cos(a), 52 + 12 * noise(n, 1), 104 + 200 * q * math.sin(a))
			if math.abs(at.X) < 62 and at.Z < 60 then -- the middle belongs to the first one
				at += V3(62 * (if at.X < 0 then -1 else 1), 0, 0)
			end
			size = 3.2 + 2.2 * noise(n, 2)
		end
		gates[n] = {
			ripple = kit.ripple(),
			arm = kit.piece(kind[1], lit(HOT)),
			long = kind[2],
			size = size,
			cf = CFrame.lookAlong(at, V3(0, -1, 0), V3(0, 0, 1)),
			from = if n == 1 then SKY + 0.15 else SKY + 0.35 + 2.3 * (n / COUNT) ^ 0.62 + 0.15 * noise(n, 5), -- the first ones slowly, then more and more
		}
	end
	-- open 0..1, out 0..1 = how far the weapon hangs out
	local function gate(n: number, t: number, open: number, out: number)
		local g = gates[n]
		if open < 0.02 then
			g.ripple.hide()
			g.arm.hide()
			return
		end
		local pulse = 1 + 0.03 * math.sin(t * 3 + n)
		g.ripple.put(g.cf * turned(0, 0, 0.25 * t * (if n % 2 == 0 then 1 else -1)), g.size * open * pulse)
		if out > 0.01 then
			local big = 0.72 * g.size
			g.arm.put(g.cf * CF(0, 0, -0.5 * g.long * big * out) * TIP, V3(big, big * out, big))
		else
			g.arm.hide()
		end
	end
	local function treasury(t: number, out: number?) -- all of it, as it opens
		for n, g in gates do
			local since = t - g.from
			gate(n, t, if since > 0 then pop(since / 0.7) else 0, (out or 1) * rise(ramp(since, 0.4, 1.3)))
		end
	end

	-- what they fly to
	local shots = {}
	local streaks = {}
	for n, g in gates do
		local target = ranks[(n - 1) % #ranks + 1]
		local to = target.at + V3(15 * (noise(n, 6) - 0.5), 0, 9 * (noise(n, 7) - 0.5))
		local from = to + V3(36 * (noise(n, 8) - 0.5), 92, 108)
		shots[n] = {
			from = from,
			to = to,
			at = if n == 1 then STRIKES else STRIKES + 0.18 + 1.75 * ((n * 0.618) % 1), -- the second it lands
			size = 1.5 + 0.5 * noise(n, 9),
			long = g.long,
		}
		streaks[n] = kit.block(V3(0.6, 0.6, 40), HOT, NEON, { Transparency = 0.5 })
	end
	shots[1].to = V3(4, PLAIN, -222)
	local first = kit.piece("GilSword") -- the one we ride on: close enough to see that it is made
	for i, r in ranks do
		r.gone = math.huge
		for n, s in shots do
			if (n - 1) % #ranks + 1 == i then
				r.gone = math.min(r.gone, s.at)
			end
		end
	end
	local LEAD = { -- low over their heads, towards the sun
		{ 0, V3(-6, PLAIN + 40, -52) },
		{ 0.5, V3(-4, PLAIN + 19, -98) },
		{ 1.25, V3(1, PLAIN + 13, -176) },
		{ 1.7, V3(4, PLAIN + 1, -222) },
	}
	local function lead(s: number): (Vector3, Vector3) -- the first sword: where, and which way
		local p = path(LEAD, s)
		return p, (path(LEAD, s + 0.03) - path(LEAD, s - 0.03)).Unit
	end

	-- the giant
	local giant = {
		body = kit.piece("ThrGiant"),
		glow = kit.piece("ThrGiantGlow", lit(rgb(196, 26, 20))),
		head = kit.piece("ThrGiantHead"),
		eye = kit.piece("ThrGiantEye", lit(rgb(255, 40, 30))),
		upper = { kit.piece("ThrGiantArm"), kit.piece("ThrGiantArm") },
		fore = { kit.piece("ThrGiantFore"), kit.piece("ThrGiantFore") },
	}
	-- one arm: from the shoulder to the middle of the fist, the elbow pushed towards `pole`
	local function limb(side: number, s: Vector3, f: Vector3, pole: Vector3, big: number)
		local upper, fore = 38 * big, 30 * big
		local way = f - s
		local d = math.min(way.Magnitude, upper + fore - 0.5)
		local dir = way.Unit
		local x = (upper * upper - fore * fore + d * d) / (2 * d)
		local h = math.sqrt(math.max(upper * upper - x * x, 0))
		local out = (pole - dir * pole:Dot(dir)).Unit
		local elbow = s + dir * x + out * h
		giant.upper[side].put(CFrame.lookAt(s, elbow) * TIP, big)
		giant.fore[side].put(CFrame.lookAt(elbow, s + dir * d) * TIP, big)
	end
	-- his swords stick in its back like needles: where (studs of the giant at scale 1), how they lean, how big
	local NEEDLES = {
		{ V3(-27, 88, 1), 34, 1.9 },
		{ V3(-19, 91, 4), 14, 2.6 },
		{ V3(-12, 90, 8), -6, 1.8 },
		{ V3(20, 92, 4), -16, 2.7 },
		{ V3(27, 87, 2), -30, 2 },
		{ V3(33, 80, 0), -48, 1.7 },
		{ V3(-33, 79, 2), 56, 1.7 },
		{ V3(12, 88, 9), 9, 1.6 },
	}
	-- up 0..1 = how far it has got up; nod, lean = its head, all of it, forward, in degrees; right, left = its fists
	local function stands(p)
		local big = p.big or BIG
		local base = p.at + V3(0, -112 * big * (1 - p.up), 0)
		local cf = CF(base) * AHEAD * turned(rad(-(p.lean or 0)), 0, 0)
		giant.body.put(cf, big)
		giant.glow.put(cf, big)
		local neck = cf * CF(0, 80 * big, -4 * big) * turned(rad(-p.nod), 0, 0)
		giant.head.put(neck, big)
		giant.eye.put(neck, big)
		local over = base - p.at
		limb(1, (cf * CF(-21 * big, 77 * big, 0)).Position, p.right + over, V3(1, -0.3, -0.4), big)
		limb(2, (cf * CF(21 * big, 77 * big, 0)).Position, p.left + over, V3(-1, -0.6, -0.4), big)
		local fade = p.fade or 0
		for _, one in { giant.body, giant.head, giant.upper[1], giant.upper[2], giant.fore[1], giant.fore[2] } do
			one.part.Transparency = fade
		end
		giant.glow.part.Transparency, giant.eye.part.Transparency = fade, fade
		for i, n in NEEDLES do
			local arm = gates[i + 1].arm
			if fade < 0.9 then
				arm.put(cf * CF(n[1] * big) * turned(rad(-12), 0, math.pi + rad(n[2])), n[3] * big)
			else
				arm.hide()
			end
		end
	end
	local function gone()
		for _, p in { giant.body, giant.glow, giant.head, giant.eye } do
			p.hide()
		end
		for i = 1, 2 do
			giant.upper[i].hide()
			giant.fore[i].hide()
		end
	end
	local NEAR = V3(0, PLAIN - 1, -78) -- where it stands: in front of the throne, and seen from far away
	local AWAY = V3(0, PLAIN - 1, -150)
	local HANGS = V3(1, 24.8, -7) -- where the fist is stopped
	local LEFT_FIST = V3(-46, -8, -52)

	-- the chains that stop it: each out of a ripple of its own
	local chains = {}
	for i, p in
		{
			V3(37, 22, 6),
			V3(-37, 21, 4),
			V3(28, 47, 12),
			V3(-27, 49, 10),
			V3(8, 60, 14),
			V3(-34, 36, -20),
			V3(36, 38, -18),
			V3(-16, 34, 24),
			V3(18, 33, 24),
			V3(-40, 8, -14),
			V3(40, 9, -12),
		}
	do
		if not (low and i > 6) then
			local way = HANGS - p
			chains[i] = {
				chain = kit.piece("ThrLongChain"),
				ripple = kit.ripple(),
				from = p,
				long = way.Magnitude - 7.5,
				cf = CFrame.lookAt(p, HANGS),
				face = CFrame.lookAt(p, HANGS:Lerp(V3(0, 2, -14), 0.6)), -- half towards us, or we see only its edge
			}
		end
	end

	-- his things
	local king = kit.actor("RB10")
	local cup = kit.piece("ThrCup")
	local blade, rings = kit.piece("GilBlade"), {}
	for i = 1, 3 do
		rings[i] = kit.piece("GilRing", lit(HOT))
	end
	local loose = {} -- three ripples of their own: for the cup, for the blade, for the die
	for i = 1, 3 do
		loose[i] = kit.ripple()
	end
	local stones = {}
	for i = 1, if low then 8 else 18 do
		stones[i] = kit.piece(if i % 2 == 0 then "ThrStones" else "ThrStonesB")
	end
	-- the red storm: ribbons that wind up from the tower round the giant, and the hole they tear into the sky
	local swirl, swirl2, hole = kit.disc("Swirl"), kit.disc("Swirl"), kit.disc("Hole", 0)
	local ribbons = {}
	for i = 1, if low then 2 else 4 do
		ribbons[i] = kit.stream(if low then 14 else 26)
	end
	local steps = {} -- the dark stairs beside the falling cup
	for i = 1, 3 do
		steps[i] = {
			kit.block(V3(9, 1.5, 9), rgb(46, 10, 13)),
			kit.block(V3(9, 0.05, 0.05), rgb(120, 22, 10), NEON),
			kit.block(V3(0.05, 0.05, 9), rgb(120, 22, 10), NEON),
			CF(-7.6 - 1.7 * (i - 1), -0.4 + 1.5 * i, 5.4 + 1.2 * (i - 1)),
		}
	end

	local function palm(): Vector3 -- the middle of his left hand
		return (king.on("Hand_L") * CF(-2.6, 4.35, -0.35)).Position
	end
	local function hold(length: number): CFrame -- the red blade in his left hand; length 0..1 = how much of it is out
		return king.on("Hand_L") * CF(-2.65, 4.3, -0.35) * TIP * CF(0, GRIP * BLADE * length, 0)
	end
	local function turning(cf: CFrame, t: number, size: number) -- the three rings round it
		for i, r in rings do
			if size < 0.02 then
				r.hide()
			else
				r.put(
					cf
						* CF(0, (2.1 * i - 3.1) * BLADE, 0)
						* turned(0, t * (5 + 2.5 * i) * (if i == 2 then -1 else 1), 0),
					(1.3 - 0.18 * i) * size
				)
			end
		end
	end

	-- light
	local shine = kit.card("SoftGlow", GOLD)
	local flare = kit.card("SoftGlow", RED)
	local key, keyAt = kit.lamp(PALE, 46)
	local back, backAt = kit.lamp(HALO, 46)

	local rowsFx = {
		-- warm air over the tower, all the time
		{
			SIT,
			"Embers",
			V3(-2, 0.5, -8),
			Color = GOLD,
			Wide = V3(30, 1, 16),
			Scale = 0.22,
			To = HAND,
			N = 0.8,
		},
		{
			SIT,
			"Drift",
			V3(-26, 7, 0),
			Color = HALO,
			Wide = V3(2, 12, 40),
			Scale = 0.35,
			To = ARMY,
			N = 0.6,
			Dir = Enum.NormalId.Right,
		},
		-- the plain moves
		{ ARMY, "Smoke", V3(0, PLAIN, -190), Color = SMOKE, Wide = V3(260, 2, 120), Scale = 1.5, To = CUP, N = 0.9 },
		{ ARMY, "Embers", V3(0, -30, -110), Color = HALO, Wide = V3(160, 30, 60), Scale = 0.8, To = CUP, N = 1 },
		-- the cup and the air
		{ SINKS, "Halo", V3(0, 0.6, 0), Color = GOLD, Scale = 0.09 },
		{ SINKS, "Embers", V3(0, 0.1, 0), Color = GOLD, Wide = V3(3, 0.2, 3), Scale = 0.2, To = SKY, N = 1 },
		{ SKY, "Embers", V3(0, 24, 0), Color = GOLD, Wide = V3(120, 60, 60), Scale = 0.7, To = RAIN, N = 1.4 },
		-- his hand falls
		{ FALLS, "Halo", V3(-3, 8, -4.5), Color = GOLD, Scale = 0.2 },
		{ FALLS, "Embers", V3(0, 6, 10), Color = GOLD, Wide = V3(40, 20, 10), Scale = 0.6, To = RAIN, N = 2 },
		{
			RAIN,
			"Lines",
			V3(-4, 26, 34),
			Color = PALE,
			Wide = V3(40, 24, 2),
			Scale = 0.35,
			To = RAIN + 1.2,
			N = 0.6,
			Dir = Enum.NormalId.Front,
		},
		{ STRIKES, "Slam", V3(4, PLAIN + 0.5, -222), Color = GOLD, Scale = 1.6 },
		{ RAIN + 0.3, "Slam", V3(-44, PLAIN + 0.5, -190), Color = HALO, Scale = 1.3 },
		{ RAIN + 0.55, "Slam", V3(38, PLAIN + 0.5, -230), Color = GOLD, Scale = 1.5 },
		{ RAIN + 0.85, "Slam", V3(-28, PLAIN + 0.5, -270), Color = HALO, Scale = 1.7 },
		{ RAIN + 1.15, "Slam", V3(52, PLAIN + 0.5, -300), Color = GOLD, Scale = 1.7 },
		{
			STRIKES + 0.3,
			"Smoke",
			V3(0, PLAIN, -150),
			Color = SMOKE,
			Wide = V3(120, 2, 90),
			Scale = 1.4,
			To = GIANT,
			N = 1.2,
		},
		{
			STRIKES + 0.2,
			"Embers",
			V3(0, PLAIN + 2, -150),
			Color = GOLD,
			Wide = V3(120, 2, 90),
			Scale = 1.2,
			To = GIANT,
			N = 2.2,
		},
		-- something gets up
		{
			GIANT,
			"Smoke",
			V3(0, PLAIN + 6, -92),
			Color = SMOKE,
			Wide = V3(240, 6, 60),
			Scale = 3.6,
			To = FIST,
			N = 2.2,
		},
		{ GIANT + 0.15, "Dust", V3(0, PLAIN + 4, -110), Color = SMOKE, Wide = V3(120, 4, 40), Scale = 6, N = 2 },
		{ GIANT + 0.4, "Chunks", V3(0, -10, -130), Color = ASH, Wide = V3(120, 40, 20), Scale = 4, N = 2 },
		{ GIANT + 1.1, "Chunks", V3(0, 40, -130), Color = ASH, Wide = V3(110, 50, 20), Scale = 4, N = 1.6 },
		{
			GIANT,
			"Ash",
			V3(0, 40, -40),
			Color = ASH,
			Wide = V3(120, 30, 70),
			Scale = 1.4,
			To = SPLIT,
			N = 1.8,
			Dir = Enum.NormalId.Bottom,
		},
		-- the fist, the chains
		{ STOPPED, "Slam", HANGS + V3(0, -9, 0), Color = GOLD, Scale = 0.9 },
		{ STOPPED, "Sparks", HANGS, Color = GOLD, Wide = V3(18, 14, 14), Scale = 1.3, N = 1.8 },
		{ STOPPED, "Dust", V3(0, 0.6, -5), Color = SMOKE, Wide = V3(18, 1, 14), Scale = 1.1, N = 1.3 },
		{
			STOPPED + 0.05,
			"Grit",
			HANGS + V3(0, -8, 0),
			Color = ASH,
			Wide = V3(14, 1, 10),
			Scale = 0.6,
			To = STANDS,
			N = 1,
			Dir = Enum.NormalId.Bottom,
		},
		{ CRACKS, "Strike", V3(-8, 24, -9), Color = GOLD, Scale = 0.6 },
		{ CRACKS, "Sparks", V3(-8, 24, -9), Color = PALE, Scale = 0.7 },
		-- he stands
		{ STANDS + 0.2, "Sparks", HANGS, Color = GOLD, Wide = V3(18, 10, 10), Scale = 1.2, N = 1.4 },
		{ STANDS + 0.95, "Dust", V3(0, 1.3, -4), Color = SMOKE, Scale = 0.5, N = 0.8 },
		{ DRAWS - 0.35, "Sparks", RIPPLE, Color = GOLD, Scale = 0.5, N = 0.6 },
		{ DRAWS, "Embers", RIPPLE, Color = RED, Wide = V3(1, 4, 4), Scale = 0.35, To = SPLIT, N = 1.4 },
		{ HIGH, "Halo", V3(-4.4, 13, -5), Color = RED, Scale = 0.3 },
		{ DRAWS + 0.6, "Embers", V3(0, 1, -5), Color = RED, Wide = V3(34, 1, 28), Scale = 0.6, To = SPLIT, N = 2.2 },
		{ HIGH - 0.2, "Inward", V3(-4.4, 14, -5), Color = RED, Scale = 0.4, To = SPLIT, N = 1.2 },
		-- the swing: from far away
		{ SPLIT, "Embers", V3(-6, 12, -6), Color = RED, Wide = V3(20, 20, 20), Scale = 1.2, To = HIT, N = 1.4 },
		{ HIT, "Nova", V3(0, 12, -12), Color = RED, Scale = 2.4 },
		{ HIT + 0.35, "Chunks", V3(0, 40, -140), Color = ASH, Wide = V3(60, 90, 40), Scale = 6, N = 3 },
		{ HIT + 0.4, "Dust", V3(0, PLAIN + 4, -140), Color = SMOKE, Wide = V3(90, 4, 80), Scale = 8, N = 2 },
		{ HIT + 0.8, "Chunks", V3(0, 20, -140), Color = ASH, Wide = V3(80, 130, 40), Scale = 6, N = 2.6 },
		{
			HIT + 0.7,
			"Ash",
			V3(0, 90, -110),
			Color = HALO,
			Wide = V3(160, 60, 200),
			Scale = 3.4,
			To = GIFT,
			N = 2.4,
			Dir = Enum.NormalId.Bottom,
		},
		-- the gift
		{
			GIFT,
			"Ash",
			V3(0, 22, -8),
			Color = rgb(255, 150, 96),
			Wide = V3(50, 6, 34),
			Scale = 0.3,
			To = Film.Total,
			N = 1.1,
			Dir = Enum.NormalId.Bottom,
		},
		{ GIFT, "Embers", V3(0, 0.6, -10), Color = GOLD, Wide = V3(34, 1, 20), Scale = 0.24, To = Film.Total, N = 0.9 },
		{ CAUGHT - 0.55, "Halo", V3(-3.1, 11.4, -3.2), Color = GOLD, Scale = 0.08 },
		{ CAUGHT, "Halo", V3(-3.1, 7, -3.2), Color = GOLD, Scale = 0.06 },
		{
			OPENS + 0.1,
			"Embers",
			LAST,
			Color = GOLD,
			Wide = V3(5, 1, 5),
			Scale = 0.3,
			To = Film.Land,
			N = 1.4,
			Dir = Enum.NormalId.Bottom,
		},
		{ Film.Land, "Nova", DIE_AT + V3(0, 1.4, 0), Color = GOLD, Scale = 0.3 },
		{ Film.Land, "Dust", DIE_AT + V3(0, 0.4, 0), Color = SMOKE, Scale = 0.6, N = 0.6 },
		{ Film.Land, "Coins", DIE_AT + V3(0, 1.6, 0), Color = GOLD, Scale = 0.5 },
		{ Film.Land + 0.5, "Dome", DIE_AT + V3(0, 3, 0), Color = RED, Scale = 0.34, N = 0.7 },
	}
	for i, r in ranks do -- where a rank goes up in ash
		local at = r.at + V3(0, 3, 0)
		table.insert(rowsFx, { r.gone, "Dust", at, Color = ASH, Wide = V3(18, 2, 8), Scale = 1.6, N = 0.7 })
		table.insert(rowsFx, { r.gone, "Sparks", at, Color = GOLD, Scale = 1.5, N = 0.7 })
		if i % 2 == 0 then
			table.insert(rowsFx, { r.gone, "Chunks", at, Color = ASH, Wide = V3(14, 4, 8), Scale = 1.3, N = 0.8 })
		end
		if i % 4 == 0 then
			table.insert(rowsFx, { r.gone + 0.02, "Flash", at, Color = GOLD, Scale = 1.4 })
		end
	end
	local particles = Fx.Build(stage, rowsFx)

	-- the die
	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), Film.Land + 0.5)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), Film.Land + 0.8)
	for i = 0, 3 do -- ten thousand feet
		stage.at(ARMY + 0.7 + 0.75 * i, function()
			stage.shake(0.12)
		end)
	end
	stage.at(FALLS, function()
		stage.shake(0.2)
	end)
	stage.at(STRIKES, function()
		stage.flash(PALE, 0.35, 0.25)
		stage.shake(0.9)
	end)
	for i = 1, 4 do
		stage.at(STRIKES + 0.4 * i, function()
			stage.shake(0.45)
		end)
	end
	stage.at(GIANT + 0.2, function()
		stage.shake(0.8)
	end)
	stage.at(STOPPED, function()
		stage.flash(PALE, 0.5, 0.25)
		stage.shake(1.1)
	end)
	stage.at(CRACKS, function()
		stage.shake(0.2)
	end)
	stage.at(HIGH, function()
		stage.shake(0.4)
	end)
	stage.at(HIT, function()
		stage.flash(rgb(255, 214, 200), 0.85, 0.5)
		stage.shake(1.4)
	end)
	stage.at(HIT + 0.7, function()
		stage.shake(0.8)
	end)
	stage.at(Film.Land, function()
		stage.flash(GOLD, 0.35, 0.3)
		stage.shake(0.3)
	end)

	local cam = stage.camera
	-- Reduced motion: the camera stands in the middle of its move.
	local function slow(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end
	local function ground(now)
		above.part.Color = now.Sky
		above.put(CF(0, 690, 0))
		below.put(CF(0, -690, 0))
		land.put(CF(0, PLAIN - 1, 0))
		wet.Transparency = 1
	end
	local function held(cf: Vector3, tilt: number) -- the cup under his fingers
		cup.put(CF(cf + V3(0, -1.85, -0.1)) * turned(tilt, 0, tilt * 0.6))
	end
	local function drawn(t: number): number -- how much of the blade is out
		return path({ { 0, 0.08 }, { 0.7, 0.78 }, { 0.95, 0.8 }, { 1.3, 1 } }, t - DRAWS)
	end

	local film = {
		{ -- a cup, and who holds it
			from = SIT,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				weather(t, 0.1, true)
				king.stand(SEAT, "FilmSit", t)
				held(palm(), 0.2 + 0.09 * math.sin(t * 1.7))
				key.Color = PALE
				keyAt(V3(-9, 9.5, -9))
				key.Brightness = 0.6
				back.Color = HALO
				backAt(V3(6, 10, 1))
				back.Brightness = 0.8
				local c = slow(t, 1.8, 4.6)
				cam(
					path({ { -0.3, V3(-5.2, 5.4, -7.2) }, { 2.2, V3(-5.4, 5.9, -8) }, { 5, V3(-6, 6.6, -9.4) } }, c),
					path({ { -0.3, V3(-4, 5, -2.6) }, { 2.2, V3(-2.6, 6.5, -1.6) }, { 5, V3(-2.2, 7, -1.2) } }, c),
					path({ { 0, 40 }, { 2.2, 48 }, { 5, 50 } }, c)
				)
			end,
		},
		{ -- what comes over the plain
			from = ARMY,
			enter = function()
				ground(FIELD)
				tower()
				range()
			end,
			step = function(t)
				local s = t - ARMY
				weather(t, 0.15, true)
				king.stand(SEAT, "FilmSit", t)
				held(palm(), 0.05 * math.sin(t * 1.7))
				host(CFrame.identity, 2.4 * s)
				for i, r in ranks do
					rank(i, r.at + V3(0, 0.35 * math.sin(s * 8 + i), 2.4 * s - 10), AHEAD)
				end
				for i, b in banners do
					b.put(
						CF(-92 + 26 * i, PLAIN, -150 - 34 * (i % 3) + 2.4 * s)
							* turned(0, 0.3 * math.sin(i), 0.04 * math.sin(t * 3 + i)),
						1.5
					)
				end
				key.Color = GOLD
				keyAt(V3(0, 16, -24))
				key.Brightness = 0.9
				back.Color = RED
				backAt(V3(0, 12, 14))
				back.Brightness = 0
				local c = slow(s, 1.8, 3.4)
				cam(
					path({ { -0.3, V3(-11, 11.4, 21) }, { 3.7, V3(-13.5, 13.4, 27) } }, c),
					path({ { -0.3, V3(-11, 10.6, -80) }, { 3.7, V3(-13.5, 11, -80) } }, c),
					path({ { 0, 47 }, { 3.7, 49 } }, c)
				)
			end,
		},
		{ -- he lets it go
			from = CUP,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				local s = t - CUP
				weather(t, 0.05, true)
				king.stand(SEAT, "FilmLetGo", s + 0.05)
				local fall = math.max(t - LETS_GO, 0)
				held(palm() + V3(0, -13 * fall * fall, 0), 0.2 + 0.9 * fall)
				key.Color = PALE
				keyAt(V3(-9, 9.5, -9))
				key.Brightness = 0.6
				back.Color = HALO
				backAt(V3(4, 8, 1))
				back.Brightness = 0.6
				cam(
					path({ { -0.2, V3(-6.4, 5.2, -8.4) }, { 1, V3(-6.4, 4.8, -8.4) } }, s),
					path({ { -0.2, V3(-3, 4.9, -3) }, { 0.55, V3(-3, 4.8, -3) }, { 1, V3(-3, 4.1, -3) } }, s),
					42
				)
			end,
		},
		{ -- the air is water
			from = WELL,
			enter = function()
				for _, step in steps do
					step[1].put(step[4])
					step[2].put(step[4] * CF(0, 0.75, -4.5))
					step[3].put(step[4] * CF(4.5, 0.75, 0))
				end
			end,
			step = function(t)
				local u = ramp(t, WELL - 0.35, SINKS)
				local y = 0.1 + 5.6 * (1 - u ^ 1.4)
				local sinks = ramp(t, SINKS, SINKS + 0.42)
				if sinks >= 1 then
					cup.hide()
				elseif sinks > 0 then
					cup.put(CF(0, 0.1, 0), V3(1, 1 - 0.97 * sinks, 1))
				else -- it turns slowly, and stands upright when it is there
					local roll = 1 - ramp(t, SINKS - 0.5, SINKS)
					cup.put(CF(0, y, 0) * turned(0.5 * roll * math.sin(2.2 * t), t, 0.62 * roll))
				end
				local open = rise(ramp(t, SINKS - 0.4, SINKS + 0.9))
				local late = 1 - ramp(t, SINKS + 1.05, SKY)
				loose[1].put(
					CF(0, 0.05, 0) * turned(rad(90), 0, 0.3 * t),
					0.35 + 2.1 * open,
					math.min(4 * open, 1) * late
				)
				-- a second ring runs after the first
				loose[2].put(
					CF(0, 0.02, 0) * turned(rad(90), 0, 1),
					0.4 + 3.4 * rise(ramp(t, SINKS + 0.05, SINKS + 1.6)),
					0.8 * ramp(t, SINKS, SINKS + 0.1) * (1 - ramp(t, SINKS + 0.5, SINKS + 1.5))
				)
				shine(V3(0, 0.2, 0), 11 * open, 4.4 * open, 0, 0.22 * open * late)
				key.Color = GOLD
				keyAt(V3(0.6, 0.7, -1.6))
				key.Brightness = 0.3 + 0.8 * open * late
				back.Color = PALE
				backAt(V3(3, 7, -5))
				back.Brightness = 0.5
				local c = slow(t - WELL, 1.2, 2.6)
				cam(
					path({ { -0.2, V3(0.4, 2.1, -9) }, { 2.8, V3(0.4, 1.8, -7.8) } }, c),
					path({ { -0.2, V3(-0.4, 2.3, 0) }, { 1, V3(-0.4, 1.9, 0) }, { 2.8, V3(-0.4, 1.3, 0) } }, c),
					44
				)
			end,
		},
		{ -- the sky fills
			from = SKY,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				local s = t - SKY
				weather(t, 0.1, true)
				king.stand(SEAT, "FilmBored", s)
				treasury(t)
				local full = ramp(s, 0.2, 3)
				shine(V3(0, 12, 60), 200 * full, 90 * full, 0, 0.3 * full)
				key.Color = GOLD
				keyAt(V3(0, 15, -13))
				key.Brightness = 0.9
				back.Color = GOLD
				backAt(V3(0, -14, -60))
				back.Brightness = 0.7 * full
				local c = slow(s, 3, 3.8)
				cam(
					path({ { -0.2, V3(0, -37, -92) }, { 4, V3(0, -39, -112) } }, c),
					path({ { -0.2, V3(0, 12, 0) }, { 4, V3(0, 14, 0) } }, c),
					path({ { 0, 56 }, { 4, 62 } }, c)
				)
			end,
		},
		{ -- one hand
			from = HAND,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				local s = t - HAND
				weather(t, 0.1, true)
				king.stand(SEAT, "FilmFinger", s + 0.05)
				treasury(t)
				local go = ramp(t, FALLS - 0.05, FALLS + 0.1)
				key.Color = PALE
				keyAt(V3(-7, 11, -9))
				key.Brightness = 0.6 + 0.4 * go
				back.Color = GOLD
				backAt(V3(7, 14, 3))
				back.Brightness = 0.7
				local c = slow(s, 0.8, 1.5)
				cam(
					path({ { -0.2, V3(-4.6, 6.9, -10.8) }, { 1.6, V3(-4.8, 6.7, -9.8) } }, c),
					path({ { -0.2, V3(-1.5, 8.8, -1.4) }, { 1.6, V3(-1.6, 8.7, -1.5) } }, c),
					path({ { 0, 40 }, { 1.6, 39 } }, c)
				)
			end,
		},
		{ -- a thunderstorm of gold
			from = RAIN,
			enter = function()
				ground(FIELD)
				tower()
				range()
				host()
			end,
			step = function(t)
				local s = t - RAIN
				weather(t, 0.3, true)
				king.stand(SEAT, "FilmBored", 1)
				for i, r in ranks do
					if t < r.gone then
						rank(i, r.at + V3(0, 0.2 * math.sin(s * 9 + i), 0), AHEAD)
					else
						r.body.hide()
						r.eyes.hide()
					end
				end
				local by, by2 = lead(math.min(s, 1.7))
				first.put(CFrame.lookAt(by, by + by2) * TIP * turned(0, 0.5 + 0.7 * s, 0), 2.2)
				local wide = s >= 1.75
				for n, g in gates do
					local shot, streak = shots[n], streaks[n]
					local p, way, u, size = nil, nil, (t - shot.at) / 0.55 + 1, shot.size
					if not wide and n > 1 and n < 16 then -- the others fly beside it
						u = (s * (1.1 + 0.5 * noise(n, 11)) + noise(n, 12)) % 1
						way = V3(0, -0.16, -1).Unit
						size = 1.7
						p = V3(
							(if n % 2 == 0 then 1 else -1) * (13 + 46 * noise(n, 13)),
							PLAIN + 16 + 26 * noise(n, 14),
							10
						) + way * 300 * u
					elseif wide and n > 1 and u > 0 then
						way = (shot.to - shot.from).Unit
						p = shot.from:Lerp(shot.to, math.min(u, 1)) - way * (shot.long * size * 0.3)
					end
					if p then
						g.arm.put(CFrame.lookAt(p, p + way) * TIP, size)
					else
						g.arm.hide()
					end
					if p and u < 1 then
						streak.put(CFrame.lookAt(p - way * (20 + shot.long), p))
					else
						streak.hide()
					end
				end
				key.Color = GOLD
				back.Color = GOLD
				if not wide then -- we ride behind the first one
					keyAt(by - by2 * 4 + V3(4, 8, 0))
					key.Brightness = 1.1
					backAt(by + by2 * 22)
					back.Brightness = 1.4
					cam(by - by2 * 13 + V3(4.6, 8.6, 0), by + by2 * 22 + V3(-1, 2.4, 0), 60 + 8 * s)
				else -- and then stand in the middle of it
					keyAt(V3(-10, PLAIN + 22, -120))
					key.Brightness = 1.8
					backAt(V3(20, PLAIN + 14, -160))
					back.Brightness = 1.8
					local c = slow(s, 2.4, 3.4)
					cam(V3(-46 - 2 * c, PLAIN + 13 + 2 * c, -74), V3(6, PLAIN + 15, -190), 56)
				end
			end,
		},
		{ -- something does not fall over
			from = GIANT,
			enter = function()
				ground(FIELD)
				tower()
				range()
			end,
			step = function(t)
				local s = t - GIANT
				weather(t, 0.35, true)
				king.stand(SEAT, "FilmBored", s)
				local up = rise(ramp(s, 0.05, 2))
				local shiver = 1.2 * math.sin(s * 37) * (1 - ramp(s, 1.4, 2.1))
				stands({
					at = AWAY,
					big = FAR,
					up = up,
					nod = 26 * (1 - ramp(s, 1.4, 2.2)) + 4,
					lean = 9,
					right = V3(96 + shiver, PLAIN + 10, -120),
					left = V3(-96 + shiver, PLAIN + 10, -120),
				})
				local wakes = ramp(s, 1.7, 1.85)
				giant.eye.part.Transparency = 1 - wakes
				flare(V3(0, 118, -120), 60 * wakes, 34 * wakes, 0, 0.6 * wakes)
				key.Color = GOLD
				keyAt(V3(0, 11, 12))
				key.Brightness = 1.1
				back.Color = RED
				backAt(V3(0, 30, -20))
				back.Brightness = 1
				local c = slow(s, 2, 2.6)
				cam(
					path({ { -0.2, V3(0, 8, 92) }, { 2.8, V3(0, 6, 112) } }, c),
					path({ { -0.2, V3(0, 26, -70) }, { 2.8, V3(0, 50, -70) } }, c),
					path({ { 0, 54 }, { 2.8, 60 } }, c)
				)
			end,
		},
		{ -- a fist over his hair
			from = FIST,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				local s, hit = t - FIST, t - STOPPED
				local blow = if hit > 0 then 1 - ramp(hit, 0, 1.4) else 0
				weather(t, 0.25 + 0.75 * blow, true)
				king.stand(SEAT, "FilmUnmoved", s)
				local come = ramp(s, 0.05, 0.6) ^ 2
				local tremble = if hit > 0 then V3(math.sin(t * 43), math.sin(t * 51), 0) * 0.12 else Vector3.zero
				local fist = V3(26, 66, -40):Lerp(HANGS + V3(0, -0.8, 0), come)
				if hit > 0 then
					fist = HANGS + V3(0, -0.8 * (1 - rise(ramp(hit, 0, 0.3))), 0) + tremble
				end
				stands({ at = NEAR, up = 1, nod = 24, right = fist, left = LEFT_FIST })
				for i, one in chains do
					local since = s - 0.34 - 0.024 * i
					if since > 0 then
						local out = rise(ramp(since, 0, 0.14))
						one.ripple.put(one.face * turned(0, 0, t * 0.6), 2.6 * pop(ramp(since, 0, 0.35)))
						if i == 2 and t > CRACKS then
							one.chain.hide()
						else
							local taut = CFrame.lookAt(one.from, one.from + (fist - one.from))
							one.chain.put(taut * TIP, V3(1, out * one.long / 40, 1))
						end
					end
				end
				shine(HANGS + V3(0, -6, -6), 44 * blow, 30 * blow, 0, 0.45 * blow)
				key.Color = PALE
				keyAt(V3(-6, 6, -12))
				key.Brightness = 0.6 + 0.8 * blow
				back.Color = HALO
				backAt(V3(7, 17, -13))
				back.Brightness = 0.6
				local c = slow(s, 1.8, 3.4)
				cam(
					path({
						{ -0.2, V3(-2.6, 2.2, -15.6) },
						{ 0.6, V3(-2.6, 2, -15.2) },
						{ 2.3, V3(-2.2, 2.2, -14.4) },
						{ 3.6, V3(-2.8, 5.4, -11.6) },
					}, c),
					path({
						{ -0.2, V3(0, 11.6, -2) },
						{ 0.6, V3(0, 12.2, -2.4) },
						{ 2.3, V3(0, 11.8, -2.4) },
						{ 3.6, V3(-0.3, 10.2, -1.6) },
					}, c),
					path({ { 0, 62 }, { 2.3, 60 }, { 3.6, 42 } }, c)
				)
			end,
		},
		{ -- he stands up
			from = STANDS,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				local s = t - STANDS
				local dark = ramp(t, DRAWS, HIGH + 0.3)
				local now = mix(LIGHT.stands, light(STORM, { Density = 0.03 }), dark)
				sky(now)
				Kit.Grade(now)
				above.part.Color = now.Sky
				weather(t, 0.25 + 0.6 * dark, true)
				king.stand(SEAT, "FilmRise", s)
				-- the wind takes its fist away
				local off = rise(ramp(s, 0.25, 2.2))
				stands({
					at = NEAR,
					up = 1,
					nod = 24 - 34 * off,
					right = HANGS:Lerp(V3(30, 60, -46), off),
					left = LEFT_FIST,
				})
				for i, one in chains do
					local left = 1 - ramp(s, 0.2 + 0.03 * i, 0.5 + 0.03 * i)
					if left > 0.02 and i ~= 2 then
						one.ripple.put(one.face * turned(0, 0, t * 0.6), 2.6 * left)
						one.chain.put(one.cf * TIP, V3(1, left * one.long / 40, 1))
					else
						one.ripple.hide()
						one.chain.hide()
					end
				end
				-- the ripple beside him, and what he pulls out of it
				local open = pop(ramp(t, DRAWS - 0.7, DRAWS - 0.3)) * (if t > DRAWS - 0.7 then 1 else 0)
				open *= 1 - ramp(t, DRAWS + 1, DRAWS + 1.4)
				loose[2].put(CF(RIPPLE) * turned(0, rad(40), t * 0.8), 1.3 * open)
				if t > DRAWS then
					local out = drawn(t)
					local cf = hold(out)
					blade.put(cf, V3(BLADE, BLADE * out, BLADE))
					local awake = pop(ramp(t, HIGH - 0.35, HIGH + 0.15)) * (if t > HIGH - 0.35 then 1 else 0)
					turning(cf, t, awake)
					flare(cf.Position + V3(0, 1, 1.5), 16 * out, 20 * out, 0, 0.3 * out + 0.2 * awake)
					backAt(cf.Position + V3(0, 1, -3))
				else
					backAt(V3(8, 16, -10))
					flare(Vector3.zero, 0, 0, 0, 0)
				end
				-- the storm wakes: behind him, and flat round his feet
				local storm = ramp(t, DRAWS + 0.4, SPLIT)
				swirl.put(CF(-7, 12, 15) * turned(rad(-12), 0, t * 1.5), 34 + 30 * storm, 0.95 * math.min(3 * storm, 1))
				swirl2.put(CF(0, 1.6, -3) * turned(rad(90), 0, -t * 2.2), 20 + 26 * storm, 0.8 * math.min(3 * storm, 1))
				for i, stone in stones do -- what lies loose up here goes round him
					local go = ramp(t, DRAWS + 0.3 + 0.05 * (i % 6), SPLIT)
					local r = 10 + 9 * noise(i, 1)
					local a = 6.28 * noise(i, 2) + 5 * go * go + 1.2 * go
					stone.put(
						CF(r * math.sin(a), 0.1 + (3 + 11 * noise(i, 3)) * go, -4 + r * math.cos(a))
							* turned(4 * go, i, 3 * go),
						1.4
					)
				end
				shine(RIPPLE, 9 * open, 9 * open, 0, 0.25 * open)
				key.Color = PALE
				keyAt(V3(-5, 9, -14))
				key.Brightness = 0.8
				back.Color = RED
				back.Brightness = 1 + 1 * dark
				local c = slow(s, 4.4, 5)
				cam(
					path({
						{ -0.2, V3(6.4, 2.6, -15.5) },
						{ 1.6, V3(2.6, 2.6, -16.5) },
						{ 3.2, V3(-5, 2.8, -16.4) },
						{ 5.2, V3(-10.6, 2.6, -17.4) },
					}, c),
					path({
						{ -0.2, V3(0, 9, -1) },
						{ 1.6, V3(0, 9.8, -3) },
						{ 3.2, V3(-1.6, 10.4, -3) },
						{ 5.2, V3(-2.6, 13, -3) },
					}, c),
					path({ { 0, 46 }, { 1.6, 50 }, { 3.2, 52 }, { 5.2, 62 } }, c)
				)
			end,
		},
		{ -- one swing
			from = SPLIT,
			enter = function()
				ground(STORM)
				tower()
				wet.Transparency = 0.35
			end,
			step = function(t)
				local s, after = t - SPLIT, t - HIT
				local calm = ramp(after, 1.5, 2.8)
				weather(t, 0.8, true)
				king.stand(SEAT, "FilmSwing", s)
				local cf = hold(1)
				blade.put(cf, BLADE)
				turning(cf, t, 1)
				-- it bends over him; then it is ash
				local fade = ramp(after, 0.75, 1.35)
				if fade < 1 then
					local hurt = if after > 0 then math.sin(after * 60) * 1.6 else 0
					stands({
						at = AWAY,
						big = FAR,
						up = 1,
						nod = 30 - 50 * ramp(after, 0, 0.5),
						lean = 34 + 0.6 * s - 16 * ramp(after, 0, 0.6),
						right = V3(40 + hurt, PLAIN + 10, -86),
						left = V3(-40 + hurt, PLAIN + 10, -92),
						fade = fade,
					})
				else
					gone()
					for i = 1, #NEEDLES do
						gates[i + 1].arm.hide()
					end
				end
				-- the storm: out of the blade, round the giant, up into the sky
				local TOP = V3(20, 176, -112)
				local front, tail = 1.1 * rise(ramp(after, 0, 0.75)), 1.15 * ramp(after, 1.35, 2.5)
				for i, r in ribbons do
					if after <= 0 or tail > 1.1 then
						r.hide()
						continue
					end
					r.put(function(u)
						local a = 1.57 * i + u * 9.5 - after * 2.6
						local wide = 8 + 88 * math.min(u / 0.4, 1) + 26 * math.sin(2.1 * i + 5 * u)
						local middle =
							V3(0, 14, -10):Lerp(V3(0, 26, -110), math.min(u / 0.3, 1)):Lerp(TOP, ramp(u, 0.3, 1) ^ 1.3)
						return middle
							+ V3(wide * math.cos(a), -0.24 * wide * math.cos(a), wide * math.sin(a))
								* math.min(u / 0.1, 1)
					end, function(u)
						return (10 + 36 * u) * (if i % 2 == 0 then 0.6 else 1)
					end, function(u)
						return math.clamp((front - u) * 6, 0, 1) * math.clamp((u - tail) * 6 + 1, 0, 1)
					end)
				end
				local open = rise(ramp(after, 0.3, 1.6))
				hole.put(CF(TOP + V3(0, 8, 0)) * turned(rad(90), 0, 0.05 * t), 470 * open, open)
				swirl.put(CF(TOP) * turned(rad(90), 0, 1.1 * t), 560 * open, (1 - 0.45 * calm) * open)
				swirl2.put(
					CF(TOP + V3(0, -14, 0)) * turned(rad(90), 0, 0.7 * t + 2),
					860 * open,
					0.6 * (1 - 0.6 * calm) * open
				)
				local burst = if after > 0 then 1 - ramp(after, 0, 0.9) else 0
				shine(V3(0, 13, -9), 26 + 150 * burst, 26 + 120 * burst, 0, 0.55 + 0.4 * burst)
				flare(V3(0, 30, -100), 260 * burst, 200 * burst, 0, 0.6 * burst)
				key.Color = GOLD
				keyAt(V3(-14, 12, -12))
				key.Brightness = 2.4
				back.Color = RED
				backAt(V3(-30, 40, -90))
				back.Brightness = 3 * math.min(4 * math.max(after, 0), 1) * (1 - calm)
				local c = slow(s, 2.6, 4)
				cam(
					path({
						{ -0.2, V3(-392, -40, -96) },
						{ 1.08, V3(-388, -40, -96) },
						{ 1.9, V3(-404, -40, -92) },
						{ 4.1, V3(-420, -40, -88) },
					}, c),
					path({
						{ -0.2, V3(0, 26, -92) },
						{ 1.08, V3(0, 26, -92) },
						{ 1.9, V3(0, 66, -92) },
						{ 4.1, V3(0, 84, -90) },
					}, c),
					path({ { 0, 42 }, { 1.08, 41 }, { 1.9, 52 }, { 4.1, 56 } }, c)
				)
			end,
		},
		{ -- a gift
			from = GIFT,
			enter = function()
				ground(NIGHT)
				tower()
			end,
			step = function(t)
				local s = t - GIFT
				weather(t, 0.12, true)
				king.stand(SEAT, "FilmCatch", s)
				local hand = palm()
				local mouth = V3(hand.X, 11.4, hand.Z)
				local open = pop(ramp(s, 0.2, 0.6)) * (if s > 0.2 then 1 else 0) * (1 - ramp(s, 1.2, 1.6))
				loose[1].put(CF(mouth) * turned(rad(90), 0, t), 0.8 * open)
				if t < CAUGHT - 0.42 then
					cup.hide()
				else
					local u = ramp(t, CAUGHT - 0.42, CAUGHT)
					cup.put(CF(mouth:Lerp(hand + V3(0, 0.25, 0), u * u)) * turned(0.25 * (1 - u), 0, 0.3 * (1 - u)))
				end
				-- the last ripple, and what it has for us
				local wide = pop(ramp(t, OPENS, OPENS + 0.45)) * (if t > OPENS then 1 else 0)
				wide *= 1 - ramp(t, Film.Land - 0.1, Film.Land + 0.35)
				loose[3].put(CF(LAST) * turned(rad(90), 0, 0.8 * t), 1.6 * wide)
				local age = t - Film.Land
				local drop = ramp(age, -0.42, 0)
				if drop <= 0 then
					cube:PivotTo(CF(0, -3000, 0))
				else
					local y = (LAST.Y - 1) * (1 - drop * drop)
					if age > 0 then -- it lands twice
						y = 1.5 * math.max(1 - (age / 0.26 - 1) ^ 2, 0) * (if age < 0.52 then 1 else 0)
					end
					local spin = if age < 0 then 2.4 * (1 - drop) else 0.5 * (1 - ramp(age, 0, 0.52))
					cube:PivotTo(
						stage.origin
							* CF(DIE_AT + V3(0, DIE_SIZE / 2 + y, 0))
							* turned(0.7 * spin, rad(34) + spin, 0.5 * spin)
					)
				end
				-- the light it lands in runs out over the step
				loose[2].put(
					CF(DIE_AT + V3(0, 0.12, 0)) * turned(rad(90), 0, 1),
					1 + 2 * rise(ramp(age, 0, 0.9)),
					(if age > 0 then 1 else 0) * (1 - 0.75 * ramp(age, 0.1, 1.2))
				)
				shine(DIE_AT + V3(0, 3, 3), 20, 16, 0, if age > 0 then 0.26 * (1 - 0.6 * ramp(age, 0, 1.4)) else 0)
				key.Color = PALE
				keyAt(V3(-7, 9, -18):Lerp(V3(-6, 10, -20), ramp(s, 1.9, 3)))
				key.Brightness = 0.6
				back.Color = GOLD
				backAt(if t < OPENS then V3(6, 13, -8) else V3(4, 12, -6))
				back.Brightness = 0.7
				local c = slow(s, 4.6, 6)
				cam(
					path({
						{ -0.2, V3(-6.6, 5.6, -14.4) },
						{ 1.9, V3(-6.2, 5.8, -14) },
						{ 3, V3(-1.6, 4.8, -25.4) },
						{ 6.4, V3(-1.2, 4.6, -24.6) },
					}, c),
					path({
						{ -0.2, V3(-1.6, 8.8, -1) },
						{ 1.9, V3(-1.4, 8.9, -1) },
						{ 3, V3(-0.2, 5.6, -10) },
						{ 6.4, V3(-0.2, 5.2, -10) },
					}, c),
					path({ { 0, 44 }, { 1.9, 43 }, { 3, 48 }, { 6.4, 47 } }, c)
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
