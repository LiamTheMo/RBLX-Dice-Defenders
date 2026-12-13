-- Admin panel "Gift to everyone" section. Sends AdminGift, to every server or only this one; the server re-checks the admin
-- and every limit. Two clicks send.
local NetClient = require(script.Parent.Parent.NetClient)

local KINDS = { "Gems", "Gold", "TraitCrystals", "Items", "Dice" }
local LABELS = { TraitCrystals = "Crystals" }
local BY_ID = { Items = true, Dice = true }
local CONFIRM_SECONDS = 6
local SEND = { [false] = "SEND TO ALL SERVERS", [true] = "SEND TO THIS SERVER" } -- keyed by thisServerOnly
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

-- ui = AdminKit (the panel's widget kit); parent = the tab's content list.
function GiftSection.Build(parent, order, ui)
	local button, C = ui.button, ui.C
	local box = ui.card(parent, order, "Gift to everyone")
	local kindRow = ui.row(box, 38, 2)
	local selected = {}
	local itemRow = ui.row(box, 40, 3)
	local item = ui.field(itemRow, "Item or die ID", UDim2.fromScale(1, 1))
	local numRow = ui.row(box, 40, 4)
	local quantity = ui.field(numRow, "Quantity", UDim2.fromScale(1, 1), "100")
	local scopeRow = ui.row(box, 38, 5)
	local scopeBtn = button(scopeRow, "", UDim2.fromScale(1, 1))
	local sendRow = ui.row(box, 42, 6)
	local send = button(sendRow, SEND[false], UDim2.fromScale(1, 1), C.DANGER)
	local status = ui.note(box, "", 7)

	local kind, armed, busy, here = "Gems", 0, false, false -- armed = token of the pending confirm
	local function feedback(text, bad)
		ui.say(status, text, bad)
	end
	local function disarm()
		armed += 1
		send.Text = SEND[here]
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
		selected[k] = button(kindRow, LABELS[k] or k, UDim2.new(0.2, -5, 1, 0))
		selected[k].Activated:Connect(function()
			pick(k)
		end)
	end
	pick(kind)
	local function paintScope()
		scopeBtn.Text = if here then "Scope: this server only" else "Scope: every server"
		scopeBtn.BackgroundColor3 = if here then C.ACCENT else C.SURFACE
		disarm()
	end
	scopeBtn.Activated:Connect(function()
		here = not here
		paintScope()
	end)
	paintScope()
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
		if send.Text == SEND[here] then
			armed += 1
			local token = armed
			send.Text = ("CONFIRM: send %s %s to %s?"):format(
				q,
				if BY_ID[k] then id else LABELS[k] or k,
				if here then "this server" else "every server"
			)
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
		local ok, code = NetClient.Request("AdminGift", k, id, q, here)
		busy = false
		if ok then
			feedback(
				("Sent: %d %s. %s"):format(
					q,
					if BY_ID[k] then id else LABELS[k] or k,
					if here then "Paid to this server's players." else "Claimable for 60 seconds."
				)
			)
		else
			feedback(MESSAGES[code] or ("Request returned " .. tostring(code) .. "."), true)
		end
	end)
	return box
end

return GiftSection
