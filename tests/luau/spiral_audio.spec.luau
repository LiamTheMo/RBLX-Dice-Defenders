-- Simulate warm players. Studio checks readiness and actual region playback.
local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local effects = controllers.Effects
local assets = require(effects.CombatAudioAssets)
local cues = require(effects.CombatAudioCueData)
local kits = require(game:GetService("ReplicatedStorage").Shared.BossKits)
local bank = assets.CastHighwayDash.id

local function checkBank(bankId, models, penalties, expected)
	local starts = {}
	local function check(name, length)
		local region = assets[name]
		expectEq(region.id, bankId, name)
		expectNear(region.finish - region.start, length, 0.001, name)
		expect(not starts[region.start], name)
		starts[region.start] = true
	end
	for _, kit in models do
		check("BossSpawn" .. kit, 2.36)
		check("BossDeath" .. kit, 1.83)
		check("Rise" .. kit, 1.4)
		check("LongRise" .. kit, 3.5)
		check("BossContact" .. kit, 0.42)
		check("BossBlock" .. kit, 0.38)
		check("BossBreak" .. kit, 0.84)
		check(kit .. "Phase2", 1.2)
		check(kit .. "Phase3", 1.5)
		local seen = {}
		for _, phase in kits.Kits[kit].Phases do
			for _, ability in phase.Abilities do
				if not seen[ability] then
					seen[ability] = true
					check("Cast" .. ability, 1.32)
					local lead = kits.Ability(kit, ability).CastAt
					local rise = cues.Rise("Generic", "Generic", lead / 2, ability)
					expectEq(rise, (if lead > 2 then "LongRise" else "Rise") .. kit, ability)
					for op, expectedCue in { spawn = false, hit = "BossBlock", ["break"] = "BossBreak" } do
						local record = { Ability = ability, Info = { Op = op } }
						expectEq(cues.BossObject(record), expectedCue or nil, ability)
					end
				end
			end
		end
	end
	for cue, seconds in penalties do
		check(cue, seconds)
	end
	local count = 0
	for _ in starts do
		count += 1
	end
	expectEq(count, expected)
end

test("Spiral Town owns 43 distinct recordings and keeps long warnings at double speed", function()
	checkBank(bank, { "HighwayHag", "CrimsonAcrobat", "VoidSeer" }, {
		HairKnotTighten = 0.6,
		PhantomHatVanish = 0.7,
		EmberTollCollect = 0.7,
		FateStrike = 0.7,
	}, 43)
end)

test("Cursed School and the raid own 58 distinct regions and use the assigned look for phase cues", function()
	local looks = { W4B1 = "AbyssalTide", W4B2 = "BriarSentinel", W4B3 = "SeamShifter", RB1 = "HexEmperor" }
	local models = {}
	for look, model in looks do
		table.insert(models, model)
		expectEq(cues.BossRegion("", "Legacy", { look = look }), model)
	end
	expect(assets.CastTidalSurge.id ~= bank)
	checkBank(assets.CastTidalSurge.id, models, {
		PearlShellExpire = 0.7,
		RootKnotExpire = 0.7,
		LeechBudDue = 0.7,
		SoulIdolExpire = 0.7,
		HexSealDue = 0.7,
		BoneShrineExpire = 0.9,
	}, 58)
end)

local voices = {}
local device = {
	IsA = function(_, class)
		return class == "AudioDeviceOutput"
	end,
}
local service = game.GetService
game.GetService = function(self, name)
	if name == "SoundService" then
		return {
			FindFirstChild = function()
				return device
			end,
		}
	end
	return service(self, name)
end
__defineModule(controllers.Settings.SettingsLogic.__path, function()
	return {
		get = function()
			return 100
		end,
		onChanged = function() end,
	}
end)
local matchSpeed = 1
__defineModule(controllers.MatchClock.__path, function()
	return {
		Now = function()
			return 0
		end,
		Mult = function()
			return matchSpeed
		end,
	}
end)
Content = { fromUri = tostring }
Instance = {
	new = function(class)
		if class == "Wire" then
			return {}
		end
		local voice = { IsReady = true, IsPlaying = false }
		function voice:SetAttribute(key, value)
			self[key] = value
		end
		function voice:Play()
			self.IsPlaying = true
		end
		function voice:Stop()
			self.IsPlaying = false
		end
		function voice:GetPropertyChangedSignal()
			return { Connect = function() end }
		end
		table.insert(voices, voice)
		return voice
	end,
}
local audio = require(effects.CombatAudio)
audio.Preload({ "C01" })
local deckOnly = {}
for _, voice in voices do
	deckOnly[tostring(voice.AudioContent)] = true
end
audio.Preload()

