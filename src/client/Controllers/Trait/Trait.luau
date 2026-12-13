-- Trait Reroll menu (the Trait NPC's prompt opens it): pick one of your dice, spend Trait Crystals, get a new trait.
-- Trait.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Reads NetClient.LastMeta (Dice[].Trait, TraitCrystals); the server rolls and pays (TraitReroll), the new trait comes back
-- through Meta. The traits and their numbers are Shared/TraitDefs (display only).

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local TraitDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TraitDefs"))
local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Parent.Bag.Shell)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "TraitClose"
local Z = 22 -- the shell's Content slot
local W, H = 800, 480 -- design px of the content box, fitted to the slot under one UIScale
local CELL, GAP = 92, 14 -- the dice grid's square cells
local COLS = 6
local REPLY = {
	NoCrystals = "Not enough Trait Crystals!",
	NotOwned = "You don't own that die.",
	WrongPhase = "Finish your match first.",
	ComingSoon = "Trait rerolls are coming soon!",
	TraitChanged = "The trait changed. Please review it before rerolling.",
}

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 } -- the grid lists the rarest dice first

local C = Color3.fromRGB
-- Keep the shared description plain; color only positive bonuses in the index.
local function formatChance(chance)
	local text = string.format("%.2f", chance)
	text = text:gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end

local function highlightBenefits(description)
	local escaped = description:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	escaped = escaped:gsub("(%+%d+%.?%d*%%)", '<font color="#70FF38">%1</font>')
	escaped = escaped:gsub("(x%d+%.?%d*)( Damage)", '<font color="#70FF38">%1</font>%2')
	return escaped
end
local traitGradient = TraitVisual.Gradient
local traitIcon = TraitVisual.Create
local function setTraitIcon(icon, trait)
	TraitVisual.Set(icon, trait and trait.Id)
end

local Trait = {}
Trait.__index = Trait


