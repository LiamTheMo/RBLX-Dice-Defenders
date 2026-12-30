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
local Pass = require(script.Parent.Pass.Pass)
local Play = require(script.Parent.Play.Play)
local InviteToast = require(script.Parent.Play.InviteToast)
local Roll = require(script.Parent.Roll.Roll)
local Areas = require(script.Parent.Areas.Areas)
local Daily = require(script.Parent.Daily.Daily)
local DailyLogic = require(script.Parent.Daily.DailyLogic)
local Shop = require(script.Parent.Shop.Shop)
local Settings = require(script.Parent.Settings.Settings)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Codes = require(script.Parent.Codes.Codes)
local BoardRewards = require(script.Parent.BoardRewards.BoardRewards)
local Market = require(script.Parent.Market.Market)
local Community = require(script.Parent.Community.Community)
local Evolve = require(script.Parent.Evolve.Evolve)
local EvolverDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EvolverDefs"))
local Refund = require(script.Parent.Refund.Refund)
local StarterOffer = require(script.Parent.StarterOffer.StarterOffer)
local StarterOfferLogic = require(script.Parent.StarterOffer.StarterOfferLogic)
local UpdateLog = require(script.Parent.UpdateLog.UpdateLog)
local Trait = require(script.Parent.Trait.Trait)
local PlayerCard = require(script.Parent.Profile.PlayerCard)
local TradeMenu = require(script.Parent.Trade.Trade)
local Profile = require(script.Parent.Profile.Profile)
local Guide = require(script.Parent.Guide.Guide)
local Index = require(script.Parent.Index.Index)
local Walkthrough = require(script.Parent.Guide.Walkthrough)
local Results = require(script.Parent.Results.Results)
local Coach = require(script.Parent.Coach)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local RollCutscene = require(script.Parent.Roll.Cutscene.RollCutscene)
local RatingLogic = require(script.Parent.RatingLogic)
local PurchaseFlow = require(script.Parent.PurchaseFlow)
local LevelUpFx = require(script.Parent.LevelUpFx)
local UnlockDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UnlockDefs"))
local RewardFx = require(script.Parent.RewardFx)
local UiSounds = require(script.Parent.UiSounds)

local make, label = UiKit.make, UiKit.label
-- Panel / toast skin matching the HUD: dark-brown fill, copper outline, white text with a dark outline.
local TEXT_STROKE = Color3.fromRGB(9, 14, 24)

