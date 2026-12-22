-- One-time Starter bundle popup: shown once when the player finishes Guidebook chapter I (Lobby decides when). Reward cells (one square
-- size), a calm "ONE-TIME OFFER" label (no timer), BUY (the Shop's own purchase prompt) and NOT NOW.
-- StarterOffer.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- The client holds no rules: the server grants on the receipt; the price and contents come from Catalog.Shop.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Bag = require(script.Parent.Parent.Bag.Parts)
local NetClient = require(script.Parent.Parent.NetClient)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shell = require(script.Parent.Parent.Bag.Shell)
local ShopLogic = require(script.Parent.Parent.Shop.ShopLogic)
local StarterOfferLogic = require(script.Parent.StarterOfferLogic)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "StarterOfferClose"
local W, H = 640, 380
local SIDE, GAP = 96, 12 -- every cell is this one square size

local StarterOffer = {}
StarterOffer.__index = StarterOffer

function StarterOffer.new(parent, deps)
	local self = setmetatable({}, StarterOffer)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "StarterOffer",
		free = true,
		window = { W = W, H = H },
		banner = { text = "STARTER PACK" },
	})
	local conns = {}
	local CW = W - 44
	local root = make("Frame", {
		Name = "StarterOffer",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CW, H - 84),
		ZIndex = 22,
	}, shell.Slots.Content)
	make("UIScale", {}, root)
	Bag.text(root, {
		Name = "Tag",
		Text = "ONE-TIME OFFER",
		TextSize = 26,
		TextColor3 = Color3.fromRGB(255, 214, 80),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 0),
		Size = UDim2.fromOffset(CW - 20, 34),
		ZIndex = 24,
	}, 3)
	local cells =
		make("Frame", { Name = "Cells", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 22 }, root)
	local note = Bag.text(root, {
		Name = "Note",
		Text = "",
		TextSize = 22,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 168),
		Size = UDim2.fromOffset(CW - 20, 28),
		ZIndex = 24,
	}, 2)
	local buy = Bag.button(root, {
		Name = "Buy",
		Style = "Green",
		Label = "BUY",
		TextSize = 30,
		Size = UDim2.fromOffset(260, 64),
	})
	buy.AnchorPoint, buy.Position, buy.ZIndex = Vector2.new(1, 0), UDim2.fromOffset(CW / 2 - 10, 214), 24
	local later = Bag.button(root, {
		Name = "NotNow",
		Style = "Grey",
		Label = "NOT NOW",
		TextSize = 30,
		Size = UDim2.fromOffset(200, 64),
	})
	later.AnchorPoint, later.Position, later.ZIndex = Vector2.zero, UDim2.fromOffset(CW / 2 + 10, 214), 24

	local function data()
		return ShopLogic.data(NetClient.LastCatalog, NetClient.LastMeta, NetClient.Last)
	end
	local function draw(): boolean
		cells:ClearAllChildren()
		local d = data()
		local offer = ShopLogic.offer(d, StarterOfferLogic.OFFER_ID)
		if offer == nil or ShopLogic.status(offer, d) == "Owned" then
			return false
		end
		local chips, extra = StarterOfferLogic.chips(offer)
		note.Text = extra or ""
		local x0 = (CW - (#chips * SIDE + (#chips - 1) * GAP)) / 2
		for i, chip in chips do
			RewardCell.Build(cells, chip, x0 + (i - 1) * (SIDE + GAP), 48, SIDE, 23, i, true)
		end
		local blocked = ShopLogic.status(offer, d) == "Region" -- greyed, the press still toasts why
		Bag.setButton(buy, { Label = if blocked then "NOT IN YOUR REGION" else `BUY  R$ {ShopLogic.priceText(offer.Price)}`, Enabled = not blocked })
		return true
	end

	table.insert(
		conns,
		buy.Activated:Connect(function()
			local d = data()
			local offer = ShopLogic.offer(d, StarterOfferLogic.OFFER_ID)
			local action, arg = ShopLogic.press(offer, d)
			if action ~= "Prompt" then
				toast(tostring(arg))
				return
			end
			if (offer :: any).PaidRandom and not (NetClient.LastMeta and NetClient.LastMeta.GemBuyAllowed == true) then
				toast("Gem purchases aren't available in your region")
				return
			end
			pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, Players.LocalPlayer, arg) -- the server grants on the receipt
			shell:Close()
		end)
	)
	table.insert(
		conns,
		later.Activated:Connect(function()
			shell:Close()
		end)
	)
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close() -- a match started
			end
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() or not draw() then
			return
		end
		shell:Open()
		hud:SetBagMode(true, "StarterOffer")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function StarterOffer:Open()
	self._open()
end

function StarterOffer:Close()
	self.Shell:Close()
end

function StarterOffer:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function StarterOffer:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function StarterOffer:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return StarterOffer
