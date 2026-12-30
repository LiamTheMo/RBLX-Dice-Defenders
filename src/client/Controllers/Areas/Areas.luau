-- Areas menu (lobby HUD "Areas"): a picture card for every place in the lobby. Pressing one closes the menu and puts the player there;
-- the places, their colours and the teleport are LobbyBeacons'.
-- Areas.new(parent, { hud = LobbyHud }) -> a SimpleMenu

local AreasSprites = require(script.Parent.AreasSprites)
local LobbyBeacons = require(script.Parent.Parent.LobbyBeacons)
local Parts = require(script.Parent.Parent.Bag.Parts)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local COLS, CARD_W, CARD_H, GAP = 4, 256, 230, 14
local W, H = COLS * CARD_W + (COLS - 1) * GAP, 2 * CARD_H + GAP + 38
local TILE = 512
local CARDS = { -- Pin = its LobbyBeacons place; in the order of the picture sheets
	{ Pin = "Play", Label = "Play", Line = "Story, Infinite, 1v1" },
	{ Pin = "Roll", Label = "Roll", Line = "Get new dice" },
	{ Pin = "Challenges", Label = "Challenges", Line = "Shards and essences" },
	{ Pin = "Raids", Label = "Raids", Line = "Big bosses, raid dice" },
	{ Pin = "Odyssey", Label = "Odyssey", Line = "The event island" },
	{ Pin = "Market", Label = "Market", Line = "Spend Gold and tokens" },
	{ Pin = "Upgrades", Label = "Upgrades", Line = "Traits and evolutions" },
	{ Pin = "Rewards", Label = "Free Rewards", Line = "One gift for everyone" },
}

local Areas = {}

function Areas.new(parent, deps)
	return SimpleMenu.new(parent, {
		hud = deps.hud,
		name = "Areas",
		title = "Areas",
		W = W,
		H = H,
		build = function(root, Z, shell)
			Parts.text(root, {
				Name = "Hint",
				Text = "Pick a place to go there.",
				TextSize = 24,
				Size = UDim2.fromOffset(W, 30),
				ZIndex = Z + 2,
			}, 2)
			for i, c in CARDS do
				local colour = LobbyBeacons.Pins[c.Pin].Color
				local col, row = (i - 1) % COLS, (i - 1) // COLS
				local card = make("ImageButton", {
					Name = c.Pin,
					AutoButtonColor = false,
					BackgroundColor3 = colour:Lerp(Color3.new(0, 0, 0), 0.6),
					Image = if i <= 4 then AreasSprites.Sheet1 else AreasSprites.Sheet2,
					ImageRectOffset = Vector2.new((i - 1) % 2 * TILE, (i - 1) % 4 // 2 * TILE + 26),
					ImageRectSize = Vector2.new(TILE, TILE * CARD_H / CARD_W),
					AnchorPoint = Vector2.new(0.5, 0.5), -- the hover scale grows it about its middle
					Position = UDim2.fromOffset(
						col * (CARD_W + GAP) + CARD_W / 2,
						38 + row * (CARD_H + GAP) + CARD_H / 2
					),
					Size = UDim2.fromOffset(CARD_W, CARD_H),
					ZIndex = Z + 1,
				}, root)
				make("UICorner", { CornerRadius = UDim.new(0, 18) }, card)
				make("UIStroke", {
					Color = colour,
					Thickness = 4,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}, card)
				local shade = make("Frame", { -- dark foot under the words
					BackgroundColor3 = Color3.new(0, 0, 0),
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Size = UDim2.new(1, 0, 0, 104),
					ZIndex = Z + 2,
				}, card)
				make("UICorner", { CornerRadius = UDim.new(0, 18) }, shade)
				make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.15) }, shade)
				Parts.text(card, {
					Name = "Label",
					Text = c.Label,
					TextSize = 34,
					Position = UDim2.new(0, 0, 1, -72),
					Size = UDim2.new(1, 0, 0, 38),
					ZIndex = Z + 3,
				}, 3)
				Parts.text(card, {
					Name = "Line",
					Text = c.Line,
					TextSize = 19,
					TextColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.55),
					Position = UDim2.new(0, 0, 1, -34),
					Size = UDim2.new(1, 0, 0, 24),
					ZIndex = Z + 3,
				}, 2)
				local scale = make("UIScale", {}, card)
				UiKit.wire(card, function(state)
					scale.Scale = if state == "Pressed" then 0.96 elseif state == "Hover" then 1.03 else 1
				end)
				card.Activated:Connect(function()
					shell:Close()
					local go = LobbyBeacons.Go[c.Pin]
					if go then
						go()
					end
				end)
			end
			return function() end
		end,
	})
end

return Areas
