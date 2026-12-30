-- Co-op window: the shared Shell (same window as every menu); the CO-OP button opens it over Play and opening makes a fresh
-- party (a new code). Left: the two players as big cards (blue = first, orange = second; an empty one invites), what playing together
-- gives, and FIND A PARTNER / CANCEL (random partner) or READY (two members). Right: the code, a field to join a friend's code, the
-- players of this server, LEAVE PARTY.
-- CoopPopup.new(playShell, { toast = (string) -> () }) -> :Open() :Hide() :IsOpen() :Destroy()
-- One fixed design size for every screen: the Shell scales it down. The Play window is hidden while this one is up.
-- Closing it (X, B, the Roblox menu, the Play window closing) disbands the party; a match starting does not.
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
local RarityCell = require(script.Parent.Parent.RarityCell)
local RankSprites = require(script.Parent.Parent.RankSprites)
local Parts = require(script.Parent.Parent.Bag.Parts)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local HudSprites = require(script.Parent.Parent.Sprites)
local SharedSprites = require(script.Parent.Parent.SharedSprites)
local UiKit = require(script.Parent.Parent.UiKit)
local PipText = require(game:GetService("ReplicatedStorage").Shared.PipText)

local make = UiKit.make
local Z = 22 -- the shell's Content slot
local BW, BH = 1068, 582 -- the free Shell's content box, design px
local TOP_H, FOOT_H = 10, 72
local GAP = 14
local STAGE_W, CARD_W, CARD_H = 650, 296, 404 -- left column: the two player cards
local SIDE_W = BW - GAP - STAGE_W -- right column
local GREY = Color3.fromRGB(190, 190, 202)
local GOLD = Color3.fromRGB(249, 199, 53)
local SEAT = { Color3.fromRGB(64, 142, 255), Color3.fromRGB(255, 138, 40) } -- the blue and the orange die of the Duo emblem
local EMPTY = Color3.fromRGB(112, 114, 132)
local FREDOKA = Font.new("rbxasset://fonts/families/FredokaOne.json")

local CoopPopup = {}
CoopPopup.__index = CoopPopup

