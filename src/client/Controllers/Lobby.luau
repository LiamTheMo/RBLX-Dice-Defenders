-- Lobby: sprite HUD (LobbyHud) + one placeholder panel at a time, shown in Lobby / Ended only.
-- Reads NetClient.Last / LastMeta; no game logic here.
--
-- Placeholder art that needs generated art later (ART_PIPELINE): panel frames,
-- world / mode cards, die icons (colour squares now), rarity badges, results banner, toast frame.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local NetClient = require(script.Parent.NetClient)
local UiKit = require(script.Parent.UiKit)
local LobbyHud = require(script.Parent.LobbyHud)
local Chrome = require(script.Parent.Bag.Chrome)
local Bag = require(script.Parent.Bag.Bag)
local QuestLog = require(script.Parent.QuestLog.QuestLog)
local QuestLogic = require(script.Parent.QuestLog.QuestLogic)
local Play = require(script.Parent.Play.Play)
local InviteToast = require(script.Parent.Play.InviteToast)
local Roll = require(script.Parent.Roll.Roll)
local Daily = require(script.Parent.Daily.Daily)
local Shop = require(script.Parent.Shop.Shop)
local Settings = require(script.Parent.Settings.Settings)
local Codes = require(script.Parent.Codes.Codes)
local Results = require(script.Parent.Results.Results)
local TutorialView = require(script.Parent.TutorialView)
local RatingLogic = require(script.Parent.RatingLogic)
local BoardView = require(script.Parent.BoardView)
local PurchaseFlow = require(script.Parent.PurchaseFlow)
local LevelUpFx = require(script.Parent.LevelUpFx)
local RewardFx = require(script.Parent.RewardFx)
local UiSounds = require(script.Parent.UiSounds)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

local make, panel, label, button = UiKit.make, UiKit.panel, UiKit.label, UiKit.button
local WHITE = UiKit.WHITE
-- Panel / toast skin matching the HUD: dark-brown fill, copper outline, white text with a dark outline.
local BROWN = Color3.fromRGB(58, 30, 23)
local COPPER = Color3.fromRGB(224, 135, 90)
local ROW_BROWN = Color3.fromRGB(86, 46, 34)
local ROW_EDGE = Color3.fromRGB(128, 70, 46) -- dark copper row outline
local CREAM = Color3.fromRGB(242, 226, 205)
local TEXT_STROKE = Color3.fromRGB(9, 14, 24)

local ROW = 48 -- touch row / button height in px (>= 44)
local TOAST_NAMES = {
	Start = true,
	EquipDeck = true,
	TeamAction = true,
	ClaimQuest = true,
	CoopReady = true,
	PartyAction = true,
	QueueDuel = true,
	Surrender = true,
	LeaveDuel = true,
}
local TOASTS = {
	EmptyDeck = "Equip a die first, then save the team.",
	EmptyTeam = "That team slot is empty.",
	BadTeam = "Unknown team slot",
	WrongPhase = "Not available right now",
	BadDeck = "Equip five dice in your Bag to play.",
	PartnerDeck = "Both players need five equipped dice to play Co-op.",
	FinishStarterRolls = "Finish your starter rolls first.",
	NeedPartner = "Join the same server as your partner to play co-op.",
	UnknownDie = "Unknown die",
	NotOwned = "You don't own that die",
	UnknownQuest = "Unknown quest",
	NotComplete = "Quest not complete yet",
	AlreadyClaimed = "Already claimed",
	Overflow = "Can't claim that right now",
	NotLoaded = "Still loading",
	NotOwner = "This server is in use",
	Network = "Connection problem",
	BadCode = "That code is not valid or has expired.",
	PartyFull = "That party is full.",
	OwnCode = "That is your own code. Enter a friend's.",
	NotLeader = "Only the party leader can do that.",
	NotInServer = "That player is not in this server.",
	AlreadyInParty = "You are already in a party.",
	InviteExpired = "That invite has expired.",
	Cooldown = "Wait a moment before inviting again.",
	Unavailable = "Parties are unavailable right now.",
}
-- QueueDuel / Surrender / LeaveDuel refusals read from RatingLogic.duelCodeText (they differ from the Co-op wording above).
local DUEL_REMOTES = { QueueDuel = true, Surrender = true, LeaveDuel = true }

