-- Trait Reroll menu (the Trait NPC's prompt opens it, mockup Assets/UI/trait menu/mockup.png): your die floats over the shrine's altar, its trait
-- on a plate under it, every trait with its chance in the column. REROLL spends Trait Crystals, AUTO REROLL keeps going until a filtered trait.
-- Trait.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Reads NetClient.LastMeta (Dice[].Trait, TraitCrystals); the server rolls and pays (TraitReroll), the new trait comes back
-- through Meta. The traits and their numbers are Shared/TraitDefs (display only).

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local DicePicker = require(script.Parent.Parent.Dice.DicePicker)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local TraitDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TraitDefs"))
local UnlockDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UnlockDefs"))
local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Parent.Bag.Shell)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Scene = require(script.Parent.Parent.Scene)
local SceneSprites = require(script.Parent.Parent.SceneSprites)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Showcase = require(script.Parent.Parent.Dice.Showcase)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local SharedSprites = require(script.Parent.Parent.SharedSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local TraitCutscene = require(script.Parent.TraitCutscene)
local UiKit = require(script.Parent.Parent.UiKit)
local Feedback = require(script.Parent.Parent.Effects.GameFeedbackAudio)

local make = UiKit.make
local ACTION = "TraitClose"
local Z = 22 -- the shell's Content slot
local STAGE, COLUMN = Scene.STAGE, Scene.COLUMN
local DIE = { X = STAGE.W / 2, Y = 180, Edge = 128 } -- where the die floats
local PLATE_Y, PLATE_H = 378, 100 -- the trait plates between the die and the buttons
local REPLY = {
	NoCrystals = "Not enough Trait Crystals!",
	NotOwned = "You don't own that die.",
	WrongPhase = "Finish your match first.",
	ComingSoon = "Trait rerolls are coming soon!",
	Locked = "Get a Trait Crystal to unlock traits",
	TraitChanged = "The trait changed. Please review it before rerolling.",
}

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Exclusive = 6, Secret = 7 } -- the grid lists the rarest dice first