function Trait.new(parent, deps)
	local self = setmetatable({}, Trait)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Trait",
		free = true,
		banner = { text = "TRAIT REROLL" },
		snakeColors = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 64, 160)), ColorSequenceKeypoint.new(0.7, C(255, 165, 30)), ColorSequenceKeypoint.new(1, C(255, 206, 60)) }),
	})
	local slot = shell.Slots.Content
	local root = make("Frame", {
		Name = "TraitRoot",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)
	local conns = {}
	local selected: string? = nil
	local busy = false
	local lastRerollAccess = false
	local function canReroll()
		local state = NetClient.Last
		return state ~= nil and state.FeatureAccess ~= nil and state.FeatureAccess.TraitReroll == true
	end

	Parts.text(root, {
		Name = "Hint",
		Text = "Rerolling replaces your active die's trait",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 26,
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.fromOffset(W - 16, 34),
		ZIndex = Z + 2,
	}, 3)

	local left = make("Frame", { Name = "CurrencyPanel", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 55), Size = UDim2.fromOffset(350, 330), ZIndex = Z + 1 }, root)
	local right = make("Frame", { Name = "DicePanel", BackgroundTransparency = 1, Position = UDim2.fromOffset(430, 55), Size = UDim2.fromOffset(350, 330), ZIndex = Z + 1 }, root)
	-- Draw a filled arrow with a soft outline, scaled with the rest of the menu.
	local arrow = make("Frame", { Name = "Arrow", BackgroundTransparency = 1, Position = UDim2.fromOffset(366, 171), Size = UDim2.fromOffset(68, 58), ZIndex = Z + 3 }, root)
	local function arrowLayer(color, shaftY, shaftH, headSize, z)
		local shaft = make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(3, shaftY), Size = UDim2.fromOffset(38, shaftH), ZIndex = z }, arrow)
		make("UICorner", { CornerRadius = UDim.new(0, 4) }, shaft)
		local clip = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(37, 0), Size = UDim2.fromOffset(31, 58), ZIndex = z }, arrow)
		make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 29), Size = UDim2.fromOffset(headSize, headSize), Rotation = 45, ZIndex = z }, clip)
	end
	arrowLayer(C(12, 12, 18), 17, 24, 42, Z + 3)
	arrowLayer(C(255, 218, 100), 20, 18, 34, Z + 4)
	local _, cost = RewardCell.Build(left, { Kind = "TraitCrystal", Text = "", Label = "Trait Crystals" }, 100, 80, 150, Z + 2, 1, true)
	-- The stored slot sits behind the active card, with a dedicated swap control alongside.
	local storedLabel = Parts.text(right, { Name = "StoredLabel", Text = "STORED: EMPTY", TextSize = 16, Position = UDim2.fromOffset(90, -32), Size = UDim2.fromOffset(190, 22), TextColor3 = C(190, 190, 200), ZIndex = Z + 4 }, 2)
	local storedCard = Chrome.panel(right, { Name = "StoredCard", Position = UDim2.fromOffset(90, -8), Size = UDim2.fromOffset(190, 44), BackgroundColor3 = C(16, 16, 20), ZIndex = Z + 3, Radius = 10, Rim = 2 })
	local storedIcon = traitIcon(storedCard, UDim2.fromOffset(7, 2), UDim2.fromOffset(28, 28), Z + 5)
	local storedName = Parts.text(storedCard, { Name = "StoredTrait", Text = "", TextSize = 17, Position = UDim2.fromOffset(40, 1), Size = UDim2.fromOffset(142, 30), ZIndex = Z + 5 }, 2)
	local activeCard = Chrome.panel(right, { Name = "ActiveCard", Position = UDim2.fromOffset(80, 26), Size = UDim2.fromOffset(190, 44), BackgroundColor3 = C(12, 12, 16), ZIndex = Z + 5, Radius = 10, Rim = 2 })
	local activeIcon = traitIcon(activeCard, UDim2.fromOffset(8, 6), UDim2.fromOffset(32, 32), Z + 7)
	local activeLabel = Parts.text(activeCard, { Name = "ActiveTrait", Text = "PICK A DICE", TextSize = 19, Position = UDim2.fromOffset(42, 5), Size = UDim2.fromOffset(140, 34), ZIndex = Z + 7 }, 2)
	local swap = Parts.button(right, { Name = "SwapTraits", Style = "Purple", Label = "", TextSize = 18, Size = UDim2.fromOffset(48, 48) })
	swap.Position = UDim2.fromOffset(279, 24)
	-- Two opposing arrows are drawn on the button rather than relying on a font glyph.
	local function swapArrow(y, direction)
		local mark = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(28, 14), Rotation = if direction < 0 then 180 else 0, ZIndex = swap.ZIndex + 3 }, swap)
		make("Frame", { BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, Position = UDim2.fromOffset(2, 5), Size = UDim2.fromOffset(15, 4), ZIndex = mark.ZIndex }, mark)
		local clip = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(15, 0), Size = UDim2.fromOffset(12, 14), ZIndex = mark.ZIndex }, mark)
		make("Frame", { BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 7), Size = UDim2.fromOffset(10, 10), Rotation = 45, ZIndex = mark.ZIndex }, clip)
	end
	swapArrow(7, 1)
	swapArrow(27, -1)
	local pickBox = make("Frame", { Name = "Pick", BackgroundTransparency = 1, Position = UDim2.fromOffset(100, 80), Size = UDim2.fromOffset(150, 150), ZIndex = Z + 2 }, right)
	local pickHit = make("TextButton", { Name = "SelectDice", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 10 }, pickBox)
	local pickHint = Parts.text(right, { Text = "CLICK TO SELECT DICE", TextSize = 21, Position = UDim2.fromOffset(15, 235), Size = UDim2.fromOffset(320, 30), ZIndex = Z + 3 }, 2)
	local button = Parts.button(root, { Name = "Reroll", Style = "Green", Label = "REROLL", TextSize = 34, Size = UDim2.fromOffset(270, 64) })
	button.Position = UDim2.fromOffset(265, 405)
	button.ZIndex = Z + 2
	local holdHint = Parts.text(root, { Name = "HoldHint", Text = "HOLD TO AUTO-REROLL", TextSize = 17, TextColor3 = C(175, 175, 185), Position = UDim2.fromOffset(265, 381), Size = UDim2.fromOffset(270, 22), ZIndex = Z + 2 }, 2)

	-- Selection is a separate scrollable dice picker, using the same reward cells as the inventory.
	local picker = Chrome.panel(root, { Name = "DicePicker", Position = UDim2.fromOffset(50, 10), Size = UDim2.fromOffset(700, 460), ZIndex = Z + 12, Visible = false })
	Parts.text(picker, { Text = "SELECT DICE", TextSize = 28, Position = UDim2.fromOffset(20, 8), Size = UDim2.fromOffset(660, 40), ZIndex = Z + 14 }, 3)
	local gridW = CELL * COLS + GAP * (COLS - 1) + 30
	local grid = make("ScrollingFrame", { Name = "Dice", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset((700 - gridW) / 2, 55), Size = UDim2.fromOffset(gridW, 338), CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = Z + 14 }, picker)
	Chrome.scrollBar(grid)
	local pickerBack = Parts.button(picker, { Name = "Back", Style = "Red", Label = "BACK", TextSize = 22, Size = UDim2.fromOffset(130, 42), ZIndex = Z + 15 })
	pickerBack.Position = UDim2.fromOffset(285, 405)
	pickerBack.Activated:Connect(function() picker.Visible = false end)
	pickHit.Activated:Connect(function() picker.Visible = true end)

	-- Index cards group each trait's art, chance and complete effect together.
	local index = Chrome.panel(root, { Name = "Index", Visible = false, Size = UDim2.fromOffset(W, H), ZIndex = Z + 20 })
	Parts.text(index, { Text = "TRAIT INDEX", TextSize = 30, Position = UDim2.fromOffset(20, 6), Size = UDim2.fromOffset(350, 38), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 22 }, 3)
	local indexList = make("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(4, 54), Size = UDim2.fromOffset(W - 8, H - 124),
		CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = Z + 22,
	}, index)
	Chrome.scrollBar(indexList)
	local indexTraits = table.clone(TraitDefs.List)
	table.sort(indexTraits, function(a, b)
		local chanceA, chanceB = TraitDefs.Chance(a), TraitDefs.Chance(b)
		if chanceA ~= chanceB then return chanceA < chanceB end
		return a.Name < b.Name
	end)
	local y = 4
	for _, t in indexTraits do
		local description = table.concat(TraitDefs.DescribeLines(t), "\n")
		local textHeight = TextService:GetTextSize(description, 19, Enum.Font.FredokaOne, Vector2.new(605, 10000)).Y
		local cardH = math.max(100, 51 + textHeight + 12)
		local card = Chrome.panel(indexList, { Name = "Trait_" .. t.Id, Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(752, cardH), BackgroundColor3 = C(18, 18, 22), ZIndex = Z + 23, Rim = 2 })
		local stroke = card:FindFirstChildOfClass("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		traitGradient(stroke, t.Rarity)
		local icon = traitIcon(card, UDim2.fromOffset(14, 10), UDim2.fromOffset(64, 64), Z + 25)
		setTraitIcon(icon, t)
		Parts.text(card, { Text = formatChance(TraitDefs.Chance(t)), TextSize = 20, Position = UDim2.fromOffset(4, 75), Size = UDim2.fromOffset(84, 24), ZIndex = Z + 25 }, 2)
		Parts.text(card, { Text = t.Name, TextSize = 25, TextColor3 = Parts.RarityColor[t.Rarity] or Parts.RarityColor.Common, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(100, 8), Size = UDim2.fromOffset(420, 32), ZIndex = Z + 25 }, 3)
		local rarityTag = Parts.Pill(card, t.Rarity, string.upper(t.Rarity), { Name = "Rarity", W = 125, H = 26, TextSize = 16 })
		rarityTag.Position = UDim2.fromOffset(601, 10)
		Parts.text(card, { Name = "Effect", Text = highlightBenefits(description), RichText = true, TextSize = 19, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(100, 46), Size = UDim2.fromOffset(605, textHeight + 4), ZIndex = Z + 25 }, 2)
		y += cardH + 10
	end
	indexList.CanvasSize = UDim2.fromOffset(0, y + 4)
	local back = Parts.button(index, {
		Name = "Back",
		Style = "Green",
		Label = "BACK",
		TextSize = 26,
		Size = UDim2.fromOffset(160, 46),
		ZIndex = Z + 22,
	})
	back.Position = UDim2.fromOffset(W - 180, H - 56)
	back.ZIndex = Z + 22
	back.Activated:Connect(function()
		index.Visible = false
	end)
	local indexBtn = Parts.button(
		root,
		{ Name = "IndexBtn", Style = "Blue", Label = "INDEX", TextSize = 24, Size = UDim2.fromOffset(120, 40) }
	)
	indexBtn.Position = UDim2.fromOffset(672, 418)
	indexBtn.ZIndex = Z + 3
	indexBtn.Activated:Connect(function()
		index.Visible = true
	end)

	-- Selected traits ask before being replaced. Defaults last for this play session.
	local protected = {}
	local filterButtons = {}
	local function resetFilters()
		for _, t in TraitDefs.List do
			protected[t.Id] = t.Rarity == "Mythic" or t.Rarity == "Secret"
		end
	end
	resetFilters()
	local filters = Chrome.panel(root, { Name = "Filters", Position = UDim2.fromOffset(115, 28), Size = UDim2.fromOffset(570, 430), ZIndex = Z + 25, Visible = false })
	Parts.text(filters, { Text = "TRAIT FILTERS", TextSize = 29, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(550, 35), ZIndex = Z + 27 }, 3)
	Parts.text(filters, { Text = "Selected traits ask before rerolling", TextSize = 18, Position = UDim2.fromOffset(10, 45), Size = UDim2.fromOffset(550, 25), ZIndex = Z + 27 }, 2)
	local filterList = make("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 76), Size = UDim2.fromOffset(562, 290), CanvasSize = UDim2.fromOffset(0, math.ceil(#TraitDefs.List / 2) * 50), ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = Z + 27 }, filters)
	Chrome.scrollBar(filterList)
	local ordered = table.clone(TraitDefs.List)
	table.sort(ordered, function(a, b)
		if RANK[a.Rarity] ~= RANK[b.Rarity] then return RANK[a.Rarity] > RANK[b.Rarity] end
		return a.Name < b.Name
	end)
	local function updateFilters()
		for id, btn in filterButtons do
			Parts.setButton(btn, { Style = if protected[id] then "Green" else "Grey" })
			btn:SetAttribute("Protected", protected[id])
		end
	end
	for i, t in ordered do
		local btn = Parts.button(filterList, { Name = "Filter_" .. t.Id, Style = "Grey", Label = t.Name, TextSize = 20, Size = UDim2.fromOffset(252, 44) })
		btn.Position = UDim2.fromOffset(22.5 + ((i - 1) % 2) * 265, math.floor((i - 1) / 2) * 50)
		local icon = traitIcon(btn, UDim2.fromOffset(8, 5), UDim2.fromOffset(34, 34), btn.ZIndex + 3)
		setTraitIcon(icon, t)
		btn.Label.Position = UDim2.fromOffset(43, 4)
		btn.Label.Size = UDim2.new(1, -48, 1, -8)
		btn.Activated:Connect(function() protected[t.Id] = not protected[t.Id]; updateFilters() end)
		filterButtons[t.Id] = btn
	end
	updateFilters()
	local reset = Parts.button(filters, { Name = "Reset", Style = "Red", Label = "RESET", TextSize = 22, Size = UDim2.fromOffset(240, 42) })
	reset.Position = UDim2.fromOffset(24, 378)
	reset.Activated:Connect(function() resetFilters(); updateFilters() end)
	local filterBack = Parts.button(filters, { Name = "Back", Style = "Grey", Label = "CLOSE", TextSize = 22, Size = UDim2.fromOffset(240, 42) })
	filterBack.Position = UDim2.fromOffset(306, 378)
	filterBack.Activated:Connect(function() filters.Visible = false end)
	local filterBtn = Parts.button(root, { Name = "FilterBtn", Style = "Green", Label = "FILTERS", TextSize = 24, Size = UDim2.fromOffset(140, 40) })
	filterBtn.Position = UDim2.fromOffset(8, 418)
	filterBtn.Activated:Connect(function() filters.Visible = true end)

	local confirm = Chrome.panel(root, { Name = "ConfirmReroll", Position = UDim2.fromOffset(160, 130), Size = UDim2.fromOffset(480, 220), ZIndex = Z + 35, Visible = false })
	local confirmText = Parts.text(confirm, { Text = "", TextSize = 24, TextWrapped = true, Position = UDim2.fromOffset(25, 20), Size = UDim2.fromOffset(430, 95), ZIndex = Z + 37 }, 3)
	local cancel = Parts.button(confirm, { Name = "Cancel", Style = "Grey", Label = "CANCEL", TextSize = 22, Size = UDim2.fromOffset(185, 48) })
	cancel.Position = UDim2.fromOffset(35, 145)
	local accept = Parts.button(confirm, { Name = "Confirm", Style = "Red", Label = "REROLL", TextSize = 22, Size = UDim2.fromOffset(185, 48) })
	accept.Position = UDim2.fromOffset(260, 145)
	local pendingId, pendingTrait = nil, nil
	cancel.Activated:Connect(function() confirm.Visible = false; pendingId, pendingTrait = nil, nil end)

	local function dieList()
		local out = {}
		local meta = NetClient.LastMeta
		for _, d in if meta then meta.Dice else {} do
			if type(d) == "table" and Display.Dice[d.Id] then
				table.insert(out, d)
			end
		end
		table.sort(out, function(a, b)
			local ra, rb = RANK[Display.Dice[a.Id].Rarity] or 0, RANK[Display.Dice[b.Id].Rarity] or 0
			if ra ~= rb then
				return ra > rb
			end
			return a.Id < b.Id
		end)
		return out
	end

	local function entryOf(id: string?)
		for _, d in dieList() do
			if d.Id == id then
				return d
			end
		end
		return nil
	end

	local render
	local cells = {} -- die id -> { holder, cell, sig, stroke }
	local buildThread: thread? = nil
	local FIRST, BATCH = 24, 8 -- cells built at once, then cells per Heartbeat frame

	local function cancelBuild()
		if buildThread then
			task.cancel(buildThread)
			buildThread = nil
		end
	end

	-- The Dice menu's selection: a thick white rounded box just outside the cell (Parts.Grid SelRim, same offsets and corner).
	local function styleSelected(c, id)
		local want = id == selected
		if want and not c.stroke then
			local sel = make("Frame", {
				Name = "SelRim",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-9, -9),
				Size = UDim2.fromOffset(CELL + 16, CELL + 16),
				ZIndex = Z + 20, -- over the cell, under the Hit button
			}, c.holder)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, sel)
			make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 5 }, sel)
			c.stroke = sel
		elseif not want and c.stroke then
			c.stroke:Destroy()
			c.stroke = nil
		end
	end

	local function applySelection()
		for id, c in cells do
			styleSelected(c, id)
		end
	end

	-- Builds the die's cell, or reuses it when Level/Trait are unchanged (only moves it if its slot changed).
	local function placeCell(i, d)
		local x = ((i - 1) % COLS) * (CELL + GAP) + 16
		local y = math.floor((i - 1) / COLS) * (CELL + GAP) + 16
		local sig = `{d.Level}|{d.Trait or ""}`
		local c = cells[d.Id]
		if c and c.sig ~= sig then
			c.holder:Destroy()
			c = nil
		end
		if not c then
			local holder = make("Frame", {
				Name = "Die_" .. d.Id,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(CELL, CELL),
				ZIndex = Z + 15,
			}, grid)
			local cell = RewardCell.Build(holder, {
				Kind = "Die",
				Id = d.Id,
				Text = `Lv. {d.Level}`,
				Trait = d.Trait,
			}, 0, 0, CELL, Z + 15, i)
			local hit = make("TextButton", {
				Name = "Hit",
				BackgroundTransparency = 1,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				ZIndex = Z + 21,
			}, holder)
			local id = d.Id
			hit.Activated:Connect(function()
				picker.Visible = false
				selected = id
				applySelection()
				render(true)
			end)
			c = { holder = holder, cell = cell, sig = sig }
			cells[d.Id] = c
		end
		c.holder.Position = UDim2.fromOffset(x, y)
		styleSelected(c, d.Id)
	end

	local function paintGrid(list)
		cancelBuild()
		local present = {}
		for _, d in list do
			present[d.Id] = true
		end
		for id, c in cells do
			if not present[id] then
				c.holder:Destroy()
				cells[id] = nil
			end
		end
		grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / COLS) * (CELL + GAP) + 32)
		for i = 1, math.min(FIRST, #list) do
			placeCell(i, list[i])
		end
		if #list > FIRST then
			buildThread = task.spawn(function()
				local i = FIRST + 1
				while i <= #list do
					RunService.Heartbeat:Wait()
					for j = i, math.min(i + BATCH - 1, #list) do
						placeCell(j, list[j])
					end
					i += BATCH
				end
				buildThread = nil
			end)
		end
	end

	-- detailOnly: skip the grid (a selection change only restyles cells and refreshes the detail pane)
	render = function(detailOnly)
		local list = dieList()
		if selected ~= nil and entryOf(selected) == nil then
			selected = nil
			detailOnly = false
		end
		if not detailOnly then
			paintGrid(list)
		end
		for _, child in pickBox:GetChildren() do
			if child ~= pickHit then child:Destroy() end
		end
		local d = entryOf(selected)
		if d then
			RewardCell.Build(
				pickBox,
				{ Kind = "Die", Id = d.Id, Text = `Lv. {d.Level}`, Label = Display.Dice[d.Id].Name, Trait = d.Trait },
				0,
				0,
				150,
				Z + 2,
				1,
				true
			)
		else
			local empty = Chrome.panel(pickBox, { Name = "Empty", Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 })
			Parts.text(empty, { Text = "+", TextSize = 76, Size = UDim2.fromScale(1, 1), ZIndex = Z + 4 }, 3)
		end
		pickHint.Text = if d then "CLICK TO CHANGE DICE" else "CLICK TO SELECT DICE"
		local active = d and TraitDefs.ById[d.Trait or ""]
		local stored = d and TraitDefs.ById[d.StoredTrait or ""]
		activeLabel.Text = if active then active.Name elseif d then "NO TRAIT" else "PICK A DICE"
		activeLabel.TextColor3 = if active then Parts.RarityColor[active.Rarity] or C(255, 255, 255) else C(190, 190, 200)
		setTraitIcon(activeIcon, active)
		activeCard:FindFirstChildOfClass("UIStroke").Color = if active then Parts.RarityColor[active.Rarity] or Chrome.PanelRim else Chrome.PanelRim
		storedLabel.Text = if stored then "STORED" else "STORED: EMPTY"
		storedName.Text = if stored then stored.Name else ""
		storedName.TextColor3 = if stored then Parts.RarityColor[stored.Rarity] or C(255, 255, 255) else C(190, 190, 200)
		setTraitIcon(storedIcon, stored)
		storedCard:FindFirstChildOfClass("UIStroke").Color = if stored then Parts.RarityColor[stored.Rarity] or Chrome.PanelRim else Chrome.PanelRim
		Parts.setButton(swap, { Enabled = d ~= nil and (active ~= nil or stored ~= nil) and not busy })
		local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
		cost.Text = `{crystals}/{TraitDefs.Cost}`
		cost.TextColor3 = if crystals >= TraitDefs.Cost then Color3.new(1, 1, 1) else Color3.fromRGB(255, 99, 99)
		Parts.setButton(button, {
			Style = if canReroll() then "Green" else "Grey",
			Label = if canReroll() then "REROLL" else "COMING SOON",
			Enabled = canReroll() and d ~= nil and crystals >= TraitDefs.Cost and not busy,
		})
	end

	swap.Activated:Connect(function()
		local d = entryOf(selected)
		if busy or not d or swap:GetAttribute("Enabled") == false then return end
		local id, active, stored = d.Id, d.Trait or "", d.StoredTrait or ""
		busy = true
		render(true)
		task.spawn(function()
			local ok, code = NetClient.Request("TraitSwap", id, active, stored)
			busy = false
			if not ok then toast(REPLY[code or ""] or "Unable to swap traits") end
			render()
		end)
	end)

	local heldInput = nil
	local holdToken = 0
	local autoRunning = false
	local suppressClick = false
	local function stopAuto()
		holdToken += 1
		heldInput = nil
		autoRunning = false
		holdHint.Text = "HOLD TO AUTO-REROLL"
	end
	local function roll(id, expectedTrait)
		if not canReroll() or busy or selected ~= id then return false end
		local d = entryOf(id)
		if not d or (d.Trait or "") ~= expectedTrait then
			toast(REPLY.TraitChanged)
			render()
			return false
		end
		local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
		if crystals < TraitDefs.Cost then return false end
		busy = true
		render()
		local ok, result = NetClient.Request("TraitReroll", id, expectedTrait)
		busy = false
		if ok then
			local t = TraitDefs.ById[result or ""]
			if t and not autoRunning then toast(`{Display.Dice[id].Name}: {t.Name}! {TraitDefs.Describe(t)}`) end
		else
			toast(REPLY[result or ""] or "Something went wrong")
		end
		render()
		return ok, result, crystals
	end
	local function requestRoll()
		if not canReroll() or busy or selected == nil or button:GetAttribute("Enabled") == false then return end
		local d = entryOf(selected)
		if not d then return end
		local traitId = d.Trait or ""
		if protected[traitId] then
			pendingId, pendingTrait = selected, traitId
			local trait = TraitDefs.ById[traitId]
			confirmText.Text = `Reroll {trait.Name} on {Display.Dice[selected].Name}? This replaces the current trait.`
			confirm.Visible = true
		else
			task.spawn(roll, selected, traitId)
		end
	end
	button.Activated:Connect(function()
		if suppressClick then suppressClick = false; return end
		requestRoll()
	end)
	local function isHoldInput(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
	end
	button.InputBegan:Connect(function(input)
		if not isHoldInput(input) or heldInput or not canReroll() or busy or button:GetAttribute("Enabled") == false then return end
		heldInput = input
		suppressClick = false
		holdToken += 1
		local token, id = holdToken, selected
		task.delay(0.5, function()
			if token ~= holdToken or heldInput ~= input or not shell:IsOpen() then return end
			suppressClick = true
			autoRunning = true
			holdHint.Text = "AUTO-REROLLING..."
			while token == holdToken and heldInput == input and shell:IsOpen() and selected == id do
				if picker.Visible or filters.Visible or index.Visible or confirm.Visible then break end
				local d = entryOf(id)
				local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
				if not d or crystals < TraitDefs.Cost then break end
				local trait = d.Trait or ""
				if protected[trait] then
					toast("Auto-reroll stopped at a protected trait.")
					break
				end
				local ok, result, before = roll(id, trait)
				if not ok then break end
				-- Wait for the authoritative Meta update, including when the same trait rolls again.
				local deadline = os.clock() + 5
				local synced = false
				while token == holdToken and os.clock() < deadline do
					local latest = entryOf(id)
					local balance = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
					if latest and latest.Trait == result and balance <= before - TraitDefs.Cost then synced = true; break end
					task.wait(0.1)
				end
				if not synced then break end
				task.wait(0.15) -- stay below the request throttle even when Meta arrives before the reply
			end
			if token == holdToken then stopAuto() end
		end)
	end)
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if heldInput == input then stopAuto() end
	end))
	table.insert(conns, UserInputService.WindowFocusReleased:Connect(stopAuto))
	accept.Activated:Connect(function()
		local id, trait = pendingId, pendingTrait
		confirm.Visible = false
		pendingId, pendingTrait = nil, nil
		if id and trait then task.spawn(roll, id, trait) end
	end)

	local function fit()
		local s = slot.Size
		scale.Scale = math.min(s.X.Offset / W, s.Y.Offset / H)
	end
	fit()
	table.insert(conns, slot:GetPropertyChangedSignal("Size"):Connect(fit))
	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			if shell:IsOpen() then
				render()
			end
		end)
	)
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close() -- a match started
			elseif shell:IsOpen() and canReroll() ~= lastRerollAccess then
				lastRerollAccess = canReroll()
				render(true) -- refreshed server-authoritative feature access
			end
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)
	shell:OnClose(function()
		cancelBuild()
		stopAuto()
		confirm.Visible = false
		pendingId, pendingTrait = nil, nil
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)

	self.Shell, self._conns, self._cancelBuild = shell, conns, cancelBuild
	self._open = function()
		if shell:IsOpen() then
			return
		end
		index.Visible = false
		picker.Visible = false
		filters.Visible = false
		confirm.Visible = false
		lastRerollAccess = canReroll()
		render()
		shell:Open()
		hud:SetBagMode(true, "Trait")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Trait:Open()
	self._open()
end

function Trait:Close()
	self.Shell:Close()
end

function Trait:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Trait:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Trait:Destroy()
	self._cancelBuild()
	for _, c in self._conns do
		c:Disconnect()
	end
	self.Shell:Destroy()
end

return Trait
