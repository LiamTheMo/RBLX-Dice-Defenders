-- In-match die card (docs/DICE_STATS_POPUP.md): opens above the pressed deck tile. Left: the die, its name and three figures (damage,
-- speed, pips). Right: its ability lines (AbilityRows) and what is buffing or slowing it right now. Display only: every number comes
-- from the State snapshot (DiceStats, Moves, Tiers) through DiceStatsLogic.
--   DiceStatsPopup.new(root, deps) -> popup; deps = { scaleOf = () -> Hud UIScale, iconOf = (id) -> (image, tint),
--     rarityColor = (rarity) -> Color3 }.  popup:Open(typeId, anchor) / :Close() / :IsOpen() / :Layout() / :Destroy()
-- Closes on the X, a press outside the card (a full-screen catcher under it), the same tile again, the Roblox menu or the match ending. Another
-- tile switches to that die: while the card is open the deck tiles stand above the catcher.
-- Laid out in real px and shrunk by its own UIScale to fit the space above the tile (never under MIN_FIT: text stays readable).

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local AbilityRows = require(script.Parent.AbilityRows)
local Chrome = require(script.Parent.Bag.Chrome)
local DiceStatsLogic = require(script.Parent.DiceStatsLogic)
local MatchClock = require(script.Parent.MatchClock)
local NetClient = require(script.Parent.NetClient)
local RarityCell = require(script.Parent.RarityCell)
local SharedSprites = require(script.Parent.SharedSprites)
local Sprites = require(script.Parent.Sprites)
local TraitVisual = require(script.Parent.TraitVisual)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local INK, SOFT = Color3.fromRGB(14, 16, 30), Color3.fromRGB(170, 174, 196)
local MOD = { buff = Color3.fromRGB(120, 235, 140), debuff = Color3.fromRGB(255, 128, 116) }
local FIGURE = { Hit = "Damage", Rate = "Speed" } -- figure -> Sprites.Stat (pips keep the plain row)
local REFRESH = 0.25 -- seconds between live refreshes while open
local MARGIN = 12 -- real px from the screen edges
local TOP_BAR = 66 -- real px kept clear (Roblox's 58 px top bar plus a gap)
local PAD, LEFT_W, RIGHT_W, TEXT = 14, 156, 600, 17 -- card metrics in real px at full size
local CELL = 124 -- the die's square cell
local CHIP_H = 36 -- a running buff or debuff
local FULL_H = 900 -- the screen height it is drawn 1:1 on
local MIN_FIT, MAX_FIT = 0.8, 1.2 -- the smallest text is TEXT x 0.8 = 13.6 px

local DiceStatsPopup = {}
DiceStatsPopup.__index = DiceStatsPopup

function DiceStatsPopup.new(root: Frame, deps)
	local self = setmetatable({}, DiceStatsPopup)
	self._deps, self._conns, self._open, self._sig, self._h = deps, {}, nil, nil, 0
	self._catcher = make("TextButton", {
		Name = "DiceStatsCatcher",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 60,
	}, root)
	self._card = Chrome.panel(self._catcher, {
		Name = "DiceStatsCard",
		AnchorPoint = Vector2.new(0.5, 1),
		Radius = 18,
		Rim = 4,
		Active = true, -- a press on the card itself does not fall through to the catcher
		ZIndex = 61,
	})
	self._card.Visible = false
	self._scale = make("UIScale", {}, self._card)
	self._content = make(
		"Frame",
		{ Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 62 },
		self._card
	)
	table.insert(
		self._conns,
		self._catcher.Activated:Connect(function()
			self:Close()
		end)
	)
	table.insert(
		self._conns,
		NetClient.State:Connect(function(snap)
			if self._open then
				if snap.Phase ~= "Playing" then
					self:Close()
				else
					self:_refresh()
				end
			end
		end)
	)
	table.insert(
		self._conns,
		GuiService.MenuOpened:Connect(function()
			self:Close()
		end)
	)
	local acc = 0
	table.insert(
		self._conns,
		RunService.Heartbeat:Connect(function(dt)
			if self._open then
				acc += dt
				if acc >= REFRESH then
					acc = 0
					self:_refresh()
				end
			end
		end)
	)
	return self
end

function DiceStatsPopup:IsOpen(): boolean
	return self._open ~= nil
end

-- Global ZIndex and a tile's button is transparent, so this moves only who gets the press.
function DiceStatsPopup:_liftTiles(on: boolean)
	for _, tile in self._anchor.Parent:GetChildren() do
		if tile:IsA("GuiButton") then
			tile.ZIndex = if on then self._catcher.ZIndex + 1 else 1
		end
	end
end

function DiceStatsPopup:Open(typeId: string, anchor: GuiObject)
	if self._open == typeId then
		self:Close() -- the same tile again toggles it shut
		return
	end
	self._open, self._anchor, self._sig = typeId, anchor, nil
	self._catcher.Visible = true
	self._card.Visible = true
	self:_liftTiles(true)
	self:_refresh()
end

function DiceStatsPopup:Close()
	if self._open == nil then
		return
	end
	if self._anchor.Parent then
		self:_liftTiles(false)
	end
	self._open, self._anchor, self._sig = nil, nil, nil
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(self._card) then
		GuiService.SelectedObject = nil
	end
	self._content:ClearAllChildren()
	self._catcher.Visible = false
	self._card.Visible = false
end

function DiceStatsPopup:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._catcher:Destroy()
end

local function text(parent, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or UiKit.WHITE
	return make("TextLabel", props, parent)
end

-- The die, its name, rarity and trait, and the three figures. Returns the column's height.
local function buildLeft(self, model): number
	local col = make("Frame", {
		Name = "Left",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD, PAD),
		Size = UDim2.new(0, LEFT_W, 1, -2 * PAD),
		ZIndex = 62,
	}, self._content)
	local color = self._deps.rarityColor(model.Rarity)
	local image, tint = self._deps.iconOf(model.Id)
	local cell = make("Frame", { -- the same moving rarity cell as the inventory and the hotbar
		Name = "Cell",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset((LEFT_W - CELL) / 2, 4),
		Size = UDim2.fromOffset(CELL, CELL),
		ZIndex = 62,
	}, col)
	RarityCell.glow(cell, color, 0, 62)
	local plate = make("Frame", { Name = "Face", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 63 }, cell)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, plate)
	RarityCell.apply(plate, color, 16, 0, 4)
	if model.TraitId then
		TraitVisual.Set(TraitVisual.Create(cell, UDim2.fromOffset(6, 6), UDim2.fromOffset(34, 34), 65), model.TraitId)
	end
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = image,
		ImageColor3 = tint,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(100, 100),
		ZIndex = 64,
	}, plate)
	local name = text(col, {
		Name = "Name",
		Text = model.Name,
		TextSize = 23,
		TextScaled = true,
		TextColor3 = color,
		Position = UDim2.fromOffset(0, CELL + 11),
		Size = UDim2.fromOffset(LEFT_W, 26),
		ZIndex = 63,
	})
	make("UITextSizeConstraint", { MaxTextSize = 23, MinTextSize = 17 }, name)
	make("UIStroke", { Color = INK, Thickness = 2 }, name):SetAttribute("Rim", 2)
	text(col, {
		Name = "Sub",
		Text = if model.Trait then `Trait: {model.Trait}` else model.Rarity,
		TextSize = TEXT,
		TextColor3 = SOFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(0, CELL + 37),
		Size = UDim2.fromOffset(LEFT_W, 20),
		ZIndex = 63,
	})
	local y = CELL + 64
	for _, f in model.Figures do
		local box = make("Frame", {
			Name = "Figure_" .. f.Key,
			BackgroundColor3 = Chrome.FieldFill,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(LEFT_W, 30),
			ZIndex = 62,
		}, col)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
		make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = if FIGURE[f.Key] then Sprites.Stat[FIGURE[f.Key]] else SharedSprites.Ability.Merge,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.fromOffset(25, 25),
			ZIndex = 63,
		}, box)
		text(box, {
			Text = f.Label,
			TextSize = TEXT,
			TextColor3 = SOFT,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(32, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			ZIndex = 63,
		})
		self._values[f.Key] = text(box, {
			Name = "Value",
			Text = f.Value,
			TextSize = 20,
			TextColor3 = MOD.buff,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 0),
			Size = UDim2.new(0.6, 0, 1, 0),
			ZIndex = 63,
		})
		y += 34
	end
	return y - 4
