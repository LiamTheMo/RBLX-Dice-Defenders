--!strict
-- Boss drop-cutscene sound: schedules the cues of DropCutsceneAudioIds on the cutscene clock (seconds from Start, the same
-- clock as Shared/DropCutscene EVENTS), through the per-player 'UiAudio' device like RollCutsceneSounds.
-- Reduced motion plays only the two reduced cues. The director calls Start(id, reduced), Update(clock) each frame and Stop() from finish().
local TweenService = game:GetService("TweenService")

local Cinema = require(script.Parent.Parent.Parent.Effects.CinematicAudio)
local Assets = require(script.Parent.Parent.Parent.Effects.CinematicAudioAssets)
local Ids = require(script.Parent.DropCutsceneAudioIds)
local RollMusicDuck = require(script.Parent.Parent.Parent.Roll.Cutscene.RollMusicDuck)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)

local FADE = 0.1 -- stop-everything fade on abort / end

export type Cue = Ids.Cue
type Entry = { player: AudioPlayer, pending: Cinema.Source?, cue: Cue, endAt: number }
export type Handle = {
	cues: { Cue },
	next: number,
	players: { Entry },
	clock: number,
	Update: (self: Handle, clock: number, speed: number?) -> (),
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

local function gain(cue: Cue): number
	return 0.75 * cue.volume
		* DropCutsceneAudio.Gain(
			cue.bus,
			SettingsLogic.get("masterVolume"),
			SettingsLogic.get("sfxVolume"),
			SettingsLogic.get("musicVolume")
		)
end

local function play(h: Handle, cue: Cue)
	local endAt = cue.start + cue.dur
	if h.clock >= endAt or gain(cue) <= 0 then
		return
	end
	local region = Assets.Regions[cue.name]
	local source = Cinema.Load(if region then region.id else nil, cue.asset, region)
	if source then
		table.insert(h.players, { player = source.player, pending = source, cue = cue, endAt = endAt })
	end
end

local function stop(entry: Entry)
	if entry.pending then
		Cinema.Discard(entry.pending)
	else
		kill(entry.player, FADE)
	end
end

-- Resolve readiness on the director clock. A late score joins at its current
-- position, and an expired transient is discarded without a delayed hit.
local function update(entry: Entry, clock: number, speed: number): boolean
	if clock >= entry.endAt then
		return false
	end
	local source, cue = entry.pending, entry.cue
	if source then
		if not Cinema.Ready(source) then
			return true
		end
		local player = source.player
		local at = Cinema.Position(source.region, player.TimeLength, clock - cue.start, cue.loop)
		if not at then
			return false
		end
		entry.player, entry.pending = player, nil
		Cinema.Connect(source, "DropCut_" .. cue.id, cue.loop)
		player.TimePosition = at
		player.PlaybackSpeed = speed
		player.Volume = gain(cue)
		player:Play()
	elseif not entry.player.IsPlaying then
		return false
	else
		entry.player.PlaybackSpeed = speed
		entry.player.Volume = gain(cue)
	end
	return true
end

-- `playCue` is the test seam; the default makes the real AudioPlayer.
function DropCutsceneAudio.Start(id: string, reduced: boolean, playCue: ((Handle, Cue) -> ())?): Handle
	local h: Handle = {
		cues = DropCutsceneAudio.Plan(id, reduced),
		next = 1,
		players = {},
		clock = 0,
		Update = function(self, clock, speed)
			self.clock = clock
			while self.next <= #self.cues and self.cues[self.next].start <= clock do
				local cue = self.cues[self.next]
				self.next += 1
				if not pcall(playCue or play, self, cue) then
					warn("[DropCutsceneAudio] cue " .. cue.id .. " failed")
				end
			end
			for i = #self.players, 1, -1 do
				local entry = self.players[i]
				local ok, keep = pcall(update, entry, clock, speed or 1)
				if not ok or not keep then
					table.remove(self.players, i)
					stop(entry)
				end
			end
		end,
		Stop = function(self)
			for _, e in self.players do
				stop(e)
			end
			table.clear(self.players)
			self.next = #self.cues + 1
		end,
	}
	pcall(RollMusicDuck.Duck) -- BGM quiet from t = 0 so the sting is not masked; the director restores it at fade_out / finish
	return h
end

return DropCutsceneAudio
