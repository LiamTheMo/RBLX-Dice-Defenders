-- "All In": the drop film of S05 (storyboard: docs/DROP_CUTSCENES.md). Three champions walk into the arena at night: one throws a coin, one lets
-- his gavel fall, one is struck by lightning. They run at each other, and in the silence after the clash a spirit closes her hands round the light
-- that is left. Props: tools/dice_props/YOT.py; the arena is that of The Culling. The three look down -Z, where we stand.
local Effects = script.Parent.Parent.Parent.Effects
local Quality = require(Effects.Dice.Quality)
local Fx = require(script.Parent.Parent.RaidDropFx)
local Kit = require(script.Parent.Kit)

local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rgb, turned = Color3.fromRGB, CFrame.Angles
local ramp, path = Kit.ramp, Kit.path
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON = Enum.Material.Neon
local JADE, GOLD, STORM = rgb(70, 255, 120), rgb(255, 176, 54), rgb(70, 200, 255)
local VIOLET, PALE, DUST = rgb(170, 90, 255), rgb(226, 206, 255), rgb(120, 104, 170)
local BOLT, LINES, BONE = rgb(170, 236, 255), rgb(54, 38, 80), rgb(112, 100, 128)

local Film = {
	Total = 32.4,
	Scene = "FilmSceneS05",
	Score = "FilmScoreS05",
	Land = 29.4, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local SKY, COIN, KNOCK, STRIKE, RUN, CLASH, HANDS, DIE = 0, 4.2, 9.2, 13.4, 17.6, 21, 22.5, 27.5
local FLIP, CATCH, WIN = COIN + 0.44, COIN + 3.05, COIN + 4.2
local BLOW = KNOCK + 2.56 -- the gavel is down
local HIT = STRIKE + 1.38 -- the bolt is in him
local LEAP = RUN + 2.9
local FALLEN = HANDS + 4.2 -- the ring lies still
local OPENS = DIE + 0.2
local RINGED = Film.Land + 0.75 -- the ring is round the die
local DIE_SIZE = 4.6

local NIGHT = {
	Sky = rgb(12, 7, 30),
	Glow = rgb(74, 38, 138),
	Ambient = rgb(92, 82, 142),
	Fog = rgb(40, 26, 84),
	Density = 0.1,
	Contrast = 0.08,
	Bloom = 0.24,
	Cloud = rgb(58, 40, 104),
	Moon = { 1, 250, 330, 190, rgb(236, 226, 255), rgb(150, 110, 255) },
}
local function light(base, more)
	local out = table.clone(base)
	for name, value in more do
		out[name] = value
	end
	return out
end
local DARK =
	{ Sky = BLACK, Glow = BLACK, Ambient = rgb(30, 26, 40), Fog = BLACK, Density = 0.1, Contrast = 0.1, Bloom = 0.22 }
local STORMY = light(NIGHT, {
	Sky = rgb(8, 14, 34),
	Glow = rgb(26, 62, 110),
	Ambient = rgb(76, 92, 138),
	Fog = rgb(18, 38, 74),
	Cloud = rgb(70, 112, 170),
})
STORMY.Moon = nil
local FLASHED = light(STORMY, { Sky = rgb(70, 120, 190), Glow = rgb(170, 220, 255), Cloud = rgb(216, 240, 255) })
Film.Light = {
	light(NIGHT, { Ambient = rgb(124, 112, 178), Density = 0.05 }),
	light(NIGHT, { Ambient = rgb(96, 84, 128), Density = 0 }),
	DARK,
	STORMY,
	light(NIGHT, { Ambient = rgb(104, 94, 150) }),
	{ Sky = WHITE, Glow = WHITE, Ambient = BLACK, Density = 0, Contrast = 0.15, Bloom = 0 },
	light(NIGHT, {
		Ambient = rgb(58, 48, 104),
		Sky = rgb(6, 4, 18),
		Glow = rgb(38, 20, 80),
		Density = 0.05,
		Focus = 15,
		Sharp = 8,
		Blur = 0.45,
	}),
	light(
		NIGHT,
		{ Ambient = rgb(120, 104, 170), Sky = rgb(8, 4, 24), Glow = rgb(60, 28, 124), Density = 0, Contrast = 0.1 }
	),
}

function Film.Keys(): { string }
	local keys = {}
	for key in require(script.Parent.Meshes) :: any do
		if key:match("^Yot") or key:match("^Arena") then
			table.insert(keys, key)
		end
	end
	return keys
end

function Film.Build(stage, kit, die)
	local low = Quality.current() == "Low"
	local still = stage.reduced
	stage.folder.Dark.Transparency = 1
	local function lit(colour: Color3, clear: number?)
		return { Material = NEON, Color = colour, TextureID = "", Transparency = clear or 0 }
	end
	-- Reduced motion: the camera stands in the middle of its move.
	local function hold(t: number, from: number, to: number): number
		return if still then (from + to) / 2 else t
	end

	local clock = 0
	local sky = kit.sky({ { 0, 900, 180 }, { 0, -900, 0 }, { -900, 0, 90 }, { 900, 0, -90 } })
	local above, below = kit.block(V3(1900, 1, 1900), NIGHT.Sky, NEON), kit.block(V3(1900, 1, 1900), BLACK)

	-- The arena: rows of { piece, cf, scale }.
	local arena, crowds, eyes = {}, {}, {}
	local function add(list, key: string, cf: CFrame, scale: number, props)
		local p = kit.piece(key, props)
		table.insert(list, { p, cf, scale })
		return p
	end
	local function round(angle: number, far: number, turn: number?): CFrame -- on a circle, its front to the middle
		local a = rad(angle)
		return CF(math.sin(a) * far, 0, math.cos(a) * far) * turned(0, a + rad(turn or 0), 0)
	end
	for i = 0, 13 do
		local a = i * 360 / 14
		if i == 5 or i == 9 then
			add(arena, "ArenaBreach", round(a, 61), 2.1)
		elseif i == 3 then
			add(arena, "ArenaStandBroken", round(a, 62), 2)
		else
			add(arena, "ArenaStand", round(a, 62), 2)
			table.insert(crowds, { kit.piece("YotCrowd"), round(a, 62), 2, i })
			table.insert(eyes, { kit.piece("YotEyes", lit(VIOLET)), round(a, 62), 2, i })
		end
		add(
			arena,
			if i % 2 == 0 then "ArenaPillar" else "ArenaPost",
			round(a + 180 / 14, 51.5),
			if i % 2 == 0 then 1.7 else 1.9
		)
		add(arena, "ArenaCrystal", round(a + 9, 50, 40 * i), 1.1 + 0.3 * (i % 3))
		add(arena, "ArenaTower", round(a + 11, 88 + 9 * (i % 3), 31 * i), 2.6 + 0.35 * (i % 4))
		if i % 2 == 1 then
			add(arena, "ArenaRubble", round(a + 5, 47.5, 70 * i), 1.3)
		end
	end
	add(arena, "ArenaWheel", CF(-52, 0, 128) * turned(0, rad(-14), 0), 5.2)
	add(arena, "ArenaCage", round(38, 45, 20), 1.8)
	add(arena, "ArenaCage", round(-64, 46, -30), 1.8)
	add(arena, "ArenaClaw", round(70, 46, 10), 1.3)
	add(arena, "ArenaClaw", round(-28, 47, -20), 1.3)
	local floods = {}
	for i, a in { 45, -45, 135, -135 } do
		add(arena, "ArenaFlood", round(a, 76), 3)
		floods[i] = { kit.card("SoftGlow", rgb(200, 190, 255)), round(a, 74).Position + V3(0, 35, 0) }
	end
	local ground = kit.block(V3(150, 0.4, 150), rgb(30, 25, 48))
	local mirror = kit.block(V3(150, 0.4, 150), rgb(14, 11, 26), nil, { Transparency = 0.3 }) -- polished, over a black pit
	local pit = kit.block(V3(150, 1, 150), rgb(4, 3, 10))
	local court = {} -- the lines of the board they fight on
	for i = 0, 5 do
		table.insert(court, { kit.block(V3(0.5, 0.12, 42), BONE), CF(-35 + 14 * i, 0.03, 0) })
	end
	for i = 0, 3 do
		table.insert(court, { kit.block(V3(70.5, 0.12, 0.5), BONE), CF(0, 0.03, -21 + 14 * i) })
	end
	local circle = kit.piece("YotSeal", lit(LINES))
	local function set(high: number, wet: boolean?)
		above.part.Color = NIGHT.Sky
		above.put(CF(0, 690, 0))
		below.put(CF(0, -640, 0))
		for _, list in { arena, crowds } do
			for _, s in list do
				s[1].put(CF(0, high, 0) * s[2], s[3])
			end
		end
		for _, c in court do
			c[1].put(CF(0, high, 0) * c[2])
		end
		if wet then
			mirror.put(CF(0, high - 0.2, 0))
			pit.put(CF(0, high - 40, 0))
		else
			ground.put(CF(0, high - 0.2, 0))
		end
		circle.put(CF(0, high + 0.04, 0), 4.5)
	end
	local function watch(high: number, open, bounce: number?) -- the crowd: open(i) = how far its eyes are, 0..1
		for n, e in eyes do
			local at = CF(0, high + (bounce or 0) * math.abs(math.sin(7 * clock + n * 1.9)), 0) * e[2]
			local o = open(e[4])
			if o > 0.02 then
				e[1].part.Color = BLACK:Lerp(VIOLET, o)
				e[1].put(at, 2)
			else
				e[1].hide()
			end
			if bounce then
				crowds[n][1].put(at, 2)
			end
		end
		for _, f in floods do
			f[1](f[2] + V3(0, high, 0), 26, 26, 0, 0.35)
		end
	end

	-- The three
	local roller, judge, storm = kit.actor("RB2"), kit.actor("RB3"), kit.actor("RB4")
	local three = {
		{ man = roller, colour = JADE },
		{ man = judge, colour = GOLD },
		{ man = storm, colour = STORM },
	}
	for i, m in three do
		m.lamp, m.lampAt = kit.lamp(m.colour, 30)
		m.glow = kit.card("SoftGlow", m.colour)
		m.beam = kit.block(V3(70, 9, 9), m.colour, NEON, { Transparency = 0.93, Shape = Enum.PartType.Cylinder })
		m.pool = kit.block(V3(0.1, 11, 11), m.colour:Lerp(BLACK, 0.45), NEON, { Shape = Enum.PartType.Cylinder })
		m.tails = {}
		for n = 1, if low then 3 else 6 do
			m.tails[n] = kit.piece("YotStreak", lit(m.colour:Lerp(WHITE, 0.25 * (n % 3)), 0.25))
		end
		m.i = i
	end
	local key, keyAt = kit.lamp(rgb(255, 230, 210), 44)
	local rim, rimAt = kit.lamp(VIOLET, 44)

	-- 2: the coin and the show
	local coin = kit.piece("YotCoin")
	local glint = kit.card("Flare", rgb(255, 236, 170))
	local arch, bulbs = kit.piece("YotArch"), kit.piece("YotBulbs", lit(rgb(255, 200, 90)))
	local shows, stars = {}, {}
	for i = 1, 3 do
		shows[i] = kit.piece("YotDie")
	end
	for i = 1, 2 do
		stars[i] = kit.piece("YotStar", lit(rgb(255, 214, 90)))
	end
	local coins = {}
	for i = 1, if low then 14 else 34 do
		local a, r = i * 2.4, 3.5 + (i * 37 % 100) / 100 * 13
		coins[i] = {
			kit.piece("YotCoin"),
			V3(math.sin(a) * r, 24 + (i * 53 % 100) / 100 * 22, math.cos(a) * r * 0.8 + 3),
			i * 1.3,
			0.55 + 0.3 * (i % 3) / 2,
		}
	end

	-- 3: the court
	local bench = kit.piece("YotBench")
	local post, beam, pans =
		kit.piece("YotScalePost"), kit.piece("YotScaleBeam"), { kit.piece("YotScalePan"), kit.piece("YotScalePan") }
	local seal = kit.piece("YotSeal", lit(rgb(255, 176, 60)))
	local cone =
		kit.block(V3(46, 17, 17), rgb(255, 214, 150), NEON, { Transparency = 0.975, Shape = Enum.PartType.Cylinder })
	local pool = kit.block(V3(0.1, 17, 17), rgb(120, 92, 50), nil, { Shape = Enum.PartType.Cylinder })
	local columns = {}
	for i = 0, 7 do
		local x, z = (i % 2 * 2 - 1) * 19, -10 + 13 * (i // 2)
		columns[i + 1] = { kit.piece("ArenaPillar"), CF(x, 0, z), kit.card("SoftGlow", GOLD), 0.1 + 0.11 * (i // 2) }
	end
	local pages = {}
	for i = 1, if low then 8 else 20 do
		pages[i] = { kit.piece("YotPage"), i * 2.4, 0.6 + (i * 37 % 100) / 100, i }
	end
	local courtLamps = {}
	for i = 1, 3 do
		local lamp, put = kit.lamp(rgb(255, 180, 80), 60)
		courtLamps[i] = { lamp, put, ({ V3(-14, 15, 12), V3(14, 15, 12), V3(0, 34, 26) })[i] }
	end

	-- 4: the storm
	local pillar, cracks = kit.piece("YotPillar"), kit.piece("YotCracks", lit(BOLT))
	local bolts = { kit.piece("YotBolt1", lit(BOLT)), kit.piece("YotBolt2", lit(BOLT)) }
	local far = { kit.piece("YotBolt2", lit(BOLT)), kit.piece("YotBolt1", lit(BOLT)) }
	local arcs, rocks = {}, {}
	for i = 1, if low then 4 else 9 do
		arcs[i] = kit.piece(`YotArc{i % 2 + 1}`, lit(BOLT))
	end
	for i = 1, if low then 6 else 14 do
		rocks[i] = {
			kit.piece("YotRock"),
			rad(-112 + 224 * (i * 5 % 14) / 13),
			9.5 + (i * 29 % 60) / 10,
			(i * 41 % 100) / 100,
			0.5 + 0.9 * (i * 17 % 10) / 10,
		}
	end
	local halo = kit.card("SoftGlow", STORM)
	local gleam = kit.card("SoftGlow", rgb(255, 220, 90))

	-- 6: the clash
	local sheet = kit.block(V3(260, 160, 1), WHITE, NEON)
	local burst, core = kit.piece("YotBurst", lit(VIOLET)), kit.piece("YotBurst", lit(WHITE))
	local shards = {}
	for i, c in { JADE, GOLD, STORM } do
		shards[i] = { kit.piece("YotStreak", lit(c)), ({ 90, 180, -90 })[i] }
	end

	-- 7, 8: the spirit
	local left, right = Kit.hand(kit, "Yot", 1), Kit.hand(kit, "Yot", -1) -- of the picture
	local ring, image = kit.piece("YotRing"), kit.piece("YotRing")
	local spirit, gaze = kit.piece("YotSpirit"), kit.piece("YotGaze", lit(PALE))
	local crownRing = kit.piece("YotRing")
	local veils = {}
	for i = 1, 6 do
		veils[i] = kit.piece("YotVeil")
	end
	local soul, soulGlow = kit.piece("YotBurst", lit(PALE)), kit.card("SoftGlow", VIOLET)
	local warm = kit.card("SoftGlow", PALE)

	-- particles, by the clock
	local rows = {
		{ FLIP, "Strike", V3(-1.8, 7.4, -2), Color = GOLD, Scale = 0.12 },
		{ CATCH, "Strike", V3(-1.7, 6.2, -2.2), Color = GOLD, Scale = 0.2 },
		{
			WIN,
			"Coins",
			V3(0, 26, 2),
			Color = GOLD,
			Scale = 0.6,
			Wide = V3(30, 1, 16),
			Dir = Enum.NormalId.Bottom,
			To = KNOCK,
		},
		{ WIN, "Spikes", V3(0, 11, 14), Color = GOLD, Scale = 1.2 },
		{ WIN, "Sparks", V3(0, 9, 12), Color = GOLD, Scale = 1.2 },
		{ BLOW, "Slam", V3(0.4, 0.4, -6), Color = GOLD, Scale = 0.3 },
		{ BLOW + 0.04, "Dome", V3(0.4, 0.4, -6), Color = GOLD, Scale = 0.6 },
		{ BLOW + 0.1, "Dust", V3(0, 0.3, 8), Color = rgb(150, 110, 60), Scale = 1.6, N = 0.5 },
		{ KNOCK, "Embers", V3(0, 0, 0), Color = GOLD, Wide = V3(15, 1, 15), Scale = 0.3, To = BLOW, N = 0.5 },
		{ BLOW, "Embers", V3(0, 0, 6), Color = GOLD, Wide = V3(40, 1, 40), Scale = 0.6, To = STRIKE },
		{
			STRIKE,
			"Drift",
			V3(0, 6, -34),
			Color = STORM,
			Wide = V3(40, 20, 2),
			Dir = Enum.NormalId.Back,
			Scale = 0.5,
			To = RUN,
			N = 0.7,
		},
		{
			STRIKE,
			"Smoke",
			V3(0, -12, 0),
			Color = rgb(60, 90, 140),
			Wide = V3(70, 1, 70),
			Scale = 1.3,
			To = RUN,
			N = 0.5,
		},
		{ HIT, "Crash", V3(0, 9, 0), Color = STORM, Scale = 1.1 },
		{ HIT + 0.02, "Slam", V3(0, 0.3, 0), Color = STORM, Scale = 0.6 },
		{ HIT + 0.25, "Crash", V3(0, 5, -1), Color = STORM, Scale = 0.6 },
		{ LEAP, "Dust", V3(0, 0.4, -18), Color = DUST, Scale = 1.1 },
		{
			RUN,
			"Lines",
			V3(0, 8, 30),
			Color = PALE,
			Wide = V3(60, 26, 2),
			Dir = Enum.NormalId.Front,
			To = CLASH,
			N = 0.8,
		},
		{ HANDS, "Embers", V3(0, 0, 0), Color = VIOLET, Wide = V3(50, 1, 50), Scale = 0.5, To = DIE, N = 0.6 },
		{ HANDS + 0.9, "Inward", V3(0, 6, 0), Color = PALE, Scale = 0.5, To = DIE, N = 0.5 },
		{
			DIE,
			"Feathers",
			V3(0, 26, 0),
			Color = PALE,
			N = 0.5,
			Wide = V3(50, 1, 24),
			Dir = Enum.NormalId.Bottom,
			To = Film.Total,
		},
		{ OPENS + 0.45, "Nova", V3(0, 5, -6), Color = VIOLET, Scale = 0.34 },
		{ OPENS + 0.5, "Feathers", V3(0, 5, -6), Color = PALE, Scale = 1.1 },
		{ RINGED, "Strike", V3(0, 5, -6), Color = PALE, Scale = 0.45 },
		{ RINGED, "Dome", V3(0, 5, -6), Color = VIOLET, Scale = 0.5, N = 0.8 },
	}
	for i, x in { -11, 11, -15, 15 } do -- green fire beside his show
		table.insert(rows, { COIN, "Fire", V3(x, 0.4, 15 - 3 * (i // 3)), Color = JADE, Scale = 0.7, To = KNOCK })
	end
	local particles = Fx.Build(stage, rows)

	-- the die
	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	local cube = body.model
	cube:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), RINGED + 0.2)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), RINGED + 0.5)
	stage.at(BLOW, function()
		stage.shake(1.1)
	end)
	stage.at(HIT, function()
		stage.flash(rgb(190, 236, 255), 0.55, 0.4)
		stage.shake(1)
	end)
	stage.at(OPENS + 0.45, function()
		stage.flash(PALE, 0.4, 0.6)
	end)

	local function sweep() -- a cut leaves no sparks of the last place behind
		for _, e in stage.folder:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e:Clear()
			end
		end
	end
	local cam = stage.camera
	local shots = {
		{ -- 1: the arena at night
			from = SKY,
			enter = function()
				sweep()
				set(0)
			end,
			step = function(t)
				watch(0, function(i)
					return ramp(t, 2.1 + 0.11 * (i * 5 % 14), 2.5 + 0.11 * (i * 5 % 14))
				end)
				for _, m in three do
					local a = ({ 118, 0, -118 })[m.i]
					local r = 37 - 4.7 * t
					local at = round(a, r)
					m.man.walk(at, 4.7 / 30)
					m.lampAt(at.Position + V3(0, 9, 0) + at.LookVector * 5)
					m.lamp.Brightness = 1.7
					m.glow(at.Position + V3(0, 4.5, 0), 17, 17, 0, 0.42)
					m.beam.put(CF(at.Position + V3(0, 35, 0)) * turned(0, 0, math.pi / 2))
					m.pool.put(CF(at.Position + V3(0, 0.05, 0)) * turned(0, 0, math.pi / 2))
				end
				keyAt(V3(0, -50, 0))
				rimAt(V3(0, -50, 0))
				local c = hold(t, 0, COIN)
				cam(
					path({ { -0.6, V3(0, 88, -92) }, { 4.6, V3(0, 15, -48) } }, c),
					path({ { -0.6, V3(0, 0, 14) }, { 4.6, V3(0, 7, 8) } }, c),
					52
				)
			end,
		},
		{ -- 2: the coin
			from = COIN,
			enter = function()
				sweep()
				set(0)
				arch.put(CF(0, 0, 18), 1.7)
			end,
			step = function(t)
				local s = t - COIN
				local won = ramp(t, WIN - 0.25, WIN)
				roller.stand(CF(0, 0, 0) * turned(0, rad(8), 0), "FilmFlip", s)
				watch(0, function()
					return 0.7 + 0.3 * won
				end, if won > 0 and not still then 0.6 else nil)
				local fist = roller.bone("Hand_L").Position + V3(0, 0.75, -0.2)
				local u = math.clamp((t - FLIP) / (CATCH - FLIP), 0, 1)
				local fly = 1 - (2 * u - 1) ^ 2
				local at = fist + V3(0, 7.2 * fly ^ 0.8, 0)
				if t < CATCH then
					local spin = 13 * math.pi * (u + 0.13 * math.sin(2 * math.pi * u)) + 0.2
					coin.put(CF(at) * turned(-spin, 0.35, 0), 0.62)
					local flat = math.max(math.cos(spin * 2), 0) ^ 6
					glint(at + V3(0.2, 0.3, -0.5), 5 * flat * fly, 5 * flat * fly, 0.4, 0.9)
				elseif t > COIN + 3.55 and t < WIN then -- his fist opens: it is the star
					coin.put(CF(fist + V3(0, 0.1, -0.35)) * turned(0, 0.15, 0), 0.62)
				else
					coin.hide()
					glint(at, 0, 0, 0, 0)
				end
				for i, d in shows do -- they tumble slower and slower and stop, one after the other, on the star
					local stop = COIN + 3.05 + 0.24 * i
					local left_ = math.max(stop - t, 0)
					local a = 1.5 * left_ + 0.75 * left_ * left_
					local settle = if left_ == 0 then math.max(1 - (t - stop) / 0.22, 0) * 0.18 else 0
					d.put(
						CF(
							(2 - i) * 6,
							11.4 + 0.25 * math.sin(t * 1.7 + i) + 0.8 * won * math.abs(math.sin(t * 6 + i)),
							16.5
						)
							* turned(a * (1 + 0.2 * i), a * 0.7 * (i % 2 * 2 - 1), a * 0.3)
							* turned(settle, 0, 0),
						1.75 + settle
					)
				end
				local head = roller.on("Head")
				for i, p in stars do
					local x = (i * 2 - 3) * 0.4
					local turn = if t < COIN + 3.3 then 9 * (t - COIN - 3.3) else 0
					if t > FLIP + 0.3 then
						p.put(
							head * CF(x, 8.27, -1.3) * turned(0, 0, turn),
							0.9 + 0.35 * won * math.abs(math.sin(t * 9))
						)
					end
				end
				bulbs.part.Color = rgb(96, 56, 20):Lerp(
					rgb(255, 210, 110),
					if won > 0 then 0.75 + 0.25 * math.sin(t * 16) else 0.25 + 0.1 * math.sin(t * 5)
				)
				bulbs.put(CF(0, 0, 18), 1.7)
				for _, c in coins do
					local age = t - WIN - 0.02 * c[3]
					if age > 0 then
						local y = c[2].Y - 6 * age - 26 * age * age
						c[1].put(CF(c[2].X, math.max(y, 0.2), c[2].Z) * turned(age * 7 + c[3], c[3], age * 3), c[4])
					end
				end
				keyAt(V3(-5, 11, -9))
				key.Color = rgb(255, 226, 190)
				key.Brightness = 0.55 + 0.25 * won
				rim.Color = JADE
				rimAt(V3(5, 9, 7))
				rim.Brightness = 0.8
				local lamp = three[1]
				lamp.lampAt(V3(0, 9, 11))
				lamp.lamp.Color = JADE:Lerp(GOLD, won)
				lamp.lamp.Brightness = 0.5 + 0.7 * won
				local c = hold(s, 0, 5)
				cam(
					path({
						{ 0, V3(-1.6, 7.6, -11.5) },
						{ 1.7, V3(-1.5, 6.6, -12.5) },
						{ 3.05, V3(-1.5, 7.4, -10) },
						{ 3.75, V3(-1.5, 7.5, -9.4) },
						{ 4.7, V3(-0.6, 4.4, -20) },
						{ 5.2, V3(-0.5, 4.2, -20.6) },
					}, c),
					path({
						{ 0, V3(-0.6, 7.2, 0) },
						{ 0.45, V3(-0.6, 7.7, 0) },
						{ 1.75, V3(-0.6, 10.9, 0) },
						{ 3.05, V3(-0.6, 7.6, 0) },
						{ 3.75, V3(-0.6, 7.6, 0) },
						{ 4.7, V3(0, 9.2, 4) },
						{ 5.2, V3(0, 9.4, 4) },
					}, c),
					path({ { 0, 46 }, { 3.75, 42 }, { 4.7, 58 } }, c)
				)
			end,
		},
		{ -- 3: the gavel
			from = KNOCK,
			enter = function()
				sweep()
				pit.put(CF(0, -40, 0))
				mirror.put(CF(0, -0.2, 0))
				above.put(CF(0, 690, 0))
				below.put(CF(0, -640, 0))
				bench.put(CF(0, 0, 27), 1)
				post.put(CF(0, 0, 47), 1.5)
				cone.put(CF(0, 22, 0) * turned(0, 0, math.pi / 2))
				pool.put(CF(0, 0.02, 0) * turned(0, 0, math.pi / 2))
				for _, c in columns do
					c[1].put(c[2], 2)
				end
			end,
			step = function(t)
				local s, after = t - KNOCK, t - BLOW
				judge.stand(CF(0, 0, 0), "FilmKnock", s)
				local lightUp = ramp(after, 0.1, 0.9)
				local swing = if after > 0 then 0.13 * math.exp(-1.1 * after) * math.sin(after * 5) else 0.1
				local top = CF(0, 36.3, 47) * turned(0, 0, swing)
				beam.put(top, 1.5)
				for i, p in pans do
					local arm = (i * 2 - 3) * 11.4 * 1.5
					p.put(CF((top * CF(arm, -0.75, 0)).Position) * turned(0, 0, -swing * 1.6), 1.5)
				end
				if after > 0 then
					local wide = 4.6 * (1 - math.exp(-3.2 * after)) + 0.2 * after
					seal.part.Transparency = 0.1 + 0.55 * ramp(after, 0.7, 1.6)
					seal.put(CF(0.4, 0.05, -4) * turned(0, 0.4 * wide, 0), wide)
				end
				for _, c in columns do
					local on = ramp(after, c[4], c[4] + 0.14)
					c[3](c[2].Position + V3(0, 25, 0), 16 * on, 16 * on, 0, 0.8 * on)
					if after < c[4] then
						c[1].hide()
					else
						c[1].put(c[2], 2)
					end
				end
				for _, p in pages do -- the law flies up and comes sailing down
					local age = after - 0.03 * p[4] % 0.3
					if age > 0 then
						local r = 3 + 12 * p[3] * (1 - math.exp(-2.4 * age))
						local y = 1 + 17 * p[3] * (1 - math.exp(-3 * age)) - 2.2 * age * age
						p[1].put(
							CF(math.sin(p[2]) * r, math.max(y, 0.2), 6 + math.cos(p[2]) * r * 0.7)
								* turned(age * 2 + p[2], age * 1.4, p[2] + age),
							0.9
						)
					end
				end
				for i, l in courtLamps do
					l[2](l[3])
					l[1].Brightness = (if i == 3 then 0.8 else 0.75) * lightUp
				end
				Kit.Grade(light(DARK, { Ambient = rgb(24, 20, 32):Lerp(rgb(112, 88, 70), lightUp) }))
				keyAt(V3(0, 15, -5))
				key.Color = rgb(255, 214, 150)
				key.Brightness = 1.2 - 0.6 * lightUp
				rim.Color = GOLD
				rimAt(V3(2.5, 12, 6))
				rim.Brightness = 0.8
				local c = hold(s, 0, 4.2)
				cam(
					path({
						{ 0, V3(3.6, 1.2, -17) },
						{ 2.4, V3(3.3, 1.1, -16.4) },
						{ 2.62, V3(3.3, 1.1, -16.4) },
						{ 4.3, V3(1.6, 2.6, -15) },
					}, c),
					path({
						{ 0, V3(0, 6.2, 0) },
						{ 0.6, V3(0, 6.4, 0) },
						{ 1.8, V3(0, 8.8, 0) },
						{ 2.42, V3(0, 9, 0) },
						{ 2.62, V3(0, 5, -1) },
						{ 4.3, V3(0, 7.2, 2) },
					}, c),
					path({ { 0, 46 }, { 2.5, 44 }, { 4.3, 58 } }, c)
				)
			end,
		},
		{ -- 4: the storm
			from = STRIKE,
			enter = function()
				sweep()
				set(-26)
				pillar.put(CF(0, 0, 0))
			end,
			step = function(t)
				local s, after = t - STRIKE, t - HIT
				storm.stand(CF(0, 0, 0), "FilmStorm", s)
				watch(-26, function()
					return 0.8
				end)
				local flash = if after > 0 then math.max(1 - after / 0.45, 0) else 0
				local sheetOn = (after > 0 and after < 0.12) or (after > 0.2 and after < 0.28 and not still)
				if sheetOn then
					sky(FLASHED)
					above.part.Color = rgb(34, 62, 104)
				else
					sky(STORMY)
					above.part.Color = STORMY.Sky
				end
				Kit.Grade(light(STORMY, { Ambient = STORMY.Ambient:Lerp(rgb(190, 226, 255), flash) }))
				for i, b in bolts do -- it stands in him for half a second and changes its shape
					if after > 0 and after < 0.5 and (math.floor(after * 14) + i) % 2 == 0 then
						b.part.Transparency = ramp(after, 0.3, 0.5)
						b.put(CF(0, 8.4, 0) * turned(0, 0.6 * i, 0), 1)
					else
						b.hide()
					end
				end
				for i, b in far do
					local at = ({ 0.45, 3.35 })[i]
					local age = s - at
					if age > 0 and age < 0.22 then
						b.part.Transparency = 0.2 + 3 * age
						b.put(CF(({ 90, -120 })[i], -20, 230), 2.6)
					else
						b.hide()
					end
				end
				local power = if after < 0 then 0.35 * ramp(s, 0.5, 1.3) else 0.55 + 0.45 * math.exp(-2 * after)
				if after > 0 then
					cracks.part.Color = rgb(20, 70, 110):Lerp(BOLT, 0.3 + 0.7 * math.exp(-1.6 * after))
					cracks.put(CF(0, 0, 0))
				end
				local beat = math.floor(t * 13)
				for i, a in arcs do -- crackling over his skin, another place thirteen times a second
					local n = (beat * 7 + i * 31) % 97 / 97
					if n < power then
						local q, h = i * 2.1 + beat * 1.7, 1.5 + 8 * ((beat * 13 + i * 17) % 53) / 53
						a.put(CF(math.sin(q) * 1.9, h, math.cos(q) * 1.6) * turned(q, q * 1.3, q * 0.7), 0.7 + 0.8 * n)
					else
						a.hide()
					end
				end
				for _, r in rocks do -- stones that forget to fall
					local rise = (if after > 0 then 2.4 * (1 - math.exp(-1.4 * after)) else 0)
						+ 0.5 * math.sin(t * 1.1 + r[2])
					local a = r[2] + 0.12 * s
					r[1].put(
						CF(math.sin(a) * r[3], -6 + 12 * r[4] + rise, math.cos(a) * r[3])
							* turned(t * 0.4 + r[2], t * 0.3, r[2]),
						r[5]
					)
				end
				local staff = storm.on("Head") * V3(0, 7.45, -1.2)
				halo(V3(0, 7, 1), 30 * power, 30 * power, 0, 0.5 * power)
				local see = ramp(s, 2.45, 2.6)
				gleam(staff, 3.6 * see, 1.1 * see, 0, 0.7 * see)
				keyAt(V3(-5, 10, -9))
				key.Color = rgb(214, 232, 255)
				key.Brightness = 0.95 + flash
				rim.Color = STORM
				rimAt(V3(3, 12, 6))
				rim.Brightness = 1 + 2 * flash
				local lamp = three[3]
				lamp.lampAt(V3(0, 1.5, -5))
				lamp.lamp.Color = STORM
				lamp.lamp.Brightness = 1.1 * power
				local c = hold(s, 0, 4.2)
				local a = path({ { -0.3, rad(-44) }, { 2.4, rad(6) }, { 4.6, rad(14) } }, c)
				local r = path({ { 0, 21 }, { 1.4, 20 }, { 2.5, 13.5 }, { 4.6, 11.5 } }, c)
				cam(
					V3(
						math.sin(a) * r,
						path({ { 0, 1.4 }, { 1.4, 2 }, { 2.5, 5.6 }, { 4.6, 5.8 } }, c),
						-math.cos(a) * r
					),
					path(
						{ { 0, V3(0, 5.6, 0) }, { 1.4, V3(0, 8.6, 0) }, { 2.5, V3(0, 7.3, 0) }, { 4.6, V3(0, 7.4, 0) } },
						c
					),
					path({ { 0, 54 }, { 1.5, 58 }, { 2.6, 46 } }, c)
				)
			end,
		},
		{ -- 5: they run
			from = RUN,
			enter = function()
				sweep()
				set(0)
			end,
			step = function(t)
				local s = t - RUN
				watch(0, function()
					return 1
				end, if still then nil else 1)
				local front = 42 - 23 * s
				local jump = math.max(t - LEAP, 0)
				for _, m in three do
					local side = ({ 1, 0, -1 })[m.i]
					local x = side * path({ { 0, 12.5 }, { 2.9, 6.6 }, { 3.4, 5.2 } }, s)
					local z = front + (if m.i == 2 then 11 - 2.2 * s else 0)
					local at = CF(x, 9 * jump - 9 * jump * jump, z) * turned(0, rad(side * 13), 0)
					if jump > 0 then
						m.man.stand(at, "FilmLeap", jump)
					else
						m.man.stand(at, "FilmRun", (s + 0.17 * m.i) % (if m.i == 3 then 0.48 else 0.56))
					end
					m.lampAt(at.Position + V3(0, 7, 4))
					m.lamp.Color = m.colour
					m.lamp.Brightness = 1
					m.glow(at.Position + V3(0, 5, 3), 20, 16, 0, 0.45)
					for n, p in m.tails do
						local q = n * 1.9
						p.put(
							at * CF(math.sin(q) * 2.3, 1.2 + 1.3 * n % 8, 1.5 + 0.8 * math.sin(t * 9 + q)),
							V3(0.55 + 0.35 * (n % 2), 0.55, 0.55 + 0.2 * (n % 3))
						)
					end
				end
				keyAt(V3(0, 12, front - 16))
				key.Color = PALE
				key.Brightness = 0.6
				rim.Color = VIOLET
				rimAt(V3(0, 12, front + 14))
				rim.Brightness = 0.9
				local shake = if still then 0 else 0.12
				local jolt = V3(shake * math.sin(t * 31), shake * math.sin(t * 27), 0)
				if s > 1.1 and s < 2.2 then -- beside them, low: three in a row against the crowd
					cam(V3(-27, 2.6, front - 11 + 5 * (s - 1.1)) + jolt, V3(0, 5.8, front + 3.6), 50)
				else
					cam(
						V3(0.6, 1.5 + 1.6 * jump, front - path({ { 0, 22 }, { 2.9, 15.5 }, { 3.4, 15 } }, s)) + jolt,
						V3(0, 6.4 + 2.4 * jump, front + 4),
						path({ { 0, 58 }, { 3, 66 } }, s)
					)
				end
			end,
		},
		{ -- 6: the clash
			from = CLASH,
			enter = function()
				sweep()
				above.put(CF(0, 690, 0))
				below.put(CF(0, -640, 0))
			end,
			step = function(t)
				local s = t - CLASH
				local gone = ramp(s, 0.85, 1.3) -- the white drains away until only the light is left
				sheet.part.Color = WHITE:Lerp(BLACK, gone)
				sheet.put(CF(0, 6, 40))
				Kit.Grade(light(Film.Light[6], { Bloom = 0.3 * gone }))
				key.Brightness, rim.Brightness = 0, 0
				roller.stand(CF(9.4, 0.6, 0) * turned(0, rad(84), 0), "FilmLeap", 0.6)
				storm.stand(CF(-9.6, 0.6, 0) * turned(0, rad(-84), 0), "FilmLeap", 0.6)
				judge.stand(CF(-0.4, 8.6, 5) * turned(0, rad(34), 0), "FilmLeap", 0.55)
				local open = math.min(s / 0.07, 1)
				local at = V3(0, 6.6, -3)
				for _, d in shards do
					d[1].part.Transparency = gone
					d[1].put(
						CF(at) * turned(0, rad(d[2]), 0) * turned(if d[2] == 180 then rad(-90) else 0, 0, 0),
						V3(0.9, 0.9, 0.24) * open
					)
				end
				burst.put(CF(at + V3(0, 0, -0.2)) * turned(0, 0, 0.12 * s), (0.74 - 0.34 * gone) * open)
				core.put(CF(at + V3(0, 0, -0.5)) * turned(0, 0, 0.4 - 0.12 * s), (0.4 - 0.2 * gone) * open)
				cam(V3(0, 7.4, -30 - 0.8 * s), V3(0, 8.4, 0), 46)
			end,
		},
		{ -- 7: her hands
			from = HANDS,
			enter = function()
				sweep()
				set(0, true)
				coin.put(CF(-4.5, 0.15, -13.5) * turned(-math.pi / 2, 0, 0.4), 0.62)
			end,
			step = function(t)
				local s = t - HANDS
				watch(0, function(i)
					return (1 - ramp(s, 0.2 + 0.06 * i, 0.7 + 0.06 * i)) * 0.8
				end)
				local close = ramp(s, 2.6, 4.7)
				local x = path({ { 0.5, 62 }, { 3.3, 27 }, { 4.8, 21.5 } }, s)
				local breathe = 0.35 * math.sin(s * 1.3)
				local at = V3(0, 7 + breathe * 0.4, 0)
				left(CF(x, 5.5 + breathe, 4.5) * turned(0, rad(16), rad(84)), 1.05, 9 + 33 * close, 5 - 3 * close)
				right(CF(-x, 5.5 + breathe, 4.5) * turned(0, rad(-16), rad(-84)), 1.05, 9 + 33 * close, 5 - 3 * close)
				local pulse = 1 + 0.12 * math.sin(s * 5)
				soul.put(CF(at) * turned(0, 0, 0.3 * s), 0.3 * pulse)
				soulGlow(at, 15 * pulse, 15 * pulse, 0, 0.75)
				warm(at, 5 * pulse, 5 * pulse, 0.2, 0.9)
				rim.Color = PALE
				rimAt(at + V3(0, 0, -2))
				rim.Brightness = 0.85 * pulse
				keyAt(V3(4, 9, -22))
				key.Color = PALE
				key.Brightness = 0.3 * ramp(s, 0.4, 1.4)
				-- the ring: drops out of the light, rolls to us, leans, and spins itself to rest
				local size = 0.46
				local r = 4.4 * size
				local go = path({ { 0.55, 0 }, { 2.7, 1 }, { 3, 1 } }, s)
				local drop = math.max(1 - (s - 0.3) / 0.35, 0)
				local lean = ramp(t, HANDS + 2.3, FALLEN) ^ 1.6
				local spot = V3(3.2 * math.sin(go * 2.6), 0, -1 - 17.5 * go)
				local heading = math.atan2(3.2 * 2.6 * math.cos(go * 2.6), -17.5) + math.pi
				local spin = if s < 2.7 then -go * 18.5 / r else -18.5 / r
				local wobble = 2.4 * (s - 2.3) + 5.5 * math.max(s - 2.3, 0) ^ 2
				local place
				if s < 2.3 then
					place = CF(spot + V3(0, r + 5 * drop * drop, 0))
						* turned(0, heading, 0)
						* turned(spin, 0, 0)
						* turned(0, 0, math.pi / 2)
				else
					local tip = math.pi / 2 * (1 - lean) -- how upright it still is
					place = CF(spot + V3(0, r * math.sin(tip) + 0.62 * size * math.cos(tip), 0))
						* turned(0, heading + (wobble * lean), 0)
						* turned(spin, 0, 0):Lerp(CFrame.identity, lean)
						* turned(0, 0, tip)
				end
				if s > 0.3 then
					ring.put(place, size)
					if not low then
						local p = place.Position
						image.put(CF(p.X, -p.Y - 0.05, p.Z) * place.Rotation * turned(0, 0, 0), size)
					end
				end
				local c = hold(s, 0, 5)
				cam(
					path({
						{ 0, V3(-1.5, 4.6, -24) },
						{ 1.2, V3(-1.8, 3.4, -23.5) },
						{ 2.7, V3(-2.6, 2.1, -25) },
						{ 5, V3(-2, 2.6, -25.6) },
					}, c),
					path({
						{ 0, V3(0, 6.6, 0) },
						{ 0.7, V3(0.4, 5.6, -2) },
						{ 1.6, V3(1.8, 3.4, -9) },
						{ 2.7, V3(0.6, 3.2, -14) },
						{ 5, V3(0.4, 4.2, -10) },
					}, c),
					path({ { 0, 48 }, { 5.2, 54 } }, c)
				)
			end,
		},
		{ -- 8: the die
			from = DIE,
			enter = function()
				sweep()
				set(-20)
			end,
			step = function(t)
				local s = t - DIE
				local open = ramp(t, OPENS, OPENS + 1.3)
				local breathe = 0.3 * math.sin(s * 1.2)
				local at = V3(0, 5.2, -6)
				watch(-20, function()
					return 0.5 * open
				end)
				local function cradle(put, side)
					put(
						CF(side * (4.5 + 5.5 * open), -5.6 - 2.4 * open + breathe, 1.5)
							* turned(rad(-14 - 22 * open), 0, 0)
							* turned(0, 0, rad(-side * (4 + 30 * open)))
							* turned(0, rad(side * (78 - 40 * open)), 0),
						0.82,
						34 - 20 * open,
						3 + 4 * open
					)
				end
				cradle(left, 1)
				cradle(right, -1)
				local born = ramp(t, OPENS + 0.35, OPENS + 0.9)
				if born > 0 then
					local turn = path({ { 0, -4.5 }, { Film.Land - DIE, 0.55 }, { 5.5, 1.1 } }, s)
					local scale = born
					body.model:PivotTo(
						stage.origin
							* CF(at + V3(0, 0.2 * math.sin(s * 1.6), 0))
							* turned(rad(-10), 0, 0)
							* turned(0, turn, 0)
					)
					if scale < 1 then
						body.model:PivotTo(
							stage.origin
								* CF(at + V3(0, 0, 3 * (1 - scale)))
								* turned(rad(-10), 0, 0)
								* turned(0, turn, 0)
						)
					end
				end
				local fade = 1 - ramp(t, OPENS + 0.4, OPENS + 1.1)
				soul.part.Transparency = 1 - fade
				soul.put(CF(at) * turned(0, 0, 0.4 * s), 0.5 + 0.8 * (1 - fade))
				soulGlow(at + V3(0, 0, 6), 26, 26, 0, 0.4)
				warm(at + V3(0, 0, 3), 13, 13, 0, 0.12 + 0.68 * fade)
				local up = path({ { OPENS - DIE + 0.7, 0 }, { RINGED - DIE - 0.05, 1 }, { 9, 1 } }, s)
				if up > 0.01 then -- the ring comes up round it
					local size = 1.05 + 0.5 * (1 - up)
					crownRing.put(
						CF(at + V3(0, -12 * (1 - up), 0))
							* turned(rad(-16) + 2.4 * (1 - up), 0, rad(9))
							* turned(0, 0.8 * s + 3 * (1 - up), 0),
						size
					)
				end
				local seen = ramp(t, OPENS + 0.5, Film.Land + 0.2)
				if seen > 0 then
					spirit.part.Transparency = 1 - 0.5 * seen
					local lady = CF(0, -18 + 2.5 * seen + 0.5 * breathe, 33) * turned(rad(-4), 0, 0)
					spirit.put(lady, 0.95)
					if t > Film.Land then
						gaze.part.Transparency = 1 - ramp(t, Film.Land, Film.Land + 0.5)
						gaze.put(lady, 0.95)
					end
				end
				for i, v in veils do
					local side = i % 2 * 2 - 1
					local a = t * 0.7 + i * 1.3
					v.part.Transparency = 1 - 0.6 * open
					v.put(
						CF(side * (13 + 4 * (i // 2)) - 12, -2 + 6 * (i // 2) + 1.2 * math.sin(a), 20 + 3 * i)
							* turned(
								0.1 * math.sin(a),
								if side < 0 then 0 else math.pi,
								side * 0.35 + 0.12 * math.cos(a)
							),
						1.1
					)
				end
				keyAt(V3(-5, 11, -17))
				key.Color = PALE
				key.Brightness = 0.5
				rim.Color = VIOLET
				rimAt(V3(0, 6, 3))
				rim.Brightness = 0.7
				local lamp = three[1]
				lamp.lamp.Color = PALE
				lamp.lampAt(V3(0, 16, 8))
				lamp.lamp.Brightness = 0.8 * seen
				local c = hold(s, 0, 5)
				cam(
					path({ { 0, V3(0, 5.4, -29) }, { 5.2, V3(0, 5.2, -23) } }, c),
					path({ { 0, V3(0, 5.2, 0) }, { 2, V3(0, 5.6, 0) }, { 5.2, V3(0, 5.4, 0) } }, c),
					50
				)
			end,
		},
	}
	return kit.shots(Film, sky, shots, function(t)
		clock = t
		particles(t)
	end)
end

return Film
