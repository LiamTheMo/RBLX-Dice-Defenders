-- The admin panel: a target bar (you, anyone in this server, or anyone by name / user ID) over four tabs that all act on that target.
-- GIVE (items by cell), PLAYER (dice, progress, reset), TEST (forced rolls, bosses, animations), EVERYONE (gifts, announcements).
-- Only a client whose AdminPanelAllowed attribute the server set mounts it, and the server re-checks the admin on every request.
local Players = game:GetService("Players")
local NetClient = require(script.Parent.NetClient)
local Chrome = require(script.Parent.Bag.Chrome)
local Kit = require(script.Parent.AdminKit)
local UiKit = require(script.Parent.UiKit)

local AdminPanel = {}
local MESSAGES = {
	AdminBusy = "An earlier edit is still running.",
	Forbidden = "This account has no admin access.",
	Insufficient = "The player has fewer than that amount.",
	LeaseHeld = "Another server has this profile open. Retry after the player leaves it.",
	NoLiveMatch = "The player has to be in this server (for MP: in a live match).",
	NoProfile = "This ID has no saved profile.",
	NotOwned = "The player does not own that.",
	Overflow = "That goes over the game's count limit.",
	ProfileBusy = "The profile is loading or closing. Try again shortly.",
	SavePending = "Applied in this server. The save is still pending, so do not repeat it.",
	SaveUncertain = "The save could not be confirmed. Check the profile before repeating the edit.",
	StarterDie = "Starter dice cannot be taken away, only their spare copies.",
	Throttled = "Wait a second, then tap again.",
	RateLimited = "Wait a second, then tap again.",
	UnknownItem = "No catalog entry matches that ID.",
	BadArgs = "The server rejected that value (a level or stage that die cannot reach?).",
}

local make, button, field, row, stack, C = Kit.make, Kit.button, Kit.field, Kit.row, Kit.stack, Kit.C
local TABS = { "Give", "Player", "Test", "Everyone" }
local FACE = 44

