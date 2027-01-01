-- Co-op window: the players of this server, each with an INVITE button (friends first, your teammate on top), and one button below:
-- INVITE FRIENDS (Roblox's own invite, for friends who are not here) or LEAVE TEAM. Opened from a place in YOUR TEAM of the Play menu,
-- which also holds FIND A PARTNER. The Play window is hidden while this one is up.
-- CoopPopup.new(playShell, { toast = (string) -> (), onShow = () -> () }) -> :Open() :Hide() :IsOpen() :Destroy()
-- One fixed design size for every screen: the Shell scales it down. Every request is guarded by the server; rejections toast in Lobby.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CoopLogic = require(script.Parent.CoopLogic)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local PipText = require(game:GetService("ReplicatedStorage").Shared.PipText)

local make = UiKit.make
local Z = 22 -- the shell's Content slot
local WINDOW = { W = 720, H = 640 }
local BW, BH = WINDOW.W - 44, WINDOW.H - 84 -- the Shell's content box, design px
local TOP_H, FOOT_H, GAP = 10, 70, 14
local ROW_H, FACE, BTN_W = 76, 58, 150
local GREY = Color3.fromRGB(190, 190, 202)
local FACE_BACK = Color3.fromRGB(115, 62, 18)

local CoopPopup = {}
CoopPopup.__index = CoopPopup

function CoopPopup.new(playShell, deps)
	local self = setmetatable({}, CoopPopup)
	local conns = {}
	local alive, isOpen, busy = true, false, false
	local me = Players.LocalPlayer
	local shell = playShell:Sub("Coop", "CO-OP", WINDOW)
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(BW, BH),
		ZIndex = Z,
	}, shell.Slots.Content)

	local function text(parent, o)
		local l = Parts.text(parent, {
			Name = o.Name,
			Text = o.Text,
			AutoLocalize = o.AutoLocalize ~= false,
			TextSize = o.Size,
			TextColor3 = o.Color or Color3.new(1, 1, 1),
			TextXAlignment = o.Align or Enum.TextXAlignment.Center,
			AnchorPoint = o.Anchor,
			Position = o.Position,
			Size = o.Dims,
			ZIndex = parent.ZIndex + 1,
		}, 2)
		l.TextSize = Parts.fitSize(o.Text, o.W * 0.95, o.Size, 12)
		return l
	end
	local function button(parent, label: string, style: string, w: number, h: number, onClick)
		local px = Parts.fitSize(label, w - 24, math.floor(h * 0.5), 12)
		local b = Parts.button(
			parent,
			{ Name = "Btn", Style = style, Label = label, TextSize = px, Size = UDim2.fromOffset(w, h) }
		)
		b.ZIndex, b.Label.ZIndex = parent.ZIndex + 1, parent.ZIndex + 2
		b:SetAttribute("TextFixed", px)
		b.Label.TextSize, b.Label.TextTruncate = px, Enum.TextTruncate.None
		b.Activated:Connect(onClick)
		return b
	end

	local panel = Chrome.panel(body, {
		Name = "Players",
		Position = UDim2.fromOffset(0, TOP_H),
		Size = UDim2.fromOffset(BW, BH - TOP_H - FOOT_H - GAP),
		ZIndex = Z + 1,
		Radius = 14,
	})
	local list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -20),
		ZIndex = Z + 2,
	}, panel)
	Chrome.scrollBar(list)
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 3),
		PaddingLeft = UDim.new(0, 3),
		PaddingRight = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 3),
	}, list)
	local foot = make("Frame", {
		Name = "Footer",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, BH - FOOT_H),
		Size = UDim2.fromOffset(BW, FOOT_H),
		ZIndex = Z + 1,
	}, body)

	local isFriend: { [number]: boolean } = {}
	local asked: { [number]: boolean } = {}
	local invitedAt: { [number]: number } = {}
	local render

	local function askFriends()
		for _, p in Players:GetPlayers() do
			if p ~= me and not asked[p.UserId] then
				asked[p.UserId] = true
				task.spawn(function()
					local ok, yes = pcall(me.IsFriendsWith, me, p.UserId)
					if ok and yes == true and alive then
						isFriend[p.UserId] = true
						if isOpen then
							render()
						end
					end
				end)
			end
		end
	end

	local function invite(userId: number)
		if CoopLogic.invitedRecently(invitedAt[userId], os.clock()) then
			return
		end
		invitedAt[userId] = os.clock()
		task.spawn(NetClient.Request, "PartyAction", "Invite", userId) -- makes the team when there is none
		render()
		task.delay(CoopLogic.INVITE_COOLDOWN + 0.05, function()
			if alive and isOpen then
				render()
			end
		end)
	end
	local function inviteFriends()
		task.spawn(function()
			local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, me)
			if ok and can then
				pcall(SocialService.PromptGameInvite, SocialService, me)
			else
				deps.toast("Invites are unavailable right now.")
			end
		end)
	end
	local function hide()
		if not isOpen then
			return
		end
		isOpen = false
		shell:Close()
		deps.onShow()
	end
	local function leave()
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("PartyAction", "Leave", false)
			busy = false
			if ok and alive then
				hide()
			end
		end)
	end

	local function playerRow(order: number, p: { UserId: number, Name: string }, teammate: boolean, full: boolean)
		local row = Chrome.strip(list, {
			Name = "Player" .. order,
			Size = UDim2.new(1, 0, 0, ROW_H),
			LayoutOrder = order,
			ZIndex = Z + 3,
			Radius = 14,
		})
		local face = make("ImageLabel", {
			Name = "Face",
			BackgroundColor3 = FACE_BACK,
			BorderSizePixel = 0,
			Image = if p.UserId > 0 then `rbxthumb://type=AvatarHeadShot&id={p.UserId}&w=150&h=150` else "", -- Studio's test players have none
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(FACE, FACE),
			ZIndex = row.ZIndex + 1,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 12) }, face)
		local x = FACE + 26
		text(row, {
			Name = "Name",
			Text = p.Name,
			AutoLocalize = false, -- a name
			Size = 30,
			Align = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(x, 0),
			Dims = UDim2.new(1, -x - BTN_W - 24, 1, 0),
			W = BW - 40 - x - BTN_W - 24,
		})
		if teammate then
			text(row, {
				Name = "Teammate",
				Text = "YOUR TEAM",
				Size = 24,
				Color = Color3.fromHex(PipText.Green),
				Anchor = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 0),
				Dims = UDim2.new(0, BTN_W, 1, 0),
				W = BTN_W,
			})
			return
		end
		local recent = CoopLogic.invitedRecently(invitedAt[p.UserId], os.clock())
		local b = button(row, if recent then "INVITED" else "INVITE", "Green", BTN_W, 52, function()
			invite(p.UserId)
		end)
		b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0)
		Parts.setButton(b, { Enabled = not recent and not full })
	end

	function render()
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		foot:ClearAllChildren()
		local all, inParty = {}, {}
		for _, p in Players:GetPlayers() do
			table.insert(all, { UserId = p.UserId, Name = p.DisplayName })
		end
		local members = CoopLogic.members(NetClient.Last)
		local full = #members >= CoopLogic.MAX
		local order = 0
		for _, m in members do
			inParty[m.UserId] = true
			if m.UserId ~= me.UserId then
				order += 1
				playerRow(order, m, true, full)
			end
		end
		for _, p in CoopLogic.friends(all, me.UserId, isFriend, inParty) do
			order += 1
			playerRow(order, p, false, full)
		end
		if order == 0 then
			text(list, {
				Name = "Empty",
				Text = "Nobody else is here yet",
				Size = 26,
				Color = GREY,
				Dims = UDim2.new(1, 0, 0, 90),
				W = BW - 40,
			})
		end
		if #members > 1 then
			button(foot, "LEAVE TEAM", "Red", BW, FOOT_H, leave)
		else
			button(foot, "INVITE FRIENDS", "Green", BW, FOOT_H, inviteFriends)
		end
	end

	shell:OnClose(hide) -- the X

	local teamSize, shown = 1, nil
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			local formed = CoopLogic.formed(teamSize, snap)
			teamSize = #CoopLogic.members(snap)
			if snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" or formed then
				hide() -- a match is starting, or the two of you stand on the Play page
			elseif isOpen and CoopLogic.key(snap) ~= shown then
				shown = CoopLogic.key(snap)
				render()
			end
		end)
	)
	table.insert(
		conns,
		Players.PlayerAdded:Connect(function()
			if isOpen then
				askFriends()
				render()
			end
		end)
	)
	table.insert(
		conns,
		Players.PlayerRemoving:Connect(function(p)
			isFriend[p.UserId], asked[p.UserId] = nil, nil
			if isOpen then
				task.defer(render)
			end
		end)
	)
	table.insert(conns, GuiService.MenuOpened:Connect(hide))

	function self.Open(_)
		if isOpen then
			return
		end
		isOpen = true
		shown = CoopLogic.key(NetClient.Last)
		askFriends()
		render()
		shell:Open()
		deps.onShow()
	end
	self.Hide = hide
	self.IsOpen = function()
		return isOpen
	end
	self._destroy = function()
		alive = false
		hide()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		shell:Destroy()
	end
	return self
end

function CoopPopup:Destroy()
	self._destroy()
end

return CoopPopup
