-- Gateway for client-only funnel moments (menu opened, product prompted). The key is allowlisted by RemoteGuard
-- (Analytics.IsClientKey) and mapped to a fixed funnel step by Analytics.Client; nothing else comes from the client.
local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)

local TelemetryService = {}

function TelemetryService.Init()
	Net.Handle("Telemetry", function(player: Player, key: string)
		Analytics.Client(player, key)
		return true
	end)
end

return TelemetryService