end

-- The ability lines, then one chip per running buff or debuff. Returns the column's height.
local function buildRight(self, model): number
	local col = make("Frame", {
		Name = "Right",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD * 2 + LEFT_W, PAD),
		Size = UDim2.new(0, RIGHT_W, 1, -2 * PAD),
		ZIndex = 62,
	}, self._content)
	local y = AbilityRows.draw(col, model.Rows, { Width = RIGHT_W, Size = TEXT, Z = 62 })
	local x = 0
	for i, m in model.Mods do
		if x == 0 then
			y += 8
		end
		local chip = make("Frame", {
			Name = "Mod_" .. m.Key,
			BackgroundColor3 = UiKit.WHITE,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(RIGHT_W / 2 - 4, CHIP_H),
			ZIndex = 62,
		}, col)
		local tint = MOD[m.Kind] or MOD.buff
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, chip)
		make("UIStroke", { Color = tint, Thickness = 2 }, chip)
		make(
			"UIGradient",
			{ Color = ColorSequence.new(tint:Lerp(INK, 0.55), tint:Lerp(Chrome.FieldFill, 0.88)), Rotation = 12 },
			chip
		)
		make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = SharedSprites.Buff[m.Icon] or "",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 5, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			ZIndex = 63,
		}, chip)
		self._values[m.Key] = text(chip, {
			Text = "",
			TextSize = TEXT,
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(39, 0),
			Size = UDim2.new(1, -45, 1, 0),
			ZIndex = 63,
		})
		if x > 0 or i == #model.Mods then
			x, y = 0, y + CHIP_H + 6
		else
			x = RIGHT_W / 2 + 4
		end
	end
	return y
