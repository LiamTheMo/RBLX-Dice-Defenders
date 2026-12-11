-- Codes view: possible-rewards cells, requirement line, heading, code field, REDEEM; every result shows in the code field itself,
-- drawn in the shared shell's Content slot (the same window as every menu). Visual only: the controller owns focus, sanitising, the
-- button state machine and the keyboard lift. Design px of the Full content box (1068 x 582, window origin + (22, 64)) under one
-- UIScale, so phones shrink it uniformly with the window; the numbers are measured on codes-revised.png (slot = mockup - (302, 150)).
-- View.new(slot) -> .Box (TextBox) .Button (ImageButton) .Hit (its >= 44 real px TextButton) :SetButton(mode)
-- :SetField(tone) :Destroy()
-- mode "Disabled" | "Ready" | "Waiting" | "Cooldown"; tone "Info" | "Error" | "Success"; field tone "Default" | "Error" | "Success".

local UiKit = require(script.Parent.Parent.UiKit)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CodesSprites = require(script.Parent.CodesSprites)
local HudSprites = require(script.Parent.Parent.Sprites)
local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local RarityCell = require(script.Parent.Parent.RarityCell)

local make = UiKit.make

local W, H = 860, 520 -- content box: the widest piece plus a small margin; everything is centred on W / 2
local CX = W / 2
local Z = 22 -- the shell's Content slot
local MIN_HIT = 44 -- real px
local CAPTION = "POSSIBLE REWARDS"
local REQUIRE = "Like the game and Join Group to redeem"
local TONE = {
	Info = UiKit.WHITE,
	Error = Color3.fromRGB(255, 99, 99),
	Success = UiKit.GREEN,
	Warn = Color3.fromRGB(255, 214, 64),
}
local FIELD_RIM = Color3.fromRGB(205, 199, 214) -- mockup rim (215,209,225) outside, (128,119,138) at the inner edge
local FIELD_TONE = { Default = FIELD_RIM, Error = TONE.Error, Success = TONE.Success, Warn = TONE.Warn }
local FREDOKA = "rbxasset://fonts/families/FredokaOne.json"
local PLACEHOLDER_FONT = Font.new(FREDOKA, Enum.FontWeight.Regular, Enum.FontStyle.Italic)
local TEXT_FONT = Font.new(FREDOKA, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
local TEXT_MIN = 24 -- typed codes shrink to fit, then clip
local FIELD_W, FIELD_H = 721, 67 -- frame; the 4 px rim draws outside it: ink 729 x 75
local TEXT_PAD = 60 -- field edge to the placeholder / text start (mockup x 535)
local NOTE_PAD = 8 -- right padding of a result line (it starts where the hint does)
-- One size for every line in the field (hint, typed code, results): what "You've already claimed this code!" fits to.
local TEXT_SIZE = Parts.fitSize("You've already claimed this code!", (FIELD_W - 2 * TEXT_PAD) * 0.95, 47, TEXT_MIN)
local BTN_W, BTN_H = 330, 100 -- the pill ink is 90 of the box height (81 measured at 90)
local LABEL_W = 218 -- the mockup's REDEEM label width

-- The reward cells: { frames } each { sprite, rarity? (default Common), name, colour? }; cells with several frames cycle through them every
-- CYCLE_SECONDS. A colour replaces the rarity's (the currencies and the potions have their own, none equal to a rarity's).
local RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
local function byRarity(spriteKey: string, name: string)
	local frames = {}
	for _, r in RARITIES do
		local sprite = BagSprites[spriteKey .. r]
		if sprite then
			table.insert(frames, { sprite, r, name })
		end
	end
	return frames
end
local GEM_COL, GOLD_COL, POTION_COL =
	Color3.fromRGB(150, 70, 255), Color3.fromRGB(255, 150, 20), Color3.fromRGB(30, 214, 176)
