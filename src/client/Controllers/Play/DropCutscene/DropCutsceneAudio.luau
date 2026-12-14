--!strict
-- Boss drop-cutscene sound: schedules the cues of DropCutsceneAudioIds on the cutscene clock (seconds from Start, the same
-- clock as Shared/DropCutscene EVENTS), through the per-player 'UiAudio' device like RollCutsceneSounds.
-- Reduced motion plays only the two reduced cues. The director calls Start(id, reduced), Update(clock) each frame and Stop() from finish().
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Ids = require(script.Parent.DropCutsceneAudioIds)
local RollMusicDuck = require(script.Parent.Parent.Parent.Roll.Cutscene.RollMusicDuck)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)

local FADE = 0.1 -- stop-everything fade on abort / end

export type Cue = Ids.Cue
export type Handle = {
	cues: { Cue },
	next: number,
	players: { { player: AudioPlayer, endAt: number? } },
	Update: (self: Handle, clock: number) -> (),
	Stop: (self: Handle) -> (),
}

local DropCutsceneAudio = {}

-- Cues for a boss in start order; reduced motion swaps the full set for the reduced pair.
function DropCutsceneAudio.Plan(id: string, reduced: boolean): { Cue }
	local out = {}
	for _, cue in Ids.Cues[id] or {} do
		if cue.reduced == reduced then
			table.insert(out, cue)
		end
	end
	table.sort(out, function(a, b)
		return a.start < b.start
	end)
	return out
end

-- Cutscene sfx follow master x SoundEffects, the score bus master x Music (0-100 each).
function DropCutsceneAudio.Gain(bus: string, master: number, sfx: number, music: number): number
	return master * (if bus == "CutsceneScore" then music else sfx) / 10000
end

local function findOutput(): AudioDeviceOutput?
	local ui = SoundService:FindFirstChild("UiAudio")
	if ui and ui:IsA("AudioDeviceOutput") then
		return ui
	end
	return SoundService:FindFirstChildWhichIsA("AudioDeviceOutput")
end

local function kill(player: AudioPlayer, fade: number)
	if not player.Parent then
		return
	end
	if fade > 0 then
		local tween = TweenService:Create(player, TweenInfo.new(fade), { Volume = 0 })
		tween.Completed:Once(function()
			player:Destroy()
		end)
		tween:Play()
		task.delay(fade + 0.1, function() -- a tween that never completes must not leave the Sound behind
			player:Destroy()
		end)
	else
		player:Destroy()
	end
end

local function play(h: Handle, cue: Cue)
	if not cue.asset then
		return
	end
	local gain = DropCutsceneAudio.Gain(
		cue.bus,
		SettingsLogic.get("masterVolume"),
		SettingsLogic.get("sfxVolume"),
		SettingsLogic.get("musicVolume")
	)
	local output = findOutput()
	if gain <= 0 or not output then
		return
	end
	local player = Instance.new("AudioPlayer")
	player.Name = "DropCut_" .. cue.id
	player.AudioContent = Content.fromUri("rbxassetid://" .. cue.asset)
	player.Volume = cue.volume * gain
	player.Looping = cue.loop
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	local entry = { player = player, endAt = if cue.loop then cue.start + cue.dur else nil :: number? }
	table.insert(h.players, entry)
	player.Ended:Once(function()
		local i = table.find(h.players, entry)
		if i then
			table.remove(h.players, i)
		end
		player:Destroy()
	end)
	player:Play()
end

-- `playCue` is the test seam; the default makes the real AudioPlayer.
function DropCutsceneAudio.Start(id: string, reduced: boolean, playCue: ((Handle, Cue) -> ())?): Handle
	local h: Handle = {
		cues = DropCutsceneAudio.Plan(id, reduced),
		next = 1,
		players = {},
		Update = function(self, clock)
			while self.next <= #self.cues and self.cues[self.next].start <= clock do
				local cue = self.cues[self.next]
				self.next += 1
				if not pcall(playCue or play, self, cue) then
					warn("[DropCutsceneAudio] cue " .. cue.id .. " failed")
				end
			end
			for i = #self.players, 1, -1 do -- looped beds end at start + dur
				local e = self.players[i]
				if e.endAt and clock >= e.endAt then
					table.remove(self.players, i)
					kill(e.player, FADE)
				end
			end
		end,
		Stop = function(self)
			for _, e in self.players do
				kill(e.player, FADE)
			end
			table.clear(self.players)
			self.next = #self.cues + 1
		end,
	}
	pcall(RollMusicDuck.Duck) -- BGM quiet from t = 0 so the sting is not masked; the director restores it at fade_out / finish
	return h
end

return DropCutsceneAudio
