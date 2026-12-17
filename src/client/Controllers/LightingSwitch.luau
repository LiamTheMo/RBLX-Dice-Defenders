--!strict
-- Developer kill-switch for the post-processing look (docs/FLASH_BISECT.md): workspace attribute FxNoLighting = true switches off every
-- Bloom / SunRays / ColorCorrection / DepthOfField / Blur under Lighting and the camera and zeroes the Atmosphere haze; nil restores
-- exactly what was on. Presentation only, client only, never touches gameplay or saved settings.
local Lighting = game:GetService("Lighting")

local LightingSwitch = {}

local POST = { "BloomEffect", "SunRaysEffect", "ColorCorrectionEffect", "DepthOfFieldEffect", "BlurEffect" }
local parked: { [Instance]: { [string]: any } } = {} -- instance -> the properties it had before the switch

local function isPost(i: Instance): boolean
	for _, c in POST do
		if i:IsA(c) then
			return true
		end
	end
	return false
end

local function park(i: Instance)
	if parked[i] then
		return
	end
	if isPost(i) then
		parked[i] = { Enabled = (i :: any).Enabled }
		(i :: any).Enabled = false
	elseif i:IsA("Atmosphere") then
		parked[i] = { Density = i.Density, Haze = i.Haze, Glare = i.Glare }
		i.Density, i.Haze, i.Glare = 0, 0, 0
	end
end

local function apply()
	local on = workspace:GetAttribute("FxNoLighting") == true
	if on then
		for _, root in { Lighting :: Instance, workspace.CurrentCamera } do
			if root then
				for _, i in root:GetChildren() do
					park(i)
				end
			end
		end
	else
		for i, props in parked do
			if i.Parent ~= nil then
				for k, v in props do
					pcall(function()
						(i :: any)[k] = v
					end)
				end
			end
		end
		table.clear(parked)
	end
end

function LightingSwitch.Start()
	workspace:GetAttributeChangedSignal("FxNoLighting"):Connect(apply)
	Lighting.ChildAdded:Connect(function(i)
		if workspace:GetAttribute("FxNoLighting") == true then
			park(i) -- effects a cutscene / boss adds while the switch is on
		end
	end)
	apply()
end

return LightingSwitch
