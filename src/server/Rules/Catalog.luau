-- The client-visible display projection of the server catalogues, sent once per
-- player as the Catalog event. Pure. Arrays only (no sparse keys); the id lists
-- below Cosmetics keep config order, the others are sorted by Id. Never reads the
-- redeem code list.
--   { StarterDeck = { ids }, Dice = {{Id, Name, Rarity, Damage, Rate, AttackSpeed, Aura?, Description?, Stats?}},
--     Items = {{Id, Name, Rarity, Description, Icon?, Sell?, Use?}},
--     Cosmetics = {{Id, Name, Rarity, Type, Slot, Description}},
--     Daily = { Days = {{Day, Rewards}} }, Milestones = {{Id, Wave, Reachable, Rewards}},
--     Achievements = {{Id, Name, Desc, Goal, Badge, Rewards}},
--     Mastery = { Max, Need = { per level 1..Max-1 }, Milestones = {{Lv, Rewards}} },
--     DieLevel = { Max, MaxClass, DamageBonus, MaxBy = { [rarity] = cap }, Copies = Common's list, CopiesBy = { [rarity] = { per level } },
--       Gold = { per class }, Crit = { per class percent }, Offset = { [rarity] = class offset } },
--     CritChance = account-wide crit chance percent (every die),
--     Evolution = { Enabled, Cost = { [rarity] = {{Tier, Amount}, per stage} }, Materials = { world 1 ids by tier, world 2 ids by tier } },
--     Repeat = { PerWave = Rewards, BossWave = Rewards },  -- a boss wave pays BossWave gems instead of PerWave's
--     Roll = { MaxCount, Pools = {{Id, Name, Prices = {{Count, Gems}}, Odds = {{Rarity, Bp}}, Dice = {{Id, Rarity}},
--              Pity = {Rarity, Max}, Featured = { ids }}} },
--     Pass = { EndsAt, XpPerLevel, SkipLevels, Levels = {{Free = Rewards, Paid = Rewards}} }: the Odyssey Pass,
--     Shop = { Offers = {{Id, Tab = "Featured"|"Gems", Name, Currency = "Gold"|"Gems"|"Robux", Price, Rewards,
--              Limit?, ProductId?, Available}} } }
-- Damage is a die's base damage, Rate its attacks per second per pip, AttackSpeed its seconds per attack at 1
-- pip (2 dp, Formulas.Period); Stats (optional) the extra Bag combat-stat rows of a die, {{Label, Value, Suffix?, Icon?}}; Aura (aura dice only) its base attack-speed bonus to adjacent dice in percent; Use is display text
-- ("+100 XP"); Rewards are Rewards.Lines: {{Kind, Id?, Amount}}. Roll odds are basis points (sum 10000): the menu
-- shows exactly these numbers.
local Achievements = require(script.Parent.Parent.Config.Achievements)
local Balance = require(script.Parent.Parent.Config.Balance)
local Daily = require(script.Parent.Parent.Config.Daily)
local Dice = require(script.Parent.Parent.Config.Dice)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local DiceClasses = require(script.Parent.Parent.Config.DiceClasses)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Milestones = require(script.Parent.Parent.Config.Milestones)
local PassConfig = require(script.Parent.Parent.Config.Pass)
local Stages = require(script.Parent.Parent.Config.Stages)
local RankRewards = require(script.Parent.Parent.Config.RankRewards)
local Progression = require(script.Parent.Parent.Config.Progression)
local RollConfig = require(script.Parent.Parent.Config.Roll)
local ShopConfig = require(script.Parent.Parent.Config.Shop)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local Formulas = require(script.Parent.Formulas)
local Rewards = require(script.Parent.Rewards)
local ShopRules = require(script.Parent.Shop)
local Stars = require(script.Parent.Stars)

local Catalog = {}

local USE_LABEL = { Gold = "Gold", Gems = "Gems", Xp = "XP" }

local function byId(a, b)
	return a.Id < b.Id
end

-- "+100 XP" for { Xp = 100 }; parts in key order, joined by ", ".
local function useText(use): string?
	if use == nil then
		return nil
	end
	local parts = {}
	for key, amount in use do
		assert(USE_LABEL[key], "Catalog: no label for Use key " .. key)
		table.insert(parts, "+" .. amount .. " " .. USE_LABEL[key])
	end
	table.sort(parts)
	return table.concat(parts, ", ")
end

