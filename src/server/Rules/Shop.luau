-- The Shop rules (docs/_archive/MVP.md "Shop"). Pure, no yields. Buy: a Gold or Gems offer for the Buy remote, ONE Rewards.Apply
-- bundle (the price as a negative counter plus the grant), then Purchases. Receipt/Process: a Robux offer granted by a
-- Marketplace receipt, exactly once per PurchaseId (Profile.Receipts, newest Config/Shop.MaxReceipts). Prices and grants
-- come from Config/Shop: the client sends only an offer id.
local DiceConfig = require(script.Parent.Parent.Config.Dice)
local ShopConfig = require(script.Parent.Parent.Config.Shop)
local Rating = require(script.Parent.Rating)
local Rewards = require(script.Parent.Rewards)

local Balance = require(script.Parent.Parent.Config.Balance)

local bossOnly = {}
for _, id in Balance.BossDice do
	bossOnly[id] = true
end

local Shop = {}

Shop.MAX_RECEIPT_ID = 64 -- bytes of a stored PurchaseId
Shop.Rng = Random.new() -- the random die of a RandomDie offer; tests swap it
Shop.Now = os.time -- the clock RollPotion adds to; tests swap it

-- Every die a RandomDie offer can give: `rarity`, no boss drops, sorted (a seeded Rng is repeatable). The draw is uniform over
-- this list, so each die's odds are 1 / #list: the Catalog publishes the list for the odds disclosure.
local function randomPool(rarity: string): { string }
	local ids = {}
	for id, d in DiceConfig.Types do
		if d.rarity == rarity and not bossOnly[id] then -- boss-drop Mythics never come from a bundle
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end
Shop.RandomPool = randomPool

local function randomDie(rarity: string): string
	local ids = randomPool(rarity)
	return ids[Shop.Rng:NextInteger(1, #ids)]
end

Shop.RandomDie = randomDie -- Claims draws milestone dice with it

-- RemoteGuard validator for (offerId): a string of 1..16 bytes.
function Shop.Shape(offerId: any): boolean
	return type(offerId) == "string" and #offerId >= 1 and #offerId <= 16
end

local function bought(profile, offer): number
	local purchases = profile.Purchases
	return if type(purchases) == "table" and type(purchases[offer.Id]) == "number" then purchases[offer.Id] else 0
end

-- Pays and grants `offer` in one Rewards.Apply; a limited offer counts after it landed. Returns (ok, code?, bundle?).
local function pay(profile, offer, price: number?): (boolean, string?, any?)
	local bundle = table.clone(offer.Grant)
	if offer.DrRestore and Rating.Restorable(profile.Rating) <= 0 then
		bundle.Gems = offer.RestoreFallbackGems -- nothing to restore (a newer match settled): the charge is compensated
	end
	if offer.DoubleRun then
		local run = profile.DoubleRun
		if type(run) == "table" and run.RunId ~= 0 and next(run.Bundle) ~= nil then
			bundle = table.clone(run.Bundle) -- the run's reward a second time
		else
			bundle.Gems = offer.DoubleFallbackGems -- nothing left to double (a replay, a refused settle): the charge is compensated
		end
	end
	if price then
		bundle[offer.Currency] = -price
	end
	if offer.FirstBonus and bought(profile, offer) == 0 then
		bundle.Gems *= 2 -- the first purchase of a gem pack pays double
	end
	if offer.RandomDie then
		bundle.Dice = { [randomDie(offer.RandomDie)] = 1 }
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if ok and offer.RollPotion then
		profile.RollPotionUntil = math.max(profile.RollPotionUntil, Shop.Now()) + offer.RollPotion -- potions stack their time
	end
	if ok and offer.TabletPotion then
		profile.TabletPotionUntil = math.max(profile.TabletPotionUntil, Shop.Now()) + offer.TabletPotion
	end
	if ok and offer.DrRestore then
		Rating.Restore(profile.Rating) -- a no-op when the compensation above replaced it
	end
	if ok and offer.DoubleRun then
		profile.DoubleRun = { RunId = 0, Bundle = {} } -- once: a second receipt pays the fallback Gems
	end
	if ok and (offer.Limit or offer.FirstBonus) then
		-- capped: a paid receipt past the limit still grants (below), and the save must stay within 0..Limit
		profile.Purchases[offer.Id] = math.min(offer.Limit or 1, bought(profile, offer) + 1)
	end
	return ok, code, if ok then bundle else nil
end

-- Buys a Gold or Gems offer. Codes: UnknownOffer, NotAvailable (Robux offers), SoldOut, then a Rewards.Apply code
-- (Insufficient, Overflow). A refusal leaves the profile untouched.
function Shop.Buy(profile: any, offerId: string): (boolean, string?)
	local offer = ShopConfig.ById[offerId]
	if offer == nil then
		return false, "UnknownOffer"
	elseif offer.Currency == "Robux" then
		return false, "NotAvailable"
	elseif offer.Limit and bought(profile, offer) >= offer.Limit then
		return false, "SoldOut"
	end
	return pay(profile, offer, offer.Price)
end

export type Io = {
	changed: () -> (),
	save: () -> boolean,
	warn: (string) -> (),
	granted: ((offer: any, bundle: any) -> ())?, -- what a receipt just paid (the client's reward animation)
}

-- Grants a Robux `offer` for Marketplace `purchaseId` exactly once, then saves. Everything up to `save` is one no-yield
-- block; only io.save yields. Returns "PurchaseGranted" ONLY when the id is on the profile AND the save landed, else
-- "NotProcessedYet" (Roblox retries; the retry finds the id and only saves again). A receipt is always paid for: a
-- limited offer bought again past its Limit (two prompts, a second device, a stale Meta) still grants, because the
-- player was charged; the Limit only gates the client's prompt.
function Shop.Process(profile: any, offer: any, purchaseId: any, io: Io): string
	if type(purchaseId) ~= "string" or #purchaseId < 1 or #purchaseId > Shop.MAX_RECEIPT_ID then
		io.warn("[Shop] receipt with a bad PurchaseId")
		return "NotProcessedYet"
	end
	local receipts = profile.Receipts
	if table.find(receipts, purchaseId) == nil then
		local ok, code, bundle = pay(profile, offer, nil)
		if ok and io.granted then
			io.granted(offer, bundle)
		end
		if not ok then
			-- Overflow at the 1e9 cap: Roblox keeps retrying, so the grant lands once the player has room again.
			io.warn(`[Shop] cannot grant {offer.Id} for {purchaseId}: {tostring(code)}`)
			return "NotProcessedYet"
		end
		table.insert(receipts, purchaseId)
		while #receipts > ShopConfig.MaxReceipts do
			table.remove(receipts, 1)
		end
		io.changed()
	end
	return if io.save() == true then "PurchaseGranted" else "NotProcessedYet"
end

-- Process for a Marketplace ProductId; an unknown one is NotProcessedYet.
function Shop.ProcessProduct(profile: any, productId: any, purchaseId: any, io: Io): string
	local offer = ShopConfig.ByProduct[productId]
	if offer == nil then
		io.warn("[Shop] receipt for an unknown ProductId " .. tostring(productId))
		return "NotProcessedYet"
	end
	return Shop.Process(profile, offer, purchaseId, io)
end

return Shop
