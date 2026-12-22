-- The show after a successful evolution, on ShowStage's black stage (5.8 s; a tap after 1 s ends it):
--   the die floats in the dark, its materials circle in and melt into it, a pillar of light lifts and spins it until it burns white,
--   it bursts, and the evolved die comes down in its own light while the stars slam in under it.
-- EvolveShow.Play({ Id, Stage, Max, Lines = { { Id, Amount } }, News = { string } })   yields until it is over; never errors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DiceBodyAnim = require(script.Parent.Parent.Effects.Dice.DiceBodyAnim)
local DiceVisuals = require(script.Parent.Parent.Dice.Visuals)
local Effects = require(script.Parent.Parent.Effects.Dice)
local FxCore = require(script.Parent.Parent.Effects.FxCore)
local RewardCell = require(script.Parent.Parent.RewardCell)
local RollOrbit = require(script.Parent.Parent.Roll.Cutscene.RollOrbit)
local ShowStage = require(script.Parent.Parent.Effects.ShowStage)
local UiKit = require(script.Parent.Parent.UiKit)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))

local make = UiKit.make
local ease = FxCore.Easing
local C = Color3.fromRGB
local V3 = Vector3.new
local WHITE, GOLD = Color3.new(1, 1, 1), C(255, 200, 40)
local DIE = 4 -- studs a side
local FEED, FED, BURST, STARS, TOTAL = 0.6, 2.0, 3.1, 3.5, 5.8 -- materials fly in, all in, the burst, the first star, the end
local FLOOR = -5
local ESSENCE = 5 -- most materials shown flying

local EvolveShow = {}

local function ramp(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function shrink(size: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.5),
		NumberSequenceKeypoint.new(0.15, size),
		NumberSequenceKeypoint.new(1, 0),
	})
end

