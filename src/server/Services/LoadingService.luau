-- The character spawns the moment the player joins, so the body is already there when the loading screen goes and the camera
-- has nowhere far to fly. LoadingDone from the client says its loading screen is gone: a run that starts on arrival at a reserved
-- server (Duel, Solo, Co-op) waits for it (IsReady / Ready), so nobody is put into a match they cannot see yet.
-- CharacterAutoLoads is off, so this service also respawns a player after a death.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Matchmaking = require(script.Parent.Parent.Config.Matchmaking)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local R6Spawn = require(script.Parent.R6Spawn)

local LoadingService = { Ready = Signal.new() } -- Ready(player): fired once, when their loading screen is gone

local spawned: { [Player]: boolean } = {}
local ready: { [Player]: boolean } = {}

function LoadingService.IsReady(player: Player): boolean
	return ready[player] == true
end

local function markReady(player: Player)
	if ready[player] or player.Parent == nil then
		return
	end
	ready[player] = true
	LoadingService.Ready:Fire(player)
end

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
	task.delay(Matchmaking.ClientLoadSeconds, markReady, player)
	spawn(player)
end

function LoadingService.Init()
	Players.CharacterAutoLoads = false
	Net.Handle("LoadingDone", function(player: Player)
		player:SetAttribute("GameLoaded", true) -- the new-player funnel (Analytics.Steps); markReady also runs on a timeout
		spawn(player)
		markReady(player)
		return true
	end)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		spawned[player], ready[player] = nil, nil
	end)
	for _, player in Players:GetPlayers() do
		spawned[player] = player.Character ~= nil -- already in (Studio): leave them be
		watch(player)
	end
end

return LoadingService
