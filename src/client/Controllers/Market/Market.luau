-- One market shop (the lobby stalls), paid in Gold, Raid Tokens or Lapis and restocked every day: a stall banner with today's deal, the offers in
-- sections on the left (a price and a dot for every one in stock) and the picked offer on the right (what it does, how many you own, BUY).
-- Market.new(parent, { hud = LobbyHud, toast = (string) -> (), shop = "Gold" | "Raid" | "Uruk" }) -> SimpleMenu.
-- The client holds no rules: the rows are Meta.Market (Rules/Market), the server prices and grants (and its PurchaseFx plays the reward show).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Feedback = require(script.Parent.Parent.Effects.GameFeedbackAudio)
local MarketLogic = require(script.Parent.MarketLogic)
local NumberFormat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local NetClient = require(script.Parent.Parent.NetClient)
local PlayLogic = require(script.Parent.Parent.Play.PlayLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local ShopSprites = require(script.Parent.Parent.Shop.ShopSprites)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local LEFT = Enum.TextXAlignment.Left
local W, H = 1130, 580
local BANNER = 170
local BODY = BANNER + 14 -- where the shelves and the detail panel start
local DETAIL = 420 -- the detail panel's width
local TILE = MarketLogic.TILE
local GOLD, SOFT, DARK = Color3.fromRGB(255, 226, 120), Color3.fromRGB(200, 200, 212), Color3.fromRGB(16, 14, 20)
local LOOK = {
	Gold = {
		Title = "GOLD MARKET",
		Name = "GoldMarket",
		Money = "Gold",
		Icon = Sprites.Coin,
		Banner = ShopSprites.GoldMarketBanner.Image,
		Accent = Color3.fromRGB(255, 176, 48),
	},
	Raid = {
		Title = "RAID SHOP",
		Name = "RaidMarket",
		Money = "RaidTokens",
		Icon = Sprites.RaidToken,
		Banner = ShopSprites.RaidShopBanner.Image,
		Accent = Color3.fromRGB(255, 72, 48),
	},
	Uruk = {
		Title = "ODYSSEY SHOP",
		Name = "UrukMarket",
		Money = "Lapis",
		Icon = Sprites.Lapis,
		Banner = ShopSprites.OdysseyShopBanner.Image,
		Accent = Color3.fromRGB(255, 190, 64),
	},
}
local NAMES = { Gems = "Gems", Gold = "Gold", TraitCrystals = "Trait Crystals" } -- a currency has no item name
local REPLY = {
	SoldOut = "Sold out for today.",
	Locked = "Opens with the event.",
	Insufficient = "You need more to buy that.",
	NotLoaded = "Still loading, try again in a moment.",
	WrongPhase = "Finish your match first.",
}

local Market = {}

local function chipOf(row)
	local chip = PlayLogic.chips({ row.Give })[1]
	chip.Label, chip.Rarity = row.Name, row.Rarity
	return chip
end

local function nameOf(row): string
	return row.Name or NAMES[row.Give.Kind] or row.Id
end

-- One dot per piece of the daily stock, lit while it is left (none without a limit); right-aligned to x.
local function dots(parent, row, x: number, y: number, size: number, z: number)
	for i = 1, row.Limit or 0 do
		local dot = make("Frame", {
			Name = "Stock",
			BackgroundColor3 = if i <= row.Left then Color3.fromRGB(132, 236, 92) else Color3.fromRGB(62, 58, 70),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x - (row.Limit - i + 1) * (size + 4), y),
			Size = UDim2.fromOffset(size, size),
			ZIndex = z,
		}, parent)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		Chrome.stroke(dot, DARK, 2)
	end
end

