-- The Trait Master: a temporary NPC in the lobby whose proximity prompt opens the Trait Reroll menu (client: TraitNpc / Trait).
-- If the place already has a Model named "TraitNpc" (put one where you want it), that model gets the prompt and nothing is built;
-- otherwise a plain mannequin is built on the plaza beside the Merchant. Replace the mannequin with the final rig later: keep the name.

local Players = game:GetService("Players")

local EvolverDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EvolverDefs"))

local NAME = "TraitNpc"
local PROMPT = "TraitPrompt" -- the client styles prompts by this name (TraitNpc)
local REWARDS_NAME = "RewardsNpc" -- the client adds its hologram (TraitNpc)
local REWARDS_SPOT = Vector3.new(24, 0, 42) -- on the plaza between the two leaderboards, facing the plaza (-Z)
local BOARD_NAME = "LeaderboardNpc" -- pays the closed Top Waves season (client: TraitNpc hologram, BoardRewards menu)
local BOARD_SPOT = Vector3.new(24, 0, 26) -- 16 studs in front of the Rewards NPC so the two rings do not overlap

local TraitNpcService = {}

-- The owner's own avatar: the experience's creator (a group's owner when a group owns it). nil when it cannot be looked up.
local function ownerDescription(): HumanoidDescription?
	local ok, desc = pcall(function()
		local id = game.CreatorId
		if game.CreatorType == Enum.CreatorType.Group then
			id = game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId).Owner.Id
		end
		return Players:GetHumanoidDescriptionFromUserId(id)
	end)
	return if ok then desc else nil
end

local function buildRig(at: CFrame, name: string): Model?
	local desc = ownerDescription()
	if desc == nil then -- fall back to the violet mannequin
		desc = Instance.new("HumanoidDescription")
		desc.HeadColor, desc.TorsoColor = Color3.fromRGB(240, 205, 255), Color3.fromRGB(122, 58, 215)
		desc.LeftArmColor, desc.RightArmColor = desc.HeadColor, desc.HeadColor
		desc.LeftLegColor, desc.RightLegColor = Color3.fromRGB(70, 36, 130), Color3.fromRGB(70, 36, 130)
	end
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or rig == nil then
		warn("[TraitNpcService] could not build the rig: " .. tostring(rig))
		return nil
	end
	rig.Name = name
	rig:PivotTo(at)
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	rig.Parent = workspace
	return rig
end

local function addPrompt(rig: Model, promptName: string?, objectText: string?, actionText: string?)
	local root = rig:FindFirstChild("HumanoidRootPart")
	promptName = promptName or PROMPT
	if root == nil or root:FindFirstChild(promptName) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = promptName
	prompt.ObjectText = objectText or "Trait Reroll"
	prompt.ActionText = actionText or "Reroll Traits"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- the client draws it
	prompt.Parent = root
	-- the name hologram above the head is drawn by the client (TraitNpc)
end

function TraitNpcService.Start()
	task.spawn(function()
		local rig = workspace:FindFirstChild(NAME)
		if rig == nil then
			if workspace:WaitForChild("Lobby_v3", 60) == nil then
				return
			end
			local spot = Vector3.new(68, 0, -6.65) -- plaza beside the Merchant: the owner's circled spot
			local hit = workspace:Raycast(spot + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
			local ground = if hit then hit.Position.Y else 8.16
			local at = CFrame.lookAt(Vector3.new(spot.X, ground + 3, spot.Z), Vector3.new(0, ground + 3, spot.Z)) -- faces the Rolling Station
			rig = buildRig(at, NAME)
		end
		if rig and rig:IsA("Model") then
			addPrompt(rig)
		end
		-- The Rewards NPC between the two leaderboards (placed in the place; built here only when it is missing): its prompt opens
		-- the group / like reward menu, the client adds the hologram and ring.
		local rewards = workspace:FindFirstChild(REWARDS_NAME)
		if rewards == nil and workspace:FindFirstChild("Lobby_v3") then
			local hit = workspace:Raycast(REWARDS_SPOT + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
			local ground = if hit then hit.Position.Y else 8.16
			local at = Vector3.new(REWARDS_SPOT.X, ground + 3, REWARDS_SPOT.Z)
			rewards = buildRig(CFrame.lookAt(at, at - Vector3.zAxis * 10), REWARDS_NAME)
		end
		if rewards and rewards:IsA("Model") then
			addPrompt(rewards, "CommunityPrompt", "Rewards", "Claim Rewards")
		end
		-- The Evolver: opens the Evolve menu. A placeholder rig (attribute Placeholder = true) until the owner models the character;
		-- a Model named EvolverDefs.Name placed in the place wins.
		local evolver = workspace:FindFirstChild(EvolverDefs.Name)
		if evolver == nil and workspace:FindFirstChild("Lobby_v3") then
			local spot = EvolverDefs.Spot
			local hit = workspace:Raycast(spot + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
			local at = Vector3.new(spot.X, (if hit then hit.Position.Y else 8.16) + 3, spot.Z)
			evolver = buildRig(CFrame.lookAt(at, at + Vector3.xAxis * 10), EvolverDefs.Name) -- faces the plaza (+X)
			if evolver then
				evolver:SetAttribute("Placeholder", true)
			end
		end
		if evolver and evolver:IsA("Model") then
			addPrompt(evolver, EvolverDefs.Prompt, "Evolver", "Evolve Dice")
		end
		local board = workspace:FindFirstChild(BOARD_NAME)
		if board == nil and workspace:FindFirstChild("Lobby_v3") then
			local hit = workspace:Raycast(BOARD_SPOT + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
			local at = Vector3.new(BOARD_SPOT.X, (if hit then hit.Position.Y else 8.16) + 3, BOARD_SPOT.Z)
			board = buildRig(CFrame.lookAt(at, at - Vector3.zAxis * 10), BOARD_NAME)
		end
		if board and board:IsA("Model") then
			addPrompt(board, "BoardPrompt", "Leaderboard", "Season Rewards")
		end
	end)
end

return TraitNpcService
