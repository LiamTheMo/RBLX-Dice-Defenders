-- Admin panel "Spawn boss" section. Sends AdminBoss; the server re-checks the admin and that the target is in this server
-- and in a live Co-op / Solo match, then adds the boss on every seat's lane right now (no loot is rolled for it).
local Players = game:GetService("Players")

local NetClient = require(script.Parent.Parent.NetClient)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)

local MESSAGES = {
	Forbidden = "This account has no admin access.",
	NotInServer = "That player is not in this server.",
	NoLiveMatch = "That player has no live Co-op / Solo match.",
	Throttled = "Wait a moment before sending again.",
	BadArgs = "The server rejected that request.",
}

local BossSection = {}

-- ui = { make, button, stack, row, colors } as passed to RollForceSection; parent = the panel's content list.
function BossSection.Build(parent, order, ui)
	local make, button, C = ui.make, ui.button, ui.colors
	local box = make("Frame", parent, {
		Size = UDim2.new(1, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		BackgroundTransparency = 1,
	})
	ui.stack(box)
	make("TextLabel", box, {
		Size = UDim2.new(1, -8, 0, 26),
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Text = "Spawn boss (this server only)",
		TextColor3 = C.INK,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 17,
		Font = Enum.Font.GothamBold,
	})
	local inputRow = ui.row(box, 40, 2)
	local target = make("TextBox", inputRow, {
		Size = UDim2.fromScale(1, 1),
		Text = "",
		PlaceholderText = "User ID (blank = you)",
		TextColor3 = C.INK,
		PlaceholderColor3 = C.MUTED,
		BackgroundColor3 = C.SURFACE,
		BorderSizePixel = 0,
		TextSize = 15,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
	})
	make("UICorner", target, { CornerRadius = UDim.new(0, 8) })
	local dropRow = ui.row(box, 36, 3)
	local dropToggle = button(dropRow, "", UDim2.fromScale(1, 1), C.ACCENT)
	local drops = true
	local function paintDrop()
		dropToggle.Text = if drops then "Drops its boss die (aura): ON" else "Drops its boss die (aura): OFF"
		dropToggle.BackgroundColor3 = if drops then C.ACCENT else C.SURFACE
	end
	paintDrop()
	dropToggle.Activated:Connect(function()
		drops = not drops
		paintDrop()
	end)
	local grid = make("Frame", box, { Size = UDim2.new(1, -6, 0, 77), LayoutOrder = 4, BackgroundTransparency = 1 })
	make("UIGridLayout", grid, {
		CellSize = UDim2.new(0.5, -3, 0, 36),
		CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local status = make("TextLabel", box, {
		Size = UDim2.new(1, -8, 0, 36),
		LayoutOrder = 5,
		BackgroundTransparency = 1,
		Text = "Tap a boss to spawn it in the target's match now.",
		TextColor3 = C.MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 14,
		Font = Enum.Font.Gotham,
	})

	local busy = false
	local function spawnBoss(kind: string, variant: string, label: string)
		if busy then
			return
		end
		local id = if target.Text:match("%S")
			then tonumber(target.Text:match("^%s*(%d+)%s*$") or "")
			else Players.LocalPlayer.UserId
		if not id then
			status.Text, status.TextColor3 = "Enter a whole user ID.", Color3.fromRGB(255, 169, 180)
			return
		end
		busy = true
		local ok, code = NetClient.Request("AdminBoss", id, kind, variant, drops and kind == "Boss")
		busy = false
		if ok then
			status.Text, status.TextColor3 = ("Spawned %s for user %d."):format(label, id), C.MUTED
		else
			status.Text = MESSAGES[code] or ("Request returned " .. tostring(code) .. ".")
			status.TextColor3 = Color3.fromRGB(255, 169, 180)
		end
	end

	local entries = { { "Boss", "", "next boss" } }
	for _, variant in Bosses.List do
		table.insert(entries, { "Boss", variant, Bosses.Info[variant].Name })
	end
	table.insert(entries, { "Brute", "", "Mini-boss (Brute)" })
	for i, e in entries do
		local control = button(grid, e[3], UDim2.new(), if i == 1 then C.ACCENT else C.SURFACE)
		control.LayoutOrder = i
		control.Activated:Connect(function()
			spawnBoss(e[1], e[2], e[3])
		end)
	end
	grid.Size = UDim2.new(1, -6, 0, math.ceil(#entries / 2) * 41 - 5)
	return box
end

return BossSection