local Lobby = {}

local connections = {}
local gui, ui
local toastToken = 0
local openPanel = nil
local lobbyActive = false

-- Every menu window: HUD name -> ui key. Opening one closes the others.
local MENUS = {
	{ Name = "Bag", Key = "Bag" },
	{ Name = "Quests", Key = "QuestLog" },
	{ Name = "Play", Key = "Play" },
	{ Name = "Roll", Key = "Roll" },
	{ Name = "Shop", Key = "Shop" },
	{ Name = "Daily", Key = "Daily" },
	{ Name = "Settings", Key = "Settings" },
	{ Name = "Codes", Key = "Codes" },
}

local function closeMenus()
	for _, menu in MENUS do
		ui[menu.Key]:Close()
	end
end

local function anyMenuOpen(): boolean
	for _, menu in MENUS do
		if ui[menu.Key]:IsOpen() then
			return true
		end
	end
	return false
end

local function toast(text: string)
	toastToken += 1
	local token = toastToken
	ui.Toast.Text = text
	-- A menu open: sit over the coin row so the banner, X and tabs stay visible.
	if anyMenuOpen() then
		ui.ToastFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		-- Clamped: on phones the coin row is hidden and bottomTopReal is the screen height.
		local row = ui.LobbyHud.Currencies
		local y = if row.Visible
			then row.AbsolutePosition.Y + row.AbsoluteSize.Y / 2
			else math.min(ui.LobbyHud:GetBagInsets().bottomTopReal + 26, UiKit.screenSize(ui.Root).Y - 26)
		ui.ToastFrame.Position = UDim2.new(0.5, 0, 0, y)
	else
		ui.ToastFrame.AnchorPoint = Vector2.new(0.5, 0)
		ui.ToastFrame.Position = UDim2.new(0.5, 0, 0, 10)
	end
	ui.ToastFrame.Visible = true
	task.delay(2.5, function()
		if token == toastToken then
			ui.ToastFrame.Visible = false
		end
	end)
end

local function clear(body)
	for _, child in body:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function row(body, order: number, height: number?)
	local r = panel({
		Size = UDim2.new(1, -8, 0, height or ROW),
		LayoutOrder = order,
		BackgroundColor3 = ROW_BROWN,
	}, body)
	r:FindFirstChildOfClass("UIStroke").Color = ROW_EDGE
	return r
end

local function text(parent, str: string, size: UDim2, pos: UDim2?, maxSize: number, color: Color3?)
	return label({
		Text = str,
		Size = size,
		Position = pos or UDim2.new(),
		TextColor3 = color or WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent, maxSize)
end

local function skin(frame)
	frame.BackgroundColor3 = BROWN
	frame:FindFirstChildOfClass("UIStroke").Color = COPPER
	return frame
end

local function outline(lbl)
	make("UIStroke", { Color = TEXT_STROKE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, lbl)
end

local function showPanel(name: string?, tab: number?)
	for _, menu in MENUS do -- the menus are their own windows, not placeholder panels: opening one closes the rest
		if menu.Name == name then
			for _, other in MENUS do
				if other ~= menu then
					ui[other.Key]:Close()
				end
			end
			ui[menu.Key]:Toggle(tab)
			if ui.RenderTutorial then
				ui.RenderTutorial(anyMenuOpen())
			end
			return
		end
	end
	closeMenus()
	openPanel = name
	for key, p in ui.Panels do
		p.Frame.Visible = key == name
	end
	ui.Hud.Visible = name == nil
	if ui.RenderTutorial then
		ui.RenderTutorial(anyMenuOpen())
	end
end

-- A panel with a header (title + Close) and a scrolling body.
local function newPanel(name: string)
	local frame = skin(panel({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -24, 1, -24),
		Visible = false,
	}, ui.Root))
	make("UISizeConstraint", { MaxSize = Vector2.new(720, 600) }, frame)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, frame)
	outline(
		label({ Text = name, Size = UDim2.new(1, -110, 0, ROW), TextXAlignment = Enum.TextXAlignment.Left }, frame, 32)
	)
	local close = button(
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(100, ROW),
			Text = "Close",
		},
		frame,
		CREAM,
		function()
			showPanel(nil)
		end
	)
	close.Name = "Close"
	close.BackgroundColor3 = COPPER
	close.TextColor3 = WHITE
	make("UIStroke", { Color = TEXT_STROKE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, close)
	local body = make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, ROW + 8),
		Size = UDim2.new(1, 0, 1, -(ROW + 8)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = COPPER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, frame)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, body)
	ui.Panels[name] = { Frame = frame, Body = body }
	return body