local TOAST_NAMES = {
	Start = true,
	SetChallenge = true,
	StartChallenge = true,
	StartRaid = true,
	StartRanger = true,
	EquipDeck = true,
	TeamAction = true,
	ClaimQuest = true,
	ClaimQuests = true,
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
	AlreadyDone = "You already finished that challenge.",
	ChallengeOver = "That challenge is over. The party leader must pick another one.",
	ServerBusy = "This server is full. Try again in a moment.",
	WorldLocked = "Clear every stage of the world before it to unlock this one.",
	StageLocked = "Clear the earlier stages first. Infinite mode unlocks after every stage.",
	BadDeck = "Equip five dice in your Bag to play.",
	PartnerDeck = "Both players need five equipped dice to play Co-op.",
	FinishStarterRolls = "Finish your starter rolls first.",
	CoopLocked = "Finish your first run to unlock Co-op.",
	NeedPartner = "Join the same server as your partner to play co-op.",
	PartnerNotReady = "Your partner must press READY first.",
	PartnerLocked = "Your partner has not cleared the earlier stages yet.",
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
	InvitesOff = "That player is not taking invites from you.",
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
	{ Name = "Pass", Key = "Pass" }, -- the Odyssey Pass
	{ Name = "Areas", Key = "Areas" },
	{ Name = "Index", Key = "Index" },
	{ Name = "Settings", Key = "Settings" },
	{ Name = "Codes", Key = "Codes" },
	{ Name = "Profile", Key = "Profile" },
	{ Name = "PlayerCard", Key = "PlayerCard" }, -- another player's profile (PlayerClick)
	{ Name = "Trade", Key = "Trade" }, -- from the player list, a player card, or an accepted request
	{ Name = "Guide", Key = "Guide" },
	{ Name = "Trait", Key = "Trait" }, -- opened at the Trait altar (TraitNpc)
	{ Name = "Community", Key = "Community" }, -- the Rewards NPC: group / like gift (opened like Trait)
	{ Name = "Evolve", Key = "Evolve" }, -- the Evolver NPC: evolve Legendary+ dice (opened like Trait)
	{ Name = "Refund", Key = "Refund" }, -- the revamp refund claim popup (auto-opens on join while Meta.Refund is pending)
	{ Name = "StarterOffer", Key = "StarterOffer" }, -- once, when Guidebook chapter I is finished
	{ Name = "BoardRewards", Key = "BoardRewards" }, -- the Leaderboard NPC: last season's Top Waves reward
	{ Name = "GoldMarket", Key = "GoldMarket" }, -- the market's pink stall
	{ Name = "RaidMarket", Key = "RaidMarket" }, -- the Hex Emperor by the raid portal: Raid Tokens
	{ Name = "UrukMarket", Key = "UrukMarket" }, -- King Gilga on the Odyssey island: Lapis
	{ Name = "UrukRoll", Key = "UrukRoll" }, -- Ashtara on the Odyssey island: the event's dice
	{ Name = "UpdateLog", Key = "UpdateLog" }, -- the top bar's Update button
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
	return PurchaseFlow.IsBusy() -- a reward show covers the screen like a menu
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
		local hud = if lobbyActive then nil else Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
		local top = hud and hud:FindFirstChild("Top", true) -- in a run: under the wave bar, not behind it
		local y = if top then top.AbsolutePosition.Y + top.AbsoluteSize.Y - gui.AbsolutePosition.Y else 0
		ui.ToastFrame.AnchorPoint = Vector2.new(0.5, 0)
		ui.ToastFrame.Position = UDim2.new(0.5, 0, 0, y + 10)
	end
	ui.ToastFrame.Visible = true
	task.delay(2.5, function()
		if token == toastToken then
			ui.ToastFrame.Visible = false
		end
	end)
end

local function outline(lbl)
	make("UIStroke", { Color = TEXT_STROKE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, lbl)
end

local newcomer = false -- joined without a finished run: the Daily menu and the Guidebook tour wait until after the first one
local playShown = false -- the "start a game" walkthrough of a newcomer has started this session
local guideSeen = false -- the Guide menu has been opened this session
local firstDonePointed = false -- the Guide arrow has pointed back once after the first step was finished
local startingNext = false -- a run is being started from the lobby: nothing else opens while the requests are out
local playNext -- (stage, won die id?) -> (): below
local function showPanel(name: string?, tab: (number | string)?)
	local snap = NetClient.Last
	if name == "Play" and tab == nil and snap and snap.RunsPlayed == 0 and not ui.Play:IsOpen() then
		if not startingNext then -- PLAY before the first run is that run: Stage 1 is all a new player can choose
			closeMenus()
			playNext({ World = 1, Stage = 1 })
		end
		return
	end
	if name == "Guide" and ui.LobbyHud then
		guideSeen = true
		local m = NetClient.LastMeta
		local first = m and QuestLogic.guideRows(m.Quests)[1]
		if first and QuestLogic.claimState(first) == "Claim" then
			firstDonePointed = true -- opened while the first step waits to be claimed: that was the last pointing
		end
		ui.LobbyHud:SetGuideArrow(false)
	end
	for _, menu in MENUS do -- the menus are their own windows, not placeholder panels: opening one closes the rest
		if menu.Name == name then
			for _, other in MENUS do
				if other ~= menu then
					ui[other.Key]:Close()
				end
			end
			ui[menu.Key]:Toggle(tab)
			return
		end
	end
	closeMenus()
	openPanel = name
	for key, p in ui.Panels do
		p.Frame.Visible = key == name
	end
	ui.Hud.Visible = name == nil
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
	elseif kind == "Crystal" then
		return hud.CrystalLabel.Parent
	elseif kind == "RaidToken" then
		return hud.TokenLabel.Parent
	elseif kind == "Lapis" then
		return hud.LapisLabel.Parent
	elseif kind == "Xp" then
		return hud.XpBar
	elseif kind == "Pass" then -- its shop card says OWNED
		return hud.Buttons.Shop
	end
	return hud.Buttons.Bag
end

-- Numbers wait for the reward icons only in a match or while the results window is up; after CONTINUE the phase stays "Ended",
-- so the hold must follow the window, or a gift given there never shows.
local holdOn = nil
local function syncHold()
	local phase = NetClient.Last and NetClient.Last.Phase
	local hold = phase ~= nil and phase ~= "Lobby" and (phase ~= "Ended" or ui.Results:IsOpen())
		or PurchaseFlow.IsBusy()
	if hold ~= holdOn then
		holdOn = hold
		ui.LobbyHud:SetHold(hold)
	end
end

local refundShown = false -- the refund claim popup auto-opens once per join, in the lobby, while Meta.Refund is pending
local function maybeShowRefund()
	local meta = NetClient.LastMeta
	if meta and meta.Refund ~= nil and not refundShown and lobbyActive and ui.Refund then
		refundShown = true
		showPanel("Refund")
	end
end

local chapterDone: boolean? = nil -- Guidebook chapter I fully claimed (nil until the first Meta)
local chapterJustDone = false -- it became true during this join: the Starter offer follows
local function maybeShowStarter()
	local meta = NetClient.LastMeta
	if not (meta and type(meta.Settings) == "table" and ui.StarterOffer) or (ui.Guide and ui.Guide:IsOpen()) then
		return -- not while the Guidebook is open: it would close under the player right after their last claim
	end
	local bought = false
	for _, p in meta.Purchases or {} do
		bought = bought or (p.Id == StarterOfferLogic.OFFER_ID and p.Count > 0)
	end
	if StarterOfferLogic.shouldShow(chapterJustDone, SettingsLogic.get("starterOfferSeen"), bought) then
		SettingsLogic.set("starterOfferSeen", 1) -- saved with the settings: never shown again
		showPanel("StarterOffer")
	end
end

-- A level not celebrated yet (Meta.LevelSeen; Rules/Unlocks). Its show plays in the lobby, once the screen is clear: the claim goes
-- out as the show starts, so a player who leaves first sees it next time.
local celebrated: { [number]: boolean } = {} -- tried this session: a refused claim is not shown again and again
local clearSince = 0 -- since when nothing covers the lobby: the last show's icons get time to land
local function dueLevel(): (number?, any)
	local meta, snap = NetClient.LastMeta, NetClient.Last
	if meta == nil or snap == nil or snap.InDuelServer then
		return nil, nil
	end
	local due = UnlockDefs.Celebrate(meta, snap.RunsPlayed or 0)
	return if due.Level and not celebrated[meta.Level] then meta.Level else nil, due
end
local function inMatch(): boolean
	local phase = NetClient.Last and NetClient.Last.Phase
	return phase ~= "Lobby" and phase ~= "Ended"
end
local function celebrate()
	local level, due = dueLevel()
	local meta = NetClient.LastMeta
	if level == nil then
		return
	end
	celebrated[level] = true
	if due.Level == "Line" then
		clearSince = os.clock() + 1.7 -- the line is read before anything else comes
		task.spawn(function()
			if NetClient.Request("ClaimQuest", "LEVELUP") then
				UiSounds.LevelUp()
				toast(if due.Title then `LEVEL {level}! New title: {due.Title}` else `LEVEL {level}!`)
			end
		end)
		return
	end
	task.spawn(PurchaseFlow.Show, {}, {
		play = function(done)
			if inMatch() then
				celebrated[level] = nil -- not lost: it plays after the match
			elseif NetClient.Request("ClaimQuest", "LEVELUP") then
				closeMenus()
				LevelUpFx.Show(meta.LevelSeen, level, {
					reduced = SettingsLogic.get("reducedMotion") == true,
					locked = meta.Locked,
					stop = inMatch,
					onDone = done,
				})
				return
			end
			done()
		end,
	})
end

-- CONTINUE after a run: a new player (Guidebook chapter I) is led to a waiting Guidebook reward; a step still in
-- progress is not forced on them. Once per step and join, and the walkthrough's X ends it.
local ledTo: { [string]: boolean } = {}
local function leadOn()
	task.delay(1.5, function() -- the reward icons fly into the HUD first, then a level-up is celebrated
		while lobbyActive and (PurchaseFlow.IsBusy() or dueLevel()) do
			task.wait(0.5)
		end
		local meta = NetClient.LastMeta
		local step = QuestLogic.guideReward(meta and meta.Quests)
		if not (ui and step) or ledTo[step] or not lobbyActive then
			return
		end
		if anyMenuOpen() or ui.Results:IsOpen() or ui.Walkthrough:IsRunning() then
			return
		end
		ledTo[step] = true
		showPanel("Guide")
		ui.Walkthrough:Start(if step == "G3" then "Tour" else "Reward")
	end)
end

-- NEXT STAGE on the results window: a new player's free Epic goes into the deck, then the stage they just opened starts. A level-up,
-- an unlock and the Guidebook's lead-on wait until the player is back in the lobby (30 s of shows stood here, and a third of the
-- players never saw their second run).
function playNext(next: { World: number, Stage: number, Deck: { string }? }, won: string?)
	startingNext = true
	task.spawn(function()
		local deck = next.Deck or (won and Coach.deckWith(NetClient.LastMeta and NetClient.LastMeta.Deck, won))
		local equipped = deck and NetClient.Request("EquipDeck", deck)
		local ok = NetClient.Request("SetWorld", next.World, next.Stage) and NetClient.Request("Start")
		startingNext = false
		if equipped then
			task.wait(if ok then 0.5 else 0) -- until the run's HUD stands: the line goes under its wave bar
			toast(if won then "Your new Epic die is equipped!" else "Your stronger dice are equipped!")
		end
		if ok then
			return
		elseif NetClient.Last and NetClient.Last.RunsPlayed == 0 then
			ui.Play:Open() -- the first run could not start by itself
		else
			leadOn()
		end
	end)
end

-- The coach's button after a lost stage: the same stage again (with stronger dice), or the menu that makes the dice stronger.
local function followCoach(coach)
	if coach.Kind == "Level" then
		showPanel("Bag", 1)
	elseif coach.Kind == "Roll" then
		showPanel("Roll")
	else
		playNext(coach)
	end
end

-- A die the player just got (a roll, the Daily, a code, a quest) takes the place of a plain Common once the screen is clear: new players
-- kept rolling Legendaries and fighting on with their starter dice.
local ownedDice: { [string]: boolean }? = nil -- of the last Meta
local gainedDice: { string } = {}
local function noteDice(dice: { any })
	local owned = {}
	for _, die in dice do
		owned[die.Id] = true
		if ownedDice and not ownedDice[die.Id] then
			table.insert(gainedDice, die.Id)
		end
	end
	ownedDice = owned
end
local function equipGained()
	local meta = NetClient.LastMeta
	local deck, best = Coach.gained(meta and meta.Deck, meta and meta.Dice, gainedDice)
	table.clear(gainedDice)
	if deck and best then
		task.spawn(function()
			if NetClient.Request("EquipDeck", deck) then
				local info = Display.Dice[best]
				toast(`{if info then info.Name else best} joined your dice!`)
			end
		end)
	end
end

local function renderState(snap)
	local phase = snap.Phase
	local active = phase == "Lobby" or phase == "Ended"
	ui.Root.Visible = active
	syncHold()
	if not active then
		if lobbyActive then
			showPanel(nil) -- closes every menu; only on the transition, not every State tick
		end
		lobbyActive = false
		ui.Results:Render(snap)
		return
	end
	lobbyActive = true
	if snap.Phase == "Lobby" then
		maybeShowStarter()
	end
	maybeShowRefund()
	ui.LobbyHud:SetGold(snap.Gold)
	ui.Results:Render(snap)
end

local dailyShown = false -- the Daily menu auto-opens once per join
local updateShown = false -- the Update Log auto-opens once per join, only when it has a release the player has not seen
local dailyPending = false -- the Daily menu waits for a clear lobby (no Update Log, run summary or show), and for a newcomer's first run

local function renderMeta()
	local meta = NetClient.LastMeta
	local runs = NetClient.Last and NetClient.Last.RunsPlayed -- nil: not known yet
	local levels, traits = {}, {}
	for _, d in meta and meta.Dice or {} do -- the die's class level, the one the Bag cards show ("Lv. 3")
		if type(d) == "table" and type(d.Id) == "string" and type(d.Level) == "number" then
			levels[d.Id] = d.Level
			traits[d.Id] = d.Trait
		end
	end
	ui.LobbyHud:SetDeck(meta and meta.Deck, levels, traits)
	if meta then
		noteDice(meta.Dice or {})
		ui.LobbyHud:SetGems(meta.Gems)
		ui.LobbyHud:SetTraitCrystals(meta.TraitCrystals or 0)
		ui.LobbyHud:SetRaidTokens(meta.RaidTokens or 0)
		ui.LobbyHud:SetLapis(meta.Lapis or 0)
		ui.LobbyHud:SetGemBonus(meta.GemBonus)
		local unbought = true
		for _, p in meta.Purchases or {} do
			if p.Id == "Starter" and p.Count > 0 then
				unbought = false
			end
		end
		ui.LobbyHud:SetStarterOffer(unbought)
		ui.LobbyHud:SetXp(meta.Level, meta.XpInto, meta.XpNeed, meta.Locked)
		ui.LobbyHud:SetQuestBadge(QuestLogic.claimableCount(meta.Quests, meta.DiceQuests))
		local dailyReady = DailyLogic.claimState(meta.Login) == "Ready"
		ui.LobbyHud:SetDaily(dailyReady, meta.Login and meta.Login.NextClaimAt)
		-- NetClient.Last carries RunsPlayed: unknown yet means wait for the next Meta push
		if type(meta.Settings) == "table" and not updateShown and ui.UpdateLog and NetClient.Last then
			updateShown = true
			if (meta.Settings.updateSeen or 0) < UpdateLog.Version() then -- a release this player has not seen: the log comes before the Daily
				if NetClient.Last.RunsPlayed ~= 0 then -- a brand-new player skips it (marked seen below)
					ui.UpdateLog:Open()
				end
				SettingsLogic.set("updateSeen", UpdateLog.Version()) -- saved with the settings: not shown again until the next release
			end
		end
		if dailyReady and not dailyShown and ui.Daily then -- a Daily is waiting: watchZones opens the menu once per join
			dailyPending = true
		end
		maybeShowRefund() -- closes the Update Log / Daily opened above: the refund comes first
		ui.LobbyHud:SetGuideBadge(QuestLogic.guideClaimable(meta.Quests) > 0)
		if #QuestLogic.guideRows(meta.Quests) > 0 then
			local done = QuestLogic.guideChapter(meta.Quests) >= 2
			chapterJustDone = chapterJustDone or (chapterDone == false and done)
			chapterDone = done
			maybeShowStarter()
		end
		local point = QuestLogic.guidePoint(QuestLogic.guideRows(meta.Quests)[1], guideSeen, firstDonePointed)
		local ready = QuestLogic.guideChapter(meta.Quests) == 1 and QuestLogic.guideClaimable(meta.Quests) > 0
		ui.LobbyHud:SetGuideArrow(point ~= nil and runs ~= 0, ready) -- the arrow on the Guide tile (a newcomer is sent to Play instead)
	end
	if NetClient.Last then
		ui.Results:Render(NetClient.Last) -- the paid button reads Meta, which can land after the Ended snapshot
	end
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
	local function open(name: string, tab: number?)
		-- HUD "Items" opens the Bag's Items tab; the Roll menu itself is the station walk-up.
		if name == "Roll" then
			showPanel("Bag", 2)
		else
			showPanel(name, if name == "Bag" then tab or 1 else tab)
		end
	end
	ui.LobbyHud = LobbyHud.build(ui.Root, {
		open = open,
		key = function(name: string) -- a tile's keyboard shortcut: not over the results, a show or the guided steps
			if not (ui.Results:IsOpen() or PurchaseFlow.IsBusy() or ui.Walkthrough:IsRunning()) then
				open(name)
			end
		end,
		toast = toast,
	})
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
	LevelUpFx.Cue = UiSounds.ShowBeat
	-- Sibling of Hud (so Hud.Visible never hides it); Toast lives on the gui and stays above.
	ui.Bag = Bag.new(ui.Root, {
		hud = ui.LobbyHud,
		toast = toast,
		evolve = function()
			showPanel("Evolve")
		end,
		fly = function(groups)
			for _, g in groups do
				g.Target = fxTarget("Bag")
			end
			RewardFx.Fly({ Groups = groups, OnCue = UiSounds.RewardCue })
		end,
	})
	ui.QuestLog = QuestLog.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Play = Play.new(ui.Root, {
		hud = ui.LobbyHud,
		toast = toast,
		openCoop = function()
			showPanel("Play", "Coop")
		end,
	})
	for key, pool in { Roll = "Standard", UrukRoll = "Event" } do
		ui[key] = Roll.new(ui.Root, {
			name = key,
			pool = pool,
			hud = ui.LobbyHud,
			toast = toast,
			fly = function(groups)
				for _, g in groups do
					g.Target = fxTarget("Bag")
				end
				RewardFx.Fly({ Groups = groups, OnCue = UiSounds.RewardCue })
			end,
		})
	end
	ui.Shop = Shop.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Daily = Daily.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Pass = Pass.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Areas = Areas.new(ui.Root, { hud = ui.LobbyHud })
	ui.Index = Index.new(ui.Root, { hud = ui.LobbyHud })
	ui.Settings = Settings.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Codes = Codes.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Trait = Trait.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Community = Community.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.Evolve = Evolve.new(ui.Root, {
		hud = ui.LobbyHud,
		toast = toast,
		fly = function(groups)
			for _, g in groups do
				g.Target = fxTarget("Bag")
			end
			RewardFx.Fly({ Groups = groups, OnCue = UiSounds.RewardCue })
		end,
	})
	ui.Refund = Refund.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.StarterOffer = StarterOffer.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.BoardRewards = BoardRewards.new(ui.Root, { hud = ui.LobbyHud, toast = toast })
	ui.GoldMarket = Market.new(ui.Root, { hud = ui.LobbyHud, toast = toast, shop = "Gold" })
	ui.RaidMarket = Market.new(ui.Root, { hud = ui.LobbyHud, toast = toast, shop = "Raid" })
	ui.UrukMarket = Market.new(ui.Root, { hud = ui.LobbyHud, toast = toast, shop = "Uruk" })
	ui.Profile = Profile.new(ui.Root, { hud = ui.LobbyHud })
	ui.Trade = TradeMenu.new(ui.Root, {
		hud = ui.LobbyHud,
		toast = toast,
		open = function()
			showPanel("Trade")
		end,
		fly = function(groups)
			for _, g in groups do
				g.Target = fxTarget("Bag")
			end
			RewardFx.Fly({ Groups = groups, OnCue = UiSounds.RewardCue })
		end,
	})
	ui.PlayerCard = PlayerCard.new(ui.Root, {
		hud = ui.LobbyHud,
		toast = toast,
		trade = function(player: Player)
			ui.Trade:Ask(player)
		end,
	})
	ui.UpdateLog = UpdateLog.new(ui.Root, { hud = ui.LobbyHud })
	ui.Walkthrough = Walkthrough.new({
		isOpen = function(name: string): boolean
			for _, menu in MENUS do
				if menu.Name == name then
					return ui[menu.Key]:IsOpen()
				end
			end
			return false
		end,
		openMenu = function(): string? -- the lobby menu on screen, if any (a tip never stays over another menu)
			for _, menu in MENUS do
				if ui[menu.Key]:IsOpen() then
					return menu.Name
				end
			end
			return nil
		end,
		hudButton = function(name: string): GuiObject?
			return ui.LobbyHud.Buttons[name]
		end,
	})
	ui.Guide = Guide.new(ui.Root, {
		hud = ui.LobbyHud,
		onShow = function(id: string) -- a Guide card was tapped: close the menu and play its steps
			ui.Guide:Close()
			ui.Walkthrough:Start(id)
		end,
	})
	local function openCoop()
		if ui.Play:IsOpen() then
			ui.Play:OpenCoop()
		else
			showPanel("Play", "Coop") -- closes the other menus
		end
	end
	ui.Invites = InviteToast.new(gui, { toast = toast, openCoop = openCoop })
	-- Unified results window (Summary / Victory / Defeat); CONTINUE dismisses locally, or runs LeaveDuel in a duel server.
	ui.Results = Results.new(ui.Root, {
		hud = ui.LobbyHud,
		show = PurchaseFlow.Show,
		onContinue = leadOn,
		onNext = playNext,
		onFriend = openCoop,
		onCoach = followCoach,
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

-- Walk-up triggers: the Roll station's radius opens Roll, stepping into the castle arch (PlayPortal) opens Play, the raid portal its Raids page.
-- A trigger re-arms only after the player leaves it (menus never pop open again while standing still).
local ROLL_RADIUS, ROLL_LEAVE = 29, 33 -- studs around the RollingStation (XZ): halfway up its stairs (foot at ~40, top at ~19); the Roll hologram teleports inside it (LobbyBeacons STAND_ROLL)
local PORTAL_BOX = Vector3.new(17, 27, 8) -- half extents in the arch face's space: width, height, depth
local HOLO_BOX, HOLO_FRONT = Vector3.new(25, 13, 4), 9.5 -- the challenge hall: half width, half height, depth behind and in front of the middle hologram
Lobby.TRAIT_RADIUS = 8 -- studs around a walk-up spot that open its menu, unless its root part's Radius attribute says otherwise
local WALK_LEAVE, WALK_RISE = 3, 4 -- it re-arms this far past the radius; a player this much lower or higher is on another floor
-- The walk-up spots the server places (Services/TraitNpcService): Zone = the zoneArmed key.
local WALK_UPS = {
	{
		Zone = "Trait",
		Name = "TraitNpc",
		Open = function()
			Lobby.OpenTrait()
		end,
	},
	{
		Zone = "Community",
		Name = "RewardsNpc",
		Open = function()
			Lobby.OpenCommunity()
		end,
	},
	{
		Zone = "Evolve",
		Name = EvolverDefs.Name,
		Open = function()
			Lobby.OpenEvolve()
		end,
	},
	{
		Zone = "Board",
		Name = "LeaderboardNpc",
		Open = function()
			Lobby.OpenBoardRewards()
		end,
	},
	{
		Zone = "GoldMarket",
		Name = "GoldMarketNpc",
		Open = function()
			Lobby.OpenMarket("GoldMarket")
		end,
	},
	{
		Zone = "RaidMarket",
		Name = "RaidMarketNpc",
		Open = function()
			Lobby.OpenMarket("RaidMarket")
		end,
	},
	{
		Zone = "UrukMarket",
		Name = "UrukMarketNpc",
		Open = function()
			Lobby.OpenEvent("UrukMarket")
		end,
	},
	{
		Zone = "UrukRoll",
		Name = "UrukRollNpc",
		Open = function()
			Lobby.OpenEvent("UrukRoll")
		end,
	},
}
local zoneArmed = {
	Roll = true,
	Play = true,
	Trait = true,
	Community = true,
	Board = true,
	Evolve = true,
	Challenges = true,
	Raids = true,
	GoldMarket = true,
	RaidMarket = true,
	Odyssey = true,
	UrukMarket = true,
	UrukRoll = true,
}
-- The portals that open a page of the Play menu when walked up to: Path = their part under Lobby_v3, Reach = studs in front of it.
local VEILS = {
	{ Zone = "Raids", Path = { "Map", "RaidVeil" }, Reach = 4 },
	{ Zone = "Odyssey", Path = { "Odyssey", "Veil" }, Reach = 6 }, -- past the doors' lock
}
local ZONE_STEP = 0.1 -- the walk-up checks run ~10 Hz
local zoneAcc = 0
-- Scene lookups cached; re-resolved when the instance is gone from the workspace.
local zonePois, zoneStation, zoneHolo, zoneFace
local zoneVeils = {} -- VEILS zone -> its part
local walkRoots = {} -- walk-up spot name -> its root part
local function alive(inst: Instance?): boolean
	return inst ~= nil and inst:IsDescendantOf(workspace)
end
local function watchZones(dt: number)
	zoneAcc += dt
	if zoneAcc < ZONE_STEP then
		return
	end
	zoneAcc %= ZONE_STEP
	if ui and ui.Results then
		syncHold()
	end
	local phase = NetClient.Last and NetClient.Last.Phase
	if phase ~= "Lobby" and phase ~= "Ended" then
		UiSounds.MarketAmbience(math.huge)
		for zone in zoneArmed do
			zoneArmed[zone] = true -- in a match the player is far from every zone
		end
		return
	end
	if PurchaseFlow.IsBusy() then -- a show has the screen
		clearSince = os.clock()
		return
	end
	local clear = not startingNext
		and not anyMenuOpen()
		and not ui.Results:IsOpen()
		and not ui.Walkthrough:IsRunning()
		and not RollCutscene.IsActive()
	if not clear then
		clearSince = os.clock()
	elseif dueLevel() then
		if os.clock() - clearSince > 0.9 then
			celebrate()
		end
		return -- the Daily, a walk-up menu and the rest wait for it
	end
	if
		#gainedDice > 0
		and os.clock() > clearSince -- a level's line is still being read
		and not startingNext
		and not anyMenuOpen()
		and not ui.Results:IsOpen()
		and not RollCutscene.IsActive()
	then
		equipGained()
	end
	local runs = NetClient.Last.RunsPlayed or 0
	newcomer = newcomer or runs == 0
	if
		(dailyPending or not playShown)
		and not startingNext
		and not anyMenuOpen()
		and not ui.Results:IsOpen()
		and not ui.Walkthrough:IsRunning()
	then
		local meta = NetClient.LastMeta
		if runs == 0 then
			if meta and not playShown then
				playShown = true
				ui.LobbyHud:SetGuideArrow(false, false) -- set before the run count was known
				if NetClient.Last.Onboarded ~= true then -- already merged in a run they left: no second lesson
					ui.Walkthrough:Start("G3")
				end
			end
		elseif dailyPending and not (newcomer and (runs == 1 or QuestLogic.guideReward(meta and meta.Quests))) then -- the first run is followed by the Guidebook alone
			dailyPending, dailyShown = false, true
			if DailyLogic.claimState(meta and meta.Login) == "Ready" then
				ui.Daily:Open()
			end
		end
	end
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not alive(zonePois) then
		local lobby = workspace:FindFirstChild("Lobby_v3")
		zonePois, zoneStation, zoneFace = lobby and lobby:FindFirstChild("Pois"), nil, nil
	end
	local pois = zonePois
	if not (pois and root and ui and ui.Roll) then
		UiSounds.MarketAmbience(math.huge)
		return
	end
	local stall = walkRoots.GoldMarketNpc
	UiSounds.MarketAmbience(if alive(stall) then (stall.Position - root.Position).Magnitude else math.huge)
	local idle = not anyMenuOpen() and not ui.Results:IsOpen()
	local heading = ui.Walkthrough and ui.Walkthrough.Walking -- the guide's arrows lead here: spots they cross stay shut
	local function free(zone: string): boolean
		return idle and (heading == nil or heading == zone)
	end
	if not alive(zoneStation) then
		zoneStation = pois:FindFirstChild("RollingStation")
	end
	local station = zoneStation
	if station and station:IsA("Model") then
		local d = root.Position - station:GetPivot().Position
		local dist = Vector3.new(d.X, 0, d.Z).Magnitude
		if dist > ROLL_LEAVE then
			zoneArmed.Roll = true
		elseif dist <= ROLL_RADIUS and zoneArmed.Roll and free("Roll") then
			zoneArmed.Roll = false
			showPanel("Roll")
			return
		end
	end
	for _, spot in WALK_UPS do
		if not alive(walkRoots[spot.Name]) then
			local model = workspace:FindFirstChild(spot.Name)
			walkRoots[spot.Name] = model and model:FindFirstChild("HumanoidRootPart")
		end
		local at = walkRoots[spot.Name]
		if at and at:IsA("BasePart") then
			local d = root.Position - at.Position
			local dist = Vector3.new(d.X, 0, d.Z).Magnitude
			local radius = at:GetAttribute("Radius") or Lobby.TRAIT_RADIUS
			if dist > radius + WALK_LEAVE then
				zoneArmed[spot.Zone] = true
			elseif dist <= radius and math.abs(d.Y) <= WALK_RISE and zoneArmed[spot.Zone] and free(spot.Zone) then
				zoneArmed[spot.Zone] = false
				spot.Open()
				return
			end
		end
	end
	if not alive(zoneHolo) then
		local holos = pois:FindFirstChild("Challenges")
		local middle = holos and holos:FindFirstChild("Holo3")
		zoneHolo = middle and middle:FindFirstChild("Screen")
	end
	local holo = zoneHolo
	if holo and holo:IsA("BasePart") then -- stepping up to the challenge holograms
		local l = holo.CFrame:PointToObjectSpace(root.Position)
		local inside = math.abs(l.X) <= HOLO_BOX.X
			and math.abs(l.Y) <= HOLO_BOX.Y
			and l.Z <= HOLO_BOX.Z
			and l.Z >= -HOLO_FRONT
		if not inside then
			zoneArmed.Challenges = true
		elseif zoneArmed.Challenges and free("Challenges") then
			zoneArmed.Challenges = false
			Lobby.OpenChallenges()
			return
		end
	end
	if not alive(zoneFace) then
		zoneFace = pois:FindFirstChild("PlayPortal_PortalBack", true)
	end
	local face = zoneFace
	if face and face:IsA("BasePart") then
		local l = face.CFrame:PointToObjectSpace(root.Position)
		local inside = math.abs(l.X) <= PORTAL_BOX.X and math.abs(l.Y) <= PORTAL_BOX.Y and math.abs(l.Z) <= PORTAL_BOX.Z
		if not inside then
			zoneArmed.Play = true
		elseif zoneArmed.Play and free("Play") then
			zoneArmed.Play = false
			showPanel("Play")
			return
		end
	end
	for _, spot in VEILS do
		if not alive(zoneVeils[spot.Zone]) then
			local group = (pois.Parent :: Instance):FindFirstChild(spot.Path[1])
			zoneVeils[spot.Zone] = group and group:FindFirstChild(spot.Path[2])
		end
		local veil = zoneVeils[spot.Zone]
		if veil and veil:IsA("BasePart") then
			local l = veil.CFrame:PointToObjectSpace(root.Position)
			if math.abs(l.X) > veil.Size.X / 2 or math.abs(l.Y) > veil.Size.Y / 2 + 4 or math.abs(l.Z) > spot.Reach then
				zoneArmed[spot.Zone] = true
			elseif zoneArmed[spot.Zone] and free(spot.Zone) then
				zoneArmed[spot.Zone] = false
				showPanel("Play", spot.Zone)
				return
			end
		end
	end
end

function Lobby.Start()
	build()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	showPanel(openPanel)

	table.insert(connections, NetClient.State:Connect(renderState))
	table.insert(connections, NetClient.Meta:Connect(renderMeta))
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
end

-- True while any lobby menu (or the results screen) is on screen.
function Lobby.MenuOpen(): boolean
	return ui ~= nil and (anyMenuOpen() or ui.Results:IsOpen())
end

-- True while the guided Walkthrough is on screen (Controllers/PlayerClick ignores world clicks then).
function Lobby.GuideRunning(): boolean
	return ui ~= nil and ui.Walkthrough ~= nil and ui.Walkthrough:IsRunning()
end

-- A click on another player's character (Controllers/PlayerClick): opens their profile (lobby only).
function Lobby.OpenPlayerCard(player: Player)
	if ui and lobbyActive and not ui.PlayerCard:IsOpen() then
		ui.PlayerCard:Load(player)
		showPanel("PlayerCard")
	end
end

-- The player list's TRADE and INVITE (lobby only; a rejection toasts from the request).
function Lobby.AskTrade(player: Player)
	if ui and lobbyActive then
		ui.Trade:Ask(player)
	end
end

function Lobby.InviteCoop(player: Player)
	if ui and lobbyActive then
		task.spawn(function()
			if NetClient.Request("PartyAction", "Invite", player.UserId) then
				toast(`Co-op invite sent to {player.DisplayName}.`)
			end
		end)
	end
end

-- The Trait NPC's prompt: opens the Trait Reroll menu (lobby only).
function Lobby.OpenTrait()
	if ui and lobbyActive and not ui.Trait:IsOpen() then
		showPanel("Trait")
	end
end

-- The Rewards NPC's prompt or ring: opens the group / like reward menu (lobby only).
function Lobby.OpenCommunity()
	if ui and lobbyActive and not ui.Community:IsOpen() then
		showPanel("Community")
	end
end

-- The Evolver NPC's prompt or ring: opens the Evolve menu (lobby only).
function Lobby.OpenEvolve()
	if ui and lobbyActive and not ui.Evolve:IsOpen() then
		showPanel("Evolve")
	end
end

-- A challenge hologram (Controllers/ChallengeHolos) or the hall's walk-up zone: opens the Play menu on Challenges, on that
-- hologram's challenge when it was clicked (lobby only).
function Lobby.OpenChallenges(id: string?)
	if ui and lobbyActive and not anyMenuOpen() and not ui.Results:IsOpen() then
		if id then
			ui.Play.View:PickChallenge(id)
		end
		showPanel("Play", "Challenges")
	end
end

-- The Leaderboard NPC's prompt: opens last season's Top Waves reward menu (lobby only).
function Lobby.OpenBoardRewards()
	if ui and lobbyActive and not ui.BoardRewards:IsOpen() then
		showPanel("BoardRewards")
	end
end

-- A market stall: "GoldMarket" | "RaidMarket" (lobby only).
function Lobby.OpenMarket(name: string)
	if ui and lobbyActive and not ui[name]:IsOpen() then
		showPanel(name)
	end
end

-- The two on the Odyssey island: "UrukMarket" | "UrukRoll" (lobby only), shut until the snapshot says this player may play the event.
function Lobby.OpenEvent(name: string)
	local access = NetClient.Last and NetClient.Last.FeatureAccess
	if not (ui and lobbyActive) or ui[name]:IsOpen() then
		return
	elseif access and access.EventUruk == true then
		showPanel(name)
	else
		toast("Opens with the event.")
	end
end

function Lobby.Destroy()
	UiSounds.MarketAmbience(math.huge)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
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
		ui.UrukRoll:Destroy()
	end
	if ui and ui.Shop then
		ui.Shop:Destroy()
	end
	if ui and ui.Daily then
		ui.Daily:Destroy()
	end
	if ui and ui.Areas then
		ui.Areas:Destroy()
	end
	if ui and ui.Index then
		ui.Index:Destroy()
	end
	if ui and ui.Settings then
		ui.Settings:Destroy()
	end
	if ui and ui.Codes then
		ui.Codes:Destroy()
	end
	for _, key in { "Profile", "PlayerCard", "Trade", "Guide", "Walkthrough" } do
		if ui and ui[key] then
			ui[key]:Destroy()
		end
	end
	if ui and ui.Trait then
		ui.Trait:Destroy()
	end
	if ui and ui.Evolve then
		ui.Evolve:Destroy()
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
