-- A cutscene track has one voice. When the engine unloads it between two shows (short of memory), it must be back before the next one.
local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local now, delayed = 100, {}
os = setmetatable({
	clock = function()
		return now
	end,
}, { __index = os })
task = setmetatable({
	delay = function(seconds, callback)
		table.insert(delayed, { at = now + seconds, run = callback })
	end,
	wait = function()
		now += 0.1
	end,
}, { __index = task })
local function pass(seconds)
	now += seconds
	for i = #delayed, 1, -1 do
		if delayed[i].at <= now then
			table.remove(delayed, i).run()
		end
	end
end
__defineModule(controllers.Settings.SettingsLogic.__path, function()
	return {
		get = function()
			return 100
		end,
		onChanged = function() end,
	}
end)
Content = { fromUri = tostring }
NumberRange = {
	new = function(a, b)
		return { Min = a, Max = b }
	end,
}
local voices = {}
Instance = {
	new = function()
		local v = { IsReady = true, IsPlaying = false, TimeLength = 3.7 }
		function v:SetAttribute() end
		function v:Play()
			self.IsPlaying = true
		end
		function v:Stop()
			self.IsPlaying = false
		end
		function v:Destroy()
			voices[self.Name], self.Parent = nil, nil
		end
		function v:GetPropertyChangedSignal(name)
			expectEq(name, "IsReady")
			return {
				Connect = function(_, callback)
					self.changed = callback
				end,
			}
		end
		return setmetatable(v, {
			__newindex = function(self, key, value)
				rawset(self, key, value)
				if key == "Name" then
					voices[value] = self
				end
			end,
		})
	end,
}
local output = {
	IsA = function()
		return true
	end,
}
local service = game.GetService
game.GetService = function(self, name)
	if name == "SoundService" then
		return {
			FindFirstChild = function()
				return output
			end,
		}
	end
	return service(self, name)
end
local feedback = require(controllers.Effects.GameFeedbackAudio)
local TRACK = "Feedback_" .. require(controllers.Effects.GameFeedbackAudioAssets).MythicTrait.id
local function unload()
	local voice = voices[TRACK]
	voice.IsReady = false
	voice.changed()
	return voice
end
local function playsWhole()
	local show = {}
	feedback.PrepareShow("MythicTrait")
	expect(feedback.PlayShow(show, "MythicTrait", 0))
	expect(voices[TRACK].IsPlaying)
	expectEq(voices[TRACK].TimePosition, 0)
	feedback.StopShow(show)
end

test("a cutscene track lost between two shows is loaded again before the second", function()
	feedback.Preload()
	playsWhole()
	pass(60)
	local lost = unload()
	pass(1.1)
	expect(voices[TRACK] ~= lost and voices[TRACK].IsReady, "still unloaded")
	playsWhole()
end)

test("a track lost again right away is reloaded at most every 15 seconds", function()
	local lost = unload()
	pass(5)
	expectEq(voices[TRACK], lost)
	pass(11)
	expect(voices[TRACK] ~= lost and voices[TRACK].IsReady, "never came back")
end)

test("a track that comes back by itself keeps its voice", function()
	pass(60)
	local voice = unload()
	voice.IsReady = true
	pass(20)
	expectEq(voices[TRACK], voice)
end)
