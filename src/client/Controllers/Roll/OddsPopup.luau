-- The Roll menu's odds window: the featured dice with their chance on top, then every die of the pool under its rarity with its own chance.
-- OddsPopup.new(shell) -> :Open(state)   state = { Groups = RollLogic.diceOdds, Featured = RollLogic.featured, Pity = { Max, Rarity, Secret }?, Luck = number? }
-- Visual only: every number comes from the server's Catalog.

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local RarityCell = require(script.Parent.Parent.RarityCell)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local Z = 24
local W, COLUMNS, CELL, STEP_X, STEP_Y = 1050, 7, 120, 149, 192 -- the list, its cells and their grid
local GOLD, WHITE = Color3.fromRGB(255, 214, 102), Color3.new(1, 1, 1)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local OddsPopup = {}
OddsPopup.__index = OddsPopup

local function text(at, name: string, str: string, size: number, x: number, y: number, w: number, props: any?)
	local p = props or {}
	p.Name, p.Text, p.TextSize, p.ZIndex = name, str, size, Z + 6
	p.Position, p.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, size * 1.3)
	return Parts.text(at, p, 2.5)
end

local function cell(at, die, x: number, y: number, phase: number)
	local color = Parts.RarityColor[die.Rarity]
	local box = make("Frame", {
		Name = "Die_" .. die.Id,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(CELL, CELL),
		ZIndex = Z,
	}, at)
	RarityCell.glow(box, color, 0, Z)
	local face = make("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), ZIndex = Z + 1 }, box)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, face)
	RarityCell.apply(face, color, 14, phase, 4)
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = Sprites.Dice[Sprites.DieArt[die.Id] or ""] or "",
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(9, 9),
		Size = UDim2.fromOffset(CELL - 18, CELL - 18),
		ZIndex = Z + 3,
	}, box)
	return box
end

function OddsPopup.new(shell)
	return setmetatable({ _window = shell:Sub("RollOdds", "Odds") }, OddsPopup)
end

function OddsPopup:Open(state)
	local panel = self._window.Slots.Content
	panel:ClearAllChildren()
	local list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(1068, 538),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z - 1,
	}, panel)
	Chrome.scrollBar(list)

	local y = 6
	local function heading(str: string, color: Color3, right: string)
		local strip = Chrome.strip(list, {
			Name = "Head_" .. str,
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.fromOffset(W - 20, 46),
			ZIndex = Z,
		})
		text(strip, "Title", str, 30, 16, 4, 400, { TextColor3 = color, TextXAlignment = LEFT })
		text(strip, "Total", right, 26, W - 636, 6, 600, { TextXAlignment = RIGHT })
		y += 62
	end

	heading("Featured", GOLD, "Chance in one roll")
	local width = (W - 20 - 2 * 14) / 3
	for i, die in state.Featured do
		local card = Chrome.panel(list, {
			Name = "Featured" .. i,
			Position = UDim2.fromOffset(6 + (i - 1) * (width + 14), y),
			Size = UDim2.fromOffset(width, 152),
			ZIndex = Z - 1,
		})
		card.UIStroke.Color = GOLD
		cell(card, die, 16, 16, i * 0.2)
		local name = text(card, "Name", die.Name, 28, 152, 14, width - 164, { TextXAlignment = LEFT })
		Parts.fit(name, width - 168, 28, 16)
		local pill = Parts.Pill(card, die.Rarity, string.upper(die.Rarity), { W = 138, H = 30, TextSize = 20 })
		pill.Position, pill.ZIndex, pill.Label.ZIndex = UDim2.fromOffset(152, 54), Z + 5, Z + 6
		text(card, "Pct", die.Text, 38, 152, 92, width - 164, { TextColor3 = GOLD, TextXAlignment = LEFT })
	end
	y += 172

	for g, group in state.Groups do
		heading(group.Rarity, Parts.RarityColor[group.Rarity]:Lerp(WHITE, 0.25), `{group.Text} in total`)
		for i, die in group.Dice do
			local column = (i - 1) % COLUMNS
			local box = cell(list, die, 16 + column * STEP_X, y + (i - 1) // COLUMNS * STEP_Y, g * 0.3 + i * 0.07)
			local tone = if die.Featured then GOLD else WHITE
			local name = text(box, "Name", die.Name, 20, -10, CELL + 6, CELL + 20)
			Parts.fit(name, CELL + 18, 20, 12)
			text(box, "Pct", die.Text, 25, -12, CELL + 28, CELL + 24, { TextColor3 = tone })
			if die.Featured then
				local tag = Parts.Pill(box, "Legendary", "FEATURED", { W = 104, H = 24, TextSize = 16 })
				tag.AnchorPoint, tag.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(CELL / 2, CELL - 2)
				tag.ZIndex, tag.Label.ZIndex = Z + 5, Z + 6
			end
		end
		y += math.ceil(#group.Dice / COLUMNS) * STEP_Y + 6
	end
	list.CanvasSize = UDim2.fromOffset(0, y)

	local notes = {}
	if state.Luck then
		table.insert(notes, `Your Roll Potion is on: Legendary and better are {state.Luck}x as likely.`)
	end
	if state.Pity then
		table.insert(
			notes,
			`A {state.Pity.Rarity} is guaranteed within {NumberFormat.Commas(state.Pity.Max)} rolls, a Secret within {NumberFormat.Commas(
				state.Pity.Secret
			)}.`
		)
	end
	if state.ShinyPct then
		table.insert(
			notes,
			`Every roll has a {state.ShinyPct}% chance to bring that die's Shiny look (once per die, no extra power).`
		)
	end
	table.insert(notes, "Rounded to 4 decimals.")
	local note = text(panel, "Note", table.concat(notes, "  "), 22, 0, 548, 1068)
	Parts.fit(note, 1060, 22, 14)
	self._window:Open()
end

return OddsPopup
