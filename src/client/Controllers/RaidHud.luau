-- "The Culling" on the match HUD (snapshot.Fight.Score, server Rules/RaidScore): the score bar with its round clock and the cards
-- already taken, and under it the three rule cards of a won round. All of it stands at the left edge: the fight goes on behind it.
-- The travelling raids (snapshot.Fight.Travel, server Rules/RaidTravel) offer cards during a ride, and the war wagon has its TURN button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("RaidRules"))
local Chrome = require(script.Parent.Bag.Chrome)
local HudLogic = require(script.Parent.HudLogic)
local NetClient = require(script.Parent.NetClient)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local WHITE = UiKit.WHITE
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(14, 16, 30)
local GREEN = Color3.fromRGB(60, 240, 150) -- the map's score boards
local RED = Color3.fromRGB(255, 84, 84)
local GOLD = Chrome.Frame
local ICON = 256 -- one cell of the 3x3 icon sheet, in RaidRules.List order
local CARD_W, CARD_H, GAP = 410, 124, 12
local LEFT, TOP = 24, 124 -- under Roblox's own top bar, which is 58 px tall on a phone
local LOW = 10 -- seconds: the clock turns red
local TURN = 132 -- px, the TURN button

local RaidHud = {}
RaidHud.__index = RaidHud

