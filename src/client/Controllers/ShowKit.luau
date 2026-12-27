-- The stage both celebration shows are played on (LevelUpFx, UnlockFx): a full-screen layer with a timeline, screen shake, light, rings, streaks,
-- sparks and confetti. Sizes are shares of the screen height, so every screen shows the same picture.
--   local kit = ShowKit.open({ name, reduced, stop = () -> boolean, auto = seconds, onDone = () -> () })
--   kit.at(t, fn)       run fn at `t` seconds; beats added late run on the next frame
--   kit.each(fn)        fn(t, dt) every frame
--   kit.landed(t)       from `t` on a press ends the show; before it a press jumps there (every beat up to t runs at once)
-- Display only: the server has already paid.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local FxCore = require(script.Parent.Effects.FxCore)
local Parts = require(script.Parent.Bag.Parts)
local QuestSprites = require(script.Parent.QuestLog.QuestSprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local CENTRE = Vector2.new(0.5, 0.5)
local ACTION = "CelebrationShow"
local Style, Dir = Enum.EasingStyle, Enum.EasingDirection

local ShowKit = { WHITE = Color3.fromRGB(250, 248, 245), GOLD = Color3.fromRGB(255, 200, 60) }
local WHITE = ShowKit.WHITE

ShowKit.TITLE = ColorSequence.new({ -- the big words: cream to deep gold
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 220)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 216, 84)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 138, 24)),
})

function ShowKit.tween(obj: Instance, seconds: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, goal)
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style, dir), goal)
	t:Play()
	return t
end
local tween = ShowKit.tween

