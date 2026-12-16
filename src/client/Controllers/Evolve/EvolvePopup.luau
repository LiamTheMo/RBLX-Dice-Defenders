-- Evolve panel: opened by a tap on a die in the Evolver NPC's picker (Evolve/Evolve). Left the die at its current stage with its star track, an arrow, the
-- evolved preview (gold glow, gold star), the new EVO row text, the material cost cell (have / need, red when short) and a confirm
-- button (grey with a padlock until every requirement is met). Pure view: state comes from Bag/EvolveLogic, a confirm is reported
-- through OnConfirm, a tap on a cost cell through OnMaterial; the Evolve menu sends EvolveDie. The same design-px layout on phone and desktop
-- (a UIScale fits it inside the menu window). Chrome and dismiss rules copy Bag/QtyPopup (backdrop tap and the X close it).
-- EvolvePopup.new(parent, z) -> popup :Open(state, ctx) :Set(state, ctx) :Celebrate() :OnConfirm(cb()) :OnMaterial(cb(ids)) :Hide() :IsOpen()
-- ctx = { Id, Name, Materials = { [itemId] = { Name } } }; state = EvolveLogic.state(...).

local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local EvolveLogic = require(script.Parent.EvolveLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local Shared = require(script.Parent.Parent.SharedSprites)
local RewardCell = require(script.Parent.Parent.RewardCell)
local PipAbilities = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PipAbilities"))

local make = UiKit.make
local W, SIDE, GAP = 480, 22, 10
local CELL = 96 -- every die and cost cell on this panel is this one square size
local GOLD = Color3.fromRGB(255, 200, 40)
local RED = Color3.fromRGB(255, 96, 96)
local YELLOW = Color3.fromRGB(255, 214, 40)

local EvolvePopup = {}
EvolvePopup.__index = EvolvePopup

-- "★★" as rich text: earned stars gold, the rest grey.
local function starText(flags: { boolean }): string
	local parts = {}
	for i, on in flags do
		parts[i] = ('<font color="%s">\u{2605}</font>'):format(if on then "#FFC828" else "#5F5F69")
	end
	return table.concat(parts, " ")
end

function EvolvePopup.new(parent: GuiObject, z: number)
	local self = setmetatable({}, EvolvePopup)
	self._parent, self._open, self._z = parent, false, z
	self._onConfirm, self._onMaterial, self._state = nil, nil, nil

	local backdrop = make("TextButton", {
		Name = "EvolveBackdrop",
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = z,
	}, parent)
	backdrop.Activated:Connect(function()
		self:Hide()
	end)
	self._backdrop = backdrop

	local win = make("Frame", {
		Name = "Panel",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, 440),
		ZIndex = z + 1,
	}, backdrop)
	Chrome.window(win, z + 1)
	self._win = win
	self._scale = make("UIScale", {}, win)
	local sink = make("TextButton", { -- a click on the panel itself must not reach the backdrop
		Name = "Sink",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 2,
	}, win)
	sink.Active = true
	self._body =
		make("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 3 }, win)

	-- Title ribbon (the Bag's banner art, orange to yellow) and the Bag's close X with a 44 real px hit box.
	local rw = 260
	local rh = math.floor(rw * 112 / 844)
	local ribbon = make("ImageLabel", {
		Name = "Ribbon",
		BackgroundTransparency = 1,
		Image = Shared.Banner.Image,
		ScaleType = Enum.ScaleType.Stretch,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(-math.floor(W * 0.045), -math.floor(W * 0.008)),
		Size = UDim2.fromOffset(rw, rh),
		ZIndex = z + 20,
	}, win)
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 160, 40), YELLOW) }, ribbon)
	local titleBox = make("Frame", {
		Name = "Banner",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(ribbon.Position.X.Offset + math.floor(rw * 0.11), ribbon.Position.Y.Offset),
		Size = UDim2.fromOffset(math.floor(rw * 0.62), 30),
		ZIndex = z + 21,
	}, win)
	local title = Parts.text(titleBox, {
		Name = "Text",
		Text = "Evolve",
		TextSize = math.floor(rh * 0.77),
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 1),
	}, 3)
	title.UIStroke.Color = Color3.fromRGB(120, 54, 0)
	title.UIStroke.Transparency = 0.35
	local close = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		Image = Shared.CloseX.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(W - 6, 6),
		Size = UDim2.fromOffset(64, 64),
		ZIndex = z + 22,
	}, win)
	Parts.interact(close, function(state)
		close.Image = Shared[if state == "Pressed"
			then "CloseXPressed"
			elseif state == "Hover" then "CloseXHover"
			else "CloseX"].Image
	end)
	close.Activated:Connect(function()
		self:Hide()
	end)
	self._close = close

	-- the die rows hold rebuilt cells; the confirm button is built once
	self._stage = make("Frame", { Name = "Stage", BackgroundTransparency = 1, ZIndex = z + 4 }, self._body)
	self._text =
		make("Frame", { Name = "EvoText", BackgroundColor3 = Color3.fromRGB(30, 30, 42), ZIndex = z + 4 }, self._body)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, self._text)
	make("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.4 }, self._text)
	self._cost = make("Frame", { Name = "Cost", BackgroundTransparency = 1, ZIndex = z + 4 }, self._body)
	self._confirm = Parts.button(self._body, {
		Name = "Confirm",
		Style = "Yellow",
		Label = "\u{2605} EVOLVE",
		TextSize = 30,
		Icon = Shared.Padlock,
		Size = UDim2.fromOffset(220, 56),
	})
	self._confirm:SetAttribute("GuideTarget", "GuideEvolve")
	self._confirm.Activated:Connect(function()
		local st = self._state
		if st == nil then
			return
		end
		if st.State ~= "Ready" then -- disabled still fires: say what is missing
			if self._onHint then
				self._onHint(EvolveLogic.HINT[st.State] or "Not available")
			end
			return
		end
		if self._onConfirm then
			self._onConfirm()
		end
	end)
	return self
end

-- One die cell (the shared reward-cell look, CELL square) with its star track under it, at x inside the stage frame.
function EvolvePopup:_dieCell(x: number, id: string, name: string, stars: { boolean }, evolved: boolean)
	local z = self._z + 5
	local holder = make("Frame", {
		Name = if evolved then "Next" else "Current",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(CELL, CELL + 30),
		ZIndex = z,
	}, self._stage)
	RewardCell.Build(holder, { Kind = "Die", Id = id, Text = "", Label = name }, 0, 0, CELL, z, 1)
	local track = Parts.text(holder, {
		Name = "Stars",
		Text = starText(stars),
		RichText = true,
		TextSize = 24,
		Position = UDim2.fromOffset(0, CELL + 2),
		Size = UDim2.fromOffset(CELL, 26),
		ZIndex = z + 5,
	}, 2)
	track.TextTruncate = Enum.TextTruncate.None
	if evolved then -- the preview: a gold glow frame and a gold star badge on the cell
		local rim = make("Frame", {
			Name = "Glow",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-6, -6),
			Size = UDim2.fromOffset(CELL + 12, CELL + 12),
			ZIndex = z + 4,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0, 18) }, rim)
		make("UIStroke", { Color = GOLD, Thickness = 4 }, rim)
		Parts.text(holder, {
			Name = "Badge",
			Text = "\u{2605}",
			TextSize = 34,
			TextColor3 = GOLD,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(CELL + 4, -6),
			Size = UDim2.fromOffset(36, 36),
			ZIndex = z + 6,
		}, 3)
	end
	return holder
