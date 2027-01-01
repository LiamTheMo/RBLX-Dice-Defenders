local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local FeedbackAssets = require(script.Parent.Effects.GameFeedbackAudioAssets)
local StoryMusic = require(script.Parent.Effects.StoryMusic)
local RollMusicDuck = require(script.Parent.Roll.Cutscene.RollMusicDuck)
local NetClient = require(script.Parent.NetClient)
local Preload = require(script.Parent.Preload)
local waitLoaded = require(script.Parent.Effects.AudioSettle)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

-- Menus report Open/Close (Shell does); a button press only says "something was clicked".
-- Both are settled one frame later so a click that swaps menus plays the open sound alone.
local UiSounds = {}
local music: { [number]: AudioPlayer } = {}
local output: AudioDeviceOutput
local opened, closed, clicked, pending = false, false, false, false
local resultsOpen = false -- the match-end window is up: keep the lobby loop off until it is dismissed

local syncBgm
local function resync()
	if NetClient.Last then
		syncBgm(NetClient.Last)
	end
end

-- A track's player, loading from its first use on; loadAll fetches the ones not played yet.
local function loop(track, ambience: boolean?): AudioPlayer
	if music[track.id] then
		return music[track.id]
	end
	local sound = Instance.new("AudioPlayer")
	sound.Name = track.name
	sound.Looping = true
	sound.AutoLoad = true
	sound.AudioContent = Content.fromUri("rbxassetid://" .. track.id)
	sound.Parent = output

	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = output
	wire.Parent = sound
	if not ambience then
		music[track.id] = sound
		sound:GetPropertyChangedSignal("IsReady"):Connect(resync)
	end
	return sound
end

-- The stall is audible from the player's position, even with an overhead camera.
-- Both stalls share one loop. The nearest one sets the level.
local stall: AudioPlayer?
function UiSounds.MarketAmbience(distance: number)
	if not stall then
		return
	end
	local volume = SettingsLogic.get("masterVolume") * SettingsLogic.get("ambienceVolume") / 10000
	stall.Volume = 0.09 * volume * math.clamp((32 - distance) / 22, 0, 1)
	if stall.Volume > 0 and stall.IsReady then
		if not stall.IsPlaying then
			stall:Play()
		end
	elseif stall.IsPlaying then
		stall:Stop()
	end
end

local function settle()
	local wasOpened, wasClosed, wasClicked = opened, closed, clicked
	opened, closed, clicked, pending = false, false, false, false
	if wasOpened then
		Feedback.Play("UiOpen", "interfaceVolume")
	elseif wasClosed then
		Feedback.Play("UiClose", "interfaceVolume")
	elseif wasClicked then
		Feedback.Play("UiClick", "interfaceVolume")
	end
end

local function note()
	if not pending then
		pending = true
		task.defer(settle)
	end
end

function UiSounds.MenuOpened()
	opened = true
	note()
end

function UiSounds.MenuClosed()
	closed = true
	note()
end

function UiSounds.MatchEnded(stinger: string)
	resultsOpen = true
	resync()
	Feedback.Play(stinger, "sfxVolume")
end

-- Alternate among the three takes so adjacent tiles sound distinct.
local lastPop = 0
function UiSounds.Pop()
	lastPop = if lastPop == 0 then math.random(3) else (lastPop - 1 + math.random(2)) % 3 + 1
	Feedback.Play("UiPop" .. lastPop, "interfaceVolume")
end

-- RewardReveal owns voices by card, so skipping a charge or a whole queue
-- can't leave a tail playing over another card or affect quick collections.
local lastSlam = 0
local materials = { Coin = true, Gem = true, Crystal = true, Xp = true, Die = true, Potion = true }
local function materialOf(card)
	if card.Kind == "RaidToken" or card.Kind == "Lapis" then
		return "Token"
	elseif materials[card.Kind] then
		return card.Kind
	elseif card.Kind == "Item" then
		if card.Id == "PotionRoll" or card.Id == "PotionSuper" then
			return "Potion"
		elseif card.Id == "GoldPouch" then
			return "Coin"
		elseif card.Material or string.match(card.Id or "", "^Tablet%a+$") then
			return "Item"
		end
	end
	return nil
end

function UiSounds.StopReveal(stage)
	Feedback.StopShow(stage)
