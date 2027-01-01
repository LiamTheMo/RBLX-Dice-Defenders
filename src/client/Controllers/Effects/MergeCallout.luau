-- What a die just did, popping up over it: a MERGE shows its name over a dark plate with its result (icon + value, two at most), an ultimate
-- the die's name, bigger and longer, a proc only the plate (a proc's is smaller). DiceWiring asks AbilityText what to say. One short billboard each; nothing is held.
-- Settings: Ability Texts.

local TweenService = game:GetService("TweenService")
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local RISE = 4 -- studs it climbs
local NAME, PLATE, PROC, ULT = 28, 32, 25, 50 -- heights (px)
local DARK = Color3.fromRGB(16, 16, 30)
local WHITE = Color3.new(1, 1, 1)
local MergeCallout = {}

local function text(words: string, size: number, color: Color3, thick: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, size)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = size
	label.Text = words
	label.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Color = DARK
	stroke.Thickness = thick
	stroke.Parent = label
	label.Parent = parent
	return label
end

local function row(parent: Instance, gap: number)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
end

-- The dark plate with the chips on it, `h` px high, `y` px from the top of the billboard.
local function plate(gui: Instance, chips, rim: Color3, y: number, h: number)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, y)
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.Size = UDim2.fromOffset(0, h)
	frame.BackgroundColor3 = DARK
	frame.BackgroundTransparency = 0.12
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = rim
	stroke.Thickness = 2
	stroke.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, math.round(h * 0.3)), UDim.new(0, math.round(h * 0.38))
	pad.Parent = frame
	row(frame, math.round(h * 0.18))
	for i, chip in chips do
		local look = require(script.Parent.AbilityText).Look[chip.look]
		if i > 1 then
			local line = Instance.new("Frame")
			line.Size = UDim2.new(0, 2, 0.55, 0)
			line.BackgroundColor3, line.BackgroundTransparency, line.BorderSizePixel = rim, 0.35, 0
			line.LayoutOrder = i * 3
			line.Parent = frame
		end
		if look.Image then
			local icon = Instance.new("ImageLabel")
			icon.BackgroundTransparency = 1
			icon.Size = UDim2.fromOffset(math.round(h * 0.86), math.round(h * 0.86))
			icon.Image = look.Image
			icon.ScaleType = Enum.ScaleType.Fit
			icon.LayoutOrder = i * 3 + 1
			icon.Parent = frame
		end
		-- a status colour may be dark (Bleed): a step towards white keeps the value bright on the plate
		local label = text(chip.text, math.round(h * 0.78), Color3.fromHex(look.Color):Lerp(WHITE, 0.2), 1.5, frame)
		label.LayoutOrder = i * 3 + 2
	end
	frame.Parent = gui
end

-- name = the merge's name (nil: only the result), color = the die's rarity, cf = the die's frame, size = its size in studs,
-- ult = a star ability (big, no call of its own: the cast has its sound), still = Reduced Motion (no climb, no pop), chips = what it did (AbilityText), proc = a small plate without a sound.
function MergeCallout.Show(
	name: string?,
	color: Color3,
	cf: CFrame,
	size: number,
	still: boolean?,
	chips: { { look: string, text: string } }?,
	proc: boolean?,
	ult: boolean?
)
	if name and name ~= "Bond" and not ult then
		require(script.Parent.GameFeedbackAudio).Play("MergeCall", "sfxVolume", 0.66)
	end
	if not SettingsLogic.get("abilityTexts") then
		return
	end
	local part = Instance.new("Part")
	part.Name = "MergeCallout"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.CFrame = CFrame.new(cf.Position + Vector3.yAxis * size)
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local cam = workspace.CurrentCamera
	local k = if cam and cam.ViewportSize.Y < 500 then 0.7 else 1 -- phones: smaller, as the tap counters
	local any = chips ~= nil and #chips > 0
	local top = if name then math.round((if ult then ULT else NAME) * k) else 0
	local under = if any then math.round((if proc then PROC else PLATE) * k) else 0
	gui.Size = UDim2.fromOffset(math.round(480 * k), top + under + 12) -- 12: room for the outlines
	local root = Instance.new("Frame")
	root.AnchorPoint, root.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	if name then
		local label = text(string.upper(name) .. (if string.match(name, "%p$") then "" else "!"), top, color, 2.5, root)
		label.AnchorPoint, label.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 3)
	end
	if any then
		plate(root, chips, color, top + 7, under)
	end
	gui.Parent = part
	part.Parent = workspace
	local life = if ult then 2.2 elseif proc then 1.1 elseif any then 1.6 else 1.2
	if not still then
		local scale = Instance.new("UIScale")
		scale.Scale = 0.4
		scale.Parent = root
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
		task.delay(life - 0.15, function() -- and shrinks away
			TweenService
				:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
				:Play()
		end)
		TweenService:Create(part, TweenInfo.new(life), { CFrame = part.CFrame + Vector3.yAxis * RISE }):Play()
	end
	task.delay(life, part.Destroy, part)
end

return MergeCallout