end

function EvolvePopup:_render(state, ctx)
	local z = self._z + 5
	self._state = state
	self._stage:ClearAllChildren()
	self._cost:ClearAllChildren()
	local maxed = state.State == "Maxed"
	local k = if self._parent.Size.X.Offset > 0 then self._parent.AbsoluteSize.X / self._parent.Size.X.Offset else 1
	local s = math.clamp(self._scale.Scale, 0.1, 10)
	local minD = math.ceil(44 / (math.max(k, 0.01) * s)) -- design px that make 44 real px

	-- row A: current cell, arrow, evolved preview (a maxed die shows the current cell alone)
	local y = 44
	local arrowW, gap = 48, 14
	local rowW = if maxed then CELL else CELL * 2 + arrowW + gap * 2
	local x0 = math.floor((W - rowW) / 2)
	self._stage.Position, self._stage.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(W, CELL + 34)
	self:_dieCell(x0, ctx.Id, ctx.Name, EvolveLogic.stars(state.Stage, state.Max), false)
	if not maxed then
		Parts.text(self._stage, {
			Name = "Arrow",
			Text = "\u{25B6}",
			TextSize = 38,
			TextColor3 = GOLD,
			Position = UDim2.fromOffset(x0 + CELL + gap, math.floor(CELL / 2) - 22),
			Size = UDim2.fromOffset(arrowW, 44),
			ZIndex = z + 5,
		}, 3)
		self:_dieCell(
			x0 + CELL + gap * 2 + arrowW,
			ctx.Id,
			ctx.Name,
			EvolveLogic.stars(state.Stage, state.Max, true),
			true
		)
	end
	y += CELL + 34 + GAP

	-- row B: the EVO row the next stage adds (PipAbilities), under a gold star chip
	local text, label = "", ""
	if state.Next then
		for _, row in PipAbilities.rows(ctx.Id) or {} do
			if row.Key == "evo" .. state.Next then
				text, label = row.Text, row.Label
			end
		end
	end
	local showText = text ~= ""
	self._text.Visible = showText
	self._text:ClearAllChildren()
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, self._text)
	make("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.4 }, self._text)
	if showText then
		local chipW = 64
		local textW = W - 2 * SIDE - chipW - 24
		local size = 18
		local wrapped = TextService:GetTextSize(text, size, Enum.Font.Nunito, Vector2.new(textW, 1e5))
		local h = math.max(minD, math.ceil(wrapped.Y) + 14)
		self._text.Position, self._text.Size = UDim2.fromOffset(SIDE, y), UDim2.fromOffset(W - 2 * SIDE, h)
		Parts.text(self._text, {
			Name = "Star",
			Text = "\u{2605}",
			TextSize = 26,
			TextColor3 = GOLD,
			Position = UDim2.fromOffset(6, math.floor(h / 2) - 22),
			Size = UDim2.fromOffset(chipW, 26),
			ZIndex = z + 5,
		}, 2)
		Parts.text(self._text, {
			Name = "Range",
			Text = label,
			TextSize = 17,
			TextColor3 = Color3.fromRGB(120, 230, 110),
			Position = UDim2.fromOffset(6, math.floor(h / 2) + 2),
			Size = UDim2.fromOffset(chipW, 18),
			ZIndex = z + 5,
		}, 2)
		local t = Parts.text(self._text, {
			Name = "Text",
			Text = text,
			TextSize = size,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(chipW + 14, 0),
			Size = UDim2.fromOffset(textW, h),
			ZIndex = z + 5,
		}, 1)
		t.TextTruncate = Enum.TextTruncate.None
		y += h + GAP
	end

	-- row C: the material cost, one cell: have / need, red when short; a tap says where it drops
	local cost = state.Cost
	self._cost.Visible = cost ~= nil and not maxed
	if cost and not maxed then
		self._cost.Position, self._cost.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(W, CELL + 8)
		local mat = cost.Ids[1]
		local info = ctx.Materials and ctx.Materials[mat]
		local holder = make("Frame", {
			Name = "Mat",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(math.floor((W - CELL) / 2), 4),
			Size = UDim2.fromOffset(CELL, CELL),
			ZIndex = z,
		}, self._cost)
		local _, amt = RewardCell.Build(
			holder,
			{
				Kind = "Item",
				Id = mat,
				Text = ("%d/%d"):format(cost.Have, cost.Amount),
				Label = if info then info.Name else nil,
			},
			0,
			0,
			CELL,
			z,
			1
		)
		amt.TextColor3 = if cost.Have >= cost.Amount then Color3.new(1, 1, 1) else RED
		local hit = make("TextButton", {
			Name = "Hit",
			Text = "",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z + 12,
		}, holder)
		hit.Activated:Connect(function()
			if self._onMaterial then
				self._onMaterial(cost.Ids)
			end
		end)
		y += CELL + 8 + GAP
	end

	-- row D: confirm (a padlock while any requirement is missing)
	local ready = state.State == "Ready"
	local h = math.max(56, minD)
	self._confirm.Position = UDim2.fromOffset(math.floor((W - 220) / 2), y)
	self._confirm.Size = UDim2.fromOffset(220, h)
	Parts.setButton(self._confirm, {
		Label = if maxed then "MAX" else "\u{2605} EVOLVE",
		Style = if ready then "Yellow" else "Grey",
		Enabled = ready,
	})
	local lock = self._confirm:FindFirstChild("Icon")
	if lock then
		lock.Visible = not ready and not maxed
	end
	self._confirm:SetAttribute("GuideReady", ready)
	y += h + 18

	self._win.Size = UDim2.fromOffset(W, y)
	local pw, ph = self._parent.Size.X.Offset, self._parent.Size.Y.Offset
	self._scale.Scale = math.max(0.3, math.min(1, (pw - 16) / W, (ph - 36) / y))
end

-- ctx: { Id, Name, Materials = { [itemId] = { Name } }? }
function EvolvePopup:Open(state, ctx)
	self._open, self._ctx = true, ctx
	self._backdrop.Visible = true -- visible first: the layout reads the parent's real scale
	self:_render(state, ctx)
	self:_render(state, ctx) -- again at the final scale, so the 44 px floor uses the real one
end

-- A Meta refresh while open: the stage stars, counts and button follow the new state.
function EvolvePopup:Set(state, ctx)
	if self._open then
		self._ctx = ctx
		self:_render(state, ctx)
	end
end

-- Short star burst from the evolved preview after a successful evolve.
function EvolvePopup:Celebrate()
	if not self._open then
		return
	end
	local n = 10
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local star = Parts.text(self._body, {
			Name = "Burst",
			Text = "\u{2605}",
			TextSize = 30,
			TextColor3 = GOLD,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(W / 2 + CELL / 2 + 30, 44 + CELL / 2),
			Size = UDim2.fromOffset(34, 34),
			ZIndex = self._z + 30,
		}, 2)
		local tween = TweenService:Create(star, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = star.Position + UDim2.fromOffset(math.cos(a) * 130, math.sin(a) * 100),
			TextTransparency = 1,
			TextSize = 14,
		})
		tween.Completed:Once(function()
			star:Destroy()
		end)
		tween:Play()
	end
end

function EvolvePopup:OnConfirm(cb)
	self._onConfirm = cb
end

function EvolvePopup:OnMaterial(cb)
	self._onMaterial = cb
end

function EvolvePopup:OnHint(cb)
	self._onHint = cb
end

function EvolvePopup:Hide()
	self._open = false
	self._backdrop.Visible = false
end

function EvolvePopup:IsOpen(): boolean
	return self._open
end

return EvolvePopup
