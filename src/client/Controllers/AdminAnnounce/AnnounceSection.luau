-- Admin panel "Announcement" section. Sends AdminAnnounce: the server re-checks the admin, filters the text and shows it as a
-- banner to every player on every server. Preview plays the same banner locally, sending nothing. Two presses send.
local NetClient = require(script.Parent.Parent.NetClient)

local MAX_LEN = 120
local CONFIRM_SECONDS = 6
local SEND = "SEND TO ALL PLAYERS"
local MESSAGES = {
	Forbidden = "This account has no admin access.",
	BadText = "Enter 1 to 120 characters.",
	Unavailable = "The text filter is unavailable. Try again.",
	Throttled = "Wait a moment before sending again.",
}

local AnnounceSection = {}

-- ui = AdminKit (the panel's widget kit); parent = the tab's content list.
function AnnounceSection.Build(parent, order, ui)
	local C = ui.C
	local box = ui.card(parent, order, "Announcement (all servers)")
	local input = ui.field(box, "Message shown as a banner to everyone", UDim2.new(1, 0, 0, 64))
	input.LayoutOrder, input.MultiLine, input.TextWrapped = 1, true, true
	input.TextYAlignment, input.TextXAlignment = Enum.TextYAlignment.Top, Enum.TextXAlignment.Left
	local actions = ui.row(box, 42, 2)
	local preview = ui.button(actions, "Preview", UDim2.new(0.3, -3, 1, 0))
	local send = ui.button(actions, SEND, UDim2.new(0.7, -3, 1, 0), C.DANGER)
	local status = ui.note(box, `0 / {MAX_LEN}`, 3)

	local armed, busy = 0, false -- armed = token of the pending confirm
	local function read(): string?
		local text = input.Text:gsub("%c", " "):match("^%s*(.-)%s*$")
		return if #text >= 1 and #text <= MAX_LEN then text else nil
	end
	local function disarm()
		armed += 1
		send.Text = SEND
	end
	input:GetPropertyChangedSignal("Text"):Connect(function()
		disarm()
		ui.say(status, `{#input.Text} / {MAX_LEN}`, #input.Text > MAX_LEN)
	end)
	preview.Activated:Connect(function()
		local text = read()
		if text then
			NetClient.Broadcast:Fire(text)
		else
			ui.say(status, MESSAGES.BadText, true)
		end
	end)
	send.Activated:Connect(function()
		local text = read()
		if busy then
			return
		elseif not text then
			ui.say(status, MESSAGES.BadText, true)
		elseif send.Text == SEND then
			armed += 1
			local token = armed
			send.Text = "CONFIRM: send to everyone?"
			ui.say(status, `Press again within {CONFIRM_SECONDS} seconds to send.`)
			task.delay(CONFIRM_SECONDS, function()
				if armed == token then
					disarm()
					ui.say(status, "Canceled.")
				end
			end)
		else
			disarm()
			busy = true
			ui.say(status, "Sending…")
			local ok, code = NetClient.Request("AdminAnnounce", text)
			busy = false
			if ok then
				ui.say(status, "Sent. Every server shows it within a few seconds.")
			else
				ui.say(status, MESSAGES[code] or `Request returned {tostring(code)}.`, true)
			end
		end
	end)
	return box
end

return AnnounceSection
