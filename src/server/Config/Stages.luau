-- Stage mode (per world; Infinite mode is the normal run and is untouched). A stage is cleared at ClearWave; bosses come
-- every 5th wave (CoopWaves). Each stage multiplies every enemy's HP (HpMul), so later stages scale harder. The first clear of a
-- stage pays a first-clear bonus once; completed waves pay their share of the repeat reward.
-- Ids key saved flags ("W<world>S<stage>"): never reuse. All numbers are *tune* placeholders.
local Balance = require(script.Parent.Balance)
local Formulas = require(script.Parent.Parent.Rules.Formulas)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)

local Stages = {}

Stages.Count = 6 -- the client mirrors this as PlayLogic.STAGE_COUNT
Stages.ClearWaves = table.freeze({ 10, 15, 20, 25, 25, 25 }) -- the wave that clears each stage (*tune*)
Stages.RepeatMul = 0.75 -- *tune*: a repeat clear pays this share of an Infinite run of the same length
Stages.FirstMul = 3 -- *tune*: first-clear reward = this x the repeat reward
Stages.HpMul = table.freeze({ 1, 1.5, 2, 3, 4, 5 }) -- *tune*: starting enemy HP per stage (worlds 2-4 multiply it again by Balance.World2.HpMul)
Stages.InfiniteHpMul = Stages.HpMul[#Stages.HpMul] -- Infinite mode is as hard as the last stage
Stages.FirstTraitCrystals = 3 -- every first clear also pays this many Trait Crystals (flat, not scaled by the world)

-- One material per stage per world (Inventory.Items, Kind "Material"): the evolving system spends them.
Stages.Material = table.freeze({
	table.freeze({ "DkMat1", "DkMat2", "DkMat3", "DkMat4", "DkMat5" }), -- World 1: Rift Dungeon (ids kept from Dice Kingdom)
	table.freeze({ "FpMat1", "FpMat2", "FpMat3", "FpMat4", "FpMat5" }), -- World 2: Moonlit Mountain (ids kept from Frost Peaks)
	table.freeze({ "W3Mat1", "W3Mat2", "W3Mat3", "W3Mat4", "W3Mat5" }), -- World 3: Spiral Town
	table.freeze({ "W4Mat1", "W4Mat2", "W4Mat3", "W4Mat4", "W4Mat5" }), -- World 4: Cursed City (event)
})

function Stages.Valid(world: any, stage: any): boolean
	return Worlds.Valid(world)
		and type(stage) == "number"
		and stage % 1 == 0
		and stage >= 1
		and stage <= Stages.Count
end

function Stages.Flag(world: number, stage: number): string
	return `W{world}S{stage}`
end

-- A stage opens once the one before it is cleared (stage 1 is always open). `cleared` = profile.StagesCleared.
function Stages.Open(cleared: any, world: number, stage: number): boolean
	return stage == 1 or (type(cleared) == "table" and cleared[Stages.Flag(world, stage - 1)] == true)
end

-- Infinite mode unlocks once every stage of the world is cleared.
function Stages.InfiniteOpen(cleared: any, world: number): boolean
	return Stages.Open(cleared, world, Stages.Count) and cleared[Stages.Flag(world, Stages.Count)] == true
end

-- Cumulative stage reward through completedWaves; nil means a full clear.
-- `first` adds the one-time clear bonus and `mul` scales the counters.
function Stages.Reward(world: number, stage: number, first: boolean, mul: number?, completedWaves: number?)
	local m = mul or 1
	-- a repeat clear pays RepeatMul of what an Infinite run of the same length pays; the first clear pays FirstMul times that
	local waves = math.clamp(completedWaves or Stages.ClearWaves[stage], 0, Stages.ClearWaves[stage])
	local hp = Stages.HpMul[stage] * (if Worlds.Hard(world) then Balance.World2.HpMul else 1)
	local k = Stages.RepeatMul * math.sqrt(hp) * (if first then Stages.FirstMul else 1) -- harder stages pay more, gently
	local gold, gems, xp = Formulas.RewardGold(waves) * k, Formulas.RewardGems(waves) * k, Formulas.RewardXp(waves) * k
	return {
		Gold = math.floor(gold * m),
		Gems = math.floor(gems * m),
		Xp = math.floor(xp * m),
		TraitCrystals = if first then Stages.FirstTraitCrystals else nil,
		-- stage materials (Stages.Material) are not paid for now: the owner will revisit them
	}
end

return table.freeze(Stages)
