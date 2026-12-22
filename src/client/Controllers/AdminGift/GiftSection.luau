-- Admin panel "Gift to everyone" section. Sends AdminGift, to every server or only this one; the server re-checks the admin
-- and every limit. Two clicks send.
local NetClient = require(script.Parent.Parent.NetClient)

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
	local tabRow = ui.make("Frame", box, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		BackgroundTransparency = 1,
	})
	local fill, mark = ui.cells(box, 2, 208)
	local read, quantity = ui.amount(box, 4, "100")
	local scopeRow = ui.row(box, 38, 5)
	local scopeBtn = button(scopeRow, "", UDim2.fromScale(1, 1))
	local sendRow = ui.row(box, 42, 6)
	local send = button(sendRow, SEND[false], UDim2.fromScale(1, 1), C.DANGER)
	local status = ui.note(box, "", 7)

	local gift, armed, busy, here = nil, 0, false, false -- armed = token of the pending confirm
	local function feedback(text, bad)
		ui.say(status, text, bad)
	end
	local function disarm()
		armed += 1
		send.Text = SEND[here]
	end
	local pick = ui.chips(tabRow, 1, {
		{ "Currency", "Currency" },
		{ "Evolution", "Evolution" },
		{ "Items", "Items" },
		{ "Dice", "Dice" },
	}, function(group)
		gift = nil
		disarm()
		local list = {}
		for _, e in if group == "Currency" then ui.Currency else ui.catalog(group) or {} do
			if e.Kind ~= "Xp" then -- gifts have no XP
				table.insert(list, e)
			end
		end
		fill(list, function(e)
			gift = e
			mark(e.Key)
			disarm()
			feedback("Gift: " .. e.Name)
		end)
	end)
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
	quantity:GetPropertyChangedSignal("Text"):Connect(disarm)

	send.Activated:Connect(function()
		if busy then
			return
		end
		local q = read()
		if not (gift and q) then
			feedback(if gift then "Enter a whole quantity." else "Tap what to send first.", true)
			return
		end
		if send.Text == SEND[here] then
			armed += 1
			local token = armed
			send.Text = ("CONFIRM: send %d %s to %s?"):format(
				q,
				gift.Name,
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
		local sent = gift
		local ok, code = NetClient.Request("AdminGift", sent.Kind, sent.Id, q, here)
		busy = false
		if ok then
			feedback(
				("Sent: %d %s. %s"):format(
					q,
					sent.Name,
					if here then "Paid to this server's players." else "Claimable for 60 seconds."
				)
			)
		else
			feedback(MESSAGES[code] or ("Request returned " .. tostring(code) .. "."), true)
		end
	end)
	return function()
		pick("Currency")
	end
end

return GiftSection
