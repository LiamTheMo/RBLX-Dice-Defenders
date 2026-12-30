-- "Front Row": the drop film of S07 (storyboard: docs/DROP_CUTSCENES.md). An old cinema at night, one guest. His head turns round, too far; then his
-- seat is empty. The house goes soft in his hands, his shadow sews itself a new body, and he kneads a soul until it has corners. Props:
-- tools/dice_props/MOH.py. The screen stands at +Z and we come from the back of the house, so the guest looks away from us.
local Effects = script.Parent.Parent.Parent.Effects
local Quality = require(Effects.Dice.Quality)
local Fx = require(script.Parent.Parent.RaidDropFx)
local Kit = require(script.Parent.Kit)

local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rgb, turned = Color3.fromRGB, CFrame.Angles
local ramp, path = Kit.ramp, Kit.path
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON = Enum.Material.Neon
local PINK, VIOLET, PALE, WARM = rgb(255, 70, 170), rgb(150, 80, 255), rgb(214, 206, 255), rgb(255, 160, 70)
local AROUND = turned(0, math.pi, 0)

local Film = {
	Total = 33,
	Scene = "FilmSceneS07",
	Score = "FilmScoreS07",
	Land = 29.6, -- the die stands: a tap before that jumps here
}

-- The shots, by the second they begin.
local HALL, TURN, EMPTY, TOUCH, WARP, SHADOW, KNEAD, DROP, DIE = 0, 4.4, 8.2, 12.2, 13.4, 16.8, 20.9, 25, 27.8
local SNAP = TURN + 2.2 -- his head is round, the film burns
local LEAVES = EMPTY + 0.3 -- the light comes back and he is gone
local PRESS = TOUCH + 0.6
local SEWN = SHADOW + 2.7 -- his shadow is whole again
local SQUEEZES = { 0.45, 0.85, 1.25, 1.62, 1.97, 2.3, 2.6, 2.86 } -- after KNEAD
local FALL = DROP + 1.42 -- he turns his hand over
local SEW = DIE + 1.5 -- the threads pull tight
local OUT = Film.Land + 0.6 -- the lamp of the projector burns out
local DIE_SIZE = 4.6

local HOUSE = {
	Sky = BLACK,
	Glow = BLACK,
	Ambient = rgb(84, 72, 100),
	Saturation = -0.12,
	Fog = rgb(30, 18, 48),
	Density = 0.12,
	Contrast = 0.1,
	Bloom = 0.26,
}
local function light(more)
	local out = table.clone(HOUSE)
	for name, value in more do
		out[name] = value
	end
	return out
end
Film.Light = {
	light({}),
	light({ Ambient = rgb(74, 64, 92), Density = 0, Focus = 7.5, Sharp = 9, Blur = 0.35 }),
	light({ Ambient = rgb(66, 56, 88), Density = 0.05 }),
	light({ Ambient = rgb(78, 66, 100), Density = 0 }),
	light({ Ambient = rgb(84, 64, 112), Fog = rgb(52, 20, 62), Density = 0.08 }),
	light({ Ambient = BLACK, Density = 0, Bloom = 0.12, Contrast = 0.12 }),
	light({ Ambient = rgb(70, 58, 88), Density = 0, Focus = 6, Sharp = 2.4, Blur = 0.6 }),
	light({ Ambient = rgb(62, 54, 82), Density = 0.06 }),
	light({ Ambient = rgb(74, 62, 98), Density = 0, Focus = 15, Sharp = 9, Blur = 0.4 }),
}

Film.Cast = { "W4B3" } -- the figures in it