-- One row per entry of `map`, sorted by Id; `row(id, entry)` picks the fields.
local function rows(map, row)
	local list = {}
	for id, entry in map do
		table.insert(list, row(id, entry))
	end
	table.sort(list, byId)
	return list
end

-- One row per entry of the array `list`, in order.
local function map(list, row)
	local out = {}
	for _, entry in list do
		table.insert(out, row(entry))
	end
	return out
end

local function bossDice(): { string }
	local list = {}
	for _, id in Balance.BossDice do
		if Dice.Types[id] then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

local function bossNames(): { [string]: string }
	local out = {}
	for variant, id in Balance.BossDice do
		if Dice.Types[id] then
			local world = Worlds.Info[Dice.Types[id].world]
			out[id] = world.ById[world.BossLook[variant]].Name
		end
	end
	return out
end

local function bossFacts(key: string): { [string]: any }
	local out = {}
	for _, id in Balance.BossDice do
		if Dice.Types[id] then
			out[id] = Dice.Types[id][key]
		end
	end
	return out
end

-- A die's ability numbers for every level (Config/DiceClasses.Stats): { Labels, Suffixes, Values = { [level] = { n, ... } } },
-- so the Bag can show the current level's numbers and the green "+N" the next level adds. Shots = bolts per attack by level.
local function classStats(id: string, rarity: string)
	local labels, suffixes, values, shots = {}, {}, {}, {}
	for level = 1, Progression.MaxLevel(rarity) do
		local class = Progression.Class(rarity, level)
		local list = DiceClasses.Stats(id, class, Progression.DamageMul(rarity, level))
		shots[level] = DiceClasses.View(id, class).shots or 1 -- Volley's bolts grow with class, and so does its DPS
		local row = {}
		for i, stat in list do
			labels[i], suffixes[i], row[i] = stat[1], stat[3] or "", stat[2]
		end
		values[level] = row
	end
	return { Labels = labels, Suffixes = suffixes, Values = values, Shots = shots }
end

