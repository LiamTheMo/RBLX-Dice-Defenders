local Players = game:GetService("Players")
local NetClient = require(script.Parent.NetClient)
local Chrome = require(script.Parent.Bag.Chrome)
local Kit = require(script.Parent.AdminKit)
local UiKit = require(script.Parent.UiKit)

local AdminPanel = {}
local KINDS = { "Gold", "Gems", "TraitCrystals", "Xp", "MP", "Dice", "Items", "Cosmetics", "Passes" }
local LABELS = { Xp = "XP", TraitCrystals = "Crystals" }
local BY_ID = { Dice = true, Items = true, Cosmetics = true, Passes = true }
local ONE_ONLY = { Cosmetics = true, Passes = true } -- no amount: a single grant or removal
local MESSAGES = {
	AdminBusy = "An earlier edit is still running.",
	Forbidden = "This account has no admin access.",
	Insufficient = "The player has fewer than that amount.",
	LeaseHeld = "Another server has this profile open. Retry after the player leaves it.",
	NoLiveMatch = "MP can only be edited for the active match in this server.",
	NoProfile = "This ID has no saved profile.",
	NotOwned = "The player does not own that entry.",
	Overflow = "That edit exceeds the game's count limit.",
	ProfileBusy = "The profile is loading or closing. Try again shortly.",
	SavePending = "Applied in this server. Persistence is pending. Avoid repeating the edit.",
	SaveUncertain = "Save could not be confirmed. Check the profile before repeating the edit.",
	StarterDie = "Starter ownership is required for a valid deck. You can take spare copies.",
	Throttled = "Wait a moment before sending the next edit.",
	UnknownItem = "No catalog entry matches that ID.",
}

local make, button, field, row, stack, C = Kit.make, Kit.button, Kit.field, Kit.row, Kit.stack, Kit.C
local TABS = { "Player", "Everyone", "Testing" }

