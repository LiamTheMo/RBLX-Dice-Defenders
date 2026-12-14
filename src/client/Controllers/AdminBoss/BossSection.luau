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

-- ui = AdminKit (the panel's widget kit); parent = the tab's content list.
function BossSection.Build(parent, order, ui)
	local make, button, C = ui.make, ui.button, ui.C
	local box = ui.card(parent, order, "Spawn boss (this server)")
	local inputRow = ui.row(box, 40, 2)
	local target = ui.field(inputRow, "User ID (blank = you)", UDim2.fromScale(1, 1))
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
	local grid = make("Frame", box, { Size = UDim2.new(1, 0, 0, 77), LayoutOrder = 4, BackgroundTransparency = 1 })
	make("UIGridLayout", grid, {
		CellSize = UDim2.new(0.5, -3, 0, 36),
		CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local status = ui.note(box, "Tap a boss to spawn it in the target's match now.", 5)

	local busy = false
	local function spawnBoss(kind: string, variant: string, label: string)
		if busy then
			return
		end
		local id = if target.Text:match("%S")
			then tonumber(target.Text:match("^%s*(%d+)%s*$") or "")
			else Players.LocalPlayer.UserId
		if not id then
			ui.say(status, "Enter a whole user ID.", true)
			return
		end
		busy = true
		local ok, code = NetClient.Request("AdminBoss", id, kind, variant, drops and kind == "Boss")
		busy = false
		if ok then
			ui.say(status, ("Spawned %s for user %d."):format(label, id))
		else
			ui.say(status, MESSAGES[code] or ("Request returned " .. tostring(code) .. "."), true)
		end
	end

	local entries = { { "Boss", "", "next boss" } }
	for _, variant in Bosses.All do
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
