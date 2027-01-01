local effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local regions = require(effects.AstraCombat)
local cues = require(effects.CombatAudioCueData)
local music = require(effects.StoryMusic)

test("Every timed move and warning has a separate normal-pitch region at both fast rates", function()
	local attacks, moves, warnings, accents = 0, 0, 0, 0
	local accentGain
	for name, region in regions do
		if string.find(name, "@") then
			continue
		end
		local warning = string.sub(name, 1, 4) == "Warn"
		if warning then
			warnings += 1
		elseif string.match(name, "^%u%d%d%.") then
			if region.priority == 1 then
				expect(region.generated, name)
				if name:match("%.fire") or name:match("%.hit") then
					attacks += 1
					expectNear(region.finish - region.start, if name:match("%.fire") then 0.154 else 0.103, 0.00002)
				else
					accents += 1
					expectNear(region.finish - region.start, 0.18, 0.00002)
					accentGain = accentGain or region.gain
					expectEq(region.gain, accentGain, name)
					if not name:match("_%d+$") then
						expectEq(region.takes, 3, name)
					end
				end
				continue
			end
			moves += 1
		else
			continue
		end
		expectEq(cues.AtSpeed(name, 1), name)
		for _, rate in { 2, 3 } do
			local fast = regions[cues.AtSpeed(name, rate)]
			expect(fast and fast.id ~= region.id, name)
			expectEq(fast.priority, region.priority, name)
			expectEq(fast.gain, region.gain, name)
			if warning then
				expectNear(fast.finish - fast.start, (region.finish - region.start) / rate, 0.00004, name)
			end
		end
	end
	expectEq(attacks, 92 * 8)
	expectEq(accents, 28 * 3)
	expectEq(moves, 284)
	expectEq(warnings, 96)
end)

test("The dice are heard over the music: no cue goes back to the level the owner could not hear", function()
	for name, region in regions do
		if region.generated then
			-- CombatAudio plays the dice at 1.25x and clamps a voice at 0.32, so a gain above 0.256 would be lost.
			expect(region.gain >= 0.05 and region.gain <= 0.256, name)
		end
	end
	for _, track in { music.Raid, music.Culling } do
		expect(track.gain >= music.ByWorld[1].gain, track.name)
	end
end)

test("All combat regions retain lead and trailing guards between adjacent recordings", function()
	local banks = {}
	for _, r in regions do
		banks[r.id] = banks[r.id] or {}
		table.insert(banks[r.id], r)
	end
	for _, bank in banks do
		table.sort(bank, function(a, b)
			return a.start < b.start
		end)
		local previous = 0
		for _, r in bank do
			expect(r.finish > r.start and r.start - previous >= 0.2399)
			previous = r.finish
		end
	end
end)

test("Ranked duels keep their chosen score through boss waves on a story map", function()
	for _, wave in { 1, 10, 20 } do
		local snapshot = { Phase = "Playing", Mode = "Duel", World = 1, Wave = wave }
		expectEq(music.Select(snapshot, false), music.Battle)
		expectEq(music.Select(snapshot, true), nil)
	end
end)

test("Restored music stays selected and each encounter has its own arrangement", function()
	expectEq(music.Lobby.id, 128818109574804)
	expectEq(music.ByWorld[3].id, 71517966749873)
	local seen = {}
	local function unique(track)
		expect(not seen[track.id], track.name)
		seen[track.id] = true
	end
	unique(music.Lobby)
	unique(music.Battle)
	for world = 1, 4 do
		unique(music.ByWorld[world])
		for wave = 1, 20 do
			local run = { Phase = "Playing", RunKind = "Story", World = world, Wave = wave }
			expectEq(music.Select(run, false), music.ByWorld[world], "boss waves keep the world's music")
		end
	end
	for _, map in { 5, 6 } do
		for stage = 1, 3 do
			unique(music.Select({
				Phase = "Playing",
				RunKind = "Raid",
				Map = map,
				Fight = { Index = stage, Phase = stage },
			}, false))
		end
	end
end)

test("The original button, menu, shop, reward and dice hit sounds are never replaced", function()
	local astra: any = require(effects.AstraFeedback)
	local assets: any = require(effects.GameFeedbackAudioAssets)
	local kept = 0
	for key, region in astra do
		local original = key == "LevelUp"
			or key:match("^Ui")
			or key:match("^Market")
			or key:match("^Re[wv]")
			or key:match("^DiceHit")
		if original and not key:match("_%d$") then
			expect(assets[key] ~= region, key)
			kept += 1
		end
	end
	expect(kept >= 40, "kept " .. kept)
	expect(
		astra.WaveStart.generated or assets.WaveStart ~= astra.WaveStart,
		"a code-made cue never replaces an older one"
	)
	expectEq(assets.UiClick.id, 133408410336348)
	for i, id in { 137084730581181, 79178142430899, 123542209920769, 114424909471898 } do
		expectEq(assets["DiceHit" .. i].id, id, "the first game's popcorn hits")
	end
	expectEq(assets.RewardScatter.id, 102331288299447)
	expectEq(assets.RevealSlam1.id, 140331578259705)
end)

test("Every merge has distinct rotating takes and gets heavier with the new pip", function()
	local combat = require(effects.CombatAudioAssets)
	local count = 0
	for key in regions do
		local id = key:match("^(%u%d%d)%.fire$")
		if not id then
			continue
		end
		count += 1
		local previous = 0
		expectEq(cues.Region(id, "merge", {}), id .. ".merge")
		for pip = 1, 7 do
			local name = "Mix/" .. cues.Region(id, "merge", { audioPips = pip })
			local r = combat[name]
			expect(r.generated and r.gain > previous, name)
			expectEq(r.takes, 3)
			expect(combat[name .. "_2"].start > r.finish)
			expect(combat[name .. "_3"].start > combat[name .. "_2"].finish)
			previous = r.gain
		end
	end
	expectEq(count, 92)
end)