local CRYSTAL_COL = Color3.fromRGB(255, 120, 60) -- the Trait Crystal icon's orange
local CRYSTAL_PALETTE = { -- RewardCell's Trait Crystal cell: the icon's orange-to-pink
	Fill = { Color3.fromRGB(120, 24, 78), Color3.fromRGB(168, 74, 20) },
	Rim = { Color3.fromRGB(255, 64, 160), Color3.fromRGB(255, 206, 60) },
}
local ONE = Vector2.new(1, 1)
local REWARDS = {
	{ { { Image = HudSprites.Gem, Size = ONE }, nil, "Gems", GEM_COL } },
	{ { { Image = HudSprites.Coin, Size = ONE }, nil, "Gold", GOLD_COL } },
	{ { { Image = HudSprites.TraitCrystal, Size = ONE }, nil, "Trait", CRYSTAL_COL, CRYSTAL_PALETTE, 1.2 } }, -- the Trait Crystal cell of the other menus (RewardCell)
	byRarity("RandomDie", "Dice"),
	byRarity("MatTablet", "Tablet"),
	{ { BagSprites.PotionRoll, nil, "Potion", POTION_COL }, { BagSprites.PotionTablet, nil, "Potion", POTION_COL } },
}
local CELL, CELL_GAP, CELL_ICON = 128, 14, 84
local CYCLE_SECONDS = 1.6
local CAPTION_SIZE = Parts.fitSize(CAPTION, 420, 100, 20)

local View = {}
View.__index = View

-- Image centred at (cx, cy), `w` wide at the sprite's native aspect.
local function art(parent, sprite, name: string, cx: number, cy: number, w: number, z: number)
	return make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Image = sprite.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(w, w * sprite.Size.Y / sprite.Size.X),
		ZIndex = z,
	}, parent)
end

