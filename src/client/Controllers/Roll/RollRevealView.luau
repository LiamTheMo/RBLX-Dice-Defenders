-- Roll reveal popup: full-screen dim + a centred panel with a grid of square die cards (name, icon, rarity face and rim, rarity tag, small NEW
-- badge, sorted Secret first) that pop in one by one, 8 per row; more rows than fit scroll vertically (wheel / drag; a drag is not a
-- tap). Click / A: first = reveal the rest, second = close. B closes once everything is shown.
-- RollRevealView.Show(parent, results {{Id, Rarity, New}}, { onClose = () -> (), reduced = bool?, z = number? }) -> handle :Destroy()
-- Only one popup exists at a time (Show destroys the previous one). Sizes are real pixels (the parent is not scaled).

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)
local RollRevealLogic = require(script.Parent.RollRevealLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local UiSounds = require(script.Parent.Parent.UiSounds)

local make = UiKit.make
local ACTION = "RollRevealInput"
local HEAD_H, FOOT_H, PAD, INSET, BAR_W = 54, 30, 14, 10, 8
local MIN_GRID_W = 280
local current
-- The Bag dice-cell look (Bag/Parts.luau Parts.Grid buildCard, lines ~849-966, dice tab: tinted = true), copied so the reveal cell matches
-- it exactly. TODO owner: move buildCard's face/title/pill block into a shared module (e.g. Bag/DieCell.luau) and call it from both.
local CELL = {
	RefW = 140,
	ScMin = 0.55, -- sc = clamp(cardW / 140, 0.55, 1); phone cells are ~70 px, and at 0.72 LEGENDARY was cut off
	FaceDark = 0.7,
	GradTop = 0.06,
	GradBot = 0.25, -- face = tone:Lerp(black, 0.7); gradient (+6% white) -> (25% black), Rotation 90
	Radius = 14,
	Rim = 3,
	RimLight = 0.15, -- UICorner px(14); Chrome.stroke(tone:Lerp(white, 0.15), 3)
	NameSize = 22,
	PillW = 0.86,
	PillH = 24,
	PillText = 19, -- Title Parts.text px(22) fit to w-px(14), min 11; SubTag pill InkW 0.86 w, InkH px(24), px(19)
	Icon = 0.68,
	IconTop = 0.06,
	NameY = 0.68,
	PillY = 0.865, -- icon 0.68 w (Bag GRIDS.Dice.icon); y fractions re-fit to a square cell
	NewW = 0.42,
	NewH = 18,
	NewText = 13,
}

local RollRevealView = {}

function RollRevealView.Show(parent: GuiObject, results: { any }, opts)
	if current then
		current:Destroy()
	end
	local z = opts.z or 600
	local conns = {}
	local alive = true
	results = RollRevealLogic.Stack(RollRevealLogic.Sort(results)) -- Secret first; copies of one die share a cell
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
	local panel = Chrome.panel(backdrop, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 200),
		ZIndex = z + 1,
		Radius = 18,
	})
	Parts.text(panel, {
		Name = "Title",
		Text = "YOU ROLLED",
		TextSize = 34, -- QtyPopup title
		Size = UDim2.new(1, -2 * PAD, 0, HEAD_H - 8),
		Position = UDim2.fromOffset(PAD, 4),
		ZIndex = z + 3,
	}, 3)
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
		ScrollBarThickness = 0, -- the Bag-style thin bar below replaces the native one
		ScrollBarImageTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.Y,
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
	make("UIPadding", {
		PaddingTop = UDim.new(0, INSET),
		PaddingBottom = UDim.new(0, INSET),
		PaddingLeft = UDim.new(0, INSET),
		PaddingRight = UDim.new(0, INSET),
	}, list) -- rim room + inner padding
	local bar = Parts.scrollBar(panel, list, z + 4)

	-- cards: a fixed grid slot holds a card that scales in, so the layout never moves. The card is drawn with the Bag's dice-cell
	-- recipe (decorate), re-drawn whenever the cell size changes.
	local cards = {}
	local function decorate(c, cell: number)
		for _, ch in c.card:GetChildren() do
			if not ch:IsA("UIScale") then
				ch:Destroy()
			end
		end
		local r, card, w = c.r, c.card, cell
		local sc = math.clamp(w / CELL.RefW, CELL.ScMin, 1)
		local function px(n: number): number
			return math.max(1, math.floor(n * sc + 0.5))
		end
		local tone = Parts.Tone[r.Rarity] or Parts.Tone.Common
		local base = tone:Lerp(Color3.new(0, 0, 0), CELL.FaceDark)
		make("UICorner", { CornerRadius = UDim.new(0, px(CELL.Radius)) }, card)
		make("UIGradient", {
			Color = ColorSequence.new(
				base:Lerp(Color3.new(1, 1, 1), CELL.GradTop),
				base:Lerp(Color3.new(0, 0, 0), CELL.GradBot)
			),
			Rotation = 90,
		}, card)
		Chrome.stroke(card, tone:Lerp(Color3.new(1, 1, 1), CELL.RimLight), CELL.Rim)
		local art, tint = QuestLogic.dieArt(r.Id)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ImageColor3 = tint or Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, math.floor(w * CELL.IconTop)),
			Size = UDim2.fromOffset(math.floor(w * CELL.Icon), math.floor(w * CELL.Icon)),
			ZIndex = z + 4,
		}, card)
		Parts.image(icon, art)
		local function place(inst, yFrac: number, pw: number, ph: number)
			inst.AnchorPoint = Vector2.new(0.5, 0.5)
			inst.Position = UDim2.new(0.5, 0, 0, math.floor(w * yFrac))
			inst.Size = UDim2.fromOffset(pw, ph)
		end
		local info = Display.Dice[r.Id]
		local name = Parts.text(card, {
			Name = "DieName",
			Text = if info then info.Name else tostring(r.Id),
			TextSize = px(CELL.NameSize),
			ZIndex = z + 5,
		})
		place(name, CELL.NameY, w - px(12), px(26))
		Parts.fit(name, w - px(14), px(CELL.NameSize), 11)
		local pill = Parts.Pill(card, r.Rarity, string.upper(r.Rarity), {
			Name = "RarityTag",
			InkW = math.floor(w * CELL.PillW),
			InkH = px(CELL.PillH),
			TextSize = px(CELL.PillText),
		})
		pill.ZIndex = z + 5
		local tag = pill:FindFirstChild("Label") -- Pill's text floor is 11 px: too wide for LEGENDARY on a ~60 px phone pill
		if tag then
			tag.TextSize = Parts.fitSize(tag.Text, pill.Size.X.Offset - 8, px(CELL.PillText), 7)
		end
		for _, d in pill:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = z + 6
			end
		end
		place(pill, CELL.PillY, pill.Size.X.Offset, pill.Size.Y.Offset)
		if r.Count > 1 then -- the Bag's spare-copies count style, over the icon's bottom-right corner
			local qty = Parts.text(card, { Name = "Qty", Text = "x" .. r.Count, TextSize = px(30) })
			qty.AnchorPoint = Vector2.new(1, 0)
			qty.Position = UDim2.new(1, -px(8), 0, px(6)) -- top right; NEW sits top left
			qty.Size = UDim2.fromOffset(math.floor(w * 0.5), px(30))
			qty.TextXAlignment = Enum.TextXAlignment.Right
			qty.TextTruncate = Enum.TextTruncate.None
			qty.ZIndex = z + 7
			Parts.fit(qty, qty.Size.X.Offset - 4, qty.TextSize, 9)
		end
		if r.New then -- the Bag has no NEW tag: the same pill, in the Bag's amber, on the cell's top-left corner
			local badge = Parts.Pill(card, "Gold", "NEW", {
				Name = "New",
				InkW = math.floor(w * CELL.NewW),
				InkH = px(CELL.NewH),
				TextSize = px(CELL.NewText),
			})
			badge.AnchorPoint = Vector2.new(0, 0)
			badge.Position = UDim2.new(0, px(6), 0, px(6))
			badge.ZIndex = z + 7
			for _, d in badge:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = z + 8
				end
			end
		end
	end
	for i, r in results do
		local slot =
			make("Frame", { Name = "Slot" .. i, BackgroundTransparency = 1, LayoutOrder = i, ZIndex = z + 2 }, list)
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
		cards[i] = { card = card, scale = make("UIScale", { Scale = 1 }, card), r = r }
	end
	local lastCell, lastGap = nil, 0
	local skipped, dragged = false, false

	local function fit() -- the panel hugs the grid; the grid takes what the screen leaves
		local abs = backdrop.AbsoluteSize
		local maxW = math.min(abs.X * 0.94, 1100) - 2 * PAD - 2 * INSET
		local maxH = math.min(abs.Y * 0.94, 760) - HEAD_H - FOOT_H - PAD - 2 * INSET
		local gap = RollRevealLogic.GapFor(abs.Y)
		local l = RollRevealLogic.Layout(#results, maxW, maxH, gap)
		grid.CellPadding = UDim2.fromOffset(gap, gap)
		grid.CellSize = UDim2.fromOffset(l.Cell, l.Cell)
		if l.Cell ~= lastCell then
			lastCell = l.Cell
			for _, c in cards do
				decorate(c, l.Cell)
			end
		end
		lastGap = gap
		list.ScrollingEnabled = l.Scroll
		local w = math.max(l.GridW, MIN_GRID_W) + 2 * INSET -- a few dice still leave room for the title and the hint
		list.Size = UDim2.fromOffset(w, l.GridH + 2 * INSET)
		bar.Layout(l.GridH + 2 * INSET, BAR_W, (PAD - BAR_W) // 2)
		bar.Track.Position = UDim2.new(1, -((PAD - BAR_W) // 2), 0, HEAD_H)
		bar.Track.Visible = l.Scroll
		panel.Size = UDim2.fromOffset(w + 2 * PAD, HEAD_H + l.GridH + 2 * INSET + FOOT_H + PAD)
	end
	fit()
	table.insert(conns, backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))

	local function follow(i: number) -- scroll so the newest row stays visible while the cards pop in
		if skipped or dragged or not list.ScrollingEnabled then
			return
		end
		local row = (i - 1) // RollRevealLogic.COLS
		local y =
			RollRevealLogic.ScrollTo(row, lastCell, lastGap, INSET, list.AbsoluteWindowSize.Y, list.CanvasPosition.Y)
		list.CanvasPosition = Vector2.new(0, y)
	end
	local function pop(i: number)
		local c = cards[i]
		c.card.Visible = true
		if opts.reduced then
			return
		end
		c.scale.Scale = 0.2
		TweenService
			:Create(c.scale, TweenInfo.new(0.187, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	local wiped = false -- a kept (Auto Roll + Skip) popup after its cells were cleared: it waits for the next result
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
			skipped = true
			UiSounds.Pop() -- one pop for the whole remainder
		elseif a == "close" then
			if opts.auto and opts.onStop then
				opts.onStop() -- a tap ends Auto Roll
			end
			if wiped then
				handle:Destroy()
			else
				close()
			end
		end
	end
	-- A press anywhere is a tap only if it ends within DRAG px of where it began (a scroll drag must not skip or close).
	local downAt: { [InputObject]: Vector2 } = {} -- per finger: a second thumb on the screen must not turn a tap into a drag
	local function pointer(input): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	table.insert(
		conns,
		UserInputService.InputBegan:Connect(function(input)
			if pointer(input) then
				downAt[input] = Vector2.new(input.Position.X, input.Position.Y)
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(input)
			local from = downAt[input]
			if from then
				local d = Vector2.new(input.Position.X, input.Position.Y) - from
				downAt[input] = nil
				if RollRevealLogic.IsTap(d.X, d.Y) then
					click()
				else
					dragged = true
				end
			end
		end)
	)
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
				follow(n)
				if n - from == 0 or opts.reduced then
					UiSounds.Pop() -- per card while staggering
				end
				if n == #results then
					hint.Text = if opts.auto then "Auto Roll - press to stop" else "Press to continue"
					if opts.auto then -- Auto Roll continues by itself; with the cutscene on this is the only time to read the dice or tap to stop
						task.delay(if opts.keep then 0.687 else 2, function() -- the last cell pops in 0.187 s
							if not alive then
								return
							end
							if opts.keep then
								wiped = true
								for _, cd in cards do
									cd.card.Visible = false
								end
								hint.Text = ""
								if opts.onClose then
									opts.onClose(true)
								end
							else
								close()
							end
						end)
					end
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
