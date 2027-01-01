-- Hit-number counters for things players break by tapping them (TapController): boss objects ("obj" .. id) and boss locks ("lock" .. seat:cell).
-- Set(key, cf, hits, total) shows "Tap hits/total" (hits still needed) or updates one;
-- hits nil or <= 0 removes it. Fixed on-screen pixel size, like the enemy HP bars (phones smaller).
local TapConfig = require(game:GetService("ReplicatedStorage").Shared.TapConfig)
local BossFxData = require(script.Parent.BossFxData)

local HitCounter = {}
local live: { [string]: { part: Part, label: TextLabel } } = {}
local folder: Folder? = nil

local function root(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "HitCounters"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

function HitCounter.Set(key: string, cf: CFrame?, hits: number?, total: number?)
	if not TapConfig.On then
		return
	end
	local entry = live[key]
	if cf == nil or hits == nil or hits <= 0 then
		if entry then
			entry.part:Destroy()
			live[key] = nil
		end
		return
	end
	if entry == nil or entry.part.Parent == nil then
		local part = Instance.new("Part")
		part.Name = "HitCounter"
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		part.Size = Vector3.one * 0.2
		local gui = Instance.new("BillboardGui")
		gui.Adornee = part
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		local cam = workspace.CurrentCamera
		local pk = if cam and cam.ViewportSize.Y < 500 then 0.7 else 1 -- phones: smaller, as the pillar counter and enemy bars
		gui.Size = UDim2.fromOffset(math.round(72 * pk), math.round(26 * pk))
		-- the World 2 pillar counter: dark rounded plate with a light rim round the numbers
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = BossFxData.Counter.Fill
		frame.BackgroundTransparency = 0.05
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = BossFxData.Counter.Edge
		stroke.Thickness = 3
		stroke.Parent = frame
		frame.Parent = gui
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.TextColor3 = BossFxData.Counter.Text
		label.TextStrokeColor3 = BossFxData.Counter.Fill
		label.TextStrokeTransparency = 0.1
		label.Font = Enum.Font.GothamBold
		label.Parent = frame
		if key:sub(1, 4) == "lock" then -- a die the boss has locked: the padlock stands on the plate
			local lock = Instance.new("ImageLabel")
			lock.AnchorPoint, lock.Position = Vector2.new(0.5, 1), UDim2.fromScale(0.5, -0.1)
			lock.Size = UDim2.fromScale(0.6, 1.5)
			lock.BackgroundTransparency = 1
			lock.Image = require(script.Parent.Parent.SharedSprites).Lock.Image
			lock.ScaleType = Enum.ScaleType.Fit
			lock.Parent = gui
			gui.ClipsDescendants = false
		end
		gui.Parent = part
		part.Parent = root()
		entry = { part = part, label = label }
		live[key] = entry
	end
	entry.part.CFrame = cf
	entry.label.Text = ("Tap %d/%d"):format(hits, total or hits)
end

-- fn(key, position) for every counter on screen.
function HitCounter.Each(fn: (string, Vector3) -> ())
	for key, entry in live do
		fn(key, entry.part.Position)
	end
end

function HitCounter.Clear()
	for key, entry in live do
		entry.part:Destroy()
		live[key] = nil
	end
end

return HitCounter
