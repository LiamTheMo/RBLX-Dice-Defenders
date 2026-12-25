-- The small gear right of the lobby's currency row: a list that shows or hides each currency (green = shown). The choices are saved settings
-- (Shared/SettingsDefs, HIDDEN: showGold ...). A currency marked `Hide0` (Raid Tokens) stays out of the row and the list while the player has none.
-- CurrencyPicker.build(row, items) -> { SetCount(id, n), SetMenuOpen(on) }; items = { { Id = setting id, Name, Icon, Box, Hide0? } }.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(12, 12, 14)
local ROW_H, W, PAD = 64, 330, 12 -- 64 design px = 32 px on the smallest phones
local LOOK = { -- a tint over the black list: colour, how see-through, the same under the pointer; rim
	[true] = { Color3.fromRGB(80, 220, 70), 0.72, 0.6, Color3.fromRGB(88, 200, 72) },
	[false] = { Color3.fromRGB(150, 150, 170), 0.92, 0.84, Color3.fromRGB(58, 58, 66) },
}

local CurrencyPicker = {}

local function corner(parent, r: UDim)
	make("UICorner", { CornerRadius = r }, parent)
end

function CurrencyPicker.build(row, items)
	-- Zero wide, so the button barely moves the row off centre.
	local host = make("Frame", {
		Name = "Picker",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 40),
		LayoutOrder = 99,
		ZIndex = 5,
	}, row)
	local gear = make("TextButton", {
		Name = "PickerGear",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, -14, 0.5, 0),
		Size = UDim2.fromOffset(72, 72), -- touch area; the round button inside is 40
		ZIndex = 5,
	}, host)
	local disc = make("Frame", {
		Name = "Disc",
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.25,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(40, 40),
		ZIndex = 5,
	}, gear)
	corner(disc, UDim.new(0.5, 0))
	local art = make("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		Image = Sprites.TopBar.Settings,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		ZIndex = 6,
	}, disc)
	local scale = make("UIScale", {}, disc)
	UiKit.wire(gear, function(state)
		UiKit.feel(art, scale, state, true)
	end)

	local list = make("Frame", {
		Name = "PickerList",
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.08,
		Active = true, -- clicks on it never reach the row's own button
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0, -14, 0, -14),
		Size = UDim2.fromOffset(W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 20,
	}, host)
	corner(list, UDim.new(0, 16))
	make("UIStroke", { Color = Color3.fromRGB(70, 70, 80), Thickness = 2 }, list)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, list)
	local edge = UDim.new(0, 10)
	make("UIPadding", { PaddingTop = edge, PaddingBottom = edge, PaddingLeft = edge, PaddingRight = edge }, list)

	local counts: { [string]: number } = {}
	local paints = {}
	local function refresh()
		for _, paint in paints do
			paint()
		end
	end
	for i, item in items do
		local line = make("TextButton", {
			Name = item.Id,
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(1, 0, 0, ROW_H),
			LayoutOrder = i,
			ZIndex = 21,
		}, list)
		corner(line, UDim.new(0, 12))
		local rim = make("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, line)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = item.Icon,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, PAD, 0.5, 0),
			Size = UDim2.fromOffset(42, 42),
			ZIndex = 22,
		}, line)
		local label = make("TextLabel", {
			Name = "Label",
			BackgroundTransparency = 1,
			Font = FONT,
			Text = item.Name,
			TextSize = 26,
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(PAD + 54, 0),
			Size = UDim2.new(1, -(PAD * 2 + 54), 1, 0),
			ZIndex = 22,
		}, line)
		local hover = false
		local function fill()
			local look = LOOK[SettingsLogic.get(item.Id)]
			line.BackgroundColor3, line.BackgroundTransparency = look[1], look[if hover then 3 else 2]
		end
		UiKit.wire(line, function(state)
			hover = state ~= "Normal"
			fill()
		end)
		line.Activated:Connect(function()
			SettingsLogic.set(item.Id, not SettingsLogic.get(item.Id))
		end)
		table.insert(paints, function()
			local on = SettingsLogic.get(item.Id)
			local has = not item.Hide0 or (counts[item.Id] or 0) > 0
			item.Box.Visible = on and has
			line.Visible = has
			rim.Color = LOOK[on][4]
			icon.ImageTransparency, label.TextTransparency = if on then 0 else 0.5, if on then 0 else 0.5
			fill()
		end)
	end
	refresh()
	SettingsLogic.onChanged(refresh) -- the lobby HUD lives as long as the client

	gear.Activated:Connect(function()
		list.Visible = not list.Visible
	end)
	UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if not list.Visible or (t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch) then
			return
		end
		local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		for _, hit in gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) do
			if hit:IsDescendantOf(host) then
				return
			end
		end
		list.Visible = false -- a press anywhere else closes it
	end)

	return {
		SetCount = function(id: string, n: number)
			counts[id] = n
			refresh()
		end,
		SetMenuOpen = function(on: boolean) -- an open menu covers the list, so its button goes too
			host.Visible = not on
			list.Visible = false
		end,
	}
end

return CurrencyPicker
