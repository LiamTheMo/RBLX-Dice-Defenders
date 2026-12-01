-- Admin panel "Global Gift" section. Sends AdminGift; the server re-checks the admin and every limit. Two clicks send.
local NetClient = require(script.Parent.Parent.NetClient)

local KINDS = { "Gems", "Gold", "Items", "Dice" }
local BY_ID = { Items = true, Dice = true }
local CONFIRM_SECONDS = 6
local MESSAGES = {
	Forbidden = "This account has no admin access.",
	Cooldown = "Wait 30 seconds between gifts.",
	TooManyActive = "10 gifts are already active. Wait for one to expire.",
	Busy = "A gift is still being created.",
	Unavailable = "The gift store is unavailable. Try again.",
	BadGift = "The server rejected that gift.",
	BadArgs = "The server rejected that gift.",
	Throttled = "Wait a moment before sending again.",
}

local GiftSection = {}

-- ui = { make, button, stack, row, colors } as passed to RollAdminSection; parent = the panel's content list.
function GiftSection.Build(parent, order, ui)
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
		Text = "Global Gift (every player, every server)",
		TextColor3 = C.INK,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 17,
		Font = Enum.Font.GothamBold,
	})
	local kindRow = ui.row(box, 38, 2)
	local selected = {}
	local itemRow = ui.row(box, 40, 3)
	local item = make("TextBox", itemRow, {
		Size = UDim2.fromScale(1, 1),
		Text = "",
		PlaceholderText = "Item or die ID",
		TextColor3 = C.INK,
		PlaceholderColor3 = C.MUTED,
		BackgroundColor3 = C.SURFACE,
		BorderSizePixel = 0,
		TextSize = 15,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
	})
	make("UICorner", item, { CornerRadius = UDim.new(0, 8) })
	local numRow = ui.row(box, 40, 4)
	local function number(hint, text, width)
		local f = make("TextBox", numRow, {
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
	local quantity = number("Quantity", "100", UDim2.fromScale(1, 1))
	local sendRow = ui.row(box, 42, 5)
	local send = button(sendRow, "SEND TO ALL PLAYERS", UDim2.fromScale(1, 1), Color3.fromRGB(148, 48, 66))
	local status = make("TextLabel", box, {
		Size = UDim2.new(1, -8, 0, 40),
		LayoutOrder = 6,
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = C.MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 14,
		Font = Enum.Font.Gotham,
	})

	local kind, armed, busy = "Gems", 0, false -- armed = token of the pending confirm
	local function feedback(text, bad)
		status.Text = text
		status.TextColor3 = if bad then Color3.fromRGB(255, 169, 180) else C.MUTED
	end
	local function disarm()
		armed += 1
		send.Text = "SEND TO ALL PLAYERS"
	end
	local function pick(k)
		kind = k
		itemRow.Visible = BY_ID[k] == true
		for key, control in selected do
			control.BackgroundColor3 = if key == k then C.ACCENT else C.SURFACE
		end
		disarm()
	end
	for _, k in KINDS do
		selected[k] = button(kindRow, k, UDim2.new(0.25, -5, 1, 0))
		selected[k].Activated:Connect(function()
			pick(k)
		end)
	end
	pick(kind)
	for _, f in { item, quantity } do
		f:GetPropertyChangedSignal("Text"):Connect(disarm)
	end

	local function read()
		local q = tonumber(quantity.Text:match("^%s*(%d+)%s*$") or "")
		local id = if BY_ID[kind] then item.Text:match("^%s*(.-)%s*$") else ""
		if not q or q < 1 or (BY_ID[kind] and #id == 0) then
			return nil
		end
		return kind, id, q
	end

	send.Activated:Connect(function()
		if busy then
			return
		end
		local k, id, q = read()
		if not k then
			feedback("Enter a whole quantity" .. (if BY_ID[kind] then " and an ID." else "."), true)
			return
		end
		if armed == 0 or send.Text == "SEND TO ALL PLAYERS" then
			armed += 1
			local token = armed
			send.Text = ("CONFIRM: send %s %s to everyone?"):format(q, if BY_ID[k] then id else k)
			feedback("Press again within " .. CONFIRM_SECONDS .. " seconds to send.")
			task.delay(CONFIRM_SECONDS, function()
				if armed == token then
					disarm()
					feedback("Canceled.")
				end
			end)
			return
		end
		disarm()
		busy = true
		feedback("Sending…")
		local ok, code = NetClient.Request("AdminGift", k, id, q)
		busy = false
		if ok then
			feedback(("Sent: %d %s. Claimable for 60 seconds."):format(q, if BY_ID[k] then id else k))
		else
			feedback(MESSAGES[code] or ("Request returned " .. tostring(code) .. "."), true)
		end
	end)
	return box
end

return GiftSection
