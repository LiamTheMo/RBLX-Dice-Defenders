-- Titles of the Profile menu: a grid of title cards (Shared/TitleDefs) on the left; on the right the picked title as other
-- players see it over your head, how it is earned, how far you are, and EQUIP / UNEQUIP / LOCKED. A locked title can be picked
-- too: the preview shows it with all its effects.
-- Pure view: Profile sends EquipTitle and everything redraws from the next Meta (Meta.Titles = { Equipped, Earned, Stats }).
-- TitlesPopup.new(shell) -> :Set(titles) :OnEquip(cb(id: string)) :Show() :Hide() :IsOpen() :Destroy()
-- Its own window (Shell:Sub): it replaces the Profile window while open. cb gets "" to take the equipped title off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent.Parent.UiKit)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RarityCell = require(script.Parent.Parent.RarityCell)
local SharedSprites = require(script.Parent.Parent.SharedSprites)
local TitleFx = require(script.Parent.Parent.TitleFx)
local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local make = UiKit.make
local W, H = 1068, 582
local COLS, GAP, PAD, CARD_H = 3, 14, 10, 92
local SIDE_W = 340 -- the preview panel
local GRID_W = W - SIDE_W - 14
local HEAD_H = 40
local CARD_W = (GRID_W - 14 - 2 * PAD - (COLS - 1) * GAP) // COLS -- 14 = the scroll bar's lane
local STAGE_H = 292
local Z = 22 -- the shell's Content slot
local GOLD = Color3.fromRGB(255, 199, 46)
local GREEN = Color3.fromRGB(120, 225, 130)
local DIM = Color3.fromRGB(190, 190, 205)
local LOCKED = Color3.fromRGB(74, 74, 88)

-- A title's own colour behind it would swallow the letters: the rim keeps the colour, the face goes nearly black.
local function palette(col: Color3)
	local p, black = RarityCell.palette(col), Color3.new()
	p.Fill = { col:Lerp(black, 0.88), col:Lerp(black, 0.62) }
	return p
end

local TitlesPopup = {}
TitlesPopup.__index = TitlesPopup

local function text(
	parent,
	name: string,
	str: string,
	size: number,
	x: number,
	y: number,
	w: number,
	h: number,
	z: number,
	stroke: number?
)
	return Parts.text(parent, {
		Name = name,
		Text = str,
		TextSize = size,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = z,
	}, stroke)
end

-- A progress bar with its "7 / 20" on it.
local function bar(parent, x: number, y: number, w: number, h: number, size: number, z: number)
	local track, fill = Chrome.track(
		parent,
		{ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z },
		Color3.fromRGB(255, 160, 40)
	)
	return { Track = track, Fill = fill, Text = text(track, "Text", "", size, 0, 0, w, h, z + 3) }
end

local function setBar(b, def, stats, shown: boolean)
	local frac, str = TitleDefs.progress(def, stats)
	b.Track.Visible = shown and frac ~= nil
	b.Fill.Size = UDim2.fromScale(frac or 0, 1)
	b.Text.Text = str or ""
end

function TitlesPopup.new(shell)
	local self = setmetatable({}, TitlesPopup)
	self._cards, self._onEquip, self._equipped, self._picked, self._titles = {}, nil, "", nil, {}
	self._window = shell:Sub("Titles", "Titles")
	local panel = self._window.Slots.Content

	-- How many are unlocked.
	self._count = text(panel, "Count", "", 26, PAD, 0, 230, HEAD_H, Z + 5)
	self._count.TextXAlignment = Enum.TextXAlignment.Left
	local _, countFill = Chrome.track(panel, {
		Position = UDim2.fromOffset(PAD + 240, 10),
		Size = UDim2.fromOffset(GRID_W - 14 - 2 * PAD - 240, 20),
		ZIndex = Z + 3,
	}, GOLD)
	self._countFill = countFill

	-- The cards.
	local scroll = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, HEAD_H + 6),
		Size = UDim2.fromOffset(GRID_W, H - HEAD_H - 6),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 3,
	}, panel)
	make("UIPadding", {
		PaddingTop = UDim.new(0, PAD),
		PaddingBottom = UDim.new(0, PAD),
		PaddingLeft = UDim.new(0, PAD),
	}, scroll)
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(CARD_W, CARD_H),
		CellPadding = UDim2.fromOffset(GAP, GAP),
		FillDirectionMaxCells = COLS,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	Chrome.scrollBar(scroll)
	for i, def in TitleDefs.List do
		self._cards[def.id] = self:_card(scroll, def, i)
	end

	-- The picked title.
	local side = Chrome.panel(panel, {
		Name = "Side",
		Position = UDim2.fromOffset(W - SIDE_W, 0),
		Size = UDim2.fromOffset(SIDE_W, H),
		ZIndex = Z + 2,
	})
	local inner = SIDE_W - 24
	local stage = Chrome.strip(side, {
		Name = "Stage",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(inner, STAGE_H),
		ClipsDescendants = true,
		ZIndex = Z + 3,
	})
	self._stageCell = RarityCell.apply(stage, LOCKED, 10)
	local avatar = make("ImageLabel", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(176, 176),
		ZIndex = Z + 5,
	}, stage)
	local player = Players.LocalPlayer
	task.spawn(function()
		local ok, img = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			player.UserId,
			Enum.ThumbnailType.AvatarBust,
			Enum.ThumbnailSize.Size352x352
		)
		if ok and avatar.Parent then
			avatar.Image = img
		end
	end)
	self._title = text(stage, "Title", "", 40, 10, 16, inner - 20, 46, Z + 8, 3)
	self._level = text(stage, "Level", "", 22, 10, 62, inner - 20, 24, Z + 8)
	self._level.TextColor3 = GOLD
	local nameLabel = text(stage, "PlayerName", player.DisplayName, 26, 10, 86, inner - 20, 30, Z + 8)
	nameLabel.AutoLocalize = false -- a name is never translated
	self._hint = text(side, "Hint", "", 26, 12, STAGE_H + 28, inner, 34, Z + 5)
	self._bar = bar(side, 24, STAGE_H + 76, inner - 24, 30, 20, Z + 4)
	self._state = text(side, "State", "", 24, 12, STAGE_H + 122, inner, 30, Z + 5)
	local btn = Parts.button(side, {
		Name = "Action",
		Style = "Grey",
		Label = "LOCKED",
		TextSize = 32,
		Size = UDim2.fromOffset(inner, 68),
		Enabled = false,
	})
	btn.Position = UDim2.fromOffset(12, H - 80)
	btn.ZIndex = Z + 5
	btn.Label.ZIndex = Z + 6
	btn.Activated:Connect(function()
		if btn:GetAttribute("Enabled") ~= false and self._onEquip and self._picked then
			self._onEquip(if self._equipped == self._picked then "" else self._picked)
		end
	end)
	self._btn = btn
	return self
