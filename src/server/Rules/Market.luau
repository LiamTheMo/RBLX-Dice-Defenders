-- The lobby market (Config/Market): what each shop sells today and one purchase. Pure, no yields. The client sends a shop and an offer id;
-- price, grant and the daily limit stay here. State: profile.Market = { Day = UTC day, B = { ["Gold.RollPotion"] = buys that day } }.
local Config = require(script.Parent.Parent.Config.Market)
local Dice = require(script.Parent.Parent.Config.Dice)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)

local Market = {}

local DAY = 86400

local function find(shop: any, id: any): any
	local def = if type(shop) == "string" then Config.Shops[shop] else nil
	for _, list in if def then { def.Offers, def.Pool or {} } else {} do
		for _, o in list do
			if o.Id == id then
				return o
			end
		end
	end
	return nil
end

-- What stands on the shelf on `day`: the fixed offers, then that day's picks of the pool (the same on every server).
local function shelf(shop: string, day: number): { any }
	local def = Config.Shops[shop]
	local out, pool, rng = table.clone(def.Offers), table.clone(def.Pool or {}), Random.new(day)
	for _ = 1, def.Picks or 0 do
		table.insert(out, table.remove(pool, rng:NextInteger(1, #pool)))
	end
	return out
end

function Market.Shape(shop: any, id: any): boolean
	return find(shop, id) ~= nil
end

-- What the offer gives on `day` (a fresh table); the daily essence walks through the legendary ones.
local function bundleOn(o: any, day: number): any
	if o.Id == "DailyEssence" then
		local pool = EvoMats.Pools.Legendary
		return { Items = { [pool[day % #pool + 1]] = 1 } }
	end
	return table.clone(o.Bundle)
end

-- The fixed offer a shop sells cheaper on `day`: another one every day, each once before any comes back.
function Market.Deal(shop: string, day: number): string
	local offers = Config.Shops[shop].Offers
	local step = if #offers % 3 == 0 then 1 else 3 -- a step that divides the count would skip offers
	return offers[(day * step) % #offers + 1].Id
end

local function priceOn(shop: string, o: any, day: number): number
	return if Market.Deal(shop, day) == o.Id then math.ceil(o.Price * (1 - Config.DealOff)) else o.Price
end

-- How many the player has of what a line gives: a counter, an item, or copies of a die (its own included).
local function owned(profile: any, give: any): number
	if give.Kind == "Die" then
		local die = profile.Dice[give.Id]
		return if die then die.Copies + 1 else 0
	elseif give.Id then
		return profile.Items[give.Id] or 0
	end
	return profile[give.Kind] or 0
end

local ABOUT = {
	Gems = "Roll for new dice with them.",
	Gold = "Levels up and evolves your dice.",
	TraitCrystals = "One crystal rerolls the trait of a die.",
}

local function bought(profile: any, day: number, key: string): number
	local state = profile.Market
	return if type(state) == "table" and state.Day == day then state.B[key] or 0 else 0
end

-- Today's counts of a stored state; anything unknown or malformed drops out.
function Market.Clean(stored: any): any
	local out = { Day = 0, B = {} }
	if type(stored) ~= "table" or not Validate.IsInt(stored.Day, 0, Validate.MAX_INT) then
		return out
	end
	out.Day = stored.Day
	for shop in Config.Shops do
		for _, o in shelf(shop, stored.Day) do
			local n = if type(stored.B) == "table" then stored.B[`{shop}.{o.Id}`] else nil
			if Validate.IsInt(n, 1, Validate.MAX_INT) then
				out.B[`{shop}.{o.Id}`] = n
			end
		end
	end
	return out
end

-- Buys one offer. Codes: BadArgs, Locked (the shop's feature is closed to this player), SoldOut (today's limit, or not on today's shelf),
-- Insufficient, or another Rewards.Apply code. A refusal changes nothing.
function Market.Buy(profile: any, shop: any, id: any, now: number, isAdmin: boolean?): (boolean, string?)
	local o = find(shop, id)
	if o == nil then
		return false, "BadArgs"
	end
	local lock = Config.Shops[shop].Lock
	if lock and not FeatureLocks.CanAccess(lock, isAdmin == true) then
		return false, "Locked"
	end
	local day, key = now // DAY, `{shop}.{id}`
	local n = bought(profile, day, key)
	if n >= (o.Limit or math.huge) or not table.find(shelf(shop, day), o) then
		return false, "SoldOut"
	end
	local bundle = bundleOn(o, day)
	bundle[Config.Shops[shop].Currency] = -priceOn(shop, o, day)
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	if type(profile.Market) ~= "table" or profile.Market.Day ~= day then
		profile.Market = { Day = day, B = {} }
	end
	profile.Market.B[key] = n + 1
	return true, nil
end

-- Meta.Market: { EndsAt (the next restock), Gold = rows, Raid = rows, Uruk = rows }, row = { Id, Give (one Rewards.Lines line), Name?, Rarity?, About?, Own,
-- Section, Price, Was? (today's deal: the usual price), Left?, Limit? (both nil: no limit) }.
function Market.View(profile: any, now: number): any
	local day = now // DAY
	local view: any = { EndsAt = (day + 1) * DAY }
	for shop in Config.Shops do
		local rows = {}
		for i, o in shelf(shop, day) do
			local give = Rewards.Lines(bundleOn(o, day))[1]
			local known = Inventory.Items[give.Id] or Display.Dice[give.Id] or {} -- a currency has no entry
			rows[i] = {
				Id = o.Id,
				Give = give,
				Name = known.Name,
				Rarity = known.Rarity,
				About = known.Description or ABOUT[give.Kind] or (Dice.Types[give.Id] or {}).description,
				Own = owned(profile, give),
				Section = o.Section,
				Price = priceOn(shop, o, day),
				Was = if Market.Deal(shop, day) == o.Id then o.Price else nil,
				Left = if o.Limit then math.max(0, o.Limit - bought(profile, day, `{shop}.{o.Id}`)) else nil,
				Limit = o.Limit,
			}
		end
		view[shop] = rows
	end
	return view
end

return Market
