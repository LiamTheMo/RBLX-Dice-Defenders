-- Ranger rules (Config/Ranger). Pure, no yields. The client sends only (world, level); the HP, pay and relic drops all come from the config.
local Config = require(script.Parent.Parent.Config.Ranger)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Stages = require(script.Parent.Parent.Config.Stages)
local Validate = require(script.Parent.Validate)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)

local Ranger = {}

-- The (world, level) a client may ask for.
function Ranger.Shape(world: any, level: any): boolean
	return Worlds.Valid(world) and Validate.IsInt(level, 1, Config.Levels)
end

-- Level 1 needs every Story stage of the world cleared and, past World 1, the previous world's last Ranger level (as Story chains its
-- worlds; the event world 4 has none before it). Level n needs level n - 1.
function Ranger.Open(cleared: any, world: number, level: number): boolean
	if type(cleared) ~= "table" then
		return false
	end
	if level > 1 then
		return cleared[Config.Flag(world, level - 1)] == true
	end
	local chained = world == 1 or world == 4 or cleared[Config.Flag(world - 1, Config.Levels)] == true
	return chained and Stages.InfiniteOpen(cleared, world)
end

-- { { Id, Chance } } the die relics this level can drop, in die order.
function Ranger.Drops(world: number, level: number): { { Id: string, Chance: number } }
	local out = {}
	for _, die in EvoMats.RelicDice do
		local r = EvoMats.Relic[die]
		if r.World == world and r.Level == level then
			table.insert(out, { Id = r.Id, Chance = r.Chance })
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
		HpMul = Config.HpMul[level],
		RewardMul = Config.RewardMul[level],
		Flag = Config.Flag(world, level),
	}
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

-- Meta payload: { [world] = { { Level, Locked, Cleared, HpMul, RewardMul, FirstTraitCrystals, Drops = { { Id, Name, Chance } } } } }.
function Ranger.View(profile: any, admin: boolean?)
	local cleared = profile.StagesCleared
	local worlds = {}
	for world = 1, Worlds.Count do
		local list = {}
		for level = 1, Config.Levels do
			local drops = {}
			for _, d in Ranger.Drops(world, level) do
				table.insert(drops, { Id = d.Id, Name = Inventory.Items[d.Id].Name, Chance = d.Chance })
			end
			table.insert(list, {
				Level = level,
				Locked = not (admin == true or Ranger.Open(cleared, world, level)),
				Cleared = type(cleared) == "table" and cleared[Config.Flag(world, level)] == true,
				HpMul = Config.HpMul[level],
				RewardMul = Config.RewardMul[level],
				FirstTraitCrystals = Config.FirstTraitCrystals[level],
				Drops = drops,
			})
		end
		worlds[world] = list
	end
	return worlds
end

return Ranger
