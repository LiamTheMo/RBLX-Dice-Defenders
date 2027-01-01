-- The lobby's look, matched to its reference art (Assets/Models/Lobby/v4): clear blue sky, turquoise sea, bright
-- even daylight on the painted textures. Applied at server start over whatever the place file holds, so the look lives in git.
-- Missing effects are created. The sea colour is set here too. BoardView's per-world look restores to these values after a match.

local Lighting = game:GetService("Lighting")

local LightingService = {}

-- *tune*: each class's properties; the first instance of that class is used (and made if absent).
local LOOK = {
	Lighting = {
		-- the lobby's light is baked into its textures: a high ambient shows them as painted, the low sun only adds shape
		Ambient = Color3.fromRGB(222, 215, 225),
		OutdoorAmbient = Color3.fromRGB(222, 215, 225),
		Brightness = 0.8,
		ColorShift_Top = Color3.fromRGB(16, 8, 0),
		EnvironmentDiffuseScale = 0,
		EnvironmentSpecularScale = 0,
		ClockTime = 14,
	},
	Atmosphere = {
		Density = 0.2,
		Offset = 0.1,
		Color = Color3.fromRGB(200, 230, 255),
		Decay = Color3.fromRGB(125, 182, 238),
		Glare = 0,
		Haze = 0.5,
	},
	ColorCorrectionEffect = {
		Saturation = 0.04,
		Contrast = 0.04,
		Brightness = 0,
		TintColor = Color3.fromRGB(255, 252, 246), -- the arena maps carry their own tint (attributes, BoardView)
	},
	BloomEffect = { Intensity = 0.4, Size = 30, Threshold = 1.6 },
	SunRaysEffect = { Intensity = 0.02, Spread = 0.5 },
}

-- The turquoise sea of the lobby art (*tune*). Every water part of the
-- lobby and the arena maps used the old navy, so any part named *Water* still wearing it is recoloured.
local WATER = Color3.fromRGB(14, 134, 182)
local OLD_WATER = { Color3.fromRGB(7, 35, 91), Color3.fromRGB(14, 70, 160), Color3.fromRGB(25, 120, 215) } -- the navy and earlier blues

local function recolour(root: Instance?)
	if root == nil then
		return
	end
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") and part.Name:find("Water") and table.find(OLD_WATER, part.Color) then
			part.Color = WATER
		end
	end
end

function LightingService.Start()
	workspace.Terrain.WaterColor = WATER
	local lobby = workspace:FindFirstChild("Lobby_v3")
	local sea = lobby and lobby:FindFirstChild("Water") and lobby.Water:FindFirstChild("Map_Water")
	if sea and sea:IsA("BasePart") then
		sea.Color = WATER
		sea.Transparency = 0
	end
	recolour(lobby)
	recolour(game:GetService("ReplicatedStorage"):FindFirstChild("Maps"))
	for class, props in LOOK do
		local target = if class == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(class)
		if target == nil then
			target = Instance.new(class)
			target.Parent = Lighting
		end
		for prop, value in props do
			target[prop] = value
		end
	end
end

return LightingService