local function mount(player)
	local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "PlayerAdminPanel",
		ResetOnSpawn = false,
		DisplayOrder = 60,
	})
	local launch = button(gui, "ADMIN", UDim2.fromOffset(100, 42), Color3.fromRGB(240, 170, 30))
	launch.AnchorPoint = Vector2.one
	launch.Position = UDim2.new(1, -16, 1, -16)
	local window = make("Frame", gui, {
		AnchorPoint = Vector2.one,
		Position = UDim2.new(1, -16, 1, -66),
		Size = UDim2.new(1, -32, 1, -82),
		BackgroundTransparency = 1,
		Visible = false,
	})
	make("UISizeConstraint", window, { MaxSize = Vector2.new(470, 640) })
	local fill = Chrome.window(window, 1)
	local title = make("TextLabel", fill, {
		Text = "ADMIN",
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 40),
		Font = Enum.Font.FredokaOne,
		TextSize = 30,
		TextColor3 = UiKit.WHITE,
		BackgroundTransparency = 1,
	})
	make(
		"UIStroke",
		title,
		{ Color = Color3.fromRGB(9, 14, 24), Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round }
	)
	local close = button(fill, "X", UDim2.fromOffset(38, 34), C.DANGER)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 9)
	local tabBar = row(fill, 38, 0)
	tabBar.Position = UDim2.fromOffset(10, 52)
	tabBar.Size = UDim2.new(1, -20, 0, 38)
	local status = Kit.note(fill, "", 0)
	status.Position = UDim2.fromOffset(12, 96)
	status.Size = UDim2.new(1, -24, 0, 34)
	status.AutomaticSize = Enum.AutomaticSize.None
	status.ClipsDescendants = true
	local scroll = make("ScrollingFrame", fill, {
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	make("UIPadding", scroll, { PaddingRight = UDim.new(0, 16) })
	Chrome.scrollBar(scroll)
	local pages, tabButtons = {}, {}
	for _, name in TABS do
		local page = make("Frame", scroll, {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Visible = false,
		})
		stack(page)
		pages[name] = page
	end
	-- Only the Player tab shows the status line (its edits report there); the others use their card's own note.
	local function showTab(name)
		for tab, page in pages do
			page.Visible = tab == name
			tabButtons[tab].BackgroundColor3 = if tab == name then C.ACCENT else C.SURFACE
		end
		status.Visible = name == "Player"
		local top = if status.Visible then 134 else 98
		scroll.Position = UDim2.fromOffset(10, top)
		scroll.Size = UDim2.new(1, -20, 1, -top - 10)
		scroll.CanvasPosition = Vector2.zero
	end
	for i, name in TABS do
		tabButtons[name] = button(tabBar, name:upper(), UDim2.new(1 / 3, -4, 1, 0))
		tabButtons[name].LayoutOrder = i
		tabButtons[name].Activated:Connect(function()
			showTab(name)
		end)
	end

	-- Player tab: who, what to edit, and the destructive actions.
	local playerPage = pages.Player
	local who = Kit.card(playerPage, 1, "Player")
	local targetRow = row(who, 40, 1)
	local target = field(targetRow, "Roblox user ID", UDim2.new(0.6, -3, 1, 0))
	local online = button(targetRow, "In this server", UDim2.new(0.4, -3, 1, 0))
	local onlineList = make("Frame", who, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		Visible = false,
	})
	stack(onlineList)

	local edit = Kit.card(playerPage, 2, "Edit inventory")
	local kindFrame = make("Frame", edit, {
		Size = UDim2.new(1, 0, 0, 106),
		LayoutOrder = 1,
		BackgroundTransparency = 1,
	})
	make("UIGridLayout", kindFrame, {
		CellSize = UDim2.new(0.25, -4, 0, 32),
		CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local editRow = row(edit, 40, 2)
	local item = field(editRow, "Catalog ID", UDim2.new(0.47, -6, 1, 0))
	local browse = button(editRow, "Browse", UDim2.new(0.29, -6, 1, 0))
	local amount = field(editRow, "Amount", UDim2.fromScale(1, 1), "1")
	local items = make("ScrollingFrame", edit, {
		Size = UDim2.new(1, 0, 0, 138),
		LayoutOrder = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
	})
	stack(items)
	local controls = row(edit, 38, 4)
	local give = button(controls, "Give", UDim2.new(0.5, -3, 1, 0), C.ACCENT)
	local take = button(controls, "Take", UDim2.new(0.5, -3, 1, 0))
	local revoke = button(controls, "Revoke die", UDim2.new(1 / 3, -4, 1, 0), C.DANGER)

	local danger = Kit.card(playerPage, 3, "Danger zone")
	local resetRow = row(danger, 38, 1)
	local reset = button(resetRow, "Reset profile…", UDim2.new(0.5, -3, 1, 0), C.DANGER)
	local unlock = button(resetRow, "Grant all", UDim2.new(0.5, -3, 1, 0), C.ACCENT)
	local confirmRow = row(danger, 38, 2)
	confirmRow.Visible = false
	local confirmText = field(confirmRow, "Type RESET", UDim2.new(0.58, -3, 1, 0))
	local confirm = button(confirmRow, "Confirm reset", UDim2.new(0.42, -3, 1, 0), C.DANGER)

	-- Everyone tab (every server) and Testing tab (this server only / local).
	require(script.Parent.AdminGift.GiftSection).Build(pages.Everyone, 1, Kit)
	require(script.Parent.AdminAnnounce.AnnounceSection).Build(pages.Everyone, 2, Kit)
	require(script.Parent.Roll.Cutscene.RollAdminSection).Build(pages.Testing, 1, Kit)
	require(script.Parent.AdminRoll.RollForceSection).Build(pages.Testing, 2, Kit)
	require(script.Parent.AdminBoss.BossSection).Build(pages.Testing, 3, Kit)
	showTab("Player")

	local kind = "Gold"
	local selected = {}
	local pending = false
	local resetTarget

	local function feedback(message, errorState)
		Kit.say(status, message, errorState)
	end

	local function disarm()
		resetTarget = nil
		confirmText.Text = ""
		confirmRow.Visible = false
	end

	local function userId()
		local id = tonumber(target.Text:match("^%s*(%d+)%s*$") or "")
		return if id and id >= 1 and id < 2 ^ 53 then id else nil
	end

	local function activate(nextKind)
		kind = nextKind
		revoke.Visible = kind == "Dice"
		local actionWidth = if revoke.Visible then UDim2.new(1 / 3, -4, 1, 0) else UDim2.new(0.5, -3, 1, 0)
		give.Size, take.Size = actionWidth, actionWidth
		item.Visible = BY_ID[kind] == true
		browse.Visible = item.Visible and kind ~= "Passes"
		items.Visible = false
		item.Text = if kind == "Passes" then "Vip" else "" -- Vip is the only pass so far
		amount.Visible = not ONE_ONLY[kind]
		amount.Size = if item.Visible then UDim2.fromScale(0.24, 1) else UDim2.fromScale(1, 1)
		disarm()
		for key, control in selected do
			control.BackgroundColor3 = if key == kind then C.ACCENT else C.SURFACE
		end
		if kind == "Dice" then
			feedback("The first copy unlocks a die. Revoke die takes ownership and all copies.")
		elseif kind == "Passes" then
			feedback(
				"Give grants the pass for free (saved on the profile). Take removes only that grant, not a Robux purchase."
			)
		else
			feedback("")
		end
	end

	for i, key in KINDS do
		local control = button(kindFrame, LABELS[key] or key, UDim2.new())
		selected[key] = control
		control.LayoutOrder = i
		control.Activated:Connect(function()
			activate(key)
		end)
	end
	activate(kind)
	feedback("Enter a user ID or choose a player in this server.")

	local function removeChoices(container)
		for _, child in container:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
	end

	online.Activated:Connect(function()
		onlineList.Visible = not onlineList.Visible
		if not onlineList.Visible then
			return
		end
		removeChoices(onlineList)
		local connected = Players:GetPlayers()
		table.sort(connected, function(a, b)
			return a.Name < b.Name
		end)
		for i, candidate in connected do
			local choice =
				button(onlineList, ("%s · %d"):format(candidate.Name, candidate.UserId), UDim2.new(1, 0, 0, 27))
			choice.LayoutOrder = i
			choice.Activated:Connect(function()
				target.Text = tostring(candidate.UserId)
				onlineList.Visible = false
			end)
		end
	end)

	browse.Activated:Connect(function()
		items.Visible = not items.Visible
		if not items.Visible then
			return
		end
		removeChoices(items)
		items.CanvasPosition = Vector2.zero
		local catalog = NetClient.LastCatalog and NetClient.LastCatalog[kind]
		if not catalog then
			items.Visible = false
			feedback("Catalog is loading. You can enter an exact ID.", true)
			return
		end
		for i, entry in catalog do
			local choice = button(items, ("%s · %s"):format(entry.Name, entry.Id), UDim2.new(1, -5, 0, 30))
			choice.LayoutOrder = i
			choice.Activated:Connect(function()
				item.Text = entry.Id
				items.Visible = false
			end)
		end
	end)

	local function send(action, id, category, entryId, quantity)
		if pending then
			return
		end
		pending = true
		disarm()
		feedback("Applying edit…")
		local ok, code = NetClient.Request("AdminAction", action, id, category, entryId, quantity)
		pending = false
		if code then
			feedback(MESSAGES[code] or ("Request returned " .. code .. "."), not ok)
		elseif ok then
			feedback(("Applied to user %d."):format(id))
		else
			feedback("The edit could not be confirmed.", true)
		end
	end

	local function adjust(action)
		local id = userId()
		if not id then
			feedback("Enter a valid Roblox user ID.", true)
			return
		end
		local quantity = if ONE_ONLY[kind] or action == "Revoke"
			then 1
			else tonumber(amount.Text:match("^%s*(%d+)%s*$") or "")
		if not quantity or quantity < 1 or quantity > 1_000_000_000 then
			feedback("Enter a whole amount from 1 to 1,000,000,000.", true)
			return
		end
		local entryId = if BY_ID[kind] then item.Text:match("^%s*(.-)%s*$") else ""
		if BY_ID[kind] and (#entryId == 0 or #entryId > 32) then
			feedback("Choose or enter a catalog ID.", true)
			return
		end
		send(action, id, kind, entryId, quantity)
	end

	give.Activated:Connect(function()
		adjust("Give")
	end)
	take.Activated:Connect(function()
		adjust("Take")
	end)
	revoke.Activated:Connect(function()
		adjust("Revoke")
	end)
	unlock.Activated:Connect(function()
		local id = userId()
		if id then
			send("Unlock", id, "All", "UNLOCK", 0)
		else
			feedback("Enter a valid Roblox user ID.", true)
		end
	end)
	reset.Activated:Connect(function()
		if pending then
			return
		end
		if resetTarget then
			disarm()
			feedback("Reset canceled.")
			return
		end
		resetTarget = userId()
		confirmRow.Visible = resetTarget ~= nil
		feedback(
			if resetTarget
				then ("User %d will lose progress and inventory. Type RESET to confirm."):format(resetTarget)
				else "Enter a valid Roblox user ID.",
			true
		)
	end)
	confirm.Activated:Connect(function()
		if not resetTarget or userId() ~= resetTarget or confirmText.Text ~= "RESET" then
			feedback("Confirm the selected user and type RESET.", true)
			return
		end
		send("Reset", resetTarget, "", confirmText.Text, 0)
	end)
	target:GetPropertyChangedSignal("Text"):Connect(disarm)
	local function toggle()
		window.Visible = not window.Visible
		if not window.Visible then
			disarm()
		end
	end
	launch.Activated:Connect(toggle)
	close.Activated:Connect(toggle)
end

function AdminPanel.Start()
	local player = Players.LocalPlayer
	if player:GetAttribute("AdminPanelAllowed") == true then
		mount(player)
		return
	end
	local connection
	connection = player:GetAttributeChangedSignal("AdminPanelAllowed"):Connect(function()
		if player:GetAttribute("AdminPanelAllowed") == true then
			connection:Disconnect()
			mount(player)
		end
	end)
end

return AdminPanel
