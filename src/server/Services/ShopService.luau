-- Robux purchases: the ONLY code path that may yield in the Shop. MarketplaceService.ProcessReceipt runs
-- Rules/Shop.ProcessProduct (the grant is one no-yield block), then saves the profile at once and answers
-- PurchaseGranted only if the save landed. Never trusts anything but the receipt Roblox signs.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ShopConfig = require(script.Parent.Parent.Config.Shop)
local DiceConfig = require(script.Parent.Parent.Config.Dice)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Shop = require(script.Parent.Parent.Rules.Shop)
local ProfileService = require(script.Parent.ProfileService)

local ShopService = {}

-- The client's reward animation: what the receipt paid, in display terms (the random die of a bundle comes as a roll).
local function fxPayload(player: Player, offer, bundle)
	local profile = ProfileService.Get(player)
	local payload = { Offer = offer.Id, Gift = offer.Gift, Code = offer.Code, Dice = {}, DiceCount = {}, Items = {} }
	for key, amount in bundle do
		if key == "Gold" or key == "Gems" or key == "TraitCrystals" or key == "RaidTokens" or key == "Lapis" then
			if amount > 0 then
				payload[key] = amount
			end
		elseif key == "Dice" then
			for id, count in amount do
				table.insert(payload.Dice, id)
				payload.DiceCount[id] = count
			end
			table.sort(payload.Dice)
		elseif key == "Items" then
			for id, count in amount do
				table.insert(payload.Items, { Id = id, Amount = count })
			end
			table.sort(payload.Items, function(a, b)
				return a.Id < b.Id
			end)
		end
	end
	local rolled = if offer.RandomDie then { [offer.RandomDie] = true } else offer.Random -- rarities drawn at grant time
	if rolled then -- the client plays the roll cutscene for the drawn dice
		local results = {}
		for _, id in payload.Dice do
			local rarity = DiceConfig.Types[id].rarity
			if rolled[rarity] then
				local owned = if profile then profile.Dice[id] else nil -- { Level, Copies }: Copies 0 = just unlocked
				table.insert(results, { Id = id, Rarity = rarity, New = owned ~= nil and owned.Copies == 0 })
			end
		end
		if #results > 0 then
			payload.Roll = { Pool = "Bundle", Results = results }
		end
	end
	return payload
end

local function io(player: Player, onGrant: (() -> ())?)
	return {
		granted = function(offer, bundle)
			pcall(function()
				Net.Fire("PurchaseFx", player, fxPayload(player, offer, bundle))
			end)
		end,
		changed = function()
			ProfileService.MarkChanged(player)
			if onGrant then
				pcall(onGrant) -- Rules/Shop calls this right after the grant, before the yielding save
			end
		end,
		save = function(): boolean
			return (ProfileService.SaveNow(player)) == true
		end,
		warn = function(message: string)
			warn(message)
		end,
	}
end

local function decision(result: string): Enum.ProductPurchaseDecision
	return if result == "PurchaseGranted"
		then Enum.ProductPurchaseDecision.PurchaseGranted
		else Enum.ProductPurchaseDecision.NotProcessedYet
end

local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local profile = player and ProfileService.Get(player)
	if player == nil or profile == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox retries when they are back
	end
	local before = Analytics.Snap(profile)
	local offer = ShopConfig.ByProduct[receipt.ProductId]
	-- Settled inside io.changed (grant done, no yield yet): the diff holds only this purchase; the PurchaseId dedupe
	-- covers a retry after a failed save.
	local result = Shop.ProcessProduct(
		profile,
		receipt.ProductId,
		receipt.PurchaseId,
		io(player, function()
			if offer then
				Analytics.Purchase(player, profile, before, offer.Id, receipt.PurchaseId, offer.Price)
			end
		end)
	)
	return decision(result)
end

-- Studio only: the same grant code for a Robux offer, with a fake PurchaseId. Not a remote; from the command bar call
-- game.ServerStorage.StudioGrant:Invoke(player, offerId).
-- Yields (the save). Returns the same decision string as a receipt.
-- What a profile holds that a grant can raise: Gold, Gems, item counts and each die's copies (an unowned die = 0, a new one = 1+).
function ShopService.Holdings(profile)
	local dice = {}
	for id, die in profile.Dice do
		dice[id] = die.Copies + 1
	end
	return {
		Gold = profile.Gold,
		Gems = profile.Gems,
		TraitCrystals = profile.TraitCrystals or 0,
		RaidTokens = profile.RaidTokens or 0,
		Lapis = profile.Lapis or 0,
		Items = table.clone(profile.Items),
		Dice = dice,
	}
end

-- Plays the reward show for whatever the profile gained since `before` (ShopService.Holdings): quests, the daily gift, codes
-- and gem / gold shop buys all go through this, so every gain is shown the same way.
-- `random`: { [rarity] = any } of the dice drawn at grant time, so the client plays the roll cutscene for them.
-- `gift`: the notice line of an admin gift; the show then says ADMIN GIFT (in a match it is a banner with that line).
-- `code`: a redeemed code: like a gift, its rewards were not shown before, so each gets a card of its own.
-- Returns false when nothing that has a reward card was gained.
function ShopService.FireGain(
	player: Player,
	profile,
	before,
	random: { [string]: any }?,
	gift: string?,
	code: boolean?
): boolean
	local bundle = { Dice = {}, Items = {} }
	for _, key in { "Gold", "Gems", "TraitCrystals", "RaidTokens", "Lapis" } do
		local gain = (profile[key] or 0) - (before[key] or 0)
		if gain > 0 then
			bundle[key] = gain
		end
	end
	for id, count in profile.Items do
		local gain = count - (before.Items[id] or 0)
		if gain > 0 then
			bundle.Items[id] = gain
		end
	end
	for id, die in profile.Dice do
		local gain = die.Copies + 1 - (before.Dice[id] or 0)
		if gain > 0 then
			bundle.Dice[id] = gain
		end
	end
	if
		bundle.Gold
		or bundle.Gems
		or bundle.TraitCrystals
		or bundle.RaidTokens
		or bundle.Lapis
		or next(bundle.Items)
		or next(bundle.Dice)
	then
		pcall(function()
			Net.Fire(
				"PurchaseFx",
				player,
				fxPayload(player, { Id = "gain", Random = random, Gift = gift, Code = code }, bundle)
			)
		end)
		return true
	end
	return false
end

function ShopService.StudioGrant(player: Player, offerId: string): string
	if not RunService:IsStudio() then
		error("ShopService.StudioGrant is Studio-only")
	end
	local offer = ShopConfig.ById[offerId]
	local profile = ProfileService.Get(player)
	if offer == nil or offer.Currency ~= "Robux" or profile == nil then
		error("StudioGrant: unknown Robux offer or profile not loaded")
	end
	return Shop.Process(profile, offer, "studio-" .. HttpService:GenerateGUID(false), io(player))
end

function ShopService.Start()
	MarketplaceService.ProcessReceipt = processReceipt
	if RunService:IsStudio() then
		-- The command bar gets its own module copies (no loaded profiles), so it reaches the game's StudioGrant
		-- through this ServerStorage BindableFunction; ServerStorage never replicates to clients.
		local bindable = Instance.new("BindableFunction")
		bindable.Name = "StudioGrant"
		bindable.OnInvoke = ShopService.StudioGrant
		bindable.Parent = game:GetService("ServerStorage")
	end
end

return ShopService
