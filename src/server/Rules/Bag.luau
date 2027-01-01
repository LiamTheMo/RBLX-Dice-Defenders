-- The BagAction rule (docs/GDD.md): sell, use, lock and unlock Items (shards included); equip and
-- unequip Cosmetics. Pure, no yields. Each action validates fully, then makes ONE change (Sell and Use:
-- one Rewards.Apply bundle), so a rejection leaves the profile untouched. Prices and Use bundles come
-- from Config/Inventory: the client sends only an action, an id and a quantity.
local Dice = require(script.Parent.Parent.Config.Dice)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)
local Economy = require(script.Parent.Economy)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)

local Bag = {}

Bag.Now = os.time -- the clock a potion adds to; tests swap it

Bag.MAX_QTY = 1_000_000 -- per request; the client's stepper mirrors it (BagLogic.MAX_QTY)

local ACTIONS = { Sell = true, Use = true, Equip = true, Unequip = true, Tablet = true, Shiny = true }

-- RemoteGuard validator for (action, id, qty): a known action; id a string of 0..16 bytes, "" only with
-- Unequip (= unequip all); qty an integer in 1..MAX_QTY, and 1 unless the action is Sell, Use or Tablet.
function Bag.Shape(action: any, id: any, qty: any): boolean
	if type(action) ~= "string" or ACTIONS[action] == nil then
		return false
	elseif type(id) ~= "string" or #id > 16 or (id == "" and action ~= "Unequip") then
		return false
	end
	return Validate.IsInt(qty, 1, Bag.MAX_QTY)
		and (qty == 1 or action == "Sell" or action == "Use" or action == "Tablet")
end

-- ("Items", config entry) for a stackable id, else nil.
local function stack(id: string): (string?, any)
	if Inventory.Items[id] then
		return "Items", Inventory.Items[id]
	end
	return nil, nil
end

-- NotOwned or Insufficient for spending `qty` of a stack, else nil.
local function spendable(profile, kind: string, id: string, qty: number): string?
	local owned = profile[kind][id]
	if owned == nil then
		return "NotOwned"
	elseif type(owned) ~= "number" or owned < qty then
		return "Insufficient"
	end
	return nil
end

local function sell(profile, id: string, qty: number): (boolean, string?)
	local kind, entry = stack(id)
	if kind == nil then
		return false, "UnknownItem"
	elseif entry.Sell == nil then
		return false, "NotSellable"
	end
	local refused = spendable(profile, kind, id, qty)
	if refused then
		return false, refused
	end
	local gold = entry.Sell * qty -- <= 1e9 * 1e6, exact in a double
	if gold > Economy.MAX then
		return false, "Overflow"
	end
	return Rewards.Apply(profile, { Gold = gold, [kind] = { [id] = -qty } })
end

-- Use bundles are counters only (Rules/Catalog labels Gold, Gems and Xp), each scaled by qty. A potion adds its time to what is left.
local function use(profile, id: string, qty: number): (boolean, string?)
	local kind, entry = stack(id)
	if kind == nil then
		return false, "UnknownItem"
	elseif kind ~= "Items" or (entry.Use == nil and entry.Potion == nil) then
		return false, "NotUsable"
	end
	local refused = spendable(profile, kind, id, qty)
	if refused then
		return false, refused
	end
	local bundle: any = { Items = { [id] = -qty } }
	for key, amount in entry.Use or {} do
		if amount * qty > Economy.MAX then
			return false, "Overflow"
		end
		bundle[key] = amount * qty
	end
	local ok, code = Rewards.Apply(profile, bundle)
	local potion = entry.Potion
	if ok and potion then
		local now, seconds = Bag.Now(), potion.Seconds * qty
		if potion.Pauses and profile[potion.Pauses] > now then -- the weaker potion's time goes on after this one
			profile[potion.Pauses] += seconds
		end
		profile[potion.Until] = math.max(profile[potion.Until], potion.After and profile[potion.After] or 0, now)
			+ seconds
	end
	return ok, code
end

-- Tablet (action; the shard item): `id` is an owned die; `qty` shards of that die's rarity each become one spare copy of it.
local function tablet(profile, dieId: string, qty: number): (boolean, string?)
	local die = Dice.Types[dieId]
	if die == nil then
		return false, "UnknownItem"
	elseif profile.Dice[dieId] == nil then
		return false, "NotOwned"
	end
	local tabletId = Inventory.TabletOf[die.rarity]
	if tabletId == nil then
		return false, "UnknownItem"
	end
	local refused = spendable(profile, "Items", tabletId, qty)
	if refused then
		return false, refused
	end
	local ok, code = Rewards.Apply(profile, { Dice = { [dieId] = qty }, Items = { [tabletId] = -qty } })
	if ok then
		profile.Stats.Tablets = math.min(Economy.MAX, profile.Stats.Tablets + qty)
	end
	return ok, code
end

local function equip(profile, id: string): (boolean, string?)
	local cosmetic = Inventory.Cosmetics[id]
	if cosmetic == nil then
		return false, "UnknownItem"
	elseif profile.Cosmetics.Owned[id] ~= true then
		return false, "NotOwned"
	end
	profile.Cosmetics.Equipped[cosmetic.Slot] = id -- replaces whatever that slot held
	return true, nil
end

local function unequip(profile, id: string): (boolean, string?)
	local equipped = profile.Cosmetics.Equipped
	if id == "" then
		table.clear(equipped)
		return true, nil
	end
	local cosmetic = Inventory.Cosmetics[id]
	if cosmetic == nil then
		return false, "UnknownItem"
	end
	if equipped[cosmetic.Slot] == id then
		equipped[cosmetic.Slot] = nil
	end
	return true, nil
end

-- Shiny: puts the Shiny look of an owned die on or off; needs a card of it (Shared/TradeRules). `id` is the die.
local function shiny(profile, id: string): (boolean, string?)
	local entry = profile.Dice[id]
	if entry == nil or TradeRules.Look(profile, id) == nil then
		return false, "NotOwned"
	end
	entry.ShinyOff = if entry.ShinyOff then nil else true
	return true, nil
end

-- Runs one Shape-valid BagAction. Codes: UnknownItem, NotOwned, Insufficient, NotSellable,
-- NotUsable, Overflow (or another Rewards.Apply code for a corrupt stored value).
function Bag.Act(profile: any, action: string, id: string, qty: number): (boolean, string?)
	if action == "Sell" then
		return sell(profile, id, qty)
	elseif action == "Use" then
		return use(profile, id, qty)
	elseif action == "Tablet" then
		return tablet(profile, id, qty)
	elseif action == "Equip" then
		return equip(profile, id)
	elseif action == "Unequip" then
		return unequip(profile, id)
	elseif action == "Shiny" then
		return shiny(profile, id)
	end
	return false, "UnknownItem"
end

return Bag
