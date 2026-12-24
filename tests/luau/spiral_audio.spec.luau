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
__defineModule(controllers.MatchClock.__path, function()
	return {
		Now = function()
			return 0
		end,
		Mult = function()
			return 1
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
		table.insert(voices, voice)
		return voice
	end,
}
local audio = require(effects.CombatAudio)
audio.Preload()

test("Dice bursts use distinct warm voices and gate repeated kills and victims", function()
	audio.Clear()
	local expected = {}
	local warm = #voices
	for _, row in
		{
			{ "M08", "absorb", "M08Absorb" },
			{ "M07", "behead", "M07Behead" },
			{ "S05", "claw", "S05Claw" },
			{ "S05", "queen", "SigS05Queen" },
			{ "S05", "purelove", "SigS05" },
			{ "M07", "heavenfall", "SigM07" },
			{ "L11", "freezeframe", "SigL11" },
			{ "M08", "spiral", "SigM08" },
		}
	do
		for _ = 1, 8 do
			expect(audio.Dice(row[1], "ability", {}, { moveId = row[2] }))
		end
		expected[row[3]] = true
	end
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
			local duration = kits.Ability(kit, ability).CastAt / speed
			audio.Boss("Generic", "Windup", { Id = 1, Ability = ability, CastAt = duration })
			local heard = false
			for _, voice in voices do
				if voice.IsPlaying then
					expectEq(voice.CueName, "LongRise" .. kit)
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

local function count(name)
	local n = 0
	for _, voice in voices do
		if voice.Name == "Combat_" .. bank and (not name or (voice.CueName == name and voice.IsPlaying)) then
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
	for _, name in { "CastTunnelHowl", "BossContactHighwayHag", "HighwayHagPhase2" } do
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
	expectEq(count("LongRiseVoidSeer"), 1)
	audio.Boss("Generic", "Object", record)
	expectEq(count("BossBlockVoidSeer"), 0)
	for _, op in { "hit", "hit", "break" } do
		record.Info.Op = op
		audio.Boss("Generic", "Object", record)
	end
	expectEq(count("BossBlockVoidSeer"), 1)
	expectEq(count("BossBreakVoidSeer"), 1)
	expectEq(count("LongRiseVoidSeer"), 0)
	record.Info = { Cancelled = true }
	audio.Boss("Generic", "Cast", record)
	expectEq(count("CastSingularity"), 0)
	expectEq(cues.BossObject({ Ability = "FrostSeal", Info = { Op = "spawn" } }), "BossBlock")
end)
