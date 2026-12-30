-- What a price press does, for every menu that sells shop offers or passes (Shop, Roll): Purchase.Press(id, toast), id = an offer or a pass card.
-- A Gold or Gems offer sends Buy(id); an available Robux offer only prompts the developer product (the server grants it from the Marketplace
-- receipt); a pass prompts the game pass (the server learns of it from PromptGamePassPurchaseFinished). One press at a time.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local NetClient = require(script.Parent.Parent.NetClient)
local ShopLogic = require(script.Parent.ShopLogic)

local PRESS_COOLDOWN = 0.1 -- UX throttle only (10 presses per second)
local REPLIES = {
	Insufficient = "Not enough currency",
	SoldOut = "Already purchased",
	UnknownOffer = "Not available yet",
	NotAvailable = "Not available yet",
	Overflow = "You can't hold that much",
	NotLoaded = "Still loading",
	NotOwner = "This server is in use",
	Throttled = "Too fast, try again",
	RateLimited = "Too fast, try again",
	Network = "Connection problem",
	Error = "Something went wrong",
}
local flight = ShopLogic.guard()

local Purchase = {}

function Purchase.Press(id: string, toast: (string) -> ())
	if not flight.begin() then
		return
	end
	local d = ShopLogic.data(NetClient.LastCatalog, NetClient.LastMeta, NetClient.Last)
	local passKey = ShopLogic.passKey(id)
	if passKey then
		task.delay(PRESS_COOLDOWN, flight.finish)
		local pass = d and d[passKey]
		if pass and pass.Offer then
			pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, Players.LocalPlayer, pass.Offer.PassId)
		end
		return
	end
	local offer = ShopLogic.offer(d, id)
	local action, arg = ShopLogic.press(offer, d)
	if action == "Buy" then
		task.spawn(function()
			local ok, code = NetClient.Request("Buy", id)
			if not ok then -- a success shows in the balance and the flying icons: no "Bought" toast
				toast(REPLIES[code] or tostring(code))
			end
			task.delay(PRESS_COOLDOWN, flight.finish)
		end)
		return
	end
	task.delay(PRESS_COOLDOWN, flight.finish)
	if action == "Prompt" then
		-- Robux for Gems / random dice: the server's PlayerPolicy answer (Meta.GemBuyAllowed; false until it arrives = fail closed)
		if (offer :: any).PaidRandom and not (NetClient.LastMeta and NetClient.LastMeta.GemBuyAllowed == true) then
			toast("Gem purchases aren't available in your region")
			return
		end
		pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, Players.LocalPlayer, arg) -- the server grants on the receipt
	else
		toast(arg)
	end
end

return Purchase
