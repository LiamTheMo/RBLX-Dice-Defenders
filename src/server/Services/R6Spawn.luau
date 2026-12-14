-- Spawns a player as an R6 rig built from their own avatar (LoadCharacter follows the place's avatar type, so it cannot force R6).
-- Replicates LoadCharacter: Player.Character, StarterCharacterScripts, SpawnLocation. Any failure falls back to LoadCharacter.

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

local R6Spawn = {}

local R6_ROOT_ABOVE_SOLE = 3 -- 2 stud legs + half of the 2 stud torso; the R6 root is the torso

-- Studs from a spawn part's centre up to where the root goes so the feet stand on its top face (pure, tested).
function R6Spawn.rootLift(spawnHeight: number): number
	return spawnHeight / 2 + R6_ROOT_ABOVE_SOLE
end

local function pickSpawn(player: Player): BasePart?
	local fallback: BasePart? = nil
	for _, d in workspace:GetDescendants() do
		if d:IsA("SpawnLocation") and d.Enabled then
			if not d.Neutral and d.TeamColor == player.TeamColor then
				return d
			end
			if d.Neutral and fallback == nil then
				fallback = d
			end
		end
	end
	if fallback then
		return fallback
	end
	local lobby = workspace:FindFirstChild("LobbySpawn", true)
	return if lobby and lobby:IsA("BasePart") then lobby else nil
end

local function build(player: Player): Model
	local ok, desc = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, player.UserId)
	if not ok or desc == nil then
		desc = Instance.new("HumanoidDescription") -- default look: a failed lookup must never block spawning
	end
	return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R6)
end

-- Replacement for player:LoadCharacter(). Yields.
function R6Spawn.load(player: Player)
	local ok, model = pcall(build, player)
	if not ok or player.Parent == nil then
		if player.Parent ~= nil then
			player:LoadCharacter()
		end
		return
	end
	local old = player.Character
	if old then
		old:Destroy()
	end
	model.Name = player.Name
	local scripts = StarterPlayer:FindFirstChild("StarterCharacterScripts")
	for _, child in if scripts then scripts:GetChildren() else {} do
		child:Clone().Parent = model
	end
	local spawn = pickSpawn(player)
	if spawn then
		model:PivotTo(spawn.CFrame * CFrame.new(0, R6Spawn.rootLift(spawn.Size.Y), 0))
	end
	player.Character = model
	model.Parent = workspace
end

return R6Spawn
