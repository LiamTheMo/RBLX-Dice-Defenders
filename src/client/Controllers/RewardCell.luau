-- Reward cell: the one look every menu gives a reward (the Play menu's chips, the match Summary tiles): a rarity cell with its
-- soft glow, the amount top left, the icon centred, the name bottom right. Chip = { Kind = "Coin" | "Gem" | "Xp" | "Die" | "Item" |
-- "RandomDie" | "TraitCrystal" | "RaidToken" | "Lapis" | "Pass" | "PassXp" | "ShinyDie", Id?, Text = "250", Label? (overrides the name),
-- Badge? = "80%" (its drop chance, top right) }.

local UiKit = require(script.Parent.UiKit)
local TraitVisual = require(script.Parent.TraitVisual)
local Parts = require(script.Parent.Bag.Parts)
local Chrome = require(script.Parent.Bag.Chrome)
local RarityCell = require(script.Parent.RarityCell)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local TradeRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TradeRules"))
local Draw = require(script.Parent.QuestLog.Draw)
local Sprites = require(script.Parent.Sprites)
local BagSprites = require(script.Parent.Bag.BagSprites)
local ShinySprites = require(script.Parent.Dice.ShinySprites)
local PassSprites = require(script.Parent.Pass.PassSprites)
local QuestLogic = require(script.Parent.QuestLog.QuestLogic)
local ShopSprites = require(script.Parent.Shop.ShopSprites)

local Q = Draw.Q
local make = UiKit.make
local round = UiKit.round
local WHITE = Color3.new(1, 1, 1)

local ENEMY_TONE = {
	Normal = Color3.fromRGB(255, 140, 20),
	Fast = Color3.fromRGB(255, 190, 35),
	Elite = Color3.fromRGB(235, 60, 60),
	Boss = Color3.fromRGB(176, 14, 52),
}

local RewardCell = {}

-- A trade card (an item, Shared/TradeRules) looks like the Shiny die it stands for; any other chip comes back as it is.
local function held(chip)
	local die = if chip.Kind == "Item" then TradeRules.Parse(chip.Id) else nil
	if die == nil then
		return chip
	end
	local out = table.clone(chip)
	local known = Display.Dice[die]
	out.Kind, out.Id, out.Label = "ShinyDie", die, chip.Label or `Shiny {known and known.Name or die} Card`
	return out
end

-- Icon (and tint) of a reward chip: the HUD coin / gem, a die's art, a shard or item, a rarity-coloured die for a random one.
function RewardCell.Art(chip)
	chip = held(chip)
	if chip.Kind == "Coin" then
		return Sprites.Coin
	elseif chip.Kind == "Die" or chip.Kind == "ShinyDie" then
		return QuestLogic.dieArt(chip.Id or "")
	elseif chip.Kind == "Item" then
		return BagSprites["Mat" .. tostring(chip.Id)] or Sprites.Gem
	elseif chip.Kind == "Xp" then
		return Q.BadgeXp
	elseif chip.Kind == "RandomDie" then
		return BagSprites["RandomDie" .. tostring(chip.Id)] or Sprites.Icon.Roll, nil
	elseif chip.Kind == "TraitCrystal" then
		return Sprites.TraitCrystal
	elseif chip.Kind == "RaidToken" then
		return Sprites.RaidToken
	elseif chip.Kind == "Lapis" then
		return Sprites.Lapis
	elseif chip.Kind == "PassXp" then
		return PassSprites.Ticket
	elseif chip.Kind == "Pass" then -- a game pass (admin gifts): its shop badge
		return ShopSprites[tostring(chip.Id)] or Sprites.Gem
	elseif chip.Kind == "Enemy" then
		return "" -- the caller draws the portrait
	elseif chip.Kind == "Weapon" then
		return BagSprites["Weapon" .. tostring(chip.Id)] or Sprites.Gem
	end
	return Sprites.Gem
end

-- Reward cells (the Bag cell look, as the repeat-reward tiles): the amount top left, the icon centred, the name bottom right.
-- Gold, Gems and XP have their own colours; dice, shards and random dice take their rarity's.
function RewardCell.Look(chip)
	chip = held(chip)
	local C = Color3.fromRGB
	if chip.Kind == "Coin" then
		return "Gold", C(255, 150, 20), nil
	elseif chip.Kind == "Gem" then
		return "Gems", C(150, 70, 255), nil
	elseif chip.Kind == "Xp" then
		return "XP",
			C(255, 205, 70),
			{
				Fill = { C(46, 24, 96), C(122, 88, 28) },
				Rim = { C(148, 108, 38), C(255, 226, 120) },
			}
	elseif chip.Kind == "TraitCrystal" then -- the crystal icon's orange-to-pink: cell fill, rim, glow and the snaking rim follow it
		return "Trait Crystal",
			C(255, 120, 60),
			{
				Fill = { C(120, 24, 78), C(168, 74, 20) },
				Rim = { C(255, 64, 160), C(255, 206, 60) },
			}
	elseif chip.Kind == "RaidToken" then
		return "Raid Tokens",
			C(255, 60, 60),
			{
				Fill = { C(58, 8, 16), C(140, 22, 26) },
				Rim = { C(150, 30, 34), C(255, 176, 80) },
			}
	elseif chip.Kind == "Lapis" then -- the stone's blue in its gold band
		return "Lapis",
			C(90, 150, 255),
			{
				Fill = { C(14, 28, 84), C(38, 78, 170) },
				Rim = { C(150, 104, 34), C(255, 214, 110) },
			}
	elseif chip.Kind == "PassXp" then -- the ticket's red in its gold band
		return "Pass XP",
			C(255, 90, 70),
			{
				Fill = { C(74, 8, 22), C(150, 26, 40) },
				Rim = { C(150, 104, 34), C(255, 214, 110) },
			}
	elseif chip.Kind == "Enemy" then -- cell colour = the enemy class: normal light yellow, fast orange, elite red, boss crimson
		local d = Display.Enemies[chip.Id or ""]
		return d and d.Name or "Enemy", ENEMY_TONE[chip.Tone or "Normal"] or ENEMY_TONE.Normal, nil
	elseif chip.Kind == "Weapon" then -- the cell takes the weapon's rarity colour (chip.Rarity)
		return chip.Label or "Weapon", Parts.RarityColor[chip.Rarity or "Common"] or Parts.RarityColor.Common, nil
	elseif chip.Kind == "Die" or chip.Kind == "ShinyDie" then
		local d = Display.Dice[chip.Id or ""]
		return "Dice", Parts.RarityColor[d and d.Rarity or ""] or Parts.RarityColor.Common, nil
	elseif chip.Kind == "RandomDie" then
		return "Dice", Parts.RarityColor[tostring(chip.Id)] or Parts.RarityColor.Common, nil
	end
	if chip.Kind == "Item" and chip.Rarity and Parts.RarityColor[chip.Rarity] then -- a material takes its rarity colour
		return "Item", Parts.RarityColor[chip.Rarity], nil
	end
	local tablet = string.match(tostring(chip.Id), "^Tablet(%a+)$")
	if tablet then
		return "Shard", Parts.RarityColor[tablet] or Parts.RarityColor.Common, nil
	end
	return "Item", Parts.RarityColor[chip.Rarity or ""] or Parts.RarityColor.Common, nil -- chip.Rarity: an evolution material
end

-- Builds one square cell (side `cw`) with its glow at (x, top) inside `parent`; z = the glow's layer, the cell sits on z + 1.
-- Returns the cell and its amount label (so a caller can count the number up).
function RewardCell.Build(
	parent: GuiObject,
	chip,
	x: number,
	top: number,
	cw: number,
	z: number,
	i: number?,
	tile: boolean?
)
	chip = held(chip)
	local ch = cw
	local sc = math.clamp(cw / 120, 0.42, 1) -- text scales with the cell (the Bag's 24 px level on a 139 px cell)
	local function px(v: number): number
		return math.max(1, math.floor(v * sc + 0.5))
	end
	local name, col, pal = RewardCell.Look(chip)
	name = chip.Label or name
	if name == "Trait Crystal" and cw < 84 then
		name = "Trait" -- the full name does not fit a small phone cell (the Daily cells say Trait too)
	end
	x, top = round(x), round(top)
	local glow = RarityCell.glow(parent, col, 0, z)
	local reach = if tile then 16 else 12 -- tile: the Play menu's reward tile (Chrome panel face, 3 px rim, the glow image's full 16 px reach)
	glow.Position, glow.Size =
		UDim2.fromOffset(x - reach, top - reach), UDim2.fromOffset(cw + 2 * reach, ch + 2 * reach)
	local cell
	if tile then
		cell = Chrome.panel(parent, {
			Name = "Chip" .. tostring(i or 0),
			Position = UDim2.fromOffset(x, top),
			Size = UDim2.fromOffset(cw, ch),
			ZIndex = z + 1,
			Radius = 10,
			Rim = 2,
		})
	else
		cell = make("Frame", {
			Name = "Chip" .. tostring(i or 0),
			BackgroundColor3 = WHITE,
			Position = UDim2.fromOffset(x, top),
			Size = UDim2.fromOffset(cw, ch),
			ZIndex = z + 1,
		}, parent)
		make("UICorner", { CornerRadius = UDim.new(0, px(14)) }, cell)
	end
	local look = RarityCell.apply(cell, col, if tile then 10 else px(14), (i or 1) * 0.2, if tile then 3 else 2)
	if pal then
		look.P = pal
	end
	local img = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(
			math.floor(math.min(cw, ch) * (if chip.Kind == "TraitCrystal" then 0.74 else 0.64)),
			math.floor(math.min(cw, ch) * (if chip.Kind == "TraitCrystal" then 0.74 else 0.64))
		),
		ZIndex = z + 2,
	}, cell)
	local art = RewardCell.Art(chip)
	Parts.image(img, art)
	img.ScaleType = Enum.ScaleType.Fit
	local amt = Parts.text(cell, {
		Name = "Amount",
		Text = chip.Text, -- "+250", top left where the Bag shows the level
		TextSize = px(24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.None,
		Position = UDim2.fromOffset(px(9), px(4) - 1),
		Size = UDim2.fromOffset(math.floor(cw * 0.7), px(28)),
		ZIndex = z + 3,
	}, 2)
	amt.TextSize = Parts.fitSize(amt.Text, cw * 0.7, px(24), 8)
	if chip.Plain then -- no name, the amount large at the bottom: for small cells
		amt.AnchorPoint, amt.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -px(3))
		amt.Size, amt.TextXAlignment = UDim2.fromOffset(cw - 6, px(40)), Enum.TextXAlignment.Center
		amt.TextSize = Parts.fitSize(amt.Text, cw - 8, px(38), 8)
		img.Position = UDim2.fromScale(0.5, 0.42)
		return cell, amt
	end
	if chip.Kind == "ShinyDie" then
		local star = make("ImageLabel", {
			Name = "ShinyStar",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -px(4), 0, px(6)),
			Size = UDim2.fromOffset(px(44), px(44)),
			ZIndex = z + 4,
		}, cell)
		Parts.image(star, ShinySprites.Star)
	end
	if chip.Kind == "Die" and chip.Trait then
		local traitIcon =
			TraitVisual.Create(cell, UDim2.fromOffset(px(4), px(31)), UDim2.fromOffset(px(42), px(42)), z + 4)
		TraitVisual.Set(traitIcon, chip.Trait)
	end
	local nm = Parts.text(cell, {
		Name = "RewardName",
		Text = name,
		TextSize = px(24),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -px(6), 1, -px(3)),
		Size = UDim2.fromOffset(cw - px(12), px(26)),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.None, -- sized to fit below; a scaled screen may render it a pixel wider
		ZIndex = z + 3,
	}, 2)
	Parts.fit(nm, (cw - px(14)) * 0.95, px(24), 8)
	if chip.Badge then -- a drop chance ("0.3%"): gold, top right, clear of the icon
		local bs = math.clamp(round(cw * 0.2), 11, 22)
		local b = Parts.text(cell, {
			Name = "Chance",
			Text = chip.Badge,
			TextSize = bs,
			TextColor3 = Color3.fromRGB(255, 230, 90),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.None,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -round(cw * 0.07), 0, round(cw * 0.04)),
			Size = UDim2.fromOffset(round(cw * 0.5), bs + 2),
			ZIndex = cell.ZIndex + 4,
		}, 2)
		b.TextSize = Parts.fitSize(b.Text, cw * 0.5, bs, 8)
	end

	return cell, amt
end

return RewardCell