end

local function buildClose(self)
	local x = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		Image = SharedSprites.CloseX.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0, 2), -- on the corner, so it takes no room from the lines
		Size = UDim2.fromOffset(60, 60), -- 48 real px at the smallest fit
		AutoButtonColor = false,
		ZIndex = 66,
	}, self._content)
	UiKit.wire(x, function(mode)
		x.Image = if mode == "Pressed"
			then SharedSprites.CloseXPressed.Image
			elseif mode == "Hover" then SharedSprites.CloseXHover.Image
			else SharedSprites.CloseX.Image
	end)
	x.Activated:Connect(function()
		self:Close()
	end)
end

local function find(rows, id: string)
	for _, r in rows or {} do
		if r.Id == id then
			return r
		end
	end
	return nil
end

function DiceStatsPopup:_refresh()
	local id, snap = self._open, NetClient.Last
	if id == nil or snap == nil then
		return
	end
	local onBoard = {}
	for _, r in snap.DiceStats or {} do
		onBoard[r.Id] = r.OnBoard == true
	end
	local tier = find(snap.Tiers, id)
	local model = DiceStatsLogic.build({
		Id = id,
		Stats = find(snap.DiceStats, id),
		Move = find(snap.Moves, id),
		Trait = if tier then tier.Trait else nil,
		Now = MatchClock.Now(),
		OnBoard = onBoard,
		Duel = snap.Mode == "Duel",
	})
	-- Rebuild only when a line or chip appears, changes or goes; otherwise just rewrite the numbers.
	local keys = { id, tostring(#model.Figures) }
	for _, r in model.Rows do
		table.insert(keys, r.Key .. tostring(r.On) .. tostring(r.Need))
	end
	for _, m in model.Mods do
		table.insert(keys, m.Key)
	end
	local sig = table.concat(keys, "|")
	if sig ~= self._sig then
		self._sig, self._values = sig, {}
		self._content:ClearAllChildren()
		self._h = math.max(buildLeft(self, model), buildRight(self, model)) + 2 * PAD
		buildClose(self)
	end
	for _, f in model.Figures do
		self._values[f.Key].Text = f.Value
	end
	for _, m in model.Mods do
		local value = if m.Value then `<font color="#{(MOD[m.Kind] or MOD.buff):ToHex()}">{m.Value}</font> ` else ""
		self._values[m.Key].Text = value
			.. m.Text
			.. (if m.Left then `  <font color="#{SOFT:ToHex()}">{m.Left}</font>` else "")
	end
	self:Layout()
end

-- Places the card above its tile, clamped to the screen, clear of the top bar and shrunk to the room there is.
function DiceStatsPopup:Layout()
	local anchor = self._anchor
	if not (self._open and anchor and anchor.Parent) then
		return
	end
	local s = self._deps.scaleOf() -- the root's UIScale: real px / s = root units
	local root = self._catcher.Parent
	local center = anchor.AbsolutePosition.X - root.AbsolutePosition.X + anchor.AbsoluteSize.X / 2
	local tileTop = anchor.AbsolutePosition.Y - root.AbsolutePosition.Y
	local w = PAD * 3 + LEFT_W + RIGHT_W
	local above = tileTop - 8 - TOP_BAR
	local beside = above < self._h * MIN_FIT -- phones: the tiles stand at the left edge, so the card opens to their right
	local fit = (if beside then root.AbsoluteSize.Y - MARGIN - TOP_BAR else above) / self._h
	fit = math.min(fit, (root.AbsoluteSize.X - 2 * MARGIN) / w)
	fit = math.clamp(math.min(fit, root.AbsoluteSize.Y / FULL_H), MIN_FIT, MAX_FIT) -- the board stays in view beside it
	local half = w * fit / 2
	local bottom = tileTop - 8
	if beside then
		local rail = anchor.Parent :: GuiObject
		center = rail.AbsolutePosition.X - root.AbsolutePosition.X + rail.AbsoluteSize.X + 8 + half
		bottom = math.max(TOP_BAR, (root.AbsoluteSize.Y - self._h * fit) / 2) + self._h * fit
	end
	self._scale.Scale = fit / s
	self._card.Size = UDim2.fromOffset(w, self._h)
	self._card.Position = UDim2.fromOffset(
		math.clamp(center, MARGIN + half, math.max(MARGIN + half, root.AbsoluteSize.X - MARGIN - half)) / s,
		bottom / s
	)
end

return DiceStatsPopup
