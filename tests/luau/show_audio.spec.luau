local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local assets = require(controllers.Effects.GameFeedbackAudioAssets)

test("menu shows use distinct full tracks at the protected feedback priority", function()
	local used = { [assets.HologramTeleport.id] = true }
	for _, key in { "MythicTrait", "SecretTrait", "Evolution" } do
		local track = assets[key]
		expect(track.id > 0 and not used[track.id], key)
		expect(not track.start and not track.finish, key)
		expectEq(track.priority, 3, key)
		used[track.id] = true
	end
end)

test("variable show layers share the guarded mono bank and match their visual durations", function()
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
	for i = 1, 5 do
		region("EvolveAbsorb" .. i, 0.25)
	end
	region("HologramTeleport", 0.5)
end)
