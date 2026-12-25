--!strict
-- The small die icons on a Patchwork: which dice are sewn into it (snapshot Board[cell].Sw, newest first).
local Sprites = require(script.Parent.Parent.Sprites) :: any

local SewnBadge = {}

local THREAD = Color3.fromHex("#FF4FA3")
local STUDS = 1.7

function SewnBadge.Set(part: BasePart, sewn: { string }?)
	local old = part:FindFirstChild("Sewn")
	if old then
		old:Destroy()
	end
	if sewn == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sewn"
	gui.Size = UDim2.fromScale(STUDS * #sewn, STUDS)
	gui.StudsOffset = Vector3.new(0, -1.9, 3) -- at the die's front foot, towards the camera
	gui.LightInfluence = 0
	gui.MaxDistance = 250
	for i, id in sewn do
		local cell = Instance.new("Frame")
		cell.Size = UDim2.fromScale(0.9 / #sewn, 0.9)
		cell.Position = UDim2.fromScale((i - 0.5) / #sewn, 0.5)
		cell.AnchorPoint = Vector2.new(0.5, 0.5)
		cell.BackgroundColor3 = Color3.new()
		cell.BackgroundTransparency = 0.25
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = cell
		local stroke = Instance.new("UIStroke")
		stroke.Color = THREAD
		stroke.Thickness = 2
		stroke.Parent = cell
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromScale(0.86, 0.86)
		icon.Position = UDim2.fromScale(0.07, 0.07)
		icon.Image = Sprites.Dice[Sprites.DieArt[id] or ""] or ""
		icon.Parent = cell
		cell.Parent = gui
	end
	gui.Parent = part
end

return SewnBadge
