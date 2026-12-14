-- What a Robux purchase looks like: the server's PurchaseFx event (what the receipt granted) plays, in order,
--   1. the cutscene, if the offer has one (a random die: the roll cutscene all the way through to the "YOU ROLLED" popup),
--   2. THEN the reward icons floating into the HUD (coins / gems into their pills, dice and items into the Bag button).
-- Rule: any bundle that has a cutscene plays it before the icons, and cutscenes queue so two never overlap; a bundle without one
-- flies at once, alongside whatever is already flying.
-- PurchaseFlow.start({ closeMenus = () -> (), hideUi = (hidden) -> (), target = (kind: "Coin"|"Gem"|"Xp"|"Bag") -> GuiObject?,
--                      revealParent = () -> Instance })

local Players = game:GetService("Players")

local NetClient = require(script.Parent.NetClient)
local RewardFx = require(script.Parent.RewardFx)
local RollCutscene = require(script.Parent.Roll.Cutscene.RollCutscene)
local RollCutsceneSounds = require(script.Parent.Roll.Cutscene.RollCutsceneSounds)
local RollMusicDuck = require(script.Parent.Roll.Cutscene.RollMusicDuck)
local RollRevealView = require(script.Parent.Roll.RollRevealView)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiSounds = require(script.Parent.UiSounds)
local UiKit = require(script.Parent.UiKit)

local PurchaseFlow = {}

local queue, busy = {}, false

local function groupsOf(payload, deps)
	local groups = {}
	if payload.Gold then
		table.insert(groups, { Kind = "Coin", Amount = payload.Gold, Target = deps.target("Coin") })
	end
	if payload.Gems then
		table.insert(groups, { Kind = "Gem", Amount = payload.Gems, Target = deps.target("Gem") })
	end
	if payload.TraitCrystals then
		table.insert(groups, { Kind = "Crystal", Amount = payload.TraitCrystals, Target = deps.target("Crystal") })
	end
	for _, id in payload.Dice or {} do
		table.insert(groups, { Kind = "Die", Id = id, Target = deps.target("Bag") })
	end
	for _, item in payload.Items or {} do
		table.insert(groups, { Kind = "Item", Id = item.Id, Target = deps.target("Bag") })
	end
	return groups
end

-- The roll cutscene (when the lobby station is in reach) into the reveal popup; done() once the player closed the popup.
local function playRoll(result, deps, done)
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
		RollRevealView.Show(frame, result.Results, {
			reduced = reduced,
			onClose = function()
				if RollCutscene.IsActive() then
					RollCutscene.Abort()
				end
				RollMusicDuck.Restore()
				gui:Destroy()
				done()
			end,
		})
	end
	if RollCutscene.Available("Lobby") then
		RollMusicDuck.Duck()
		RollCutscene.Start({
			reduced = reduced,
			hideUi = deps.hideUi,
			onDone = reveal, -- at the black point: the popup arrives under the black, then the director fades back in
			onCue = function(name, pitch, volume)
				if name ~= "Duck" and name ~= "Unduck" then
					RollCutsceneSounds.Play(name, pitch, volume)
				end
			end,
		})
		local remaining = RollCutscene.Known(result)
		task.delay(remaining + 4, reveal) -- watchdog: never strand the player in the cutscene
	else
		reveal()
	end
end

local function play(payload, deps, done)
	local function fly()
		RewardFx.Fly({ Groups = groupsOf(payload, deps), OnCue = UiSounds.RewardCue, OnDone = done })
	end
	if type(payload.Roll) == "table" and type(payload.Roll.Results) == "table" and #payload.Roll.Results > 0 then
		deps.closeMenus()
		playRoll(payload.Roll, deps, fly)
	else
		fly()
	end
end

local function pump(deps)
	if busy or #queue == 0 then
		return
	end
	busy = true
	local payload = table.remove(queue, 1)
	local ok = pcall(play, payload, deps, function()
		busy = false
		pump(deps)
	end)
	if not ok then
		busy = false
		pump(deps)
	end
end

function PurchaseFlow.start(deps)
	return NetClient.PurchaseFx:Connect(function(payload)
		local cutscene = type(payload.Roll) == "table"
			and type(payload.Roll.Results) == "table"
			and #payload.Roll.Results > 0
		if cutscene then -- a roll cutscene is one at a time; every plain reward just plays the moment it is claimed
			table.insert(queue, payload)
			pump(deps)
		else
			RewardFx.Fly({ Groups = groupsOf(payload, deps), OnCue = UiSounds.RewardCue })
		end
	end)
end

return PurchaseFlow
