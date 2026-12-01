-- Roll reveal popup: full-screen dim + a centred panel with a grid of square die cards (name, icon, rarity face and rim, rarity tag, small NEW
-- badge, sorted Secret first) that pop in one by one. Click / A: first = reveal the rest, second = close. B closes once everything is shown.
-- RollRevealView.Show(parent, results {{Id, Rarity, New}}, { onClose = () -> (), reduced = bool?, z = number? }) -> handle :Destroy()
-- Only one popup exists at a time (Show destroys the previous one). Sizes are real pixels (the parent is not scaled).

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)
local RollCutsceneLogic = require(script.Parent.Cutscene.RollCutsceneLogic)
local RollRevealLogic = require(script.Parent.RollRevealLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local UiSounds = require(script.Parent.Parent.UiSounds)

local make = UiKit.make
local ACTION = "RollRevealInput"
local HEAD_H, FOOT_H, PAD, INSET = 54, 30, 14, 10
local current

local RollRevealView = {}

function RollRevealView.Show(parent: GuiObject, results: { any }, opts)
	if current then
		current:Destroy()
	end
	local z = opts.z or 600
	local conns = {}
	local alive = true
	results = RollRevealLogic.Sort(results) -- Secret first, so the best dice pop in first
	local state = RollRevealLogic.new(#results, os.clock(), opts.reduced)
	local shown = 0
	local handle = {}

	local backdrop = make("TextButton", {
		Name = "RollReveal",
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
	}, parent)
	local top = RollCutsceneLogic.TopRarity(results)
	local accent = Parts.Tone[top] or Parts.Tone.Common
	local panel = Chrome.panel(backdrop, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 200),
		ZIndex = z + 1,
		Radius = 18,
	})
	Chrome.stroke(panel, accent:Lerp(Color3.new(1, 1, 1), 0.2), 3)
	local title = Parts.text(panel, {
		Name = "Title",
		Text = "YOU ROLLED",
		TextSize = 32,
		Size = UDim2.new(1, -2 * PAD, 0, HEAD_H - 8),
		Position = UDim2.fromOffset(PAD, 4),
		ZIndex = z + 3,
	}, 3)
	title.TextColor3 = accent:Lerp(Color3.new(1, 1, 1), 0.55)
	local hint = Parts.text(panel, {
		Name = "Hint",
		Text = "",
		TextSize = 20,
		Size = UDim2.new(1, -2 * PAD, 0, FOOT_H - 6),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, PAD, 1, -4),
		ZIndex = z + 3,
	}, 2)
	local list = make("ScrollingFrame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollingEnabled = false,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(PAD, HEAD_H),
		ZIndex = z + 2,
	}, panel)
	local grid = make("UIGridLayout", {
		CellSize = UDim2.fromOffset(60, 60),
		CellPadding = UDim2.fromOffset(RollRevealLogic.GAP, RollRevealLogic.GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, list)
	make(
		"UIPadding",
		{ PaddingTop = UDim.new(0, INSET), PaddingLeft = UDim.new(0, INSET), PaddingRight = UDim.new(0, INSET) },
		list
	) -- rim room + inner padding

	-- cards: a fixed grid slot holds a card that scales in, so the layout never moves
	local cards = {}
	for i, r in results do
		local slot =
			make("Frame", { Name = "Slot" .. i, BackgroundTransparency = 1, LayoutOrder = i, ZIndex = z + 2 }, list)
		local tone = Parts.Tone[r.Rarity] or Parts.Tone.Common
		local card = make("Frame", {
			Name = "Card",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = z + 3,
		}, slot)
		make("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
		local base = tone:Lerp(Color3.new(0, 0, 0), 0.55) -- the Bag cell face, a little brighter so the rarity reads at a glance
		make("UIGradient", {
			Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.1), base:Lerp(Color3.new(0, 0, 0), 0.25)),
			Rotation = 90,
		}, card)
		Chrome.stroke(card, tone:Lerp(Color3.new(1, 1, 1), 0.15), 3)
		local art, tint = QuestLogic.dieArt(r.Id)
		make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = art,
			ImageColor3 = tint or Color3.new(1, 1, 1),
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.56, 0.56),
			ZIndex = z + 4,
		}, card)
		-- name on top, rarity pill at the bottom; both scale with the cell (Display name, Bag-like rarity colours)
		local info = Display.Dice[r.Id]
		local name = Parts.text(card, {
			Name = "DieName",
			Text = if info then info.Name else tostring(r.Id),
			TextScaled = true,
			Size = UDim2.fromScale(0.92, 0.17),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.04),
			ZIndex = z + 5,
		}, 1.5)
		make("UITextSizeConstraint", { MinTextSize = 5, MaxTextSize = 22 }, name)
		local pill = make("Frame", {
			Name = "RarityTag",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.96),
			Size = UDim2.fromScale(0.84, 0.19),
			BackgroundColor3 = tone:Lerp(Color3.new(0, 0, 0), 0.25),
			BorderSizePixel = 0,
			ZIndex = z + 5,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, 999) }, pill)
		Chrome.stroke(pill, tone:Lerp(Color3.new(1, 1, 1), 0.45), 1)
		local tag = Parts.text(pill, {
			Name = "Label",
			Text = string.upper(r.Rarity),
			TextScaled = true,
			Size = UDim2.fromScale(0.92, 0.8),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = z + 6,
		}, 1)
		make("UITextSizeConstraint", { MinTextSize = 5, MaxTextSize = 18 }, tag)
		if r.New then
			local badge = Parts.text(card, {
				Name = "New",
				Text = "NEW",
				TextSize = 14,
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(252, 205, 10),
				TextColor3 = Color3.fromRGB(40, 24, 0),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -2, 0.22, 0),
				Size = UDim2.fromScale(0.34, 0.16),
				ZIndex = z + 7,
			}, 0)
			badge.TextScaled = true
			badge.BackgroundTransparency = 0
			make("UICorner", { CornerRadius = UDim.new(0, 5) }, badge)
			make("UITextSizeConstraint", { MinTextSize = 9, MaxTextSize = 18 }, badge)
		end
		cards[i] = { card = card, scale = make("UIScale", { Scale = 1 }, card) }
	end

	local function fit() -- the panel hugs the grid; the grid takes what the screen leaves
		local abs = backdrop.AbsoluteSize
		local maxW = math.min(abs.X * 0.94, 1100) - 2 * PAD - 2 * INSET
		local maxH = math.min(abs.Y * 0.94, 760) - HEAD_H - FOOT_H - PAD - 2 * INSET
		local gap = RollRevealLogic.GapFor(abs.Y)
		local l = RollRevealLogic.Layout(#results, maxW, maxH, gap)
		grid.CellPadding = UDim2.fromOffset(gap, gap)
		grid.CellSize = UDim2.fromOffset(l.Cell, l.Cell)
		list.ScrollingEnabled = l.Scroll
		local w = math.max(l.GridW + 2 * INSET, 260)
		list.Size = UDim2.fromOffset(w, l.GridH + 2 * INSET)
		panel.Size = UDim2.fromOffset(w + 2 * PAD, HEAD_H + l.GridH + 2 * INSET + FOOT_H + PAD)
	end
	fit()
	table.insert(conns, backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))

	local function pop(i: number)
		local c = cards[i]
		c.card.Visible = true
		if opts.reduced then
			return
		end
		c.scale.Scale = 0.2
		TweenService
			:Create(c.scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	local function close()
		if alive then
			local cb = opts.onClose
			handle:Destroy()
			if cb then
				cb()
			end
		end
	end
	local function click()
		local a = state:Click(os.clock())
		if a == "skip" then
			UiSounds.Pop() -- one pop for the whole remainder
		elseif a == "close" then
			close()
		end
	end
	table.insert(conns, backdrop.Activated:Connect(click))
	ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			click()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 10, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB)

	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			local n = state:Revealed(os.clock())
			if n > shown then
				local from = shown + 1
				shown = n
				for i = from, n do
					pop(i)
				end
				if n - from == 0 or opts.reduced then
					UiSounds.Pop() -- per card while staggering
				end
				if n == #results then
					hint.Text = "Tap to continue"
				end
			end
		end)
	)

	function handle:Destroy()
		if not alive then
			return
		end
		alive = false
		if current == handle then
			current = nil
		end
		for _, c in conns do
			c:Disconnect()
		end
		ContextActionService:UnbindAction(ACTION)
		backdrop:Destroy()
	end
	handle.Click = click -- the same path as a tap (tests, gamepad)
	function handle:Revealed(): number
		return shown
	end
	handle.Gui = backdrop
	current = handle
	return handle
end

function RollRevealView.Close() -- every abort path (menu close, respawn)
	if current then
		current:Destroy()
	end
end

return RollRevealView