end

function UiSounds.Reveal(stage, beat: string, card, tickNumber: number?)
	local rarity = if card.Rarity == "Exclusive" then "Mythic" else card.Rarity -- no sounds of its own
	if beat == "Slam" then
		Feedback.StopShow(stage) -- cuts the charge and air at the actual impact
		lastSlam = if lastSlam == 0 then math.random(3) else (lastSlam - 1 + math.random(2)) % 3 + 1
		Feedback.PlayShow(stage, "RevealSlam" .. lastSlam)
		local material = materialOf(card)
		if material then
			Feedback.PlayShow(stage, "Reveal" .. material)
		end
		if rarity == "Legendary" or rarity == "Mythic" or rarity == "Secret" then
			Feedback.PlayShow(stage, "RevealSlam" .. rarity)
		end
	elseif beat == "Charge" then
		Feedback.PlayShow(stage, "RevealCharge" .. rarity)
	elseif beat == "Tick" then
		Feedback.PlayShow(stage, "RevealTick", nil, 0.9 + (tickNumber or 1) * 0.06)
	else
		Feedback.PlayShow(stage, "Reveal" .. beat)
	end
end

local currencies = { Coin = true, Gem = true, Crystal = true, Xp = true }
local lastCollect = 0
local tokenPitch = 0
function UiSounds.RewardCue(cue: string, kind: string?)
	if cue == "Burst" then
		Feedback.Play(if kind == "Item" or kind == "Die" then "RewardScatter" else "RewardBurst", "sfxVolume")
	elseif cue == "Plop" then
		Feedback.Play("RewardPlop", "sfxVolume", 1, 0.96 + math.random() * 0.08)
	elseif cue == "Collect" and (kind == "RaidToken" or kind == "Lapis") then
		tokenPitch = tokenPitch % 3 + 1
		Feedback.Play("RewardCollectToken", "sfxVolume", 1, 0.88 + tokenPitch * 0.1)
	elseif cue == "Collect" and kind and currencies[kind] then
		local now = os.clock()
		local gain = if now - lastCollect < 0.1 then 0.65 else 1
		lastCollect = now
		Feedback.Play("RewardCollect" .. kind .. math.random(3), "sfxVolume", gain, 0.96 + math.random() * 0.08)
	end
end

-- The chime by itself: a level-up that is only one line.
function UiSounds.LevelUp()
	Feedback.Play("LevelUp", "sfxVolume")
end

-- The Odyssey Pass: a new level, Premium bought. The second name stands in until the first has a region.
function UiSounds.PassLevel()
	Feedback.Play(if FeedbackAssets.PassLevelUp then "PassLevelUp" else "RewardPlop", "sfxVolume")
end

function UiSounds.PassPremium()
	Feedback.Play(if FeedbackAssets.PassPremium then "PassPremium" else "RevealSlamLegendary", "sfxVolume")
end

-- The Shiny look of a die put on or off, and a roll that brings one.
function UiSounds.Shiny(on: boolean)
	local cue = if on then "ShinyOn" else "ShinyOff"
	Feedback.Play(if FeedbackAssets[cue] then cue else "UiEquip", "sfxVolume")
end

-- The beats of the level-up show (LevelUpFx.Cue): { sound, stand-in until that sound has a region }.
-- LevelUp is the owner's original chime: it always rings at the burst, LevelBurst only lies under it.
local BEATS = {
	Rise = { "LevelRise", "RevealChargeLegendary" },
	Burst = { "LevelBurst" },
	Cell = { "RewardPlop" },
}
function UiSounds.ShowBeat(beat: string)
	local sounds = BEATS[beat]
	local key = if FeedbackAssets[sounds[1]] then sounds[1] else sounds[2]
	if key then
		Feedback.Play(key, "sfxVolume")
	end
	if beat == "Burst" then
		UiSounds.LevelUp()
	end
end

function UiSounds.Leak()
	Feedback.Play("EnemyLeak", "sfxVolume")
end

local raidLoop, fading, fadingOut
local function stopFade()
	if fading then
		fading:Cancel()
		fading, fadingOut = nil, nil
	end
end