end

local function renderProfile(snap)
	local body = ui.Panels.Profile.Body
	clear(body)
	snap = snap or {}
	local meta = NetClient.LastMeta or {}
	local lines = {
		"Gold: " .. tostring(snap.Gold or 0),
		"XP: " .. tostring(meta.Xp or 0),
		"Best wave: " .. tostring(snap.BestWave or 0),
		"Runs played: " .. tostring(snap.RunsPlayed or 0),
		"Trial cleared: " .. (snap.TrialCleared and "Yes" or "No"),
	}
	for i, line in lines do
		text(row(body, i), line, UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), 26)
	end
end

-- The HUD piece reward icons fly into (RewardFx / PurchaseFlow).
local function fxTarget(kind: string): GuiObject?
	local hud = ui and ui.LobbyHud
	if not hud then
		return nil
	elseif kind == "Coin" then
		return hud.GoldLabel.Parent
	elseif kind == "Gem" then
		return hud.GemLabel.Parent
	elseif kind == "Xp" then
		return hud.XpBar
	end
	return hud.Buttons.Bag
end

local function renderState(snap)
	local phase = snap.Phase
	local active = phase == "Lobby" or phase == "Ended"
	ui.Root.Visible = active
	ui.LobbyHud:SetHold(phase ~= "Lobby") -- in a match or on the results screen the numbers wait for the reward icons
	if not active then
		if lobbyActive then
			showPanel(nil) -- closes every menu; only on the transition, not every State tick
		end
		lobbyActive = false
		ui.Results:Render(snap)
		return
	end
	lobbyActive = true
	renderProfile(snap)
	ui.LobbyHud:SetGold(snap.Gold)
	ui.Results:Render(snap)
end

local function renderMeta()
	local meta = NetClient.LastMeta
	local levels = {}
	for _, d in meta and meta.Dice or {} do -- the die's class level, the one the Bag cards show ("Lv. 3")
		if type(d) == "table" and type(d.Id) == "string" and type(d.Level) == "number" then
			levels[d.Id] = d.Level
		end
	end
	ui.LobbyHud:SetDeck(meta and meta.Deck, levels)
	if meta then
		local gems = meta.Gems + (if meta.Tutorial and meta.Tutorial.Stage == "Roll" then meta.Tutorial.Gems else 0)
		ui.LobbyHud:SetGems(gems)
		ui.LobbyHud:SetTraitCrystals(meta.TraitCrystals or 0)
		ui.LobbyHud:SetGemBonus(meta.GemBonus)
		local unbought = true
		for _, p in meta.Purchases or {} do
			if p.Id == "Starter" and p.Count > 0 then
				unbought = false
			end
		end
		ui.LobbyHud:SetStarterOffer(unbought and meta.Tutorial == nil) -- not during the guide: it has its own pace
		ui.LobbyHud:SetXp(meta.Level, meta.XpInto, meta.XpNeed)
		ui.LobbyHud:SetRating(meta.Rating)
		ui.LobbyHud:SetQuestBadge(QuestLogic.claimableCount(meta.Quests))
	end
	renderProfile(NetClient.Last)
	if NetClient.Last then
		ui.Results:Render(NetClient.Last) -- the level bar reads Meta, which can land after the Ended snapshot
	end
