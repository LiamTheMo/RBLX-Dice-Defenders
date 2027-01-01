local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local assets = require(controllers.Effects.GameFeedbackAudioAssets)

test("menu shows use distinct full tracks at the protected feedback priority", function()
	local used = { [assets.HologramTeleport.id] = true }
	for _, key in { "MythicTrait", "SecretTrait", "Evolution" } do
		local track = assets[key]
		expect(track.id > 0 and not used[track.id], key)
		expect(not track.start and not track.finish, key)
		expectEq(track.priority, 3, key)
		expectEq(track.generated == true, key == "Evolution", key .. ": the owner kept the original trait cutscenes")
		expectEq(track.gain, 0.34, key)
		used[track.id] = true
	end
end)

test("show layers keep the original timings and separate the new mono recordings", function()
	local finish = 0
	local function region(key, seconds)
		local cue = assets[key]
		expectEq(cue.id, assets.HologramTeleport.id, key)
		expectNear(cue.start - finish, 0.2, 1e-6, key)
		expectNear(cue.finish - cue.start, seconds, 1e-6, key)
		finish = cue.finish
	end
	region("MythicSparkle", 1.8)
	for i = 1, 3 do
		region("SecretCrackle" .. i, 0.2)
	end
	-- The five replaced slots still precede the original teleport.
	finish += 5 * (0.25 + 0.2)
	region("HologramTeleport", 0.5)
end)

test("the five increasing bead drops use the ordered gains and guards", function()
	local finish = 3 * (0.24 + 0.095) -- the bank starts with three wheel clicks the game no longer plays
	local bank = assets.EvolveAbsorb1.id
	expect(bank ~= assets.HologramTeleport.id)
	local function detail(key, seconds)
		local cue = assets[key]
		expect(cue.generated, key)
		expectEq(cue.id, bank, key)
		expect(cue.gain >= 0.16 and cue.gain <= 0.36, key)
		expectNear(cue.start - finish, 0.24, 1e-4, key)
		expectNear(cue.finish - cue.start, seconds, 0.000012, key)
		finish = cue.finish
	end
	for i = 1, 5 do
		detail("EvolveAbsorb" .. i, 0.25)
	end
end)

test("the trait cutscene sounds stay original, whatever the generated list holds", function()
	for key, id in
		{
			MythicTrait = 78459054017643,
			SecretTrait = 133071016681424,
		}
	do
		expectEq(assets[key].id, id, key)
	end
	for i = 1, 3 do
		expect(not assets["TraitClick" .. i].generated, "TraitClick" .. i)
	end
end)
