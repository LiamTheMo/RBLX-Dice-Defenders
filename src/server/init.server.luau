local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

-- Every screen shows the PC layout scaled down; a phone held upright would shrink it to a strip, so sideways only.
-- Set here because each PlayerGui copies it from the server as the player joins.
StarterGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local Loader = require(ReplicatedStorage.Shared.Core.Loader)

-- The live publisher only creates folders that hold scripts, so Services may not
-- exist until the first service ships.
local container = script:FindFirstChild("Services")
if container then
	local services = Loader.LoadChildren(container)
	Loader.Init(services)
	Loader.Start(services)
end