end

local tutorialCache = {}
local bagPicked, bagHooked = false, setmetatable({}, { __mode = "k" }) -- the Bag tour: a highlighted die was tapped; the cards whose tap is watched
local bagBestTapped, bagEquipTapped, bagTourDie = false, false, nil :: (string | boolean)? -- the equip tour: the best die was selected, then EQUIP was pressed
local RARITY_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 }
-- The rarest owned die that is not equipped yet (nil when the whole collection is on the deck already).
local function bestSpare(): string?
	local meta = NetClient.LastMeta
	if not (meta and meta.Deck and meta.Dice) then
		return nil
	end
	local best, rank = nil, 0
	for _, die in meta.Dice do
		local info = Display.Dice[die.Id]
		local r = info and RARITY_RANK[info.Rarity] or 0
		if r > rank and not table.find(meta.Deck, die.Id) then
			best, rank = die.Id, r
		end
	end
	return best
end
-- The real button a tutorial step spotlights (nil when it is not built or must stay unblocked).
local function tutorialTarget(name: string): any
	local cached = tutorialCache[name]
	if cached and cached:IsDescendantOf(game) then
		return cached
	end
	tutorialCache[name] = nil
	local found
	if name == "SummonButton" then
		local hud = Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
		found = hud and hud:FindFirstChild("Summon", true)
	elseif name == "Hearts" then -- the lives row of the match Hud
		local hud = Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
		found = hud and hud:FindFirstChild("Hearts", true)
	elseif name == "MergePair" then
		local deck = NetClient.LastMeta and NetClient.LastMeta.Deck
		local a, b = BoardView.MergePair(deck and deck[1]) -- the guided run's first two summons are the deck's first die
		if not a then
			a, b = BoardView.MergePair(nil)
		end
		local pa, sa = BoardView.DieRect(a or 0)
		local pb, sb = BoardView.DieRect(b or 0)
		if not (pa and sa and pb and sb) then
			return nil
		end
		BoardView.HighlightPair(a, b) -- the dice get an outline; Rects only place the instruction card
		return { Models = true, Rects = { { Position = pa, Size = sa }, { Position = pb, Size = sb } } }
	elseif name == "RollReveal" then
		return ui.Roll.Shell.Bag:FindFirstChild("RollReveal")
	elseif name == "BagRow" or name == "BagStats" or name == "BagBest" or name == "BagEquip" or name == "BagSwap" then
		-- the Bag tour: pick the rarest spare die (BagBest), EQUIP it (BagEquip), tap an equipped die to swap it out (BagSwap),
		-- read the stats (BagStats); with nothing spare the old tour applies (BagRow: tap one of the equipped dice)
		if not ui.Bag:IsOpen() then
			return nil
		end
		local bagGui = ui.Bag._shell.Bag
		local function shown(d: Instance): boolean -- other tabs keep their cards built but hidden: only the open tab counts
			local p: Instance? = d
			while p and p ~= bagGui do
				if p:IsA("GuiObject") and not p.Visible then
					return false
				end
				p = p.Parent
			end
			return true
		end
		local meta = NetClient.LastMeta
		local inBagStage = meta ~= nil and meta.Tutorial ~= nil and meta.Tutorial.Stage == "Bag"
		if bagTourDie == nil and inBagStage then
			bagTourDie = bestSpare() or false -- fixed for the whole tour: the swapped-out die becomes a spare too
		end
		local best = bagTourDie or nil
		if best and meta and meta.Deck and table.find(meta.Deck, best) then
			bagPicked = true -- the swap went through: now the stats
		end
		if name == "BagStats" then
			return if bagPicked then bagGui:FindFirstChild("DetailBody", true) else nil
		end
		if name == "BagBest" or name == "BagEquip" then
			if best == nil or bagPicked or (name == "BagBest") == bagBestTapped then
				return nil
			end
			if name == "BagBest" then
				local cam = workspace.CurrentCamera
				local sixth
				if cam and cam.ViewportSize.Y < UiKit.PHONE_H then
					-- phones: the grid is three wide and the equipped five lead it, so the 6th slot is the rarest spare (no scrolling)
					local cards = {}
					for _, d in bagGui:GetDescendants() do
						if string.sub(d.Name, 1, 5) == "Card_" and d:IsA("GuiObject") and d.AbsoluteSize.X > 0 and shown(d) then
							table.insert(cards, d)
						end
					end
					table.sort(cards, function(a, b)
						local pa, pb = a.AbsolutePosition, b.AbsolutePosition
						if math.abs(pa.Y - pb.Y) > 4 then
							return pa.Y < pb.Y
						end
						return pa.X < pb.X
					end)
					sixth = cards[6]
					if sixth then
						bagTourDie = string.sub(sixth.Name, 6)
						best = bagTourDie
					end
				end
				for _, d in bagGui:GetDescendants() do
					if d.Name == "Card_" .. best and d:IsA("GuiObject") and d.AbsoluteSize.X > 0 and shown(d) then
						if not bagHooked[d] then
							bagHooked[d] = true
							local card: any = d
							card.Activated:Connect(function()
								bagBestTapped, bagEquipTapped = true, false
								ui.RenderTutorial(anyMenuOpen())
							end)
						end
						return d
					end
				end
				return nil
			end
			if bagEquipTapped then
				return nil
			end
			for _, d in bagGui:GetDescendants() do
				local text = if d:IsA("ImageButton") then d:FindFirstChild("Label") else nil
				if text and text:IsA("TextLabel") and text.Text == "EQUIP" and d.AbsoluteSize.X > 0 and shown(d) then
					if not bagHooked[d] then
						bagHooked[d] = true
						local btn: any = d
						btn.Activated:Connect(function()
							bagEquipTapped = true
							ui.RenderTutorial(anyMenuOpen())
						end)
					end
					return d
				end
			end
			return nil
		end
		if name == "BagSwap" and not (best and bagBestTapped and bagEquipTapped) then
			return nil
		end
		if name == "BagRow" and best ~= nil and inBagStage then
			return nil -- the equip tour above handles this stage
		end
		local first
		for _, d in bagGui:GetDescendants() do
			if string.sub(d.Name, 1, 5) == "Card_" and d:IsA("GuiObject") and d.AbsoluteSize.X > 0 and shown(d) then
				local a, b = d.AbsolutePosition, first and first.AbsolutePosition
				if not first or a.Y < b.Y - 4 or (math.abs(a.Y - b.Y) <= 4 and a.X < b.X) then
					first = d
				end
			end
		end
		if not first then
			return nil
		end
		local lo, hi = first.AbsolutePosition, first.AbsolutePosition + first.AbsoluteSize
		for _, d in bagGui:GetDescendants() do -- the rest of the first row (up to the five equipped dice)
			if
				string.sub(d.Name, 1, 5) == "Card_"
				and d:IsA("GuiObject")
				and shown(d)
				and math.abs(d.AbsolutePosition.Y - lo.Y) <= 4
			then
				hi = hi:Max(d.AbsolutePosition + d.AbsoluteSize)
				if name == "BagRow" and not bagHooked[d] then -- tapping any highlighted die passes the step
					bagHooked[d] = true
					local card: any = d
					card.Activated:Connect(function()
						bagPicked = true
						ui.RenderTutorial(anyMenuOpen())
					end)
				end
			end
		end
		return { Position = lo, Size = hi - lo, Abs = true } -- Abs positions share the screen space the tutorial layer measures in
	elseif name == "UpgradeBtn" then -- the UPGRADE button of the Bag's detail panel
		if not ui.Bag:IsOpen() then
			return nil
		end
		for _, d in ui.Bag._shell.Bag:GetDescendants() do
			local text = if d:IsA("ImageButton") then d:FindFirstChild("Label") else nil
			if text and text:IsA("TextLabel") and text.Text == "UPGRADE" and d.AbsoluteSize.X > 0 then
				found = d
				break
			end
		end
	elseif name == "ResultsContinue" then
		if not ui.Results:IsOpen() then
			return nil
		end
		local hit = ui.Results._view._hit
		local frame = ui.Results._view.Window:FindFirstChild("rewards")
		frame = frame and frame:FindFirstChild("Frame") -- the RUN REWARDS panel: spotlight it together with CONTINUE
		if not frame then
			return hit
		end
		local lo = hit.AbsolutePosition:Min(frame.AbsolutePosition)
		local hi = (hit.AbsolutePosition + hit.AbsoluteSize):Max(frame.AbsolutePosition + frame.AbsoluteSize)
		return { Position = lo, Size = hi - lo, Abs = true, ArrowTo = hit } -- the ring frames the rewards and CONTINUE, the arrow points at CONTINUE
	elseif ui.Results:IsOpen() or ui.Roll.Shell.Bag:FindFirstChild("RollReveal") then
		return nil -- never dim a summary or the roll reveal
	elseif name == "RollTile" or name == "PlayTile" then
		found = ui.LobbyHud.Buttons[string.sub(name, 1, 4)]
	elseif name == "QuestsTile" then
		found = ui.LobbyHud.Quests
	elseif name == "BagTile" then
		found = ui.LobbyHud.Buttons.Bag
	elseif name == "QuestClaim" then -- the CLAIM in the open Quests menu's detail panel (First Steps is the row it starts on)
		local steps = ui.QuestLog._shell.Bag:FindFirstChild("Row_S1", true)
		local detail = steps and ui.QuestLog._shell.Bag:FindFirstChild("Detail", true) -- the whole details panel (objective, rewards, CLAIM)
		if not (detail and detail:IsA("GuiObject")) then
			return nil
		end
		for _, d in detail:GetDescendants() do -- the ring frames the panel, the arrow points at CLAIM
			if d.Name == "Claim" and d:IsA("GuiObject") and d.AbsoluteSize.X > 0 then -- the green CLAIM visual (Detail.luau)
				local cam = workspace.CurrentCamera
				if cam and cam.ViewportSize.Y < UiKit.PHONE_H then
					return d -- phones: the panel is mostly the screen, so only CLAIM is spotlit
				end
				return { Position = detail.AbsolutePosition, Size = detail.AbsoluteSize, Abs = true, ArrowTo = d }
			end
		end
		found = detail
	elseif name == "RollMax" or name == "Roll1" then
		found = ui.Roll.Shell.Bag:FindFirstChild(name, true)
	else
		local bag = ui.Play.Shell.Bag
		for _, d in bag:GetDescendants() do -- SoloButton: the "Start" buttons are SOLO, CO-OP and the Duel queue
			local tag = d.Name == "Start" and d:FindFirstChild("Label")
			if tag and tag.Text == "SOLO" then
				found = d
				break
			end
		end
	end
	tutorialCache[name] = found
	return found
