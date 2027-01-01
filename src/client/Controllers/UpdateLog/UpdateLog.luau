-- Update Log menu: the releases as picture cards on the left; the chosen one on the right: its picture with the title on it, then one
-- card per change (dice, traits and rewards as cells, other changes as lines). Content lives in UpdateLogData.
-- UpdateLog.new(parent, { hud = LobbyHud }) -> SimpleMenu (:Open :Close :Toggle :IsOpen :Destroy).

local TextService = game:GetService("TextService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RarityCell = require(script.Parent.Parent.RarityCell)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local BossPortraits = require(script.Parent.Parent.BossPortraitSprites)
local PlaySprites = require(script.Parent.Parent.Play.PlaySprites)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local UiKit = require(script.Parent.Parent.UiKit)
local Data = require(script.Parent.UpdateLogData)
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))

local make = UiKit.make
local W, H = 1140, 580
local LEFT_W, GAP = 262, 14
local ROW_H = 104 -- a release card on the left
local PAD = 16 -- inside a change's card
local ACCENT = { -- a change's colour, by what it lists
	Text = Color3.fromRGB(255, 191, 51),
	Notes = Color3.fromRGB(90, 170, 255),
	Dice = Color3.fromRGB(190, 110, 255),
	Traits = Color3.fromRGB(190, 110, 255),
	Weapons = Color3.fromRGB(190, 110, 255),
	Enemies = Color3.fromRGB(255, 95, 80),
	Items = Color3.fromRGB(80, 215, 120),
	Codes = Color3.fromRGB(80, 215, 120),
}
local PANEL = Color3.fromRGB(29, 28, 30)
local GOLD = Color3.fromRGB(255, 191, 51)
local SOFT = Color3.fromRGB(190, 190, 196)
local BODY = Color3.fromRGB(222, 222, 230)
local CELL, CGAP = 110, 26 -- the glow reaches 16 px past a cell

local function panel(parent, x, y, w, h, z)
	return Chrome.panel(parent, {
		BackgroundColor3 = PANEL,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = z,
	})
end

local function scroller(parent, z, x, y, w, h)
	local s = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = z,
	}, parent)
	Chrome.scrollBar(s)
	return s
end

-- A trait cell in the reward-cell look: the rarity's colour (glow, stripes, rim), the trait icon, its tag top left and its name underneath.
local function traitCell(parent, item, x, y, z, n)
	local def = TraitDefs.ById[item.Id]
	local col = Parts.RarityColor[def and def.Rarity or "Common"] or Parts.RarityColor.Common
	local glow = RarityCell.glow(parent, col, 0, z)
	glow.Position, glow.Size = UDim2.fromOffset(x - 16, y - 16), UDim2.fromOffset(CELL + 32, CELL + 32)
	local cell = panel(parent, x, y, CELL, CELL, z + 1)
	RarityCell.apply(cell, col, 14, n * 0.2, 3)
	if item.Tag then
		Parts.text(cell, {
			Text = item.Tag,
			TextSize = 22,
			TextColor3 = GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(8, 4),
			Size = UDim2.fromOffset(CELL - 16, 24),
			ZIndex = z + 3,
		}, 2)
	end
	local icon = TraitVisual.Create(cell, UDim2.fromOffset(25, 20), UDim2.fromOffset(60, 60), z + 3)
	TraitVisual.Set(icon, item.Id)
	local name = Parts.text(cell, {
		Text = def and def.Name or item.Id,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(6, CELL - 28),
		Size = UDim2.fromOffset(CELL - 12, 24),
		ZIndex = z + 3,
	}, 2)
	Parts.fit(name, CELL - 14, 20, 8)
end

-- Every reward-style cell goes through here so a "NEW" tag looks the same on all of them (gold, as on the trait cells).
local function chipCell(parent, chip, x, y, z, n)
	local cell, amount = RewardCell.Build(parent, chip, x, y, CELL, z, n, true)
	if chip.Text == "NEW" then
		amount.TextColor3 = GOLD
	end
	return cell
end

-- An enemy cell in the reward-cell look, tinted by its class, with the enemy's portrait image.
local function enemyCell(parent, item, x, y, z, n)
	local cell = chipCell(
		parent,
		{ Kind = "Enemy", Id = item.Id, Label = item.Name, Tone = item.Tone, Text = item.Tag or "" },
		x,
		y,
		z,
		n
	)
	local portrait = BossPortraits[item.Id]
	if portrait then
		cell.Icon.Image = portrait.Image
		if portrait.Offset and portrait.RectSize then
			cell.Icon.ImageRectOffset = portrait.Offset
			cell.Icon.ImageRectSize = portrait.RectSize
		end
	else
		Parts.text(cell, {
			Text = "ART\nSOON",
			TextSize = 16,
			TextColor3 = SOFT,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.fromOffset(15, 30),
			Size = UDim2.fromOffset(CELL - 30, 45),
			ZIndex = z + 4,
		}, 1)
	end