-- now (os.time): the Featured roll dice for that moment (Config/Roll.FeaturedAt); nil keeps the configured list.
function Catalog.Build(now: number?)
	local mastery, reward, dieLevel = Progression.Mastery, Balance.Reward, Progression.DieLevel
	local need = {}
	for level = 1, mastery.Max - 1 do
		need[level] = mastery.Need(level)
	end
	local maxBy, copiesBy = {}, {}
	for rarity, list in dieLevel.CopiesBy do
		maxBy[rarity] = Progression.MaxLevel(rarity)
		copiesBy[rarity] = table.clone(list)
	end
	return {
		StarterDeck = table.clone(Dice.Deck),
		Dice = rows(Dice.Types, function(id, t)
			return {
				Id = id,
				Name = t.name,
				Rarity = t.rarity,
				Damage = t.base,
				Rate = t.rate,
				Shots = t.shots,
				AttackSpeed = math.floor(Formulas.Period(id, 1) * 100 + 0.5) / 100,
				Aura = if t.aura then math.floor(Formulas.Aura(id, 1) * 1000 + 0.5) / 10 else nil,
				Description = t.description,
				Stats = if t.stats then table.clone(t.stats) else nil,
				Targeting = t.targeting or Dice.DefaultTargeting,
				ClassStats = classStats(id, t.rarity),
			}
		end),
		Items = rows(Inventory.Items, function(id, item)
			return {
				Id = id,
				Name = item.Name,
				Rarity = item.Rarity,
				Description = item.Description,
				Icon = item.Icon,
				Sell = item.Sell,
				Use = if item.Potion then `+{item.Potion.Seconds // 60} min` else useText(item.Use),
				Kind = item.Kind,
			}
		end),
		Cosmetics = rows(Inventory.Cosmetics, function(id, c)
			return {
				Id = id,
				Name = c.Name,
				Rarity = c.Rarity,
				Type = c.Type,
				Slot = c.Slot,
				Description = c.Description,
			}
		end),
		Daily = {
			Days = map(Daily.Days, function(d)
				local lines = Rewards.Lines(d.Reward)
				for rarity, n in d.Random or {} do -- display only: which die is drawn at claim time
					table.insert(lines, { Kind = "RandomDie", Id = rarity, Amount = n })
				end
				if d.Potions then -- display: seconds of potion time
					table.insert(lines, { Kind = "RollPotion", Amount = d.Potions.RollPotion })
				end
				return { Day = d.Day, Rewards = lines }
			end),
		},
		Pass = {
			EndsAt = PassConfig.EndsAt,
			XpPerLevel = PassConfig.XpPerLevel,
			SkipLevels = PassConfig.SkipLevels,
			Levels = map(PassConfig.Levels, function(row)
				return { Free = Rewards.Lines(row[1]), Paid = Rewards.Lines(row[2]) }
			end),
		},
		Stages = (function() -- Stage mode display: the first-clear and repeat rewards of every stage, per world
			local worlds = {}
			for world = 1, Worlds.Count do
				local list = {}
				for stage = 1, Stages.Count do
					local first = Rewards.Lines(Stages.Reward(world, stage, true))
					if Stages.Flag(world, stage) == Stages.FirstWin.Flag then -- display only: which die is drawn at the clear
						table.insert(first, 1, { Kind = "RandomDie", Id = Stages.FirstWin.Rarity, Amount = 1 })
					end
					table.insert(list, {
						Stage = stage,
						ClearWave = Stages.ClearWave(world, stage),
						Goal = Stars.Text(Stages.Goals[world][stage]), -- the third star
						FirstClear = first,
						Repeat = Rewards.Lines(Stages.Reward(world, stage, false)),
					})
				end
				worlds[world] = list
			end
			return { ClearWaves = Stages.ClearWaves, Stars = Stages.Stars, Worlds = worlds }
		end)(),
		Milestones = map(Milestones.List, function(m)
			local lines = Rewards.Lines(m.Reward)
			for rarity, n in m.Random or {} do -- display only: which die is drawn at claim time
				table.insert(lines, { Kind = "RandomDie", Id = rarity, Amount = n })
			end
			return { Id = m.Id, Wave = m.Wave, Reachable = m.Reachable, Rewards = lines }
		end),
		MilestonesFrost = map(Milestones.Frost, function(m)
			local lines = Rewards.Lines(m.Reward)
			for rarity, n in m.Random or {} do
				table.insert(lines, { Kind = "RandomDie", Id = rarity, Amount = n })
			end
			return { Id = m.Id, Wave = m.Wave, Reachable = m.Reachable, Rewards = lines }
		end),
		RankRewards = map(RankRewards.List, function(r)
			local lines = Rewards.Lines(r.Reward)
			for rarity, n in r.Random or {} do
				table.insert(lines, { Kind = "RandomDie", Id = rarity, Amount = n })
			end
			return { Id = r.Id, DR = r.DR, Rewards = lines }
		end),
		Achievements = map(Achievements.List, function(a)
			return {
				Id = a.Id,
				Name = a.Name,
				Desc = a.Desc,
				Goal = a.Goal,
				Badge = a.Badge,
				Rewards = Rewards.Lines(a.Reward),
			}
		end),
		Mastery = {
			Max = mastery.Max,
			Need = need,
			Milestones = map(mastery.Milestones, function(level)
				return { Lv = level, Rewards = Rewards.Lines(mastery.Rewards[level]) }
			end),
		},
		CritChance = Balance.Crit.Chance,
		Evolution = { -- the Evolve menu's cost and switch (Rules/Evolution spends it; a tier's material comes from either world)
			Enabled = Balance.Evolution.Enabled,
			Recipes = EvoMats.Recipes(), -- [die id] = { [stage] = { { Id, Amount } } }
		},
		DieLevel = {
			Max = dieLevel.Max,
			MaxClass = dieLevel.MaxClass,
			DamageBonus = dieLevel.DamageBonus,
			MaxBy = maxBy,
			Copies = table.clone(dieLevel.CopiesBy.Common),
			CopiesBy = copiesBy,
			Gold = table.clone(dieLevel.Gold),
			Crit = table.clone(dieLevel.Crit),
			Offset = table.clone(dieLevel.Offset),
		},
		WorldPay = map(Balance.WorldPay, table.clone), -- by world, display only: Gold / Gems of a plain wave, Trait Crystal chance
		World2 = { -- Worlds 2-4, display only (Match / Quests apply it): harder and richer, no boss dice, Trait Crystal drops
			RewardMul = Balance.World2.RewardMul,
			CrystalMin = Balance.World2.CrystalMin,
			CrystalMax = Balance.World2.CrystalMax,
		},
		Repeat = {
			PerWave = Rewards.Lines({
				Gold = Balance.WaveGems[1].wave * Balance.GoldPerGem,
				Gems = Balance.WaveGems[1].wave,
				Xp = reward.xpPerWave,
			}),
			BossWave = Rewards.Lines({
				Gold = Balance.WaveGems[1].boss * Balance.GoldPerGem,
				Gems = Balance.WaveGems[1].boss,
			}),
			-- Gem / Gold schedule, display only (Formulas.WaveGems): bands by wave, then the Challenge Tier multipliers.
			Schedule = {
				Bands = map(Balance.WaveGems, function(b)
					return {
						MaxWave = if b.maxWave == math.huge then nil else b.maxWave,
						Wave = b.wave,
						Brute = b.brute,
						Boss = b.boss,
					}
				end),
				GoldPerGem = Balance.GoldPerGem,
				Tiers = (function()
					local list = {}
					for _, t in Balance.ChallengeTiers do
						if t.GemMul > 1 then
							table.insert(list, { From = t.from, Mul = t.GemMul })
						end
					end
					return list
				end)(),
			},
			-- Chance drops, display only (Quests rolls them): every cleared wave rolls each shard once (1 each);
			-- each boss rolls its Mythic at spawn (a flat StartPct, rising from wave From), only for released dice.
			Drops = {
				Tablets = map(Balance.TabletDrops, table.clone),
				BossDice = {
					From = Balance.BossDieDrop.From,
					StartPct = Balance.BossDieDrop.StartPct,
					PerWavePct = Balance.BossDieDrop.PerWavePct,
					MaxPct = Balance.BossDieDrop.MaxPct,
					Bosses = bossNames(), -- [dieId] = the boss that drops it
					Rarities = bossFacts("rarity"), -- [dieId] = its rarity (the Play tab tints the tile)
					Worlds = bossFacts("world"), -- [dieId] = the world whose Infinite drops it
					Dice = bossDice(),
				},
			},
		},
		Roll = {
			MaxCount = RollConfig.MaxCount, -- ROLL MAX buys at most this many
			ShinyPct = RollConfig.ShinyBp / 100, -- the odds window names it
			FeaturedPeriod = RollConfig.FeaturedPeriod, -- seconds between banner changes (the Roll menu's countdown)
			Luck = {
				Mul = RollConfig.LuckMul,
				SuperMul = RollConfig.SuperLuckMul,
				Rarities = table.clone(RollConfig.LuckRarities),
			}, -- the two Roll Potions, for the odds shown while one lasts
			Pools = map(RollConfig.Pools, function(pool)
				local featured = if now then RollConfig.FeaturedAt(pool, now) else table.clone(pool.Featured)
				local chances = RollConfig.Chances(pool, featured)
				return {
					Id = pool.Id,
					Name = pool.Name,
					Currency = pool.Currency,
					Prices = map(pool.Prices, table.clone),
					Odds = map(pool.Odds, table.clone),
					Dice = map(pool.Dice, function(d)
						return { Id = d.Id, Rarity = d.Rarity, Pct = chances[d.Id] } -- Pct = the exact chance of this die in one roll
					end),
					Pity = table.clone(pool.Pity),
					Featured = featured,
				}
			end),
		},
		Shop = {
			Offers = map(ShopConfig.Listed, function(o)
				return {
					Id = o.Id,
					Tab = o.Tab,
					Name = o.Name,
					Currency = o.Currency,
					Price = o.Price,
					Rewards = Rewards.Lines(o.Grant),
					Limit = o.Limit,
					RandomDie = o.RandomDie, -- rarity of the extra random die, shown as a bullet
					RandomPool = if o.RandomDie then ShopRules.RandomPool(o.RandomDie) else nil, -- its possible dice, equal odds (odds disclosure)
					RollPotion = o.RollPotion, -- seconds of Roll Potion time
					SuperRollPotion = o.SuperRollPotion, -- seconds of Super Roll Potion time
					Pass = o.Pass, -- "Premium" | "Skip": sold from the Odyssey Pass menu
					Lock = o.Lock, -- the feature lock that hides it (ShopLogic.data)
					FirstBonus = o.FirstBonus, -- the first purchase grants double Gems
					DrRestore = o.DrRestore,
					ProductId = o.ProductId,
					-- Robux that buys Gems, Lapis or a random die: blocked for players whose region restricts paid random items (Meta.GemBuyAllowed)
					PaidRandom = o.Currency == "Robux"
							and (o.Grant.Gems ~= nil or o.Grant.Lapis ~= nil or o.DoubleRun == true or o.RandomDie ~= nil or o.Pass ~= nil)
						or nil,
					Available = o.Currency ~= "Robux" or o.ProductId ~= nil, -- a Robux offer needs its developer product
				}
			end),
		},
	}
end

return Catalog
