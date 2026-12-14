-- The character spawns the moment the player joins, so the body is already there when the loading screen goes and the camera
-- has nowhere far to fly. LoadingDone from the client is kept as a harmless second trigger.
-- CharacterAutoLoads is off, so this service also respawns a player after a death.

local Players = game:GetService("Players")

local Net = require(script.Parent.Parent.Infrastructure.Net)
local R6Spawn = require(script.Parent.R6Spawn)

local LoadingService = {}

local spawned: { [Player]: boolean } = {}

local function spawn(player: Player)
	if spawned[player] or player.Parent == nil then
		return
	end
	spawned[player] = true
	R6Spawn.load(player)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		-- Everyone arrives facing the way the spawn faces (down the dock towards the island), whatever the engine picks.
		local spawnPoint = workspace:FindFirstChild("LobbySpawn", true)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if spawnPoint and spawnPoint:IsA("BasePart") and root then
			character:PivotTo(CFrame.new(root.Position) * spawnPoint.CFrame.Rotation)
		end
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.Died:Once(function()
				task.wait(Players.RespawnTime)
				if player.Parent ~= nil then
					R6Spawn.load(player)
				end
			end)
		end
	end)
	spawn(player)
end

function LoadingService.Init()
	Players.CharacterAutoLoads = false
	Net.Handle("LoadingDone", function(player: Player)
		spawn(player)
		return true
	end)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		spawned[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		spawned[player] = player.Character ~= nil -- already in (Studio): leave them be
		watch(player)
	end
end

return LoadingService