test("the deck's dice load first: the core and their own files, not the bosses' or other dice's", function()
	local function has(key)
		return deckOnly["rbxassetid://" .. assets[key].id] == true
	end
	expect(has("Strike") and has("Mix/C01.fire") and has("Mix/C01.merge"), "core and C01")
	expect(not has("BossSpawnVoidSeer") and not has("Mix/M08.absorb"), "nothing else yet")
	expect(#voices > 100, "the full pass loads the rest")
end)

test("Dice bursts use distinct warm voices and gate repeated kills and victims", function()
	audio.Clear()
	local expected = {}
	local queue, realTask = {}, task
	task = setmetatable({
		defer = function(f, ...)
			table.insert(queue, table.pack(f, ...))
		end,
	}, { __index = realTask })
	local warm = #voices
	for _, row in
		{
			{ "M08", "absorb" },
			{ "M07", "soulcut" },
			{ "S05", "claw" },
			{ "S05", "queen" },
			{ "S05", "purelove" },
			{ "M07", "heavenfall" },
			{ "L11", "freezeframe" },
			{ "M08", "spiral" },
		}
	do
		for _ = 1, 8 do
			expect(audio.Dice(row[1], "ability", {}, { moveId = row[2] }))
		end
		expected["Mix/" .. row[1] .. "." .. row[2]] = true
		if row[2] == "absorb" then
			-- A priority-one accent needs a free basic slot before the seven skills fill the mix.
			expectEq(assets["Mix/M08.absorb"].priority, 1)
			expectEq(#queue, 1, "the repeated kill colours share one deferred burst")
			local job = queue[1]
			job[1](table.unpack(job, 2, job.n))
			table.clear(queue)
		end
	end
	task = realTask
	expectEq(#queue, 0)
	expectEq(#voices, warm)
	for _, voice in voices do
		if voice.IsPlaying then
			expect(expected[voice.CueName], voice.CueName)
			expectEq(voice.TimePosition, assets[voice.CueName].start)
			expectEq(voice.PlaybackSpeed, 1)
			expected[voice.CueName] = nil
		end
	end
	expectEq(next(expected), nil)
	audio.Clear()
end)

test("School and raid warnings keep the full ending at 1x, 2x and 3x", function()
	for ability, kit in
		{
			DrownedShore = "AbyssalTide",
			LotusCannon = "BriarSentinel",
			TrueForm = "SeamShifter",
			CinderArrow = "HexEmperor",
		}
	do
		for _, speed in { 1, 2, 3 } do
			audio.Clear()
			matchSpeed = speed
			local lead = kits.Ability(kit, ability).CastAt
			local duration = lead / speed
			audio.Boss("Generic", "Windup", { Id = 1, Ability = ability, CastAt = lead })
			local heard = false
			for _, voice in voices do
				if voice.IsPlaying then
					expectEq(voice.CueName, cues.AtSpeed("Mix/Warn" .. ability, speed))
					expectEq(voice.PlaybackSpeed, 1)
					expectNear((voice.PlaybackRegion.Max - voice.TimePosition) / voice.PlaybackSpeed, duration, 0.001)
					heard = true
				end
			end
			expect(heard, ability)
			audio.Boss("Generic", "Cast", { Id = 1, Ability = ability, Info = { Cancelled = true } })
			for _, voice in voices do
				expect(not voice.IsPlaying, ability)
			end
		end
	end
end)

matchSpeed = 1

test("Dice that fire on one tick take turns, so the first die never hides the others", function()
	audio.Clear()
	local queue, realTask = {}, task
	task = setmetatable({
		defer = function(f, ...)
			table.insert(queue, table.pack(f, ...))
		end,
	}, { __index = realTask })
	local heard = {}
	for _ = 1, 2 do
		local from = os.clock()
		repeat
		until os.clock() - from > 0.05 -- past the board gap
		for _, id in { "S07", "S06", "S05", "M07" } do
			expect(audio.Dice(id, "fire", {}, {}))
		end
		for _, job in queue do
			job[1](table.unpack(job, 2, job.n))
		end
		table.clear(queue)
		local now = 0
		for _, voice in voices do
			local id = voice.IsPlaying and string.match(voice.CueName, "^Mix/(%u%d%d)%.fire")
			if id then
				heard[id] = true
				now += 1
			end
		end
		expectEq(now, 2)
		audio.Clear()
	end
	for _, id in { "S07", "S06", "S05", "M07" } do
		expect(heard[id], id)
	end
	task = realTask
end)

test("Skills, merges and ultimates keep their tuning at every match rate", function()
	for _, mult in { 1, 2, 3 } do
		matchSpeed = mult
		for _, move in { "lift", "beam", "abduct" } do
			audio.Clear()
			local key = "Mix/S01." .. move .. (if mult == 1 then "" else "@" .. mult)
			expect(audio.Dice("S01", "ability", {}, { moveId = move }))
			local heard = 0
			for _, voice in voices do
				if voice.IsPlaying then
					heard += 1
					expectEq(voice.CueName, key)
					expectEq(voice.PlaybackSpeed, 1)
					expectEq(voice.TimePosition, assets[key].start)
				end
			end
			expectEq(heard, 1)
		end
	end
	audio.Clear()
	matchSpeed = 1
end)

test("A late boss warning and mid-cast rate changes keep the same deadline", function()
	audio.Clear()
	matchSpeed = 2
	audio.Boss("Generic", "Windup", { Id = 7, Ability = "CinderArrow", CastAt = 2.4 })
	for _, mult in { 2, 3, 1 } do
		matchSpeed = mult
		audio.Retime()
		local heard = 0
		for _, voice in voices do
			if voice.IsPlaying then
				heard += 1
				expectEq(voice.PlaybackSpeed, 1)
				expectNear(voice.PlaybackRegion.Max - voice.TimePosition, 2.4 / mult, 0.001)
			end
		end
		expectEq(heard, 1)
	end
	audio.Clear()
end)

local function count(name)
	local n = 0
	for _, voice in voices do
		if (not name and voice.Name == "Combat_" .. bank) or (name and voice.CueName == name and voice.IsPlaying) then
			n += 1
		end
	end
	return n
end

test("Two releases, contacts and phase cues have simultaneous warm players", function()
	audio.Clear()
	local warm = count()
	expect(warm >= 6)
	for id = 1, 2 do
		local record = { Id = id, Ability = "TunnelHowl" }
		audio.Boss("Generic", "Cast", record)
		audio.Boss("Generic", "Impact", record)
		audio.Boss("Generic", "Phase2", { id = id, look = "W3B1" })
	end
	expectEq(count(), warm)
	for _, name in { "Mix/ReleaseTunnelHowl", "Mix/BossContactHighwayHag", "Mix/BossPhase2HighwayHag" } do
		expectEq(count(name), 2, name)
	end
end)

test("Empty strikes and cleanup do not absorb or duplicate the real pip penalty on a shared tick", function()
	audio.Clear()
	for ability, name in { EmberToll = "EmberTollCollect", FateSpiral = "FateStrike" } do
		for _, cells in { {}, { 1 }, { 2 } } do
			audio.Boss("Generic", "State", { Id = 1, Ability = ability, Info = { Op = "strike", Cells = cells } })
			expectEq(count(name), if #cells == 0 then 0 else 1)
		end
	end
	for ability, name in { HairSnare = "HairKnotTighten", HatTrick = "PhantomHatVanish" } do
		local kind = if ability == "HairSnare" then "HairKnot" else "PhantomHat"
		local record = { Id = 2, Ability = ability, Info = { Op = "expire", Kind = kind, Mode = "Persist" } }
		audio.Boss("Generic", "Object", record)
		expectEq(count(name), 0)
		record.Info.TimedOut = true
		audio.Boss("Generic", "Object", record)
		expectEq(count(name), 1)
	end
end)

test("Only player hits block, and breaking a channel cancels its warning and release", function()
	audio.Clear()
	local record = { Id = 3, Ability = "Singularity", Info = { Op = "spawn", Mode = "Cancel" } }
	audio.Boss("Generic", "Windup", record)
	expectEq(count("Mix/WarnSingularity"), 1)
	audio.Boss("Generic", "Object", record)
	expectEq(count("BossBlockVoidSeer"), 0)
	for _, op in { "hit", "hit", "break" } do
		record.Info.Op = op
		audio.Boss("Generic", "Object", record)
	end
	expectEq(count("BossBlockVoidSeer"), 1)
	expectEq(count("BossBreakVoidSeer"), 1)
	expectEq(count("Mix/WarnSingularity"), 0)
	record.Info = { Cancelled = true }
	audio.Boss("Generic", "Cast", record)
	expectEq(count("Mix/ReleaseSingularity"), 0)
	expectEq(cues.BossObject({ Ability = "FrostSeal", Info = { Op = "spawn" } }), "BossBlock")
end)

test("Popcorn hits never cut off another sound", function()
	local feedback = require(effects.GameFeedbackAudio)
	local others = { "UiPop1", "TraitClick1", "EnemyDown", "UiClick" }
	for _, key in others do
		expect(feedback.Play(key, "sfxVolume"), key)
	end
	for i = 1, 8 do
		local from = os.clock()
		repeat
		until os.clock() - from > 0.026 -- past the pop gap
		expect(feedback.Play("DiceHit" .. (i % 4 + 1), "sfxVolume"), "pop " .. i)
	end
	local playing = {}
	for _, voice in voices do
		if voice.IsPlaying then
			playing[voice.CueName] = true
		end
	end
	for _, key in others do
		expect(playing[key], key .. " still plays")
	end
	expect(playing.DiceHit1 and playing.DiceHit2 and playing.DiceHit3 and playing.DiceHit4)
end)

test("A first drop reserves two independent players before starting a shared bank", function()
	local feedback = require(effects.GameFeedbackAudio)
	local score, scene = "FilmScoreS04", "FilmSceneS04"
	local first = #voices + 1
	feedback.PrepareShow(score, scene)
	expectEq(#voices, first + 1)
	voices[first].TimeLength, voices[first + 1].TimeLength = 20, 20
	local owner = {}
	expect(feedback.PlayShow(owner, score, 0))
	expect(feedback.PlayShow(owner, scene, 0))
	expect(voices[first].IsPlaying and voices[first + 1].IsPlaying)
	feedback.StopShow(owner)
	expect(not voices[first].IsPlaying and not voices[first + 1].IsPlaying)
end)
