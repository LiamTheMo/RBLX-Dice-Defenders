-- The small gear right of the lobby's currency row: a list with a switch per currency, at most MAX of them on. The choices are saved settings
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
local ROW_H, W, HEAD_H = 56, 330, 40 -- design px
local GREY, LINE = Color3.fromRGB(36, 37, 41), Color3.fromRGB(92, 94, 102) -- as the player list: dark grey, 80% opaque
local GREEN, SOFT, RED = Color3.fromRGB(96, 214, 104), Color3.fromRGB(178, 184, 208), Color3.fromRGB(255, 100, 90)
local WHITE = Color3.new(1, 1, 1)

local CurrencyPicker = {}
CurrencyPicker.MAX = 5 -- currencies in the row at once

-- Which items stand in the row: switched on and owned, the first MAX of them. Returns { [id] = true } and how many.
function CurrencyPicker.shown(items, isOn: (string) -> boolean, has: (any) -> boolean): ({ [string]: boolean }, number)
	local out, n = {}, 0
	for _, item in items do
		if n < CurrencyPicker.MAX and isOn(item.Id) and has(item) then
			out[item.Id] = true
			n += 1
		end
	end
	return out, n
end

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
		BackgroundColor3 = GREY,
		BackgroundTransparency = 0.2,
		Active = true, -- clicks on it never reach the row's own button
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0, -14, 0, -14),
		Size = UDim2.fromOffset(W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 20,
	}, host)
	corner(list, UDim.new(0, 16))
	make("UIStroke", { Color = LINE, Transparency = 0.35, Thickness = 1.5 }, list)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, list)
	local edge = UDim.new(0, 10)
	make("UIPadding", { PaddingTop = edge, PaddingBottom = edge, PaddingLeft = edge, PaddingRight = edge }, list)

	local function words(parent, str: string, size: number, x: number, right: number, z: number): TextLabel
		return make("TextLabel", {
			BackgroundTransparency = 1,
			Font = FONT,
			Text = str,
			TextSize = size,
			TextColor3 = WHITE,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.new(1, -x - right, 1, 0),
			ZIndex = z,
		}, parent)
	end
	local head = make("Frame", {
		Name = "Head",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, HEAD_H),
		LayoutOrder = 0,
		ZIndex = 21,
	}, list)
	words(head, "CURRENCIES", 24, 8, 60, 22)
	local tally = words(head, "", 20, 100, 8, 22)
	tally.TextXAlignment = Enum.TextXAlignment.Right

	local counts: { [string]: number } = {}
	local shown, total = {}, 0
	local paints = {}
	local function has(item): boolean
		return not item.Hide0 or (counts[item.Id] or 0) > 0
	end
	local function refresh()
		shown, total = CurrencyPicker.shown(items, SettingsLogic.get, has)
		tally.Text = `{total}/{CurrencyPicker.MAX}`
		tally.TextColor3 = SOFT
		for _, paint in paints do
			paint()
		end
	end
	for i, item in items do
		local line = make("TextButton", {
			Name = item.Id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, ROW_H),
			LayoutOrder = i,
			ZIndex = 21,
		}, list)
		corner(line, UDim.new(0, 12))
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = item.Icon,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(36, 36),
			ZIndex = 22,
		}, line)
		local label = words(line, item.Name, 23, 60, 76, 22)
		label.Name = "Label"
		local switch = make("Frame", {
			Name = "Switch",
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(50, 26),
			ZIndex = 22,
		}, line)
		corner(switch, UDim.new(0.5, 0))
		local knob = make("Frame", {
			Name = "Knob",
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(20, 20),
			ZIndex = 23,
		}, switch)
		corner(knob, UDim.new(0.5, 0))
		UiKit.wire(line, function(state)
			line.BackgroundTransparency = if state == "Normal" then 0.93 else 0.86
		end)
		line.Activated:Connect(function()
			if shown[item.Id] then
				SettingsLogic.set(item.Id, false)
			elseif total >= CurrencyPicker.MAX then -- the row is full: switch another one off first
				tally.TextColor3 = RED
			else
				SettingsLogic.set(item.Id, true)
				refresh()
			end
		end)
		table.insert(paints, function()
			local on = shown[item.Id] == true
			item.Box.Visible = on
			line.Visible = has(item)
			switch.BackgroundColor3 = if on then GREEN else Color3.fromRGB(82, 84, 92)
			knob.Position = if on then UDim2.new(1, -13, 0.5, 0) else UDim2.new(0, 13, 0.5, 0)
			icon.ImageTransparency, label.TextTransparency = if on then 0 else 0.5, if on then 0 else 0.4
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
