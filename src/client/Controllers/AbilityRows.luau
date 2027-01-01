-- The ability lines of a die (Shared/PipAbilities.rows), drawn the same way in the Bag and in the in-match die card. Two groups with a
-- heading each: what the player presses (SKILL, ULT: gold, on top) and what works by itself (HIT, PASSIVE, EVO, BOND); MERGE comes last.
-- A row = its icon and label in the ability's colour on a plate that fades to dark, one short line with every value in green, and an AOE
-- mark or a padlock with what is missing.
--   AbilityRows.draw(parent, rows, { Width, Size, Z, Gap? }) -> height
--   row.Look = { icon, colour } draws a line that is no ability (the Bag's items); its Kind is then "merge" (no heading).
--   row.On == false dims the row; row.Need ("3 PIPS") then says what is missing, in place of the AOE mark.
local TextService = game:GetService("TextService")

local PipText = require(game:GetService("ReplicatedStorage").Shared.PipText)
local SharedSprites = require(script.Parent.SharedSprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local ICON = SharedSprites.Ability
local INK, PLATE = Color3.fromRGB(14, 16, 30), Color3.fromRGB(24, 25, 34)
local SOFT, DIM = Color3.fromRGB(186, 190, 210), Color3.fromRGB(150, 150, 168)
local DIM_GREEN = "#6FA57B"
local NARROW = 450 -- under this width the label stands under its icon, so the line keeps its room
local FONT = Enum.Font.FredokaOne

local AbilityRows = {}

AbilityRows.Look = table.freeze({
	hit = { ICON.Hit, Color3.fromRGB(206, 214, 236) },
	skill = { ICON.Passive, Color3.fromRGB(88, 226, 226) },
	ult = { ICON.Ult, Color3.fromRGB(255, 196, 66) },
	merge = { ICON.Merge, Color3.fromRGB(150, 236, 120) },
	bond = { ICON.Bond, Color3.fromRGB(255, 132, 200) },
	evo1 = { ICON.Evo, Color3.fromRGB(198, 142, 255) },
	evo2 = { ICON.Evo, Color3.fromRGB(198, 142, 255) },
})
local PRESSED = { ICON.Skill, Color3.fromRGB(255, 196, 66) } -- a `skill` slot the player presses
local GROUPS = {
	{ Kind = "skill", Icon = ICON.Press, Title = "SKILL", Note = "you press it", Color = Color3.fromRGB(255, 196, 66) },
	{
		Kind = "passive",
		Icon = ICON.Passive,
		Title = "PASSIVE",
		Note = "works by itself",
		Color = Color3.fromRGB(88, 226, 226),
	},
	{ Kind = "merge" }, -- its label says it all
}

local function image(parent, name: string, id: string, size: number, z: number, props)
	props.Name, props.Image, props.BackgroundTransparency, props.ZIndex = name, id, 1, z
	props.ScaleType, props.Size = Enum.ScaleType.Fit, UDim2.fromOffset(size, size)
	return make("ImageLabel", props, parent)
end

local function label(parent, name: string, text: string, color: Color3, size: number, z: number, props)
	props.Name, props.Text, props.TextColor3, props.TextSize, props.ZIndex = name, text, color, size, z
	props.BackgroundTransparency, props.Font = 1, FONT
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = INK, Thickness = 1.5 }, l)
	return l
end

local function widthOf(text: string, size: number): number
	return math.ceil(TextService:GetTextSize(text, size, FONT, Vector2.new(1e4, 1e4)).X) + 4
end

-- "SKILL  you press it, 45s cooldown", then a line that fades out.
local function heading(parent, group, cooldown: number?, y: number, o, z: number): number
	local size, h = o.Size, math.ceil(o.Size * 1.5)
	local f = make("Frame", {
		Name = "Group_" .. group.Kind,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(o.Width, h),
		ZIndex = z,
	}, parent)
	local at = UDim2.new(0, 0, 0.5, 0)
	image(f, "Icon", group.Icon, h, z, { AnchorPoint = Vector2.new(0, 0.5), Position = at })
	local x, titleW = h + 5, widthOf(group.Title, size)
	local left = Enum.TextXAlignment.Left
	label(f, "Title", group.Title, group.Color, size, z, {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(titleW, h),
		TextXAlignment = left,
	})
	x += titleW + 6
	local note = if cooldown then `{group.Note}, {cooldown}s cooldown` else group.Note
	local noteSize = math.floor(size * 0.82)
	local noteW = widthOf(note, noteSize)
	label(f, "Note", note, SOFT, noteSize, z, {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(noteW, h),
		TextXAlignment = left,
	})
	x += noteW + 8
	if x < o.Width then
		local line = make("Frame", {
			Name = "Line",
			BackgroundColor3 = group.Color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, x, 0.5, 0),
			Size = UDim2.fromOffset(o.Width - x, 2),
			ZIndex = z,
		}, f)
		make("UIGradient", { Transparency = NumberSequence.new(0.3, 1) }, line)
	end
	return h
