-- Admin panel "Force next rolls" section. Sends AdminRoll; the server re-checks the admin and that the target is in this
-- server. The forced rarity lives in server memory only: it ends when the player leaves or the server closes.
local Players = game:GetService("Players")

local NetClient = require(script.Parent.Parent.NetClient)

local RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
local MESSAGES = {
	Forbidden = "This account has no admin access.",
	NotInServer = "That player is not in this server.",
	Throttled = "Wait a moment before sending again.",
	BadArgs = "The server rejected that request.",
}

local RollForceSection = {}

-- ui = { make, button, stack, row, colors } as passed to GiftSection; parent = the panel's content list.
function RollForceSection.Build(parent, order, ui)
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
		Text = "Force next rolls (this server only)",
		TextColor3 = C.INK,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 17,
		Font = Enum.Font.GothamBold,
	})
	local function field(row, hint, text, width)
		local f = make("TextBox", row, {
			Size = width,
			Text = text,
			PlaceholderText = hint,
			TextColor3 = C.INK,
			PlaceholderColor3 = C.MUTED,
			BackgroundColor3 = C.SURFACE,
			BorderSizePixel = 0,
			TextSize = 15,
			ClearTextOnFocus = false,
			Font = Enum.Font.Gotham,
		})
		make("UICorner", f, { CornerRadius = UDim.new(0, 8) })
		return f
	end
	local inputRow = ui.row(box, 40, 2)
	local target = field(inputRow, "User ID (blank = you)", "", UDim2.new(0.6, -6, 1, 0))
	local count = field(inputRow, "Rolls", "10", UDim2.fromScale(0.4, 1))
	local grid = make("Frame", box, { Size = UDim2.new(1, -6, 0, 77), LayoutOrder = 3, BackgroundTransparency = 1 })
	make("UIGridLayout", grid, {
		CellSize = UDim2.new(1 / 3, -4, 0, 36),
		CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local actions = ui.row(box, 40, 4)
	local apply = button(actions, "Force rolls", UDim2.new(0.6, -3, 1, 0), C.ACCENT)
	local clear = button(actions, "Clear", UDim2.new(0.4, -3, 1, 0), Color3.fromRGB(148, 48, 66))
	local status = make("TextLabel", box, {
		Size = UDim2.new(1, -8, 0, 36),
		LayoutOrder = 5,
		BackgroundTransparency = 1,
		Text = "Pick a rarity: the target's next rolls come up that rarity.",
		TextColor3 = C.MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 14,
		Font = Enum.Font.Gotham,
	})

	local rarity, busy, buttons = "Legendary", false, {}
	local function feedback(text, bad)
		status.Text = text
		status.TextColor3 = if bad then Color3.fromRGB(255, 169, 180) else C.MUTED
	end
	local function pick(r)
		rarity = r
		for key, control in buttons do
			control.BackgroundColor3 = if key == r then C.ACCENT else C.SURFACE
		end
	end
	for i, r in RARITIES do
		buttons[r] = button(grid, r, UDim2.new(), C.SURFACE)
		buttons[r].LayoutOrder = i
		buttons[r].Activated:Connect(function()
			pick(r)
		end)
	end
	pick(rarity)

	local function send(n: number)
		if busy then
			return
		end
		local id = if target.Text:match("%S")
			then tonumber(target.Text:match("^%s*(%d+)%s*$") or "")
			else Players.LocalPlayer.UserId
		if not id or n == nil then
			feedback("Enter a whole user ID and roll count.", true)
			return
		end
		busy = true
		local ok, code = NetClient.Request("AdminRoll", id, rarity, n)
		busy = false
		if ok then
			feedback(
				if n > 0
					then ("User %d: next %d rolls are %s."):format(id, n, rarity)
					else ("Cleared user %d."):format(id)
			)
		else
			feedback(MESSAGES[code] or ("Request returned " .. tostring(code) .. "."), true)
		end
	end
	apply.Activated:Connect(function()
		local n = tonumber(count.Text:match("^%s*(%d+)%s*$") or "")
		send(if n and n >= 1 then n else nil)
	end)
	clear.Activated:Connect(function()
		send(0)
	end)
	return box
end

return RollForceSection
