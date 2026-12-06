-- Characters do not spawn on join: the client's loading screen holds the player until it finishes (or is skipped) and then
-- sends LoadingDone, which spawns the body. A player whose client never reports is spawned after FALLBACK seconds.
-- CharacterAutoLoads is off, so this service also respawns a player after a death.

local Players = game:GetService("Players")

local Net = require(script.Parent.Parent.Infrastructure.Net)

local LoadingService = {}

local FALLBACK = 120 -- seconds (tune): spawn anyway if LoadingDone never arrives
local spawned: { [Player]: boolean } = {}
-- Without a character nothing streams in (StreamingEnabled), so the loading screen's lobby view would be empty: until the
-- body spawns, the server streams the world around the lobby's centre.
local focus = Instance.new("Part")
focus.Name = "LoadingFocus"
focus.Anchored, focus.CanCollide, focus.CanQuery, focus.CanTouch, focus.Transparency = true, false, false, false, 1
focus.Size = Vector3.one
focus.Position = Vector3.new(0, 30, 0)

local function spawn(player: Player)
	if spawned[player] or player.Parent == nil then
		return
	end
	spawned[player] = true
	player.ReplicationFocus = nil
	player:LoadCharacter()
end

local function watch(player: Player)
	if not spawned[player] then
		player.ReplicationFocus = focus
	end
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
					player:LoadCharacter()
				end
			end)
		end
	end)
	task.delay(FALLBACK, spawn, player)
end

function LoadingService.Init()
	Players.CharacterAutoLoads = false
	focus.Parent = workspace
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
