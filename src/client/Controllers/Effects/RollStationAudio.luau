-- Local positional shrine ambience. The dedicated interaction group keeps
-- this listener separate from any voice-chat or other spatial audio graph.
local SoundService = game:GetService("SoundService")
local Assets = require(script.Parent.CinematicAudioAssets)
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)

local RollStationAudio = {}
local GROUP = "RollStationAmbience"
local HEAR_RANGE = 76
local LOOP_GAIN = 0.32
local TWINKLE_GAIN = 0.20

local function wire(source, target)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = source
end

local function player(parent, emitter, name, id)
	local audio = Instance.new("AudioPlayer")
	audio.Name = name
	audio.AudioContent = Content.fromUri("rbxassetid://" .. id)
	audio.AutoLoad = true
	audio.Parent = parent
	wire(audio, emitter)
	return audio
end

function RollStationAudio.new(station, centre, scale)
	local base = station:FindFirstChild("RollLotus")
	if not base or not base:IsA("BasePart") or not Assets.StationLoop or not Assets.Regions.ShrineTwinkle1 then
		return nil
	end

	local anchor = Instance.new("Attachment")
	anchor.Name = "ShrineAudio"
	anchor.Position = base.CFrame:PointToObjectSpace(centre)
	anchor.Parent = base
	local emitter = Instance.new("AudioEmitter")
	emitter.Name = "ShrineEmitter"
	emitter.AudioInteractionGroup = GROUP
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[16 * scale] = 1,
		[34 * scale] = 0.7,
		[60 * scale] = 0.2,
		[HEAR_RANGE * scale] = 0,
	})
	emitter.Parent = anchor

	local loop = player(anchor, emitter, "ShrineIdle", Assets.StationLoop)
	loop.Looping = true
	local twinkle = player(anchor, emitter, "ShrineTwinkle", Assets.Regions.ShrineTwinkle1.id)
	local rng = Random.new()
	local nextTwinkle = math.huge
	local lastTwinkle = 0
	local listener
	local output

	local function stop()
		if loop.IsPlaying then
			loop:Stop()
		end
		if twinkle.IsPlaying then
			twinkle:Stop()
		end
		nextTwinkle = math.huge
	end

	local function step(camera, muted)
		local device = SoundService:FindFirstChild("UiAudio")
		if not camera or not device or not device:IsA("AudioDeviceOutput") then
			stop()
			return
		end
		if not listener or listener.Parent ~= camera or output ~= device then
			if listener then
				listener:Destroy()
			end
			listener = Instance.new("AudioListener")
			listener.Name = "ShrineListener"
			listener.AudioInteractionGroup = GROUP
			listener.Parent = camera
			wire(listener, device)
			output = device
		end

		local gain = Settings.get("masterVolume") * Settings.get("ambienceVolume") / 10000
		local near = (camera.CFrame.Position - centre).Magnitude < HEAR_RANGE * scale
		if muted or not near or gain <= 0 then
			stop()
			return
		end
		loop.Volume = LOOP_GAIN * gain
		twinkle.Volume = TWINKLE_GAIN * gain
		if not loop.IsPlaying and loop.IsReady then
			loop:Play()
		end
		local now = os.clock()
		if nextTwinkle == math.huge then
			nextTwinkle = now + rng:NextNumber(2.5, 5)
		elseif now >= nextTwinkle and twinkle.IsReady and not twinkle.IsPlaying then
			lastTwinkle = if lastTwinkle == 0
				then rng:NextInteger(1, 3)
				else (lastTwinkle + rng:NextInteger(1, 2) - 1) % 3 + 1
			local region = Assets.Regions["ShrineTwinkle" .. lastTwinkle]
			twinkle.PlaybackRegion = NumberRange.new(region.start, region.finish)
			twinkle.TimePosition = region.start
			twinkle:Play()
			nextTwinkle = now + rng:NextNumber(3, 7)
		end
	end

	local function destroy()
		if listener then
			listener:Destroy()
		end
		anchor:Destroy()
	end
	return {
		step = step,
		stop = stop,
		destroy = destroy,
		alive = function()
			return anchor:IsDescendantOf(station)
		end,
	}
end

return RollStationAudio
