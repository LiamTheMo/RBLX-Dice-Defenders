--!strict
-- Switches off every Bloom / SunRays / ColorCorrection / DepthOfField / Blur under Lighting and the camera while the "Bloom & Lighting"
-- setting is off, or for developers while the workspace attribute FxNoLighting is true (docs/FLASH_BISECT.md; that one also zeroes the
-- Atmosphere haze). Switching back restores exactly what was on. Presentation only, client only.
local Lighting = game:GetService("Lighting")

local SettingsLogic = require(script.Parent.Settings.SettingsLogic) :: any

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

local function developer(): boolean
	return workspace:GetAttribute("FxNoLighting") == true
end

local function off(): boolean
	return developer() or not SettingsLogic.get("lightingEffects")
end

local function park(i: Instance)
	if parked[i] then
		return
	end
	if isPost(i) then
		parked[i] = { Enabled = (i :: any).Enabled }
		(i :: any).Enabled = false
	elseif developer() and i:IsA("Atmosphere") then
		parked[i] = { Density = i.Density, Haze = i.Haze, Glare = i.Glare }
		i.Density, i.Haze, i.Glare = 0, 0, 0
	end
end

local function apply()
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
	if off() then
		for _, root in { Lighting :: Instance, workspace.CurrentCamera } do
			if root then
				for _, i in root:GetChildren() do
					park(i)
				end
			end
		end
	end
end

function LightingSwitch.Start()
	workspace:GetAttributeChangedSignal("FxNoLighting"):Connect(apply)
	Lighting.ChildAdded:Connect(function(i)
		if off() then
			park(i) -- effects a cutscene / boss adds while the switch is on
		end
	end)
	SettingsLogic.onChanged(function(id: string)
		if id == "lightingEffects" then
			apply()
		end
	end)
	apply()
end

return LightingSwitch
