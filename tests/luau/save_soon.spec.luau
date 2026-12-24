-- ProfileService.SaveSoon: a client that triggers saves in a loop costs one write per SAVE_GAP_SECONDS, and the last change is saved.
local clock, waiting = 0, {}
warn = function() end
task = {
	delay = function(seconds, fn)
		table.insert(waiting, { at = clock + seconds, fn = fn })
	end,
	spawn = function(fn, ...)
		fn(...)
	end,
	wait = function() end,
}
local realOs = os
os = {
	clock = function()
		return clock
	end,
	time = realOs.time,
	date = realOs.date,
}

local signal = { Connect = function() end }
local player = { UserId = 7 }
player.Parent = {}
local fakes = {
	RunService = {
		IsStudio = function()
			return true
		end,
	},
	DataStoreService = {}, -- no GetDataStore: the service falls back to its in-memory store
	HttpService = {
		GenerateGUID = function()
			return "guid"
		end,
	},
	Players = {
		PlayerAdded = signal,
		PlayerRemoving = signal,
		GetPlayers = function()
			return { player }
		end,
	},
}
local realGame = game
game = {
	JobId = "test",
	BindToClose = function() end,
	GetService = function(_, name)
		return fakes[name] or realGame:GetService(name)
	end,
}
local Server = realGame:GetService("ServerScriptService").Server
local InMemoryDataStore = require(Server.Infrastructure.InMemoryDataStore)
local writes, stored = 0, nil
local update = InMemoryDataStore.UpdateAsync
function InMemoryDataStore:UpdateAsync(key, transform)
	writes += 1
	stored = update(self, key, transform)
	return stored
end

local function advance(seconds: number)
	clock += seconds
	local due = waiting
	waiting = {}
	for _, job in due do
		if job.at <= clock then
			job.fn()
		else
			table.insert(waiting, job)
		end
	end
end

test("100 requested saves in 10 seconds cost three writes and keep the last change", function()
	local ProfileService = require(Server.Services.ProfileService)
	local spawn = task.spawn
	ProfileService.Init()
	task.spawn = function(fn, ...) -- Start's endless loops are not run; the player load is
		if select("#", ...) > 0 then
			fn(...)
		end
	end
	ProfileService.Start()
	task.spawn = spawn
	local profile = ProfileService.Get(player)
	expect(profile ~= nil, "loaded")
	writes = 0
	for i = 1, 100 do
		profile.Gold = i
		ProfileService.MarkChanged(player)
		ProfileService.SaveSoon(player)
		advance(0.1)
	end
	expectEq(writes, 2, "one write at once, one after the gap")
	advance(ProfileService.SAVE_GAP_SECONDS)
	expectEq(writes, 3, "one trailing write")
	expectEq(stored.Gold, 100, "the last change is in it")
	advance(60)
	expectEq(writes, 3, "nothing left queued")
end)
