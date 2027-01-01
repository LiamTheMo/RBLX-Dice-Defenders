-- Roll results: the screen dims and a wide strip opens across it, lit in the rarity colour of the best die, with the dice on it as big square cells
-- (rarity stripes as in the Bag, name, rarity; Secret first) that pop in one by one, Legendary and better with a flash. More rows than fit scroll
-- (wheel / drag; a drag is not a tap). Click / A / B once everything is shown = close.
-- RollRevealView.Show(parent, results {{Id, Rarity, New, Shiny}}, { onClose = () -> (), reduced = bool?, z = number? }) -> handle :Destroy()
-- Only one popup exists at a time (Show destroys the previous one). Sizes are real pixels (the parent is not scaled).

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local FxCore = require(script.Parent.Parent.Effects.FxCore)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)
local RarityCell = require(script.Parent.Parent.RarityCell)
local RollRevealLogic = require(script.Parent.RollRevealLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local UiSounds = require(script.Parent.Parent.UiSounds)
local ShinySprites = require(script.Parent.Parent.Dice.ShinySprites)

local make = UiKit.make
local ACTION = "RollRevealInput"
local HEAD_H, FOOT_H, INSET, BAR_W = 92, 46, 16, 8 -- at full size; INSET = room for the cells' glow
local MIN_FLASH = { Legendary = true, Mythic = true, Exclusive = true, Secret = true }
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GREEN = Color3.fromRGB(110, 240, 80)
local EDGES = NumberSequence.new({ -- the strip and its lines fade out to the sides
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.16, 0.02),
	NumberSequenceKeypoint.new(0.84, 0.02),
	NumberSequenceKeypoint.new(1, 1),
})
local current

local RAINBOW = ColorSequence.new({ -- rim of a card that brought a die's Shiny look
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 180)),
	ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 205, 70)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 235, 160)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 170, 255)),
})

-- The number of a rare die (server Rules/Numbers), nil while it is still being counted.
local function numberOf(id: string): number?
	for _, d in NetClient.LastMeta and NetClient.LastMeta.Dice or {} do
		if d.Id == id then
			return d.No
		end
	end
	return nil
