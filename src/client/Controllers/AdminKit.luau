-- Admin panel widgets in the game's menu skin (Bag/Chrome panels, FredokaOne, gradient pill buttons). Every admin section
-- builds from this kit, so the panel and its sections look like one menu.
-- Note: make(class, parent, props) here, the reverse of UiKit.make.

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local RewardCell = require(script.Parent.RewardCell)
local ShopLogic = require(script.Parent.Shop.ShopLogic)
local UiKit = require(script.Parent.UiKit)

local FONT = Enum.Font.FredokaOne
local STROKE = Color3.fromRGB(9, 14, 24)
local WHITE = Color3.new(1, 1, 1)

local Kit = {}

-- SURFACE / ACCENT are what a toggle button swaps its BackgroundColor3 between; the gradient shades whichever it is.
Kit.C = {
	INK = WHITE,
	MUTED = Color3.fromRGB(176, 180, 202),
	GOLD = Chrome.Frame,
	SURFACE = Color3.fromRGB(70, 70, 82),
	ACCENT = Color3.fromRGB(70, 190, 60),
	DANGER = Color3.fromRGB(214, 52, 66),
	BAD = Color3.fromRGB(255, 130, 130),
}

function Kit.make(className, parent, props)
	local instance = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end
local make = Kit.make

local function outline(label)
	make("UIStroke", label, { Color = STROKE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round })
end

function Kit.button(parent, text, size, color)
	local control = make("TextButton", parent, {
		Size = size,
		Text = text,
		TextColor3 = WHITE,
		TextSize = 17,
		TextWrapped = true,
		Font = FONT,
		BackgroundColor3 = color or Kit.C.SURFACE,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	})
	make("UICorner", control, { CornerRadius = UDim.new(0, 10) })
	make("UIGradient", control, { Color = ColorSequence.new(WHITE, Color3.new(0.72, 0.72, 0.72)), Rotation = 90 })
	Chrome.stroke(control, Chrome.Dark, 2)
	outline(control)
	local scale = make("UIScale", control, {})
	UiKit.wire(control, function(state)
		scale.Scale = if state == "Pressed" then 0.96 else 1
	end)
	return control
end

