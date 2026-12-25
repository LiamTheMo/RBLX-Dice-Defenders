-- The cutscene of a Secret die that a boss dropped (RaidDropData): on their own set (RaidDropSet) its bosses rise once more, show what
-- they can do and fall, their power runs together and breaks into the die, and their giant shadows stand behind it. The bosses are the real ones: model, clips
-- (BossClips) and effects (BossFxRegistry). The scene track includes the cast, contact, death and reveal cues.
-- The first tap jumps to the die, the next one ends it.
-- RaidDropShow.Play(dieId)   yields until it is over; never errors. Does nothing for a die without a show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Controllers = script.Parent.Parent
local BossClipLogic = require(Controllers.BossClipLogic)
local BossClips = require(Controllers.BossClips)
local Registry = require(Controllers.Effects.Boss.BossFxRegistry)
local FxCore = require(Controllers.Effects.FxCore)
local ShowStage = require(Controllers.Effects.ShowStage)
local EnemyRig = require(Controllers.EnemyRig)
local MatchClock = require(Controllers.MatchClock)
local UiKit = require(Controllers.UiKit)
local Data = require(script.Parent.RaidDropData)
local Fx = require(script.Parent.RaidDropFx)
local Set = require(script.Parent.RaidDropSet)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local Layout = require(Shared:WaitForChild("Layout"))
local Worlds = require(Shared:WaitForChild("Worlds"))

local make = UiKit.make
local ease = FxCore.Easing
local V3 = Vector3.new
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
-- Boss effects draw on the board's floor height; from here a boss that aims at the board aims at the camera.
local ORIGIN = CFrame.new(0, Layout.Y + 0.24, -1800)
local DIE, HEART = 5, V3(0, 9, 6) -- the die's side and where it appears
local GONE = CFrame.new(0, -400, 0)
local STARE = 25 -- the height of the eyes of the giant shadow, over the die
local FRAME = 0.07 -- seconds of an impact frame: the bosses black on a sheet of light
local HUSH = 0.14 -- seconds of black, with one point of light, right before the Burst

local RaidDropShow = {}
RaidDropShow.READY = 45 -- seconds after joining: before that the engine draws nothing new this far from the lobby