local C = Color3.fromRGB
-- Keep the shared description plain; colour only its positive bonuses.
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
	local scene = setmetatable({}, Scene)
	local root = scene:Build(shell.Slots.Content, "TraitRoot", SceneSprites.Trait.Image)
	local world = scene:Viewport()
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

	-- The die over the altar: a glow behind it that takes the active trait's colour, a "+" while none is picked.
	local glow = scene:Glow(root, DIE)
	local hero = Showcase.new(world, Scene.Spot(DIE), DIE.Edge / 100, 0)
	local dieName = scene:Text(root, "DieName", 32, DIE.X - 150, 304, 300, { Text = "" }, 3)
	local rarityPill: GuiObject? = nil
	local pickHit = make("TextButton", {
		Name = "SelectDice",
		Text = "",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(DIE.X, DIE.Y + 6),
		Size = UDim2.fromOffset(220, 220),
		ZIndex = Z + 10,
	}, root)
	local empty = Chrome.panel(root, {
		Name = "Empty",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(DIE.X, DIE.Y),
		Size = UDim2.fromOffset(150, 150),
		BackgroundColor3 = C(28, 12, 44),
		ZIndex = Z + 5,
	})
	empty.BackgroundTransparency = 0.25
	Parts.text(empty, { Text = "+", TextSize = 84, Size = UDim2.fromScale(1, 1), ZIndex = Z + 6 }, 3)
	local change = scene:Corner("ChangeDie", 0, 156, "PICK A DIE")

	-- Crystal scatter: each roll bursts Trait Crystal icons out from behind the die, spinning and fading fast. A pool, so auto-reroll never allocates.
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
			ZIndex = Z + 3,
			Active = false,
		}, root)
		crystalsFx[i] = { img = img, t0 = -1, angle = 0, dist = 0, size = 0, spin = 0 }
	end
	local turn, turnTo = 0, 0 -- each roll gives the die a quarter turn
	local function playImbue()
		local now = os.clock()
		turnTo += 90
		for k = 1, PER_BURST do
			nextCrystal = nextCrystal % POOL + 1
			local c = crystalsFx[nextCrystal]
			c.t0, c.angle, c.dist =
				now, (k / PER_BURST) * math.pi * 2 + rng:NextNumber(-0.35, 0.35), rng:NextNumber(110, 190)
			c.size, c.spin = rng:NextNumber(26, 44), rng:NextNumber(-220, 220)
		end
	end
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function(dt)
			if not shell:IsOpen() then
				return
			end
			local now = os.clock()
			turn += (turnTo - turn) * (1 - math.exp(-dt * 12))
			if SettingsLogic.get("reducedMotion") ~= true then
				hero.pose(now, turn)
			end
			for _, c in crystalsFx do
				local t = (now - c.t0) / SCATTER_TIME
				c.img.Visible = t >= 0 and t < 1
				if c.img.Visible then
					local out = 1 - (1 - t) ^ 2 -- fast out, easing to a stop
					c.img.Position = UDim2.fromOffset(
						DIE.X + math.cos(c.angle) * c.dist * out,
						DIE.Y + math.sin(c.angle) * c.dist * out
					)
					c.img.Size = UDim2.fromOffset(c.size * (0.5 + 0.5 * out), c.size * (0.5 + 0.5 * out))
					c.img.Rotation = c.spin * t
					c.img.ImageTransparency = math.clamp((t - 0.35) / 0.65, 0, 1) -- solid at first, then dissipates
				end
			end
		end)
	)

	-- The plates: the active trait with its effect, the swap button, the stored one.
	local function plate(name: string, x: number, w: number)
		local p = Chrome.panel(root, {
			Name = name,
			Position = UDim2.fromOffset(x, PLATE_Y),
			Size = UDim2.fromOffset(w, PLATE_H),
			BackgroundColor3 = C(20, 10, 34),
			ZIndex = Z + 5,
			Radius = 14,
			Rim = 2,
		})
		p.BackgroundTransparency = 0.12
		return p
	end
	local activeCard = plate("ActiveCard", 0, 424)
	local activeIcon = traitIcon(activeCard, UDim2.fromOffset(12, 18), UDim2.fromOffset(64, 64), Z + 7)
	local activeLabel = scene:Text(activeCard, "ActiveTrait", 27, 88, 22, 210, {
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 3)
	local activePill: GuiObject? = nil
	local activeText = Parts.text(activeCard, {
		Name = "Effect",
		Text = "",
		RichText = true,
		TextWrapped = true,
		TextScaled = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(88, 40),
		Size = UDim2.fromOffset(326, 54),
		ZIndex = Z + 7,
	}, 2)
	make("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 11 }, activeText)
	local swap = Parts.button(
		root,
		{ Name = "SwapTraits", Style = "Purple", Label = "", TextSize = 18, Size = UDim2.fromOffset(56, 56) }
	)
	swap.Position = UDim2.fromOffset(434, PLATE_Y + (PLATE_H - 56) / 2)
	make("ImageLabel", { -- the menu's opposite-arrows art (centred, inside the button)
		BackgroundTransparency = 1,
		Image = SharedSprites.MenuArrowsOpposite.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = swap.ZIndex + 8,
	}, swap)
	local storedCard = plate("StoredCard", 500, 172)
	scene:Text(storedCard, "StoredLabel", 18, 0, 20, 172, { Text = "Stored", TextColor3 = C(214, 204, 238) }, 2)
	local storedIcon = traitIcon(storedCard, UDim2.fromOffset(10, 40), UDim2.fromOffset(44, 44), Z + 7)
	local storedName = scene:Text(storedCard, "StoredTrait", 21, 58, 62, 108, { Text = "" }, 2.5)

	local BIG = (STAGE.W - 10) / 2
	local rollBtn = scene:Button({
		Name = "Reroll",
		At = { 0, BIG },
		Look = Scene.LOOK.Green,
		Art = Sprites.TraitCrystal,
		ArtH = 74,
	})
	local autoBtn = scene:Button({ Name = "AutoReroll", At = { BIG + 10, BIG }, Look = Scene.LOOK.Purple })
	local button = rollBtn.Button

	-- The column: every trait with its chance and full effect, the rarest first; the die's own is lit.
	local column = scene:Column("AllTraits")
	scene:Text(column, "Title", 28, 18, 28, 220, { Text = "All traits", TextXAlignment = Enum.TextXAlignment.Left }, 3)
	local traits = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(6, 56),
		Size = UDim2.fromOffset(COLUMN.W - 12, Scene.H - Scene.TOP - 64),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 2,
	}, column)
	Chrome.scrollBar(traits)
	local traitRows = {} -- trait id -> { frame, y }
	local byChance = table.clone(TraitDefs.List)
	table.sort(byChance, function(a, b)
		local chanceA, chanceB = TraitDefs.Chance(a), TraitDefs.Chance(b)
		if chanceA ~= chanceB then
			return chanceA < chanceB
		end
		return a.Name < b.Name
	end)
	local ROW_W, TEXT_W = COLUMN.W - 26, COLUMN.W - 26 - 66 - 8
	local listY = 0
	for i, t in byChance do
		local text = TraitDefs.Describe(t)
		local textH = math.ceil(TextService:GetTextSize(text, 16, Enum.Font.FredokaOne, Vector2.new(TEXT_W - 6, 1e4)).Y)
		local rowH = 38 + textH + 10
		local row = make("Frame", {
			Name = "Trait_" .. t.Id,
			BackgroundColor3 = Parts.RarityColor[t.Rarity],
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, listY),
			Size = UDim2.fromOffset(ROW_W, rowH),
			ZIndex = Z + 2,
		}, traits)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, row)
		if i > 1 then
			scene:Line(row, 0)
		end
		setTraitIcon(traitIcon(row, UDim2.fromOffset(8, 10), UDim2.fromOffset(48, 48), Z + 4), t)
		local name = scene:Text(row, "Name", 22, 66, 22, 200, {
			Text = t.Name,
			TextColor3 = Parts.RarityColor[t.Rarity],
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Parts.fit(name, 200, 22, 14)
		scene:Text(row, "Chance", 20, ROW_W - 96, 22, 88, {
			Text = formatChance(TraitDefs.Chance(t)),
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		Parts.text(row, {
			Name = "Effect",
			Text = highlightBenefits(text),
			RichText = true,
			TextSize = 16,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextColor3 = C(222, 214, 240),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(66, 37),
			Size = UDim2.fromOffset(TEXT_W, textH + 4),
			ZIndex = Z + 4,
		}, 1.5)
		traitRows[t.Id] = { Frame = row, Y = listY }
		listY += rowH
	end
	traits.CanvasSize = UDim2.fromOffset(0, listY)
	local litRow, shownRow = nil, nil
	local function lightRow(id: string?, scroll: boolean?)
		local row = traitRows[id or ""]
		if litRow and litRow ~= row then
			litRow.Frame.BackgroundTransparency = 1
		end
		if row then
			row.Frame.BackgroundTransparency = 0.72
			if scroll and row ~= shownRow then
				shownRow = row
				traits.CanvasPosition =
					Vector2.new(0, math.max(0, row.Y - 90) * traits.AbsoluteSize.Y / traits.Size.Y.Offset)
			end
		end
		litRow = row
	end

	-- Die selection is its own window: it replaces this one while open.
	local render
	local picker = DicePicker.new(shell, {
		name = "TraitPicker",
		picture = SceneSprites.Trait.Image,
		empty = "Roll a die first",
		guide = "GuideTraitGrid", -- the Guidebook outlines the dice list
		filters = {
			{
				Text = "No Trait",
				Color = C(255, 170, 60),
				None = "All your dice have a trait",
				Test = function(row)
					return row.Trait == nil
				end,
			},
		},
		pick = function(id)
			selected = id
			render()
		end,
	})
	pickHit.Activated:Connect(function()
		picker:Open()
	end)
	change.Activated:Connect(function()
		picker:Open()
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
	local filterBtn = scene:Corner("FilterBtn", COLUMN.X + COLUMN.W - 122, 112, "FILTERS", Scene.TOP + 6)
	filterBtn.Activated:Connect(function()
		filters:Open()
	end)

	local confirm = Chrome.panel(root, {
		Name = "ConfirmReroll",
		Position = UDim2.fromOffset((Scene.W - 480) / 2, 150),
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
	local pendingId, pendingTrait, pendingGo = nil, nil, nil
	cancel.Activated:Connect(function()
		confirm.Visible = false
		pendingId, pendingTrait, pendingGo = nil, nil, nil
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

	-- The picker's cards: every die with the name of its trait.
	local function pickerRows(list)
		local rows, deck = {}, NetClient.LastMeta and NetClient.LastMeta.Deck or {}
		for _, d in list do
			local trait = TraitDefs.ById[d.Trait or ""]
			table.insert(rows, {
				Id = d.Id,
				Level = d.Level,
				Trait = trait and d.Trait,
				Equipped = table.find(deck, d.Id) ~= nil,
				Foot = if trait
					then `<font color="#{Parts.RarityColor[trait.Rarity]:Lerp(Color3.new(1, 1, 1), 0.2):ToHex()}">{trait.Name}</font>`
					else '<font color="#8E88A6">No trait</font>',
			})
		end
		return rows
	end

	local autoRun, autoCount = 0, 0 -- the running auto-reroll's number (0 = off), and how many were started
	-- The plate under the die (also the auto-reroll's fast reel: one call a frame).
	local function showActive(active)
		local colour = active and Parts.RarityColor[active.Rarity]
		activeLabel.Text = if active then active.Name elseif selected then "No trait yet" else "Pick a die"
		activeLabel.TextColor3 = colour or C(255, 255, 255)
		local x = if active then 88 else 16 -- no icon: the text starts at the plate's edge
		activeLabel.Position = UDim2.fromOffset(x, activeLabel.Position.Y.Offset)
		activeText.Position = UDim2.fromOffset(x, activeText.Position.Y.Offset)
		activeText.Text = if active
			then highlightBenefits(TraitDefs.Describe(active))
			elseif selected then "Press REROLL to get one"
			else "Every die can carry one trait"
		setTraitIcon(activeIcon, active)
		activeCard:FindFirstChildOfClass("UIStroke").Color = colour or Chrome.PanelRim
		if activePill and (not active or activePill:GetAttribute("Rarity") ~= active.Rarity) then
			activePill:Destroy()
			activePill = nil
		end
		if active then
			local pill = activePill
				or Parts.Pill(activeCard, active.Rarity, active.Rarity, { W = 96, H = 25, TextSize = 16 })
			pill:SetAttribute("Rarity", active.Rarity)
			pill.Position = UDim2.fromOffset(98 + Parts.measure(active.Name, 27), 10)
			pill.ZIndex, pill.Label.ZIndex = Z + 7, Z + 8
			activePill = pill
			glow.ImageColor3 = colour
		end
		lightRow(active and active.Id, not busy and autoRun == 0)
	end

	local function crystalsNow(): number
		return if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
	end
	local function paintButtons()
		local open = canReroll()
		local ready = open and entryOf(selected) ~= nil and crystalsNow() >= TraitDefs.Cost
		local running = autoRun ~= 0
		local on = ready and not busy and not running
		button:SetAttribute("Enabled", on)
		scene:Paint(
			rollBtn,
			on or (ready and running),
			if open then "REROLL" elseif UnlockDefs.Need(NetClient.LastMeta, "UTraits") then "LOCKED" else "COMING SOON",
			if open then tostring(TraitDefs.Cost) else UnlockDefs.Need(NetClient.LastMeta, "UTraits") or "",
			if open then Sprites.TraitCrystal else nil
		)
		autoBtn.Button:SetAttribute("Enabled", running or on)
		scene:Paint(autoBtn, running or ready, "AUTO REROLL", if running then "ON" else "OFF")
	end

	render = function()
		local dice = dieList()
		if selected ~= nil and entryOf(selected) == nil then
			selected = nil
		end
		picker:Show(pickerRows(dice), selected)
		local d = entryOf(selected)
		local info = d and Display.Dice[d.Id]
		hero.set(d and d.Id)
		empty.Visible = d == nil
		dieName.Text = info and info.Name or ""
		if rarityPill then
			rarityPill:Destroy()
			rarityPill = nil
		end
		if info then
			local pill = Parts.Pill(root, info.Rarity, info.Rarity, { W = 124, H = 28, TextSize = 19 })
			pill.Position = UDim2.fromOffset(DIE.X - 62, 326)
			pill.ZIndex, pill.Label.ZIndex = Z + 7, Z + 8
			rarityPill = pill
			glow.ImageColor3 = Parts.RarityColor[info.Rarity]
		end
		glow.Visible = d ~= nil
		change.Label.Text = if d then "CHANGE DIE" else "PICK A DIE"
		local active = d and TraitDefs.ById[d.Trait or ""]
		local stored = d and TraitDefs.ById[d.StoredTrait or ""]
		showActive(active)
		local storedColour = stored and Parts.RarityColor[stored.Rarity]
		storedName.Text = if stored then stored.Name else "Empty"
		storedName.TextColor3 = storedColour or C(170, 162, 190)
		storedName.Position = UDim2.fromOffset(if stored then 58 else 0, storedName.Position.Y.Offset)
		storedName.Size = UDim2.fromOffset(if stored then 108 else 172, storedName.Size.Y.Offset)
		Parts.fit(storedName, 104, 21, 13)
		setTraitIcon(storedIcon, stored)
		storedCard:FindFirstChildOfClass("UIStroke").Color = storedColour or Chrome.PanelRim
		Parts.setButton(swap, { Enabled = d ~= nil and (active ~= nil or stored ~= nil) and not busy })
		paintButtons()
	end

	swap.Activated:Connect(function()
		local d = entryOf(selected)
		if busy or not d or swap:GetAttribute("Enabled") == false then
			return
		end
		local id, active, stored = d.Id, d.Trait or "", d.StoredTrait or ""
		busy = true
		render()
		task.spawn(function()
			local ok, code = NetClient.Request("TraitSwap", id, active, stored)
			busy = false
			if not ok then
				toast(REPLY[code or ""] or "Unable to swap traits")
			end
			render()
		end)
	end)

	local function stopAuto()
		autoRun = 0
		render()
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
		local crystals = crystalsNow()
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
					showActive(trait) -- one frame each: a fast reel that ends on the real trait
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
	-- The next roll may go out once Meta shows the last one, including when the same trait rolled again.
	local function synced(id, result, after): boolean
		local deadline = os.clock() + 5
		while os.clock() < deadline do
			local latest = entryOf(id)
			if latest and latest.Trait == result and crystalsNow() <= after then
				return true
			end
			task.wait() -- every frame: the next roll goes out as soon as Meta confirms this one
		end
		return false
	end
	-- AUTO REROLL: rolls until a protected trait lands, the crystals run out, it is pressed again or another window opens.
	local function runAuto()
		autoCount += 1
		local run, id = autoCount, selected
		autoRun = run
		paintButtons()
		local stops = "," -- opening the filter window ends the run, so this cannot change under it
		for traitId, on in protected do
			if on then
				stops ..= traitId .. ","
			end
		end
		while autoRun == run and shell:IsOpen() and selected == id do
			if picker:IsOpen() or filters:IsOpen() or confirm.Visible then
				break
			end
			local d = entryOf(id)
			if not d or crystalsNow() < TraitDefs.Cost then
				break
			end
			local trait = d.Trait or ""
			if protected[trait] then
				toast("Auto-reroll stopped at a protected trait.")
				break
			end
			local sentAt = os.clock()
			local ok, result, after = roll(id, trait, stops)
			if not ok or not synced(id, result, after) then
				break
			end
			task.wait(0.12 - (os.clock() - sentAt)) -- just over NetClient's 0.1 s between requests, for a very low ping
		end
		if autoRun == run then
			stopAuto()
		end
	end
	-- A protected trait asks first, then `go` runs.
	local function ask(go)
		local d = entryOf(selected)
		if not d then
			return
		end
		local traitId = d.Trait or ""
		if protected[traitId] then
			pendingId, pendingTrait, pendingGo = selected, traitId, go
			confirmText.Text =
				`Reroll {TraitDefs.ById[traitId].Name} on {Display.Dice[selected].Name}? This replaces the current trait.`
			confirm.Visible = true
		else
			task.spawn(go, selected, traitId)
		end
	end
	local function hint() -- why a greyed button does nothing
		toast(
			if not canReroll()
				then REPLY.Locked
				elseif selected == nil then "Pick a die first"
				elseif crystalsNow() < TraitDefs.Cost then REPLY.NoCrystals
				else "Rerolling..."
		)
	end
	button.Activated:Connect(function()
		if button:GetAttribute("Enabled") ~= true then
			hint()
			return
		end
		ask(function(id, trait)
			roll(id, trait, "")
		end)
	end)
	autoBtn.Button.Activated:Connect(function()
		if autoRun ~= 0 then
			stopAuto()
		elseif autoBtn.Button:GetAttribute("Enabled") ~= true then
			hint()
		else
			ask(function(id, trait)
				if protected[trait] then -- confirmed: this one roll replaces it, the run goes on from the next
					local ok, result, after = roll(id, trait, "")
					if not ok or not synced(id, result, after) then
						return
					end
					task.wait(0.12)
				end
				runAuto()
			end)
		end
	end)
	accept.Activated:Connect(function()
		local id, trait, go = pendingId, pendingTrait, pendingGo
		confirm.Visible = false
		pendingId, pendingTrait, pendingGo = nil, nil, nil
		if id and trait and go then
			task.spawn(go, id, trait)
		end
	end)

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
				render() -- refreshed server-authoritative feature access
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
		autoRun = 0
		hero.props(false)
		confirm.Visible = false
		pendingId, pendingTrait, pendingGo = nil, nil, nil
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)

	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		confirm.Visible = false
		lastRerollAccess = canReroll()
		if selected == nil and NetClient.LastMeta and NetClient.LastMeta.Deck then
			selected = NetClient.LastMeta.Deck[1] -- never an empty altar: it opens on the first equipped die
		end
		render()
		hero.props(true)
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
	for _, c in self._conns do
		c:Disconnect()
	end
	self.Shell:Destroy()
end

return Trait
