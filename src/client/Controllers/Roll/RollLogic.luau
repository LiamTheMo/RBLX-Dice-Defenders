--!strict
-- Roll menu logic: pure, no Instances. Display only: odds, prices, pity and every draw are the server's (Catalog.Roll,
-- Meta.Pity / RollAllowed / Gems, RollResult); nothing here decides anything.

local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

local ShopLogic = require(script.Parent.Parent.Shop.ShopLogic)

local RollLogic = {}

-- Display order of the odds rows, top to bottom (the existing row art); also the rarity rank, best first.
RollLogic.ORDER = { "Secret", "Mythic", "Legendary", "Epic", "Rare", "Common" }
RollLogic.BIG = 10 -- what the big roll button buys; with the Roll Max setting on, Catalog.Roll.MaxCount
RollLogic.MAX_MIN = 4 -- with fewer Gems it rolls what they cover, but only MORE rolls than this (5+)

-- Trailing zeros trimmed, at most `places` decimals (default 4): 0.01 -> "0.01%".
function RollLogic.pctText(n: number, places: number?): string
	local s = string.format(`%.{places or 4}f`, n)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return s .. "%"
end

-- The pool with this id in Catalog.Roll.Pools, or nil (no Catalog yet). A malformed pool (e.g. from a server
-- mid-update) also reads as nil, so every caller can index Odds, Prices, Dice, Featured and Pity freely.
function RollLogic.pool(catalog: any, id: string): any
	local roll = type(catalog) == "table" and catalog.Roll
	for _, pool in if type(roll) == "table" and type(roll.Pools) == "table" then roll.Pools else {} do
		if type(pool) == "table" and pool.Id == id then
			local whole = type(pool.Odds) == "table"
				and type(pool.Prices) == "table"
				and type(pool.Dice) == "table"
				and type(pool.Featured) == "table"
				and type(pool.Pity) == "table"
			return if whole then pool else nil
		end
	end
	return nil
end

-- The running Roll Potion's boost { Mul, Rarities } (Catalog.Roll.Luck, Meta.SuperRollUntil / RollPotionUntil; the Super one first), or nil.
function RollLogic.luck(catalog: any, meta: any, now: number): any
	local roll = type(catalog) == "table" and catalog.Roll
	if type(roll) ~= "table" or type(meta) ~= "table" then
		return nil
	elseif (meta.SuperRollUntil or 0) > now then
		return { Mul = roll.Luck.SuperMul, Rarities = roll.Luck.Rarities }
	end
	return if (meta.RollPotionUntil or 0) > now then roll.Luck else nil
end

-- What each rarity's odds are multiplied by: `luck` raises its rarities and Common gives up what they gain (Rules/Roll does the same).
local function boosts(pool: any, luck: any): { [string]: number }
	local out, extra, common = {}, 0, 0
	for _, odds in if luck then pool.Odds else {} do
		if luck.Rarities[odds.Rarity] then
			out[odds.Rarity] = luck.Mul
			extra += odds.Bp * (luck.Mul - 1)
		elseif odds.Rarity == "Common" then
			common = odds.Bp
		end
	end
	if common > 0 then
		out.Common = 1 - extra / common
	end
	return out
end

-- One row per ORDER rarity: the pool's basis points as a true percentage (Bp / 100); a rarity the pool leaves out is 0%.
-- No pool (no Catalog yet): no rows.
function RollLogic.oddsRows(pool: any, luck: any?): { { Rarity: string, Pct: number, Text: string } }
	local rows = {}
	if pool == nil then
		return rows
	end
	local bp, boost = {}, boosts(pool, luck)
	for _, odds in pool.Odds do
		bp[odds.Rarity] = odds.Bp * (boost[odds.Rarity] or 1)
	end
	for i, rarity in RollLogic.ORDER do
		local pct = (bp[rarity] or 0) / 100
		rows[i] = { Rarity = rarity, Pct = pct, Text = RollLogic.pctText(pct) }
	end
	return rows
end

-- Gems for `count` rolls of the pool (the single-roll price x count, less the VIP `discountPct`, rounded up), or nil.
-- Mirrors the server's Rules/Roll.Price; the server charges what it computes.
function RollLogic.price(pool: any, count: number, discountPct: number?): number?
	for _, p in if pool then pool.Prices else {} do
		if p.Count == 1 then
			return math.ceil(p[pool.Currency or "Gems"] * count * (100 - (discountPct or 0)) / 100)
		end
	end
	return nil
end

-- Rolls the big button would buy: every one the Gems cover, at most `cap`; 0 when none.
-- It is only usable when this is above MAX_MIN (RollLogic.maxUsable).
function RollLogic.maxCount(pool: any, gems: number?, discountPct: number?, cap: number): number
	local one = RollLogic.price(pool, 1, discountPct)
	if gems == nil or one == nil or one <= 0 then
		return 0
	end
	local n = math.min(cap, math.floor(gems / one))
	while n > 0 and RollLogic.price(pool, n, discountPct) > gems do -- rounding up can leave n one too many
		n -= 1
	end
	return n
end

function RollLogic.maxUsable(n: number): boolean
	return n > RollLogic.MAX_MIN
end

function RollLogic.canAfford(gems: number?, price: number?): boolean
	return gems ~= nil and price ~= nil and gems >= price
end