function syncBgm(snapshot)
	if not Preload.Ready then
		return -- the loading screen is up: its pictures come first
	end
	local track = StoryMusic.Select(snapshot, resultsOpen)
	local volume = SettingsLogic.get("masterVolume") * SettingsLogic.get("musicVolume") / 10000
	local selected = if track and volume > 0 then loop(track) else nil
	local waiting = false
	if selected and not selected.IsReady and track ~= StoryMusic.Lobby then
		if raidLoop and snapshot.RunKind == "Raid" and snapshot.Phase == "Playing" then
			selected = raidLoop
		else
			-- Hold what already plays until the new score has loaded (IsReady resyncs), but never carry the lobby into a match.
			waiting, selected = true, nil
			for _, player in music do
				if player.IsPlaying and player ~= fadingOut and player.Name ~= StoryMusic.Lobby.name then
					selected = player
				end
			end
		end
	end
	local nextRaid = if snapshot.Phase == "Playing"
			and snapshot.RunKind == "Raid"
			and selected
			and selected.IsReady
			and not waiting
		then selected
		else nil
	local previous = raidLoop
	local crossfade = false
	if previous ~= nextRaid then
		stopFade()
		raidLoop = nextRaid
		if previous and nextRaid and previous.IsPlaying then
			crossfade = true
			nextRaid.Volume = 0
			nextRaid.TimePosition = previous.TimePosition % math.max(1, nextRaid.TimeLength)
			fadingOut = previous
			fading = game:GetService("TweenService"):Create(previous, TweenInfo.new(0.32), { Volume = 0 })
			fading.Completed:Once(function()
				if raidLoop ~= previous then
					previous:Stop()
				end
			end)
			fading:Play()
		end
	end
	for _, player in music do
		if player ~= selected and player.IsPlaying and player ~= fadingOut then
			player:Stop()
		end
	end
	if crossfade and selected then
		selected:Play()
	end
	if not waiting then
		RollMusicDuck.SetActive(selected, if track then volume * track.gain else 0, crossfade)
	end
	if not crossfade and selected and selected.IsReady and not selected.IsPlaying then
		selected:Play()
	end
end

function UiSounds.ResultsClosed()
	resultsOpen = false
	resync()
end

-- Hit-test only real pointer movement. Opening a menu, scrolling a list or
-- moving gamepad selection under a stationary cursor should stay silent.
local function hoverTarget(playerGui: PlayerGui, x: number, y: number): GuiButton?
	for _, hit in playerGui:GetGuiObjectsAtPosition(x, y) do
		local button = if hit:IsA("GuiButton") then hit else hit:FindFirstAncestorWhichIsA("GuiButton")
		if button then
			-- Bag and roll controls expose their disabled state as an attribute.
			if
				not button.Active
				or not button.Interactable
				or button:GetAttribute("Enabled") == false
				or button:GetAttribute("SilentHover")
			then
				return nil
			end
			local node = button
			while node and node ~= playerGui do
				if node:IsA("GuiObject") and (not node.Visible or not node.Interactable) then
					return nil
				elseif node:IsA("LayerCollector") and (not node.Enabled or node.Name == "TouchGui") then
					return nil
				end
				node = node.Parent
			end
			return button
		elseif hit.Active then
			return nil
		end
	end
	return nil
end

-- Everything that sounds, once the loading screen is done, file after file in the order it is likely heard: the player's own dice
-- first. All of it at once (170 files, 100 minutes) held every picture back on a slow phone. A sound asked for earlier loads at once.
local function loadAll()
	local Combat = require(script.Parent.Effects.CombatAudio)
	resync()
	Feedback.PrepareShow("UiClick") -- the buttons: the first press comes within seconds
	local deadline = os.clock() + 10
	while not NetClient.LastMeta and os.clock() < deadline do
		task.wait(0.1)
	end
	Combat.Preload((NetClient.LastMeta and NetClient.LastMeta.Deck) or {})
	Feedback.Preload(true)
	waitLoaded(loop(StoryMusic.ByWorld[1])) -- every first run is there
	require(script.Parent.Effects.CinematicAudio).Preload()
	Combat.Preload()
	stall = loop({ name = "MarketStall", id = 86157785283252 }, true)
	for _, score in StoryMusic.ByWorld do
		waitLoaded(loop(score))
	end
	Feedback.Preload()
	for _, score in { StoryMusic.Battle, StoryMusic.Raid, StoryMusic.Culling } do
		waitLoaded(loop(score))
	end
