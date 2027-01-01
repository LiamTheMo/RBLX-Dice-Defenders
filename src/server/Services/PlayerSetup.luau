-- Character setup for every player: name tags and chat bubbles readable from the lobby / match camera (the default 100 stud
-- limit hides them) and no collision between players; also tames the water glare.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local NameTagLogic = require(ReplicatedStorage.Shared.NameTagLogic)

local PlayerSetup = {}

local GROUP = "Players"
local SEE_DISTANCE = 10000 -- studs, chat bubbles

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
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- Controllers/PlayerNameTags draws the tag
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	setGroup(character)
end

function PlayerSetup.Init()
	workspace.Terrain.WaterReflectance = 0.25 -- at 1 the water mirrors the sun as a white glare across the arena
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	-- the place has no BubbleChatConfiguration child by default, so the old lookup found nothing and bubbles kept the 100 stud
	-- limit; create it, and keep bubbles full size at distance (they shrink past MinimizeDistance)
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if not bubbles then
		bubbles = Instance.new("BubbleChatConfiguration")
		bubbles.Parent = TextChatService
	end
	bubbles.Enabled = true
	bubbles.MaxDistance = SEE_DISTANCE
	bubbles.MinimizeDistance = SEE_DISTANCE
	bubbles.AdorneeName = "Head" -- like the name tag; Controllers/PlayerNameTags sets the height above it
	bubbles.TextSize = 20
	bubbles.FontFace = Font.fromEnum(NameTagLogic.Style.Font)
	bubbles.TextColor3 = NameTagLogic.Style.NameColor
	bubbles.BackgroundColor3 = NameTagLogic.Style.StrokeColor
	bubbles.BackgroundTransparency = 0.2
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
