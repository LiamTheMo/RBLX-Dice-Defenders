-- Roll menu view (mockup Assets/UI/roll menu/mockup_v5.png): one picture fills the whole window. On it the featured dice as real turning models, the
-- two pity bars and three big buttons (ROLL 1, the big roll, AUTO ROLL); a glass column on the right sells Gems (or Lapis) and boosts. ODDS and the
-- gear sit at the top right of the picture. The top line stands above the content box (y < 0), right under the title banner.
-- View.new(slot, look: { Back = image id, Spots = where the featured dice float }) -> :Render(state) :SetRolling({ Max }?) :SetActive(on)
--   :OnRoll(cb(count, isMax)) :OnAuto(cb) :OnOdds(cb) :OnGear(cb) :OnBuy(cb(id)) :Destroy()
-- state = { Featured = { [1..3] = { Id, Rarity, Name }? }, Period = seconds between banners?, Secret = a hidden one stands behind them?,
--   Pity = RollLogic.pityBars ({} while loading), Buttons = RollLogic.buttons, Currency = "Gems" | "Lapis", Region = true when rolling is not allowed here,
--   Auto = { On, Price = Robux while it is not owned? }, Tiles = RollLogic.tiles }
-- Visual only: no NetClient, no game data.

local RunService = game:GetService("RunService")

local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Showcase = require(script.Parent.Parent.Dice.Showcase)
local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local RollLogic = require(script.Parent.RollLogic)
local RollSprites = require(script.Parent.RollSprites)
local Scene = require(script.Parent.Parent.Scene)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local ShopSprites = require(script.Parent.Parent.Shop.ShopSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local TOP, STAGE = Scene.TOP, Scene.STAGE
local NAME_Y, PILL_Y, PITY_Y = 350, 370, 440
local NAME_W, PILL_W = 176, 132
local HIDDEN = { X = 606, Y = 262, Edge = 128 } -- the Secret nobody is told about: half behind the right die, lower
local SHOP = { W = Scene.COLUMN.W, Row = 76 }
local MONEY = { Gems = Sprites.Gem, Lapis = Sprites.Lapis }
local WHITE, GOLD, GREEN = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 102), Color3.fromRGB(150, 240, 96)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local BUTTONS = { -- { x, w }, the dice on it and their height
	{ Name = "Roll1", At = { 0, 196 }, Look = Scene.LOOK.Green, Art = RollSprites.Die1, ArtH = 42 },
	{ Name = "Roll10", At = { 206, 232 }, Look = Scene.LOOK.Green, Art = RollSprites.Dice3, ArtH = 50 },
	{ Name = "AutoRoll", At = { 448, 224 }, Look = Scene.LOOK.Purple, Art = RollSprites.Dice6, ArtH = 52 },
}

local View = setmetatable({}, Scene)
View.__index = View

function View.new(slot, look)
	local self = setmetatable({}, View)
	self:Build(slot, "RollView", look.Back)
	local Z = self._z
	self._spots = look.Spots
	self:_stage(look)
	self._shop = self:Column("Shop")

	self._buttons = {}
	for i, def in BUTTONS do
		self._buttons[i] = self:Button(def)
	end
	self._buttons[3].Button.Activated:Connect(function()
		self._onAuto()
	end)
	for i = 1, 2 do
		local b = self._buttons[i]
		b.Button.Activated:Connect(function()
			if b.State then
				self._onRoll(b.State.Count, i == 2)
			end
		end)
	end

	local odds = self:Corner("OddsDetails", STAGE.W - 152, 98, "ODDS")
	odds.Activated:Connect(function()
		self._onOdds()
	end)
	local gear = self:Corner("RollSettings", STAGE.W - 44, 44)
	make("ImageLabel", {
		Name = "Gear",
		BackgroundTransparency = 1,
		Image = Sprites.TopBar.Settings,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = Z + 8,
	}, gear)
	gear.Activated:Connect(function()
		self._onGear()
	end)
	return self
end