local function ramp(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function build(stage, id, show)
	local die = Display.Dice[id]
	local hue, sat = die.Color:ToHSV()
	local light = Color3.fromHSV(hue, math.clamp(sat, 0.35, 0.85), 1)
	local still = stage.reduced

	-- the room: a dark floor under coloured light
	local floor = make("Part", {
		Name = "Floor",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(13, 11, 18),
		Size = V3(500, 1, 400),
		CFrame = ORIGIN * CFrame.new(0, -4, -60),
	}, stage.folder)
	local function lamp(pos, colour, range, bright)
		return make(
			"PointLight",
			{ Color = colour, Range = range, Brightness = bright, Shadows = false },
			make("Attachment", {
				WorldPosition = ORIGIN * pos,
			}, floor)
		)
	end
	local key, rim = lamp(V3(0, 16, 22), WHITE, 60, 2.2), lamp(V3(0, 12, -14), light, 60, 4)
	local scenery = Set.Build(stage, show.Set, show.Lamps, show.Burst)
	local moon, halo = stage.card("M02_CoronaRing2", show.Tint, 0.2), stage.card("SoftGlow", show.Tint) -- an eclipse behind them
	local disc = show.Disc and stage.card("M02_Disc", show.Disc[2]) -- a full moon, and the clouds on its face
	local spots = show.Disc and stage.card("Mist", show.Disc[2])
	local sky = make( -- a glow on the black sheet, for the figures to stand out against
		"ImageLabel",
		{
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow,
			ImageColor3 = show.Tint,
			ImageTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromScale(0.75, 0.55),
		},
		make("SurfaceGui", {
			Face = Enum.NormalId.Back,
			LightInfluence = 0,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 1,
		}, stage.folder.Dark)
	)
	local glow = show.Glow -- the colour its fire has
	local rings = show.Rings or { glow, glow, glow }
	local rows = {
		{ 0, "Embers", V3(0, 0, -4), Color = glow, Wide = V3(70, 0.2, 40), To = show.Total },
		{ show.Gather, "Inward", HEART, Color = glow, To = show.Burst - 0.45 },
		{ show.Burst, "Reveal", HEART, Color = glow, Scale = 1.5 },
		{ show.Burst + 0.05, "Ring", HEART - V3(0, 4.6, 0), Color = rings[1], Scale = 1.1 },
		{ show.Burst + 0.12, "Aftermath", HEART - V3(0, 5.4, 0), Color = glow, Scale = 1.1 },
		{ show.Burst + 0.38, "Ring", HEART - V3(0, 4, 0), Color = rings[3], Scale = 1.7 },
		{ show.Burst + 0.1, "Plume", V3(-30, -2, -6), Color = glow, Scale = 1.1, To = show.Total },
		{ show.Burst + 0.1, "Plume", V3(30, -2, -6), Color = glow, Scale = 1.1, To = show.Total },
	}
	for _, row in show.Fx do
		table.insert(rows, row)
	end

	-- the bosses: EnemyView's entries, as the clips and effects expect them
	local cast = {}
	for i, c in show.Cast do
		local look = Worlds.Looks[c.Look]
		local rig = EnemyRig.New("Boss", stage.folder, look.Model, nil, c.Look)
		if rig then
			local at = (ORIGIN * CFrame.new(c.X, 0, 0)).Position
			local part = make("Part", {
				Name = "Root",
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Transparency = 1,
				Size = Vector3.one,
				CFrame = CFrame.new(at + V3(0, 3, 0)),
			}, stage.folder)
			local parts = {}
			for _, p in rig.model:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					p.CastShadow = false
					parts[p] = p.Transparency
				end
			end
			cast[i] = {
				at = at,
				x = c.X,
				path = c.Path,
				look = look,
				parts = parts,
				tall = rig.model:GetExtentsSize().Y,
				shown = false,
				fade = 0,
				e = {
					id = -100 - i,
					kind = "Boss",
					look = c.Look,
					variant = look.Model,
					rig = rig,
					part = part,
					seat = 1,
					playerCount = "Solo",
					hp = 1,
					maxHp = 1,
					spawnAt = MatchClock.Now(),
				},
			}
		end
	end
	local function each(index, fn)
		for i, b in cast do
			if index == 0 or index == i then
				fn(b, i)
			end
		end
	end

	-- words and bars
	for y = 0, 1 do
		make("Frame", {
			Name = "Bar",
			AnchorPoint = Vector2.new(0, y),
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, 0.085),
			BackgroundColor3 = BLACK,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, stage.gui)
	end
	local function words(text, colour, pos, size, from, to)
		local label = stage.text({
			Text = text,
			TextColor3 = colour,
			Position = pos,
			Size = UDim2.fromScale(size.X.Scale * 1.5, size.Y.Scale * 1.5),
			TextTransparency = 1,
			Visible = false,
		})
		label:FindFirstChildOfClass("UIStroke").Transparency = 1
		stage.at(from, function()
			label.Visible = true
			local slam = TweenInfo.new(if still then 0.01 else 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(label, slam, { Size = size, TextTransparency = 0 }):Play()
			TweenService:Create(label:FindFirstChildOfClass("UIStroke"), slam, { Transparency = 0 }):Play()
		end)
		stage.at(to, function()
			label.Visible = false
		end)
	end

	-- the acts
	local act, since = nil, 0 -- the one the camera is on, and when it began
	local frameUntil, kick = 0, 0 -- an impact frame runs until then; degrees the lens is punched in, dies away
	local outlines = {}
	local function hit(at, size, colour)
		stage.at(at, function()
			stage.flash(colour:Lerp(WHITE, 0.6), 0.4, 0.25)
			stage.shake(size)
			if not still then
				frameUntil, kick = at + FRAME, 9 * size
			end
		end)
	end
	for i, b in cast do
		outlines[i] = make("Highlight", {
			Adornee = b.e.rig.model,
			DepthMode = Enum.HighlightDepthMode.Occluded,
			FillColor = BLACK,
			FillTransparency = 0,
			OutlineColor = WHITE,
			OutlineTransparency = 0,
			Enabled = false,
		}, stage.folder)
	end
	local pace = show.Pace
	for _, a in show.Acts do
		local from, kind, index = a[1], a[2], a[3]
		stage.at(from, function()
			act, since = a, from
			each(index, function(b, i)
				local e, model = b.e, b.e.rig.model
				local ability = Data.Ability(a, i)
				if kind == "Enter" then
					b.shown, e.spawnAt = true, MatchClock.Now()
					BossClips.Play(model, `{model.Name}_Entrance`, { Feel = false, BlendIn = 0, Speed = pace })
					Registry.Spawned(e, {}, true)
				elseif kind == "Phase" then
					BossClips.Play(model, `{model.Name}_Phase3`, { Feel = false, Speed = pace })
					e.hp = 0.1 -- the effect module sees the last phase
					Registry.Hp(e)
				elseif kind == "Fall" then
					BossClips.Play(model, `{model.Name}_Death`, { Feel = false, Freeze = true, Speed = pace })
					Registry.Killed(e, true)
				elseif ability then
					local clip = BossClips.Get(`{model.Name}_{ability}`)
					local lead = clip and BossClipLogic.EventTime(clip, "impact") or 1
					BossClips.Play(model, `{model.Name}_{ability}`, { Feel = false, Speed = pace })
					local info = {
						Id = e.id,
						Ability = ability,
						CastAt = MatchClock.Now() + lead / pace * MatchClock.Mult(),
						Info = {},
						Config = {},
						Seat = 1,
						Arena = "Solo",
						Position = e.part.Position,
					}
					Registry.Ability("Windup", model, e.rig, info)
				end
			end)
		end)
		if kind == "Enter" then
			each(index, function(b)
				local colour = b.look.Color:Lerp(WHITE, 0.45)
				words(
					string.upper(b.look.Name),
					colour,
					UDim2.fromScale(0.5, 0.8),
					UDim2.fromScale(0.8, 0.1),
					from + 0.9 / pace,
					from + 2.2 / pace
				)
			end)
			each(index, function(b, i)
				local c = show.Cast[i]
				table.insert(rows, { from + 0.5 / pace, "Slam", V3(b.x, 0.4, 0), Color = c.Glow, Scale = 0.9 })
				hit(from + 0.5 / pace, 0.9, c.Glow)
			end)
		elseif kind == "Move" then
			each(index, function(b, i)
				local e, ability = b.e, Data.Ability(a, i)
				local clip = BossClips.Get(`{e.rig.model.Name}_{ability}`)
				local lands = from + (clip and BossClipLogic.EventTime(clip, "impact") or 1) / pace
				local colour = show.Cast[i].Glow
				table.insert(rows, { lands, a[5] or "Slam", V3(b.x, if a[5] then 7 else 0.4, 2), Color = colour })
				hit(lands, if index == 0 then 1.7 else 1.2, colour)
				stage.at(lands, function()
					local info = { Id = e.id, Ability = ability, Info = {}, CastAt = 0, Seat = 1, Arena = "Solo" }
					-- no die to strike here: only let the wind-up go
					info.Info = { Cancelled = true }
					Registry.Ability("Cast", e.rig.model, e.rig, info)
				end)
			end)
		elseif kind == "Phase" then
			local colour = show.Cast[1].Glow
			table.insert(rows, { from + 0.74 / pace, "Nova", V3(0, 6, 0), Color = colour, Scale = 1.25 })
			hit(from + 0.74 / pace, 1.6, colour)
		elseif kind == "Fall" then
			each(index, function(b, i)
				local colour = show.Cast[i].Glow
				table.insert(rows, { from + 1.15 / pace, "Vanish", V3(b.x, 5, 0), Color = colour, Scale = 0.9 })
				hit(from + 1.15 / pace, 1, colour)
			end)
		end
	end
	local particles = Fx.Build(stage, rows)

	-- their power runs together
	local souls = {}
	for i, b in cast do
		for j = 1, if #show.Cast > 1 then 3 else 7 do
			table.insert(souls, {
				from = V3(b.x, 4 + 2.4 * j, 0),
				delay = 0.09 * j + 0.05 * i,
				turn = j * 2.4 + i,
				glow = stage.card("SoftGlow", b.look.Color:Lerp(WHITE, 0.25)),
				core = stage.card("Star4", WHITE),
			})
		end
	end
	local ball, pillar = stage.card("SoftGlow", WHITE), stage.card("SoftGlow", light, 0.2)
	local rays, rays2 = stage.card("StarBurst", light), stage.card("Star12", light, 0.4)
	local seal = stage.card("W1ManaRing", light, 0.3)
	local hush = make("Frame", {
		Name = "Hush",
		BackgroundColor3 = BLACK,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 5,
	}, stage.gui)
	local point = make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = FxCore.EMITTER_TEXTURES.FxTex_Flare,
		ImageColor3 = glow:Lerp(WHITE, 0.7),
		ImageTransparency = 1,
		Size = UDim2.fromScale(0.34, 0.34),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 6,
	}, stage.gui)

	-- the die
	local body = stage.die(id, DIE, light)
	body.model:PivotTo(ORIGIN * GONE)
	local shadows = {}
	stage.at(show.Burst, function()
		stage.flash(glow:Lerp(WHITE, 0.75), 1, 0.45)
		stage.shake(2.4)
		body.idle(HEART)
		for i, b in cast do -- back as shadows with a burning edge; a black Highlight fill would cover the light in front of them
			BossClips.Stop(b.e.rig.model, 0)
			b.shown, b.shadow = true, true
			b.e.rig.model:ScaleTo(b.e.rig.model:GetScale() * show.Giant)
			shadows[i] = make("Highlight", {
				Adornee = b.e.rig.model,
				DepthMode = Enum.HighlightDepthMode.Occluded,
				FillTransparency = 1,
				OutlineColor = b.look.Color:Lerp(WHITE, 0.25),
				OutlineTransparency = 0.6,
			}, stage.folder)
			for p in b.parts do
				if p.Material ~= Enum.Material.Neon then -- its burning eyes stay; Neon = the same in every light
					p.TextureID, p.Material, p.Color = "", Enum.Material.Neon, b.look.Color:Lerp(BLACK, 0.65)
				end
			end
		end
	end)
	local eyes, stare = {}, if show.Eyes then show.Eyes[1] else 1
	if show.Eyes and cast[1] then
		for i = 1, 2 do
			eyes[i] = make("Part", {
				Name = "Eye",
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
				Material = Enum.Material.Neon,
				Color = show.Eyes[3],
				CFrame = GONE,
			}, stage.folder)
		end
	end
	local late = show.Total + 1
	words("SECRET DROP!", light, UDim2.fromScale(0.5, 0.74), UDim2.fromScale(0.8, 0.06), show.Burst + 0.35, late)
	words(string.upper(die.Name), WHITE, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.8, 0.13), show.Burst + 0.7, late)

	local function camera(t)
		local after = t - show.Burst
		if after >= 0 then -- the die, the shadows over it
			local out = 1 - math.exp(-9 * after) -- thrown back by the blast, then a slow push in
			local z = 9 + 17 * out - 0.55 * after
			stage.camera(
				HEART + V3(if still then 0 else 3 * math.sin(after * 0.45), 3.6 * out, z),
				HEART + V3(0, 1.8 * out, 0),
				48 + (if still then 0 else 26 * math.exp(-5 * after))
			)
			return
		end
		local n = 1
		while show.Shots[n + 1] and t >= show.Shots[n + 1][1] do
			n += 1
		end
		local shot, nextShot = show.Shots[n], show.Shots[n + 1]
		local u = ramp(t, shot[1], if nextShot then nextShot[1] else show.Burst)
		u = if still then 0.5 else 1 - (1 - u) ^ 4 -- every cut lands moving fast and settles
		stage.camera(
			shot[2]:Lerp(shot[4], u),
			shot[3]:Lerp(shot[5], u),
			shot[6] + ((shot[7] or shot[6]) - shot[6]) * u - kick,
			shot[8]
		)
	end

	return function(t, dt)
		scenery(t)
		particles(t)
		local after = t - show.Burst
		local framed = t < frameUntil
		stage.folder.Dark.Color = if framed then glow else BLACK
		for i, outline in outlines do
			outline.Enabled = framed and cast[i].shown and not cast[i].shadow
		end
		kick *= math.exp(-9 * dt)
		hush.Visible = after < 0 and after > -HUSH
		point.ImageTransparency = if hush.Visible then 0 elseif t > show.Gather and after < 0 then 0.99 else 1 -- drawn early, or it comes too late
		if hush.Visible then
			local at = workspace.CurrentCamera:WorldToViewportPoint((ORIGIN * CFrame.new(HEART)).Position)
			point.Position = UDim2.fromOffset(at.X, at.Y)
		end
		local done = after >= 0
		local a = math.max(after, 0)
		local flare = if done then math.exp(-3 * a) else 0
		local pull = ramp(t, show.Gather, show.Burst)

		for _, b in cast do
			local e = b.e
			local falling = act and act[2] == "Fall" and not b.shadow
			b.fade = if falling then ramp((t - since) * pace, 1.1, 1.75) else 0
			local gone = not b.shown or b.fade >= 1
			local ground, face = b.at, Vector3.zAxis
			if b.path and not b.shadow then
				local p, q = b.path[1], b.path[1] -- where he was last, and where he goes
				for _, stop in b.path do
					q = stop
					if stop[1] > t then
						break
					end
					p = stop
				end
				local k = if q[1] > p[1] then ramp(t, p[1], q[1]) else 1
				ground += V3(p[2] + (q[2] - p[2]) * k, 0, p[3] + (q[3] - p[3]) * k)
				face = V3(p[4] or 0, 0, p[5] or 1)
			end
			if b.shadow then -- a giant behind the die, rising
				ground += V3(
					b.x * 1.3,
					-50 * (1 - ease.cubicOut(ramp(after, 0.1, 1.6))) + STARE - stare * b.tall * show.Giant,
					-34
				)
			end
			if gone then
				ground += GONE.Position
			end
			EnemyRig.Step(e.rig, 0, ground, ground + face, true, BossClips.Pose(e.rig.model))
			if b.fade > 0 or b.dim then
				b.dim = b.fade > 0
				for p, base in b.parts do
					p.Transparency = base + (1 - base) * b.fade
				end
			end
		end

		local front = if act and act[3] ~= 0 and t < show.Gather then show.Cast[act[3]] else nil
		local tint = if front then Worlds.Looks[front.Look].Color:Lerp(WHITE, 0.15) else light
		rim.Color = rim.Color:Lerp(tint, math.min(dt * 5, 1))
		key.Brightness = if t < show.Gather then 2.2 else 2.2 * (1 - pull) + (if done then 1 else 0)
		local rise = ramp(t, 0.6, 2.5)
		local x = if front then front.X else 0
		moon(V3(x * 1.6, 16, -62), 80, 80, t * 0.08, if show.Moon then rise * (0.4 + 0.3 * pull + 0.2 * flare) else 0)
		if disc then
			local full = ramp(t, show.Disc[1], show.Disc[1] + 0.3)
			disc(V3(0, 17, -63), 55, 55, 0, full * 0.75)
			spots(V3(0, 17, -61), 64, 64, 0.6, full * 0.45)
		end
		halo(V3(x * 1.6, 13, -60), 80, 60, 0, rise * (0.16 + 0.12 * pull + 0.3 * flare))
		sky.ImageTransparency = 1 - rise * math.min(0.55 + 0.15 * pull + 0.3 * flare, 1)

		for i, eye in eyes do
			local tall = cast[1].tall * show.Giant
			local side, open = if i == 1 then -1 else 1, ramp(a, 1.3, 1.6)
			eye.Size = V3(0.045, 0.013 * math.max(open, 0.01), 0.01) * tall
			eye.CFrame = if open > 0
				then ORIGIN * CFrame.new(
					(side * show.Eyes[2] * 0.75 + (show.Eyes[4] or 0)) * tall,
					STARE - 0.025 * tall,
					-34 + 0.34 * tall
				) * CFrame.Angles(0, 0, side * 0.2)
				else GONE
		end

		for _, s in souls do
			local u = ramp(t, show.Gather + s.delay, show.Burst - 0.25)
			local k = ease.quadIn(u)
			local r = 9 * math.sin(math.pi * math.min(u * 1.2, 1)) * (1 - k)
			local turn = s.turn + 7 * k
			local pos = s.from:Lerp(HEART, k) + V3(math.cos(turn) * r, math.sin(turn) * r * 0.6, 0)
			local seen = if u > 0 and u < 1 then math.min(u * 6, 1) else 0
			s.glow(pos, 5 - 2 * k, 5 - 2 * k, 0, seen * 0.8)
			s.core(pos, 2, 2, t * 4 + s.turn, seen)
		end
		local swell = if done then flare else pull ^ 2
		ball(HEART, 1 + 13 * swell, 1 + 13 * swell, 0, if pull > 0 then math.min(swell * 1.4, 1) else 0)
		pillar(HEART + V3(0, 10, -1), 3 + 11 * swell, 110, 0, swell * 0.7)

		local open = if done then ease.backOut(math.min(a / 0.5, 1)) else 0
		rays(HEART - V3(0, 0, 4), 30 * open + 20 * flare, 30 * open + 20 * flare, t * 0.25, open * (0.22 + 0.5 * flare))
		rays2(
			HEART - V3(0, 0, 3.6),
			22 * open + 12 * flare,
			22 * open + 12 * flare,
			-t * 0.2,
			open * (0.2 + 0.4 * flare)
		)
		seal(HEART - V3(0, 0, 3), 16 * open, 16 * open, t * 0.4, open * 0.6)
		if done then
			body.model:PivotTo(
				ORIGIN
					* CFrame.new(HEART + V3(0, 0.3 * math.sin(t * 2), 0))
					* CFrame.Angles(math.rad(20), 0, 0)
					* CFrame.Angles(0, (if still then 0.6 else 0.7) * a + (if still then 0 else 6 * (1 - flare)), 0)
			)
		end
		camera(t)
	end
end

local function quiet()
	Registry.Clear()
end

function RaidDropShow.Play(id: string)
	local show = Data.Shows[id]
	if show == nil then
		return
	end
	Set.Load(show.Set, 6)
	local feel = workspace:GetAttribute("FxNoFeel")
	workspace:SetAttribute("FxNoFeel", true) -- the bosses' own shakes and screen flashes; the show has its own
	while time() < RaidDropShow.READY do
		task.wait(1)
	end
	local played = ShowStage.Play("RaidDropShow", show.Total, function(stage)
		return build(stage, id, show)
	end, {
		origin = ORIGIN,
		score = show.Score,
		scene = show.Scene,
		skipAfter = 1,
		skipTo = show.Burst,
		onSkip = quiet,
	})
	quiet()
	workspace:SetAttribute("FxNoFeel", feel)
	return played
end

local pictures = { "M02_CoronaRing2", "Star4", "StarBurst", "Star12", "W1ManaRing", "M02_Disc", "Mist" }
table.move(Fx.Textures, 1, #Fx.Textures, #pictures + 1, pictures)
ShowStage.Warm(pictures)

return RaidDropShow
