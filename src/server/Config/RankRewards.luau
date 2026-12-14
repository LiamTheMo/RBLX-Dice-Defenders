-- 1v1 trophy road (Random Dice: PvP Defense pays boxes / dice at trophy milestones, bigger as the class rises): a step every
-- STEP DR, each claimable once when the player's DR is at least its `DR`. Everything it pays feeds Co-op too: Gold and Gems
-- (rolls, upgrades), account XP, upgrade tablets and random dice for the deck: 1000 DR is a random Legendary, 2000 DR a random
-- Mythic (boss dice never come from a bundle), and the steps between pay tablets and smaller dice. Gold keeps counting past Gold III, so the road
-- runs on to MAX_DR. Ids key saved flags (stored beside the play milestones in profile.Milestones): never reuse a DR id for a
-- different step. A claimed step is re-armed when a Duel loss drops DR below it (Rating.Apply), so it pays again on the climb
-- back. All amounts are *tune*; Random = { [rarity] = n } is drawn at claim time.
local STEP, STEPS = 100, 150 -- 100 DR .. 15000 DR

-- One rarity per DR band for the tablets and the small dice: Rare for the first two steps, Epic up to 2000 DR, Legendary after.
local function tier(dr: number): string
	return if dr <= 200 then "Rare" elseif dr <= 2000 then "Epic" else "Legendary"
end

local function entry(n: number)
	local dr = n * STEP
	local rarity = tier(dr)
	-- Step 1 pays 1000 Gold / 750 Gems; every step after adds 100 Gold and 50 Gems
	local reward = { Gems = 700 + 50 * n, Gold = 900 + 100 * n, Xp = 20 + 4 * n }
	local count = if rarity == "Rare" then 3 elseif rarity == "Epic" then 2 else 1
	reward.Items = { ["Tablet" .. rarity] = if n % 5 == 0 then count * 3 else count } -- three times as many each 500 DR
	local random
	if n % 10 == 0 then -- every 1000 DR: 1000 a Legendary, 2000 a Mythic, then they alternate (never a boss die)
		random = { [if n % 20 == 0 then "Mythic" else "Legendary"] = 1 }
	else -- every step pays a die of the band's rarity (the first step two)
		random = { [rarity] = if n == 1 then 2 else 1 }
		if n % 5 == 0 then -- every 500 DR: one more
			random[rarity] += 1
		end
	end
	if n % 30 == 0 then -- every 3000 DR (a new rank): tripled Gems and Gold and one more Legendary
		reward.Gems *= 3
		reward.Gold *= 3
		random = random or {}
		random.Legendary = (random.Legendary or 0) + 1
	end
	if n % 50 == 0 then -- every 5000 DR: a Mythic tablet
		reward.Items.TabletMythic = 1
	end
	table.freeze(reward.Items)
	return table.freeze({
		Id = "DR" .. dr,
		DR = dr,
		Reward = table.freeze(reward),
		Random = if random then table.freeze(random) else nil,
	})
end

local list = {}
for n = 1, STEPS do
	list[n] = entry(n)
end
local List = table.freeze(list)

local ById = {}
for _, r in List do
	ById[r.Id] = r
end

return table.freeze({ List = List, ById = table.freeze(ById), Step = STEP })