end

function TitlesPopup:_card(scroll, def, order: number)
	local card = make("TextButton", {
		Name = def.id,
		Text = "",
		LayoutOrder = order,
		ZIndex = Z + 5,
	}, scroll)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
	local cell = RarityCell.apply(card, LOCKED, 12, order * 0.13)
	local glow = RarityCell.glow(card, def.color, 0, Z + 4)
	local name = text(card, "Name", def.text, 27, 8, 10, CARD_W - 16, 38, Z + 8)
	Parts.fit(name, CARD_W - 28, 27, 16)
	local state = text(card, "State", "", 18, 8, 54, CARD_W - 16, 26, Z + 8)
	local progress = bar(card, 40, 56, CARD_W - 58, 22, 16, Z + 6)
	local lock = make("ImageLabel", {
		Name = "Lock",
		BackgroundTransparency = 1,
		Image = SharedSprites.Padlock.Image,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(12, 54),
		Size = UDim2.fromOffset(22, 26),
		ZIndex = Z + 8,
	}, card)
	local ring = make("Frame", { -- the picked card's gold ring
		Name = "Picked",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-3, -3),
		Size = UDim2.new(1, 6, 1, 6),
		Visible = false,
		ZIndex = Z + 9,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 15) }, ring)
	Chrome.stroke(ring, GOLD, 4)
	Parts.interact(card)
	card.Activated:Connect(function()
		self._picked = def.id
		self:_draw()
	end)
	return {
		Def = def,
		Card = card,
		Cell = cell,
		Glow = glow,
		Name = name,
		State = state,
		Bar = progress,
		Lock = lock,
		Ring = ring,
	}
end

-- Redraw from Meta.Titles ({ Equipped = id or "", Earned = {[id] = true}, Stats }; nil reads as nothing earned).
function TitlesPopup:Set(titles)
	self._titles = titles or {}
	self._equipped = self._titles.Equipped or ""
	self:_draw()
end

function TitlesPopup:_draw()
	local earned, stats = self._titles.Earned or {}, self._titles.Stats
	local have, all = 0, 0
	for id, c in self._cards do
		local got, on = earned[id] == true, self._equipped == id
		c.Card.Visible = got or (id ~= "OWNER" and id ~= "DEVPICK") -- nobody can work toward these
		if c.Card.Visible then
			all += 1
			have += if got then 1 else 0
		end
		c.Cell.P = palette(if got then c.Def.color else LOCKED)
		c.Glow.Visible = got
		c.Name.TextTransparency = if got then 0 else 0.35
		TitleFx.apply(c.Name, id, not got)
		c.State.Visible = got
		c.State.Text = if on then "EQUIPPED" else "UNLOCKED"
		c.State.TextColor3 = if on then GOLD else GREEN
		c.Lock.Visible = not got
		setBar(c.Bar, c.Def, stats, not got)
		c.Ring.Visible = self._picked == id
	end
	self._count.Text = `Unlocked {have} / {all}`
	self._countFill.Size = UDim2.fromScale(have / math.max(1, all), 1)

	local def = TitleDefs.ById[self._picked or ""] or TitleDefs.ById[self._equipped] or TitleDefs.ById.T01
	self._picked = def.id
	self._cards[def.id].Ring.Visible = true
	local got, on = earned[def.id] == true, self._equipped == def.id
	self._stageCell.P = palette(def.color)
	self._title.Text = def.text
	Parts.fit(self._title, SIDE_W - 70, 40, 24)
	TitleFx.apply(self._title, def.id)
	self._level.Text = `Level {stats and stats.Level or 1}`
	self._hint.Text = def.hint
	Parts.fit(self._hint, SIDE_W - 40, 26, 16)
	setBar(self._bar, def, stats, true)
	self._state.Text = if on then "Equipped" elseif got then "Unlocked" else "Locked"
	self._state.TextColor3 = if on then GOLD elseif got then GREEN else DIM
	Parts.setButton(
		self._btn,
		if on
			then { Style = "Grey", Label = "UNEQUIP", Enabled = true }
			elseif got then { Style = "Green", Label = "EQUIP", Enabled = true }
			else { Style = "Grey", Label = "LOCKED", Enabled = false }
	)
end

function TitlesPopup:OnEquip(cb)
	self._onEquip = cb
end

function TitlesPopup:Show()
	self._picked = nil -- opens on the title you wear
	self:_draw()
	self._window:Open()
end

function TitlesPopup:Hide()
	self._window:Close()
end

function TitlesPopup:IsOpen(): boolean
	return self._window:IsOpen()
end

function TitlesPopup:Destroy()
	self._window:Destroy()
end

return TitlesPopup
