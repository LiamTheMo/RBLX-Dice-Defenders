-- Character setup for every player: name tags and chat bubbles readable from the lobby / match camera (the default 100 stud
-- limit hides them) and no collision between players; also tames the water glare.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local PlayerSetup = {}

local GROUP = "Players"
local SEE_DISTANCE = 10000 -- studs

local function setGroup(character: Model)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP
		end
	end
	character.DescendantAdded:Connect(function(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP -- accessories and tools added later
		end
	end)
end

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.NameDisplayDistance = SEE_DISTANCE
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	setGroup(character)
end

function PlayerSetup.Init()
	workspace.Terrain.WaterReflectance = 0.25 -- at 1 the water mirrors the sun as a white glare across the arena
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles then
		bubbles.MaxDistance = SEE_DISTANCE
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			task.spawn(onCharacter, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return PlayerSetup