function ShowKit.open(opts)
	local kit = { Reduced = opts.reduced == true }
	local gui = make("ScreenGui", {
		Name = opts.name,
		ResetOnSpawn = false,
		DisplayOrder = 70, -- the reward show's layer: only one of them runs at a time (PurchaseFlow's queue)
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local back = make("TextButton", {
		Name = "Backdrop",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(6, 4, 14),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, gui)
	back:SetAttribute("CustomClickSound", true)
	tween(back, 0.2, Style.Quad, Dir.Out, { BackgroundTransparency = 0.16 })
	local stage = make("Frame", {
		Name = "Stage",
		AnchorPoint = CENTRE,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, back)
	local view = workspace.CurrentCamera.ViewportSize
	local H = view.Y
	kit.Gui, kit.Back, kit.Stage, kit.H, kit.W = gui, back, stage, H, view.X

	function kit.px(share: number, least: number?): number
		return math.max(least or 1, math.floor(H * share + 0.5))
	end
	-- x, y = shares of the screen height from the middle of the screen
	function kit.pos(x: number, y: number): UDim2
		return UDim2.new(0.5, H * x, 0.5, H * y)
	end
	function kit.box(name: string, x: number, y: number, w: number, h: number, z: number, parent: Instance?)
		return make("Frame", {
			Name = name,
			AnchorPoint = CENTRE,
			BackgroundTransparency = 1,
			Position = kit.pos(x, y),
			Size = UDim2.fromOffset(H * w, H * h),
			ZIndex = z,
		}, parent or stage)
	end
	function kit.image(name: string, image: string, x: number, y: number, size: number, z: number, parent: Instance?)
		return make("ImageLabel", {
			Name = name,
			AnchorPoint = CENTRE,
			BackgroundTransparency = 1,
			Image = image,
			Position = kit.pos(x, y),
			Size = UDim2.fromOffset(H * size, H * size),
			ZIndex = z,
		}, parent or stage)
	end
	function kit.light(x: number, y: number, size: number, colour: Color3, alpha: number, z: number?, rays: boolean?)
		local l = kit.image(
			if rays then "Rays" else "Glow",
			if rays then QuestSprites.RaysBurst.Image else FxCore.EMITTER_TEXTURES.FxTex_SoftGlow,
			x,
			y,
			size,
			z or 2
		)
		l.ImageColor3, l.ImageTransparency = colour, alpha
		return l
	end
	function kit.words(name: string, text: string, x: number, y: number, size: number, z: number, colour: Color3?)
		local px = kit.px(size, 12)
		return Parts.text(stage, {
			Name = name,
			Text = text,
			TextSize = px,
			TextColor3 = colour or WHITE,
			TextTruncate = Enum.TextTruncate.None,
			AnchorPoint = CENTRE,
			Position = kit.pos(x, y),
			Size = UDim2.new(0.96, 0, 0, math.ceil(px * 1.2)),
			ZIndex = z,
		}, math.max(2, px * 0.07))
	end
	-- Something lands: from `from` times its size down to it.
	function kit.stamp(inst: Instance, from: number, seconds: number, style: Enum.EasingStyle?)
		local scale = inst:FindFirstChild("Stamp") or make("UIScale", { Name = "Stamp" }, inst)
		if kit.Reduced then
			scale.Scale = 1
			return
		end
		scale.Scale = from
		tween(scale, seconds, style or Style.Back, Dir.Out, { Scale = 1 })
	end
	local shake, shookAt = 0, 0
	function kit.kick(share: number)
		if not kit.Reduced then
			shake, shookAt = H * share, os.clock()
		end
	end
	function kit.flash(colour: Color3, alpha: number, seconds: number)
		if kit.Reduced then
			return
		end
		local f = make("Frame", {
			Name = "Flash",
			BackgroundColor3 = colour,
			BackgroundTransparency = alpha,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
		}, back)
		tween(f, seconds, Style.Quad, Dir.Out, { BackgroundTransparency = 1 }).Completed:Once(function()
			f:Destroy()
		end)
	end
	function kit.ring(x: number, y: number, reach: number, seconds: number, thick: number, colour: Color3)
		if kit.Reduced then
			return
		end
		local f = kit.box("Ring", x, y, reach * 0.2, reach * 0.2, 3)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		local line = make("UIStroke", { Color = colour:Lerp(WHITE, 0.45), Thickness = H * thick }, f)
		tween(f, seconds, Style.Quint, Dir.Out, { Size = UDim2.fromOffset(H * reach, H * reach) })
		tween(line, seconds, Style.Quad, Dir.Out, { Thickness = 0, Transparency = 1 }).Completed:Once(function()
			f:Destroy()
		end)
	end
	-- `n` light streaks shooting from (x, y): from..to = distances. inward: they gather instead.
	function kit.streaks(
		x: number,
		y: number,
		n: number,
		from: number,
		to: number,
		seconds: number,
		colour: Color3,
		inward: boolean?
	)
		if kit.Reduced then
			return
		end
		for i = 1, n do
			local a = (i + math.random() * 0.7) / n * 2 * math.pi
			local c, s = math.cos(a), math.sin(a)
			local far = to * (0.8 + math.random() * 0.5)
			local a0, a1 = if inward then far else from, if inward then from else far
			local thick = H * 0.006
			local line = make("Frame", {
				Name = "Streak",
				AnchorPoint = CENTRE,
				BackgroundColor3 = colour:Lerp(WHITE, 0.55),
				BorderSizePixel = 0,
				Position = kit.pos(x + c * a0, y + s * a0),
				Rotation = math.deg(a),
				Size = UDim2.fromOffset(H * (0.08 + math.random() * 0.1), thick),
				ZIndex = 4,
			}, stage)
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, line)
			tween(
				line,
				seconds * (0.8 + math.random() * 0.4),
				Style.Quart,
				if inward then Dir.In else Dir.Out,
				{ Position = kit.pos(x + c * a1, y + s * a1), Size = UDim2.fromOffset(0, thick) }
			).Completed:Once(function()
				line:Destroy()
			end)
		end
	end
	function kit.sparks(x: number, y: number, n: number, reach: number, colour: Color3)
		if kit.Reduced then
			return
		end
		for _ = 1, n do
			local a, d = math.random() * 2 * math.pi, reach * (0.5 + math.random() * 0.6)
			local star = kit.image("Spark", FxCore.EMITTER_TEXTURES.FxTex_Star4, x, y, 0.03 + math.random() * 0.045, 9)
			star.ImageColor3 = colour:Lerp(WHITE, 0.5)
			tween(star, 0.5 + math.random() * 0.4, Style.Quint, Dir.Out, {
				Position = kit.pos(x + math.cos(a) * d, y + math.sin(a) * d),
				Rotation = 160,
				ImageTransparency = 1,
			}).Completed:Once(function()
				star:Destroy()
			end)
		end
	end
	-- Bodies that fly under gravity: { inst, x, y, vx, vy, spin } in screen heights (a second). They fade after `life`.
	local flying = {}
	function kit.fling(inst: GuiObject, x: number, y: number, vx: number, vy: number, spin: number, life: number)
		table.insert(
			flying,
			{ I = inst, X = x, Y = y, VX = vx, VY = vy, Spin = spin, Life = life, T = 0, R = inst.Rotation }
		)
	end
	function kit.confetti(x: number, y: number, n: number, colour: Color3)
		if kit.Reduced then
			return
		end
		for i = 1, n do
			local w = H * (0.008 + math.random() * 0.008)
			local bit = make("Frame", {
				Name = "Confetti",
				AnchorPoint = CENTRE,
				BackgroundColor3 = colour:Lerp(if i % 3 == 0 then ShowKit.GOLD else WHITE, math.random() * 0.7),
				BorderSizePixel = 0,
				Position = kit.pos(x, y),
				Size = UDim2.fromOffset(w, w * 1.8),
				ZIndex = 5,
			}, stage)
			local a, speed = -math.pi * (0.12 + math.random() * 0.76), 0.7 + math.random() * 0.8
			kit.fling(bit, x, y, math.cos(a) * speed, math.sin(a) * speed, math.random(-500, 500), 2.4)
		end
	end

	-- The timeline
	local beats, frames, clock, ready, done = {}, {}, 0, math.huge, false
	function kit.at(t: number, fn: () -> ())
		table.insert(beats, { T = t, F = fn })
		table.sort(beats, function(a, b)
			return a.T < b.T
		end)
	end
	function kit.each(fn: (t: number, dt: number) -> ())
		table.insert(frames, fn)
	end
	function kit.landed(t: number)
		ready = t
	end
	local function run()
		while beats[1] and beats[1].T <= clock and not done do
			table.remove(beats, 1).F()
		end
	end
	local conns = {}
	-- fast: no way out animation (a match started)
	function kit.finish(fast: boolean?)
		if done then
			return
		end
		done = true
		for _, conn in conns do
			conn:Disconnect()
		end
		ContextActionService:UnbindAction(ACTION)
		back.Interactable = false
		if fast or kit.Reduced then
			gui:Destroy()
		else
			local scale = stage:FindFirstChild("Out") or make("UIScale", { Name = "Out" }, stage)
			tween(scale, 0.14, Style.Quad, Dir.In, { Scale = 0.4 })
			tween(stage, 0.14, Style.Quad, Dir.In, { Position = UDim2.fromScale(0.5, -0.4) })
			tween(back, 0.18, Style.Quad, Dir.In, { BackgroundTransparency = 1 }).Completed:Once(function()
				gui:Destroy()
			end)
		end
		opts.onDone()
	end
	local function press()
		if clock >= ready then
			kit.finish()
		elseif clock > 0.15 then -- not the press that brought the player here
			clock = ready
			run()
		end
	end
	table.insert(conns, back.Activated:Connect(press))
	ContextActionService:BindActionAtPriority(ACTION, function(_, state)
		if state == Enum.UserInputState.Begin then
			press()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 10, Enum.KeyCode.ButtonA)
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function(dt)
			if opts.stop() then
				kit.finish(true)
				return
			end
			clock += math.min(dt, 0.1) -- a long hitch never skips the show
			run()
			if done then
				return
			end
			for _, fn in frames do
				fn(clock, dt)
			end
			for i = #flying, 1, -1 do
				local b = flying[i]
				b.T += dt
				local drag = (1 - math.exp(-1.6 * b.T)) / 1.6
				b.I.Position = kit.pos(b.X + b.VX * drag, b.Y + b.VY * drag + 0.55 * b.T * b.T)
				b.I.Rotation = b.R + b.Spin * b.T
				if b.T >= b.Life then
					b.I:Destroy()
					table.remove(flying, i)
				end
			end
			local now = os.clock()
			local left = shake * math.exp(-(now - shookAt) * 13)
			stage.Position = UDim2.new(
				0.5,
				if left > 0.5 then math.sin(now * 95) * left else 0,
				0.5,
				if left > 0.5 then math.cos(now * 80) * left else 0
			)
			if clock >= ready + opts.auto then
				kit.finish()
			end
		end)
	)
	return kit
end

return ShowKit