end

local function build()
	gui = make("ScreenGui", {
		Name = "Lobby",
		ResetOnSpawn = false,
		DisplayOrder = 6,
		-- Draws under Roblox's top bar too (only a notch / home bar is kept clear); the LobbyHud profile block sits right below
		-- the menu / chat buttons, and every dim covers the whole screen.
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		IgnoreGuiInset = true,
	})
	ui = { Panels = {} }
	ui.Root =
		make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, gui)
	ui.LobbyHud = LobbyHud.build(ui.Root, { open = showPanel, toast = toast })
	-- Dragging a hotbar die onto another slot swaps them (the server stays the authority; a refusal puts the hotbar back).
	ui.LobbyHud:OnSwap(function(from: number, to: number)
		local meta = NetClient.LastMeta
		local deck = meta and meta.Deck
		if not deck or not deck[from] or not deck[to] then
			return
		end
		local ids = table.clone(deck)
		ids[from], ids[to] = ids[to], ids[from]
		ui.LobbyHud:SetDeck(ids)
		task.spawn(function()
			local ok = NetClient.Request("EquipDeck", ids)
			if not ok then
				renderMeta()
			end
		end)
	end)
	ui.Hud = ui.LobbyHud.Hud
	RewardFx.Sink = ui.LobbyHud -- gold / gems / XP numbers scroll as the reward icons land
	LevelUpFx.Cue = function()
		UiSounds.RewardCue("Collect", "Xp")
	end
	-- Sibling of Hud (so Hud.Visible never hides it); Toast lives on the gui and stays above.
	ui.Bag = Bag.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.QuestLog = QuestLog.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Play = Play.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Roll = Roll.new(ui.Root, {
		hud = ui.LobbyHud,
		toast = toast,
		fly = function(groups)
			for _, g in groups do
				g.Target = fxTarget("Bag")
			end
			RewardFx.Fly({ Groups = groups, OnCue = UiSounds.RewardCue })
		end,
	})
	ui.Shop = Shop.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Daily = Daily.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Settings = Settings.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Codes = Codes.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Invites = InviteToast.new(gui, {
		toast = toast,
		openCoop = function()
			if not ui.Play:IsOpen() then
				showPanel("Play") -- closes the other menus
			end
			ui.Play:OpenCoop()
		end,
	})
	ui.RenderTutorial, ui.TutorialGui = TutorialView.new(tutorialTarget, toast, function(groups, origin)
		for _, g in groups do
			g.Target = fxTarget(g.Kind)
		end
		RewardFx.Fly({ Groups = groups, Origin = origin, OnCue = UiSounds.RewardCue })
	end, function(on: boolean)
		ui.LobbyHud:SetHold(on)
	end)

	newPanel("Profile")

	-- Unified results window (Summary / Victory / Defeat); CONTINUE dismisses locally, or runs LeaveDuel in a duel server.
	ui.Results = Results.new(ui.Root, {
		fly = function(groups, origin)
			for _, g in groups do
				g.Target = fxTarget(if g.Kind == "Die" then "Bag" else g.Kind)
			end
			RewardFx.Fly({ Groups = groups, Origin = origin, OnCue = UiSounds.RewardCue })
		end,
	})
	table.insert(
		connections,
		PurchaseFlow.start({
			closeMenus = closeMenus,
			hideUi = function(hidden: boolean)
				ui.LobbyHud.Hud.Visible = not hidden
			end,
			target = fxTarget,
		})
	)

	-- Top-centre: the bottom of the screen holds the HUD's deck bar.
	ui.ToastFrame = Chrome.panel(gui, {
		Name = "ToastFrame",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.new(0.5, 0, 0, 44),
		Visible = false,
		ZIndex = 400, -- above the Results window (Z 300+) and the bag banner
		Radius = 22,
		Rim = 2,
	})
	make("UISizeConstraint", { MinSize = Vector2.new(220, 44), MaxSize = Vector2.new(460, 48) }, ui.ToastFrame)
	ui.Toast = label({ Size = UDim2.fromScale(1, 1), ZIndex = 401 }, ui.ToastFrame, 22)
	outline(ui.Toast)
