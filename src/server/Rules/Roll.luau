-- The Roll rule (docs/GDD.md): paid random dice from a Config/Roll pool. Pure, no yields. The client sends
-- only (pool, count); odds, prices, pity and the Random stay on the server. Buy validates fully, pays ONE Rewards.Apply
-- bundle (the Gems cost and the dice), and writes the pity counter and Stats.Rolls only after it landed.
local RollConfig = require(script.Parent.Parent.Config.Roll)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)
local Economy = require(script.Parent.Economy)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)

local Roll = {}

Roll.TOTAL_BP = 10_000 -- one roll draws 1..TOTAL_BP against the pool's Odds
Roll.MAX_COUNT = RollConfig.MaxCount

-- What `count` rolls cost in the pool's Currency: its single-roll price x count, less `discountPct` (VIP), rounded up. nil = no such pool price.
function Roll.Price(pool, count: number, discountPct: number?): number?
	if not Validate.IsInt(count, 1, Roll.MAX_COUNT) then
		return nil
	end
	local unit = nil
	for _, p in pool.Prices do
		if p.Count == 1 then
			unit = p[pool.Currency]
		end
	end
	if unit == nil then
		return nil
	end
	return math.ceil(unit * count * (100 - (discountPct or 0)) / 100)
end

-- RemoteGuard validator for (pool, count): pool a string of 1..16 bytes, count an integer in 1..MAX_COUNT.
function Roll.Shape(pool: any, count: any): boolean
	return type(pool) == "string" and #pool >= 1 and #pool <= 16 and Validate.IsInt(count, 1, Roll.MAX_COUNT)
end

-- What the running Roll Potion multiplies the lucky rarities by, or nil: the Super one before the normal one.
function Roll.Luck(profile: any, now: number): number?
	return if profile.SuperRollUntil > now
		then RollConfig.SuperLuckMul
		elseif profile.RollPotionUntil > now then RollConfig.LuckMul
		else nil
end

-- One roll: a Secret when `secret` (rolls since the last Secret) reached Pity.Secret - 1, the pity die when `pity` (rolls since the last
-- Pity.Rarity die) reached Max - 1 (it waits one roll when both are due), else a weighted rarity;
-- then a die of it, the featured ones first (Config/Roll.Split). `forced` (an admin's RollForce) names the rarity instead. Returns ({Id, Rarity}, new pity, new secret).
local function drawOne(pity: number, secret: number, pool, rng, luck: number?, forced: string?, featured: { string }?)
	local rarity = nil -- odds summing below TOTAL_BP leave it nil and throw before anything is written
	local extra = 0 -- Roll Potion: weight the boosted rarities gain, taken from Common
	if luck then
		for _, odds in pool.Odds do
			if RollConfig.LuckRarities[odds.Rarity] then
				extra += odds.Bp * (luck - 1)
			end
		end
	end
	if forced and pool.ByRarity[forced] then
		rarity = forced
	elseif secret >= pool.Pity.Secret - 1 then
		rarity = "Secret"
	elseif pity >= pool.Pity.Max - 1 then
		rarity = pool.Pity.Rarity
	else
		-- luck odds are fractional basis points, so that draw is continuous; the normal one stays an integer draw
		local roll = if luck then rng:NextNumber() * Roll.TOTAL_BP else rng:NextInteger(1, Roll.TOTAL_BP)
		for _, odds in pool.Odds do
			local bp = odds.Bp
			if luck and RollConfig.LuckRarities[odds.Rarity] then
				bp *= luck
			elseif luck and odds.Rarity == "Common" then
				bp -= extra
			end
			if bp > 0 then
				roll -= bp
				if roll <= 0 then
					rarity = odds.Rarity
					break
				end
			end
		end
	end
	local up, rest, share = RollConfig.Split(pool.ByRarity[rarity], featured or {})
	local list = if share == 1 or (share > 0 and rng:NextNumber() < share) then up else rest
	local id = list[rng:NextInteger(1, #list)]
	return { Id = id, Rarity = rarity },
		if rarity == pool.Pity.Rarity then 0 else math.min(pity + 1, pool.Pity.Max - 1),
		if rarity == "Secret" then 0 else math.min(secret + 1, pool.Pity.Secret - 1)
end

-- `count` single rolls in a row, both pity counters carried through each. Returns ({{Id, Rarity}}, new pity, new secret).
-- `force` = {Rarity, Left}: the first `Left` rolls are that rarity (read only here; Buy spends it after the draw landed).
-- `featured` = the ids on the banner right now; nil = every die of a rarity is equal.
function Roll.Draw(
	pity: number,
	pool,
	count: number,
	rng,
	luck: number?, -- see Roll.Luck
	force: any?,
	featured: { string }?,
	secretPity: number?
): ({ any }, number, number)
	local results, secret = {}, secretPity or 0
	for i = 1, count do
		local forced = if force and i <= force.Left then force.Rarity else nil
		results[i], pity, secret = drawOne(pity, secret, pool, rng, luck, forced, featured)
	end
	return results, pity, secret
end

-- Buys `count` rolls of `poolId` for a Shape-valid request. `allowed` must be exactly true (the player's cached
-- paid-random-item policy). Codes, in order: UnknownPool, UnknownPrice, Restricted, Insufficient, then a Rewards.Apply
-- code (Overflow). Returns (true, nil, {Pool, Results = {{Id, Rarity, New, Shiny}}, Pity}); New = that die was not owned before
-- this roll (so only its first copy in a ROLL 10). Shiny = this copy also brought the die's Shiny card (one per die).
function Roll.Buy(
	profile: any,
	poolId: string,
	count: number,
	allowed: any,
	rng,
	discountPct: number?,
	luck: number?, -- see Roll.Luck
	force: any?, -- {Rarity, Left}: an admin's forced rarity for the next rolls; spent here once the roll landed
	featured: { string }? -- the banner's dice (Config/Roll.FeaturedAt)
): (boolean, string?, any)
	local pool = RollConfig.ById[poolId]
	if pool == nil then
		return false, "UnknownPool", nil
	end
	local price = Roll.Price(pool, count, discountPct)
	if price == nil then
		return false, "UnknownPrice", nil
	elseif allowed ~= true then
		return false, "Restricted", nil
	elseif type(profile[pool.Currency]) ~= "number" or profile[pool.Currency] < price then
		return false, "Insufficient", nil
	end
	local results, pity, secret = Roll.Draw(
		profile.RollPity[poolId] or 0,
		pool,
		count,
		rng,
		luck,
		force,
		featured,
		profile.RollSecretPity[poolId]
	)
	local dice, rows = {}, {}
	for i, r in results do
		rows[i] = { Id = r.Id, Rarity = r.Rarity, New = profile.Dice[r.Id] == nil and dice[r.Id] == nil }
		dice[r.Id] = (dice[r.Id] or 0) + 1
	end
	local shiny = Rewards.ShinyLuck(dice, rng)
	local told = {}
	for _, row in rows do
		if shiny[row.Id] and not told[row.Id] then
			told[row.Id], row.Shiny = true, true
		end
	end
	local ok, code = Rewards.Apply(profile, { [pool.Currency] = -price, Dice = dice, Shiny = shiny })
	if not ok then
		return false, code, nil
	end
	profile.RollPity[poolId], profile.RollSecretPity[poolId] = pity, secret
	if force then
		force.Left = math.max(0, force.Left - count)
	end
	profile.Stats.Rolls = math.min(Economy.MAX, profile.Stats.Rolls + count)
	return true, nil, { Pool = poolId, Results = rows, Pity = pity }
end

return Roll