end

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
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
	}, parent)
	local best = Parts.RarityColor[results[1].Rarity] or WHITE
	local strip = make("Frame", {
		Name = "Strip",
		BackgroundColor3 = best:Lerp(Color3.fromRGB(12, 9, 26), 0.86),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = z + 1,
	}, backdrop)
	make("UIGradient", { Transparency = EDGES }, strip)
	for _, y in { 0, 1 } do
		local line = make("Frame", {
			Name = "Line",
			BackgroundColor3 = best:Lerp(WHITE, 0.25),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, y),
			Size = UDim2.new(1, 0, 0, 4),
			ZIndex = z + 2,
		}, strip)
		make("UIGradient", { Transparency = EDGES }, line)
	end
	make("ImageLabel", {
		Name = "Light",
		BackgroundTransparency = 1,
		Image = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow,
		ImageColor3 = best,
		ImageTransparency = 0.5,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1.1),
		ZIndex = z + 2,
	}, strip)
	local function label(name: string, str: string, colour: Color3?)
		return Parts.text(backdrop, {
			Name = name,
			Text = str,
			TextColor3 = colour or WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			ZIndex = z + 3,
		}, 3)
	end
	local title = label("Title", "YOU ROLLED")
	local fresh = 0
	for _, r in results do
		fresh += if r.New then 1 else 0
	end
	local news = label("News", if fresh > 0 then `{fresh} NEW {if fresh == 1 then "DIE" else "DICE"}!` else "", GREEN)
	local hint = label("Hint", "")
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
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = z + 2,
	}, backdrop)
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
	}, list)
	local bar = Parts.scrollBar(backdrop, list, z + 4)

	-- cards: a fixed grid slot holds a card that scales in, so the layout never moves. A card is drawn again whenever the cell size changes.
	local cards = {}
	local function decorate(c, w: number)
		for _, ch in c.card:GetChildren() do
			if not ch:IsA("UIScale") then
				ch:Destroy()
			end
		end
		local r, card, k = c.r, c.card, w / RollRevealLogic.MAX_CELL
		local function px(n: number): number
			return math.max(1, math.floor(n * k + 0.5))
		end
		local tone = Parts.RarityColor[r.Rarity] or Parts.RarityColor.Common
		make("UICorner", { CornerRadius = UDim.new(0, px(18)) }, card)
		RarityCell.apply(card, tone, px(18), c.phase, 3)
		RarityCell.glow(card, tone, 0, z + 2)
		if r.Shiny then
			local ring = make("Frame", {
				Name = "ShinyRing",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-3, -3),
				Size = UDim2.new(1, 6, 1, 6),
				ZIndex = z + 4,
			}, card)
			make("UICorner", { CornerRadius = UDim.new(0, px(21)) }, ring)
			make("UIGradient", { Color = RAINBOW, Rotation = 45 }, Chrome.stroke(ring, WHITE, 3))
		end
		local art, tint = QuestLogic.dieArt(r.Id)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ImageColor3 = tint or WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.4),
			Size = UDim2.fromOffset(px(100), px(100)),
			ZIndex = z + 4,
		}, card)
		Parts.image(icon, art)
		local function line(name: string, str: string, size: number, y: number, colour: Color3)
			local t = Parts.text(card, {
				Name = name,
				Text = str,
				TextSize = px(size),
				TextColor3 = colour,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.None,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, px(y)),
				Size = UDim2.fromOffset(w - px(8), px(size + 6)),
				ZIndex = z + 5,
			}, 2.5)
			Parts.fit(t, w - px(16), px(size), 9)
			return t
		end
		local info = Display.Dice[r.Id]
		local mine = if r.New then numberOf(r.Id) else nil
		line(
			"DieName",
			(if info then info.Name else tostring(r.Id)) .. (if mine then ` #{mine}` else ""),
			25,
			113,
			WHITE
		)
		line("Rarity", r.Rarity, 19, 136, tone:Lerp(WHITE, 0.4))
		if r.Count > 1 then
			local qty = line("Qty", "x" .. r.Count, 30, 20, WHITE)
			qty.TextXAlignment, qty.ZIndex = Enum.TextXAlignment.Right, z + 7
			qty.Position = UDim2.new(0.5, -px(4), 0, px(20))
		end
		if r.Shiny then -- the star right of the art, under the count
			local star = make("ImageLabel", {
				Name = "ShinyStar",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -px(6), 0, px(38)),
				Size = UDim2.fromOffset(px(50), px(50)),
				ZIndex = z + 7,
			}, card)
			Parts.image(star, ShinySprites.Star)
		end
		if r.New or r.Shiny then
			local str = if r.Shiny then "SHINY" else "NEW"
			local tag = make("Frame", {
				Name = "New",
				BackgroundColor3 = if r.Shiny then WHITE else Color3.fromRGB(64, 184, 36),
				Position = UDim2.fromOffset(px(-7), px(-7)),
				Size = UDim2.fromOffset(Parts.measure(str, px(18)) + px(18), px(26)),
				ZIndex = z + 7,
			}, card)
			make("UICorner", { CornerRadius = UDim.new(0, px(8)) }, tag)
			Chrome.stroke(tag, WHITE, 2)
			if r.Shiny then
				make("UIGradient", { Color = RAINBOW }, tag)
			end
			Parts.text(tag, {
				Name = "Label",
				Text = str,
				TextSize = px(18),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.None,
				Size = UDim2.fromScale(1, 1),
				ZIndex = z + 8,
			}, 2)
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
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = z + 3,
		}, slot)
		cards[i] = { card = card, scale = make("UIScale", { Scale = 1 }, card), r = r, phase = i * 0.2 }
	end
	local lastCell, lastGap, lastCols = nil, 0, 1
	local skipped, dragged = false, false

	local function fit() -- the strip hugs the grid; the grid takes what the screen leaves
		local abs = backdrop.AbsoluteSize
		local k = math.clamp(abs.Y / 760, 0.55, 1)
		local head, foot = math.floor(HEAD_H * k), math.floor(FOOT_H * k)
		local maxH = abs.Y * 0.92 - head - foot - 2 * INSET
		local gap = RollRevealLogic.GapFor(abs.Y)
		local l = RollRevealLogic.Layout(#results, math.min(abs.X * 0.94, 1360) - 2 * INSET, maxH, gap)
		grid.CellPadding = UDim2.fromOffset(gap, gap)
		grid.CellSize = UDim2.fromOffset(l.Cell, l.Cell)
		if l.Cell ~= lastCell then
			lastCell = l.Cell
			for _, c in cards do
				decorate(c, l.Cell)
			end
		end
		lastGap, lastCols = gap, l.Cols
		list.ScrollingEnabled, list.ClipsDescendants = l.Scroll, l.Scroll
		local w, h = l.Cols * l.Cell + (l.Cols - 1) * gap + 2 * INSET, l.GridH + 2 * INSET
		local tall = head + h + foot
		local top = math.floor((abs.Y - tall) / 2)
		strip.Size = UDim2.new(1, 0, 0, tall)
		list.Position, list.Size = UDim2.new(0.5, 0, 0, top + head), UDim2.fromOffset(w, h)
		bar.Layout(l.GridH, BAR_W, 0)
		bar.Track.Position = UDim2.new(0.5, w // 2 + BAR_W + 6, 0, top + head + INSET)
		bar.Track.Visible = l.Scroll
		local function put(t, size: number, y: number)
			t.TextSize = math.max(12, math.floor(size * k))
			t.Position, t.Size = UDim2.new(0.5, 0, 0, y), UDim2.fromOffset(600, t.TextSize + 8)
		end
		local two = news.Text ~= ""
		put(title, 48, top + math.floor(head * (if two then 0.4 else 0.55)))
		put(news, 24, top + math.floor(head * 0.86))
		put(hint, 22, top + tall - math.floor(foot * 0.6))
	end
	fit()
	if not (opts.reduced or opts.auto) then
		local open = strip.Size
		strip.Size = UDim2.fromScale(1, 0)
		TweenService:Create(strip, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Size = open }):Play()
	end
	table.insert(conns, backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))

	local function follow(i: number) -- scroll so the newest row stays visible while the cards pop in
		if skipped or dragged or not list.ScrollingEnabled then
			return
		end
		local row = (i - 1) // lastCols
		local y =
			RollRevealLogic.ScrollTo(row, lastCell, lastGap, INSET, list.AbsoluteWindowSize.Y, list.CanvasPosition.Y)
		list.CanvasPosition = Vector2.new(0, y)
	end
	local function pop(i: number)
		local c = cards[i]
		c.card.Visible = true
		if c.r.Shiny then
			UiSounds.Shiny(true)
		end
		if opts.reduced then
			return
		end
		if MIN_FLASH[c.r.Rarity] then
			local flash = make("ImageLabel", {
				Name = "Flash",
				BackgroundTransparency = 1,
				Image = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow,
				ImageColor3 = Parts.RarityColor[c.r.Rarity]:Lerp(WHITE, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				ZIndex = z + 9,
			}, c.card.Parent)
			TweenService:Create(
				flash,
				TweenInfo.new(0.5, Enum.EasingStyle.Quad),
				{ Size = UDim2.fromScale(3, 3), ImageTransparency = 1 }
			):Play()
			task.delay(0.55, flash.Destroy, flash)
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
					hint.Text = if opts.auto and opts.onStop then "Auto Roll - press to stop" else "Press to continue"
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
