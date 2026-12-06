-- 1v1 trophy road (Random Dice: PvP Defense pays boxes / dice at trophy milestones, bigger as the class rises): a step every
-- STEP DR, each claimable once when the player's DR is at least its `DR`. Everything it pays feeds Co-op too: Gold and Gems
-- (rolls, upgrades), account XP, upgrade tablets, and random dice for the deck. Gold keeps counting past Gold III, so the road
-- runs on to MAX_DR. Ids key saved flags (stored beside the play milestones in profile.Milestones): never reuse a DR id for a
-- different step. All amounts are *tune*; Random = { [rarity] = n } is drawn at claim time.
local STEP, STEPS = 100, 150 -- 100 DR .. 15000 DR

local function tablet(dr: number): (string, number)
	if dr < 3000 then
		return "TabletCommon", 4
	elseif dr < 6000 then
		return "TabletRare", 3
	elseif dr < 9000 then
		return "TabletEpic", 2
	elseif dr < 12000 then
		return "TabletEpic", 3
	end
	return "TabletLegendary", 1
end

local function entry(n: number)
	local dr = n * STEP
	local reward = { Gold = 120 + 24 * n, Gems = 16 + 4 * n, Xp = 20 + 4 * n }
	local random
	if n % 5 == 0 then -- every 500 DR: upgrade tablets
		local id, count = tablet(dr)
		reward.Items = { [id] = count }
	end
	if n % 10 == 0 then -- every 1000 DR (a new tier): a die for the deck
		random = { [if dr < 3000 then "Rare" elseif dr < 6000 then "Epic" else "Legendary"] = 1 }
	end
	if n % 30 == 0 then -- every 3000 DR (a new rank, then onwards): a big bonus
		reward.Gems *= 3
		reward.Gold *= 2
		if dr >= 6000 then
			random = { Legendary = 2 }
		end
	end
	if n % 50 == 0 then -- every 5000 DR: a Mythic tablet
		reward.Items = reward.Items or {}
		reward.Items.TabletMythic = 1
	end
	if reward.Items then
		table.freeze(reward.Items)
	end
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
