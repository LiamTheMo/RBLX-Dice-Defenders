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
local UnlockDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UnlockDefs"))
local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Parent.Bag.Shell)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local RarityCell = require(script.Parent.Parent.RarityCell)
local SharedSprites = require(script.Parent.Parent.SharedSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local TraitCutscene = require(script.Parent.TraitCutscene)
local UiKit = require(script.Parent.Parent.UiKit)
local Feedback = require(script.Parent.Parent.Effects.GameFeedbackAudio)

local make = UiKit.make
local ACTION = "TraitClose"
local Z = 22 -- the shell's Content slot
local W, H = 800, 480 -- design px of the content box, fitted to the slot under one UIScale
local CELL, GAP = 92, 14 -- the dice grid's square cells
local COLS = 8
local REPLY = {
	NoCrystals = "Not enough Trait Crystals!",
	NotOwned = "You don't own that die.",
	WrongPhase = "Finish your match first.",
	ComingSoon = "Trait rerolls are coming soon!",
	Locked = "Get a Trait Crystal to unlock traits",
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
-- Roll click: three variants in turn so auto-reroll does not repeat one sample.
local clickAt = 0
-- Mythic and Secret have a cutscene; Common and Rare stay quiet: auto-reroll would play them many times a second.
local RESULT_SOUND = { Epic = "TraitPop", Legendary = "TraitReveal" }
local function playClick()
	clickAt = clickAt % 3 + 1
	Feedback.Play("TraitClick" .. clickAt, "interfaceVolume")
end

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
		snakeColors = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C(255, 64, 160)),
			ColorSequenceKeypoint.new(0.7, C(255, 165, 30)),
			ColorSequenceKeypoint.new(1, C(255, 206, 60)),
		}),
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
		return state ~= nil
			and state.FeatureAccess ~= nil
			and state.FeatureAccess.TraitReroll == true
			and UnlockDefs.Need(NetClient.LastMeta, "UTraits") == nil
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

	local left = make("Frame", {
		Name = "CurrencyPanel",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 55),
		Size = UDim2.fromOffset(350, 330),
		ZIndex = Z + 1,
	}, root)
	local right = make("Frame", {
		Name = "DicePanel",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(430, 55),
		Size = UDim2.fromOffset(350, 330),
		ZIndex = Z + 1,
	}, root)
	-- The menu's arrow art, between the currency and the die.
	-- It takes the Trait Crystal cell's pink-to-orange (the same animated stripes) and sways a few px left and right.
	local arrow = make("ImageLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Image = SharedSprites.MenuArrowRight.Image,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(366, 171),
		Size = UDim2.fromOffset(68, 58),
		ZIndex = Z + 3,
	}, root)
	RarityCell.animateGradient(make("UIGradient", {}, arrow), C(255, 64, 160), C(255, 206, 60))
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if shell:IsOpen() then
				arrow.Position = UDim2.fromOffset(366 + math.sin(os.clock() * 4) * 5, 171)
			end
		end)
	)
	local _, cost = RewardCell.Build(
		left,
		{ Kind = "TraitCrystal", Text = "", Label = "Trait Crystals" },
		100,
		80,
		150,
		Z + 2,
		1,
		true
	)
	-- The stored slot sits behind the active card, with a dedicated swap control alongside.
	local storedLabel = Parts.text(right, {
		Name = "StoredLabel",
		Text = "STORED: EMPTY",
		TextSize = 16,
		Position = UDim2.fromOffset(85, -48),
		Size = UDim2.fromOffset(190, 22),
		TextColor3 = C(190, 190, 200),
		ZIndex = Z + 4,
	}, 2)
	local storedCard = Chrome.panel(right, {
		Name = "StoredCard",
		Position = UDim2.fromOffset(85, -24),
		Size = UDim2.fromOffset(190, 44),
		BackgroundColor3 = C(16, 16, 20),
		ZIndex = Z + 3,
		Radius = 10,
		Rim = 2,
	})
	local storedIcon = traitIcon(storedCard, UDim2.fromOffset(7, 2), UDim2.fromOffset(28, 28), Z + 5)
	local storedName = Parts.text(storedCard, {
		Name = "StoredTrait",
		Text = "",
		TextSize = 17,
		Position = UDim2.fromOffset(40, 1),
		Size = UDim2.fromOffset(142, 30),
		ZIndex = Z + 5,
	}, 2)
	local activeCard = Chrome.panel(right, {
		Name = "ActiveCard",
		Position = UDim2.fromOffset(85, 26),
		Size = UDim2.fromOffset(190, 44),
		BackgroundColor3 = C(12, 12, 16),
		ZIndex = Z + 5,
		Radius = 10,
		Rim = 2,
	})
	local activeIcon = traitIcon(activeCard, UDim2.fromOffset(8, 6), UDim2.fromOffset(32, 32), Z + 7)
	local activeLabel = Parts.text(activeCard, {
		Name = "ActiveTrait",
		Text = "PICK A DICE",
		TextSize = 19,
		Position = UDim2.fromOffset(42, 5),
		Size = UDim2.fromOffset(140, 34),
		ZIndex = Z + 7,
	}, 2)
	local swap = Parts.button(
		right,
		{ Name = "SwapTraits", Style = "Purple", Label = "", TextSize = 18, Size = UDim2.fromOffset(48, 48) }
	)
	swap.Position = UDim2.fromOffset(283, 24)
	make("ImageLabel", { -- the menu's opposite-arrows art (centred, inside the button)
		BackgroundTransparency = 1,
		Image = SharedSprites.MenuArrowsOpposite.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(30, 30),
		ImageColor3 = C(176, 100, 255), -- the button's own purple
		ZIndex = swap.ZIndex + 3,
	}, swap)
	local pickBox = make("Frame", {
		Name = "Pick",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(100, 80),
		Size = UDim2.fromOffset(150, 150),
		ZIndex = Z + 2,
	}, right)
	local pickHit = make(
		"TextButton",
		{ Name = "SelectDice", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 10 },
		pickBox
	)
	-- Crystal scatter: each roll bursts Trait Crystal icons out from behind the die (they sit under its card), spinning and fading fast.
	-- Lives in `right`, not pickBox, so render() keeps it. A pool, so auto-reroll never allocates.
	local POOL, PER_BURST, SCATTER_TIME = 28, 8, 0.5
	local rng = Random.new()
	local crystalsFx, nextCrystal = {}, 0
	for i = 1, POOL do
		local img = make("ImageLabel", {
			Name = "ScatterCrystal",
			BackgroundTransparency = 1,
			Image = Sprites.TraitCrystal,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Visible = false,
			ZIndex = Z + 2,
			Active = false,
		}, right)
		crystalsFx[i] = { img = img, t0 = -1, angle = 0, dist = 0, size = 0, spin = 0 }
	end
	local function playImbue()
		local now = os.clock()
		for k = 1, PER_BURST do
			nextCrystal = nextCrystal % POOL + 1
			local c = crystalsFx[nextCrystal]
			c.t0, c.angle, c.dist =
				now, (k / PER_BURST) * math.pi * 2 + rng:NextNumber(-0.35, 0.35), rng:NextNumber(85, 150)
			c.size, c.spin = rng:NextNumber(24, 40), rng:NextNumber(-220, 220)
		end
	end
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			local now = os.clock()
			for _, c in crystalsFx do
				local t = (now - c.t0) / SCATTER_TIME
				c.img.Visible = t >= 0 and t < 1
				if c.img.Visible then
					local out = 1 - (1 - t) ^ 2 -- fast out, easing to a stop
					c.img.Position = UDim2.fromOffset(
						pickBox.Position.X.Offset + 75 + math.cos(c.angle) * c.dist * out,
						pickBox.Position.Y.Offset + 75 + math.sin(c.angle) * c.dist * out
					)
					c.img.Size = UDim2.fromOffset(c.size * (0.5 + 0.5 * out), c.size * (0.5 + 0.5 * out))
					c.img.Rotation = c.spin * t
					c.img.ImageTransparency = math.clamp((t - 0.35) / 0.65, 0, 1) -- solid at first, then dissipates
				end
			end
		end)
	)
	local pickHint = Parts.text(right, {
		Text = "PRESS TO SELECT DICE",
		TextSize = 21,
		Position = UDim2.fromOffset(15, 235),
		Size = UDim2.fromOffset(320, 30),
		ZIndex = Z + 3,
	}, 2)
	local button = Parts.button(
		root,
		{ Name = "Reroll", Style = "Green", Label = "REROLL", TextSize = 34, Size = UDim2.fromOffset(270, 64) }
	)
	button.Position = UDim2.fromOffset(265, 405)
	button.ZIndex = Z + 2
	local holdHint = Parts.text(root, {
		Name = "HoldHint",
		Text = "HOLD TO AUTO-REROLL",
		TextSize = 17,
		TextColor3 = C(175, 175, 185),
		Position = UDim2.fromOffset(265, 381),
		Size = UDim2.fromOffset(270, 22),
		ZIndex = Z + 2,
	}, 2)

	-- Die selection is its own window: it replaces this one while open.
	local picker = shell:Sub("TraitPicker", "Select Dice")
	local pbox = picker.Slots.Content
	Parts.text(pbox, {
		Text = "Select the die whose trait you want to reroll",
		TextSize = 22,
		TextColor3 = C(175, 175, 185),
		Size = UDim2.fromOffset(1068, 30),
		ZIndex = Z + 1,
	}, 2)
	local gridW = CELL * COLS + GAP * (COLS - 1) + 30
	local gridFrame = Chrome.panel(
		pbox,
		{ Name = "GridFrame", Position = UDim2.fromOffset(0, 36), Size = UDim2.fromOffset(1068, 546), ZIndex = Z + 14 }
	)
	local grid = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset((1068 - gridW) / 2, 6),
		Size = UDim2.fromOffset(gridW, 534),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 14,
	}, gridFrame)
	Chrome.scrollBar(grid)
	grid:SetAttribute("GuideTarget", "GuideTraitGrid") -- the Guidebook outlines the dice list
	pickHit.Activated:Connect(function()
		picker:Open()
	end)

	-- Index cards group each trait's art, chance and complete effect together.
	local index = shell:Sub("TraitIndex", "Trait Index")
	local indexList = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(1068, 582),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 22,
	}, index.Slots.Content)
	Chrome.scrollBar(indexList)
	local indexTraits = table.clone(TraitDefs.List)
	table.sort(indexTraits, function(a, b)
		local chanceA, chanceB = TraitDefs.Chance(a), TraitDefs.Chance(b)
		if chanceA ~= chanceB then
			return chanceA < chanceB
		end
		return a.Name < b.Name
	end)
	local y = 4
	for _, t in indexTraits do
		local description = table.concat(TraitDefs.DescribeLines(t), "\n")
		local textHeight = TextService:GetTextSize(description, 19, Enum.Font.FredokaOne, Vector2.new(893, 10000)).Y
		local cardH = math.max(100, 51 + textHeight + 12)
		local card = Chrome.panel(indexList, {
			Name = "Trait_" .. t.Id,
			Position = UDim2.fromOffset(10, y),
			Size = UDim2.fromOffset(1040, cardH),
			BackgroundColor3 = C(18, 18, 22),
			ZIndex = Z + 23,
			Rim = 2,
		})
		local stroke = card:FindFirstChildOfClass("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		traitGradient(stroke, t.Rarity)
		local icon = traitIcon(card, UDim2.fromOffset(14, 10), UDim2.fromOffset(64, 64), Z + 25)
		setTraitIcon(icon, t)
		Parts.text(card, {
			Text = formatChance(TraitDefs.Chance(t)),
			TextSize = 20,
			Position = UDim2.fromOffset(4, 75),
			Size = UDim2.fromOffset(84, 24),
			ZIndex = Z + 25,
		}, 2)
		Parts.text(card, {
			Text = t.Name,
			TextSize = 25,
			TextColor3 = Parts.RarityColor[t.Rarity] or Parts.RarityColor.Common,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(100, 8),
			Size = UDim2.fromOffset(420, 32),
			ZIndex = Z + 25,
		}, 3)
		local rarityTag =
			Parts.Pill(card, t.Rarity, string.upper(t.Rarity), { Name = "Rarity", W = 125, H = 26, TextSize = 16 })
		rarityTag.Position = UDim2.fromOffset(889, 10)
		Parts.text(card, {
			Name = "Effect",
			Text = highlightBenefits(description),
			RichText = true,
			TextSize = 19,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(100, 46),
			Size = UDim2.fromOffset(893, textHeight + 4),
			ZIndex = Z + 25,
		}, 2)
		y += cardH + 10
	end
	indexList.CanvasSize = UDim2.fromOffset(0, y + 4)
	local indexBtn = Parts.button(
		root,
		{ Name = "IndexBtn", Style = "Blue", Label = "INDEX", TextSize = 24, Size = UDim2.fromOffset(120, 40) }
	)
	indexBtn.Position = UDim2.fromOffset(672, 418)
	indexBtn.ZIndex = Z + 3
	indexBtn.Activated:Connect(function()
		index:Open()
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
	local filters = shell:Sub("TraitFilters", "Trait Filters")
	local fbox = filters.Slots.Content
	Parts.text(fbox, {
		Text = "Selected traits stop the auto-reroll, ask before rerolling and play their animation",
		TextSize = 22,
		TextColor3 = C(175, 175, 185),
		Size = UDim2.fromOffset(1068, 30),
		ZIndex = Z + 27,
	}, 2)
	local filterList = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.fromOffset(1068, 470),
		CanvasSize = UDim2.fromOffset(0, math.ceil(#TraitDefs.List / 3) * 62),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 27,
	}, fbox)
	Chrome.scrollBar(filterList)
	local ordered = table.clone(TraitDefs.List)
	table.sort(ordered, function(a, b)
		if RANK[a.Rarity] ~= RANK[b.Rarity] then
			return RANK[a.Rarity] > RANK[b.Rarity]
		end
		return a.Name < b.Name
	end)
	local function updateFilters()
		for id, btn in filterButtons do
			Parts.setButton(btn, { Style = if protected[id] then "Green" else "Grey" })
			btn:SetAttribute("Protected", protected[id])
		end
	end
	for i, t in ordered do
		local btn = Parts.button(filterList, {
			Name = "Filter_" .. t.Id,
			Style = "Grey",
			Label = t.Name,
			TextSize = 22,
			Size = UDim2.fromOffset(340, 52),
		})
		btn.Position = UDim2.fromOffset(12 + ((i - 1) % 3) * 352, math.floor((i - 1) / 3) * 62)
		local icon = traitIcon(btn, UDim2.fromOffset(10, 7), UDim2.fromOffset(38, 38), btn.ZIndex + 3)
		setTraitIcon(icon, t)
		btn.Label.Position = UDim2.fromOffset(43, 4)
		btn.Label.Size = UDim2.new(1, -48, 1, -8)
		btn.Activated:Connect(function()
			protected[t.Id] = not protected[t.Id]
			updateFilters()
		end)
		filterButtons[t.Id] = btn
	end
	updateFilters()
	local reset = Parts.button(
		fbox,
		{ Name = "Reset", Style = "Red", Label = "RESET", TextSize = 24, Size = UDim2.fromOffset(280, 56) }
	)
	reset.Position = UDim2.fromOffset(394, 522)
	reset.Activated:Connect(function()
		resetFilters()
		updateFilters()
	end)
	local filterBtn = Parts.button(
		root,
		{ Name = "FilterBtn", Style = "Green", Label = "FILTERS", TextSize = 24, Size = UDim2.fromOffset(140, 40) }
	)
	filterBtn.Position = UDim2.fromOffset(8, 418)
	filterBtn.Activated:Connect(function()
		filters:Open()
	end)

	local confirm = Chrome.panel(root, {
		Name = "ConfirmReroll",
		Position = UDim2.fromOffset(160, 130),
		Size = UDim2.fromOffset(480, 220),
		ZIndex = Z + 35,
		Visible = false,
	})
	local confirmText = Parts.text(confirm, {
		Text = "",
		TextSize = 24,
		TextWrapped = true,
		Position = UDim2.fromOffset(25, 20),
		Size = UDim2.fromOffset(430, 95),
		ZIndex = Z + 37,
	}, 3)
	local cancel = Parts.button(
		confirm,
		{ Name = "Cancel", Style = "Grey", Label = "CANCEL", TextSize = 22, Size = UDim2.fromOffset(185, 48) }
	)
	cancel.Position = UDim2.fromOffset(35, 145)
	local accept = Parts.button(
		confirm,
		{ Name = "Confirm", Style = "Red", Label = "REROLL", TextSize = 22, Size = UDim2.fromOffset(185, 48) }
	)
	accept.Position = UDim2.fromOffset(260, 145)
	local pendingId, pendingTrait = nil, nil
	cancel.Activated:Connect(function()
		confirm.Visible = false
		pendingId, pendingTrait = nil, nil
	end)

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
				Label = Display.Dice[d.Id].Name, -- the die's name, not the generic "Dice"
				Trait = d.Trait,
			}, 0, 0, CELL, Z + 15, i)
			local name = cell:FindFirstChild("RewardName")
			if name then
			end
			local hit = make("TextButton", {
				Name = "Hit",
				BackgroundTransparency = 1,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				ZIndex = Z + 21,
			}, holder)
			local id = d.Id
			hit.Activated:Connect(function()
				picker:Close()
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

	local function showActive(active, empty)
		local colour = active and Parts.RarityColor[active.Rarity]
		activeLabel.Text = if active then active.Name else empty
		activeLabel.TextColor3 = if active then colour or C(255, 255, 255) else C(190, 190, 200)
		setTraitIcon(activeIcon, active)
		activeCard:FindFirstChildOfClass("UIStroke").Color = colour or Chrome.PanelRim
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
			if child ~= pickHit then
				child:Destroy()
			end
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
		pickHint.Text = if d then "PRESS TO CHANGE DICE" else "PRESS TO SELECT DICE"
		local active = d and TraitDefs.ById[d.Trait or ""]
		local stored = d and TraitDefs.ById[d.StoredTrait or ""]
		showActive(active, if d then "NO TRAIT" else "PICK A DICE")
		storedLabel.Text = if stored then "STORED" else "STORED: EMPTY"
		storedName.Text = if stored then stored.Name else ""
		storedName.TextColor3 = if stored
			then Parts.RarityColor[stored.Rarity] or C(255, 255, 255)
			else C(190, 190, 200)
		setTraitIcon(storedIcon, stored)
		storedCard:FindFirstChildOfClass("UIStroke").Color = if stored
			then Parts.RarityColor[stored.Rarity] or Chrome.PanelRim
			else Chrome.PanelRim
		Parts.setButton(swap, { Enabled = d ~= nil and (active ~= nil or stored ~= nil) and not busy })
		local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
		cost.Text = `{crystals}/{TraitDefs.Cost}`
		cost.TextColor3 = if crystals >= TraitDefs.Cost then Color3.new(1, 1, 1) else Color3.fromRGB(255, 99, 99)
		Parts.setButton(button, {
			Style = if canReroll() then "Green" else "Grey",
			Label = if canReroll() then "REROLL" else UnlockDefs.Need(NetClient.LastMeta, "UTraits") or "COMING SOON",
			Enabled = canReroll() and d ~= nil and crystals >= TraitDefs.Cost and not busy,
		})
	end

	swap.Activated:Connect(function()
		local d = entryOf(selected)
		if busy or not d or swap:GetAttribute("Enabled") == false then
			return
		end
		local id, active, stored = d.Id, d.Trait or "", d.StoredTrait or ""
		busy = true
		render(true)
		task.spawn(function()
			local ok, code = NetClient.Request("TraitSwap", id, active, stored)
			busy = false
			if not ok then
				toast(REPLY[code or ""] or "Unable to swap traits")
			end
			render()
		end)
	end)

	local heldInput = nil
	local holdToken = 0
	local suppressClick = false
	local function stopAuto()
		holdToken += 1
		heldInput = nil
		holdHint.Text = "HOLD TO AUTO-REROLL"
	end
	-- `stops` "" is one roll; auto-reroll names the protected traits and the server rolls a few at once (Rules/Traits.RerollMany).
	-- Returns ok, the trait now on the die, and the crystals that must be left.
	local function roll(id, expectedTrait, stops)
		if not canReroll() or busy or selected ~= id then
			return false
		end
		local d = entryOf(id)
		if not d or (d.Trait or "") ~= expectedTrait then
			toast(REPLY.TraitChanged)
			render()
			return false
		end
		local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
		if crystals < TraitDefs.Cost then
			return false
		end
		busy = true
		playImbue()
		playClick() -- only here, once the roll is validated: no click for a confirm dialog or a hold that has not started rolling
		render()
		local ok, result = NetClient.Request("TraitReroll", id, expectedTrait, stops)
		if ok then
			local rolled = string.split(result or "", ",")
			for _, traitId in rolled do
				local trait = TraitDefs.ById[traitId]
				local sound = trait and RESULT_SOUND[trait.Rarity]
				if sound then
					Feedback.Play(sound, "interfaceVolume")
				end
				if stops ~= "" then
					showActive(trait, "NO TRAIT") -- one frame each: a fast reel that ends on the real trait
					task.wait()
				end
			end
			result = rolled[#rolled]
			crystals -= #rolled * TraitDefs.Cost
			if protected[result] then -- Mythic and Secret have a cutscene; the menu stays busy until it ends
				TraitCutscene.Play(TraitDefs.ById[result])
			end
		end
		busy = false
		if not ok then
			toast(REPLY[result or ""] or "Something went wrong")
		end
		render()
		return ok, result, crystals
	end
	local function requestRoll()
		if not canReroll() or busy or selected == nil or button:GetAttribute("Enabled") == false then
			return
		end
		local d = entryOf(selected)
		if not d then
			return
		end
		local traitId = d.Trait or ""
		if protected[traitId] then
			pendingId, pendingTrait = selected, traitId
			local trait = TraitDefs.ById[traitId]
			confirmText.Text = `Reroll {trait.Name} on {Display.Dice[selected].Name}? This replaces the current trait.`
			confirm.Visible = true
		else
			task.spawn(roll, selected, traitId, "")
		end
	end
	button.Activated:Connect(function()
		if suppressClick then
			suppressClick = false
			return
		end
		requestRoll()
	end)
	local function isHoldInput(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
	end
	button.InputBegan:Connect(function(input)
		if
			not isHoldInput(input)
			or heldInput
			or not canReroll()
			or busy
			or button:GetAttribute("Enabled") == false
		then
			return
		end
		heldInput = input
		suppressClick = false
		holdToken += 1
		local token, id = holdToken, selected
		task.delay(0.5, function()
			if token ~= holdToken or heldInput ~= input or not shell:IsOpen() then
				return
			end
			suppressClick = true
			holdHint.Text = "AUTO-REROLLING..."
			local stops = "," -- the filter window ends the hold, so this cannot change under it
			for traitId, on in protected do
				if on then
					stops ..= traitId .. ","
				end
			end
			while token == holdToken and heldInput == input and shell:IsOpen() and selected == id do
				if picker:IsOpen() or filters:IsOpen() or index:IsOpen() or confirm.Visible then
					break
				end
				local d = entryOf(id)
				local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
				if not d or crystals < TraitDefs.Cost then
					break
				end
				local trait = d.Trait or ""
				if protected[trait] then
					toast("Auto-reroll stopped at a protected trait.")
					break
				end
				local sentAt = os.clock()
				local ok, result, after = roll(id, trait, stops)
				if not ok then
					break
				end
				-- Wait for the authoritative Meta update, including when the same trait rolls again.
				local deadline = os.clock() + 5
				local synced = false
				while token == holdToken and os.clock() < deadline do
					local latest = entryOf(id)
					local balance = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
					if latest and latest.Trait == result and balance <= after then
						synced = true
						break
					end
					task.wait() -- every frame: the next roll goes out as soon as Meta confirms this one
				end
				if not synced then
					break
				end
				task.wait(0.12 - (os.clock() - sentAt)) -- just over NetClient's 0.1 s between requests, for a very low ping
			end
			if token == holdToken then
				stopAuto()
			end
		end)
	end)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(input)
			if heldInput == input then
				stopAuto()
			end
		end)
	)
	table.insert(conns, UserInputService.WindowFocusReleased:Connect(stopAuto))
	accept.Activated:Connect(function()
		local id, trait = pendingId, pendingTrait
		confirm.Visible = false
		pendingId, pendingTrait = nil, nil
		if id and trait then
			task.spawn(roll, id, trait, "")
		end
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
