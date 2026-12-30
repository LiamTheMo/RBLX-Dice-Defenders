-- The Roll menu's gear window: the roll settings as the Settings menu's own cards, over the dimmed Roll menu.
-- RollSettings.Show(slot): opens it over the whole window, once; DONE or a press beside it closes it. The values live in SettingsLogic (saved by Settings).

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local SettingsView = require(script.Parent.Parent.Settings.View)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local W, H = 660, 428
local ROWS = { "skipRollAnimation", "rollMax" }

local RollSettings = {}

function RollSettings.Close(slot)
	local open = slot.Parent:FindFirstChild("RollSettingsWindow")
	if open then
		open:Destroy()
	end
end

-- The title ribbon and the X reach over the window's edge: they stay above the shade, or it would cut them in half.
local function lift(window, by: number)
	for _, name in { "Ribbon", "Shine", "Banner", "Close" } do
		local part = window:FindFirstChild(name)
		if part then
			part.ZIndex += by
			for _, d in part:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex += by
				end
			end
		end
	end
end

function RollSettings.Show(slot)
	RollSettings.Close(slot)
	local Z = slot.ZIndex + 12
	local fill = slot.Parent.Fill -- the window's body, so the gear and ODDS above the content box lie under the shade too
	local dim = make("TextButton", {
		Name = "RollSettingsWindow",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		Selectable = false,
		AnchorPoint = fill.AnchorPoint,
		Position = fill.Position,
		Size = fill.Size,
		ZIndex = Z,
	}, slot.Parent)
	make("UICorner", { CornerRadius = UDim.new(0, Chrome.FILL_R) }, dim)
	lift(slot.Parent, 14)
	dim.Destroying:Connect(function()
		lift(slot.Parent, -14)
	end)
	dim.Activated:Connect(function()
		dim:Destroy()
	end)
	local panel = Chrome.panel(dim, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		Radius = 20,
		Active = true, -- a press on the panel is not a press beside it
		ZIndex = Z + 1,
	})
	panel.UIStroke.Color = Color3.fromRGB(255, 206, 60)
	local function line(name: string, text: string, size: number, y: number, color: Color3?)
		Parts.text(panel, {
			Name = name,
			Text = text,
			TextSize = size,
			TextColor3 = color,
			Position = UDim2.fromOffset(20, y),
			Size = UDim2.fromOffset(W - 40, size * 1.3),
			ZIndex = Z + 3,
		}, 3)
	end
	line("Title", "Roll Settings", 40, 16)
	line("Sub", "What happens when you roll.", 22, 68, Color3.fromRGB(190, 190, 202))
	for i, id in ROWS do
		local handles, update = SettingsView.Card(panel, SettingsLogic.byId[id], 20, 110 + (i - 1) * 118, W - 40)
		handles.Hit.Activated:Connect(function()
			SettingsLogic.set(id, not SettingsLogic.get(id))
			update(SettingsLogic.get(id))
		end)
	end
	local done = Parts.button(panel, {
		Name = "Done",
		Style = "Green",
		Label = "DONE",
		TextSize = 30,
		Size = UDim2.fromOffset(240, 56),
	})
	done.Position, done.ZIndex, done.Label.ZIndex = UDim2.fromOffset(W / 2 - 120, H - 72), Z + 3, Z + 4
	done.Activated:Connect(function()
		dim:Destroy()
	end)
end

return RollSettings