end

-- Walk-up triggers: the Roll station's radius opens Roll, stepping into the castle arch (PlayPortal) opens Play.
-- A trigger re-arms only after the player leaves it (menus never pop open again while standing still).
local ROLL_RADIUS, ROLL_LEAVE = 20, 26 -- studs around the RollingStation (XZ)
local PORTAL_BOX = Vector3.new(10, 16, 5) -- half extents in the arch face's space: width, height, depth
local zoneArmed = { Roll = true, Play = true }
local function watchZones()
	local lobby = workspace:FindFirstChild("Lobby_v3")
	local pois = lobby and lobby:FindFirstChild("Pois")
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not (pois and root and ui and ui.Roll) then
		return
	end
	local phase = NetClient.Last and NetClient.Last.Phase
	local free = (phase == "Lobby" or phase == "Ended") and not anyMenuOpen() and not ui.Results:IsOpen()
	local station = pois:FindFirstChild("RollingStation")
	if station and station:IsA("Model") then
		local d = root.Position - station:GetPivot().Position
		local dist = Vector3.new(d.X, 0, d.Z).Magnitude
		if dist > ROLL_LEAVE then
			zoneArmed.Roll = true
		elseif dist <= ROLL_RADIUS and zoneArmed.Roll and free then
			zoneArmed.Roll = false
			showPanel("Roll")
			return
		end
	end
	local face = pois:FindFirstChild("PlayPortal_PortalBack", true)
	if face and face:IsA("BasePart") then
		local l = face.CFrame:PointToObjectSpace(root.Position)
		local inside = math.abs(l.X) <= PORTAL_BOX.X and math.abs(l.Y) <= PORTAL_BOX.Y and math.abs(l.Z) <= PORTAL_BOX.Z
		if not inside then
			zoneArmed.Play = true
		elseif zoneArmed.Play and free then
			zoneArmed.Play = false
			showPanel("Play")
		end
	end
