-- What gaining something looks like, wherever it came from: a claim, a code, a purchase (the server's PurchaseFx event) or a
-- finished run (Results). In order,
--   1. the roll cutscene, if a random die was drawn (all the way through to the "YOU ROLLED" popup; a Secret with a film shows it before that), or the boss cutscene of a raid's Secret,
--   2. for a code or an admin gift only: every other reward alone on the screen, one after another (RewardReveal). Everything else was
--      shown before the player took it (a run's results, a quest, the Daily, a shop card), so nothing is shown again,
--   3. the reward icons flying into the HUD (coins / gems into their pills, dice and items into the Bag button).
-- Shows queue, so two never overlap. In a match only the icons fly: nothing may cover the board.
-- PurchaseFlow.start({ closeMenus = () -> (), hideUi = (hidden) -> (), target = (kind: "Coin"|"Gem"|"Crystal"|"Xp"|"Pass"|"Bag") -> GuiObject? })
-- PurchaseFlow.Show(groups, { roll = { Results }?, drop = die id?, gift = string?, onDone = () -> ()? })   groups = RewardRevealLogic groups; onDone when the icons take off
--   gift = the notice line of an admin gift: its show is headed ADMIN GIFT, in a match the line is a banner
--   cards = true: step 2 (a code); a gift always has it
--   play = (done) -> (): a show of the caller's own takes this turn of the queue (LevelUpFx); it may yield
-- PurchaseFlow.IsBusy() -> boolean

local Players = game:GetService("Players")

local LoadingScreen = require(script.Parent.LoadingScreen)
local NetClient = require(script.Parent.NetClient)
local RaidDropShow = require(script.Parent.Play.RaidDropShow)
local RewardFx = require(script.Parent.RewardFx)
local RewardReveal = require(script.Parent.RewardReveal)
local RewardRevealLogic = require(script.Parent.RewardRevealLogic)
local RollCutscene = require(script.Parent.Roll.Cutscene.RollCutscene)
local RollRevealView = require(script.Parent.Roll.RollRevealView)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local ShopLogic = require(script.Parent.Shop.ShopLogic)
local UiSounds = require(script.Parent.UiSounds)
local UiKit = require(script.Parent.UiKit)

local PurchaseFlow = {}

local queue, busy = {}, false
local deps = nil -- set by start

local function inMatch(): boolean
	local phase = NetClient.Last and NetClient.Last.Phase
	return phase ~= "Lobby" and phase ~= "Ended"
end

local function loading(): boolean
	local snap = NetClient.Last
	return snap == nil
		or snap.Phase == "Loading"
		or LoadingScreen.Active -- the camera is still flying in
		or Players.LocalPlayer.PlayerGui:FindFirstChild("LoadingScreen") ~= nil
end

-- The PurchaseFx payload as reward groups.
local function groupsOf(payload)
	local groups = {}
	for key, kind in
		{ Gold = "Coin", Gems = "Gem", TraitCrystals = "Crystal", RaidTokens = "RaidToken", Lapis = "Lapis", Xp = "Xp" }
	do
		if payload[key] then
			table.insert(groups, { Kind = kind, Amount = payload[key] })
		end
	end
	for _, id in payload.Dice or {} do
		table.insert(groups, { Kind = "Die", Id = id, Amount = payload.DiceCount and payload.DiceCount[id] })
	end
	for _, item in payload.Items or {} do
		table.insert(groups, { Kind = "Item", Id = item.Id, Amount = item.Amount })
	end
	for _, pass in ShopLogic.passes() do
		if payload.Pass == pass.Key then -- as grand as a Legendary, but it says what it is
			table.insert(
				groups,
				{ Kind = "Pass", Id = pass.Id, Name = pass.Name, Rarity = "Legendary", Label = "GAME PASS" }
			)
		end
	end
	return groups
end

-- The icons into the HUD. A weapon has no HUD piece: its card was the show.
local function fly(groups)
	local flying = {}
	for _, g in groups do
		if g.Kind ~= "Weapon" then
			g.Target = deps.target(if g.Kind == "Die" or g.Kind == "Item" then "Bag" else g.Kind)
			table.insert(flying, g)
		end
	end
	RewardFx.Fly({ Groups = flying, OnCue = UiSounds.RewardCue })
end

-- The roll cutscene (when the lobby station is in reach) into the reveal popup; done() once the player closed the popup.
local function playRoll(result, done)
	local reduced = SettingsLogic.get("reducedMotion") == true
	local gui = UiKit.make("ScreenGui", {
		Name = "PurchaseReveal",
		ResetOnSpawn = false,
		DisplayOrder = 12,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local frame = UiKit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local revealed = false
	local function reveal()
		if revealed then
			return
		end
		revealed = true
		RaidDropShow.Rolled(result.Results, false, RollCutscene.Abort) -- yields
		RollRevealView.Show(frame, result.Results, {
			reduced = reduced,
			onClose = function()
				if RollCutscene.IsActive() then
					RollCutscene.Abort()
				end
				gui:Destroy()
				done()
			end,
		})
	end
	if RollCutscene.Available("Lobby") then
		RollCutscene.Start({
			reduced = reduced,
			hideUi = deps.hideUi,
			onDone = reveal, -- at the black point: the popup arrives under the black, then the director fades back in
		})
		RaidDropShow.Warm(result.Results)
		local remaining = RollCutscene.Known(result)
		task.delay(remaining + 4, reveal) -- watchdog: never strand the player in the cutscene
	else
		reveal()
	end
end

local function play(show, done)
	if show.play then
		show.play(done)
		return
	end
	local function reveal()
		local rolled = {}
		for _, r in if show.roll then show.roll.Results else {} do
			rolled[r.Id] = true
		end
		local items = NetClient.LastCatalog and NetClient.LastCatalog.Items
		local cards = if show.cards or show.gift then RewardRevealLogic.Cards(show.groups, items, rolled) else {}
		if #cards == 0 or inMatch() then
			if show.gift then
				NetClient.Gifted:Fire(show.gift)
			end
			done()
			return
		end
		RewardReveal.Show(cards, {
			reduced = SettingsLogic.get("reducedMotion") == true,
			stop = inMatch,
			tag = if show.gift then "ADMIN GIFT" else nil,
			onDone = done,
		})
	end
	if show.roll and #show.roll.Results > 0 and not inMatch() then
		deps.closeMenus()
		playRoll(show.roll, reveal)
	elseif show.drop and not inMatch() then
		deps.closeMenus()
		RaidDropShow.Play(show.drop) -- yields
		reveal()
	else
		reveal()
	end
end

local function pump()
	if busy or #queue == 0 then
		return
	end
	busy = true
	while loading() do -- a gift can land while the player is still loading in
		task.wait(0.5)
	end
	local show = table.remove(queue, 1)
	local finished = false
	local function done()
		if finished then
			return
		end
		finished, busy = true, false
		fly(show.groups)
		if show.onDone then
			show.onDone()
		end
		pump()
	end
	local ok, err = pcall(play, show, done)
	if not ok then
		warn("[PurchaseFlow] " .. tostring(err))
		done()
	end
end

function PurchaseFlow.Show(groups: { any }, opts: any?)
	table.insert(queue, {
		groups = groups,
		roll = opts and opts.roll,
		drop = opts and opts.drop,
		gift = opts and opts.gift,
		play = opts and opts.play,
		cards = opts and opts.cards,
		onDone = opts and opts.onDone,
	})
	pump()
end

function PurchaseFlow.IsBusy(): boolean
	return busy
end

function PurchaseFlow.start(d)
	deps = d
	return NetClient.PurchaseFx:Connect(function(payload)
		local roll = payload.Roll
		PurchaseFlow.Show(groupsOf(payload), {
			roll = if type(roll) == "table" and type(roll.Results) == "table" then roll else nil,
			gift = if type(payload.Gift) == "string" then payload.Gift else nil,
			cards = payload.Code == true,
		})
	end)
end

return PurchaseFlow
