-- The "Select Dice" window of the Trait Reroll and Evolve menus: their own painting, dimmed, filter buttons on top and one card per die (its cell,
-- and a line under it that matters there: the trait, or the stars). A press on a card picks the die and goes back.
-- DicePicker.new(shell, { name, picture, empty = text without dice, pick = (id) -> (), guide = GuideTarget?,
--   filters = { { Text, Color, None = text when nothing fits, Test = (row) -> boolean } } })
--   -> :Show(rows, selected) :Open() :IsOpen()
-- row = { Id, Level, Foot = rich text, Lit? = a green rim, Equipped? }, in the order they are listed. Only an open picker draws.

local RunService = game:GetService("RunService")

local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Scene = require(script.Parent.Parent.Scene)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local rgb = Color3.fromRGB
local WHITE, BLACK, GREEN = Color3.new(1, 1, 1), Color3.new(0, 0, 0), rgb(110, 240, 80)
local COLS, PITCH = 8, 131
local CARD_W, CARD_H, CELL = 122, 146, 108
local ROW_H = CARD_H + 12
local GRID_Y = 24 -- under the filter buttons
local PAD = 8 -- room for the first row's rim
local FIRST, BATCH = 24, 8 -- cards built at once, then cards per frame
local RARITIES = { "Secret", "Exclusive", "Mythic", "Legendary", "Epic", "Rare", "Common" }

local DicePicker = setmetatable({}, Scene)
DicePicker.__index = DicePicker

function DicePicker.new(shell, def)
	local self = setmetatable({}, DicePicker)
	self.Shell = shell:Sub(def.name, "Select Dice")
	local content = self.Shell.Slots.Content
	local root = self:Build(content, def.name .. "Root", def.picture)
	content.Parent.Fill.Back.ImageColor3 = rgb(112, 104, 132) -- the cards stand out from it
	self._def, self._cards, self._rows = def, {}, {}

	local bar = make("Frame", {
		Name = "Filters",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(2, Scene.TOP),
		Size = UDim2.fromOffset(Scene.W, 40),
		ZIndex = self._z,
	}, root)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 9),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, bar)
	self._filters = {}
	local function filter(f)
		local w = math.ceil(Parts.measure(f.Text, 22)) + 34
		local btn = make("TextButton", {
			Name = f.Text,
			Text = "",
			Size = UDim2.fromOffset(w, 38),
			LayoutOrder = #self._filters,
			ZIndex = self._z + 1,
		}, bar)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, btn)
		f.Button, f.Rim = btn, Chrome.stroke(btn, f.Color, 2)
		f.Label = self:Text(btn, "Label", 22, 0, 19, w, { Text = f.Text })
		Parts.interact(btn)
		btn.Activated:Connect(function()
			self._filter = f
			self._grid.CanvasPosition = Vector2.zero
			self:_draw()
		end)
		table.insert(self._filters, f)
	end
	filter({
		Text = "All",
		Color = WHITE,
		None = def.empty,
		Test = function()
			return true
		end,
	})
	for _, f in def.filters do
		filter(f)
	end
	for _, rarity in RARITIES do
		filter({
			Text = rarity,
			Color = Display.RarityColor[rarity],
			Own = true, -- shown while one is owned
			Test = function(row)
				return Display.Dice[row.Id].Rarity == rarity
			end,
		})
	end
	self._filter = self._filters[1]

	self._grid = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, GRID_Y),
		Size = UDim2.fromOffset(Scene.W, Scene.H - GRID_Y),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = self._z,
	}, root)
	Chrome.scrollBar(self._grid)
	self._grid:SetAttribute("GuideTarget", def.guide)
	self._none = self:Text(root, "None", 28, 140, 270, Scene.W - 280, { Text = "", TextWrapped = true }, 3)
	self._none.Size = UDim2.fromOffset(Scene.W - 280, 90)
	self.Shell:OnClose(function()
		self:_stop()
	end)
	return self
end

function DicePicker:_stop()
	if self._building then
		task.cancel(self._building)
		self._building = nil
	end
end

