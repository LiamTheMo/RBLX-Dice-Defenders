--!strict
-- Prewarm one player per file. Only a selected take gets a wire, so a slow
-- primary and its legacy fallback can never play the same beat together.
local SoundService = game:GetService("SoundService")
local Assets = require(script.Parent.CinematicAudioAssets)
local settle = require(script.Parent.AudioSettle)
local CinematicAudio = {}

export type Region = { id: number, start: number, finish: number }
export type Source = { player: AudioPlayer, fallback: AudioPlayer?, region: Region? }

local warm: { [number]: AudioPlayer } = {}

local function output(): AudioDeviceOutput?
	local ui = SoundService:FindFirstChild("UiAudio")
	if ui and ui:IsA("AudioDeviceOutput") then
		return ui
	end
	return SoundService:FindFirstChildWhichIsA("AudioDeviceOutput")
end

local function make(id: number, device: AudioDeviceOutput): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = "Cutscene_" .. id
	player.AudioContent = Content.fromUri("rbxassetid://" .. id)
	player.AutoLoad = true
	player.Parent = device
	return player
end

function CinematicAudio.Preload()
	local device = output()
	if not device then
		return
	end
	local function preload(id: number)
		if not warm[id] or warm[id].Parent ~= device then
			warm[id] = make(id, device)
		end
		settle(warm[id])
	end
	for _, id in Assets.RollTracks do
		preload(id)
	end
	for _, region in Assets.Regions do
		preload(region.id)
	end
end

function CinematicAudio.Load(id: number?, legacy: number?, region: Region?): Source?
	local device = output()
	local selected = id or legacy
	if not device or not selected then
		return nil
	end
	local player = warm[selected]
	warm[selected] = nil
	if not player or player.Parent ~= device then
		player = make(selected, device)
	end
	return {
		player = player,
		region = region,
		fallback = if legacy and legacy ~= selected and not player.IsReady then make(legacy, device) else nil,
	}
end

function CinematicAudio.Ready(source: Source): boolean
	local fallback = source.fallback
	if not source.player.IsReady then
		if not fallback or not fallback.IsReady then
			return false
		end
		source.player:Destroy()
		source.player, source.region = fallback, nil
	elseif fallback then
		fallback:Destroy()
	end
	source.fallback = nil
	return true
end

function CinematicAudio.Discard(source: Source)
	source.player:Destroy()
	if source.fallback then
		source.fallback:Destroy()
		source.fallback = nil
	end
end

-- Offset within the file for a cue that loaded after its visual start.
function CinematicAudio.Position(region: Region?, length: number, age: number, looped: boolean): number?
	local first = if region then region.start else 0
	local span = (if region then math.min(region.finish, length) else length) - first
	if span <= 0 or (not looped and age >= span) then
		return nil
	end
	return first + math.max(0, age) % span
end

function CinematicAudio.Connect(source: Source, name: string, looped: boolean)
	local player, region = source.player, source.region
	player.Name = name
	player.Looping = looped
	if region then
		local range = NumberRange.new(region.start, region.finish)
		player.PlaybackRegion = range
		if looped then
			player.LoopRegion = range
		end
	end
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = player.Parent
	wire.Parent = player
end

return CinematicAudio
