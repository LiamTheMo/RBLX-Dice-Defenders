-- Keeps the Roll station always streamed in: with StreamingEnabled a phone may not have it loaded, and RollCutscene.Available
-- then fails, so a real roll shows the plain fade (no spin, no sounds). Path = RollCutsceneData.Availability.path.

local StationService = {}

function StationService.Start()
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		local pois = lobby and lobby:WaitForChild("Pois", 30)
		local station = pois and pois:WaitForChild("RollingStation", 30)
		if station and station:IsA("Model") then
			station.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
	end)
end

return StationService
