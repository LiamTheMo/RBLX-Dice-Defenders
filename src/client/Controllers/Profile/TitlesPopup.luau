-- Titles popup of the Profile menu: every title (Shared/TitleDefs) as a row with its unlock hint and an EQUIP / UNEQUIP / LOCKED button.
-- Pure view: Profile sends EquipTitle and the rows redraw from the next Meta (Meta.Titles = { Equipped, Earned }).
-- TitlesPopup.new(parent, z) -> popup :Set(titles) :OnEquip(cb(id: string)) :Show() :Hide() :IsOpen() :Destroy()
-- parent is the Profile content box (design px); the popup dims everything under it and a click outside closes it.
-- cb gets "" to take the equipped title off.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent.Parent.UiKit)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local TitleFx = require(script.Parent.Parent.TitleFx)
local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local make = UiKit.make
local PANEL_W, PANEL_H, HEAD_H, SUB_H, PAD = 780, 540, 62, 34, 20
local ROW_H, ROW_GAP, BAR_W = 66, 8, 14
local GOLD = Color3.fromRGB(252, 205, 10)
local DIM = Color3.fromRGB(170, 170, 185)

local TitlesPopup = {}
TitlesPopup.__index = TitlesPopup

function TitlesPopup.new(parent: GuiObject, z: number)
	local self = setmetatable({}, TitlesPopup)
	self._rows, self._onEquip, self._open, self._equipped = {}, nil, false, ""

	local backdrop = make("TextButton", {
		Name = "TitlesBackdrop",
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

	local panel = Chrome.panel(backdrop, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		ZIndex = z + 1,
		Radius = 18,
	})
	local sink = make("TextButton", { -- a click on the panel itself must not reach the backdrop
		Name = "Sink",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
	}, panel)
	sink.Active = true

	local title = Parts.text(panel, {
		Name = "Title",
		Text = "TITLES",
		TextSize = 36,
		Size = UDim2.new(1, 0, 0, 50),
		Position = UDim2.fromOffset(0, 8),
		ZIndex = z + 3,
	}, 3)
	title.TextXAlignment = Enum.TextXAlignment.Center
	local close = Parts.button(panel, {
		Name = "Close",
		Style = "Red",
		Label = "X",
		TextSize = 26,
		Size = UDim2.fromOffset(52, 44),
	})
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -14, 0, 10)
	close.ZIndex = z + 4
	close.Label.ZIndex = z + 5
	close.Activated:Connect(function()
		self:Hide()
	end)
	self._equippedLabel = Parts.text(panel, {
		Name = "Equipped",
		Text = "",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(PAD, HEAD_H - 4),
		Size = UDim2.new(1, -2 * PAD, 0, SUB_H),
		ZIndex = z + 3,
	}, 2)

	local listY = HEAD_H + SUB_H + 6
	local scroll = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(PAD, listY),
		Size = UDim2.fromOffset(PANEL_W - 2 * PAD - BAR_W, PANEL_H - listY - PAD),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = z + 3,
	}, panel)
	make("UIListLayout", { Padding = UDim.new(0, ROW_GAP), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	Chrome.scrollBar(scroll)
	local rowW = PANEL_W - 2 * PAD - BAR_W

	for i, def in TitleDefs.List do
		local strip = Chrome.strip(scroll, {
			Name = def.id,
			LayoutOrder = i,
			Size = UDim2.fromOffset(rowW, ROW_H),
			ZIndex = z + 4,
		})
		local name = Parts.text(strip, {
			Name = "Name",
			Text = def.text,
			TextSize = 26,
			TextColor3 = def.color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(16, 5),
			Size = UDim2.fromOffset(rowW - 180, 30),
			ZIndex = z + 5,
		}, 2)
		local hint = Parts.text(strip, {
			Name = "Hint",
			Text = def.hint,
			TextSize = 20,
			TextColor3 = DIM,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(16, 35),
			Size = UDim2.fromOffset(rowW - 180, 26),
			ZIndex = z + 5,
		}, 2)
		local btn = Parts.button(strip, {
			Name = "Action",
			Style = "Grey",
			Label = "LOCKED",
			TextSize = 22,
			Size = UDim2.fromOffset(138, 44),
			Enabled = false,
		})
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, -12, 0.5, 0)
		btn.ZIndex = z + 5
		btn.Label.ZIndex = z + 6
		btn.Activated:Connect(function()
			if btn:GetAttribute("Enabled") == false or not self._onEquip then
				return
			end
			self._onEquip(if self._equipped == def.id then "" else def.id)
		end)
		TitleFx.apply(name, def.id)
		self._rows[def.id] =
			{ Strip = strip, Stroke = strip:FindFirstChildOfClass("UIStroke"), Name = name, Hint = hint, Btn = btn }
	end
	return self
end

-- Redraw from Meta.Titles ({ Equipped = id or "", Earned = {[id] = true} }; nil reads as nothing earned).
function TitlesPopup:Set(titles)
	local earned = titles and titles.Earned or {}
	local equipped = titles and titles.Equipped or ""
	self._equipped = equipped
	local current = TitleDefs.ById[equipped]
	self._equippedLabel.Text = if current then "Equipped: " .. current.text else "No title equipped"
	self._equippedLabel.TextColor3 = if current then current.color else DIM
	TitleFx.apply(self._equippedLabel, equipped)
	if not current then
		self._equippedLabel.TextColor3 = DIM -- apply() only restores a title's own colour
	end
	for id, row in self._rows do
		local have, on = earned[id] == true, equipped == id
		row.Strip.Visible = id ~= "OWNER" or have
		row.Name.TextTransparency = if have then 0 else 0.45
		row.Hint.TextColor3 = if have then Color3.fromRGB(120, 225, 130) else DIM
		row.Hint.Text = if have then "Unlocked" else TitleDefs.ById[id].hint
		if row.Stroke then
			row.Stroke.Color = if on then GOLD else Chrome.PanelRim
		end
		if on then
			Parts.setButton(row.Btn, { Style = "Grey", Label = "UNEQUIP", Enabled = true })
		elseif have then
			Parts.setButton(row.Btn, { Style = "Green", Label = "EQUIP", Enabled = true })
		else
			Parts.setButton(row.Btn, { Style = "Grey", Label = "LOCKED", Enabled = false })
		end
	end
end

function TitlesPopup:OnEquip(cb)
	self._onEquip = cb
end

function TitlesPopup:Show()
	self._open = true
	self._backdrop.Visible = true
end

function TitlesPopup:Hide()
	self._open = false
	self._backdrop.Visible = false
end

function TitlesPopup:IsOpen(): boolean
	return self._open
end

function TitlesPopup:Destroy()
	self._backdrop:Destroy()
end

return TitlesPopup
