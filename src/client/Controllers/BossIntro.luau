-- The boss banner: when the server announces a boss (State.Intro, Rules/Match.introduce) his portrait, name and title slide across the
-- screen. A player alone has the match standing still meanwhile (Balance.BossIntro). Setting: Boss Announcements. Sends nothing.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local BossIntroLogic = require(script.Parent.BossIntroLogic)
local Feel = require(script.Parent.Effects.Feel)
local HudLogic = require(script.Parent.HudLogic)
local NetClient = require(script.Parent.NetClient)
local Portraits = require(script.Parent.BossPortraitSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local INK = Color3.fromRGB(10, 11, 22)
local BAND, TILT, WIDTH = 210, -4, 1000 -- design px, degrees, the widest banner (portrait and name)
local IN, STAY, OUT = 0.28, 1.45, 0.22 -- seconds: together Balance.BossIntro

local BossIntro = {}

function BossIntro.Start()
	local gui = make("ScreenGui", {
		Name = "BossIntro",
		ResetOnSpawn = false,
		DisplayOrder = 12, -- above the HUD (7) and the tense calls (11)
		IgnoreGuiInset = true,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local dim = make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(),
		BorderSizePixel = 0,
	}, gui)
	local band = make("Frame", {
		Name = "Band",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Rotation = TILT,
		BackgroundColor3 = UiKit.WHITE,
		BorderSizePixel = 0,
	}, gui)
	local tint = make("UIGradient", {}, band)
	local edges = {}
	for i = 0, 1 do
		edges[i + 1] = make("Frame", {
			Name = "Edge",
			AnchorPoint = Vector2.new(0, i),
			Position = UDim2.fromScale(0, i),
			BorderSizePixel = 0,
		}, band)
	end
	local row = make("Frame", {
		Name = "Row",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(0, BAND),
		AutomaticSize = Enum.AutomaticSize.X,
		Rotation = TILT,
		BackgroundTransparency = 1,
	}, gui)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 24),
	}, row)
	local scale = make("UIScale", {}, row)
	local portrait = make("ImageLabel", {
		Name = "Portrait",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(BAND * 1.2, BAND * 1.2),
	}, row)
	local words = make("Frame", {
		Name = "Words",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, row)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, words)
	local function text(name: string, order: number, size: number)
		local label = make("TextLabel", {
			Name = name,
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			TextSize = size,
			TextColor3 = UiKit.WHITE,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, words)
		make("UIStroke", { Color = INK, Thickness = size / 14 }, label)
		return label
	end
	local tag = text("Tag", 1, 30)
	tag.Text = "BOSS"
	make("UIPadding", { PaddingLeft = UDim.new(0, 40) }, tag)
	make("ImageLabel", {
		Name = "Skull",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -40, 0.5, 0),
		Size = UDim2.fromOffset(34, 34),
		Image = Sprites.Wave.Boss,
	}, tag)
	local title, line = text("Title", 2, 76), text("Line", 3, 32)

	local token = 0
	local function show(who: any)
		token += 1
		local mine, still = token, SettingsLogic.get("reducedMotion") == true
		local screen = gui:GetAttribute("EmulateSize") or workspace.CurrentCamera.ViewportSize -- a hidden ScreenGui still reports 800 x 600
		local s = math.min(HudLogic.scale(screen.X, screen.Y), 1.5, screen.X / WIDTH)
		local art = Portraits[who.Model]
		portrait.Image, portrait.Visible = if art then art.Image else "", art ~= nil
		portrait.ImageRectOffset, portrait.ImageRectSize =
			if art and art.Offset then art.Offset else Vector2.zero,
			if art and art.Offset then art.Size else Vector2.zero
		title.Text, line.Text, line.Visible = who.Name:upper(), who.Line or "", who.Line ~= nil
		local bright = who.Color:Lerp(UiKit.WHITE, 0.35) -- some bosses are nearly black
		tag.TextColor3, line.TextColor3 = bright, bright
		tint.Color = ColorSequence.new(who.Color:Lerp(INK, 0.35), INK)
		for _, edge in edges do
			edge.BackgroundColor3, edge.Size = bright, UDim2.new(1, 0, 0, math.ceil(6 * s))
		end
		scale.Scale = s
		local wide = screen.X * 1.2
		local function go(what: Instance, seconds: number, style: Enum.EasingStyle, goal: any)
			TweenService:Create(what, TweenInfo.new(if still then 0 else seconds, style), goal):Play()
		end
		gui.Enabled = true
		dim.BackgroundTransparency = 1
		band.Size = UDim2.fromOffset(wide, 0)
		row.Position = if still then UDim2.fromScale(0.5, 0.42) else UDim2.fromScale(-0.6, 0.42)
		go(dim, IN, Enum.EasingStyle.Quad, { BackgroundTransparency = 0.45 })
		go(band, IN, Enum.EasingStyle.Back, { Size = UDim2.fromOffset(wide, BAND * s) })
		go(row, IN, Enum.EasingStyle.Quint, { Position = UDim2.fromScale(0.49, 0.42) })
		task.wait(IN)
		if mine ~= token then
			return
		end
		if not still then
			Feel.Shake(0.35)
			go(row, STAY, Enum.EasingStyle.Linear, { Position = UDim2.fromScale(0.51, 0.42) })
		end
		task.wait(STAY)
		if mine ~= token then
			return
		end
		go(dim, OUT, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
		go(band, OUT, Enum.EasingStyle.Quad, { Size = UDim2.fromOffset(wide, 0) })
		if not still then
			go(row, OUT, Enum.EasingStyle.Quad, { Position = UDim2.fromScale(1.6, 0.42) })
		end
		task.wait(OUT)
		if mine == token then
			gui.Enabled = false
		end
	end

	local seen: number? = nil -- the last announcement of this match; nil = not in a match yet
	NetClient.State:Connect(function(snap)
		if type(snap) ~= "table" or snap.Phase ~= "Playing" then
			seen = nil
			token += 1
			gui.Enabled = false
			return
		end
		local n = if snap.Intro then snap.Intro.N else 0
		local fresh = n > (seen or 0) and (seen ~= nil or snap.Fight ~= nil) -- a raid boss stands there from the first State on
		seen = n
		local who = if fresh and SettingsLogic.get("bossIntro")
			then BossIntroLogic.Who(snap.Intro.Boss, snap.World)
			else nil
		if who then
			task.spawn(show, who)
		end
	end)
end

return BossIntro
