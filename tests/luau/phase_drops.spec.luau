local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Effects = Controllers.Effects
local Clips = require(Effects.GameFeedbackAudioAssets)
local Assets = require(Effects.CombatAudioAssets)
local Cues = require(Effects.CombatAudioCueData)
local Music = require(Effects.StoryMusic)
local Routes = require(Effects.Dice.DiceMoves)
local Movesets = require(game:GetService("ReplicatedStorage").Shared.Movesets)

test("Every new dice region has a real cast marker and only fires once", function()
	local count = 0
	for name, asset in Assets do
		if type(asset) ~= "table" or (asset.id ~= Assets.C01Overflow.id and asset.id ~= Assets.L03Crimson.id) then
			continue
		end
		local id, move = name:sub(1, 3), name:sub(4):lower()
		local found = false
		for _, def in Movesets.Dice[id].moves do
			if def.id == move then
				found = true
			end
		end
		expect(found, name .. " move")
		local steps = Routes.steps(id, move)
		expect(steps and steps[1] and (steps[1].ms or 0) == 0, name .. " cast")
		local cue = Cues.Dice(id, "ability", {}, { moveId = move })
		expectEq(cue.preferred, name, name)
		expectEq(cue.onset, 0)
		expectEq(cue.preferredPitch, 1)
		expect(Cues.Dice(id, "ability", {}, { moveId = move, markerDelayMs = 50 }).preferred ~= name, name)
		count += 1
	end
	expectEq(count, 73)
end)

test("Boss phases and event banks are isolated with 200 ms guards", function()
	local banks = {}
	for _, collection in { Assets, Clips } do
		for _, ref in collection do
			if
				type(ref) == "table"
				and table.find(
					{ Assets.KingAntPhase2.id, Assets.C01Overflow.id, Assets.L03Crimson.id, Clips.WaveStart.id },
					ref.id
				)
			then
				banks[ref.id] = banks[ref.id] or {}
				table.insert(banks[ref.id], ref)
			end
		end
	end
	expectEq(#banks[Assets.KingAntPhase2.id], 12)
	expectEq(#banks[Clips.WaveStart.id], 8)
	for _, refs in banks do
		table.sort(refs, function(a, b)
			return a.start < b.start
		end)
		local last = -0.2
		for _, ref in refs do
			expectNear(ref.start - last, 0.2, 1e-6)
			expect(ref.finish > ref.start)
			last = ref.finish
		end
	end
end)

test("Boss music stays after the server advances its forecast, cues only on transitions", function()
	local function wave(n)
		return { Phase = "Playing", RunKind = "Story", World = 2, Wave = n, WavesCompleted = n - 1 }
	end
	local a, b, c = wave(3), wave(4), wave(5)
	local _, start = Music.WaveCues(nil, a)
	expectEq(start, "WaveStart")
	local cleared, brute = Music.WaveCues(a, b)
	expect(cleared)
	expectEq(brute, "MiniBossSpawn")
	local _, warn = Music.WaveCues(b, c)
	expectEq(warn, "BossWaveWarning")
	c.BossWave = 10
	expectEq(Music.Select(c, false), Music.Boss)
	local duplicate, replay = Music.WaveCues(c, c)
	expect(not duplicate and not replay)
	expectEq(Music.Select(wave(6), false), Music.ByWorld[2])
	c.RunKind = "Raid"
	expectEq(Music.Select(c, false), Music.Raid)
	expectEq(select(2, Music.WaveCues(nil, c)), nil)
end)

test("Secret drop stems have independent buses and match the four edit clocks", function()
	local shows = require(Controllers.Play.RaidDropData).Shows
	local ids = {}
	for id, clock in { S04 = { 10308, 14908 }, S05 = { 14714, 19514 }, S06 = { 10923, 15723 }, S07 = { 11231, 16031 } } do
		local show = shows[id]
		expectEq(math.round(show.Burst * 1000), clock[1])
		expectEq(math.round(show.Total * 1000), clock[2])
		expectEq(Clips[show.Score].setting, "musicVolume")
		expectEq(Clips[show.Scene].setting or "sfxVolume", "sfxVolume")
		for _, key in { show.Score, show.Scene } do
			local clip = Clips[key]
			expect(not ids[clip.id] and not clip.start and not clip.looped, key)
			ids[clip.id] = true
		end
	end
end)