function Film.Keys(): { string }
	local keys = {}
	for key in require(script.Parent.Meshes) :: any do
		if key:match("^Moh") then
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
	local function hold(
		t: number,
		from: number,
		to: number
	): number -- reduced motion: the camera stands in the middle of its move
		return if still then (from + to) / 2 else t
	end
	local function flicker(t: number): number -- of the old lamp, never deep
		return if still then 1 else 0.95 + 0.05 * math.sin(t * 61) * math.sin(t * 23)
	end

	-- The house: every piece = { piece, cf, scale }. bend moves all of it.
	local set = {}
	local function add(piece, cf: CFrame, scale)
		table.insert(set, { piece, cf, scale or 1 })
		return piece
	end
	for _, w in
		{
			{ 0, 36, 10, 140, 2, 160 },
			{ -52, 15, 10, 2, 90, 160 },
			{ 52, 15, 10, 2, 90, 160 },
			{ 0, 15, -40, 140, 90, 2 },
			{ 0, 15, 66, 140, 90, 2 },
			{ 0, -14, 10, 140, 2, 160 },
		}
	do
		add(kit.block(V3(w[4], w[5], w[6]), BLACK, NEON), CF(w[1], w[2], w[3])) -- the dark behind it
	end
	for i = 0, 9 do
		local y, z = 5 - i, 5 * (i - 5)
		add(kit.block(V3(92, 6, 5), rgb(52, 34, 68)), CF(0, y - 3, z))
		add(kit.piece(if i % 2 == 0 then "MohRowA" else "MohRowB"), CF(0, y, z) * AROUND)
		for _, side in { -1, 1 } do
			if not (low and i < 3) then
				add(kit.piece(if (i + side) % 3 == 0 then "MohRowB" else "MohRowA"), CF(side * 28.4, y, z) * AROUND)
			end
			add(kit.block(V3(3.6, 0.14, 5), rgb(128, 22, 58)), CF(side * 14.1, y + 0.05, z)) -- the carpet of the aisles and their steps
			add(kit.block(V3(4.2, 0.5, 2.5), rgb(108, 18, 50)), CF(side * 14.1, y - 0.22, z + 3.75))
			add(kit.block(V3(0.16, 0.16, 1.1), WARM, NEON), CF(side * 12.1, y + 0.22, z + 1.9))
		end
	end
	add(kit.block(V3(92, 6, 40), rgb(44, 28, 60)), CF(0, -8, 42.5))
	local lamps = {} -- pair by pair from the screen to the back
	local function bay(cf: CFrame, order: number?)
		add(kit.piece("MohWall"), cf)
		if order then
			local lamp = add(kit.piece("MohLamp", lit(WARM)), cf)
			table.insert(lamps, { lamp, order, kit.card("SoftGlow", WARM), cf * V3(-0.9, 15.6, -3) })
		end
	end
	for i = 0, 8 do
		bay(CF(45.5, -5, 52 - 10 * i) * turned(0, math.pi / 2, 0), i)
		bay(CF(-45.5, -5, 52 - 10 * i) * turned(0, -math.pi / 2, 0), i)
	end
	for i = 0, 3 do
		if not low then
			bay(CF(-15 - 10 * i, -5, -34) * AROUND, nil)
			bay(CF(15 + 10 * i, -5, -34) * AROUND, nil)
		end
	end
	bay(CF(5, -5, -34) * AROUND, nil)
	bay(CF(-5, -5, -34) * AROUND, nil)
	for _, side in { -1, 1 } do
		bay(CF(side * 36.5, -5, 57.5), nil)
		add(kit.piece(if side > 0 then "MohDrapeR" else "MohDrapeL"), CF(side * 29.5, -5, 53.5), V3(1.15, 1, 1))
	end
	add(kit.piece("MohFrame"), CF(0, -5, 57))
	add(kit.piece("MohValance"), CF(0, 26.5, 54), V3(1.05, 1, 1))
	add(kit.piece("MohBooth"), CF(0, 28, -32) * AROUND)
	for i, r in
		{
			{ -20, 34, 8 },
			{ 22, 35, -4 },
			{ -33, 34, 28 },
			{ 34, 35, 24 },
			{ -8, 35, 32 },
			{ 13, 35, 40 },
			{ 30, 34, -20 },
			{ -30, 35, -16 },
		}
	do
		add(kit.piece(`MohRag{i % 2 + 1}`), CF(r[1], r[2], r[3]) * turned(0, i * 1.7, 0), 1.1 + 0.15 * (i % 3))
	end
	for i, w in { { 24, 1.5, -5, 0.12 }, { -25, 0.6, 0, -0.1 }, { 7, -3.6, 20, 0.05 }, { -30, 4.6, -15, 0.1 } } do
		add(
			kit.piece("MohWeb", { TextureID = "", Color = rgb(176, 96, 146), Transparency = 0.35 }),
			CF(w[1], w[2], w[3]) * turned(0, w[4], 0),
			0.6 + 0.08 * i
		)
	end
	local function dress(bend)
		for _, s in set do
			s[1].put(if bend then bend(s[2]) else s[2], s[3])
		end
	end
	local function burn(on, at) -- the lamps on the walls: on(order) = 0..1
		for _, l in lamps do
			local o = on(l[2])
			l[1].part.Color = rgb(34, 22, 26):Lerp(rgb(226, 122, 42), o)
			local pos = if at then at(l[4]) else l[4]
			l[3](pos, 11 * o, 11 * o, 0, 0.42 * o)
		end
	end

	-- What runs on the screen: an old countdown
	local sheet = kit.block(V3(53.4, 25.4, 0.4), rgb(132, 126, 146), NEON)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence = Enum.NormalId.Front, 0
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 12
	gui.Parent = sheet.part
	local function drawn(class: string, props)
		local thing = Instance.new(class)
		for name, value in props do
			thing[name] = value
		end
		return thing
	end
	local INK = rgb(30, 26, 44)
	local function frame(x: number, y: number, w: number, h: number, props)
		local f = drawn("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = INK,
			BorderSizePixel = 0,
			Parent = gui,
		})
		for name, value in props or {} do
			f[name] = value
		end
		return f
	end
	local leader = {
		frame(0.5, 0.5, 700, 3),
		frame(0.5, 0.5, 3, 320),
	}
	for _, r in { 236, 204 } do
		local ring = frame(0.5, 0.5, r, r, { BackgroundTransparency = 1 })
		drawn("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
		drawn("UIStroke", { Thickness = 4, Color = INK, Parent = ring })
		table.insert(leader, ring)
	end
	local sweep = frame(0.5, 0.5, 5, 460, { BackgroundTransparency = 1 })
	drawn("Frame", { Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = INK, BorderSizePixel = 0, Parent = sweep })
	table.insert(leader, sweep)
	local count = drawn("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(200, 200),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = INK,
		Text = "5",
		Parent = gui,
	})
	table.insert(leader, count)
	local hole = frame(0.56, 0.44, 0, 0, { BackgroundColor3 = rgb(196, 190, 214), ZIndex = 4 }) -- the film burns through
	drawn("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = hole })
	local ember = drawn("UIStroke", { Thickness = 16, Color = rgb(168, 74, 20), Parent = hole })
	local function show(t: number?, burnt: number?, bright: number?)
		for _, thing in leader do
			thing.Visible = t ~= nil
		end
		if t then
			local s = t / 1.05
			count.Text = tostring(math.max(5 - math.floor(s), 1))
			sweep.Rotation = 360 * (s % 1)
		end
		local b = burnt or 0
		hole.Visible = b > 0
		hole.Size = UDim2.fromOffset(900 * b, 900 * b)
		ember.Thickness = 10 + 18 * b
		sheet.part.Color = BLACK:Lerp(rgb(132, 126, 146), bright or 1)
		sheet.put(CF(0, 12.6, 57.2))
	end
	local ray = kit.piece("MohRay", lit(PALE, 0.95))
	local screenLamp, screenAt = kit.lamp(PALE, 60)
	local houseLamp, houseAt = kit.lamp(VIOLET, 60)
	local key, keyAt = kit.lamp(PALE, 30)
	local rim, rimAt = kit.lamp(PINK, 40)
	local halo = kit.card("SoftGlow", PALE)
	local function project(t: number, power: number) -- the light over our heads and what it does to the house
		local p = power * flicker(t)
		if power > 0 then
			ray.part.Transparency = 1 - 0.032 * p
			ray.put(CF(0, 30.5, -32) * AROUND, V3(1, 1.1, 0.85))
		else
			ray.hide()
		end
		screenAt(V3(0, 10, 44))
		screenLamp.Brightness = 0.8 * p
		houseAt(V3(0, 22, 4))
		houseLamp.Brightness = 0.55 * power
		halo(V3(0, 12, 60), 96, 62, 0, 0.3 * p)
	end

	local guest = kit.actor("W4B3")
	local glints = { kit.card("Flare", WARM), kit.card("Flare", rgb(190, 250, 255)) }
	local function look(power: number) -- his two eyes, one amber, one white
		local head = guest.on("Head")
		for i, g in glints do
			g(head * V3((3 - 2 * i) * 0.45, 8.95, -1.2), 1.5 * power, 0.9 * power, 0, 0.7 * power)
		end
	end

	-- his hands: the small ones, and those the house grows
	local near, other = Kit.hand(kit, "Moh", 1), Kit.hand(kit, "Moh", -1)
	local arms = { kit.piece("MohArmL"), kit.piece("MohArmR") }
	local ripples = {}
	for i = 1, 3 do
		ripples[i] = kit.card("Ring", PINK)
	end

	-- his shadow
	local back = kit.block(V3(220, 130, 1), rgb(112, 106, 130), NEON)
	local shadow = {}
	for _, key_ in
		{ "Hair", "Head", "Body", "UpperL", "UpperR", "ClawL", "ClawR", "ThighL", "ThighR", "ShinL", "ShinR" }
	do
		shadow[key_] = kit.piece("MohPup" .. key_:gsub("[LR]$", ""), lit(BLACK))
	end
	local tails = {}
	for i = 1, 6 do
		tails[i] = kit.piece("MohPupTail", lit(BLACK))
	end
	local shine, lace, threads =
		kit.piece("MohShine", lit(PINK)), kit.piece("MohLace", lit(PINK)), kit.piece("MohThreads", lit(PINK))
	local floor_ = kit.block(V3(170, 20, 40), BLACK, NEON)
	local audience = {} -- the first row, black against the light
	for i = -1, 1 do
		table.insert(
			audience,
			{ kit.piece("MohRowA", { TextureID = "", Color = BLACK }), CF(i * 24.4, 1, -6) * AROUND }
		)
	end

	-- the soul
	local souls = {}
	for i = 1, 3 do
		souls[i] = kit.piece(`MohSoul{i}`)
	end
	local hung = {} -- the ones he made before
	for i, h in
		{ { -7.4, 4.4, 47 }, { 6.6, 5.2, 46 }, { -3.9, 6.4, 51 }, { 10.2, 3.2, 50 }, { -11, 2.6, 50 }, { 3.4, 7, 52 } }
	do
		hung[i] = {
			V3(h[1], h[2], h[3]),
			kit.piece(if i % 3 == 0 then "MohSoul3" else `MohSoul{i % 3}`, lit(rgb(92, 28, 64))),
			kit.piece("MohFace", lit(rgb(220, 214, 232))),
			kit.block(V3(0.09, 24, 0.09), rgb(92, 28, 64), NEON),
		}
	end
	local face = kit.piece("MohFace", lit(WHITE))
	local aura = kit.card("SoftGlow", PINK)
	local soulLamp, soulAt = kit.lamp(PINK, 22)
	local function soul(n: number, cf: CFrame, s, glow: number, front: Vector3?)
		for i, p in souls do
			if i == n then
				p.put(cf, s)
			else
				p.hide()
			end
		end
		aura(cf.Position - (front or V3(0, 0, -1)).Unit, 5 * glow, 5 * glow, 0, 0.4)
		soulAt(cf.Position + (front or V3(-1, 1.6, -2.6)))
	end

	-- the end
	local smile, eyes = kit.piece("MohSmile", lit(PINK)), kit.piece("MohEyes", lit(PINK))
	local needles = {}
	for i, n in
		{
			{ 7.5, 1.5, 0.13 },
			{ -7.8, 2.4, -0.16 },
			{ 12.5, 7, 0.08 },
			{ -13, 8, -0.1 },
			{ 4.6, 10.5, -0.05 },
			{ -5.2, 11.5, 0.09 },
			{ 18, 12, 0.14 },
			{ -18.5, 13, -0.12 },
		}
	do
		needles[i] = { kit.piece("MohNeedle"), V3(n[1], -5, 38 + n[2]), n[3], DIE + 0.35 + 0.13 * i }
	end
	local pulls = {} -- threads from the needles to the die
	for i = 1, 6 do
		pulls[i] = kit.block(V3(1, 0.12, 0.12), PINK, NEON)
	end
	local corn, pop, reels =
		{ kit.piece("MohCorn"), kit.piece("MohCorn") },
		kit.piece("MohPop"),
		{ kit.piece("MohReel"), kit.piece("MohReel") }

	local spot = V3(0, -5 + DIE_SIZE / 2 + 0.2, 39)
	local particles = Fx.Build(stage, {
		{ HALL, "Embers", V3(0, 4, 4), Color = PALE, Wide = V3(60, 1, 50), Scale = 0.35, To = TURN, N = 0.8 },
		{ TURN, "Embers", V3(0, 2, 12), Color = PALE, Wide = V3(40, 1, 30), Scale = 0.3, To = EMPTY, N = 0.5 },
		{ PRESS, "Threads", V3(44.2, 7.6, 1), Color = PINK, N = 0.8, Scale = 0.4, To = WARP },
		{ PRESS, "Halo", V3(44, 7.6, 1), Color = PINK, Scale = 0.4 },
		{ WARP, "Threads", V3(0, 2, 10), Color = PINK, N = 0.8, Scale = 1, To = SHADOW },
		{
			WARP + 0.2,
			"Scraps",
			V3(0, 26, 6),
			Color = VIOLET,
			N = 0.8,
			Wide = V3(60, 1, 40),
			Dir = Enum.NormalId.Bottom,
			To = SHADOW,
		},
		{ WARP + 0.35, "Slam", V3(24, -1, 6), Color = VIOLET, Scale = 0.7, N = 0.6 },
		{ WARP + 0.4, "Slam", V3(-24, -1, 6), Color = VIOLET, Scale = 0.7, N = 0.6 },
		{ SHADOW + 1.25, "Threads", V3(0, 12, 8), Color = PINK, N = 2, Scale = 1.4, To = SEWN },
		{ SEWN, "Strike", V3(0, 14, 8), Color = PINK, Scale = 0.9 },
		{ KNEAD + SQUEEZES[8], "Halo", V3(0, 0.1, 38.4), Color = PINK, Scale = 0.35 },
		{ KNEAD + SQUEEZES[8], "Sparks", V3(0, 0.1, 38.4), Color = PINK, Scale = 0.25 },
		{ KNEAD, "Embers", V3(0, -4, 42), Color = PINK, Wide = V3(14, 1, 6), Scale = 0.2, To = DROP, N = 0.5 },
		{ DROP, "Embers", V3(-14, -2, 0), Color = PALE, Wide = V3(30, 1, 40), Scale = 0.3, To = DIE, N = 0.6 },
		{ DIE, "Embers", V3(0, -5, 45), Color = PALE, Wide = V3(50, 1, 20), Scale = 0.35, To = OUT, N = 0.7 },
		{ SEW - 0.6, "Threads", spot, Color = PINK, N = 1.4, Scale = 0.8, To = SEW + 0.2 },
		{ SEW, "Tear", spot, Color = PINK, N = 1.4, Scale = 1 },
		{ SEW + 0.02, "Scraps", spot, Color = VIOLET, N = 1.6, Scale = 1.2 },
		{
			OUT,
			"Scraps",
			V3(0, 22, 45),
			Color = VIOLET,
			N = 0.35,
			Wide = V3(50, 1, 18),
			Dir = Enum.NormalId.Bottom,
			To = Film.Total,
		},
		{ OUT, "Embers", V3(0, -5, 43), Color = PINK, Wide = V3(50, 1, 20), Scale = 0.5, To = Film.Total },
	})

	local body = stage.die(die.Id, DIE_SIZE, die.Light)
	body.model:PivotTo(CF(0, -3000, 0))
	kit.words("SECRET DROP!", die.Light, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.055), OUT + 0.3)
	kit.words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.12), OUT + 0.6)
	stage.at(SNAP, function()
		stage.shake(0.35)
	end)
	stage.at(WARP + 0.4, function()
		stage.shake(0.9)
	end)
	stage.at(SEWN, function()
		stage.shake(1)
	end)
	stage.at(SEW, function()
		stage.flash(PINK, 0.4, 0.4)
		stage.shake(0.5)
	end)

	local function sweepUp() -- a cut leaves no sparks of the last place behind
		for _, e in stage.folder:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e:Clear()
			end
		end
		key.Brightness, rim.Brightness, soulLamp.Brightness = 0, 0, 0
	end
	local cam = stage.camera
	local shots = {
		{ -- 1: one guest
			from = HALL,
			enter = function()
				sweepUp()
				dress()
			end,
			step = function(t)
				burn(function()
					return 0.8
				end)
				show(t)
				project(t, 1)
				guest.stand(CF(0, 0, 0) * AROUND, "FilmSeat", t % 2.4)
				rimAt(V3(0, 9, 5))
				rim.Color, rim.Brightness = PALE, 0.7
				local c = hold(t, 0, TURN)
				cam(
					path({ { -0.5, V3(3, 13.5, -31) }, { 4.8, V3(0.6, 8.8, -11.5) } }, c),
					path({ { -0.5, V3(0, 8.5, 20) }, { 4.8, V3(0, 7.6, 12) } }, c),
					path({ { 0, 60 }, { 4.6, 52 } }, c)
				)
			end,
		},
		{ -- 2: too far
			from = TURN,
			enter = function()
				sweepUp()
				dress()
			end,
			step = function(t)
				local s, after = t - TURN, t - SNAP
				burn(function()
					return 0.8
				end)
				show(math.min(t, SNAP), ramp(after, 0, 1.5) ^ 1.6 * 1.05)
				project(t, 1)
				guest.stand(CF(0, 0, 0) * AROUND, "FilmTurn", s)
				look(ramp(after, 0, 0.12))
				rimAt(V3(1, 9, 5))
				rim.Color, rim.Brightness = PALE, 1
				keyAt(V3(-3.4, 8.5, -7))
				key.Color = rgb(206, 170, 255)
				key.Brightness = 0.25 + 0.35 * ramp(after, 0, 0.2)
				local c = hold(s, 0, 3.8)
				cam(
					path({
						{ 0, V3(0.9, 7.6, -9.6) },
						{ 0.9, V3(0.6, 7.3, -8.2) },
						{ 2.15, V3(0.6, 7.3, -8.1) },
						{ 2.35, V3(0.5, 7.2, -7) },
						{ 3.9, V3(0.4, 7.1, -6.2) },
					}, c),
					path({ { 0, V3(0, 6.9, 0) }, { 3.9, V3(0, 6.7, 0) } }, c),
					46
				)
			end,
		},
		{ -- 3: where is he?
			from = EMPTY,
			enter = function()
				sweepUp()
				dress()
			end,
			step = function(t)
				local s = t - EMPTY
				local on = if t < LEAVES then 0 else 1
				local gone = ramp(s, 1.2, 1.4)
				burn(function(i)
					return on * (1 - ramp(s, 1.05 + 0.19 * i, 1.09 + 0.19 * i))
				end)
				show(nil, nil, on * (1 - gone) * flicker(t * 1.7) + 0.05)
				project(t, on * (1 - gone))
				houseLamp.Brightness = 0.35
				local c = hold(s, 0, 4)
				local from = path({
					{ 0, V3(0.4, 7.1, -6.2) },
					{ 1, V3(0.4, 7.3, -6.6) },
					{ 2.8, V3(0.2, 7.6, -8) },
					{ 4, V3(0, 7.6, -8.4) },
				}, c)
				local to = path({
					{ 0, V3(0, 6.7, 0) },
					{ 0.75, V3(0, 5.8, 0) },
					{ 1.3, V3(12, 7.4, 1) },
					{ 1.65, V3(12, 7.4, 1) },
					{ 2.15, V3(-12, 7.2, 0) },
					{ 2.45, V3(-12, 7.2, 0) },
					{ 2.9, V3(0, 7, 2) },
				}, c)
				cam(from, to, 54)
				local come = ramp(s, 2.9, 3.25)
				if come > 0 then
					local lens = CFrame.lookAt(from, to)
					local wave = if s > 3.25 then math.sin((s - 3.25) * 15) else 0
					local slide = 1 - (1 - come) ^ 3
					near(
						lens * CF(-6.4 + 3.9 * slide, -2.9, -6.6) * AROUND * turned(0, 0, rad(14 + 15 * wave)),
						0.27,
						12 + 9 * math.sin(s * 15 + 1),
						5
					)
					keyAt((lens * CF(1.4, 0.8, -2)).Position)
					key.Color, key.Brightness = rgb(214, 190, 235), 0.42 * come
				end
				rimAt(from + V3(0, 3, 9))
				rim.Color, rim.Brightness = PINK, 0.7 * come
			end,
		},
		{ -- 4: one hand on the wall
			from = TOUCH,
			enter = function()
				sweepUp()
				dress()
			end,
			step = function(t)
				local s, after = t - TOUCH, t - PRESS
				burn(function(i)
					return if i > 4 then 0.8 else 0.25
				end)
				guest.stand(CF(40.6, 0, 2.4) * turned(0, rad(-10), 0), "FilmTouch", s)
				look(1)
				for i, ring in ripples do
					local age = after - 0.16 * (i - 1)
					if age > 0 then
						ring(V3(44.2, 7.6, 1.2), 18 * age + 2, 18 * age + 2, 0, math.max(0.8 - 1.4 * age, 0))
					end
				end
				keyAt(V3(38, 11, -7))
				key.Color, key.Brightness = rgb(214, 196, 240), 0.55
				rimAt(V3(42.8, 8, 0))
				rim.Color, rim.Brightness = PINK, 0.8 * ramp(after, 0, 0.1)
				houseLamp.Brightness = 0.4
				houseAt(V3(20, 16, 8))
				local c = hold(s, 0, 1.2)
				cam(path({ { 0, V3(42.4, 8.4, -9.6) }, { 1.3, V3(42.1, 8.2, -8.4) } }, c), V3(41.6, 6.2, 2), 50)
			end,
		},
		{ -- 5: the house goes soft
			from = WARP,
			enter = sweepUp,
			step = function(t)
				local s = t - WARP
				local w = ramp(s, 0, 2.8)
				local soft = w * w * (3 - 2 * w)
				local pivot, unpivot = CF(0, 11, 0), CF(0, -11, 0)
				local function bend(cf: CFrame): CFrame -- wrung like a wet cloth, round the line from us to the screen
					local p = cf.Position
					local a = soft * (0.0155 * (p.Z + 20))
						+ (if still then 0 else 0.05 * soft * math.sin(t * 5 + p.Z * 0.2 + p.X * 0.1))
					return pivot
						* turned(0, 0, a)
						* unpivot
						* CF(0, soft * 1.6 * math.sin(p.X * 0.16 + t * 2.4), 0)
						* cf
				end
				dress(bend)
				burn(function(i)
					return if i > 3 then 0.7 else 0.4
				end, function(pos)
					return bend(CF(pos)).Position
				end)
				show(nil, nil, 0)
				sheet.part.Color = BLACK:Lerp(rgb(150, 34, 92), 0.15 + 0.85 * soft)
				sheet.put(bend(CF(0, 12.6, 57.2)))
				local rise = ramp(s, 0.35, 2.1)
				rise = 1 - (1 - rise) ^ 3
				local lock = ramp(s, 1.5, 2.9)
				local breathe = 0.4 * math.sin(s * 2.2)
				for i, side in { 1, -1 } do
					local wrist = CF(side * (19.5 - 4.5 * lock), -26 + 32 * rise + breathe, 7 + side * 0.9)
						* turned(rad(-10), 0, 0)
						* turned(0, 0, rad(side * (4 + 50 * lock)));
					(if i == 1 then near else other)(wrist, 0.92, 6 + 34 * lock, 6 - 4 * lock)
					arms[i].put(wrist * turned(0, 0, rad(side * -34 * lock)), 0.92)
				end
				houseAt(V3(0, 13, 10))
				houseLamp.Brightness = 0.45
				rimAt(V3(0, 9, 16))
				rim.Color, rim.Brightness = PINK, 1.0 * soft
				keyAt(V3(0, 6, -14))
				key.Color, key.Brightness = rgb(206, 180, 240), 0.4
				halo(V3(0, 10, 40), 40 * soft, 40 * soft, 0, 0.4)
				local c = hold(s, 0, 3.4)
				cam(
					path({ { 0, V3(0, 8.6, -12) }, { 3.5, V3(0, 12.4, -21) } }, c),
					path({ { 0, V3(0, 8, 10) }, { 3.5, V3(0, 14, 6) } }, c),
					path({ { 0, 58 }, { 3.5, 72 } }, c),
					if still then 0 else -0.1 * soft
				)
			end,
		},
		{ -- 6: a shadow play
			from = SHADOW,
			enter = function()
				sweepUp()
				houseLamp.Brightness, screenLamp.Brightness = 0, 0
				back.put(CF(0, 14, 30))
				floor_.put(CF(0, -11, 0))
				show(SNAP)
				count.Visible = false
				sheet.part.Color = rgb(112, 106, 130)
				sheet.put(CF(0, 17, 29.2), V3(2.4, 2.4, 1))
				for _, r in audience do
					r[1].put(r[2], 1.1)
				end
			end,
			step = function(t)
				local s = t - SHADOW
				local apart = 0
				for i, at in { 0.35, 0.8, 1.25 } do -- three heartbeats, and he comes further apart with every one
					local age = s - at
					if age > 0 then
						apart += (0.2 + 0.13 * i) * (1 - math.exp(-9 * age) * math.cos(age * 20))
					end
				end
				local sew = ramp(t, SHADOW + 1.6, SEWN)
				local form = 1 - (1 - sew) ^ 3
				apart *= 1 - form
				local after = t - SEWN
				if s <= 0.3 or s >= 1.6 then
					halo(V3(0, 16, 27), 90, 70, 0, 0.32)
				end
				local jolt = if after > 0 then 0.12 * math.exp(-5 * after) * math.cos(after * 26) else 0
				local breathe = if still then 0 else 0.02 * math.sin(s * 3)
				local k = 1.02 + 0.52 * form + jolt + breathe
				local root = CF(0, -1, 10) * CF(0, 9.8 * k + 2.2 * apart, 0)
				local function put(name: string, cf: CFrame, flip: boolean?)
					shadow[name].put(root * cf, if flip then V3(k, k, k) else k)
				end
				local lean = turned(0, 0, 0.05 * math.sin(s * 1.7) - 0.05)
				put("Body", lean)
				local neck = lean * CF(0, (7.6 + 3.4 * apart) * k, 0.1) * turned(0, 0, 0.5 * apart + 0.24 * form)
				put("Head", neck)
				put("Hair", neck * CF(0, 0, 0.1) * turned(0, 0, 0.04 * math.sin(s * 4)))
				for i, side in { 1, -1 } do
					local letter = if i == 1 then "L" else "R"
					local up = rad(side * (14 + 30 * apart + (66 + 5 * math.sin(s * 2.1 + i)) * form))
					local arm = lean * CF(side * (2.7 + 3.6 * apart) * k, (6.5 + 0.8 * apart) * k, 0) * turned(0, 0, up)
					put("Upper" .. letter, arm)
					put(
						"Claw" .. letter,
						arm
							* CF(side * 1.2 * apart * k, (-4.9 - 1.9 * apart) * k, 0)
							* turned(0, 0, rad(side * (8 - 20 * apart + 58 * form)))
							* turned(0, if i == 1 then math.pi else 0, 0)
					)
					local leg = lean
						* CF(side * (1.1 + 1.9 * apart) * k, (-0.2 - 1.6 * apart) * k, 0)
						* turned(0, 0, rad(side * (6 + 12 * form)))
					put("Thigh" .. letter, leg)
					put(
						"Shin" .. letter,
						leg
							* CF(0, (-4.3 - 1.3 * apart) * k, 0)
							* turned(0, 0, rad(side * -(5 + 10 * form)))
							* turned(0, if i == 1 then 0 else math.pi, 0)
					)
				end
				for i, tail in tails do -- what he sews on: long torn arms of cloth
					local side = i % 2 * 2 - 1
					local out = ramp(sew, 0.1 * i, 0.4 + 0.1 * i)
					if out > 0 then
						tail.put(
							root
								* CF(side * 0.8 * k, (3.4 + 1.1 * (i // 2)) * k, 0.4)
								* turned(0, 0, rad(side * (24 + 26 * ((i + 1) // 2) + 5 * math.sin(s * 2.4 + i))))
								* turned(0, if side > 0 then math.pi else 0, 0),
							V3(1, 1, 1) * out * (1.05 + 0.12 * (i % 3))
						)
					end
				end
				if s > 1.45 then
					threads.part.Transparency = ramp(after, 0.1, 0.6)
					threads.put(root * CF(0, 4 * k, -1), 0.25 + 0.9 * ramp(s, 1.45, 1.8) - 0.75 * form)
					lace.put(root * lean * CF(0, 0, -0.3), V3(k, k * math.max(form, 0.05), k))
				end
				if after > 0 then
					shine.put(root * neck * CF(0, 0, -0.3), k * math.min(1 + 0.5 * math.exp(-8 * after), 1.5))
				end
				if s > 0.3 and s < 1.6 then
					local beat = math.exp(-6 * ((s - 0.35) % 0.45))
					halo(V3(0, 16, 27), 90 + 30 * beat, 70 + 24 * beat, 0, 0.32 + 0.2 * beat)
				end
				local c = if still then 3.4 else s -- reduced motion: from where he fits in at his tallest
				cam(
					path({
						{ 0, V3(0, 8, -21) },
						{ 1.6, V3(0, 9.6, -27) },
						{ 2.7, V3(0, 10.5, -31) },
						{ 4.2, V3(0, 11, -34) },
					}, c),
					path({
						{ 0, V3(0, 11, 10) },
						{ 1.6, V3(0, 15.5, 10) },
						{ 2.7, V3(0, 17, 10) },
						{ 4.2, V3(0, 17.5, 10) },
					}, c),
					52
				)
			end,
		},
		{ -- 7: like clay
			from = KNEAD,
			enter = function()
				sweepUp()
				dress()
				houseLamp.Brightness, screenLamp.Brightness = 0, 0
			end,
			step = function(t)
				local s = t - KNEAD
				burn(function()
					return 0.3
				end)
				show(nil, nil, 0.3)
				guest.stand(CF(0, -5, 42.6), "FilmKnead", s)
				look(0.8)
				for i, h in hung do
					local swing = CF(h[1] + V3(0, 24, 0))
						* turned(0, 0, 0.035 * math.sin(t * 1.3 + i * 2))
						* CF(0, -24, 0)
					h[2].put(swing * turned(0, 0.4 * math.sin(t + i), 0), 1.15)
					h[3].put(swing * turned(0, 0.4 * math.sin(t + i), 0) * CF(0, 0, -0.35), 1.1)
					h[4].put(swing * CF(0, 13, 0))
				end
				local press, n, last = 0, 0, 0
				for i, at in SQUEEZES do
					if s > at - 0.13 then
						press = if s < at then ramp(s, at - 0.13, at) else math.max(1 - (s - at) / 0.2, 0)
					end
					if s > at then
						n, last = i, at
					end
				end
				local turnTo = (n + ramp(s, last + 0.05, last + 0.28) - 1) * math.pi / 2
				local done = ramp(s, SQUEEZES[8], SQUEEZES[8] + 0.25)
				local at = V3(0, 0.1 + 0.12 * math.sin(s * 3.9) + 0.35 * done, 38.4)
				local which = if n < 3 then 1 elseif n < 7 then 2 else 3
				local wide = 1 - 0.3 * press
				soul(
					which,
					CF(at)
						* turned(
							0.35 * done,
							(if n > 0 then turnTo else 0) * 0.5 + 0.55 * done,
							0.12 * math.sin(s * 5) * (1 - done)
						),
					V3(wide, 1 + 0.32 * press, 1 + 0.16 * press) * (0.82 + 0.1 * done),
					1 + 0.35 * press + 0.7 * done
				)
				soulLamp.Brightness = 0.7 + 0.3 * press + 0.4 * done
				if n < 6 then
					face.put(
						CF(at) * CF(0, 0.02, -0.05) * turned(0, 0, 0.2 * math.sin(s * 9)),
						V3(1, 1 - 0.55 * press, 1) * 0.85
					)
				else
					face.hide()
				end
				local grip = 0.5 * (1 - press) + 0.75 * done + 0.12
				local open = 1 - ramp(s, 0, 0.3)
				near(
					CF(2.75 + grip + 2 * open, -2.4 - 0.2 * press - open, 38.8)
						* turned(rad(-8), 0, 0)
						* turned(0, 0, rad(30))
						* turned(0, rad(52), 0),
					0.21,
					24 + 16 * press - 16 * done,
					4 + 4 * done
				)
				other(
					CF(-2.75 - grip - 2 * open, -2.4 + 0.2 * press - open, 38.8)
						* turned(rad(-8), 0, 0)
						* turned(0, 0, rad(-30))
						* turned(0, rad(-52), 0),
					0.21,
					24 + 16 * press - 16 * done,
					4 + 4 * done
				)
				rimAt(V3(0, 7, 49))
				rim.Color, rim.Brightness = PALE, 0.7
				keyAt(V3(-4, 3, 33))
				key.Color, key.Brightness = rgb(200, 180, 235), 0.2
				local c = hold(s, 0, 4)
				cam(
					path({ { 0, V3(0.4, 0.5, 31.4) }, { 4.1, V3(-0.2, 0.7, 32.2) } }, c),
					path({ { 0, V3(0, 0.7, 38.4) }, { 4.1, V3(0, 1.1, 38.4) } }, c),
					46
				)
			end,
		},
		{ -- 8: he lets it fall
			from = DROP,
			enter = function()
				sweepUp()
				dress()
				pop.put(CF(-16.6, -0.9, 8.5) * turned(0, 0.4, 1.45), 1.5)
				corn[1].put(CF(-14.4, -1.95, 9.6), 0.8)
			end,
			step = function(t)
				local s, after = t - DROP, t - FALL
				burn(function(i)
					return if i > 4 then 0.85 else 0.3
				end)
				project(t, 1)
				screenLamp.Brightness = 0.15
				guest.stand(CF(-14.1, 1, -5) * AROUND, "FilmGive", s)
				look(0.7)
				local palm = guest.bone("Hand_R").Position + V3(0, 1.25, 0.5)
				local cube, spin = palm, 0
				if after > 0 then -- down the steps, one hollow knock on each
					local hits = {
						{ 0, palm.Y, palm.Z },
						{ 0.3, 0.75, -0.4 },
						{ 0.68, -0.25, 4.6 },
						{ 1.02, -1.25, 9.6 },
						{ 1.36, -2.25, 14.6 },
					}
					for i = 1, #hits - 1 do
						local a, b = hits[i], hits[i + 1]
						if after >= a[1] then
							local u = math.min((after - a[1]) / (b[1] - a[1]), 1)
							local arch = if i == 1 then 0 else 2.3 * 4 * u * (1 - u)
							local y = if i == 1 then a[2] + (b[2] - a[2]) * u * u else a[2] + (b[2] - a[2]) * u + arch
							cube = V3(palm.X + (-14.1 - palm.X) * math.min(after / 0.6, 1), y, a[3] + (b[3] - a[3]) * u)
						end
					end
					spin = after * 7
				end
				soul(3, CF(cube) * turned(spin, 0.5 + spin * 0.3, 0), 0.85, 1.2, V3(-0.8, 1.6, 2.6))
				soulLamp.Brightness = 0.55
				halo(V3(0, 29, -29), 34, 34, 0, 0.6)
				rimAt(V3(-13, 12, -14))
				rim.Color, rim.Brightness = PALE, 0.55
				keyAt(V3(-18, 5, 6))
				key.Color, key.Brightness = rgb(214, 196, 236), 0.2
				local c = hold(s, 0, 2.8)
				cam(
					path(
						{ { 0, V3(-14.9, 2.8, 8.5) }, { 1.35, V3(-14.8, 2.6, 9.2) }, { 2.8, V3(-14.5, 0.8, 20.5) } },
						c
					),
					path({
						{ 0, V3(-14.1, 6.6, -5) },
						{ 1.35, V3(-14.1, 6.2, -5) },
						{ 1.75, V3(-14.2, 2.4, -1) },
						{ 2.8, V3(-14, -0.4, 11) },
					}, c),
					50
				)
			end,
		},
		{ -- 9: the die
			from = DIE,
			enter = function()
				sweepUp()
				dress()
				corn[1].put(CF(8, -5, 35.5), 0.9)
				corn[2].put(CF(-8, -5, 38) * turned(0, 1.8, 0), 1)
				pop.put(CF(7.6, -4, 36.4) * turned(0, 0.4, 1.5), 1.5)
				reels[1].put(CF(-12, -5, 46) * turned(0, 2.6, 0), 1)
				reels[2].put(CF(14, -1.2, 50) * turned(rad(-76), 0.3, 0), 1)
			end,
			step = function(t)
				local s = t - DIE
				local dark = ramp(t, OUT, OUT + 0.08)
				local glow = ramp(t, OUT + 0.15, OUT + 0.5)
				burn(function()
					return 0.45 * (1 - dark)
				end)
				local sputter = if t > OUT - 0.35 and not still then 0.7 + 0.3 * math.sin(t * 40) else 1
				show(nil, nil, (1 - dark) * 0.68 * sputter * flicker(t) + 0.02)
				project(t, (1 - dark) * sputter)
				screenLamp.Brightness *= 0.5
				Kit.Grade(light({
					Ambient = rgb(74, 62, 98):Lerp(rgb(52, 34, 66), dark),
					Density = 0,
					Focus = 15,
					Sharp = 9,
					Blur = 0.4,
				}))
				for i, n in needles do -- they come out of the dark and stick
					local age = t - n[4]
					if age > -0.12 then
						local fall = math.max(-age / 0.12, 0)
						local tremble = if age > 0 then 0.09 * math.exp(-7 * age) * math.sin(age * 60) else 0
						n[1].put(CF(n[2] + V3(0, 26 * fall, 0)) * turned(0.05, i * 1.1, n[3] + tremble), 1)
					end
				end
				-- the cube rolls in and stops, the threads sew it a skin
				local roll = 1 - (1 - ramp(s, 0, 0.75)) ^ 2
				local size = 2.75
				if t < SEW then
					local pinch = ramp(t, SEW - 0.5, SEW)
					local hop = 1.6 * math.abs(math.sin(math.min(s / 0.75, 1) * math.pi * 1.5)) * (1 - roll)
					local cf = CF(spot + V3(-17 * (1 - roll), hop, -5 * (1 - roll)))
						* turned(0, 0.55, 0)
						* turned(0, 0, -(1 - roll) * 3 * math.pi / 2)
					soul(3, cf, V3(1 + 0.1 * math.sin(pinch * 30) * pinch, 1 - 0.12 * pinch, 1) * size, 2 + pinch)
					soulLamp.Brightness = 0.05 + 0.3 * pinch
				else
					soul(0, CF(spot), 1, 1.6 * (1 - dark) + 2.4 * glow)
					soulLamp.Brightness = 0.4 + 0.3 * glow
					soulAt(spot + V3(0, 1, -5))
					local pop_ = 1 + 0 * t
					body.model:PivotTo(
						stage.origin
							* CF(spot + V3(0, 0.9 * math.max(0, 1 - ((t - SEW) / 0.16 - 1) ^ 2) * pop_, 0))
							* turned(0, 0.55 + path({ { 0, -0.5 }, { 0.5, 0 }, { 5, 0.2 } }, t - SEW), 0)
					)
				end
				for i, p in pulls do
					local on = ramp(t, SEW - 0.75 + 0.06 * i, SEW - 0.5 + 0.06 * i)
						* (1 - ramp(t, SEW + 0.05, SEW + 0.3))
					if on > 0 then
						local n = needles[i]
						local top = n[2] + V3(0, 11.6, 0)
						local to = top:Lerp(spot, on)
						local mid = (top + to) / 2
						p.put(
							CFrame.lookAt(mid, to) * turned(0, math.pi / 2, 0),
							V3(math.max((to - top).Magnitude, 0.1), 1.4, 1.4)
						)
					else
						p.hide()
					end
				end
				smile.part.Color = BLACK:Lerp(PINK, math.max(0.3 * ramp(t, SEW, SEW + 0.4) * (1 - dark), 0.8 * glow))
				eyes.part.Color = smile.part.Color
				if t > SEW then
					local wide = 0.9 + 0.1 * path({ { 0, 0 }, { 1.2, 1 }, { 9, 1 } }, t - SEW)
					smile.put(CF(0, 8, 56.6), V3(wide * 1.25, 1.1, 1))
					eyes.put(CF(0, -1.2 + 3 * (1 - glow), 56.6), V3(1, 0.7 + 0.3 * glow, 1))
				end
				halo(V3(0, 12, 54), 60 * (1 - dark) + 70 * glow, 40, 0, 0.2 * (1 - dark))
				keyAt(V3(-6, 6, 28))
				key.Color = PALE:Lerp(rgb(255, 150, 215), dark)
				key.Brightness = 0.3 - 0.3 * dark + 0.45 * glow
				rimAt(V3(4, 6, 49))
				rim.Color = PALE:Lerp(PINK, dark)
				rim.Brightness = 0.6 - 0.6 * dark + 0.9 * glow
				local c = hold(s, 0, 5.2)
				cam(
					path({ { 0, V3(-1.6, -2.4, 24) }, { 1.5, V3(-0.6, -1.6, 23.8) }, { 5.3, V3(0, -1, 23.2) } }, c),
					path({ { 0, V3(-3, -1.6, 39) }, { 0.8, V3(0, -1.6, 39) }, { 5.3, V3(0, -1.9, 39) } }, c),
					52
				)
			end,
		},
	}
	return kit.shots(Film, function() end, shots, particles)
end

return Film