end

function UiSounds.Start()
	output = Instance.new("AudioDeviceOutput")
	output.Name = "UiAudio"
	output.Player = Players.LocalPlayer
	output.Parent = SoundService
	if Preload.Ready then
		task.spawn(loadAll)
	else
		Preload.Essentials:Connect(function()
			task.spawn(loadAll)
		end)
	end
	local chamber: AudioPlayer?
	local function syncChamber()
		local on = Players.LocalPlayer:GetAttribute("Afk") == true
		if on and not chamber then
			chamber = loop({ name = "AfkChamber", id = 124437889984859 }, true)
			chamber:GetPropertyChangedSignal("IsReady"):Connect(syncChamber)
		end
		if not chamber then
			return
		end
		chamber.Volume = SettingsLogic.get("masterVolume") * SettingsLogic.get("ambienceVolume") * 0.055 / 10000
		if on and chamber.IsReady and chamber.Volume > 0 then
			if not chamber.IsPlaying then
				chamber:Play()
			end
		elseif chamber.IsPlaying then
			chamber:Stop()
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Afk"):Connect(syncChamber)
	syncChamber()
	local previous = NetClient.Last
	local clockRate = 1
	NetClient.State:Connect(function(snapshot)
		local rate = if snapshot.Clock then snapshot.Clock.Mult else 1
		if rate ~= clockRate then
			clockRate = rate
			require(script.Parent.Effects.CombatAudio).Retime()
		end
		local cleared, cue = StoryMusic.WaveCues(previous, snapshot)
		previous = snapshot
		if cleared then
			Feedback.Play("WaveClear", "sfxVolume")
		end
		if cue then
			Feedback.Play(cue, "sfxVolume")
		end
		syncBgm(snapshot)
	end)
	NetClient.Equipped:Connect(function()
		Feedback.Play("UiEquip")
	end)
	NetClient.Rejected:Connect(function(intent, code)
		if code == "Throttled" then
			return
		end
		if intent == "Merge" then
			Feedback.Play("MergeDenied", "sfxVolume")
		elseif
			intent == "Buy"
			or intent == "BuyMarket"
			or intent == "Roll"
			or intent == "BagAction"
			or intent == "TeamAction"
			or intent == "EquipDeck"
			or intent == "EquipTitle"
			or intent == "UpgradeDie"
			or intent == "EvolveDie"
			or intent == "SetWorld"
			or intent == "Start"
			or intent == "StartRaid"
			or intent == "StartChallenge"
			or intent == "TraitReroll"
			or intent == "RedeemCode"
		then
			Feedback.Play("UiError")
		end
	end)
	SettingsLogic.onChanged(function(id)
		if id == "masterVolume" or id == "ambienceVolume" then
			syncChamber()
		end
		if id == "masterVolume" or id == "musicVolume" then
			resync()
		end
	end)
	resync()

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local hovered: GuiButton?
	local lastPosition
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement or not UserInputService.MouseEnabled then
			return
		end
		local position = input.Position
		if
			position == lastPosition
			or GuiService.MenuIsOpen
			or UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
		then
			return
		end
		lastPosition = position
		local button = hoverTarget(playerGui, position.X, position.Y)
		if button == hovered then
			return
		end
		hovered = button
		if button and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			Feedback.Play("UiHover", "interfaceVolume")
		end
	end)
	local connections: { [Instance]: RBXScriptConnection } = {}

	local function bind(button: Instance)
		if not button:IsA("GuiButton") or connections[button] then
			return
		end
		local screen = button:FindFirstAncestorOfClass("ScreenGui")
		if screen and screen.Name == "TouchGui" then
			return
		end
		connections[button] = button.Activated:Connect(function()
			if button:GetAttribute("CustomClickSound") then
				return
			end
			clicked = true
			note()
		end)
	end

	playerGui.DescendantAdded:Connect(bind)
	playerGui.DescendantRemoving:Connect(function(instance)
		if instance == hovered then
			hovered = nil
		end
		local connection = connections[instance]
		if connection then
			connection:Disconnect()
			connections[instance] = nil
		end
	end)
	for _, instance in playerGui:GetDescendants() do
		bind(instance)
	end
end

return UiSounds