end

function Lobby.Start()
	build()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	showPanel(openPanel)

	table.insert(connections, NetClient.State:Connect(renderState))
	table.insert(connections, NetClient.Meta:Connect(renderMeta))
	local function renderTutorial()
		ui.RenderTutorial(anyMenuOpen())
	end
	table.insert(connections, NetClient.State:Connect(renderTutorial))
	table.insert(connections, NetClient.Meta:Connect(renderTutorial))
	for _, menu in MENUS do
		local shell = ui[menu.Key].Shell
		if shell and shell.Bag then
			table.insert(connections, shell.Bag:GetPropertyChangedSignal("Visible"):Connect(renderTutorial))
		end
	end
	table.insert(connections, NetClient.Notice:Connect(toast))
	table.insert(connections, RunService.Heartbeat:Connect(watchZones))
	table.insert(
		connections,
		NetClient.Rejected:Connect(function(name, code)
			if TOAST_NAMES[name] and code ~= "Throttled" then -- Throttled: the HUD toasts "Too fast, try again"
				toast((DUEL_REMOTES[name] and RatingLogic.duelCodeText(code)) or TOASTS[code] or tostring(code))
			end
		end)
	)

	renderMeta()
	renderState(NetClient.Last or { Phase = "Loading" })
	renderTutorial()
end

function Lobby.Destroy()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(tutorialCache)
	if ui and ui.TutorialGui then
		ui.TutorialGui:Destroy()
	end
	if ui and ui.Bag then
		ui.Bag:Destroy()
	end
	if ui and ui.QuestLog then
		ui.QuestLog:Destroy()
	end
	if ui and ui.Play then
		ui.Play:Destroy()
	end
	if ui and ui.Roll then
		ui.Roll:Destroy()
	end
	if ui and ui.Shop then
		ui.Shop:Destroy()
	end
	if ui and ui.Daily then
		ui.Daily:Destroy()
	end
	if ui and ui.Settings then
		ui.Settings:Destroy()
	end
	if ui and ui.Codes then
		ui.Codes:Destroy()
	end
	if ui and ui.Invites then
		ui.Invites:Destroy()
	end
	if ui and ui.Results then
		ui.Results:Destroy()
	end
	if gui then
		gui:Destroy()
	end
end

return Lobby
