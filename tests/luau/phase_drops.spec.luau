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
		if not found then
			continue -- a removed move: its region stays in the bank, unused or lent to a merge
		end
		local steps = Routes.steps(id, move)
		expect(steps and steps[1] and (steps[1].ms or 0) == 0, name .. " cast")
		local cue = Cues.Dice(id, "ability", {}, { moveId = move })
		expectEq(cue.preferred, name, name)
		expectEq(cue.onset, 0)
		expectEq(cue.preferredPitch, 1)
		expect(Cues.Dice(id, "ability", {}, { moveId = move, markerDelayMs = 50 }).preferred ~= name, name)
		count += 1
	end
	expect(count >= 60, "most regions still have their move: " .. count)
end)

test("Boss phases and event banks are isolated with measured guards", function()
	local banks = {}
	for _, collection in { Assets, Clips } do
		for key, ref in collection do
			if
				type(ref) == "table"
				and key ~= "CoopReadyFirst" -- explicit alias to the first player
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
	expectEq(#banks[Clips.WaveStart.id], 17) -- the looped CoopSearch keeps its own recording
	expectEq(Clips.CoopReadyFirst.start, Clips.CoopReady.start)
	for id, refs in banks do
		table.sort(refs, function(a, b)
			return a.start < b.start
		end)
		local generated = id == Clips.WaveStart.id
		local last = if generated then 0 else -0.2
		for _, ref in refs do
			if generated then
				expect(ref.start - last >= 0.24 - 1e-6)
			else
				expectNear(ref.start - last, 0.2, 1e-6)
			end
			expect(ref.finish > ref.start)
			last = ref.finish
		end
	end
end)

test("Boss waves keep the world music, cues only on transitions", function()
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
	expectEq(Music.Select(c, false), Music.ByWorld[2])
	local duplicate, replay = Music.WaveCues(c, c)
	expect(not duplicate and not replay)
	expectEq(Music.Select(wave(6), false), Music.ByWorld[2])
	c.RunKind = "Raid"
	expectEq(Music.Select(c, false), Music.Raid)
	expectEq(select(2, Music.WaveCues(nil, c)), nil)
end)