function CoopPopup.new(playShell, deps)
	local self = setmetatable({}, CoopPopup)
	local conns = {}
	local alive = true
	local isOpen = false
	local busy = false
	local players = Players
	local me = players.LocalPlayer
	local shell = playShell:Sub("Coop", "CO-OP")
	local scaled, bagRoot = shell.Scaled, shell.Bag
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(BW, BH),
		ZIndex = Z,
	}, shell.Slots.Content)

	local waitLabel: TextLabel? = nil
	local searchStart: number? = nil -- os.clock() when this search began (client side; the party has no start time)
	local function searchText(): string
		local t = math.max(0, math.floor(os.clock() - (searchStart or os.clock())))
		return string.format("SEARCHING %d:%02d", t // 60, t % 60)
	end

	-- Widgets ---------------------------------------------------------------------------------------------------
	local function text(parent, o)
		local l = Parts.text(parent, {
			Name = o.Name or "Text",
			Text = o.Text,
			AutoLocalize = o.AutoLocalize ~= false,
			RichText = o.Rich ~= nil, -- o.Rich = the same text without its tags, to measure
			TextSize = o.Size,
			TextColor3 = o.Color or Color3.new(1, 1, 1),
			TextXAlignment = o.Align or Enum.TextXAlignment.Center,
			AnchorPoint = o.Anchor,
			Position = o.Position,
			Size = o.Dims or UDim2.new(1, 0, 0, math.ceil(o.Size * 1.2)),
			LayoutOrder = o.Order or 0,
			ZIndex = o.Z or parent.ZIndex + 1,
		}, o.Stroke or 2)
		l.TextSize = Parts.fitSize(o.Rich or o.Text, (o.W or 400) * 0.95, o.Size, 12)
		return l
	end
	local function button(parent, label: string, style: string, w: number, h: number, onClick, order: number?)
		local b = Parts.button(parent, {
			Name = "Btn",
			Style = style,
			Label = label,
			TextSize = math.floor(h * 0.5),
			Size = UDim2.fromOffset(w, h),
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

	local function photo(userId: number, kind: string, px: number): string
		return if userId > 0 then `rbxthumb://type={kind}&id={userId}&w={px}&h={px}` else "" -- Studio's test players have none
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
				Text = "Nobody else is here yet",
				Size = 22,
				Color = GREY,
				W = w,
				Dims = UDim2.new(1, -6, 0, 70),
			})
			return
		end
		local rowH = 60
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
				AutoLocalize = false, -- a name
				Size = 24,
				Align = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(62, 0),
				Dims = UDim2.new(1, -186, 1, 0),
				W = w - 192,
			})
			local face = make("ImageLabel", {
				Name = "Face",
				BackgroundColor3 = SEAT[2]:Lerp(Color3.new(), 0.55),
				BorderSizePixel = 0,
				Image = photo(p.UserId, "AvatarHeadShot", 150),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 8, 0.5, 0),
				Size = UDim2.fromOffset(44, 44),
				ZIndex = row.ZIndex + 1,
			}, row)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, face)
			local b = button(row, if recent then "INVITED" else "INVITE", "Green", 110, 44, function()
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

	-- One of the two big player cards; member = nil draws the empty seat.
	local function seatCard(parent, i: number, member, party)
		local color = if member then SEAT[i] else EMPTY
		local card = make("Frame", {
			Name = "Player" .. i,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset((i - 1) * (STAGE_W - CARD_W), 0),
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			ZIndex = parent.ZIndex + 1,
		}, parent)
		RarityCell.glow(card, color, 0, card.ZIndex)
		local face = make(
			"Frame",
			{ Name = "Face", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = card.ZIndex + 1 },
			card
		)
		make("UICorner", { CornerRadius = UDim.new(0, 18) }, face)
		RarityCell.apply(face, color, 18, i * 0.4, 4)
		local top = face.ZIndex + 1
		if not member then
			local mark = text(card, {
				Name = "Mark",
				Text = "?",
				Size = 170,
				Position = UDim2.fromOffset(0, 60),
				Dims = UDim2.new(1, 0, 0, 180),
				Stroke = 5,
				Z = top,
			})
			if not SettingsLogic.get("reducedMotion") then
				local info = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
				TweenService:Create(make("UIScale", {}, mark), info, { Scale = 1.12 }):Play()
			end
			waitLabel = text(card, {
				Name = "Waiting",
				Text = if party.Searching then searchText() else "INVITE A FRIEND",
				Size = 28,
				W = CARD_W - 20,
				Position = UDim2.fromOffset(0, 256),
				Z = top,
			})
			if not party.Searching then
				waitLabel = nil
			end
			local invite = button(card, "INVITE", "Green", CARD_W - 60, 62, inviteFriends)
			invite.AnchorPoint, invite.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -22)
			invite.ZIndex, invite.Face.ZIndex, invite.Label.ZIndex = top, top, top + 1
			return
		end
		make("ImageLabel", {
			Name = "Avatar",
			BackgroundTransparency = 1,
			Image = photo(member.UserId, "Avatar", 420),
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -72),
			Size = UDim2.fromOffset(CARD_W - 12, CARD_H - 104),
			ZIndex = top,
		}, card)
		local plate = Chrome.strip(card, {
			Name = "NamePlate",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.new(1, -24, 0, 60),
			ZIndex = top + 1,
			Radius = 12,
		})
		local emblem = RankSprites[CoopLogic.rankKey(member) or ""] -- DR rank, left of the name
		local x = 14
		if emblem then
			local w = math.round(42 * emblem.W / emblem.H)
			make("ImageLabel", {
				Name = "Rank",
				BackgroundTransparency = 1,
				Image = emblem.Image,
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(w, 42),
				ZIndex = plate.ZIndex + 1,
			}, plate)
			x = w + 18
		end
		text(plate, {
			Name = "Name",
			Text = member.Name,
			AutoLocalize = false, -- a name
			Size = 28,
			Align = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(x, 0),
			Dims = UDim2.new(1, -x - 8, 1, 0),
			W = CARD_W - 24 - x - 8,
		})
		local function tag(style: string, label: string, side: number)
			local pill = Parts.Pill(card, style, label, { Name = label, H = 32, TextSize = 20, W = 108 })
			pill.AnchorPoint, pill.Position =
				Vector2.new(side, 0), UDim2.new(side, if side == 0 then 12 else -12, 0, 12)
			pill.ZIndex, pill.Label.ZIndex = top + 1, top + 2
		end
		if member.Leader then
			tag("Gold", "LEADER", 0)
		end
		if member.Ready then -- only READY is shown; an unready player has no tag
			tag("Green", "READY", 1)
		end
	end

	-- What playing together gives: an icon and a few words, the number in green.
	local GIVES = {
		{ HudSprites.Gem, "+15%", " GEMS" },
		{ SharedSprites.Moment.Duo, "2x", " BOARDS" },
		{ SharedSprites.Ability.Merge, "DUO", " MERGES" },
	}

	local feedback = require(script.Parent.Parent.Effects.GameFeedbackAudio)
	local searchOwner, paired, readyCount, sounding = {}, false, 0, false
	local function resetAudio()
		feedback.StopShow(searchOwner)
		paired, readyCount, sounding = false, 0, false
	end
	local function pageParty(snap)
		local party = snap.Party
		local members = CoopLogic.members(snap)
		local two = #members == 2
		if party.Searching and not two then
			if not sounding then
				sounding = feedback.PlayShow(searchOwner, "CoopSearch", 0)
			end
		elseif sounding then
			feedback.StopShow(searchOwner)
			sounding = false
		end
		if two and not paired then
			feedback.Play("CoopFound")
		end
		local count = 0
		for _, member in members do
			if member.Ready then
				count += 1
			end
		end
		if count > readyCount then
			feedback.Play(if count == 2 then "CoopReady_2" else "CoopReadyFirst")
		end
		paired, readyCount = two, count
		local colH = BH - TOP_H - FOOT_H - GAP
		if not two and party.Searching and not searchStart then
			searchStart = os.clock()
		elseif two or not party.Searching then
			searchStart = nil
		end

		-- Left: the two players
		local stage = make("Frame", {
			Name = "Stage",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, TOP_H),
			Size = UDim2.fromOffset(STAGE_W, colH),
			ZIndex = body.ZIndex + 1,
		}, body)
		waitLabel = nil
		for i = 1, 2 do
			seatCard(stage, i, members[i], party)
		end
		make("ImageLabel", {
			Name = "Duo",
			BackgroundTransparency = 1,
			Image = SharedSprites.Moment.Duo,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(STAGE_W / 2, CARD_H * 0.47),
			Size = UDim2.fromOffset(164, 164),
			ZIndex = stage.ZIndex + 8,
		}, stage)
		local chipW, chipH = (STAGE_W - 2 * GAP) / 3, colH - CARD_H - GAP
		for i, give in GIVES do
			local chip = Chrome.strip(stage, {
				Name = "Give" .. i,
				Position = UDim2.fromOffset((i - 1) * (chipW + GAP), CARD_H + GAP),
				Size = UDim2.fromOffset(chipW, chipH),
				ZIndex = stage.ZIndex + 1,
				Radius = 12,
			})
			make("ImageLabel", {
				Name = "Icon",
				BackgroundTransparency = 1,
				Image = give[1],
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(chipH - 14, chipH - 14),
				ZIndex = chip.ZIndex + 1,
			}, chip)
			text(chip, {
				Text = `<font color="{PipText.Green}">{give[2]}</font>{give[3]}`,
				Rich = give[2] .. give[3],
				Size = 25,
				Align = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(chipH + 4, 0),
				Dims = UDim2.new(1, -chipH - 8, 1, 0),
				W = chipW - chipH - 8,
			})
		end

		-- Right: the code as five tiles, a friend's code, the players here
		local side = make("Frame", {
			Name = "Side",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(STAGE_W + GAP, TOP_H),
			Size = UDim2.fromOffset(SIDE_W, colH),
			ZIndex = body.ZIndex + 1,
		}, body)
		local codeH, joinH = 128, 56
		local codeP = Chrome.panel(side, {
			Name = "Code",
			Size = UDim2.fromOffset(SIDE_W, codeH),
			ZIndex = side.ZIndex + 1,
			Radius = 14,
		})
		text(codeP, {
			Name = "Cap",
			Text = "YOUR PARTY CODE",
			Size = 22,
			Color = GREY,
			Position = UDim2.fromOffset(0, 8),
			W = SIDE_W,
		})
		local tileW, tileGap = 66, 9
		local letters = string.split(tostring(party.Code or ""), "")
		local x0 = (SIDE_W - #letters * tileW - (#letters - 1) * tileGap) / 2
		for i, letter in letters do
			local tile = make("Frame", {
				Name = "Tile" .. i,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(x0 + (i - 1) * (tileW + tileGap), 40),
				Size = UDim2.fromOffset(tileW, 74),
				ZIndex = codeP.ZIndex + 1,
			}, codeP)
			make("UICorner", { CornerRadius = UDim.new(0, 12) }, tile)
			RarityCell.apply(tile, GOLD, 12, i * 0.12, 3)
			text(tile, {
				Text = letter,
				AutoLocalize = false,
				Size = 52,
				Dims = UDim2.fromScale(1, 1),
				W = 200,
				Stroke = 3,
				Z = tile.ZIndex + 1,
			})
		end

		local joinRow = make("Frame", {
			Name = "Join",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, codeH + 10),
			Size = UDim2.fromOffset(SIDE_W, joinH),
			ZIndex = side.ZIndex + 1,
		}, side)
		local field = Chrome.field(joinRow, {
			Name = "Field",
			Size = UDim2.fromOffset(SIDE_W - 118, joinH),
			ZIndex = joinRow.ZIndex + 1,
		})
		local box = make("TextBox", {
			Name = "Box",
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			FontFace = FREDOKA,
			TextSize = 28,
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
		local jb = button(joinRow, "JOIN", "Green", 110, joinH, join) -- as tall as the code field
		jb.AnchorPoint, jb.Position = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5)

		local listY = codeH + joinH + 20
		local list = Chrome.panel(side, {
			Name = "FriendsPanel",
			Position = UDim2.fromOffset(0, listY),
			Size = UDim2.fromOffset(SIDE_W, colH - listY),
			ZIndex = side.ZIndex + 1,
			Radius = 14,
		})
		text(list, {
			Name = "Cap",
			Text = "PLAYERS HERE",
			Size = 22,
			Color = GREY,
			Position = UDim2.fromOffset(0, 8),
			W = SIDE_W - 20,
		})
		friendsBox = column(list, "Friends", UDim2.fromOffset(8, 40), UDim2.fromOffset(SIDE_W - 16, colH - listY - 48))
		askFriends()
		renderFriends()

		-- Footer: the one next step under the cards, the way out under the side column
		local foot = make("Frame", {
			Name = "Footer",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, TOP_H + colH + GAP),
			Size = UDim2.fromOffset(BW, FOOT_H),
			ZIndex = body.ZIndex + 1,
		}, body)
		local main
		if two then
			local ready = snap.CoopReady == true
			main = button(
				foot,
				if ready then "CANCEL READY" else "READY",
				if ready then "Grey" else "Green",
				STAGE_W,
				70,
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
			local searching = party.Searching == true
			main = button(
				foot,
				if searching then "CANCEL" else "FIND A PARTNER",
				if searching then "Grey" else "Purple",
				STAGE_W,
				70,
				function()
					act("Search", not searching)
				end
			)
		end
		main.AnchorPoint, main.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5)
		local leave = button(foot, "LEAVE PARTY", "Red", SIDE_W, 70, function()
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
		clear(body)
		friendsBox, codeBox = nil, nil
		if type(snap.Party) == "table" then
			pageParty(snap)
		else
			resetAudio()
			text(body, {
				Name = "Creating",
				Text = "Creating your party...",
				Size = 28,
				Color = GREY,
				W = BW,
				Position = UDim2.fromScale(0, 0.45),
			})
		end
	end

	function hide(leave: boolean?) -- leave: the player closed the popup, so the party is disbanded (not when a match starts)
		if not isOpen then
			return
		end
		resetAudio()
		isOpen = false
		if leave and NetClient.Last and NetClient.Last.Party then
			task.spawn(NetClient.Request, "PartyAction", "Leave", false)
		end
		shell:Close() -- releases the code field
		setLift(0)
	end

	shell:OnClose(function() -- the X
		hide(true)
	end)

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
	function self.Open(_)
		if isOpen then
			return
		end
		isOpen = true
		render()
		shell:Open()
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
		shell:Destroy()
	end
	return self
end

function CoopPopup:Destroy()
	self._destroy()
end

return CoopPopup