local function mount(player)
	local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "PlayerAdminPanel",
		ResetOnSpawn = false,
		DisplayOrder = 60,
	})
	local launch = button(gui, "ADMIN", UDim2.fromOffset(100, 42), Color3.fromRGB(240, 170, 30))
	launch.AnchorPoint = Vector2.one
	launch.Position = UDim2.new(1, -16, 1, -16)
	NetClient.State:Connect(function(snapshot) -- in a match a phone's Summon button stands in that corner
		local playing = snapshot.Phase == "Playing" -- slim, between that button and the raid's rule cards
		launch.Size = UDim2.fromOffset(100, if playing then 32 else 42)
		launch.Position = UDim2.new(1, -16, 1, if playing then -64 else -16)
	end)
	task.spawn(function() -- the Play page has its BACK button in that corner
		while gui.Parent do
			local play = gui.Parent:FindFirstChild("PlayBackdrop")
			launch.Visible = not (play and play.Enabled)
			task.wait(0.2)
		end
	end)
	local window = make("Frame", gui, {
		AnchorPoint = Vector2.one,
		Position = UDim2.new(1, -16, 1, -66),
		Size = UDim2.new(1, -32, 1, -82),
		BackgroundTransparency = 1,
		Visible = false,
	})
	make("UISizeConstraint", window, { MaxSize = Vector2.new(470, 720) })
	local fill = Chrome.window(window, 1)
	fill.Active = true -- the wheel over the panel must not zoom the camera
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

	-- The body scrolls as one, so a phone screen keeps room for the cells.
	local status = Kit.note(fill, "", 0)
	status.AnchorPoint = Vector2.new(0, 1)
	status.Position = UDim2.new(0, 14, 1, -6)
	status.Size = UDim2.new(1, -28, 0, 34)
	status.AutomaticSize = Enum.AutomaticSize.None
	status.TextYAlignment = Enum.TextYAlignment.Center
	status.ClipsDescendants = true
	local tabBar = row(fill, 36, 0)
	tabBar.Position = UDim2.fromOffset(10, 50)
	tabBar.Size = UDim2.new(1, -20, 0, 36)
	local scroll = make("ScrollingFrame", fill, {
		Position = UDim2.fromOffset(10, 94),
		Size = UDim2.new(1, -20, 1, -136),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	make("UIPadding", scroll, {
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 4),
	})
	stack(scroll)
	Chrome.scrollBar(scroll)

	-- who every tab acts on
	local who = Kit.card(scroll, 1, "Player")
	local targetId, faces, onTarget = player.UserId, {}, {}
	local strip = make("ScrollingFrame", who, {
		Size = UDim2.new(1, 0, 0, FACE + 24),
		LayoutOrder = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 3,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	make("UIPadding", strip, { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) })
	stack(strip, Enum.FillDirection.Horizontal).Padding = UDim.new(0, 10)
	local findRow = row(who, 36, 2)
	local find = field(findRow, "Username or user ID (offline works too)", UDim2.new(0.75, -3, 1, 0))
	local use = button(findRow, "FIND", UDim2.new(0.25, -3, 1, 0), C.ACCENT)
	find.LayoutOrder, use.LayoutOrder = 1, 2

	local function say(text: string, bad: boolean?)
		Kit.say(status, text, bad)
	end
	local target -- set below
	local function face(id: number, name: string, order: number)
		if faces[id] then
			return
		end
		local holder = make("Frame", strip, {
			Size = UDim2.fromOffset(FACE + 8, FACE + 18),
			LayoutOrder = order,
			BackgroundTransparency = 1,
		})
		local picture = make("ImageButton", holder, {
			Size = UDim2.fromOffset(FACE, FACE),
			Position = UDim2.fromOffset(4, 0),
			BackgroundColor3 = Chrome.FieldFill,
			Image = if id > 0 then `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150` else "",
		})
		make("UICorner", picture, { CornerRadius = UDim.new(0, 12) })
		local rim = Chrome.stroke(picture, Chrome.PanelRim, 3)
		make("TextLabel", holder, {
			Text = name,
			Position = UDim2.fromOffset(0, FACE + 3),
			Size = UDim2.new(1, 0, 0, 15),
			TextColor3 = UiKit.WHITE,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Font = Enum.Font.FredokaOne,
			BackgroundTransparency = 1,
		})
		faces[id] = { Holder = holder, Rim = rim, Name = name }
		picture.Activated:Connect(function()
			target(id)
		end)
	end
	function target(id: number)
		targetId = id
		for key, f in faces do
			f.Rim.Color = if key == id then C.GOLD else Chrome.PanelRim
		end
		for _, changed in onTarget do
			changed()
		end
		say(if id == player.UserId then "Everything goes to you." else `Everything goes to {faces[id].Name} ({id}).`)
	end
	local function join(p: Player)
		face(p.UserId, if p == player then "YOU" else p.Name, if p == player then 0 else 1)
	end
	for _, p in Players:GetPlayers() do
		join(p)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(p)
		local f = faces[p.UserId]
		if f and p ~= player and targetId ~= p.UserId then -- the picked player stays: offline edits still work
			f.Holder:Destroy()
			faces[p.UserId] = nil
		end
	end)
	use.Activated:Connect(function()
		local text = string.match(find.Text, "^%s*@?(.-)%s*$")
		local id, name = tonumber(string.match(text, "^%d+$") or ""), text
		if id == nil and text ~= "" then
			local ok, found = pcall(Players.GetUserIdFromNameAsync, Players, text)
			id = if ok then found else nil
		elseif id then
			local ok, found = pcall(Players.GetNameFromUserIdAsync, Players, id)
			name = if ok then found else text
		end
		if id == nil or id < 1 or id >= 2 ^ 53 then
			say("No Roblox account has that name or ID.", true)
			return
		end
		find.Text = ""
		face(id, name, 2)
		target(id)
	end)

	-- what the sections use on top of the kit
	local pending = false
	local ui = setmetatable({
		Say = say,
		Target = function(): number
			return targetId
		end,
		-- One AdminAction on the target; `what` completes "Name: ...".
		Send = function(action: string, kind: string, id: string, quantity: number, what: string)
			if pending then
				return
			end
			pending = true
			local name = if targetId == player.UserId then "You" else faces[targetId].Name
			say("Working…")
			local ok, code = NetClient.Request("AdminAction", action, targetId, kind, id, quantity)
			pending = false
			if code then
				say(MESSAGES[code] or `Request returned {code}.`, not ok)
			elseif ok then
				say(`{name}: {what}.`)
			else
				say("The edit could not be confirmed.", true)
			end
		end,
	}, { __index = Kit })

	local pages, tabButtons = {}, {}
	for _, name in TABS do
		local page = make("Frame", scroll, {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			Visible = false,
		})
		stack(page)
		pages[name] = page
	end
	local Self = script.Parent.AdminSelf
	local drawPlayer, clearPlayer = require(Self.PlayerSection).Build(pages.Player, 1, ui)
	table.insert(onTarget, clearPlayer)
	-- draw = fills a tab's cells; they need the catalog, which arrives after join, so each tab draws the first time it is shown with it
	local draw = {
		Give = require(Self.SelfSection).Build(pages.Give, 1, ui),
		Player = drawPlayer,
		Test = require(Self.ShowSection).Build(pages.Test, 3, ui),
		Everyone = require(script.Parent.AdminGift.GiftSection).Build(pages.Everyone, 1, ui),
	}
	require(script.Parent.AdminRoll.RollForceSection).Build(pages.Test, 1, ui)
	require(script.Parent.AdminBoss.BossSection).Build(pages.Test, 2, ui)
	require(script.Parent.Roll.Cutscene.RollAdminSection).Build(pages.Test, 4, ui)
	require(script.Parent.AdminAnnounce.AnnounceSection).Build(pages.Everyone, 2, ui)

	local open, drawn = "Give", {}
	local function drawTab()
		if window.Visible and not drawn[open] and NetClient.LastCatalog then
			drawn[open] = true
			draw[open]()
		end
	end
	local function showTab(name)
		open = name
		for tab, page in pages do
			page.Visible = tab == name
			tabButtons[tab].BackgroundColor3 = if tab == name then C.ACCENT else C.SURFACE
		end
		who.Visible = name ~= "Everyone"
		status.Visible = who.Visible
		scroll.CanvasPosition = Vector2.zero
		drawTab()
	end
	for i, name in TABS do
		tabButtons[name] = button(tabBar, name:upper(), UDim2.new(1 / #TABS, -5, 1, 0))
		tabButtons[name].LayoutOrder = i
		tabButtons[name].Activated:Connect(function()
			showTab(name)
		end)
	end
	showTab("Give")
	target(player.UserId)
	NetClient.Catalog:Connect(function()
		task.defer(drawTab)
	end)

	local function toggle()
		window.Visible = not window.Visible
		clearPlayer()
		drawTab()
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
