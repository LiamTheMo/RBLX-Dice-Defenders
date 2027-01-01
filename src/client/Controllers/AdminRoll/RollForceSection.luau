-- Admin panel "Force next rolls" section. Sends AdminRoll; the server re-checks the admin and that the target is in this
-- server. The forced rarity lives in server memory only: it ends when the player leaves or the server closes.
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
	local C = ui.C
	local box = ui.card(parent, order, "Force next rolls")
	local rarity, busy = "Legendary", false
	local options = {}
	for i, r in RARITIES do
		options[i] = { r, r }
	end
	local pick = ui.chips(box, 1, options, function(r)
		rarity = r
	end, 3)
	local actions = ui.row(box, 38, 2)
	local count = ui.field(actions, "Rolls", UDim2.new(0.25, -4, 1, 0), "10")
	local apply = ui.button(actions, "FORCE ROLLS", UDim2.new(0.45, -4, 1, 0), C.ACCENT)
	local clear = ui.button(actions, "CLEAR", UDim2.new(0.3, -4, 1, 0))
	count.LayoutOrder, apply.LayoutOrder, clear.LayoutOrder = 1, 2, 3
	pick(rarity)

	local function send(n: number)
		if busy then
			return
		end
		if n == nil then
			ui.Say("Enter a whole number of rolls.", true)
			return
		end
		busy = true
		local ok, code = NetClient.Request("AdminRoll", ui.Target(), rarity, n)
		busy = false
		if ok then
			ui.Say(if n > 0 then `Their next {n} rolls are {rarity}.` else "Forced rolls cleared.")
		else
			ui.Say(MESSAGES[code] or `Request returned {code}.`, true)
		end
	end
	apply.Activated:Connect(function()
		local n = tonumber(count.Text:match("^%s*(%d+)%s*$") or "")
		send(if n and n >= 1 then n else nil)
	end)
	clear.Activated:Connect(function()
		send(0)
	end)
end

return RollForceSection