function Market.new(parent, deps)
	local look, toast = LOOK[deps.shop], deps.toast
	local function money(): number
		local meta = NetClient.LastMeta
		return meta and meta[look.Money] or 0
	end
	return SimpleMenu.new(parent, {
		hud = deps.hud,
		name = look.Name,
		title = look.Title,
		W = W,
		H = H,
		Up = 6,
		build = function(root, Z, shell)
			local function text(at, props, stroke: number?)
				props.TextXAlignment = props.TextXAlignment or LEFT
				props.ZIndex = props.ZIndex or Z + 6
				return Parts.text(at, props, stroke or 2)
			end
			local function icon(at, x: number, y: number, size: number)
				local image = make("ImageLabel", {
					Name = "Currency",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(x, y),
					Size = UDim2.fromOffset(size, size),
					ZIndex = Z + 6,
				}, at)
				Parts.image(image, look.Icon)
				return image
			end

			-- the stall: painted banner, today's deal on its calm left side, the restock clock and the purse on its foot
			local banner = make("ImageLabel", {
				Name = "Banner",
				BackgroundColor3 = DARK,
				Image = look.Banner,
				ScaleType = Enum.ScaleType.Crop,
				Size = UDim2.fromOffset(W, BANNER),
				ZIndex = Z + 1,
			}, root)
			make("UICorner", { CornerRadius = UDim.new(0, 16) }, banner)
			Chrome.stroke(banner, look.Accent, 3)
			local function plate(x: number, w: number)
				local f = make("Frame", {
					BackgroundColor3 = DARK,
					BackgroundTransparency = 0.25,
					Position = UDim2.fromOffset(x, BANNER - 46),
					Size = UDim2.fromOffset(w, 36),
					ZIndex = Z + 5,
				}, root)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
				Chrome.stroke(f, look.Accent, 2)
				return f
			end
			local clock = text(plate(W - 440, 236), {
				Name = "Restock",
				Text = "",
				TextSize = 20,
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.fromScale(1, 1),
			})
			local pursePlate = plate(W - 192, 180)
			icon(pursePlate, 6, 3, 30)
			local purse = text(pursePlate, {
				Name = "Purse",
				Text = "",
				TextSize = 24,
				Position = UDim2.fromOffset(44, 0),
				Size = UDim2.new(1, -52, 1, 0),
			})
			local deal = make("Frame", {
				Name = "Deal",
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(500, BANNER),
				ZIndex = Z + 2,
			}, root)

			local shelf = make("ScrollingFrame", {
				Name = "Offers",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, BODY),
				Size = UDim2.fromOffset(W - DETAIL - 14, H - BODY),
				CanvasSize = UDim2.new(),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ZIndex = Z + 1,
			}, root)
			Chrome.scrollBar(shelf)
			local detail = Chrome.panel(root, {
				Name = "Detail",
				Position = UDim2.fromOffset(W - DETAIL, BODY),
				Size = UDim2.fromOffset(DETAIL, H - BODY),
				ZIndex = Z + 1,
			})
			local buyButton = Parts.button(root, {
				Name = "Buy",
				Style = "Green",
				Icon = look.Icon,
				Label = "",
				TextSize = 30,
				Size = UDim2.fromOffset(DETAIL - 36, 60),
			})
			buyButton.Position = UDim2.fromOffset(W - DETAIL + 18, H - 78)
			buyButton.ZIndex = Z + 5

			local picked: string? = nil -- the offer id on the right
			local shownKey, waiting = nil, false
			local stock = {}
			local restockAt
			local render

			local function rowsNow(): (any, { any })
				local market = NetClient.LastMeta and NetClient.LastMeta.Market
				return market, market and market[deps.shop] or {}
			end
			local function pick(id: string)
				picked = id
				render()
			end
			-- The price, with the usual one struck through beside it on a deal; returns nothing.
			local function price(at, row, x: number, y: number, size: number)
				icon(at, x, y, size + 6)
				local str = NumberFormat.Commas(row.Price)
				local width = Parts.measure(str, size)
				text(at, {
					Name = "Price",
					Text = str,
					TextSize = size,
					TextColor3 = if row.Was then GOLD else nil,
					TextTruncate = Enum.TextTruncate.None,
					Position = UDim2.fromOffset(x + size + 11, y),
					Size = UDim2.fromOffset(width + 6, size + 6),
				})
				if row.Was then
					text(at, {
						Name = "Was",
						RichText = true,
						Text = `<s>{NumberFormat.Commas(row.Was)}</s>`,
						TextSize = math.floor(size * 0.72),
						TextColor3 = SOFT,
						TextTruncate = Enum.TextTruncate.None,
						Position = UDim2.fromOffset(x + size + 20 + width, y + 1),
						Size = UDim2.fromOffset(100, size + 6),
					})
				end
			end
			local function press(at, name: string, x: number, y: number, w: number, h: number, id: string)
				local b = make("TextButton", {
					Name = name,
					Text = "",
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Position = UDim2.fromOffset(x, y),
					Size = UDim2.fromOffset(w, h),
					ZIndex = Z + 8,
				}, at)
				b.Activated:Connect(function()
					pick(id)
				end)
				return b
			end

			local function tile(row, at, i: number)
				local x, y = at.X + 16, at.Y -- the glow reaches 16 px past the cell
				local holder = make("Frame", {
					Name = "Offer" .. row.Id,
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(x, y),
					Size = UDim2.fromOffset(TILE, TILE + 34),
					ZIndex = Z + 1,
				}, shelf)
				local cell = RewardCell.Build(holder, chipOf(row), 0, 0, TILE, Z + 1, i, true)
				dots(holder, row, TILE - 5, 9, 9, Z + 6)
				local w = Parts.measure(NumberFormat.Commas(row.Price), 20) + 31
				price(holder, row, math.floor((TILE - w - (if row.Was then 46 else 0)) / 2), TILE + 5, 20)
				if row.Was then
					local tag = Parts.Pill(holder, "Secret", "DEAL", { W = 58, H = 22, TextSize = 14 })
					tag.Position, tag.ZIndex, tag.Label.ZIndex = UDim2.fromOffset(6, TILE - 52), Z + 6, Z + 7
				end
				if row.Left == 0 then
					local cover = make("Frame", {
						BackgroundColor3 = Color3.new(0, 0, 0),
						BackgroundTransparency = 0.35,
						Size = UDim2.fromScale(1, 1),
						ZIndex = Z + 6,
					}, cell)
					make("UICorner", { CornerRadius = UDim.new(0, 10) }, cover)
					text(cover, {
						Text = "SOLD OUT",
						TextSize = 21,
						TextColor3 = Color3.fromRGB(255, 120, 110),
						TextXAlignment = Enum.TextXAlignment.Center,
						Rotation = -10,
						Size = UDim2.fromScale(1, 1),
						ZIndex = Z + 7,
					}, 3)
				end
				if row.Id == picked then
					local ring = make("Frame", {
						Name = "Picked",
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(-5, -5),
						Size = UDim2.fromOffset(TILE + 10, TILE + 10),
						ZIndex = Z + 5,
					}, holder)
					make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
					Chrome.stroke(ring, Color3.new(1, 1, 1), 4)
				end
				press(holder, "Pick", 0, 0, TILE, TILE + 34, row.Id)
			end

			local function drawDeal(row)
				RewardCell.Build(deal, chipOf(row), 26, 26, TILE, Z + 2, 1, true)
				local tag = Parts.Pill(
					deal,
					"Secret",
					`{math.floor((1 - row.Price / row.Was) * 100 + 0.5)}% OFF`,
					{ W = 92, H = 28, TextSize = 18 }
				)
				tag.Position, tag.ZIndex, tag.Label.ZIndex = UDim2.fromOffset(168, 24), Z + 6, Z + 7
				text(deal, {
					Name = "DealTitle",
					Text = "DEAL OF THE DAY",
					TextSize = 22,
					TextColor3 = GOLD,
					Position = UDim2.fromOffset(270, 24),
					Size = UDim2.fromOffset(220, 28),
				})
				local name = text(deal, {
					Name = "DealName",
					Text = nameOf(row),
					Position = UDim2.fromOffset(168, 58),
					Size = UDim2.fromOffset(320, 38),
				}, 3)
				Parts.fit(name, 310, 32, 18)
				price(deal, row, 168, 102, 30)
				press(deal, "PickDeal", 20, 20, 470, 130, row.Id)
			end

			local function drawDetail(row)
				local chip = chipOf(row)
				RewardCell.Build(detail, chip, 22, 22, 128, Z + 2, 1, true)
				local _, colour = RewardCell.Look(chip)
				local name = text(detail, {
					Name = "OfferName",
					Text = nameOf(row),
					TextColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.45),
					Position = UDim2.fromOffset(170, 20),
					Size = UDim2.fromOffset(DETAIL - 186, 36),
				}, 3)
				Parts.fit(name, DETAIL - 190, 30, 16)
				if row.Rarity then
					text(detail, {
						Name = "OfferRarity",
						Text = string.upper(row.Rarity),
						TextSize = 19,
						TextColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.2),
						Position = UDim2.fromOffset(170, 56),
						Size = UDim2.fromOffset(200, 24),
					})
				end
				text(detail, {
					Name = "Own",
					Text = `You own {NumberFormat.Commas(row.Own)}`,
					TextSize = 20,
					TextColor3 = SOFT,
					Position = UDim2.fromOffset(170, 88),
					Size = UDim2.fromOffset(DETAIL - 186, 26),
				})
				text(detail, {
					Name = "Stock",
					Text = if row.Left == nil
						then "No limit"
						elseif row.Left > 0 then `{row.Left} of {row.Limit} left today`
						else "Sold out for today",
					TextSize = 20,
					TextColor3 = if row.Left ~= 0 then Color3.fromRGB(150, 236, 110) else Color3.fromRGB(255, 120, 110),
					Position = UDim2.fromOffset(170, 116),
					Size = UDim2.fromOffset(DETAIL - 186, 26),
				})
				local about = make("Frame", {
					Name = "About",
					BackgroundColor3 = DARK,
					BackgroundTransparency = 0.35,
					Position = UDim2.fromOffset(18, 168),
					Size = UDim2.fromOffset(DETAIL - 36, 136),
					ZIndex = Z + 2,
				}, detail)
				make("UICorner", { CornerRadius = UDim.new(0, 12) }, about)
				text(about, {
					Text = row.About or "",
					TextSize = 21,
					TextWrapped = true,
					TextScaled = true,
					TextTruncate = Enum.TextTruncate.None,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextXAlignment = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(14, 8),
					Size = UDim2.new(1, -28, 1, -16),
				})
				make(
					"UITextSizeConstraint",
					{ MaxTextSize = 21, MinTextSize = 12 },
					about:FindFirstChildOfClass("TextLabel")
				)
			end

			local function find(rows, id: string?)
				for _, row in rows do
					if row.Id == id then
						return row
					end
				end
				return nil
			end
			buyButton.Activated:Connect(function()
				local _, rows = rowsNow()
				local row = find(rows, picked)
				if row == nil or waiting then
					return
				elseif row.Left == 0 then
					toast(REPLY.SoldOut)
				elseif money() < row.Price then
					toast(REPLY.Insufficient)
				else
					waiting = true
					local ok, code = NetClient.Request("BuyMarket", deps.shop, row.Id)
					waiting = false
					if ok then
						Feedback.Play("MarketBuy", "interfaceVolume")
					elseif code ~= "Throttled" then
						toast(REPLY[code] or "Something went wrong, try again.")
					end
				end
			end)

			function render()
				local market, rows = rowsNow()
				purse.Text = NumberFormat.Commas(money())
				if #rows == 0 then
					return
				end
				local offer = nil
				for _, row in rows do
					offer = if row.Was then row else offer
				end
				local row = find(rows, picked) or offer or rows[1]
				picked = row.Id
				local key = `{market.EndsAt} {picked}` -- redrawn only when something on the shelves changed
				for _, r in rows do
					key ..= ` {r.Left}/{r.Own}`
				end
				if key ~= shownKey then
					shownKey = key
					if restockAt ~= market.EndsAt then
						table.clear(stock)
						restockAt = market.EndsAt
					end
					for _, offerRow in rows do
						if shell:IsOpen() and offerRow.Left == 0 and (stock[offerRow.Id] or 0) > 0 then
							Feedback.Play("MarketSoldOut", "interfaceVolume")
						end
						stock[offerRow.Id] = offerRow.Left
					end
					for _, at in { shelf, deal, detail } do
						for _, child in at:GetChildren() do
							if child:IsA("GuiObject") then
								child:Destroy()
							end
						end
					end
					local heads, tiles, height = MarketLogic.layout(rows)
					shelf.CanvasSize = UDim2.fromOffset(0, height + 6)
					for _, head in heads do
						text(shelf, {
							Name = "Section",
							Text = head.Text,
							TextSize = 22,
							TextColor3 = look.Accent:Lerp(Color3.new(1, 1, 1), 0.35),
							Position = UDim2.fromOffset(16, head.Y),
							Size = UDim2.fromOffset(400, 26),
						})
					end
					for i, r in rows do
						tile(r, tiles[i], i)
					end
					if offer then
						drawDeal(offer)
					end
					drawDetail(row)
				end
				local can = row.Left ~= 0 and money() >= row.Price
				Parts.setButton(buyButton, {
					Style = if can then "Green" else "Grey",
					Label = if row.Left ~= 0 then `BUY  {NumberFormat.Commas(row.Price)}` else "SOLD OUT",
				})
			end
			task.spawn(function()
				while root.Parent do
					local market = NetClient.LastMeta and NetClient.LastMeta.Market
					if market and shell:IsOpen() then
						clock.Text = "Restock in " .. PlayLogic.countdown(market.EndsAt, workspace:GetServerTimeNow())
					end
					task.wait(0.5)
				end
			end)
			return render
		end,
	})
end

return Market