function Kit.field(parent, hint, size, text)
	local box = make("TextBox", parent, {
		Size = size,
		Text = text or "",
		PlaceholderText = hint,
		TextColor3 = WHITE,
		PlaceholderColor3 = Kit.C.MUTED,
		BackgroundColor3 = Chrome.FieldFill,
		BorderSizePixel = 0,
		TextSize = 17,
		ClearTextOnFocus = false,
		Font = FONT,
	})
	make("UICorner", box, { CornerRadius = UDim.new(0, 10) })
	make("UIPadding", box, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
	Chrome.stroke(box, Chrome.PanelRim, 2)
	return box
end

function Kit.stack(parent, direction)
	return make("UIListLayout", parent, {
		FillDirection = direction or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

function Kit.row(parent, height, order)
	local frame = make("Frame", parent, {
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order,
		BackgroundTransparency = 1,
	})
	Kit.stack(frame, Enum.FillDirection.Horizontal)
	return frame
end

function Kit.header(parent, text, order)
	local label = make("TextLabel", parent, {
		Size = UDim2.new(1, 0, 0, 26),
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Kit.C.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 21,
		Font = FONT,
	})
	outline(label)
	return label
end

-- A wrapped status line; Kit.say recolours it for errors.
function Kit.note(parent, text, order)
	return make("TextLabel", parent, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Kit.C.MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 15,
		Font = FONT,
	})
end

function Kit.say(label, text, bad)
	label.Text = text
	label.TextColor3 = if bad then Kit.C.BAD else Kit.C.MUTED
end

-- A titled card (the menus' inner dark panel) that grows with its rows. Rows go in at LayoutOrder 1 and up.
function Kit.card(parent, order, title)
	local card = Chrome.panel(parent, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Radius = 14,
		Rim = 2,
	})
	make("UIPadding", card, {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 10),
	})
	Kit.stack(card)
	Kit.header(card, title, 0)
	return card
end

-- A row (or grid of `cols`) of toggle buttons, one lit. options = { { Key, Text } }; pick(key) lights one and reports it.
function Kit.chips(parent, order, options, onPick, cols, height)
	local n, h = cols or #options, height or 34
	local box = make("Frame", parent, {
		Size = UDim2.new(1, 0, 0, math.ceil(#options / n) * (h + 6) - 6),
		LayoutOrder = order,
		BackgroundTransparency = 1,
	})
	make("UIGridLayout", box, {
		CellSize = UDim2.new(1 / n, -5, 0, h),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local buttons = {}
	local function pick(key)
		for k, b in buttons do
			b.BackgroundColor3 = if k == key then Kit.C.ACCENT else Kit.C.SURFACE
		end
		onPick(key)
	end
	for i, o in options do
		local b = Kit.button(box, o[2], UDim2.new())
		b.LayoutOrder = i
		b.TextSize = 15
		buttons[o[1]] = b
		b.Activated:Connect(function()
			pick(o[1])
		end)
	end
	return pick, box
end

-- A grid of the menus' reward cells, four across. fill(list, onTap): list = { { Key, Name, Chip } }. `height` makes it scroll on its own.
-- The returned mark(key) puts a white rim on one cell.
local CELL, GAP, COLS = 84, 14, 4
function Kit.cells(parent, order, height)
	local grid = make(if height then "ScrollingFrame" else "Frame", parent, {
		Size = UDim2.new(1, 0, 0, height or 0),
		LayoutOrder = order,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	if height then
		grid.ScrollingDirection, grid.ScrollBarThickness = Enum.ScrollingDirection.Y, 4
	end
	local rims = {}
	local function mark(key)
		for k, rim in rims do
			rim.Enabled = k == key
		end
	end
	local function fill(list, onTap)
		grid:ClearAllChildren()
		table.clear(rims)
		for i, e in list do
			local col, line = (i - 1) % COLS, (i - 1) // COLS
			local holder = make("Frame", grid, {
				Name = e.Key,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(12 + col * (CELL + GAP), 12 + line * (CELL + GAP)),
				Size = UDim2.fromOffset(CELL, CELL),
			})
			e.Chip.Text, e.Chip.Label = "", e.Name
			RewardCell.Build(holder, e.Chip, 0, 0, CELL, 2, i)
			local hit = make("TextButton", holder, {
				Name = "Hit",
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 20,
			})
			make("UICorner", hit, { CornerRadius = UDim.new(0, 10) })
			rims[e.Key] = make("UIStroke", hit, {
				Color = WHITE,
				Thickness = 4,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Enabled = false,
			})
			hit.Activated:Connect(function()
				onTap(e)
			end)
		end
		local tall = 12 + math.ceil(#list / COLS) * (CELL + GAP)
		if height then
			grid.CanvasSize, grid.CanvasPosition = UDim2.fromOffset(0, tall), Vector2.zero
		else
			grid.Size = UDim2.new(1, 0, 0, tall)
		end
	end
	return fill, mark
end

-- The cells of a catalog group: "Evolution" (essence and relics), "Items" (the rest), "Dice", "Shiny" (the look of a die) or "Cosmetics". nil while the catalog loads.
-- Kind and Id are what AdminAction and AdminGift take.
function Kit.catalog(group: string, search: string?)
	local rows = NetClient.LastCatalog
		and NetClient.LastCatalog[if group == "Evolution" then "Items" elseif group == "Shiny" then "Dice" else group]
	if type(rows) ~= "table" then
		return nil
	end
	local out, find = {}, string.lower(search or "")
	for _, r in rows do
		local evo = string.match(r.Id, "^Essence") ~= nil or string.match(r.Id, "^Relic") ~= nil
		local wanted = if group == "Evolution"
			then evo
			elseif group == "Items" then not evo and (r.Kind ~= "Material" or string.match(r.Id, "^Tablet") ~= nil)
			else true
		if wanted and string.find(string.lower(`{r.Name} {r.Id} {r.Rarity}`), find, 1, true) then
			table.insert(out, {
				Key = r.Id,
				Kind = if group == "Evolution" then "Items" else group,
				Id = r.Id,
				Name = r.Name,
				Rarity = r.Rarity,
				Chip = {
					Kind = if group == "Dice" then "Die" elseif group == "Shiny" then "ShinyDie" else "Item",
					Id = r.Id,
					Rarity = r.Rarity,
				},
			})
		end
	end
	return out
end

Kit.Currency = {
	{ Key = "Gold", Kind = "Gold", Id = "", Name = "Gold", Chip = { Kind = "Coin" } },
	{ Key = "Gems", Kind = "Gems", Id = "", Name = "Gems", Chip = { Kind = "Gem" } },
	{
		Key = "TraitCrystals",
		Kind = "TraitCrystals",
		Id = "",
		Name = "Trait Crystal",
		Chip = { Kind = "TraitCrystal" },
	},
	{ Key = "RaidTokens", Kind = "RaidTokens", Id = "", Name = "Raid Tokens", Chip = { Kind = "RaidToken" } },
	{ Key = "Lapis", Kind = "Lapis", Id = "", Name = "Lapis", Chip = { Kind = "Lapis" } },
	{ Key = "Xp", Kind = "Xp", Id = "", Name = "XP", Chip = { Kind = "Xp" } },
}

-- Game passes: a free, permanent grant of the pass's perks, one per player.
Kit.Passes = {}
for i, pass in ShopLogic.passes() do
	Kit.Passes[i] = {
		Key = pass.Key,
		Kind = "Passes",
		Id = pass.Key,
		Name = pass.Name,
		Chip = { Kind = "Pass", Id = pass.Id, Rarity = "Legendary" },
	}
end
for id, name in { Premium = "Odyssey Pass Premium", Skip = "Odyssey Pass +10 levels" } do -- Take = that player's pass starts over
	table.insert(
		Kit.Passes,
		{ Key = "Odyssey" .. id, Kind = "OdysseyPass", Id = id, Name = name, Chip = { Kind = "PassXp" } }
	)
end

-- An amount box with one-tap presets. Returns read(): a whole number from 1 to a billion, or nil.
function Kit.amount(parent, order, start: string)
	local line = Kit.row(parent, 38, order)
	local box = Kit.field(line, "Amount", UDim2.new(0.3, -6, 1, 0), start)
	for i, preset in { { "1", "1" }, { "10", "10" }, { "100", "100" }, { "1K", "1000" }, { "1M", "1000000" } } do
		local b = Kit.button(line, preset[1], UDim2.new(0.14, -5, 1, 0))
		b.LayoutOrder, b.TextSize = i, 15
		b.Activated:Connect(function()
			box.Text = preset[2]
		end)
	end
	return function(): number?
		local n = tonumber(string.match(box.Text, "^%s*(%d+)%s*$") or "")
		return if n and n >= 1 and n <= 1_000_000_000 then n else nil
	end,
		box
end

-- A button that needs two presses: the first turns it into "TAP AGAIN" for a few seconds.
function Kit.armed(button, act: () -> ())
	local text, token, live = button.Text, 0, false
	local function disarm()
		token += 1
		live, button.Text = false, text
	end
	button.Activated:Connect(function()
		if live then
			disarm()
			act()
			return
		end
		live, button.Text = true, "TAP AGAIN"
		token += 1
		local mine = token
		task.delay(4, function()
			if token == mine then
				disarm()
			end
		end)
	end)
	return disarm
end

return Kit