function View:_stage(look)
	local Z, root = self._z, self._root
	self:Text(root, "Heading", 38, 4, TOP + 18, 330, { Text = "FEATURED", TextXAlignment = LEFT }, 4)
	self._sub = self:Text(root, "Sub", 22, 5, TOP + 52, 330, { Text = "", TextColor3 = GOLD, TextXAlignment = LEFT }, 3)

	local world = self:Viewport() -- every featured die stands in this one
	self._featured, self._names, self._pills, self._glows = {}, {}, {}, {}
	for i, at in look.Spots do
		self._glows[i] = self:Glow(root, at)
		self._featured[i] = Showcase.new(world, Scene.Spot(at), at.Edge / 100, i * 1.7)
		self._names[i] = self:Text(root, "DieName" .. i, 29, at.X - NAME_W / 2, NAME_Y, NAME_W, { Text = "" }, 3)
	end

	-- the hidden Secret: its shape, no name
	local hidden = make(
		"Frame",
		{ Name = "Hidden", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 1 },
		root
	)
	local glow = self:Glow(hidden, HIDDEN)
	glow.ImageColor3, glow.ZIndex = Parts.RarityColor.Secret, Z + 2
	make("ImageLabel", {
		Name = "Shape",
		BackgroundTransparency = 1,
		Image = BagSprites.RandomDieSecret.Image,
		ImageColor3 = rgb(24, 6, 12),
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(HIDDEN.X, HIDDEN.Y),
		Size = UDim2.fromOffset(HIDDEN.Edge, HIDDEN.Edge),
		ZIndex = Z + 3, -- behind the dice
	}, hidden)
	self:Text(hidden, "Mark", 50, HIDDEN.X - 20, HIDDEN.Y + 6, 80, { Text = "?", TextColor3 = rgb(255, 70, 80) }, 3)
	self._hidden = hidden

	self._pity = make("Frame", {
		Name = "Pity",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, PITY_Y),
		Size = UDim2.fromOffset(STAGE.W - 16, 50),
		ZIndex = Z + 5,
	}, root)
end

function View:_paintButtons()
	local state, rolling = self._state, self._rolling
	if state == nil then
		return
	end
	for i = 1, 2 do
		local b, s = self._buttons[i], state.Buttons[i]
		b.State = s
		local on = s.Enabled == true and not rolling -- rolling: every button reads disabled
		local busy = rolling and (rolling.Max == true) == (i == 2)
		local label = if busy then "ROLLING..." elseif s.Count > 10 then `MAX x{s.Count}` else `ROLL {s.Count}`
		local price = if type(s.Price) == "number" then NumberFormat.Commas(s.Price) else s.Price
		self:Paint(
			b,
			on,
			label,
			if state.Region then "Not in your region" else price,
			if state.Region then nil else MONEY[state.Currency]
		)
		b.Button:SetAttribute("GuideRollEnabled", on)
	end
	local auto = state.Auto
	self:Paint(
		self._buttons[3],
		not state.Region and not rolling,
		"AUTO ROLL",
		if auto.Price then NumberFormat.Commas(auto.Price) elseif auto.On then "ON" else "OFF",
		if auto.Price then ShopSprites.Robux.Image else nil
	)
end

-- The shop column: one row per product, its price button on the right.
function View:_paintShop()
	local Z, list = self._z, self._state.Tiles
	self._shop:ClearAllChildren()
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, self._shop)
	Chrome.stroke(self._shop, rgb(128, 98, 190), 2)
	self._shop.Visible = #list > 0
	self._shop.Size = UDim2.fromOffset(SHOP.W, #list * SHOP.Row + 4)
	for i, item in list do
		local y = 2 + (i - 1) * SHOP.Row
		local mid = y + SHOP.Row / 2
		if i > 1 then
			self:Line(self._shop, y)
		end
		local art = ShopSprites[item.Art] or BagSprites[if item.Tone == "Super" then "PotionSuper" else "PotionRoll"]
		make("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = art.Image,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(44, mid),
			Size = UDim2.fromOffset(60, 60),
			ZIndex = Z + 2,
		}, self._shop)
		local name = self:Text(self._shop, "Name", 25, 96, mid - 11, 164, { Text = item.Name, TextXAlignment = LEFT })
		Parts.fit(name, 156, 25, 14)
		self:Text(self._shop, "Sub", 17, 96, mid + 15, 164, {
			Text = item.Sub,
			TextColor3 = rgb(214, 204, 238),
			TextXAlignment = LEFT,
		}, 2)
		if item.Tag then
			local x = 96 + Parts.measure(name.Text, name.TextSize) + 9 -- right behind the name
			self:Text(
				self._shop,
				"Tag",
				18,
				x,
				mid - 10,
				260 - x,
				{ Text = item.Tag, TextColor3 = GREEN, TextXAlignment = LEFT },
				2
			)
		end
		local buy = Parts.button(self._shop, {
			Name = item.Id,
			Style = if item.Enabled then "Green" else "Grey",
			Label = item.Label or NumberFormat.Commas(item.Price),
			Icon = if item.Label then nil else ShopSprites.Robux,
			TextSize = 25,
			Size = UDim2.fromOffset(106, 48),
			Enabled = item.Enabled,
		})
		buy.Position = UDim2.fromOffset(SHOP.W - 118, mid - 24)
		buy.ZIndex, buy.Label.ZIndex = Z + 5, Z + 7
		if buy:FindFirstChild("Icon") then
			buy.Icon.ZIndex = Z + 7
		end
		if item.Enabled then
			buy.Activated:Connect(function()
				self._onBuy(item.Id)
			end)
		else
			buy.Active, buy.Selectable = false, false
		end
	end
