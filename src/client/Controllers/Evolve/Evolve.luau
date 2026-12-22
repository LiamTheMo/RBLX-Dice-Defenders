-- Evolve menu (the Evolver NPC's prompt / ring opens it): ONE screen. Left the selected die (art, name, rarity, star track, a
-- "Change Die" button that opens the owned-die picker), the Trait Reroll arrow, right what it becomes (the next star, or "???" with no die,
-- "Fully Evolved" at the top). Bottom bar: Requirements (one square cell per material, have/need, red when short), What's New (the
-- EVO row's lines) and the one EVOLVE button. The picker is the old grid of owned Legendary / Mythic / Secret dice (state chips, ready
-- first); a pick returns to the main screen. The window X closes the menu; no cancel button.
-- Evolve.new(parent, { hud = LobbyHud, toast = (string) -> (), fly = ((groups) -> ())? }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Reads NetClient.LastMeta / LastCatalog; the server decides everything (EvolveDie), the new stage and materials come back through Meta.
-- While Balance.Evolution.Enabled is false the whole menu works and the button says "COMING SOON".

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Shell = require(script.Parent.Parent.Bag.Shell)
local NetClient = require(script.Parent.Parent.NetClient)
local RarityCell = require(script.Parent.Parent.RarityCell)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shared = require(script.Parent.Parent.SharedSprites)
local UiKit = require(script.Parent.Parent.UiKit)
local EvolveLogic = require(script.Parent.EvolveLogic)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))

local make = UiKit.make
local ACTION = "EvolveClose"
local W, H = 1060, 580 -- the window (same as Guide); the content slot is the window minus the 44 / 84 px frame
local CW, CH = W - 44, H - 84
local CELL, GAP, COLS, TRACK = 132, 16, 6, 28 -- the picker: square die cells, the star track under each
local HERO = 150 -- the big die cell on each card
local REQ = 100 -- every requirement cell is this one square size
local CARD_W, CARD_H, BAR_Y = 400, 326, 334
local GOLD = Color3.fromRGB(255, 200, 40)
local RED = Color3.fromRGB(255, 96, 96)
local GREEN = Color3.fromRGB(120, 230, 110)
local SOFT = Color3.fromRGB(190, 190, 196)
local ROW = Color3.fromRGB(36, 35, 38)
local CHIPS = { -- the picker's state chips, in sort order
	{ Key = "Ready", Color = Color3.fromRGB(60, 190, 80) },
	{ Key = "NeedMaterials", Color = Color3.fromRGB(70, 110, 220) },
	{ Key = "NeedLevel", Color = Color3.fromRGB(200, 140, 30) },
	{ Key = "Maxed", Color = Color3.fromRGB(150, 70, 255) },
}
local BUTTON = { -- the Evolve button's label per state (the server decides; this only says why it is off)
	Ready = "\u{2605} EVOLVE",
	NeedMaterials = "NEED MATERIALS",
	NeedLevel = "NEED LEVEL",
	ComingSoon = "COMING SOON",
	Maxed = "MAXED",
}

-- "\u{2605}\u{2605}" as rich text: earned stars gold, the rest grey.
local function starText(flags: { boolean }): string
	local parts = {}
	for i, on in flags do
		parts[i] = ('<font color="%s">\u{2605}</font>'):format(if on then "#FFC828" else "#5F5F69")
	end
	return table.concat(parts, " ")
end

-- The chip's icon on a coloured disc: tick, the missing material, padlock, gold star.
local function chipIcon(parent: GuiObject, key: string, matId: string?, z: number, size: number)
	if key == "Maxed" then
		Parts.text(parent, {
			Name = "Icon",
			Text = "\u{2605}",
			TextSize = math.floor(size * 0.8),
			TextColor3 = GOLD,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
		}, 2)
		return
	end
	local art = if key == "Ready"
		then Shared.Tick
		elseif key == "NeedLevel" then Shared.Padlock
		else RewardCell.Art({ Kind = "Item", Id = matId })
	local img = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.68, 0.68),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = z,
	}, parent)
	Parts.image(img, art)
end

local Evolve = {}
Evolve.__index = Evolve

