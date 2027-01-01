-- Exercise the snapshot-to-voice path without a raid attempt. Studio covers
-- the real AudioDeviceOutput, positional emitters and the map's lifetime.
local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local effects = controllers.Effects
local now, speed, heartbeat, changed = 0, 1
local values = { reducedMotion = true, masterVolume = 100, sfxVolume = 100 }
local service = game.GetService
game.GetService = function(self, name)
	if name == "RunService" then
		return {
			Heartbeat = {
				Connect = function(_, callback)
					heartbeat = callback
					return {
						Disconnect = function()
							heartbeat = nil
						end,
					}
				end,
			},
		}
	end
	return service(self, name)
end
__defineModule(controllers.MatchClock.__path, function()
	return {
		Now = function()
			return now
		end,
		Mult = function()
			return speed
		end,
	}
end)
__defineModule(controllers.Settings.SettingsLogic.__path, function()
	return {
		get = function(key)
			return values[key]
		end,
		onChanged = function(callback)
			changed = callback
			return function()
				changed = nil
			end
		end,
	}
end)
__defineModule(effects.FxLib.__path, function()
	local function noop() end
	return { Run = noop, Part = noop, Release = noop, Warm = noop }
end)
__defineModule(effects.FxMeshes.__path, function()
	return { VolFire = { Size = Vector3.zero } }
end)
workspace = {}
CFrame = { new = function() end }
Content = { fromUri = tostring }
local players = {}
Instance = {
	new = function(class)
		if class ~= "AudioPlayer" then
			return {}
		end
		local p = { IsReady = true, IsPlaying = false, starts = 0 }
		function p:Play()
			self.starts += 1
			self.IsPlaying = true
		end
		function p:Stop()
			self.IsPlaying = false
		end
		function p:GetPropertyChangedSignal()
			return {
				Connect = function()
					return { Disconnect = function() end }
				end,
			}
		end
		table.insert(players, p)
		return p
	end,
}
local audio = require(effects.BurnAudio)
local fx = require(effects.BurnFx)
local function setup()
	now, speed = 0, 1
	fx.Clear()
	table.clear(players)
	local route, close = audio.Attach({})
	route({})
	local voices = {}
	for _, p in players do
		voices[p.Name] = p
	end
	return voices, close
end
local function sync(snapshot)
	fx.Sync(snapshot, function()
		return Vector3.zero
	end)
end

test("both boards share one crackle, one ignition and only the confirmed endings", function()
	local p, close = setup()
	sync({})
	local fire = { C = 1, Id = 2 }
	local two = { Burn = { fire }, PartnerBurn = { fire } }
	sync(two)
	sync(two)
	expectEq(p.BurnLoop.starts, 1)
	expectEq(p.BurnIgnite.starts, 1)
	-- Same cell immediately catches fire again, while its partner is doused.
	local again = {
		Burn = { { C = 1, Id = 3 } },
		BurnEnded = { { C = 1, Id = 2, Result = "PipLost" } },
		PartnerBurnEnded = { { C = 1, Id = 2, Result = "Douse" } },
	}
	sync(again)
	sync(again)
	expectEq(p.BurnLoop.starts, 1)
	expectEq(p.BurnIgnite.starts, 2)
	expectEq(p.BurnPipLost.starts, 1)
	expectEq(p.BurnDouse.starts, 1)
	sync({})
	expect(not p.BurnLoop.IsPlaying)
	expectEq(p.BurnPipLost.starts, 1)
	expectEq(p.BurnDouse.starts, 1)
	fx.Clear()
	for _, voice in players do
		expect(not voice.IsPlaying)
	end
	close()
end)

test("late join, deadline, speed, reset, mute and cancellation keep the warning scoped", function()
	local p, close = setup()
	local fire = { C = 3, Id = 4, H = true, At = 5.6 }
	sync({ Burn = { fire } })
	expectEq(p.BurnIgnite.starts, 0)
	expectEq(p.BurnWarn.starts, 0)
	now, speed = 4.1, 2
	heartbeat()
	expectEq(p.BurnWarn.starts, 1)
	expectEq(p.BurnWarn.PlaybackSpeed, 1)
	expectNear(p.BurnWarn.TimePosition, 2.98 - 1.5 / 2, 0.0001)
	now, speed = 4.65, 3
	heartbeat()
	expectEq(p.BurnWarn.starts, 1)
	expectEq(p.BurnWarn.PlaybackSpeed, 1)
	expectNear(p.BurnWarn.TimePosition, 2.98 - 0.95 / 3, 0.0001)
	fire.At = 12
	sync({ Burn = { fire } })
	expect(not p.BurnWarn.IsPlaying)
	values.sfxVolume = 0
	changed("sfxVolume")
	expect(not p.BurnLoop.IsPlaying)
	now = 11
	heartbeat()
	expect(not p.BurnWarn.IsPlaying)
	values.sfxVolume = 100
	changed("sfxVolume")
	expect(p.BurnLoop.IsPlaying and p.BurnWarn.IsPlaying)
	sync({ BurnEnded = { { C = 3, Id = 4, Result = "Douse" } } })
	expect(not p.BurnWarn.IsPlaying)
	expectEq(heartbeat, nil)
	expectEq(p.BurnDouse.starts, 1)
	close()
	expectEq(changed, nil)
end)
