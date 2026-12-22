-- Rare trait reveals, one show per rarity on ShowStage's black stage. Both start with the same blackout (0.15 to 0.55 s).
--   Mythic (3.7 s)  a falling star lands, a crystal flower opens round the trait, everything rises: pink and violet, weightless.
--   Secret (4.8 s)  a red seal beats twice in the dark, three cuts split it, it breaks, and the trait stands in a burning eclipse.
-- TraitCutscene.Play(trait) yields until it is over; never errors.
local TweenService = game:GetService("TweenService")

local FxCore = require(script.Parent.Parent.Effects.FxCore)
local ShowStage = require(script.Parent.Parent.Effects.ShowStage)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ease = FxCore.Easing
local C = Color3.fromRGB
local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local ICON = 6 -- studs the trait's icon is wide

local TraitCutscene = {}

-- 0 to 1 while t runs from a to b
local function ramp(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function curve(...): NumberSequence
	local keys = {}
	for i, k in { ... } do
		keys[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(keys)
end
local FADE = curve({ 0, 0 }, { 0.6, 0.15 }, { 1, 1 })
local SHRINK = curve({ 0, 0.6 }, { 0.15, 1 }, { 1, 0 })

local function sized(k: number, sequence: NumberSequence): NumberSequence
	local keys = {}
	for i, p in sequence.Keypoints do
		keys[i] = NumberSequenceKeypoint.new(p.Time, p.Value * k)
	end
	return NumberSequence.new(keys)
end

-- The trait's icon in the scene, on a black copy of itself so it reads on any light. lit = false: its dark shape only.
local function icon(stage, trait, lit: boolean, dark: Color3)
	local art = TraitVisual.Art(trait.Id)
	local back, under = stage.card(art, Color3.new(0, 0, 0))
	local front, over = stage.card(art, WHITE)
	local tones = TraitVisual.Colors[trait.Rarity]
	under.LightEmission, over.LightEmission = 0, if lit then 0.35 else 0
	over.Color = if lit
		then ColorSequence.new(tones[2]:Lerp(WHITE, 0.55), tones[1]:Lerp(WHITE, 0.15))
		else ColorSequence.new(dark)
	return {
		beam = over,
		show = function(on: boolean, scale: number, pos: Vector3?)
			local at, size, seen = pos or Vector3.zero, ICON * scale, if on then 1 else 0
			back(at + V3(0, -0.12, 0.5), size * 1.09, size * 1.09, 0, seen * 0.9)
			front(at + V3(0, 0, 0.7), size, size, 0, seen)
		end,
	}
end

-- Rarity and name under the icon: they slam in at `time`.
local function titles(stage, trait, time: number, colour: Color3, from: number)
	local rows = {
		{ string.upper(trait.Rarity), 0.76, 0.055, colour },
		{ string.upper(trait.Name), 0.845, 0.115, WHITE },
	}
	for i, row in rows do
		local label = stage.text({
			Text = row[1],
			TextColor3 = row[4],
			Position = UDim2.fromScale(0.5, row[2]),
			Size = UDim2.fromScale(0.8, row[3] * from),
			TextTransparency = 1,
			Visible = false,
		})
		stage.at(time + 0.1 * (i - 1), function()
			label.Visible = true
			TweenService:Create(label, TweenInfo.new(if stage.reduced then 0 else 0.28, Enum.EasingStyle.Back), {
				Size = UDim2.fromScale(0.8, row[3]),
			}):Play()
			TweenService:Create(label, TweenInfo.new(0.15), { TextTransparency = 0 }):Play()
		end)
	end
end

-- Mythic ---------------------------------------------------------------------------------------------------------------

local MYTHIC = { fall = 0.55, land = 1.0, reveal = 1.7, total = 3.7 }
local PINK, VIOLET = C(255, 90, 185), C(150, 80, 255)

local function mythic(stage, trait)
	local M = MYTHIC
	local star, tail = stage.card("Flare", PINK, 0.7), stage.card("SoftGlow", PINK, 0.2)
	local aurora = { stage.card("SoftGlow", VIOLET), (stage.card("SoftGlow", PINK)) }
	local haze = stage.card("SoftGlow", VIOLET)
	local rays = stage.card("StarBurst", PINK)
	local halo, sigil = stage.card("RingThin", PINK, 0.4), stage.card("OrbitDiamonds", WHITE, 0)
	local waves = {}
	for i = 1, 3 do
		waves[i] = stage.card(if i == 2 then "Shockwave" else "RingThin", if i == 2 then VIOLET else PINK, 0.3)
	end
	local petals = {}
	for i = 1, 16 do -- two rings of eight crystals
		petals[i] = stage.card("CrystalShard", if i % 2 == 0 then PINK else VIOLET, if i > 8 then 0.45 else 0.15)
	end
	local trail = stage.emitter("Sparkle4", {
		Color = ColorSequence.new(PINK, VIOLET),
		Lifetime = NumberRange.new(0.4, 0.9),
		Speed = NumberRange.new(0.5, 3),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 90,
		Size = sized(1.1, SHRINK),
	})
	local dust = stage.emitter("ManaMote", { -- drifts up through the whole picture
		Color = ColorSequence.new(PINK:Lerp(WHITE, 0.3), VIOLET),
		Lifetime = NumberRange.new(1.6, 2.6),
		Speed = NumberRange.new(2.5, 6),
		SpreadAngle = Vector2.new(35, 35),
		Rate = 34,
		Size = sized(0.5, SHRINK),
		RotSpeed = NumberRange.new(-60, 60),
	}, V3(0, -9, -3), 30)
	local burst = stage.emitter("Sparkle4", {
		Color = ColorSequence.new(WHITE, PINK),
		Lifetime = NumberRange.new(0.7, 1.5),
		Speed = NumberRange.new(6, 20),
		Drag = 3,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V3(0, 3, 0),
		Size = sized(1.5, SHRINK),
		Rotation = NumberRange.new(0, 360),
	})
	local gems = stage.emitter("CrystalShard", {
		Color = ColorSequence.new(PINK, VIOLET),
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(8, 17),
		Drag = 2.5,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V3(0, 2, 0),
		Size = curve({ 0, 1.3 }, { 1, 0 }),
		Transparency = FADE,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-160, 160),
	})
	local dark = C(44, 20, 58)
	local shape, hero = icon(stage, trait, false, dark), icon(stage, trait, true, dark)

	stage.at(M.fall, function()
		trail.Enabled = true
	end)
	stage.at(M.land, function()
		trail.Enabled = false
		dust.Enabled = true
		burst:Emit(26)
		stage.shake(0.25)
	end)
	stage.at(M.reveal, function()
		burst:Emit(60)
		gems:Emit(26)
		stage.flash(C(255, 190, 235), 0.6, 0.35)
		stage.shake(0.3)
	end)
	if not stage.reduced then
		stage.at(M.reveal + 0.2, function()
			stage.sound("MythicSparkle")
		end)
	end
	titles(stage, trait, M.reveal + 0.15, PINK:Lerp(WHITE, 0.35), 0.5)

	return function(t)
		-- the star falls in an arc from the upper right
		local f = ease.quadIn(ramp(t, M.fall, M.land))
		local at = V3(13 * (1 - f), 10 * (1 - f) ^ 1.6, -2)
		local falling = if t < M.land then 1 else 0
		star(at, 3.4, 3.4, t * 3, falling)
		local back = V3(13, 16 * (1 - f) ^ 0.6, 0).Unit -- against its flight
		tail(at + back * 2.6, 1.5, 8, math.atan2(back.X, back.Y), falling * 0.9)
		trail.Parent.Position = at

		local open = ease.backOut(ramp(t, M.land, M.land + 0.6))
		local after = math.max(t - M.reveal, 0)
		local lit = ramp(t, M.land, M.land + 0.35)
		local shown = if after > 0 then 1 else 0
		local flare = shown * math.exp(-4 * after)
		haze(V3(0, 0, -8), 26 + 8 * flare, 26 + 8 * flare, 0, lit * (0.3 + 0.25 * shown))
		for i, band in aurora do
			local drift = math.sin(t * 0.7 + i * 2) * 2
			band(
				V3(drift, if i == 1 then 3 else -3.4, -12),
				15,
				54,
				math.rad(90 + (if i == 1 then 8 else -10)),
				lit * 0.4
			)
		end
		rays(
			V3(0, 0, -6),
			20 * open + 10 * flare,
			20 * open + 10 * flare,
			t * 0.35,
			lit * (0.12 + 0.3 * shown * math.min(after * 3, 1))
		)
		halo(V3(0, 0, -2), 10.5 * open, 10.5 * open, 0, lit * 0.8)
		sigil(V3(0, 0, -2.2), 12.6 * open, 12.6 * open, -t * 0.5, lit * 0.75)
		for i, wave in waves do
			local start = if i < 3 then M.land else M.reveal
			local w = ramp(t, start + 0.08 * (i - 1), start + 0.75)
			wave(
				V3(0, 0, -1),
				4 + 26 * ease.quadOut(w),
				4 + 26 * ease.quadOut(w),
				0,
				if t < start then 0 else (1 - w) * 0.9
			)
		end
		-- the flower opens, turns, and blows outwards slowly after the reveal
		for i, petal in petals do
			local inner = i > 8
			local turn = (i % 8) * math.pi / 4 + (if inner then math.pi / 8 - t * 0.35 else t * 0.25)
			local bloom = ease.backOut(ramp(t, M.land + 0.02 * (i % 8), M.land + 0.55 + 0.02 * (i % 8)))
			local reach = (if inner then 3.9 else 5.6) * bloom * (1 + 0.16 * ease.quadOut(math.min(after, 1)))
			local h = (if inner then 3 else 4.4) * bloom
			petal(
				V3(math.sin(turn) * reach, math.cos(turn) * reach, if inner then -1.4 else -1.8),
				h,
				h,
				turn,
				lit * (if inner then 0.95 else 0.8)
			)
		end
		local band = 0.12 + 0.76 * ramp(t, M.land + 0.05, M.reveal) -- a band of light slides down the dark shape
		shape.beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, dark),
			ColorSequenceKeypoint.new(band - 0.1, dark),
			ColorSequenceKeypoint.new(band, C(255, 200, 240)),
			ColorSequenceKeypoint.new(band + 0.1, dark),
			ColorSequenceKeypoint.new(1, dark),
		})
		shape.show(t >= M.land and after == 0, 0.82 * open)
		hero.show(after > 0, if stage.reduced then 1 else 1 + 0.45 * math.exp(-9 * after) + 0.02 * math.sin(t * 2.4))

		local pull = if stage.reduced then 0 else 1
		local close = ease.quadInOut(ramp(t, M.land, M.reveal))
		stage.camera(
			V3(pull * 1.2 * math.sin(t * 0.6), pull * 0.5, 21 - 3 * close - 1.1 * pull * math.min(after, 1.6)),
			V3(0, -1.1, 0),
			50 - 6 * flare * pull
		)
	end
