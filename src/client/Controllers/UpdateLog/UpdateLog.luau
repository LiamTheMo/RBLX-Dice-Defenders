-- Update Log menu: the release history as a scrollable list on the left, the chosen release's changes on the right
-- (dice, traits and rewards as cells, other changes as lines). Content lives in UpdateLogData.
-- UpdateLog.new(parent, { hud = LobbyHud }) -> SimpleMenu (:Open :Close :Toggle :IsOpen :Destroy).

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
local FeatureLocks = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FeatureLocks"))
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))


local make = UiKit.make
local W, H = 1000, 560
local LEFT_W, GAP = 250, 14
local PANEL = Color3.fromRGB(29, 28, 30)
local GOLD = Color3.fromRGB(255, 191, 51)
local SOFT = Color3.fromRGB(190, 190, 196)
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
			Text = item.Tag, TextSize = 22, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(CELL - 16, 24), ZIndex = z + 3,
		}, 2)
	end
	local icon = TraitVisual.Create(cell, UDim2.fromOffset(25, 20), UDim2.fromOffset(60, 60), z + 3)
	TraitVisual.Set(icon, item.Id)
	local name = Parts.text(cell, {
		Text = def and def.Name or item.Id, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(6, CELL - 28), Size = UDim2.fromOffset(CELL - 12, 24), ZIndex = z + 3,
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
	local cell = chipCell(parent, { Kind = "Enemy", Id = item.Id, Label = item.Name, Tone = item.Tone, Text = item.Tag or "" }, x, y, z, n)
	local portrait = BossPortraits[item.Id]
	if portrait then
		cell.Icon.Image = portrait.Image
		if portrait.Offset and portrait.RectSize then
			cell.Icon.ImageRectOffset = portrait.Offset
			cell.Icon.ImageRectSize = portrait.RectSize
		end
	else
		Parts.text(cell, {
			Text = "ART\nSOON", TextSize = 16, TextColor3 = SOFT, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.fromOffset(15, 30), Size = UDim2.fromOffset(CELL - 30, 45), ZIndex = z + 4,
		}, 1)
	end
end

-- The releases this player may see: a locked one is for admins only (the server sets AdminPanelAllowed).
local function releases()
	local admin = game:GetService("Players").LocalPlayer:GetAttribute("AdminPanelAllowed") == true
	local out = {}
	for _, rel in Data do
		if rel.Lock == nil or FeatureLocks.CanAccess(rel.Lock, admin) then
			table.insert(out, rel)
		end
	end
	return out
end

local function build(root, Z)
	local shownReleases
	local left = panel(root, 0, 0, LEFT_W, H, Z + 1)
	local list = scroller(left, Z + 2, 10, 10, LEFT_W - 20, H - 20)
	local right = panel(root, LEFT_W + GAP, 0, W - LEFT_W - GAP, H, Z + 1)
	local RW = W - LEFT_W - GAP
	local body = scroller(right, Z + 2, 14, 12, RW - 28, H - 24)
	local rows = {}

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
		local rel, bw = shownReleases[i], RW - 28 - 14 -- the scrollbar takes the right 14 px
		local y = 0
		local function picture(name: string?) -- a PlaySprites banner across the page at y
			local banner = name and PlaySprites[name]
			if not banner then
				return
			end
			local h = math.round((bw - 8) * banner.Size.Y / banner.Size.X) -- the whole picture: a thinner strip cut the heads off
			local img = make("ImageLabel", {
				BackgroundTransparency = 1,
				Image = banner.Image,
				ScaleType = Enum.ScaleType.Crop,
				Position = UDim2.fromOffset(4, y),
				Size = UDim2.fromOffset(bw - 8, h),
				ZIndex = Z + 3,
			}, body)
			make("UICorner", { CornerRadius = UDim.new(0, 12) }, img)
			make("UIStroke", { Color = Chrome.PanelRim, Thickness = 3 }, img)
			y += h + 12
		end
		picture(rel.Banner)
		Parts.text(body, {
			Text = `{rel.Name}  {rel.Title}`, TextSize = 34, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(bw, 42), ZIndex = Z + 3,
		}, 3)
		Parts.text(body, {
			Text = rel.Date, TextSize = 20, TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(4, y + 42), Size = UDim2.fromOffset(bw, 24), ZIndex = Z + 3,
		}, 2)
		y += 80
		local cols = math.max(1, math.floor((bw - 24 + CGAP) / (CELL + CGAP)))
		-- A wrapped paragraph at (x, yy); returns its height (a rough estimate from the text length: the label itself wraps).
		local function para(text: string, x: number, yy: number, w: number): number
			local label = Parts.text(body, {
				Text = text, TextSize = 20, TextColor3 = SOFT, TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(x, yy), Size = UDim2.fromOffset(w, 0), ZIndex = Z + 3,
			})
			label.TextScaled = false
			label.AutomaticSize = Enum.AutomaticSize.Y
			return 24 * math.max(1, math.ceil(#text * 10.5 / w))
		end
		for _, sec in rel.Sections do
			Parts.text(body, {
				Text = sec.Title, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(bw, 32), ZIndex = Z + 3,
			}, 2)
			y += 40
			picture(sec.Banner)
			if sec.Desc then -- what this change is, right under its heading
				y += para(sec.Desc, 4, y, bw - 12) + 4
			end
			if sec.Kind == "Text" then
				y += 14
			elseif sec.Kind == "Notes" then
				for _, line in sec.Items do
					y += para("•  " .. line, 14, y, bw - 20) + 8
				end
				y += 8
			elseif sec.Kind == "Codes" then
				for _, entry in sec.Items do
					Parts.text(body, {
						Text = `Code: {entry.Code}`, TextSize = 26, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left,
						Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(bw - 20, 32), ZIndex = Z + 3,
					}, 2)
					y += 16 + 32
					for n, chip in entry.Rewards do
						local cx = 20 + ((n - 1) % cols) * (CELL + CGAP)
						local cy = y + math.floor((n - 1) / cols) * (CELL + CGAP)
						chipCell(body, chip, cx, cy, Z + 3, n)
					end
					y += math.ceil(#entry.Rewards / cols) * (CELL + CGAP) + 10
				end
			else
				for n, item in sec.Items do
					local x = 20 + ((n - 1) % cols) * (CELL + CGAP)
					local cy = y + 16 + math.floor((n - 1) / cols) * (CELL + CGAP)
					if sec.Kind == "Traits" then
						traitCell(body, item, x, cy, Z + 3, n)
					elseif sec.Kind == "Enemies" then
						enemyCell(body, item, x, cy, Z + 3, n)
					elseif sec.Kind == "Dice" then
						chipCell(body, { Kind = "Die", Id = item.Id, Label = item.Name, Text = item.Tag or "" }, x, cy, Z + 3, n)
					else
						chipCell(body, item, x, cy, Z + 3, n)
					end
				end
				y += 16 + math.ceil(#sec.Items / cols) * (CELL + CGAP) + 4
			end
		end
		body.CanvasSize = UDim2.fromOffset(0, y + 10)
	end

	local function fill()
		shownReleases = releases()
		table.clear(rows)
		for _, c in list:GetChildren() do
			if not c:IsA("UIBase") and c.Name ~= "UIScrollBar" then
				c:Destroy()
			end
		end
		for i, rel in shownReleases do
			local row = panel(list, 6, 6 + (i - 1) * 78, LEFT_W - 46, 70, Z + 3)
			rows[i] = { stroke = row:FindFirstChildOfClass("UIStroke") }
			local art = PlaySprites[rel.Banner]
			if art then
				local pic = make("ImageLabel", {
					BackgroundTransparency = 1, Image = art.Image, ScaleType = Enum.ScaleType.Crop,
					Size = UDim2.fromScale(1, 1), ZIndex = Z + 4,
				}, row)
				make("UICorner", { CornerRadius = UDim.new(0, 12) }, pic)
				local shade = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 5 }, row)
				make("UICorner", { CornerRadius = UDim.new(0, 12) }, shade)
				make("UIGradient", { Transparency = NumberSequence.new(0.1, 0.65) }, shade) -- darker under the text on the left
			end
			Parts.text(row, {
				Text = rel.Name, TextSize = 24, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(LEFT_W - 60, 32), ZIndex = Z + 6,
			}, 2)
			Parts.text(row, {
				Text = rel.Date, TextSize = 18, TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(12, 38), Size = UDim2.fromOffset(LEFT_W - 60, 24), ZIndex = Z + 6,
			}, 2)
			local hit = make("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = Z + 8 }, row)
			hit.Activated:Connect(function()
				show(i)
			end)
		end
		list.CanvasSize = UDim2.fromOffset(0, #shownReleases * 78 + 10)
		show(1)
	end
	fill()
	-- the server marks an admin a moment after the lobby is built: list the locked releases then
	game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("AdminPanelAllowed"):Connect(function()
		if root.Parent then
			fill()
		end
	end)
	return function() end -- static content: nothing to repaint
end

local UpdateLog = {}
local VERSION = 8 -- bump with every new release: players who saw an older one get the log opened once on join

-- The newest release this player may see (a hidden one does not count, so it still opens once on the day it is unlocked).
function UpdateLog.Version(): number
	return VERSION - (#Data - #releases())
end

function UpdateLog.new(parent, deps)
	return SimpleMenu.new(parent, { hud = deps.hud, name = "UpdateLog", title = "UPDATE LOG", W = W, H = H, build = build })
end

return UpdateLog