function Evolve.new(parent, deps)
	local self = setmetatable({}, Evolve)
	local hud, toast, fly = deps.hud, deps.toast, deps.fly
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Evolve",
		free = true,
		window = { W = W, H = H },
		banner = { text = "EVOLVE" },
	})
	local slot = shell.Slots.Content
	local conns = {}
	local root = make("Frame", {
		Name = "Evolve",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CW, CH),
		ZIndex = 22,
	}, slot)
	make("UIScale", {}, root)
	local soon = false -- the server answered ComingSoon: the button says so even if the catalogue said otherwise
	local selected: string? = nil
	local pickerOpen = false
	local rowsNow = {} -- the picker's rows (EvolveLogic.list) of the last refresh

	-- data -> EvolveLogic inputs
	local function inputs()
		local meta, catalog = NetClient.LastMeta, NetClient.LastCatalog
		local DL = catalog and catalog.DieLevel
		local items = {}
		for _, it in meta and meta.Items or {} do
			items[it.Id] = it.Quantity
		end
		items.Gold = meta and meta.Gold -- the recipe's Gold line reads the wallet
		local entries = {}
		for _, die in meta and meta.Dice or {} do
			local info = Display.Dice[die.Id]
			if info then
				local cap = if type(DL) == "table"
					then (if type(DL.MaxBy) == "table" and DL.MaxBy[info.Rarity] then DL.MaxBy[info.Rarity] else DL.Max)
					else nil
				table.insert(entries, {
					Id = die.Id,
					Name = info.Name,
					Rarity = info.Rarity,
					Level = die.Level,
					LevelMax = cap,
					Evo = die.Evo,
				})
			end
		end
		return entries, { Items = items, Evolution = catalog and catalog.Evolution, Soon = soon }
	end
	local function materialNames()
		local names, rarities = {}, {}
		for _, c in NetClient.LastCatalog and NetClient.LastCatalog.Items or {} do
			if c.Kind == "Material" then
				names[c.Id] = c.Name
				rarities[c.Id] = c.Rarity
			end
		end
		return names, rarities
	end
	local function stateFor(id: string)
		local entries, common = inputs()
		for _, e in entries do
			if e.Id == id then
				return EvolveLogic.state({
					Id = e.Id,
					Rarity = e.Rarity,
					Level = e.Level,
					LevelMax = e.LevelMax or common.LevelMax,
					Evo = e.Evo,
					Items = common.Items,
					Evolution = common.Evolution,
					Soon = common.Soon,
				})
			end
		end
		return nil
	end

	-- real px -> design px under the menu's actual scale: a 44 real px touch floor
	local function touchH(lo: number, hi: number): number
		local k = root.AbsoluteSize.X / CW
		return if k > 0.01 then math.clamp(math.ceil(44 / k), lo, hi) else lo
	end

	----------------------------------------------------------------------------------------------- main screen
	local main =
		make("Frame", { Name = "Main", BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, CH), ZIndex = 23 }, root)

	local function card(x: number, name: string)
		local f = Chrome.panel(
			main,
			{ Name = name, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(CARD_W, CARD_H), ZIndex = 23 }
		)
		local c = { Frame = f }
		c.Name = Parts.text(f, {
			Name = "DieName",
			TextSize = 32,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.fromOffset(CARD_W - 24, 38),
			ZIndex = 26,
		}, 2)
		c.Tag = make("Frame", {
			Name = "Tag",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 48),
			Size = UDim2.fromOffset(CARD_W, 26),
			ZIndex = 26,
		}, f)
		c.Sub = Parts.text(f, {
			Name = "Sub",
			TextSize = 20,
			TextColor3 = SOFT,
			Position = UDim2.fromOffset(12, 48),
			Size = UDim2.fromOffset(CARD_W - 24, 26),
			Visible = false,
			ZIndex = 26,
		}, 2)
		c.Art = make("Frame", {
			Name = "Art",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset((CARD_W - HERO) / 2, 80),
			Size = UDim2.fromOffset(HERO, HERO),
			ZIndex = 26,
		}, f)
		c.Stars = Parts.text(f, {
			Name = "Stars",
			RichText = true,
			TextSize = 28,
			Position = UDim2.fromOffset(0, 236),
			Size = UDim2.fromOffset(CARD_W, 30),
			ZIndex = 26,
		}, 2)
		c.Stars.TextTruncate = Enum.TextTruncate.None
		return c
	end
	local left = card(48, "Current")
	local right = card(CW - 48 - CARD_W, "Evolved")
	-- The Trait Reroll menu's arrow: same art, pink-to-orange stripes and sway (grey and plain with nothing to evolve).
	local arrow = make("ImageLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Image = Shared.MenuArrowRight.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CW / 2, CARD_H / 2),
		Size = UDim2.fromOffset(86, 74),
		ZIndex = 26,
	}, main)
	local arrowFill = make("UIGradient", {}, arrow)
	RarityCell.animateGradient(arrowFill, Color3.fromRGB(255, 64, 160), Color3.fromRGB(255, 206, 60))
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if shell:IsOpen() then
				arrow.Position = UDim2.fromOffset(CW / 2 + math.sin(os.clock() * 4) * 5, CARD_H / 2)
			end
		end)
	)

	-- left card: the whole card opens the picker (a big touch target); the Change Die button says so
	local pickHit = make("TextButton", {
		Name = "Pick",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(CARD_W, 264), -- above the Change Die button, which takes its own taps
		ZIndex = 40,
	}, left.Frame)
	local changeBtn = Parts.button(left.Frame, {
		Name = "ChangeDie",
		Style = "Grey",
		Label = "Change Die",
		TextSize = 24,
		Size = UDim2.fromOffset(190, 48),
	})
	changeBtn.AnchorPoint = Vector2.new(0.5, 0)
	changeBtn.Position = UDim2.fromOffset(CARD_W / 2, 270)
	right.Stage = Parts.text(right.Frame, {
		Name = "StageLabel",
		TextSize = 24,
		TextColor3 = GOLD,
		Position = UDim2.fromOffset(12, 270),
		Size = UDim2.fromOffset(CARD_W - 24, 48),
		ZIndex = 26,
	}, 2)

	-- bottom bar
	local bar = Chrome.strip(
		main,
		{ Name = "Bar", Position = UDim2.fromOffset(0, BAR_Y), Size = UDim2.fromOffset(CW, CH - BAR_Y), ZIndex = 23 }
	)
	local BAR_H = CH - BAR_Y
	local reqTitle = Parts.text(bar, {
		Name = "ReqTitle",
		Text = "Requirements",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 6),
		Size = UDim2.fromOffset(Parts.measure("Requirements", 22) + 4, 28),
		ZIndex = 26,
	}, 2)
	local missingLabel = Parts.text(bar, {
		Name = "Missing",
		TextSize = 18,
		TextColor3 = RED,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20 + reqTitle.Size.X.Offset + 10, 6),
		Size = UDim2.fromOffset(150, 28),
		Visible = false,
		ZIndex = 26,
	}, 2)
	-- the strip scrolls sideways (up to 7 cells); a fade on the right edge says there is more
	local REQ_X, REQ_W, REQ_STEP = 6, 466, REQ + 10
	local reqBox = make("ScrollingFrame", {
		Name = "Cells",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(REQ_X, 22),
		Size = UDim2.fromOffset(REQ_W, REQ + 24),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ZIndex = 25,
	}, bar)
	local reqFade = make("Frame", {
		Name = "CellsFade",
		BackgroundColor3 = Color3.fromRGB(30, 29, 32),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(REQ_X + REQ_W, 22),
		Size = UDim2.fromOffset(34, REQ + 24),
		Visible = false,
		ZIndex = 45,
	}, bar)
	make("UIGradient", { Transparency = NumberSequence.new(1, 0) }, reqFade)
	local function updateFade()
		reqFade.Visible = reqBox.CanvasPosition.X < reqBox.AbsoluteCanvasSize.X - reqBox.AbsoluteSize.X - 2
	end
	reqBox:GetPropertyChangedSignal("CanvasPosition"):Connect(updateFade)
	reqBox:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(updateFade)
	local reqNote = Parts.text(bar, {
		Name = "ReqNote",
		TextSize = 14,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 22 + REQ + 22),
		Size = UDim2.fromOffset(REQ_W - 14, 16),
		ZIndex = 26,
	}, 1)
	reqNote.TextTruncate = Enum.TextTruncate.None
	Chrome.divider(bar, { Position = UDim2.fromOffset(480, 14), Size = UDim2.fromOffset(2, BAR_H - 28), ZIndex = 25 })
	Parts.text(bar, {
		Name = "NewsTitle",
		Text = "What's New",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(496, 6),
		Size = UDim2.fromOffset(250, 28),
		ZIndex = 26,
	}, 2)
	local NEWS_W, NEWS_H = 256, BAR_H - 52
	local news = make("ScrollingFrame", {
		Name = "News",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(496, 40),
		Size = UDim2.fromOffset(NEWS_W, NEWS_H),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 25,
	}, bar)
	Chrome.scrollBar(news, 5)
	Chrome.divider(bar, { Position = UDim2.fromOffset(768, 14), Size = UDim2.fromOffset(2, BAR_H - 28), ZIndex = 25 })
	local BTN_W, BTN_H = 220, 104
	local evolveBtn = Parts.button(bar, {
		Name = "Evolve",
		Style = "Green",
		Label = BUTTON.Ready,
		TextSize = 34,
		Size = UDim2.fromOffset(BTN_W, BTN_H),
	})
	evolveBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	evolveBtn.Position = UDim2.fromOffset(769 + (CW - 769) / 2, BAR_H / 2)
	evolveBtn:SetAttribute("GuideTarget", "GuideEvolve")

	-- One die cell in a card's art slot (rebuilt): the shared reward-cell look, `evolved` adds the gold preview rim and star badge.
	local function dieCell(c, id: string, evolved: boolean)
		c.Art:ClearAllChildren()
		RewardCell.Build(c.Art, { Kind = "Die", Id = id, Text = "", Label = "" }, 0, 0, HERO, 27, 1)
		if evolved then
			local rim = make("Frame", {
				Name = "Glow",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-6, -6),
				Size = UDim2.fromOffset(HERO + 12, HERO + 12),
				ZIndex = 33,
			}, c.Art)
			make("UICorner", { CornerRadius = UDim.new(0, 18) }, rim)
			make("UIStroke", { Color = GOLD, Thickness = 4 }, rim)
			Parts.text(c.Art, {
				Name = "Badge",
				Text = "\u{2605}",
				TextSize = 38,
				TextColor3 = GOLD,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromOffset(HERO + 6, -8),
				Size = UDim2.fromOffset(40, 40),
				ZIndex = 34,
			}, 3)
		end
	end
	-- A blank dark cell with a big glyph ("+" to choose, "?" for the unknown).
	local function blankCell(c, glyph: string)
		c.Art:ClearAllChildren()
		local f = Chrome.panel(c.Art, { Name = "Blank", Size = UDim2.fromOffset(HERO, HERO), ZIndex = 27, Radius = 14 })
		Parts.text(f, {
			Text = glyph,
			TextSize = 110,
			TextColor3 = Color3.fromRGB(120, 120, 132),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 28,
		}, 3)
	end
	local function setTag(c, rarity: string?)
		c.Tag:ClearAllChildren()
		if rarity == nil then
			return
		end
		local pill = Parts.Pill(c.Tag, rarity, string.upper(rarity), { TextSize = 18, H = 26 })
		pill.AnchorPoint = Vector2.new(0.5, 0)
		pill.Position = UDim2.fromOffset(CARD_W / 2, 0)
	end

	local function renderCards(row, st)
		local maxed = st ~= nil and st.State == "Maxed"
		-- left: the selected die, or the "Select a Die" card
		if row and st then
			left.Name.Text, left.Name.Visible = row.Name, true
			left.Sub.Visible = false
			setTag(left, row.Rarity)
			dieCell(left, row.Id, false)
			left.Stars.Text, left.Stars.Visible = starText(EvolveLogic.stars(st.Stage, st.Max)), true
		else
			left.Name.Text, left.Name.Visible = "Select a Die", true
			setTag(left, nil)
			left.Sub.Text = if #rowsNow == 0 then "Own a Legendary die to evolve it" else "Click to choose a die"
			left.Sub.Visible = true
			blankCell(left, "+")
			left.Stars.Visible = false
		end
		-- right: what it becomes
		arrowFill.Enabled = row ~= nil and st ~= nil and not maxed
		arrow.ImageColor3 = if arrowFill.Enabled then Color3.new(1, 1, 1) else Color3.fromRGB(96, 96, 108)
		if row and st then
			right.Name.Text = row.Name
			setTag(right, row.Rarity)
			right.Sub.Visible = false
			dieCell(right, row.Id, not maxed)
			right.Stars.Text, right.Stars.Visible = starText(EvolveLogic.stars(st.Stage, st.Max, not maxed)), true
			if maxed then
				right.Stage.Text, right.Stage.TextColor3 = "Fully Evolved", GOLD
			else
				right.Stage.Text, right.Stage.TextColor3 = ("Evolution %d of %d"):format(st.Next, st.Max), GREEN
			end
		else
			right.Name.Text = "???"
			setTag(right, nil)
			right.Sub.Visible = false
			blankCell(right, "?")
			right.Stars.Visible = false
			right.Stage.Text, right.Stage.TextColor3 = "???", SOFT
		end
	end

	local function renderBar(row, st)
		-- requirements
		reqBox:ClearAllChildren()
		local maxed = st ~= nil and st.State == "Maxed"
		local names, rarities = materialNames()
		local reqs = EvolveLogic.requirements(st, names)
		local missing = 0
		for i, r in reqs do
			local gold = r.Id == "Gold"
			missing += if gold then 0 else r.Missing -- the count is materials; a short Gold cell just shows red
			local holder = make("Frame", {
				Name = "Req" .. i,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(14 + (i - 1) * REQ_STEP, 12),
				Size = UDim2.fromOffset(REQ, REQ),
				ZIndex = 26,
			}, reqBox)
			local _, amt = RewardCell.Build(
				holder,
				{
					Kind = if gold then "Coin" else "Item",
					Id = r.Id,
					Rarity = rarities[r.Id],
					Text = if gold then ("%dK"):format(r.Need // 1000) else ("%d/%d"):format(r.Have, r.Need),
					Label = if gold then "Gold" else r.Name,
				},
				0,
				0,
				REQ,
				26,
				i
			)
			amt.TextColor3 = if r.Enough then GREEN else RED
			local hit = make("TextButton", {
				Name = "Hit",
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 40,
			}, holder)
			hit.Activated:Connect(function()
				toast(("%s: %d of %d"):format(r.Name or r.Id, r.Have, r.Need))
			end)
		end
		reqBox.CanvasSize = UDim2.fromOffset(28 + #reqs * REQ_STEP, 0)
		reqBox.CanvasPosition = Vector2.zero
		updateFade()
		missingLabel.Visible = missing > 0
		missingLabel.Text = ("%d missing"):format(missing)
		reqNote.Text = if #reqs > 0
			then "Relics drop from Ranger levels; ores, cores and hearts from Challenges"
			elseif maxed then "Fully evolved"
			elseif row then "Nothing to pay yet"
			else "Select a die"

		-- what's new
		news:ClearAllChildren()
		local lines
		if row and st and st.Next then
			lines = EvolveLogic.whatsNew(row.Id, st.Next)
			if #lines == 0 then
				lines = { ("Evolution %d"):format(st.Next) }
			end
		elseif maxed then
			lines = { "Fully evolved" }
		else
			lines = { "Select a die to see what it gains" }
		end
		local y = 0
		for i, text in lines do
			local textW = NEWS_W - 14 - 34 - 14
			local label = Parts.text(news, {
				Name = "Line" .. i,
				Text = text,
				TextSize = 16,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(40, y),
				Size = UDim2.fromOffset(textW, 20),
				ZIndex = 27,
			}, 1)
			label.TextTruncate = Enum.TextTruncate.None
			local h = math.ceil(TextService:GetTextSize(text, 16, label.Font, Vector2.new(textW, 1e5)).Y) + 12
			label.Size = UDim2.fromOffset(textW, h)
			local chip = make("Frame", {
				Name = "Chip" .. i,
				BackgroundColor3 = ROW,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.fromOffset(NEWS_W - 14, h),
				ZIndex = 26,
			}, news)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, chip)
			make("UIStroke", { Color = Chrome.PanelRim, Thickness = 2 }, chip)
			Parts.text(chip, {
				Name = "Star",
				Text = if row and st and st.Next then "\u{2605}" else "",
				TextSize = 22,
				TextColor3 = GOLD,
				Position = UDim2.fromOffset(6, 0),
				Size = UDim2.fromOffset(28, h),
				ZIndex = 27,
			}, 2)
			y += h + 6
		end
		news.CanvasSize = UDim2.fromOffset(0, y)
		news.CanvasPosition = Vector2.zero

		-- the button
		local state = if st then st.State else "NotEligible"
		local ready = state == "Ready"
		Parts.setButton(evolveBtn, {
			Label = BUTTON[state] or BUTTON.Ready,
			Style = if ready then "Green" else "Grey",
			Enabled = ready,
		})
		evolveBtn:SetAttribute("GuideReady", ready)
	end

	----------------------------------------------------------------------------------------------- picker
	local picker = make(
		"Frame",
		{ Name = "Picker", BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, CH), Visible = false, ZIndex = 23 },
		root
	)
	local backBtn = Parts.button(picker, { -- as the Trait reroll's Select Dice: a red BACK centred under the list
		Name = "Back",
		Style = "Red",
		Label = "BACK",
		TextSize = 24,
		Size = UDim2.fromOffset(150, 48),
	})
	Parts.text(picker, {
		Name = "Hint",
		Text = "Tap the die you want to evolve",
		TextSize = 20,
		TextColor3 = Color3.fromRGB(175, 175, 185),
		Position = UDim2.fromOffset(20, 4),
		Size = UDim2.fromOffset(CW - 40, 26),
		ZIndex = 23,
	}, 2)
	local frame = Chrome.panel(picker, { Name = "GridFrame", ZIndex = 23 })
	local gridW = CELL * COLS + GAP * (COLS - 1)
	local grid = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(math.floor((CW - 40 - gridW - 16) / 2), 6),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 24,
	}, frame)
	Chrome.scrollBar(grid)
	local empty = make(
		"Frame",
		{ Name = "Empty", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 24 },
		frame
	)
	Parts.text(empty, {
		Name = "Star",
		Text = "\u{2605}",
		TextSize = 110,
		TextColor3 = GOLD,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset((CW - 40) / 2, 40),
		Size = UDim2.fromOffset(160, 130),
		ZIndex = 25,
	}, 3)
	Parts.text(empty, {
		Name = "Hint",
		Text = "Legendary and higher dice evolve here",
		TextSize = 28,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset((CW - 40) / 2, 190),
		Size = UDim2.fromOffset(CW - 80, 80),
		ZIndex = 25,
	}, 2)

	local refresh

	-- Touch-size rows: the Change Die / Back buttons keep 44 real px under the menu's actual scale, the picker's grid takes the rest.
	local function fit()
		local bh = touchH(44, 52)
		changeBtn.Size = UDim2.fromOffset(190, bh)
		Parts.setButton(changeBtn, {})
		local ph = touchH(48, 76)
		backBtn.Size = UDim2.fromOffset(150, ph)
		backBtn.Position = UDim2.fromOffset((CW - 150) / 2, CH - ph - 2)
		Parts.setButton(backBtn, {})
		local top = 34
		frame.Position, frame.Size = UDim2.fromOffset(20, top), UDim2.fromOffset(CW - 40, CH - top - ph - 12)
		grid.Size = UDim2.fromOffset(gridW + 16, CH - top - ph - 24)
	end

	local function showPicker(on: boolean)
		pickerOpen = on
		picker.Visible, main.Visible = on, not on
		if on then
			fit()
		end
	end

	local function renderPicker(list)
		for _, c in grid:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		empty.Visible, grid.Visible = list.Empty, not list.Empty
		local rowH = CELL + TRACK + GAP
		grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list.Rows / COLS) * rowH + 8)
		for i, row in list.Rows do
			local holder = make("Frame", {
				Name = "Die_" .. row.Id,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(8 + ((i - 1) % COLS) * (CELL + GAP), 4 + math.floor((i - 1) / COLS) * rowH),
				Size = UDim2.fromOffset(CELL, CELL + TRACK),
				ZIndex = 25,
			}, grid)
			RewardCell.Build(holder, { Kind = "Die", Id = row.Id, Text = "", Label = row.Name }, 0, 0, CELL, 25, i)
			if row.Id == selected then -- the die on the main screen: a gold outline
				local sel = make("Frame", {
					Name = "Selected",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(-5, -5),
					Size = UDim2.fromOffset(CELL + 10, CELL + 10),
					ZIndex = 34,
				}, holder)
				make("UICorner", { CornerRadius = UDim.new(0, 16) }, sel)
				make("UIStroke", { Color = GOLD, Thickness = 3 }, sel)
			end
			Parts.text(holder, {
				Name = "Stars",
				Text = starText(EvolveLogic.stars(row.Stage, row.Max)),
				RichText = true,
				TextSize = 24,
				Position = UDim2.fromOffset(0, CELL + 2),
				Size = UDim2.fromOffset(CELL, TRACK - 4),
				ZIndex = 30,
			}, 2).TextTruncate =
				Enum.TextTruncate.None
			local color = CHIPS[1].Color
			for _, c in CHIPS do
				if c.Key == row.Chip then
					color = c.Color
				end
			end
			local disc = make("Frame", {
				Visible = row.Chip ~= "NeedMaterials", -- the material icon is a placeholder gem until real art exists
				Name = "Chip",
				BackgroundColor3 = color,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromOffset(CELL + 4, -4),
				Size = UDim2.fromOffset(34, 34),
				ZIndex = 36,
			}, holder)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
			make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, disc)
			chipIcon(disc, row.Chip, row.MatId, 37, 34)
			local hit = make("TextButton", {
				Name = "Hit",
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 40,
			}, holder)
			hit.Activated:Connect(function()
				selected = row.Id
				showPicker(false)
				refresh()
			end)
		end
	end

	function refresh()
		local entries, common = inputs()
		local list = EvolveLogic.list(entries, common)
		rowsNow = list.Rows
		selected = EvolveLogic.defaultSelection(list.Rows, selected)
		renderPicker(list)
		local row
		for _, r in list.Rows do
			if r.Id == selected then
				row = r
			end
		end
		local st = if row then stateFor(row.Id) else nil
		renderCards(row, st)
		renderBar(row, st)
	end

	local function openPicker()
		showPicker(true)
	end
	pickHit.Activated:Connect(openPicker)
	changeBtn.Activated:Connect(openPicker)
	backBtn.Activated:Connect(function()
		showPicker(false)
	end)

	evolveBtn.Activated:Connect(function()
		local id = selected
		local st = if id then stateFor(id) else nil
		if st == nil or st.State ~= "Ready" then -- disabled still fires: say what is missing
			toast(if st then EvolveLogic.HINT[st.State] or "Not available" else "Choose a die first")
			return
		end
		task.spawn(function()
			local ok, code = NetClient.Request("EvolveDie", id)
			if ok then
				local n = 10
				for i = 1, n do -- a short star burst from the evolved die
					local a = (i / n) * math.pi * 2
					local star = Parts.text(main, {
						Name = "Burst",
						Text = "\u{2605}",
						TextSize = 30,
						TextColor3 = GOLD,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(right.Frame.Position.X.Offset + CARD_W / 2, 80 + HERO / 2),
						Size = UDim2.fromOffset(34, 34),
						ZIndex = 60,
					}, 2)
					local tween =
						TweenService:Create(star, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							Position = star.Position + UDim2.fromOffset(math.cos(a) * 130, math.sin(a) * 100),
							TextTransparency = 1,
							TextSize = 14,
						})
					tween.Completed:Once(function()
						star:Destroy()
					end)
					tween:Play()
				end
				if fly then
					fly({ { Kind = "Die", Id = id, Scatter = true } })
				end
			elseif code ~= "Throttled" then -- the HUD already says "Too fast, try again"
				if code == "ComingSoon" then
					soon = true
					refresh()
				end
				toast(EvolveLogic.REPLIES[code] or "Something went wrong")
			end
		end)
	end)

	table.insert(conns, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			if shell:IsOpen() then
				refresh()
			end
		end)
	)
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close() -- a match started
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
		showPicker(false)
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		selected = nil
		showPicker(false)
		shell:Open()
		fit()
		refresh()
		hud:SetBagMode(true, "Evolve")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				if pickerOpen then
					showPicker(false)
				else
					shell:Close()
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Evolve:Open()
	self._open()
end

function Evolve:Close()
	self.Shell:Close()
end

function Evolve:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Evolve:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Evolve:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return Evolve