end

local function corner(inst, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end

-- A black fade over a picture, so the words on it can be read. at = the UIGradient's keys.
local function fade(parent, z: number, r: number, rotation: number, at)
	local f = make("Frame", {
		Name = "Fade",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
	}, parent)
	corner(f, r)
	make("UIGradient", { Rotation = rotation, Transparency = at }, f)
end

local function build(root, Z)
	local left = panel(root, 0, 0, LEFT_W, H, Z + 1)
	local list = scroller(left, Z + 2, 10, 10, LEFT_W - 20, H - 20)
	local RW = W - LEFT_W - GAP
	local body = scroller(root, Z + 2, LEFT_W + GAP, 0, RW, H)
	local bw = RW - 16 -- the scrollbar takes the right 16 px
	local rows = {}

	local function text(
		parent,
		str: string,
		size: number,
		color: Color3,
		x: number,
		y: number,
		w: number,
		z: number,
		stroke: number?
	)
		return Parts.text(parent, {
			Text = str,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, math.ceil(size * 1.25)),
			ZIndex = z,
		}, stroke or 2)
	end
	-- A wrapped paragraph; returns its height.
	local function para(parent, str: string, x: number, y: number, w: number, z: number): number
		local h = math.ceil(TextService:GetTextSize(str, 20, Enum.Font.FredokaOne, Vector2.new(w - 6, 1e5)).Y) + 4
		local label = text(parent, str, 20, BODY, x, y, w, z)
		label.TextWrapped = true
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Size = UDim2.fromOffset(w, h)
		return h
	end
	local function picture(parent, banner, x: number, y: number, w: number, h: number, z: number, r: number)
		local img = make("ImageLabel", {
			Name = "Picture",
			BackgroundTransparency = 1,
			Image = banner.Image,
			ScaleType = Enum.ScaleType.Crop,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			ZIndex = z,
		}, parent)
		corner(img, r)
		return img
	end
	-- A grid of cells from (PAD, y); returns its height. put(item, x, y, n) draws one.
	local function cells(items, y: number, put): number
		local cols = math.max(1, math.floor((bw - 2 * PAD - 8 + CGAP) / (CELL + CGAP)))
		for n, item in items do
			put(
				item,
				PAD + 8 + ((n - 1) % cols) * (CELL + CGAP),
				y + 12 + math.floor((n - 1) / cols) * (CELL + CGAP),
				n
			)
		end
		return 12 + math.ceil(#items / cols) * (CELL + CGAP)
	end

	-- One change: a card with a coloured edge, its heading, its words (beside its picture when it has one) and its cells or lines.
	local function change(sec, y: number): number
		local z = Z + 3
		local card = panel(body, 4, y, bw - 8, 10, z)
		local color = ACCENT[sec.Kind] or GOLD
		local edge = make("Frame", {
			Name = "Edge",
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(PAD, PAD),
			Size = UDim2.fromOffset(6, 28),
			ZIndex = z + 1,
		}, card)
		corner(edge, 3)
		local banner = sec.Banner and PlaySprites[sec.Banner]
		local inner = bw - 8 - 2 * PAD
		local picW = if banner then math.floor(inner * 0.42) else 0
		local picH = if banner then math.round(picW * banner.Size.Y / banner.Size.X) else 0
		local wordsW = inner - (if banner then picW + PAD else 0)
		local title = text(card, sec.Title, 27, Color3.new(1, 1, 1), PAD + 16, PAD - 3, wordsW - 16, z + 1, 3)
		title.TextSize = Parts.fitSize(sec.Title, wordsW - 20, 27, 16)
		local h = PAD + 40
		if sec.Desc then
			h += para(card, sec.Desc, PAD, h, wordsW, z + 1) + 6
		end
		if banner then
			local pic = picture(card, banner, bw - 8 - PAD - picW, PAD, picW, picH, z + 1, 10)
			make("UIStroke", { Color = color, Thickness = 2 }, pic)
			h = math.max(h, PAD + picH + 8)
		end
		if sec.Kind == "Notes" then
			for _, line in sec.Items do
				local dot = make("Frame", {
					Name = "Dot",
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(PAD + 4, h + 9),
					Rotation = 45,
					Size = UDim2.fromOffset(8, 8),
					ZIndex = z + 1,
				}, card)
				corner(dot, 2)
				h += para(card, line, PAD + 24, h, inner - 24, z + 1) + 6
			end
		elseif sec.Kind == "Codes" then
			for _, entry in sec.Items do
				text(card, `Code: {entry.Code}`, 26, GOLD, PAD, h, inner, z + 1)
				h += 36 + cells(entry.Rewards, h + 36, function(chip, x, cy, n)
					chipCell(card, chip, x, cy, z + 1, n)
				end)
			end
		elseif sec.Kind ~= "Text" then
			h += cells(sec.Items, h, function(item, x, cy, n)
				if sec.Kind == "Traits" then
					traitCell(card, item, x, cy, z + 1, n)
				elseif sec.Kind == "Enemies" then
					enemyCell(card, item, x, cy, z + 1, n)
				elseif sec.Kind == "Dice" then
					chipCell(
						card,
						{ Kind = "Die", Id = item.Id, Label = item.Name, Text = item.Tag or "" },
						x,
						cy,
						z + 1,
						n
					)
				else
					chipCell(card, item, x, cy, z + 1, n)
				end
			end)
		end
		h += PAD - 6
		card.Size = UDim2.fromOffset(bw - 8, h)
		return h
	end

	local function show(i: number)
		for j, r in rows do
			r.stroke.Color = if j == i then GOLD else Chrome.PanelRim
			r.stroke.Thickness = if j == i then 4 else 3
		end
		for _, c in body:GetChildren() do
			if not c:IsA("UIBase") and c.Name ~= "UIScrollBar" then
				c:Destroy()
			end
		end
		body.CanvasPosition = Vector2.zero
		local rel = Data[i]
		local y = 4
		-- The hero: the release's picture with its name, title and date on it
		local banner = PlaySprites[rel.Banner]
		local heroH = 150
		local hero
		if banner then
			heroH = math.min(math.round((bw - 8) * banner.Size.Y / banner.Size.X), 330)
			hero = picture(body, banner, 4, y, bw - 8, heroH, Z + 3, 14)
		else
			hero = panel(body, 4, y, bw - 8, heroH, Z + 3)
		end
		make("UIStroke", { Color = GOLD, Thickness = 3 }, hero)
		fade(
			hero,
			Z + 4,
			14,
			90,
			NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.45, 0.9),
				NumberSequenceKeypoint.new(1, 0.1),
			})
		)
		local tag = Parts.Pill(hero, "Gold", rel.Name, { Name = "Release", H = 34, TextSize = 21 })
		tag.Position = UDim2.fromOffset(18, heroH - 104)
		tag.ZIndex, tag.Label.ZIndex = Z + 5, Z + 6
		text(hero, rel.Date, 20, Color3.new(1, 1, 1), 18 + tag.Size.X.Offset + 14, heroH - 99, 300, Z + 5)
		text(hero, rel.Title, 46, Color3.new(1, 1, 1), 18, heroH - 66, bw - 60, Z + 5, 4)
		y += heroH + GAP
		for _, sec in rel.Sections do
			y += change(sec, y) + GAP
		end
		body.CanvasSize = UDim2.fromOffset(0, y)
	end

	for i, rel in Data do
		local row = panel(list, 6, 6 + (i - 1) * (ROW_H + 12), LEFT_W - 46, ROW_H, Z + 3)
		rows[i] = { stroke = row:FindFirstChildOfClass("UIStroke") }
		local art = PlaySprites[rel.Banner]
		if art then
			picture(row, art, 0, 0, LEFT_W - 46, ROW_H, Z + 4, 12)
			fade(row, Z + 5, 12, 90, NumberSequence.new(0.75, 0.1))
		end
		local w = LEFT_W - 46 - 24
		text(row, rel.Name, 16, GOLD, 12, ROW_H - 72, w, Z + 6)
		local title = text(row, rel.Title, 24, Color3.new(1, 1, 1), 12, ROW_H - 53, w, Z + 6, 3)
		title.TextSize = Parts.fitSize(rel.Title, w - 4, 24, 14)
		text(row, rel.Date, 15, SOFT, 12, ROW_H - 25, w, Z + 6)
		local hit = make(
			"TextButton",
			{ BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = Z + 8 },
			row
		)
		hit.Activated:Connect(function()
			show(i)
		end)
	end
	list.CanvasSize = UDim2.fromOffset(0, #Data * (ROW_H + 12) + 4)
	show(1)
	return function() end -- static content: nothing to repaint
end

local UpdateLog = {}
local VERSION = 8 -- bump with every new release: players who saw an older one get the log opened once on join

function UpdateLog.Version(): number
	return VERSION
end

function UpdateLog.new(parent, deps)
	return SimpleMenu.new(
		parent,
		{ hud = deps.hud, name = "UpdateLog", title = "UPDATE LOG", W = W, H = H, build = build }
	)
end

return UpdateLog
