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

-- ui = AdminKit (the panel's widget kit); parent = the tab's content list.
function RollForceSection.Build(parent, order, ui)
	local make, button, C = ui.make, ui.button, ui.C
	local box = ui.card(parent, order, "Force next rolls (this server)")
	local inputRow = ui.row(box, 40, 2)
	local target = ui.field(inputRow, "User ID (blank = you)", UDim2.new(0.6, -3, 1, 0))
	local count = ui.field(inputRow, "Rolls", UDim2.new(0.4, -3, 1, 0), "10")
	local grid = make("Frame", box, { Size = UDim2.new(1, 0, 0, 77), LayoutOrder = 3, BackgroundTransparency = 1 })
	make("UIGridLayout", grid, {
		CellSize = UDim2.new(1 / 3, -4, 0, 36),
		CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local actions = ui.row(box, 40, 4)
	local apply = button(actions, "Force rolls", UDim2.new(0.6, -3, 1, 0), C.ACCENT)
	local clear = button(actions, "Clear", UDim2.new(0.4, -3, 1, 0), C.DANGER)
	local status = ui.note(box, "Pick a rarity: the target's next rolls come up that rarity.", 5)

	local rarity, busy, buttons = "Legendary", false, {}
	local function feedback(text, bad)
		ui.say(status, text, bad)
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