end

local function drawRow(parent, row, y: number, o, z: number): number
	local size, narrow = o.Size, o.Width < NARROW
	local lineH, pad = math.ceil(size * 1.2), math.floor(size * 0.45)
	local off = row.On == false
	local look = row.Look or (if row.Kind == "skill" and row.Key == "skill" then PRESSED else AbilityRows.Look[row.Key])
	local color = look[2]
	local iconS, labelS = math.ceil(size * 1.65), math.floor(size * (if narrow then 0.78 else 0.9))
	local tagW = if narrow then math.ceil(size * 3.4) else iconS + 5 + widthOf("PASSIVE", labelS)
	local need = if off then row.Need else nil
	local markS = math.ceil(size * 1.55)
	local needS = math.floor(size * 0.82)
	local markW = if need then markS + widthOf(need, needS) elseif row.Aoe then widthOf("AOE", needS) + 4 else 0
	local textW = o.Width - tagW - pad * 3 - (if markW > 0 then markW + pad else 0)
	local wrapped = TextService:GetTextSize(row.Text, size, FONT, Vector2.new(textW, 1e5))
	local tagH = if narrow then iconS + labelS else iconS
	local h = math.max(math.max(1, math.ceil(wrapped.Y / lineH - 0.2)) * lineH + pad * 2, tagH + 6)

	local frame = make("Frame", {
		Name = "Row_" .. row.Key,
		BackgroundColor3 = Color3.new(1, 1, 1), -- the gradient tints it
		BackgroundTransparency = if off then 0.4 else 0,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(o.Width, h),
		ZIndex = z,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color:Lerp(INK, if off then 0.78 else 0.52)),
			ColorSequenceKeypoint.new(0.45, PLATE),
			ColorSequenceKeypoint.new(1, PLATE),
		}),
	}, frame)
	local rim = make("UIStroke", {
		Color = color,
		Thickness = if row.Kind == "skill" then 2 else 1.5,
		Transparency = if off then 0.6 else 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, frame)
	if row.Kind ~= "skill" then -- a pressed skill keeps a full bright rim
		make("UIGradient", { Transparency = NumberSequence.new(0.1, 0.85) }, rim)
	end

	local top = math.floor((h - tagH) / 2)
	image(frame, "Icon", look[1], iconS, z + 1, {
		Position = UDim2.fromOffset(if narrow then pad + math.floor((tagW - iconS) / 2) else pad, top),
		ImageTransparency = if off then 0.45 else 0,
	})
	label(frame, "Tag", row.Label, if off then color:Lerp(INK, 0.35) else color, labelS, z + 2, {
		Position = if narrow then UDim2.fromOffset(pad, top + iconS - 2) else UDim2.fromOffset(pad + iconS + 5, 0),
		Size = if narrow then UDim2.fromOffset(tagW, labelS + 2) else UDim2.fromOffset(tagW - iconS - 5, h),
		TextXAlignment = if narrow then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
	})
	local text = PipText.rich(row.Text, if off then DIM_GREEN else nil)
	label(frame, "Text", text, if off then DIM else UiKit.WHITE, size, z + 1, {
		RichText = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(tagW + pad * 2, 0),
		Size = UDim2.fromOffset(textW, h),
	})
	if need then
		local x = o.Width - pad - markW
		image(frame, "Lock", ICON.Locked, markS, z + 1, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, x, 0.5, 0),
		})
		label(frame, "Need", need, SOFT, needS, z + 1, {
			Position = UDim2.fromOffset(x + markS, 0),
			Size = UDim2.fromOffset(markW - markS, h),
		})
	elseif markW > 0 then -- the burst with AOE written over its foot
		local mark = make("Frame", {
			Name = "Aoe",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -pad, 0.5, 0),
			Size = UDim2.fromOffset(markW, iconS),
			ZIndex = z + 1,
		}, frame)
		image(mark, "Icon", ICON.Aoe, markS, z + 1, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			ImageTransparency = if off then 0.45 else 0,
		})
		label(mark, "Word", "AOE", Color3.fromRGB(255, 224, 150), needS, z + 2, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, needS),
			TextTransparency = if off then 0.4 else 0,
		})
	end
	return h
end

function AbilityRows.draw(parent: Instance, rows: { any }, o: any): number
	local z, gap = o.Z or 1, o.Gap or math.floor(o.Size * 0.35)
	local y = 0
	for _, group in GROUPS do
		local list, cooldown = {}, nil
		for _, row in rows do
			if row.Kind == group.Kind then
				table.insert(list, row)
				cooldown = cooldown or row.Cooldown
			end
		end
		if #list > 0 then
			if group.Title then
				y += heading(parent, group, cooldown, y, o, z) + math.floor(gap / 2)
			end
			for _, row in list do
				y += drawRow(parent, row, y, o, z) + gap
			end
		end
	end
	return math.max(0, y - gap)
end

return AbilityRows