-- The two roll buttons, ROLL 1 and the big one: { Count, Price (in the pool's currency, or "-" before the Catalog), Enabled = allowed and
-- affordable }. The big one buys up to `cap` rolls; below MAX_MIN + 1 affordable rolls it shows the price of ten, disabled.
function RollLogic.buttons(
	pool: any,
	gems: number?,
	allowed: boolean,
	discountPct: number?,
	cap: number
): { { Count: number, Price: any, Enabled: boolean } }
	local n = RollLogic.maxCount(pool, gems, discountPct, cap)
	local usable = RollLogic.maxUsable(n)
	local one = RollLogic.price(pool, 1, discountPct)
	local count = if usable then n else RollLogic.BIG
	return {
		{ Count = 1, Price = one or "-", Enabled = allowed and RollLogic.canAfford(gems, one) },
		{ Count = count, Price = RollLogic.price(pool, count, discountPct) or "-", Enabled = allowed and usable },
	}
end

-- The shop column's rows: ShopLogic.items for these ids plus Sub (what it is worth in rolls), Tone (what it is) and Tag ("+50%").
function RollLogic.tiles(data: any, pool: any, ids: { string }, discountPct: number?): { any }
	local one = RollLogic.price(pool, 1, discountPct)
	local out = ShopLogic.items(data, ids)
	for _, item in out do
		local offer = ShopLogic.offer(data, item.Id)
		local coins = offer and offer.Rewards[1] and offer.Rewards[1].Amount -- of the pool's own currency
		item.Tone = if offer == nil
			then item.Id
			elseif offer.RollPotion then "Potion"
			elseif offer.SuperRollPotion then "Super"
			else "Money"
		item.Tag = item.Value and string.match(item.Value, "%+%d+%%")
		if item.Tone == "Money" then
			item.Sub = if one then `{coins // one} rolls` else ""
		elseif offer then
			local seconds = offer.SuperRollPotion or offer.RollPotion
			item.Sub = `x{if offer.SuperRollPotion then "2" else "1.5"} luck, {seconds // 60} min`
		elseif item.Id == ShopLogic.VIP_ID then
			item.Sub = string.match(item.Desc, "^[^\n]+")
		else
			item.Sub = "Rolls for you"
		end
	end
	return out
end

-- The pool's two guarantees as bars { Rarity, Count, Max }: its pity rarity and the Secret (Catalog Pity { Rarity, Max, Secret },
-- Meta.Pity {{Pool, Count, Secret}}; rolls made = 0 when absent).
function RollLogic.pityBars(pool: any, meta: any): { { Rarity: string, Count: number, Max: number } }
	local mine = {}
	for _, row in if meta and meta.Pity then meta.Pity else {} do
		if row.Pool == pool.Id then
			mine = row
		end
	end
	return {
		{ Rarity = pool.Pity.Rarity, Count = mine.Count or 0, Max = pool.Pity.Max },
		{ Rarity = "Secret", Count = mine.Secret or 0, Max = pool.Pity.Secret },
	}
end

function RollLogic.pityFraction(count: number, max: number): number
	if max <= 0 then
		return 0
	end
	return math.clamp(count / max, 0, 1)
end

local function tile(id: string, rarity: string)
	local info = Display.Dice[id]
	return { Id = id, Rarity = rarity, Name = if info then info.Name else id }
end

-- The odds window: per rarity (best first) { Rarity, Text, Dice = { { Id, Rarity, Name, Pct, Text, Featured } } }, the featured dice first, then by
-- name. Pct = the server's exact chance of that die in one roll.
function RollLogic.diceOdds(pool: any, luck: any?): { any }
	local groups, byRarity = {}, {}
	if pool == nil then
		return groups
	end
	local boost = boosts(pool, luck)
	for _, d in pool.Dice do
		local die: any = tile(d.Id, d.Rarity)
		die.Pct = (d.Pct or 0) * (boost[d.Rarity] or 1)
		die.Text = RollLogic.pctText(die.Pct)
		die.Featured = table.find(pool.Featured, d.Id) ~= nil
		byRarity[d.Rarity] = byRarity[d.Rarity] or {}
		table.insert(byRarity[d.Rarity], die)
	end
	for _, row in RollLogic.oddsRows(pool, luck) do
		local dice = byRarity[row.Rarity]
		if dice then
			table.sort(dice, function(a, b)
				if a.Featured ~= b.Featured then
					return a.Featured
				end
				return a.Name < b.Name
			end)
			table.insert(groups, { Rarity = row.Rarity, Text = row.Text, Dice = dice })
		end
	end
	return groups
end

-- The pool's Featured ids in their order, as rows of diceOdds.
function RollLogic.featured(pool: any, luck: any?): { any }
	local list = {}
	for _, group in RollLogic.diceOdds(pool, luck) do
		for _, die in group.Dice do
			if die.Featured then
				list[table.find(pool.Featured, die.Id)] = die
			end
		end
	end
	return list
end

-- The rolled dice whose film plays before the popup, each once. ready = DropFilms/Ready; onlyNew: with Skip Roll Animation on, only a first one.
function RollLogic.films(results, ready: { [string]: boolean }, onlyNew: boolean?): { string }
	local ids = {}
	for _, r in results do
		if ready[r.Id] and (r.New or not onlyNew) and not table.find(ids, r.Id) then
			table.insert(ids, r.Id)
		end
	end
	return ids
end

-- Short toast for a RollResult: "+1 Haze (new)", "+1 Manacite", "+10 dice (2 new)"; a Shiny look found comes first.
function RollLogic.resultToast(results: { any }): string
	for _, r in results do
		if r.Shiny then
			return `SHINY {tile(r.Id, r.Rarity).Name}!`
		end
	end
	if #results == 1 then
		local r = results[1]
		return `+1 {tile(r.Id, r.Rarity).Name}` .. (if r.New then " (new)" else "")
	end
	local new = 0
	for _, r in results do
		if r.New then
			new += 1
		end
	end
	return `{#results} dice` .. (if new > 0 then ` ({new} new)` else "")
end

return RollLogic
