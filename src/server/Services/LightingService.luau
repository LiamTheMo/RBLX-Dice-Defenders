-- The lobby's look, matched to the loading-screen art (Assets/UI/new/loading menu): deep blue sky and sea, warm sun, vivid
-- colour and a soft glow on the gold. Applied at server start over whatever the place file holds, so the look lives in git.
-- Missing effects are created. The sea colour is set here too. BoardView's per-world look restores to these values after a match.

local Lighting = game:GetService("Lighting")

local LightingService = {}

-- *tune*: each class's properties; the first instance of that class is used (and made if absent).
local LOOK = {
	Lighting = {
		Ambient = Color3.fromRGB(120, 105, 105),
		OutdoorAmbient = Color3.fromRGB(140, 128, 128),
		Brightness = 2.2,
		ColorShift_Top = Color3.fromRGB(255, 215, 150), -- warm sun on the stone
		EnvironmentSpecularScale = 0.6,
		ClockTime = 16,
	},
	Atmosphere = {
		Density = 0.2,
		Offset = 0.2,
		Color = Color3.fromRGB(215, 205, 200),
		Decay = Color3.fromRGB(190, 150, 120),
		Glare = 0,
		Haze = 0.6,
	},
	ColorCorrectionEffect = {
		Saturation = 0.22,
		Contrast = 0.08,
		Brightness = -0.03,
		TintColor = Color3.fromRGB(255, 238, 215),
	},
	BloomEffect = { Intensity = 0.4, Size = 30, Threshold = 1.6 },
	SunRaysEffect = { Intensity = 0.06, Spread = 0.5 },
}

-- The sea of the loading-screen art: a deep saturated blue instead of near-black navy (*tune*). Every water part of the
-- lobby and the arena maps used the old navy, so any part named *Water* still wearing it is recoloured.
local WATER = Color3.fromRGB(45, 150, 238)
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
		sea.Transparency = 0.08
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
