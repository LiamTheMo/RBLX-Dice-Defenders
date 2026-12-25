-- Ranger rules (Config/Ranger). Pure, no yields. The client sends only (world, level); the HP, pay and relic drops all come from the config.
local Config = require(script.Parent.Parent.Config.Ranger)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Stages = require(script.Parent.Parent.Config.Stages)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)

local Ranger = {}

-- The (world, level) a client may ask for.
function Ranger.Shape(world: any, level: any): boolean
	return Worlds.Valid(world) and Validate.IsInt(level, 1, Config.Levels)
end

-- Every level needs all Story stages of its own world cleared; level n also needs level n - 1.
function Ranger.Open(cleared: any, world: number, level: number): boolean
	return Stages.InfiniteOpen(cleared, world) and (level == 1 or cleared[Config.Flag(world, level - 1)] == true)
end

-- { { Id, Chance } } the die relics this level can drop, in die order.
function Ranger.Drops(world: number, level: number): { { Id: string, Chance: number } }
	local out = {}
	for _, die in EvoMats.RelicDice do
		local r = EvoMats.Relic[die]
		if r.World == world then
			table.insert(out, { Id = r.Id, Chance = r.Chance[level] })
		end
	end
	return out
end

-- The run a (world, level) is, or nil for a bad argument: the fields MatchService hands to Match.
function Ranger.Find(world: any, level: any)
	if not Ranger.Shape(world, level) then
		return nil
	end
	return {
		World = world,
		Level = level,
		Stage = Config.Stage,
		HpMul = Config.HpMul[level] * Stages.StoryHpMul(world, Config.Stage),
		RewardMul = Config.RewardMul[level],
		Flag = Config.Flag(world, level),
	}
end

-- The Gold / Gems / XP of a clear after `waves` (nil = all of them): the world's own Story stage 6 pay x RewardMul; the first clear pays FirstMul
-- times that plus its Trait Crystals.
function Ranger.Pay(world: number, level: number, first: boolean, waves: number?): any
	local pay = Stages.Reward(world, Config.Stage, false, Config.RewardMul[level] * (if first then Config.FirstMul else 1), waves)
	pay.TraitCrystals = if first then Config.FirstTraitCrystals[level] else nil
	return pay
end

-- One roll of the level's relics: { [relic id] = 1 } for each that hit. `rng` is a Random (tests pass a seeded one).
function Ranger.Roll(world: number, level: number, rng: any): { [string]: number }
	local items = {}
	for _, d in Ranger.Drops(world, level) do
		if rng:NextNumber() < d.Chance then
			items[d.Id] = 1
		end
	end
	return items
end

-- Meta payload: { [world] = { { Level, Locked, Cleared, HpMul, RewardMul, Pay = { { Kind, Amount } }, Drops = { { Id, Name, Chance } } } } }.
-- Pay = what a clear pays now (MatchService.stageSpec): see Ranger.Pay.
function Ranger.View(profile: any)
	local cleared = profile.StagesCleared
	local worlds = {}
	for world = 1, Worlds.Count do
		local list = {}
		for level = 1, Config.Levels do
			local drops = {}
			for _, d in Ranger.Drops(world, level) do
				table.insert(drops, { Id = d.Id, Name = Inventory.Items[d.Id].Name, Chance = d.Chance })
			end
			local done = type(cleared) == "table" and cleared[Config.Flag(world, level)] == true
			table.insert(list, {
				Level = level,
				Locked = not Ranger.Open(cleared, world, level),
				Cleared = done,
				HpMul = Config.HpMul[level],
				RewardMul = Config.RewardMul[level],
				Pay = Rewards.Lines(Ranger.Pay(world, level, not done)),
				Drops = drops,
			})
		end
		worlds[world] = list
	end
	return worlds
end

return Ranger
