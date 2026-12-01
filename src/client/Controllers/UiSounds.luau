local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local NetClient = require(script.Parent.NetClient)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

-- Menus report Open/Close (Shell does); a button press only says "something was clicked".
-- Both are settled one frame later so a click that swaps menus plays the open sound alone.
local UiSounds = {}
local OPEN_ID = 86983927654993
local CLOSE_ID = 81748023213695
local CLICK_ID = 103427166722360
local STINGER_IDS = { Victory = 74531418914980, Defeat = 104867204342762, GameOver = 136323057125162 }
local LEAK_ID = 101039008689312
-- One looping track per state Phase: the lobby loop in the Lobby, the battle loop in a match; anything else is quiet.
-- Gain evens the two out (the lobby mix is quieter than the battle mix) and keeps both under the SFX.
local TRACKS = {
	Lobby = { name = "LobbyMusic", id = 71947160640514, gain = 0.4 },
	Playing = { name = "BattleMusic", id = 81341959202136, gain = 0.25 },
}

local openSound: AudioPlayer?
local closeSound: AudioPlayer?
local clickSound: AudioPlayer?
local stingers: { [string]: AudioPlayer } = {}
local leakSound: AudioPlayer?
local music: { [string]: AudioPlayer } = {} -- Phase -> player
local opened, closed, clicked, pending = false, false, false, false

local function createSound(name: string, id: number, output: AudioDeviceOutput): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.AutoLoad = true
	sound.AudioContent = Content.fromUri("rbxassetid://" .. id)
	sound.Parent = output

	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = output
	wire.Parent = sound
	return sound
end

local function play(sound: AudioPlayer?, setting: string?)
	if not sound then
		return
	end
	local volume = SettingsLogic.get("masterVolume") * SettingsLogic.get(setting or "interfaceVolume") / 10000
	if volume > 0 and sound.IsReady then
		sound.Volume = volume
		sound.TimePosition = 0
		sound:Play()
	end
end

local function settle()
	local wasOpened, wasClosed, wasClicked = opened, closed, clicked
	opened, closed, clicked, pending = false, false, false, false
	if wasOpened then
		play(openSound)
	elseif wasClosed then
		play(closeSound)
	elseif wasClicked then
		play(clickSound)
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

-- kind: Results view Kind. Victory / Defeat are the 1v1 stingers; Summary (solo / co-op) plays GameOver.
function UiSounds.MatchEnded(kind: string)
	play(stingers[if kind == "Summary" then "GameOver" else kind], "sfxVolume")
end

function UiSounds.Leak()
	play(leakSound, "sfxVolume")
end

local function syncBgm(snapshot)
	local volume = SettingsLogic.get("masterVolume") * SettingsLogic.get("musicVolume") / 10000
	for phase, player in music do
		player.Volume = volume * TRACKS[phase].gain
		if snapshot.Phase == phase and volume > 0 then
			if not player.IsPlaying and player.IsReady then
				player:Play()
			end
		elseif player.IsPlaying then
			player:Stop()
		end
	end
end

function UiSounds.Start()
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "UiAudio"
	output.Player = Players.LocalPlayer
	output.Parent = SoundService
	openSound = createSound("UiOpen", OPEN_ID, output)
	closeSound = createSound("UiClose", CLOSE_ID, output)
	clickSound = createSound("UiClick", CLICK_ID, output)
	for name, id in STINGER_IDS do
		stingers[name] = createSound("Match" .. name, id, output)
	end
	leakSound = createSound("EnemyLeak", LEAK_ID, output)
	local function resync()
		if NetClient.Last then
			syncBgm(NetClient.Last)
		end
	end
	for phase, track in TRACKS do
		local player = createSound(track.name, track.id, output)
		player.Looping = true
		-- Snapshots can be rare in the lobby: start when the audio finishes loading, not only on the next snapshot.
		player:GetPropertyChangedSignal("IsReady"):Connect(resync)
		music[phase] = player
	end
	NetClient.State:Connect(syncBgm)
	SettingsLogic.onChanged(function(id)
		if id == "masterVolume" or id == "musicVolume" then
			resync()
		end
	end)
	resync()

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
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
			clicked = true
			note()
		end)
	end

	playerGui.DescendantAdded:Connect(bind)
	playerGui.DescendantRemoving:Connect(function(instance)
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
