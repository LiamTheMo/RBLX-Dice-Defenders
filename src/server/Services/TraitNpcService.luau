-- The Trait Master: a temporary NPC in the lobby whose proximity prompt opens the Trait Reroll menu (client: TraitNpc / Trait).
-- If the place already has a Model named "TraitNpc" (put one where you want it), that model gets the prompt and nothing is built;
-- otherwise a plain mannequin is built on the plaza beside the Merchant. Replace the mannequin with the final rig later: keep the name.

local Players = game:GetService("Players")

local NAME = "TraitNpc"
local PROMPT = "TraitPrompt" -- the client styles prompts by this name (TraitNpc)

local TraitNpcService = {}

local function buildRig(at: CFrame): Model?
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor, desc.TorsoColor = Color3.fromRGB(240, 205, 255), Color3.fromRGB(122, 58, 215)
	desc.LeftArmColor, desc.RightArmColor = desc.HeadColor, desc.HeadColor
	desc.LeftLegColor, desc.RightLegColor = Color3.fromRGB(70, 36, 130), Color3.fromRGB(70, 36, 130)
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
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- the client draws it
	prompt.Parent = root
	local tag = Instance.new("BillboardGui") -- name tag above the head
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(220, 44)
	tag.StudsOffset = Vector3.new(0, 3.6, 0)
	tag.AlwaysOnTop = true
	tag.MaxDistance = 60
	tag.Adornee = root
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.Text = "TRAIT REROLL"
	label.TextSize = 26
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(40, 16, 80)
	label.Parent = tag
	tag.Parent = root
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
