-- The lobby's walk-up spots that open a menu: the Trait altar, the Evolution shrine, the leaderboard's reward chest (an invisible
-- stand on each) and the Rewards NPC. The client draws their names and rings and opens the menus (TraitNpc, Lobby).

local Players = game:GetService("Players")

local EvolverDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EvolverDefs"))

local REWARDS_NAME = "RewardsNpc" -- the client adds its hologram (TraitNpc)
local REWARDS_SPOT = Vector3.new(-29, 0, -54) -- on the plaza across from the update pedestal, facing the bridge (-Z)
-- Lobby props that open a menu when a player walks up. Each gets an invisible stand (a Model named Name with a HumanoidRootPart,
-- so the client finds it like the Rewards NPC). Spot = a place on the floor instead of a prop; Out = studs in front of the prop's middle; Radius = studs around it that count as "there", read by the client.
local STANDS = {
	{
		Name = "TraitNpc",
		Prop = "TraitAltar",
		Radius = 11.5,
		Prompt = "TraitPrompt",
		Object = "Trait Reroll",
		Action = "Reroll Traits",
	},
	{
		Name = EvolverDefs.Name,
		Prop = "EvoShrine",
		Radius = 11.5,
		Prompt = EvolverDefs.Prompt,
		Object = "Evolver",
		Action = "Evolve Dice",
	},
	-- pays the closed Top Waves season (BoardRewards menu)
	{
		Name = "LeaderboardNpc",
		Prop = "RewardChest",
		Radius = 8,
		Prompt = "BoardPrompt",
		Object = "Leaderboard",
		Action = "Season Rewards",
	},
	{
		Name = "GoldMarketNpc",
		Prop = "MerchantB",
		Out = 16,
		Radius = 7,
		Prompt = "GoldMarketPrompt",
		Object = "Gold Market",
		Action = "Shop",
	},
	{
		Name = "RaidMarketNpc",
		Spot = CFrame.lookAt(Vector3.new(127, 21.4, 25.5), Vector3.new(112, 21.4, 27)), -- on the raid terrace, looking at who arrives; the client adds the Hex Emperor
		Radius = 7,
		Prompt = "RaidMarketPrompt",
		Object = "Raid Shop",
		Action = "Shop",
	},
	-- The two of the Odyssey island (Lobby_v3.Odyssey, floor y 17), on either side of its great star, looking at who comes over the bridge;
	-- the client adds King Gilga and Ashtara.
	{
		Name = "UrukMarketNpc",
		Spot = CFrame.lookAt(Vector3.new(-197, 17, 13.5), Vector3.new(-176, 17, -2)),
		Radius = 7,
		Prompt = "UrukMarketPrompt",
		Object = "Odyssey Shop",
		Action = "Shop",
	},
	{
		Name = "UrukRollNpc",
		Spot = CFrame.lookAt(Vector3.new(-197, 17, -19.5), Vector3.new(-176, 17, -4)),
		Radius = 7,
		Prompt = "UrukRollPrompt",
		Object = "Legends of Uruk",
		Action = "Roll",
	},
}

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

local function addPrompt(rig: Model, promptName: string, objectText: string, actionText: string, reach: number)
	local root = rig:FindFirstChild("HumanoidRootPart")
	if root == nil or root:FindFirstChild(promptName) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = promptName
	prompt.ObjectText = objectText
	prompt.ActionText = actionText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- the client draws it
	prompt.Parent = root
	-- the name hologram above the head is drawn by the client (TraitNpc)
end

local function addStand(map: Instance, def)
	local spot = def.Spot
	if spot == nil then
		local prop = map:WaitForChild(def.Prop, 30)
		if not (prop and prop:IsA("PVInstance")) then
			warn("[TraitNpcService] no " .. def.Prop .. " in the lobby")
			return
		end
		local pivot = prop:GetPivot() -- on the floor
		local at = pivot.Position + pivot.LookVector * (def.Out or 0)
		spot = CFrame.lookAt(at, at - Vector3.zAxis) -- the props face the plaza (-Z)
	end
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch = true, false, false, false
	root.Transparency, root.Size = 1, Vector3.one
	root.CFrame = spot + Vector3.yAxis * 3
	root:SetAttribute("Radius", def.Radius)
	local stand = Instance.new("Model")
	stand.Name = def.Name
	root.Parent = stand
	stand.PrimaryPart = root
	addPrompt(stand, def.Prompt, def.Object, def.Action, def.Radius)
	stand.Parent = workspace
end

function TraitNpcService.Start()
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		local map = lobby and lobby:WaitForChild("Map", 30)
		if map == nil then
			return
		end
		for _, def in STANDS do
			task.spawn(addStand, map, def)
		end
		-- The Rewards NPC on the plaza (placed in the place; built here only when it is missing): its prompt opens
		-- the group / like reward menu, the client adds the hologram and ring.
		local rewards = workspace:FindFirstChild(REWARDS_NAME)
		if rewards == nil and workspace:FindFirstChild("Lobby_v3") then
			local hit = workspace:Raycast(REWARDS_SPOT + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
			local ground = if hit then hit.Position.Y else 16
			local at = Vector3.new(REWARDS_SPOT.X, ground + 3, REWARDS_SPOT.Z)
			rewards = buildRig(CFrame.lookAt(at, at - Vector3.zAxis * 10), REWARDS_NAME)
		end
		if rewards and rewards:IsA("Model") then
			addPrompt(rewards, "CommunityPrompt", "Rewards", "Claim Rewards", 8)
		end
	end)
end

return TraitNpcService