end

-- Secret ---------------------------------------------------------------------------------------------------------------

local SECRET = { beat = 0.6, beat2 = 1.0, cut = { 1.45, 1.6, 1.75 }, split = 2.1, total = 4.8 }
local SLASH = { { -34, 0.6 }, { 27, -0.5 }, { -78, 0 } } -- each cut's tilt in degrees and offset in studs
local RED, ORANGE = C(255, 26, 40), C(255, 120, 24)

local function secret(stage, trait)
	local S = SECRET
	local gloom = stage.card("SoftGlow", RED)
	local seal = { stage.card("CK_RuneSeal", RED), (stage.card("MO_SpikeRing", RED)) }
	local cracks = { stage.card("W2CrackVein", ORANGE, 0.35), (stage.card("CK_CrackWeb", RED, 0.1)) }
	local slashes, edges = {}, {}
	for i in SLASH do
		slashes[i], edges[i] = stage.card("Streak", WHITE), stage.card("Streak", RED)
	end
	local corona, blaze = stage.card("M02_CoronaRing2", C(255, 150, 130)), stage.card("SoftGlow", ORANGE)
	local rays = stage.card("StarBurst", RED)
	local wave, wave2 = stage.card("Shockwave", ORANGE, 0.3), stage.card("RingThin", RED, 0.4)
	local teeth = stage.card("DreadSpikeRing", RED)
	local flames = {}
	for i = 1, 18 do -- a ring of fire round the eclipse
		flames[i] = stage.card("S01_FlameTongue", if i % 3 == 0 then ORANGE else RED)
	end
	local bolts = {}
	for i = 1, 4 do
		bolts[i] = stage.card("Bolt", RED, 0.55)
	end
	local moon = make("Part", { -- unlit black: a hole in the fire
		Name = "Eclipse",
		Shape = Enum.PartType.Ball,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = Color3.new(0, 0, 0),
		Transparency = 1,
		Size = Vector3.one * 10,
		CFrame = stage.origin * CFrame.new(0, 0, -9),
	}, stage.folder)
	local sparks = stage.emitter("Ember", {
		Color = ColorSequence.new(C(255, 220, 150), RED),
		Lifetime = NumberRange.new(0.25, 0.7),
		Speed = NumberRange.new(10, 34),
		Drag = 3,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V3(0, -26, 0),
		Size = sized(0.55, SHRINK),
	})
	local shards = stage.emitter("CrystalShard", { -- the broken seal
		Color = ColorSequence.new(C(255, 70, 60), C(110, 0, 20)),
		LightEmission = 0.6,
		Lifetime = NumberRange.new(0.7, 1.5),
		Speed = NumberRange.new(12, 34),
		Drag = 2,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V3(0, -12, 0),
		Size = curve({ 0, 2.2 }, { 1, 0.4 }),
		Transparency = FADE,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-420, 420),
	})
	local embers = stage.emitter("Ember", {
		Color = ColorSequence.new(ORANGE, RED),
		Lifetime = NumberRange.new(1, 2.2),
		Speed = NumberRange.new(4, 12),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = V3(0, 6, 0),
		Rate = 60,
		Size = sized(0.45, SHRINK),
	}, V3(0, -9, -4), 30)
	local smoke = stage.emitter("Smoke1", {
		Color = ColorSequence.new(C(70, 0, 10), C(12, 0, 4)),
		LightEmission = 0.2,
		Lifetime = NumberRange.new(1.4, 2.4),
		Speed = NumberRange.new(3, 9),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 1.5,
		Size = curve({ 0, 3 }, { 1, 9 }),
		Transparency = curve({ 0, 1 }, { 0.2, 0.6 }, { 1, 1 }),
		Rotation = NumberRange.new(0, 360),
	}, V3(0, 0, -7))
	local shape, hero = icon(stage, trait, false, C(24, 0, 6)), icon(stage, trait, true, C(24, 0, 6))

	for i, time in { S.beat, S.beat2 } do
		stage.at(time, function()
			stage.shake(0.12 * i)
		end)
	end
	for i, time in S.cut do
		stage.at(time, function()
			sparks.Parent.Position = V3(0, SLASH[i][2], 0)
			sparks:Emit(22)
			stage.shake(0.55)
		end)
	end
	stage.at(S.split, function()
		shards:Emit(44)
		sparks:Emit(60)
		smoke:Emit(18)
		embers.Enabled = true
		stage.flash(C(255, 240, 230), 0.95, 0.3)
		stage.shake(1.3)
	end)
	if not stage.reduced then
		-- Bolts move in tenths of a second. Leave the name slam clear.
		local last = 0
		for _, at in { 2.3, 2.8, 3.2, 3.7, 4.1, 4.5 } do
			stage.at(at, function()
				last = if last == 0 then math.random(3) else (last - 1 + math.random(2)) % 3 + 1
				stage.sound("SecretCrackle" .. last)
			end)
		end
	end
	titles(stage, trait, S.split + 0.3, ORANGE, 2.2)

	-- the heartbeat: a sharp swell that sinks back, twice
	local function beat(t: number): number
		local b = 0
		for _, at in { S.beat, S.beat2 } do
			if t >= at then
				b = math.max(b, math.exp(-5 * (t - at)))
			end
		end
		return b
	end

	return function(t)
		local still = stage.reduced
		local after = t - S.split
		local sealed = after < 0
		local k = beat(t)
		local strain = ramp(t, S.cut[1], S.split) -- how close the seal is to breaking
		local tremble = if still then 0 else strain * 0.12
		local off = V3(math.sin(t * 90), math.cos(t * 77), 0) * tremble
		local on = if sealed then ramp(t, 0.5, 0.7) else 0

		gloom(V3(0, 0, -5), 16 + 10 * k, 16 + 10 * k, 0, if sealed then on * (0.16 + 0.55 * k + 0.3 * strain) else 0)
		local s = 1 + 0.09 * k + 0.05 * strain
		seal[1](off + V3(0, 0, -1), 10.4 * s, 10.4 * s, t * 0.25, on * (0.35 + 0.65 * math.max(k, strain)))
		seal[2](off + V3(0, 0, -1.4), 14.6 * s, 14.6 * s, -t * 0.2, on * (0.12 + 0.5 * math.max(k, strain)))
		for i, crack in cracks do
			local grow = ease.quadOut(ramp(t, S.cut[i], S.split))
			crack(off + V3(0, 0, -0.6), 7 + 9 * grow, 7 + 9 * grow, i * 1.3, if sealed then grow else 0)
		end
		for i, cut in SLASH do
			local at = S.cut[i]
			local through = ease.quadOut(ramp(t, at, at + 0.09))
			local fade = if t < at or not sealed then 0 else 1 - 0.75 * ramp(t, at + 0.1, S.split)
			local turn = math.rad(90 + cut[1])
			slashes[i](V3(0, cut[2], 1), 0.75 * fade + 0.1, 40 * through, turn, fade)
			edges[i](V3(0, cut[2], 0.8), 2.6 * fade + 0.3, 46 * through, turn, fade * 0.8)
		end
		shape.show(sealed and t > 0.55, 0.72 * s, off)

		-- the eclipse
		local up = if sealed then 0 else 1
		local a = math.max(after, 0)
		local flare = up * math.exp(-3.2 * a)
		local grow = up * ease.backOut(ramp(a, 0, 0.35))
		moon.Transparency = 1 - up
		moon.Size = Vector3.one * math.max(10.4 * grow, 0.05)
		blaze(V3(0, 0, -16), 40 + 30 * flare, 40 + 30 * flare, 0, up * (0.45 + 0.4 * flare))
		rays(V3(0, 0, -15), 46 + 30 * flare, 46 + 30 * flare, -t * 0.22, up * (0.28 + 0.4 * flare))
		corona(V3(0, 0, -9), 14.6 * grow, 14.6 * grow, t * 0.5, up)
		teeth(V3(0, 0, -12), 27 * grow, 27 * grow, t * 0.12, up * 0.3)
		for i, flame in flames do
			local turn = i * math.pi / 9 + 0.25 * math.sin(t * 1.3 + i)
			local h = (3.4 + 1.6 * math.sin(t * 9 + i * 2.1) + 5 * flare) * grow
			local r = 5.6 * grow + h * 0.42
			flame(V3(math.sin(turn) * r, math.cos(turn) * r, -9.4), 2.6, h, turn, up * 0.85)
		end
		for i, bolt in bolts do -- a new place every tenth of a second
			local slot = math.floor(t * 10) + i * 7
			local live = not still and up == 1 and (slot * 13) % 5 < 2
			local turn = (slot * 2.4) % (2 * math.pi)
			bolt(V3(math.sin(turn) * 9, math.cos(turn) * 7, -4), 4.5, 8, turn + 0.4, if live then 0.9 else 0)
		end
		local w = ramp(a, 0, 0.6)
		wave(V3(0, 0, -2), 6 + 46 * ease.quadOut(w), 6 + 46 * ease.quadOut(w), 0, up * (1 - w))
		wave2(V3(0, 0, -2), 4 + 34 * w, 4 + 34 * w, 0, up * (1 - w))
		hero.show(up == 1, if still then 1 else 1 + 1.4 * math.exp(-11 * a) + 0.03 * k)

		if still then
			stage.camera(V3(0, 0, 20), V3(0, -1.1, 0), 50)
		else -- crooked and close, then thrown back by the break and level again
			local push = ease.quadIn(ramp(t, 0.55, S.split))
			local out = ease.cubicOut(ramp(a, 0, 0.8))
			local z = if sealed then 19 - 4.5 * push else 11 + 9 * out - 0.6 * a
			local roll = if sealed then 0.1 * push else -0.12 * math.exp(-2.5 * a)
			stage.camera(V3(0, -1.6 * (1 - 0.4 * out) * up, z), V3(0, -1.1 * up, 0), 50 + 14 * flare, roll)
		end
	end
end

--------------------------------------------------------------------------------------------------------------------------

local SHOWS = {
	Mythic = { build = mythic, seconds = MYTHIC.total },
	Secret = { build = secret, seconds = SECRET.total },
}
ShowStage.Warm({
	"Flare",
	"SoftGlow",
	"StarBurst",
	"RingThin",
	"OrbitDiamonds",
	"Shockwave",
	"CrystalShard",
	"Sparkle4",
	"ManaMote",
	"CK_RuneSeal",
	"MO_SpikeRing",
	"W2CrackVein",
	"CK_CrackWeb",
	"Streak",
	"M02_CoronaRing2",
	"DreadSpikeRing",
	"S01_FlameTongue",
	"Bolt",
	"Ember",
	"Smoke1",
})

function TraitCutscene.Play(trait)
	local show = trait and SHOWS[trait.Rarity]
	if show == nil then
		return
	end
	ShowStage.Play("TraitCutscene", show.seconds, function(stage)
		return show.build(stage, trait)
	end, { score = trait.Rarity .. "Trait" })
end

return TraitCutscene
