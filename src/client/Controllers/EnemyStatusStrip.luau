-- Status icon strip above an enemy's name: one Frame inside the enemy's existing health-bar BillboardGui, built the first
-- time a status is active, 4 pooled slots, refreshed 10x/s only while the enemy has status data. Presentation only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyStatus = require(ReplicatedStorage.Shared.EnemyStatus)
local StatusIcons = require(ReplicatedStorage.Shared.StatusIcons)

local EnemyStatusStrip = {}

local ICON = 24 -- px: readable at 844x390 (the health bar shrinks on phones, the icons do not)
local GAP = 2
local CAP = 4
local FADE = 1.5 -- seconds before expiry the icon fades to half
local PERIOD = 0.1
local DARK = Color3.fromRGB(8, 8, 10)
-- Room EnemyView adds above and below the health bar's gui: a BillboardGui clips (never draws or loads) children outside its Size.
EnemyStatusStrip.HEADROOM = ICON + GAP

local function hasArt(image: string?): boolean
	return (tonumber(image and image:match("%d+")) or 0) ~= 0 -- "" and id 0 = not uploaded yet
end

local function build(gui: BillboardGui)
	local strip = Instance.new("Frame")
	strip.Name = "Status"
	strip.AnchorPoint = Vector2.new(0.5, 1)
	strip.Position = UDim2.new(0.5, 0, 0, EnemyStatusStrip.HEADROOM - 2)
	strip.Size = UDim2.new(1, 0, 0, ICON)
	strip.BackgroundTransparency = 1
	strip.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = strip
	local slots = {}
	for i = 1, CAP do
		local chip = Instance.new("Frame")
		chip.Name = "Slot" .. i
		chip.Size = UDim2.fromOffset(ICON, ICON)
		chip.BorderSizePixel = 0
		chip.Visible = false
		chip.LayoutOrder = i
		chip.Parent = strip
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 5)
		corner.Parent = chip
		local stroke = Instance.new("UIStroke")
		stroke.Color = DARK
		stroke.Thickness = 1.5
		stroke.Parent = chip
		local image = Instance.new("ImageLabel")
		image.Name = "Art"
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.Parent = chip
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Glyph"
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.BackgroundTransparency = 1
		glyph.Font = Enum.Font.GothamBlack
		glyph.TextSize = 10
		glyph.TextColor3 = DARK
		glyph.Parent = chip
		local count = Instance.new("TextLabel")
		count.Name = "Count"
		count.AnchorPoint = Vector2.new(1, 1)
		count.Position = UDim2.new(1, 3, 1, 3)
		count.Size = UDim2.fromOffset(12, 12)
		count.BackgroundTransparency = 1
		count.Font = Enum.Font.GothamBlack
		count.TextSize = 12
		count.TextColor3 = Color3.new(1, 1, 1)
		count.ZIndex = 3
		count.Parent = chip
		local countStroke = Instance.new("UIStroke")
		countStroke.Color = DARK
		countStroke.Thickness = 1.5
		countStroke.Parent = count
		slots[i] = { chip = chip, stroke = stroke, image = image, glyph = glyph, count = count }
	end
	return { strip = strip, slots = slots, sig = "" }
end

-- e.st = status data (EnemyStatus.Apply), e.gui = the health-bar BillboardGui. Drops e.st once nothing is active.
function EnemyStatusStrip.Update(e, now: number)
	local clock = os.clock()
	if e.stNext and clock < e.stNext then
		return
	end
	e.stNext = clock + PERIOD
	local list = EnemyStatus.Active(e.st, now, CAP)
	local ui = e.stUi
	if #list == 0 then
		e.st = nil
		if ui and ui.sig ~= "" then
			ui.sig = ""
			ui.strip.Visible = false
		end
		return
	end
	if not ui then
		ui = build(e.gui)
		e.stUi = ui
	end
	local sig = EnemyStatus.Sig(list)
	local changed = sig ~= ui.sig
	if changed then
		ui.sig = sig
		ui.strip.Visible = true
	end
	for i, slot in ui.slots do
		local s = list[i]
		if not s then
			if changed then
				slot.chip.Visible = false
			end
			continue
		end
		if changed then
			local icon = StatusIcons[s.id]
			local art = hasArt(icon.Image)
			slot.chip.Visible = true
			slot.chip.BackgroundColor3 = Color3.fromHex(icon.Color)
			slot.image.Image = if art then icon.Image else ""
			slot.image.Visible = art
			slot.stroke.Enabled = not art -- the art has its own outline
			slot.glyph.Text = icon.Glyph
			slot.glyph.Visible = not art
			slot.count.Text = if s.n then tostring(s.n) else ""
		end
		local t = if s.left and s.left < FADE then 0.5 * (1 - s.left / FADE) else 0
		slot.chip.BackgroundTransparency = if slot.image.Visible then 1 else t
		slot.image.ImageTransparency = t
		slot.glyph.TextTransparency = t
	end
end

return EnemyStatusStrip