function View.new(slot)
	local self = setmetatable({}, View)
	local conns = {}
	local root = make("Frame", {
		Name = "Codes",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)

	-- Possible rewards: a heading and a row of cells, one icon each.
	Parts.text(root, {
		Name = "RewardsTitle",
		Text = CAPTION,
		TextSize = CAPTION_SIZE,
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CX, 30),
		Size = UDim2.fromOffset(
			math.min(560, math.ceil(Parts.measure(CAPTION, CAPTION_SIZE)) + 6),
			math.ceil(CAPTION_SIZE * 1.05)
		), -- tight box, as the Daily menu's text
		ZIndex = Z + 3,
	}, 4)
	local x0 = (W - (#REWARDS * CELL + (#REWARDS - 1) * CELL_GAP)) / 2
	local cycling = {} -- { frames, index, set }
	for i, frames in REWARDS do
		local cell = make("Frame", {
			Name = "Reward" .. i,
			BackgroundColor3 = Color3.fromRGB(29, 29, 31),
			Position = UDim2.fromOffset(x0 + (i - 1) * (CELL + CELL_GAP), 58),
			Size = UDim2.fromOffset(CELL, CELL),
			ZIndex = Z + 1,
		}, root)
		-- The Play menu's reward cell (= the Bag cell): rarity cell + glow, the icon centred, the name bottom right
		cell.BackgroundColor3 = Color3.new(1, 1, 1)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, cell)
		local glow = RarityCell.glow(root, Parts.RarityColor.Common, 0, Z)
		glow.Position = UDim2.fromOffset(cell.Position.X.Offset - 16, cell.Position.Y.Offset - 16)
		glow.Size = UDim2.fromOffset(CELL + 32, CELL + 32)
		local look = RarityCell.apply(cell, Parts.RarityColor.Common, 14, i * 0.2, 3)
		local icon = art(cell, frames[1][1], "Icon", CELL / 2, CELL / 2, CELL_ICON, Z + 2)
		local nameLbl = Parts.text(cell, {
			Name = "RewardName",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -8, 1, -4),
			Size = UDim2.fromOffset(CELL - 16, 30),
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = Z + 3,
		}, 2)
		local entry = { frames = frames, index = 1 }
		local function setFrame(f)
			icon.Image = f[1].Image
			local px = CELL_ICON * (f[6] or 1) -- a thin icon (the crystal) is drawn larger
			icon.Size = UDim2.fromOffset(px, px * f[1].Size.Y / f[1].Size.X)
			local col = f[4] or Parts.RarityColor[f[2] or "Common"]
			look.P = f[5] or RarityCell.palette(col)
			glow.ImageColor3 = col
			nameLbl.Text = f[3] or ""
		end
		entry.set = setFrame
		setFrame(frames[1])
		if #frames > 1 then
			table.insert(cycling, entry)
		end
	end
	local alive = true
	task.spawn(function()
		while alive do
			task.wait(CYCLE_SECONDS)
			for _, e in cycling do
				e.index = e.index % #e.frames + 1
				e.set(e.frames[e.index])
			end
		end
	end)
	table.insert(conns, {
		Disconnect = function()
			alive = false
		end,
	})

	-- Requirement line : thumb and group icons around the text.
	local caption = make("Frame", {
		Name = "Caption",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CX, 258),
		Size = UDim2.fromOffset(W, 60),
		ZIndex = Z + 3,
	}, root)
	local reqSize = Parts.fitSize(REQUIRE, 600, 100, 16)
	Parts.text(caption, {
		Name = "Text",
		Text = REQUIRE,
		TextSize = reqSize,
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CX, 30),
		Size = UDim2.fromOffset(
			math.min(620, math.ceil(Parts.measure(REQUIRE, reqSize)) + 6),
			math.ceil(reqSize * 1.05)
		),
		ZIndex = Z + 3,
	}, 3)
	for i, sprite in { CodesSprites.Like, CodesSprites.Community } do -- like / group
		art(caption, { Image = sprite.Image, Size = ONE }, "Icon" .. i, if i == 1 then 40 else W - 40, 30, 64, Z + 3)
	end

	-- Field: code-drawn (Chrome), fill (47,47,50), 4 px lilac rim. The TextBox spans the field (a tap anywhere focuses), padded to the
	-- text area, and grows to >= 44 real px tall on phones.
	local field = Chrome.panel(root, {
		Name = "Field",
		Position = UDim2.fromOffset((W - FIELD_W) / 2, 324),
		Size = UDim2.fromOffset(FIELD_W, FIELD_H),
		BackgroundColor3 = Color3.fromRGB(29, 29, 31),
		NoGradient = true,
		Radius = 22,
		Rim = 4,
		ZIndex = Z + 1,
	})
	local fieldRim = field:FindFirstChildOfClass("UIStroke")
	fieldRim.Color = FIELD_RIM
	local box = make("TextBox", {
		Name = "Box",
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		FontFace = PLACEHOLDER_FONT,
		TextSize = TEXT_SIZE,
		TextColor3 = UiKit.WHITE,
		PlaceholderText = "Enter code here...",
		PlaceholderColor3 = Color3.fromRGB(198, 195, 198), -- mockup placeholder
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd, -- unfocused overflow (None while focused, below)
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(FIELD_W, FIELD_H),
		ZIndex = Z + 2,
	}, field)
	make("UIPadding", { PaddingLeft = UDim.new(0, TEXT_PAD), PaddingRight = UDim.new(0, TEXT_PAD) }, box)
	local textW = FIELD_W - 2 * TEXT_PAD
	-- A result shown in the field itself: covers the typed code until it is cleared (a timer, or the player typing again).
	local note = make("TextLabel", {
		Name = "Note",
		BackgroundTransparency = 1,
		Visible = false,
		FontFace = TEXT_FONT,
		TextSize = TEXT_SIZE,
		TextColor3 = TONE.Error,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(FIELD_W, FIELD_H),
		ZIndex = Z + 3,
	}, field)
	make("UIPadding", { PaddingLeft = UDim.new(0, TEXT_PAD), PaddingRight = UDim.new(0, NOTE_PAD) }, note)
	self._note, self._noteW = note, FIELD_W - TEXT_PAD - NOTE_PAD
	-- Unfocused overflow ends in "..."; while typing the box clips and follows the cursor instead (AtEnd would hide the caret's end).
	table.insert(
		conns,
		box.Focused:Connect(function()
			box.TextTruncate = Enum.TextTruncate.None
		end)
	)
	table.insert(
		conns,
		box.FocusLost:Connect(function()
			box.TextTruncate = Enum.TextTruncate.AtEnd
		end)
	)
	table.insert(
		conns,
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local t = box.Text
			box.FontFace = if t == "" then PLACEHOLDER_FONT else TEXT_FONT
			box.TextSize = if t == "" then TEXT_SIZE else Parts.fitSize(t, textW * 0.95, TEXT_SIZE, TEXT_MIN)
		end)
	)

	-- REDEEM: the shared green pill (Parts.button), live label, a Hit box >= 44 real px.
	local button = Parts.button(root, {
		Name = "Redeem",
		Style = "Green",
		Label = "REDEEM",
		TextSize = Parts.fitSize("REDEEM", LABEL_W, 90, 20),
		Size = UDim2.fromOffset(BTN_W, BTN_H),
	})
	button.AnchorPoint, button.Position, button.ZIndex = Vector2.new(0.5, 0), UDim2.fromOffset(CX, 424), Z + 1
	local label = button.Label
	label.TextTruncate = Enum.TextTruncate.None
	label.ZIndex = Z + 2
	label:FindFirstChildOfClass("UIStroke").Thickness = 5
	local hit = make("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BTN_W, BTN_H),
		ZIndex = Z + 3,
		Selectable = false, -- the button stays the one gamepad stop
	}, button)
	UiKit.wire(hit, function(state)
		button:SetAttribute("DebugState", if state == "Normal" then nil else state)
	end)

	-- Uniform fit to the slot (design px); the field and REDEEM hit boxes grow to >= 44 real px (real px per design px = root / W).
	local function fit()
		local s = slot.Size
		scale.Scale = math.min(s.X.Offset / W, s.Y.Offset / H)
		local minD = math.ceil(MIN_HIT / math.max(root.AbsoluteSize.X / W, 0.05))
		box.Size = UDim2.fromOffset(FIELD_W, math.max(FIELD_H, minD))
		hit.Size = UDim2.fromOffset(BTN_W, math.max(BTN_H, minD))
	end
	fit()
	table.insert(conns, slot:GetPropertyChangedSignal("Size"):Connect(fit))
	table.insert(conns, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))

	self._root, self._conns = root, conns
	self._fieldRim = fieldRim
	self.Box, self.Button, self.Hit = box, button, hit
	return self
end

-- Ready / Waiting keep the green look (Waiting shows a live label); Disabled / Cooldown use the shared disabled look.
function View:SetButton(mode: string)
	local text = if mode == "Waiting" then "REDEEMING..." else "REDEEM"
	Parts.setButton(self.Button, { Label = text, Enabled = mode == "Ready" or mode == "Waiting" })
	self.Button.Interactable = mode ~= "Waiting"
	self.Hit.Interactable = mode ~= "Waiting"
end

-- nil text = back to the typed code; otherwise the message replaces what the field shows (the typed code is kept underneath).
function View:SetFieldText(text: string?, tone: string?)
	local note = self._note
	note.Visible = text ~= nil
	self.Box.TextTransparency = if text ~= nil then 1 else 0
	if text then
		note.Text = text
		note.TextColor3 = TONE[tone or "Error"] or TONE.Error
		note.TextSize = Parts.fitSize(text, self._noteW * 0.98, TEXT_SIZE, TEXT_MIN)
	end
end

-- Field rim tone: Default / Error / Success / Warn.
function View:SetField(tone: string)
	self._fieldRim.Color = FIELD_TONE[tone] or FIELD_RIM
end

function View:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._root:Destroy()
end

return View
