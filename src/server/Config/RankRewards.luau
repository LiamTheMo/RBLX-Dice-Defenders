-- 1v1 trophy road (Random Dice: PvP Defense pays boxes / dice at trophy milestones, bigger as the class rises): a step every
-- STEP DR, each claimable once when the player's DR is at least its `DR`. Everything it pays feeds Co-op too: Gold and Gems
-- (rolls, upgrades), account XP, upgrade tablets and random dice for the deck: 1000 DR is a random Legendary, 2000 DR a random
-- Mythic (boss dice never come from a bundle), and the steps between pay tablets and smaller dice. Gold keeps counting past Gold III, so the road
-- runs on to MAX_DR. Ids key saved flags (stored beside the play milestones in profile.Milestones): never reuse a DR id for a
-- different step. A claimed step is re-armed when a Duel loss drops DR below it (Rating.Apply), so it pays again on the climb
-- back. All amounts are *tune*; Random = { [rarity] = n } is drawn at claim time.
local STEP, STEPS = 100, 150 -- 100 DR .. 15000 DR

local function tablet(dr: number): (string, number)
	if dr < 3000 then
		return "TabletCommon", 2
	elseif dr < 6000 then
		return "TabletRare", 2
	elseif dr < 9000 then
		return "TabletEpic", 1
	elseif dr < 12000 then
		return "TabletEpic", 2
	end
	return "TabletLegendary", 1
end

-- The small dice of the steps between the headline ones: never above Epic until 6000 DR, so the 1000 DR Legendary and the
-- 2000 DR Mythic stay the big moments. Every 200 DR pays smallDie, the 100 DR steps in between pay one rarity lower.
local function smallDie(dr: number): string
	return if dr < 1000 then "Rare" elseif dr < 6000 then "Epic" else "Legendary"
end
local function lowDie(dr: number): string
	return if dr < 1000 then "Common" elseif dr < 3000 then "Rare" elseif dr < 6000 then "Epic" else "Legendary"
end

local function entry(n: number)
	local dr = n * STEP
	local reward = { Gems = 100 + 25 * n, Xp = 20 + 4 * n } -- Gold is 1.5x the Gems, set below
	local id, count = tablet(dr) -- every step: upgrade tablets, three times as many each 500 DR
	reward.Items = { [id] = if n % 5 == 0 then count * 3 else count }
	local random
	if n % 10 == 0 then -- every 1000 DR: 1000 a Legendary, 2000 a Mythic, then they alternate (never a boss die)
		random = { [if n % 20 == 0 then "Mythic" else "Legendary"] = 1 }
	else -- every step pays a die: 200 DR the small die, 100 DR the one below it
		random = { [if n % 2 == 0 then smallDie(dr) else lowDie(dr)] = 1 }
		if n % 5 == 0 then -- every 500 DR: one more small die
			random[smallDie(dr)] = (random[smallDie(dr)] or 0) + 1
		end
	end
	if n % 30 == 0 then -- every 3000 DR (a new rank): tripled Gems and Gold and one more Legendary
		reward.Gems *= 3
		random = random or {}
		random.Legendary = (random.Legendary or 0) + 1
	end
	if n % 50 == 0 then -- every 5000 DR: a Mythic tablet
		reward.Items.TabletMythic = 1
	end
	reward.Gold = math.floor(reward.Gems * 1.5)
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