-- The row's card at slot i, built again only when its level changed.
function DicePicker:_card(row, i: number)
	local Z, sig = self._z, row.Level
	local c = self._cards[row.Id]
	if c == nil or c.Sig ~= sig then
		if c then
			c.Frame:Destroy()
		end
		local card = make("TextButton", {
			Name = "Die_" .. row.Id,
			Text = "",
			BackgroundTransparency = 0.18,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			ZIndex = Z + 1,
		}, self._grid)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
		local rim = Chrome.stroke(card, WHITE, 2)
		RewardCell.Build(card, {
			Kind = "Die",
			Id = row.Id,
			Text = `Lv. {row.Level}`,
			Label = Display.Dice[row.Id].Name,
		}, (CARD_W - CELL) / 2, 7, CELL, Z + 1, i)
		local foot = self:Text(card, "Foot", 18, 3, CELL + 23, CARD_W - 6, { Text = "", RichText = true }, 2)
		local tick = make("ImageLabel", {
			Name = "Equipped",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CARD_W - 14, 15),
			Size = UDim2.fromOffset(30, 26),
			ZIndex = Z + 7,
		}, card)
		Parts.image(tick, BagSprites.EquippedCheck)
		Parts.interact(card)
		card.Activated:Connect(function()
			self.Shell:Close()
			self._def.pick(row.Id)
		end)
		c = { Frame = card, Rim = rim, Foot = foot, Tick = tick, Sig = sig }
		self._cards[row.Id] = c
	end
	local chosen = row.Id == self._selected
	c.Frame.Visible = true
	c.Frame.Position =
		UDim2.fromOffset(6 + CARD_W / 2 + (i - 1) % COLS * PITCH, PAD + CARD_H / 2 + (i - 1) // COLS * ROW_H)
	c.Frame.BackgroundColor3 = if chosen then rgb(74, 62, 128) else rgb(16, 11, 34)
	c.Rim.Color = if chosen then WHITE elseif row.Lit then GREEN else rgb(112, 92, 168)
	c.Rim.Thickness = if chosen then 5 elseif row.Lit then 3 else 2
	c.Tick.Visible = row.Equipped == true
	c.Foot.Text = row.Foot
	c.Foot.TextSize = Parts.fitSize(c.Foot.ContentText, CARD_W - 12, 19, 11) -- without the colour codes
end

function DicePicker:_draw()
	self:_stop()
	for _, f in self._filters do
		f.Button.Visible = not f.Own
		for _, row in self._rows do
			f.Button.Visible = f.Button.Visible or f.Test(row)
		end
	end
	if not self._filter.Button.Visible then
		self._filter = self._filters[1]
	end
	for _, f in self._filters do
		local on = f == self._filter
		f.Button.BackgroundColor3 = if on then f.Color:Lerp(BLACK, 0.42) else rgb(20, 14, 40)
		f.Button.BackgroundTransparency = if on then 0 else 0.15
		f.Rim.Color = if on then WHITE else f.Color:Lerp(BLACK, 0.25)
		f.Label.TextColor3 = if on then WHITE else f.Color:Lerp(WHITE, 0.25)
	end
	local list = {}
	for _, row in self._rows do
		if self._filter.Test(row) then
			table.insert(list, row)
		end
	end
	for _, c in self._cards do
		c.Frame.Visible = false
	end
	self._none.Text = if #list == 0 then self._filter.None or "" else ""
	self._grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / COLS) * ROW_H + PAD)
	for i = 1, math.min(FIRST, #list) do
		self:_card(list[i], i)
	end
	if #list > FIRST then
		self._building = task.spawn(function()
			for i = FIRST + 1, #list do
				if (i - FIRST) % BATCH == 1 then
					RunService.Heartbeat:Wait()
				end
				self:_card(list[i], i)
			end
			self._building = nil
		end)
	end
end

function DicePicker:Show(rows, selected: string?)
	self._rows, self._selected = rows, selected
	if self:IsOpen() then
		self:_draw()
	end
end

function DicePicker:Open()
	self:_draw()
	self.Shell:Open()
end

function DicePicker:IsOpen(): boolean
	return self.Shell:IsOpen()
end

return DicePicker