local function build(stage, info)
	local die = Display.Dice[info.Id]
	local hue, sat = (die and die.Color or GOLD):ToHSV()
	local light = Color3.fromHSV(hue, math.clamp(sat, 0.55, 0.85), 1)

	-- the die
	local model = make("Model", { Name = "Die" }, stage.folder)
	local anchor = make("Part", {
		Name = "Anchor",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.one * DIE,
		CFrame = stage.origin,
	}, model)
	model.PrimaryPart = anchor
	model.DescendantAdded:Connect(function(p)
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		end
	end)
	DiceVisuals.Apply(anchor, info.Id, 1, light)
	local burn = make("Highlight", {
		Adornee = model,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		FillColor = WHITE,
		FillTransparency = 1,
		OutlineColor = light:Lerp(WHITE, 0.4),
		OutlineTransparency = 0.2,
	}, stage.folder)
	local orbit = RollOrbit.new(stage.folder, stage.origin, 0.36, 4, not stage.reduced)
	orbit.colour(light)

	-- light
	local glow, floor = stage.card("SoftGlow", light), stage.card("SoftGlow", light)
	local pillar = { stage.card("SoftGlow", light), (stage.card("SoftGlow", GOLD, 0.2)) }
	local core = stage.card("SoftGlow", WHITE)
	local rays, rays2 = stage.card("StarBurst", GOLD), stage.card("Star12", light)
	local halo, sigil = stage.card("RingThin", GOLD, 0.3), stage.card("W1ManaRing", light, 0.3)
	local inward = {}
	for i = 1, 3 do -- rings that close on the die while it charges
		inward[i] = stage.card("RingThin", light, 0.4)
	end
	local waves =
		{ stage.card("Shockwave", GOLD, 0.2), stage.card("RingThin", WHITE), (stage.card("RingThick", light)) }

	local rise = stage.emitter("ManaMote", {
		Color = ColorSequence.new(light:Lerp(WHITE, 0.4), light),
		Lifetime = NumberRange.new(0.9, 1.7),
		Speed = NumberRange.new(8, 20),
		SpreadAngle = Vector2.new(6, 6),
		Rate = 90,
		Size = shrink(0.5),
	}, V3(0, FLOOR - 2, 0), 12)
	local melt = stage.emitter("Sparkle4", {
		Color = ColorSequence.new(WHITE, light),
		Lifetime = NumberRange.new(0.3, 0.7),
		Speed = NumberRange.new(5, 13),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 180),
		Size = shrink(1.3),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 2,
	})
	local sparks = stage.emitter("Sparkle4", {
		Color = ColorSequence.new(C(255, 246, 200), GOLD),
		Lifetime = NumberRange.new(0.8, 1.8),
		Speed = NumberRange.new(8, 30),
		Drag = 2.6,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V3(0, -5, 0),
		Size = shrink(1.7),
		Rotation = NumberRange.new(0, 360),
	})
	local shards = stage.emitter("CrystalShard", {
		Color = ColorSequence.new(light, light:Lerp(GOLD, 0.6)),
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(10, 28),
		Drag = 2,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V3(0, -10, 0),
		Size = NumberSequence.new(1.5, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
	})
	local rain = stage.emitter("Star4", { -- gold that keeps falling behind the evolved die
		Color = ColorSequence.new(GOLD, light),
		Lifetime = NumberRange.new(1.5, 2.6),
		Speed = NumberRange.new(2, 5),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(70, 70),
		Rate = 26,
		Size = shrink(0.6),
		RotSpeed = NumberRange.new(-90, 90),
	}, V3(0, 9, -4), 26)

	-- the materials it ate
	local food = {}
	for _, line in info.Lines do
		if #food >= ESSENCE then
			break
		end
		local art = RewardCell.Art({ Kind = if line.Id == "Gold" then "Coin" else "Item", Id = line.Id })
		local draw, beam = stage.card(if type(art) == "table" then art.Image else art, WHITE)
		beam.LightEmission = 0
		table.insert(food, { draw = draw, trail = (stage.card("SoftGlow", light, 0.2)) })
	end
	local eaten = 0
	for i in food do -- one after another; the last lands at FED
		local time = FED - (#food - i) * 0.17
		food[i].time = time
		stage.at(time, function()
			eaten = time
			melt:Emit(16)
			stage.shake(0.1)
			stage.sound("EvolveAbsorb" .. i)
		end)
	end

	-- words
	local star = {}
	for i = 1, info.Max do
		local x = 0.5 + (i - (info.Max + 1) / 2) * 0.075
		local earned = i <= info.Stage
		star[i] = stage.text({
			Text = "\u{2605}",
			TextColor3 = if earned then GOLD else C(70, 70, 82),
			Position = UDim2.fromScale(x, 0.725),
			Size = UDim2.fromScale(0.1, 0.12),
			Visible = false,
			ZIndex = if i == info.Stage then 22 else 20,
		})
		stage.at(if i == info.Stage then STARS + 0.25 else STARS, function()
			star[i].Visible = true
			if i == info.Stage and not stage.reduced then
				star[i].Size, star[i].Rotation = UDim2.fromScale(0.5, 0.6), -40
				TweenService:Create(star[i], TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Size = UDim2.fromScale(0.1, 0.12),
					Rotation = 0,
				}):Play()
			end
		end)
	end
	stage.at(STARS + 0.47, function()
		stage.flash(GOLD, 0.25, 0.3)
		stage.shake(0.45)
		sparks:Emit(24)
	end)
	local lines = {
		{ "EVOLVED!", 0.115, 0.1, GOLD, BURST + 0.2 },
		{ string.upper(die and die.Name or info.Id), 0.82, 0.075, WHITE, STARS },
		{ info.News[1] or "", 0.885, 0.036, C(205, 214, 235), STARS + 0.55 },
		{ info.News[2] or "", 0.928, 0.036, C(205, 214, 235), STARS + 0.65 },
	}
	for _, l in lines do
		local label = stage.text({
			Text = l[1],
			TextColor3 = l[4],
			Position = UDim2.fromScale(0.5, l[2]),
			Size = UDim2.fromScale(0.85, l[3] * 0.6),
			TextTransparency = 1,
			Visible = false, -- a hidden text still draws its outline
		})
		stage.at(l[5], function()
			label.Visible = true
			TweenService:Create(
				label,
				TweenInfo.new(0.3, Enum.EasingStyle.Back),
				{ Size = UDim2.fromScale(0.85, l[3]), TextTransparency = 0 }
			):Play()
		end)
	end

	stage.at(FED + 0.1, function()
		rise.Enabled = true
	end)
	stage.at(BURST, function()
		rise.Rate = 18
		rain.Enabled = true
		sparks:Emit(70)
		shards:Emit(30)
		stage.flash(WHITE, 1, 0.45)
		stage.shake(1)
	end)

	local pose = stage.origin
	local stopIdle = nil
	stage.at(BURST + 0.05, function() -- the die's own effect, as on the board
		if stage.reduced then
			return
		end
		local ok, _, cancel = pcall(Effects.Play, info.Id, "idle", {
			cf = stage.origin,
			dieSize = DIE,
			anchor = anchor,
			follow = function()
				return if anchor.Parent then CFrame.new(anchor.Position) else nil
			end,
			parent = stage.folder,
			dieKey = "EvolveShow",
			context = "lobby",
			reducedMotion = false,
		})
		stopIdle = if ok then cancel else nil
	end)
	anchor.Destroying:Once(function()
		if stopIdle then
			pcall(stopIdle, "destroy")
			pcall(Effects.Forget, "EvolveShow")
		end
		pcall(DiceBodyAnim.Detach, anchor)
	end)

	local spin, clock = 0, 0
	return function(t, dt)
		local still = stage.reduced
		local charge = ramp(t, FED, BURST)
		local after = t - BURST
		local done = after >= 0
		local a = math.max(after, 0)
		local flare = if done then math.exp(-3 * a) else 0
		local bite = if eaten > 0 then math.exp(-9 * (t - eaten)) else 0
		clock += dt * (if done then 1 else 1 + 5 * charge)

		-- the die: a slow turn, a wild spin, then it comes down facing the player
		spin += dt * (if still then 0.6 elseif done then 0.7 + 9 * flare else 0.8 + 22 * charge ^ 2)
		local lift = if done
			then 1.1 * math.exp(-4 * a) + 0.25 * math.sin(t * 2)
			else 0.25 * math.sin(t * 2) * (1 - charge) + 1.1 * ease.quadInOut(charge)
		local tremble = if still or done then 0 else 0.1 * charge ^ 2
		pose = stage.origin
			* CFrame.new(math.sin(t * 88) * tremble, lift + 0.4 + math.cos(t * 79) * tremble, 0)
			* CFrame.Angles(math.rad(22), 0, 0)
			* CFrame.Angles(0, spin, 0)
		model:PivotTo(pose)
		burn.FillTransparency = if done then math.clamp(a / 0.5, 0, 1) else 1 - math.max(0.55 * bite, charge ^ 2)
		local mid = V3(0, lift + 0.4, 0)

		-- the materials spiral in
		for i, f in food do
			local u = ramp(t, FEED + 0.06 * i, f.time)
			local k = ease.quadIn(u)
			local turn = i / #food * 2 * math.pi + 1.2 + 5.2 * k
			local r = 7.2 * (1 - k)
			local pos = mid * k
				+ V3(math.cos(turn) * r, 1.4 * math.sin(turn * 1.3) * (1 - k) + 0.4, math.sin(turn) * r * 0.45 + 0.6)
			local shown = t >= FEED - 0.05 and u < 1
			local size = ease.backOut(ramp(t, FEED - 0.05, FEED + 0.3)) * (1 - 0.6 * k)
			f.draw(pos, 2.4 * size, 2.4 * size, 0, if shown then 1 else 0)
			f.trail(pos - V3(0, 0, 0.8), 3.6 * size, 3.6 * size, 0, if shown then 0.6 else 0)
		end

		-- light
		local start = ramp(t, 0.35, 0.8)
		floor(
			V3(0, FLOOR, -1),
			22 + 8 * charge,
			5 + 2 * charge,
			0,
			start * (0.35 + (if done then 0.1 else 0.35) * charge)
		)
		glow(
			V3(0, 0.4, -5),
			15 + 8 * charge + 12 * flare,
			15 + 8 * charge + 12 * flare,
			0,
			start * (0.28 + 0.2 * bite + 0.35 * charge + 0.3 * flare)
		)
		local column = if done then flare else ease.quadOut(ramp(t, FED, FED + 0.5))
		pillar[1](V3(0, 3, -2), 15 * column + 5 * charge * column, 80, 0, column * 0.6)
		pillar[2](V3(0, 3, -1.6), 8 * column, 80, 0, column * 0.5)
		core(V3(0, 3, -1.4), 3.4 * column * (0.5 + charge), 42, 0, column * 0.55 * charge)
		local out = if done then ease.backOut(math.min(a / 0.5, 1)) else 0
		rays(V3(0, 0.4, -7), 22 * out + 14 * flare, 22 * out + 14 * flare, t * 0.3, out * (0.26 + 0.5 * flare))
		rays2(V3(0, 0.4, -6.5), 17 * out + 10 * flare, 17 * out + 10 * flare, -t * 0.22, out * (0.22 + 0.4 * flare))
		halo(V3(0, 0.4, -4), 11 * out, 11 * out, 0, out * 0.7)
		sigil(V3(0, 0.4, -4.3), 13.6 * out, 13.6 * out, t * 0.4, out * 0.65)
		for i, ring in inward do
			local u = (charge * 3 + i / 3) % 1
			local size = 20 * (1 - ease.quadIn(u)) + 2
			ring(
				mid - V3(0, 0, 1),
				size,
				size,
				0,
				if charge > 0 and not done then u * 0.8 * math.min(charge * 4, 1) else 0
			)
		end
		for i, wave in waves do
			local w = ramp(a, 0.06 * (i - 1), 0.55 + 0.12 * i)
			local size = 4 + (24 + 12 * i) * ease.quadOut(w)
			wave(V3(0, 0.4, -0.5), size, size, 0, if done then 1 - w else 0)
		end
		local ribbons = if done then 0.75 * out else start * (0.25 + 0.75 * charge)
		orbit.step(clock * 1.6, {
			mult = 1 + 2 * charge * (if done then 0 else 1),
			climb = if done then 0 else charge,
			spread = if done then 1 else 1 - 0.35 * charge,
			alpha = ribbons,
			count = 4,
		})

		-- camera: creeps in and under the die, thrown back by the burst
		if still then
			stage.camera(V3(0, 1, 17), V3(0, -0.6, 0), 50)
		else
			local near = ease.quadInOut(ramp(t, 0.35, BURST))
			local back = ease.cubicOut(ramp(a, 0, 0.7))
			local z = if done then 11.5 + 6.5 * back - 0.35 * a else 18.5 - 6.5 * near
			local swing = if done then 0.35 * math.sin(a * 0.5) else -0.5 + 0.5 * near
			local y = if done then -0.6 + 1.4 * back else 2.6 - 3.2 * near
			stage.camera(
				V3(math.sin(swing) * z, y, math.cos(swing) * z),
				V3(0, if done then -0.7 * back + 0.5 * (1 - back) else 0.5, 0),
				50 + 16 * flare
			)
		end
	end
end

function EvolveShow.Play(info)
	ShowStage.Play("EvolveShow", TOTAL, function(stage)
		return build(stage, info)
	end, { black = 0.35, skipAfter = 1, score = "Evolution" })
end

ShowStage.Warm({
	"SoftGlow",
	"StarBurst",
	"Star12",
	"RingThin",
	"W1ManaRing",
	"Shockwave",
	"RingThick",
	"ManaMote",
	"Sparkle4",
	"CrystalShard",
	"Star4",
})

return EvolveShow
