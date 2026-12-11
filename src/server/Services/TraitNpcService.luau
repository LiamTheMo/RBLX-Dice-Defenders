-- The Trait Master: a temporary NPC in the lobby whose proximity prompt opens the Trait Reroll menu (client: TraitNpc / Trait).
-- If the place already has a Model named "TraitNpc" (put one where you want it), that model gets the prompt and nothing is built;
-- otherwise a plain mannequin is built on the plaza beside the Merchant. Replace the mannequin with the final rig later: keep the name.

local Players = game:GetService("Players")

local NAME = "TraitNpc"
local PROMPT = "TraitPrompt" -- the client styles prompts by this name (TraitNpc)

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

local function buildRig(at: CFrame): Model?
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
	rig.Name = NAME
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

local function addPrompt(rig: Model)
	local root = rig:FindFirstChild("HumanoidRootPart")
	if root == nil or root:FindFirstChild(PROMPT) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT
	prompt.ObjectText = "Trait Reroll"
	prompt.ActionText = "Reroll Traits"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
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
			rig = buildRig(at)
		end
		if rig and rig:IsA("Model") then
			addPrompt(rig)
		end
	end)
end

return TraitNpcService
