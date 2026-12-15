-- Co-op popup: a modal over the Play window; the CO-OP button opens it and opening makes a fresh party (a new code).
--   The code, a field to join a friend's code, invitable friends in this server, the two members, QUEUE / CANCEL (random
--   partner) or READY (two members), LEAVE PARTY.
-- CoopPopup.new(shell, { toast = (string) -> () }) -> :Open() :Hide() :IsOpen() :Destroy()
-- Design px under the shell's UIScale; every touch target is >= 44 real px (rows grow on phones, columns scroll).
-- Closing it (X, tap outside, B, the Roblox menu, the Play window closing) disbands the party; a match starting does not.
-- Every request is guarded by the server; rejections toast in Lobby.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")

local CodesLogic = require(script.Parent.Parent.Codes.CodesLogic)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CoopLogic = require(script.Parent.CoopLogic)
local NetClient = require(script.Parent.Parent.NetClient)
local RankSprites = require(script.Parent.Parent.RankSprites)
local Parts = require(script.Parent.Parent.Bag.Parts)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Shared = require(script.Parent.Parent.SharedSprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local Z = 60 -- above the window's own children (Sibling ordering)
local MIN_HIT = 44 -- real px
local GREY = Color3.fromRGB(190, 190, 202)
local GOLD = Color3.fromRGB(249, 199, 53)
local FREDOKA = Font.new("rbxasset://fonts/families/FredokaOne.json")

local CoopPopup = {}
CoopPopup.__index = CoopPopup

function CoopPopup.new(shell, deps)
	local self = setmetatable({}, CoopPopup)
	local conns = {}
	local alive = true
	local isOpen = false
	local busy = false
	local players = Players
	local me = players.LocalPlayer
	local window, scaled, bagRoot = shell.Window, shell.Scaled, shell.Bag

	local backdrop = make("TextButton", {
		Name = "CoopBackdrop",
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = Z,
	}, window)
	make("UICorner", { CornerRadius = UDim.new(0, 28) }, backdrop)
	local panel = Chrome.panel(backdrop, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = Z + 1,
		Radius = 18,
	})
	local sink = make("TextButton", { -- a tap on the panel must not reach the backdrop
		Name = "Sink",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Active = true,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 1,
	}, panel)
	Parts.text(panel, {
		Name = "Title",
		Text = "CO-OP",
		TextSize = 40,
		Position = UDim2.fromOffset(24, 8),
		Size = UDim2.new(1, -120, 0, 52),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = Z + 3,
	}, 3)
	local close = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		Image = Shared.Close.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5), -- same size and spot as the Play window's X (Bag/Shell design px)
		Position = UDim2.new(1, -44.5, 0, 34),
		Size = UDim2.fromOffset(52, 48),
		ZIndex = Z + 4,
	}, panel)
	Parts.interact(close, function(state)
		close.Image = Shared[if state == "Pressed"
			then "ClosePressed"
			elseif state == "Hover" then "CloseHover"
			else "Close"].Image
	end)
	Parts.text(panel, {
		Name = "Bonus",
		Text = "+15% GEMS WITH A FRIEND",
		TextSize = 22,
		TextColor3 = Color3.fromRGB(249, 199, 53),
		Position = UDim2.fromOffset(150, 8),
		Size = UDim2.fromOffset(300, 52),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = Z + 3,
	}, 2)
	local body = make("Frame", { Name = "Body", BackgroundTransparency = 1, ZIndex = Z + 2 }, panel)
	local inviteBtn -- Roblox's own invite menu; built below once button() exists, placed by layout()

	local waitLabel: TextLabel? = nil
	local searchStart: number? = nil -- os.clock() when this search began (client side; the party has no start time)
	local function searchText(): string
		local t = math.max(0, math.floor(os.clock() - (searchStart or os.clock())))
		return string.format("Searching for a partner... %d:%02d", t // 60, t % 60)
	end
	local PW, PH = 960, 560
	local maxW, maxH = 960, 560 -- the Party page's panel; layout() shrinks it to the window
	local function minD(): number -- design px that are 44 real px
		local k = panel.AbsoluteSize.X / math.max(PW, 1)
		return math.ceil(MIN_HIT / math.max(k, 0.2))
	end
	local function layout()
		local w, h = window.Size.X.Offset, window.Size.Y.Offset
		PW, PH = math.max(300, math.min(maxW, w - 40)), math.max(240, math.min(maxH, h - 30))
		panel.Size = UDim2.fromOffset(PW, PH)
		local md = minD()
		-- Mirror the Play window's own X (size and inset from its corner), so a phone's compact metrics carry over.
		local sx, sp = shell.CloseButton.Size, shell.CloseButton.Position
		close.Size = UDim2.fromOffset(math.max(sx.X.Offset, md), math.max(sx.Y.Offset, md))
		close.Position = UDim2.fromOffset(PW - (w - sp.X.Offset), sp.Y.Offset)
		if inviteBtn then
			inviteBtn.Size = UDim2.fromOffset(150, math.max(44, md))
			inviteBtn.Position = UDim2.fromOffset(close.Position.X.Offset - close.Size.X.Offset / 2 - 12, sp.Y.Offset)
		end
		body.Position = UDim2.fromOffset(20, 68)
		body.Size = UDim2.fromOffset(PW - 40, PH - 68 - 18)
	end

	-- Widgets ---------------------------------------------------------------------------------------------------
	local function text(parent, o)
		local l = Parts.text(parent, {
			Name = o.Name or "Text",
			Text = o.Text,
			TextSize = o.Size,
			TextColor3 = o.Color or Color3.new(1, 1, 1),
			TextXAlignment = o.Align or Enum.TextXAlignment.Center,
			AnchorPoint = o.Anchor,
			Position = o.Position,
			Size = o.Dims or UDim2.new(1, 0, 0, math.ceil(o.Size * 1.2)),
			LayoutOrder = o.Order or 0,
			ZIndex = o.Z or parent.ZIndex + 1,
		}, o.Stroke or 2)
		l.TextSize = Parts.fitSize(o.Text, (o.W or 400) * 0.95, o.Size, 12)
		return l
	end
	local function button(parent, label: string, style: string, w: number, h: number, onClick, order: number?)
		local b = Parts.button(parent, {
			Name = "Btn",
			Style = style,
			Label = label,
			TextSize = math.floor(h * 0.5),
			Size = UDim2.fromOffset(w, math.max(h, minD())),
			Order = order,
		})
		b.ZIndex = parent.ZIndex + 1
		b.Label.ZIndex = b.ZIndex + 1
		b:SetAttribute("TextFixed", Parts.fitSize(label, w - 24, math.floor(h * 0.5), 12))
		b.Label.TextSize = b:GetAttribute("TextFixed")
		b.Label.TextTruncate = Enum.TextTruncate.None
		b.Activated:Connect(onClick)
		return b
	end
	inviteBtn = button(panel, "INVITE", "Purple", 150, 44, function()
		task.spawn(function()
			local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, me)
			if ok and can then
				pcall(SocialService.PromptGameInvite, SocialService, me)
			else
				deps.toast("Invites are unavailable right now.")
			end
		end)
	end)
	inviteBtn.AnchorPoint, inviteBtn.ZIndex = Vector2.new(1, 0.5), Z + 4
	inviteBtn.Label.ZIndex = Z + 5

	local function column(parent, name: string, pos: UDim2, size: UDim2)
		local c = make("ScrollingFrame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Position = pos,
			Size = size,
			ZIndex = parent.ZIndex + 1,
		}, parent)
		Chrome.scrollBar(c)
		make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, c)
		make("UIPadding", {
			PaddingTop = UDim.new(0, 3),
			PaddingLeft = UDim.new(0, 3),
			PaddingRight = UDim.new(0, 9),
			PaddingBottom = UDim.new(0, 3),
		}, c)
		return c
	end
	local function clear(f: Instance)
		for _, c in f:GetChildren() do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
				c:Destroy()
			end
		end
	end

	-- Requests ---------------------------------------------------------------------------------------------------
	local function act(action: string, arg: any, after: (() -> ())?)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("PartyAction", action, arg) -- a rejection toasts from Lobby
			busy = false
			if ok and after and alive then
				after()
			end
		end)
	end

	-- Friends (this server) ---------------------------------------------------------------------------------------
	local isFriend: { [number]: boolean } = {}
	local asked: { [number]: boolean } = {}
	local invitedAt: { [number]: number } = {}
	local friendsBox: ScrollingFrame? = nil
	local renderFriends

	local function askFriends()
		for _, p in players:GetPlayers() do
			if p ~= me and not asked[p.UserId] then
				asked[p.UserId] = true
				task.spawn(function()
					local ok, yes = pcall(me.IsFriendsWith, me, p.UserId)
					if ok and yes == true and alive then
						isFriend[p.UserId] = true
						if isOpen then
							renderFriends()
						end
					end
				end)
			end
		end
	end

	function renderFriends()
		local box = friendsBox
		if not box or not box.Parent then
			return
		end
		clear(box)
		local all = {}
		local world = if deps.world then deps.world() else 1
		for _, p in players:GetPlayers() do
			if world == nil or world < 2 or p == me or p:GetAttribute("World" .. world .. "Access") == true then -- a player who cannot play the chosen world is not listed
				table.insert(all, { UserId = p.UserId, Name = p.DisplayName })
			end
		end
		local inParty = {}
		for _, m in CoopLogic.members(NetClient.Last) do
			inParty[m.UserId] = true
		end
		local list = CoopLogic.friends(all, me.UserId, isFriend, inParty)
		local w = box.Size.X.Offset
		if #list == 0 then
			text(box, {
				Name = "Empty",
				Text = "No other players in this server",
				Size = 24,
				Color = GREY,
				W = w,
				Dims = UDim2.new(1, -6, 0, 70),
			})
			return
		end
		local rowH = math.max(56, minD())
		for i, p in list do
			local row = Chrome.strip(box, {
				Name = "Friend" .. i,
				Size = UDim2.new(1, -6, 0, rowH),
				LayoutOrder = i,
				ZIndex = box.ZIndex + 1,
				Radius = 12,
			})
			local recent = CoopLogic.invitedRecently(invitedAt[p.UserId], os.clock())
			text(row, {
				Name = "Name",
				Text = p.Name,
				Size = 26,
				Align = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(14, 0),
				Dims = UDim2.new(1, -170, 1, 0),
				W = w - 170,
			})
			local b = button(row, if recent then "INVITED" else "INVITE", "Green", 130, 44, function()
				if CoopLogic.invitedRecently(invitedAt[p.UserId], os.clock()) then
					return
				end
				invitedAt[p.UserId] = os.clock()
				task.spawn(function()
					NetClient.Request("PartyAction", "Invite", p.UserId)
				end)
				renderFriends()
				task.delay(CoopLogic.INVITE_COOLDOWN + 0.05, function()
					if alive and isOpen then
						renderFriends()
					end
				end)
			end)
			b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0)
			Parts.setButton(b, { Enabled = not recent })
		end
	end

	-- Keyboard lift (phones): raise the window so the code field clears the on-screen keyboard (same rule as Codes).
	local liftTween
	local codeBox: TextBox? = nil
	local function setLift(px: number)
		if liftTween then
			liftTween:Cancel()
			liftTween = nil
		end
		local goal = UDim2.fromOffset(0, -px)
		if scaled.Position == goal then
			return
		end
		if SettingsLogic.get("reducedMotion") or not bagRoot.Visible then
			scaled.Position = goal
		else
			liftTween = TweenService:Create(scaled, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Position = goal })
			liftTween:Play()
		end
	end
	local function updateLift()
		local box = codeBox
		local kb: number? = nil
		if box and box.Parent and box:IsFocused() and UserInputService.OnScreenKeyboardVisible and bagRoot.Visible then
			local pos, size = UserInputService.OnScreenKeyboardPosition, UserInputService.OnScreenKeyboardSize
			local top = bagRoot.Parent.AbsolutePosition.Y
			if pos.Y > 0 then
				kb = pos.Y - top
			elseif size.Y > 0 then
				kb = bagRoot.Parent.AbsoluteSize.Y - size.Y
			end
		end
		if kb == nil or not box then
			setLift(0)
			return
		end
		local t = box.AbsolutePosition.Y - scaled.AbsolutePosition.Y
		setLift(CodesLogic.lift(t, t + box.AbsoluteSize.Y, kb))
	end
	for _, prop in { "OnScreenKeyboardVisible", "OnScreenKeyboardPosition", "OnScreenKeyboardSize" } do
		table.insert(conns, UserInputService:GetPropertyChangedSignal(prop):Connect(updateLift))
	end

	-- Pages ---------------------------------------------------------------------------------------------------------
	local typed = "" -- the code field keeps what was typed across a re-render
	local hide

	local function pageParty(snap, bw: number, bh: number)
		local party = snap.Party
		local members = CoopLogic.members(snap)
		local two = #members == 2
		local footH = math.max(72, minD())
		local colH = bh - footH - 12
		local leftW = math.floor((bw - 14) / 2) -- equal columns
		local rightW = bw - 14 - leftW

		-- Left: code, join, members
		local left = column(body, "Left", UDim2.fromOffset(0, 0), UDim2.fromOffset(leftW, colH))
		local lw = leftW - 12
		local codeP = Chrome.panel(
			left,
			{ Name = "Code", Size = UDim2.new(1, -6, 0, 150), LayoutOrder = 1, ZIndex = left.ZIndex + 1, Radius = 14 }
		)
		text(
			codeP,
			{ Name = "Cap", Text = "PARTY CODE", Size = 22, Color = GREY, Position = UDim2.fromOffset(0, 8), W = lw }
		)
		local code = text(codeP, {
			Name = "CodeText",
			Text = CoopLogic.spaceCode(party.Code),
			Size = 66,
			Color = GOLD,
			Position = UDim2.fromOffset(0, 36),
			Dims = UDim2.new(1, 0, 0, 82),
			W = lw - 10,
			Stroke = 3,
		})
		code.TextTruncate = Enum.TextTruncate.None
		text(codeP, {
			Name = "Hint",
			Text = "Friends on any server can enter this code",
			Size = 19,
			Color = GREY,
			Position = UDim2.fromOffset(0, 120),
			W = lw - 10,
		})

		local joinH = math.max(56, minD())
		local joinRow = make("Frame", {
			Name = "Join",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -6, 0, joinH),
			LayoutOrder = 2,
			ZIndex = left.ZIndex + 1,
		}, left)
		local fieldW = lw - 6 - 130 - 8
		local field = Chrome.field(
			joinRow,
			{ Name = "Field", Size = UDim2.fromOffset(fieldW, joinH), ZIndex = joinRow.ZIndex + 1 }
		)
		local box = make("TextBox", {
			Name = "Box",
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			FontFace = FREDOKA,
			TextSize = math.min(32, joinH - 16),
			TextColor3 = Color3.new(1, 1, 1),
			PlaceholderText = "Friend's code",
			PlaceholderColor3 = Color3.fromRGB(170, 168, 175),
			Text = typed,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.fromScale(1, 1),
			ZIndex = field.ZIndex + 1,
		}, field)
		make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 10) }, box)
		codeBox = box
		local function join()
			local c = CoopLogic.cleanInput(box.Text)
			if #c ~= CoopLogic.CODE_LEN then
				deps.toast(`Enter the {CoopLogic.CODE_LEN} character code.`)
				return
			end
			act("Join", c, function()
				typed = ""
				hide() -- a code on another server teleports the player
			end)
		end
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local kept = CoopLogic.cleanInput(box.Text)
			typed = kept
			if kept ~= box.Text then
				box.Text = kept
			end
		end)
		box.Focused:Connect(updateLift)
		box.FocusLost:Connect(function(enter)
			if enter then
				join()
			end
			updateLift()
		end)
		local jb = button(joinRow, "JOIN", "Green", 130, joinH, join) -- as tall as the code field
		jb:SetAttribute("TextFixed", 34)
		jb.Label.TextSize = 34
		jb.AnchorPoint, jb.Position = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0)

		text(left, {
			Name = "MembersCap",
			Text = "PARTY",
			Size = 22,
			Color = GREY,
			W = lw,
			Align = Enum.TextXAlignment.Left,
			Order = 3,
		})
		for i, m in members do
			local row = Chrome.panel(left, {
				Name = "Member" .. i,
				Size = UDim2.new(1, -6, 0, math.max(56, minD())),
				LayoutOrder = 3 + i,
				ZIndex = left.ZIndex + 1,
				Radius = 12,
			})
			text(row, {
				Name = "Name",
				Text = m.Name,
				Size = 26,
				Align = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(62, 0),
				Dims = UDim2.new(1, -290, 1, 0),
				W = lw - 290,
			})
			local emblem = RankSprites[CoopLogic.rankKey(m) or ""] -- DR rank prefix, left of the name
			if emblem then
				local h = 40
				make("ImageLabel", {
					Name = "Rank",
					BackgroundTransparency = 1,
					Image = emblem.Image,
					ScaleType = Enum.ScaleType.Fit,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 12, 0.5, 0),
					Size = UDim2.fromOffset(math.round(h * emblem.W / emblem.H), h),
					ZIndex = row.ZIndex + 1,
				}, row)
			end
			if m.Ready then -- only READY is shown; an unready player has no tag
				local tag = Parts.Pill(row, "Green", "READY", { Name = "Ready", H = 28, TextSize = 18, W = 104 })
				tag.AnchorPoint, tag.Position, tag.ZIndex =
					Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0), row.ZIndex + 1
			end
			if m.Leader then
				local lead = Parts.Pill(row, "Gold", "LEADER", { Name = "Leader", H = 28, TextSize = 18, W = 100 })
				lead.AnchorPoint, lead.Position, lead.ZIndex =
					Vector2.new(1, 0.5), UDim2.new(1, if m.Ready then -120 else -10, 0.5, 0), row.ZIndex + 1
				row:FindFirstChild("Name").Size = UDim2.new(1, -300, 1, 0)
			end
		end
		waitLabel = nil
		if not two then
			if party.Searching and not searchStart then
				searchStart = os.clock()
			end
			waitLabel = text(left, {
				Name = "Waiting",
				Text = if party.Searching then searchText() else "Waiting for a partner...",
				Size = 22,
				Color = GREY,
				W = lw,
				Order = 9,
			})
			if not party.Searching then
				waitLabel = nil
			end
		end
		if not party.Searching or two then
			searchStart = nil
		end

		-- Right: friends in this server
		local rightP = Chrome.panel(body, {
			Name = "FriendsPanel",
			Position = UDim2.fromOffset(leftW + 14, 0),
			Size = UDim2.fromOffset(rightW, colH),
			ZIndex = body.ZIndex + 1,
			Radius = 14,
		})
		text(rightP, {
			Name = "Cap",
			Text = "PLAYERS IN THIS SERVER",
			Size = 22,
			Color = GREY,
			Position = UDim2.fromOffset(0, 8),
			W = rightW - 20,
		})
		friendsBox = column(rightP, "Friends", UDim2.fromOffset(8, 40), UDim2.fromOffset(rightW - 16, colH - 48))
		friendsBox.Size = UDim2.fromOffset(rightW - 16, colH - 48)
		askFriends()
		renderFriends()

		-- Footer
		local fw = math.floor((bw - 14) / 2)
		local foot = make("Frame", {
			Name = "Footer",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, colH + 12),
			Size = UDim2.fromOffset(bw, footH),
			ZIndex = body.ZIndex + 1,
		}, body)
		local main
		if two then
			local ready = snap.CoopReady == true
			main = button(
				foot,
				if ready then "CANCEL READY" else "READY",
				if ready then "Grey" else "Green",
				fw,
				64,
				function()
					if busy then
						return
					end
					busy = true
					task.spawn(function()
						NetClient.Request("CoopReady", not ready) -- rejection toasts from Lobby
						busy = false
					end)
				end
			)
		else
			local searching = snap.Party.Searching == true
			main = button(
				foot,
				if searching then "CANCEL" else "QUEUE",
				if searching then "Grey" else "Purple",
				fw,
				64,
				function()
					act("Search", not searching)
				end
			)
		end
		main.AnchorPoint, main.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5)
		local leave = button(foot, "LEAVE PARTY", "Red", fw, 64, function()
			act("Leave", false)
		end)
		leave.AnchorPoint, leave.Position = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5)
	end

	local shown: string? = nil
	task.spawn(function() -- the queue timer counts up while searching
		while alive do
			task.wait(0.5)
			if waitLabel and waitLabel.Parent then
				waitLabel.Text = searchText()
			end
		end
	end)
	local function render()
		local snap = NetClient.Last
		if not snap then
			return
		end
		shown = CoopLogic.key(snap)
		local inParty = type(snap.Party) == "table"
		layout()
		clear(body)
		friendsBox, codeBox = nil, nil
		local bw, bh = body.Size.X.Offset, body.Size.Y.Offset
		backdrop.Visible = inParty and isOpen -- nothing is drawn while the new party is still being created
		if inParty then
			pageParty(snap, bw, bh)
		end
	end

	function hide(leave: boolean?) -- leave: the player closed the popup, so the party is disbanded (not when a match starts)
		if not isOpen then
			return
		end
		isOpen = false
		if leave and NetClient.Last and NetClient.Last.Party then
			task.spawn(NetClient.Request, "PartyAction", "Leave", false)
		end
		backdrop.Visible = false
		local f = UserInputService:GetFocusedTextBox()
		if f and f:IsDescendantOf(panel) then
			f:ReleaseFocus()
		end
		setLift(0)
	end

	backdrop.Activated:Connect(function()
		hide(true)
	end)
	close.Activated:Connect(function()
		hide(true)
	end)
	sink.Activated:Connect(function() end)

	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				hide(false) -- a match is starting: the party plays on
			elseif isOpen and CoopLogic.key(snap) ~= shown then
				render()
			end
		end)
	)
	table.insert(
		conns,
		players.PlayerAdded:Connect(function()
			if isOpen then
				askFriends()
				renderFriends()
			end
		end)
	)
	table.insert(
		conns,
		players.PlayerRemoving:Connect(function(p)
			isFriend[p.UserId], asked[p.UserId] = nil, nil
			if isOpen then
				task.defer(renderFriends)
			end
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			hide(true)
		end)
	)
	table.insert(
		conns,
		window:GetPropertyChangedSignal("Size"):Connect(function()
			if isOpen then
				render()
			end
		end)
	)

	function self.Open(_)
		if isOpen then
			return
		end
		isOpen = true
		render()
		if not (NetClient.Last and NetClient.Last.Party) then -- opening makes a fresh party (a new code); retried if a Leave is still throttling
			task.spawn(function()
				for _ = 1, 4 do
					if not (alive and isOpen) or (NetClient.Last and NetClient.Last.Party) then
						return
					end
					if NetClient.Request("PartyAction", "Create", false) then
						return
					end
					task.wait(0.6)
				end
			end)
		end
	end
	self.Hide = function()
		hide(true)
	end
	self.IsOpen = function()
		return isOpen
	end
	self._destroy = function()
		alive = false
		hide(false)
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		backdrop:Destroy()
	end
	return self
end

function CoopPopup:Destroy()
	self._destroy()
end

return CoopPopup
