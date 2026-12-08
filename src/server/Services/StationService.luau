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
		local portal = pois and pois:WaitForChild("PlayPortal", 30) -- the walk-in Play trigger needs the arch loaded too
		if portal and portal:IsA("Model") then
			portal.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			local face = portal:FindFirstChild("PlayPortal_PortalBack", true) -- the portal itself is solid: walking into it opens Play (Lobby.watchZones)
			if face and face:IsA("BasePart") then
				face.CanCollide = true
			end
		end
	end)
end

return StationService