local cellOf: { [string]: { Sheet: string, At: Vector2 } } = {}
for i, rule in Rules.List do
	cellOf[rule.Id] = { Sheet = Sprites.Hud.RaidRules, At = Vector2.new((i - 1) % 3, (i - 1) // 3) * ICON }
end
local function second(i: number)
	return { Sheet = Sprites.Hud.RaidCards, At = Vector2.new((i - 1) % 4, (i - 1) // 4) * ICON }
end
for i, rule in Rules.March do
	cellOf[rule.Id] = second(i)
end
for i, rule in Rules.Deals do
	cellOf[rule.Id] = second(#Rules.March + i)
end
cellOf.Turn = second(#Rules.March + #Rules.Deals + 1)

local function text(parent: Instance, props: { [string]: any })
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	local t = make("TextLabel", props, parent)
	make("UIStroke", { Color = INK, Thickness = 2 }, t):SetAttribute("Rim", 2)
	return t
end

local function show(image: ImageLabel, id: string)
	image.Image, image.ImageRectOffset = cellOf[id].Sheet, cellOf[id].At
end

local function icon(parent: Instance, props: { [string]: any }, id: string?)
	props.BackgroundTransparency = 1
	props.ImageRectSize = Vector2.new(ICON, ICON)
	local image = make("ImageLabel", props, parent)
	if id then
		show(image, id)
	end
	return image
end

-- root = the whole screen in design px.
function RaidHud.new(root: Instance)
	local self = setmetatable({}, RaidHud)
	local box = make("Frame", {
		Name = "ScoreBox",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(LEFT, TOP),
		Visible = false,
		Size = UDim2.fromOffset(CARD_W, 94),
	}, root)
	self.box = box
	local strip =
		Chrome.strip(box, { Size = UDim2.new(1, -40, 0, 46), Position = UDim2.fromOffset(40, 8), Radius = 23 })
	strip:FindFirstChildOfClass("UIStroke").Color = GOLD
	local track, fill = Chrome.track(strip, {
		Size = UDim2.new(1, -164, 0, 18),
		Position = UDim2.fromOffset(36, 14),
	}, GREEN)
	track.Name = "Track"
	self.fill = fill
	self.points = text(strip, {
		Name = "Points",
		Text = "",
		TextSize = 25,
		TextColor3 = GREEN,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 0),
		Size = UDim2.new(0, 104, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})
	local clock = make("Frame", {
		Name = "Clock",
		BackgroundColor3 = Chrome.FieldFill,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(62, 62),
		ZIndex = 3,
	}, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, clock)
	self.ring = Chrome.stroke(clock, GOLD, 4)
	self.secs = text(clock, { Name = "Seconds", Text = "", TextSize = 30, Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	self.taken = make("Frame", { -- the cards this player already has
		Name = "Taken",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(72, 56),
		Size = UDim2.new(1, -72, 0, 36),
	}, box)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, self.taken)

	local deck = make("Frame", {
		Name = "RuleCards",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(CARD_W, 3 * CARD_H + 2 * GAP + 48),
		Visible = false,
		ZIndex = 20,
	}, root)
	self.deck = deck
	self.title = text(
		deck,
		{ Name = "Title", Text = "", TextSize = 30, TextColor3 = GOLD, Size = UDim2.new(1, 0, 0, 40), ZIndex = 21 }
	)
	self.cards = {}
	for slot = 1, 3 do
		local card = make("TextButton", {
			Name = "Card" .. slot,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CARD_W / 2, 48 + (slot - 0.5) * CARD_H + (slot - 1) * GAP),
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			ZIndex = 20,
		}, deck)
		make("UICorner", { CornerRadius = UDim.new(0, 20) }, card)
		make("UIGradient", { Color = ColorSequence.new(Chrome.Fill.Top, Chrome.Fill.Bottom), Rotation = 90 }, card)
		local rim = Chrome.stroke(card, GOLD, 4)
		local scale = make("UIScale", {}, card)
		local art = icon(card, { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(100, 100), ZIndex = 21 })
		local name = text(card, {
			Name = "RuleName",
			TextSize = 25,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(120, 12),
			Size = UDim2.fromOffset(CARD_W - 130, 28),
			ZIndex = 21,
		})
		local about = text(card, {
			Name = "RuleText",
			TextSize = 19,
			RichText = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(120, 42),
			Size = UDim2.fromOffset(CARD_W - 132, 66),
			ZIndex = 21,
		})
		local pick = make("TextLabel", { -- the whole card is the button
			Name = "Pick",
			Text = "PICK",
			Font = FONT,
			TextSize = 21,
			TextColor3 = INK,
			BackgroundColor3 = GOLD,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -14, 1, -10),
			Size = UDim2.fromOffset(104, 30),
			ZIndex = 21,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, pick)
		UiKit.wire(card, function(state: string)
			scale.Scale = if state == "Pressed" then 0.97 elseif state == "Hover" then 1.04 else 1
			rim.Color = if state == "Normal" then GOLD else WHITE
		end)
		card:SetAttribute("CustomClickSound", true)
		card.Activated:Connect(function()
			if self.offer == nil then
				return
			end
			self.offer = nil
			deck.Visible = false -- the server's snapshot brings them back if it said no
			task.spawn(NetClient.Request, "PickRule", slot)
		end)
		self.cards[slot] = { Art = art, Name = name, Text = about }
	end

	-- the war wagon: swings the whole board round, then loads
	local turn = make("TextButton", {
		Name = "TurnBoard",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(TURN, TURN),
		Visible = false,
		ZIndex = 20,
	}, root)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, turn)
	self.turnShade = make("UIGradient", { Rotation = 90 }, turn)
	self.turnRim = Chrome.stroke(turn, GOLD, 5)
	local turnScale = make("UIScale", {}, turn)
	self.turnArt = icon(turn, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.74, 0.74),
		ZIndex = 21,
	}, "Turn")
	self.turnText = text(turn, {
		Name = "Word",
		Text = "TURN",
		TextSize = 28,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 32),
		ZIndex = 22,
	})
	UiKit.wire(turn, function(state: string)
		turnScale.Scale = if state == "Pressed" then 0.94 elseif state == "Hover" then 1.05 else 1
	end)
	turn:SetAttribute("CustomClickSound", true)
	turn.Activated:Connect(function()
		if self.turnReady then
			self.turnReady = false
			task.spawn(NetClient.Request, "TurnBoard")
		end
	end)
	self.turn = turn
	return self
end

-- Phones: the die tiles fill the left corner, so the rule cards stand at the right edge and the TURN button over the tiles.
function RaidHud:Place(phone: boolean)
	self.deck.Position = if phone then UDim2.new(1, -LEFT - CARD_W, 0, TOP) else UDim2.fromOffset(LEFT, TOP + 100)
	local tilesW, tilesH = HudLogic.slotsSize(HudLogic.PHONE_COLS)
	local k = HudLogic.GROUP_K
	self.turn.Position = if phone
		then UDim2.new(0, 18 + tilesW * k / 2, 1, -(18 + tilesH * k + GAP + TURN / 2))
		else UDim2.new(1, -LEFT - TURN / 2, 0.5, 30)
end

-- A new snapshot: score = Fight.Score or nil, travel = Fight.Travel or nil.
function RaidHud:Sync(score: any, travel: any)
	self.score, self.travel = score, travel
	self.box.Visible = score ~= nil
	local offer = score and score.Offer or travel and travel.Offer
	self.offer = offer
	self.deck.Visible = offer ~= nil
	if offer then
		for slot, id in offer.Options do
			local card, rule = self.cards[slot], Rules.ById[id]
			show(card.Art, id)
			card.Name.Text = rule.Name
			card.Text.Text = if rule.Price
				then `<font color="#ff8478">{rule.Price}</font>\n<font color="#6cf0a4">{rule.Text}</font>`
				else rule.Text
		end
	end
	self.turn.Visible = travel ~= nil and travel.TurnAt ~= nil
	if score == nil then
		self.round = nil
		return
	end
	TweenService
		:Create(
			self.fill,
			TweenInfo.new(0.25),
			{ Size = UDim2.fromScale(math.clamp(score.Have / score.Need, 0, 1), 1) }
		)
		:Play()
	self.points.Text = `{score.Have}/{score.Need}`
	local taken = score.Rules or {}
	if self.takenCount ~= #taken then
		self.takenCount = #taken
		for _, child in self.taken:GetChildren() do
			if child:IsA("ImageLabel") then
				child:Destroy()
			end
		end
		for i, id in taken do
			icon(self.taken, { LayoutOrder = i, Size = UDim2.fromOffset(36, 36) }, id)
		end
	end
end

-- Every frame: the countdowns.
function RaidHud:Tick(now: number, mult: number)
	local score, travel = self.score, self.travel
	if score then
		local left = HudLogic.secondsLeft(score.At, now, mult)
		if self.secs.Text ~= tostring(left) then
			self.secs.Text = tostring(left)
			local low = left <= LOW
			self.secs.TextColor3, self.ring.Color = if low then RED else WHITE, if low then RED else GOLD
		end
	end
	if travel and travel.TurnAt then
		local left = HudLogic.secondsLeft(travel.TurnAt, now, mult)
		local word = if left > 0 then tostring(left) else "TURN"
		if self.turnWord ~= word then
			self.turnWord, self.turnText.Text = word, word
			self.turnReady = left == 0
			self.turnRim.Color = if left == 0 then GOLD else Chrome.FieldFill
			self.turnArt.ImageTransparency = if left == 0 then 0 else 0.55
			self.turnShade.Color = if left == 0
				then ColorSequence.new(Color3.fromRGB(64, 122, 226), Color3.fromRGB(24, 48, 128))
				else ColorSequence.new(Chrome.Fill.Top, Chrome.Fill.Bottom)
		end
	end
	if self.offer then
		local words = if score
			then "PICK A RULE"
			elseif travel and travel.Kind == "Barge" then "THE GATE WANTS A PRICE"
			else "PICK A CARD"
		local title = `{words}  {HudLogic.secondsLeft(self.offer.At, now, mult)}s`
		if self.title.Text ~= title then
			self.title.Text = title
		end
	end
end

return RaidHud