end

function View:Render(state)
	self._state = state
	for _, pill in self._pills do
		pill:Destroy()
	end
	table.clear(self._pills)
	for i, d in self._featured do
		local item = state.Featured[i]
		d.set(item and item.Id)
		self._names[i].Text = item and item.Name or ""
		Parts.fit(self._names[i], NAME_W, 29, 16)
		self._glows[i].Visible = item ~= nil
		if item then
			self._glows[i].ImageColor3 = Parts.RarityColor[item.Rarity]
			local pill = Parts.Pill(self._root, item.Rarity, item.Rarity, { W = PILL_W, H = 32, TextSize = 21 })
			pill.Position = UDim2.fromOffset(self._spots[i].X - PILL_W / 2, PILL_Y)
			pill.ZIndex, pill.Label.ZIndex = self._z + 7, self._z + 8
			table.insert(self._pills, pill)
		end
	end
	self._hidden.Visible = state.Secret == true
	self._pity:ClearAllChildren()
	local w = (STAGE.W - 16 - 26) / 2
	for i, bar in state.Pity do
		local x, tone = (i - 1) * (w + 26), Parts.Tone[bar.Rarity] or GOLD
		self:Text(self._pity, bar.Rarity, 23, x + 4, 14, 160, {
			Text = `{bar.Rarity} pity`,
			TextColor3 = tone:Lerp(WHITE, 0.3),
			TextXAlignment = LEFT,
		})
		self:Text(self._pity, bar.Rarity .. "Count", 21, x + w - 174, 14, 170, {
			Text = `{NumberFormat.Commas(bar.Count)} / {NumberFormat.Commas(bar.Max)}`,
			TextXAlignment = RIGHT,
		})
		local _, fill = Chrome.track(self._pity, {
			Name = "Track" .. bar.Rarity,
			Position = UDim2.fromOffset(x, 34),
			Size = UDim2.fromOffset(w, 14),
			ZIndex = self._z + 6,
		}, tone)
		local fraction = RollLogic.pityFraction(bar.Count, bar.Max)
		fill.Size, fill.Visible = UDim2.fromScale(math.max(fraction, 0.03), 1), fraction > 0
	end
	self:_tick()
	self:_paintShop()
	self:_paintButtons()
end

function View:_tick()
	local period = self._state and self._state.Period
	local left = if period then math.ceil(period - workspace:GetServerTimeNow() % period) else 0
	self._sub.Text = if period then string.format("Changes in %d:%02d", left // 60, left % 60) else "Rate up!"
end

-- The countdown and the dice only move while the menu is open.
function View:SetActive(on: boolean)
	if self._beat then
		self._beat:Disconnect()
		self._beat = nil
	end
	for _, d in self._featured do
		d.props(on)
	end
	if on then
		self._beat = RunService.Heartbeat:Connect(function()
			self:_tick()
			if SettingsLogic.get("reducedMotion") ~= true then
				local t = os.clock()
				for _, d in self._featured do
					d.pose(t)
				end
			end
		end)
	end
end

-- Greys the buttons ("ROLLING...") until nil; the roll itself plays as the cutscene.
function View:SetRolling(state)
	self._rolling = state
	self:_paintButtons()
end

function View:OnRoll(cb)
	self._onRoll = cb
end

function View:OnAuto(cb)
	self._onAuto = cb
end

function View:OnOdds(cb)
	self._onOdds = cb
end

function View:OnGear(cb)
	self._onGear = cb
end

function View:OnBuy(cb)
	self._onBuy = cb
end

function View:Destroy()
	self:SetActive(false)
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._root:Destroy()
end

return View
