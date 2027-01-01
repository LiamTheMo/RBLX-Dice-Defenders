-- Stage mode (per world; Infinite mode is the normal run and is untouched). A stage is cleared at ClearWave; bosses come
-- every 5th wave (CoopWaves). Each stage multiplies every enemy's HP (HpMul), so later stages scale harder. The first clear of a
-- stage pays a first-clear bonus once; completed waves pay their share of the repeat reward.
-- Ids key saved flags ("W<world>S<stage>"): never reuse. All numbers are *tune* placeholders.
local Balance = require(script.Parent.Balance)
local Formulas = require(script.Parent.Parent.Rules.Formulas)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)

local Stages = {}

Stages.Count = 6 -- the client mirrors this as PlayLogic.STAGE_COUNT
-- Bots (2026-12-30): at 20 to 30 waves nobody with World 1's own dice got past stage 3 or 4, and a run of World 2-4 took 6 to 7 minutes.
Stages.ClearWaves = table.freeze({ 10, 15, 15, 15, 15, 15 }) -- World 1: the wave that clears each stage (*tune*)
local FULL_WAVES = 20 -- every stage of Worlds 2-4 (*tune*)
Stages.FightWaves = 20 -- a raid or Odyssey boss's whole health counts as this many waves of pay (Rules/RaidFight)

-- The wave that clears `stage` of `world`.
function Stages.ClearWave(world: number, stage: number): number
	return if world == 1 then Stages.ClearWaves[stage] else FULL_WAVES
end
Stages.RepeatMul = 0.75 -- *tune*: a repeat clear pays this share of an Infinite run of the same length
Stages.FirstMul = 3 -- *tune*: first-clear reward = this x the repeat reward of FirstWaves waves
Stages.FirstWaves = table.freeze({ 10, 15, 20, 25, 30, 30 }) -- the stages' lengths until 2026-12-30: a shorter stage must not pay a smaller first clear
-- *tune*: starting enemy HP per stage (StoryHpMul adds the world's own difficulty). Bots (2026-12-25): a new player who merges, even slowly,
-- clears stage 1 with enemies past half the road; one who never merges loses from stage 1-2 on.
Stages.HpMul = table.freeze({ 1.15, 2.4, 3, 3.6, 4.2, 5 })
Stages.InfiniteHpMul = Stages.HpMul[#Stages.HpMul] -- Infinite mode is as hard as the last stage

Stages.FirstHpMul = 0.33 -- *tune*: World 1, Stage 1 instead of HpMul[1] x the world (0.575 until 2026-12-31: five Commons at a press every
-- 8-10 s of match time, which is 3-4 s at 2x-3x speed, lost more than half the runs; bots now clear 15-16 of 16)

-- Every enemy's HP multiplier on a Story stage, world difficulty included (Balance.WorldHpMul): x0.6-2.5, x2.3-10, x8.6-37.5, x31-135.
function Stages.StoryHpMul(world: number, stage: number): number
	if world == 1 and stage == 1 then
		return Stages.FirstHpMul
	end
	return (Stages.HpMul[stage] or 1) * Balance.WorldHpMul[world]
end

-- What Challenge and Ranger runs of a world multiply by their own number (Config/Challenges, Config/Ranger): x2.5, x10, x25, x60.
function Stages.HardHpMul(world: number): number
	return Stages.StoryHpMul(1, Stages.Count) * Balance.HardWorldMul[world]
end

-- Infinite in worlds 2-4, on top of InfiniteHpMul: Infinite is x5, x20, x50, x120.
function Stages.InfiniteWorldMul(world: number): number
	return Balance.HardWorldMul[world]
end

-- A new player's first win: the first clear of World 1, Stage 1 also pays one random die of this rarity, once (*tune*).
Stages.FirstWin = table.freeze({ Flag = "W1S1", Rarity = "Epic" })
-- Stars (Rules/Stars): 1 = the clear, 2 = every heart left, 3 = the stage's Goal below. Gems for each star, once; every star of a world pays one
-- random die of Prize (*tune*).
Stages.Stars = table.freeze({ Max = 3, Gems = table.freeze({ 25, 25, 100 }), Prize = "Legendary" })
-- The third star. Summons / Merges / Taps (hits on a boss): N at most. Pips: one die of N pips. Rarity: no deck die above it.
-- Bots (2026-12-26): a plain 30-wave clear takes 59 summons and 45 merges; a deck one world ahead beats each of these, the deck a player
-- arrives with mostly does not (*tune*).
local function goal(kind: string, n: number | string)
	return table.freeze({ Kind = kind, N = n })
end
Stages.Goals = table.freeze({
	table.freeze({
		goal("Summons", 15),
		goal("Merges", 10),
		goal("Pips", 5),
		goal("Rarity", "Rare"),
		goal("Merges", 15),
		goal("Summons", 20),
	}),
	table.freeze({
		goal("Summons", 10),
		goal("Merges", 10),
		goal("Rarity", "Epic"),
		goal("Pips", 5),
		goal("Merges", 15),
		goal("Summons", 15),
	}),
	table.freeze({
		goal("Merges", 5),
		goal("Summons", 15),
		goal("Rarity", "Legendary"),
		goal("Summons", 20),
		goal("Pips", 6),
		goal("Merges", 10),
	}),
	table.freeze({
		goal("Summons", 10),
		goal("Pips", 6),
		goal("Merges", 10),
		goal("Pips", 5),
		goal("Rarity", "Legendary"),
		goal("Summons", 20),
	}),
})
Stages.FirstTraitCrystals = 3 -- every first clear also pays this many Trait Crystals (flat, not scaled by the world)

-- One material per stage per world (Inventory.Items, Kind "Material"): the evolving system spends them.
Stages.Material = table.freeze({
	table.freeze({ "DkMat1", "DkMat2", "DkMat3", "DkMat4", "DkMat5" }), -- World 1: Rift Dungeon (ids kept from Dice Kingdom)
	table.freeze({ "FpMat1", "FpMat2", "FpMat3", "FpMat4", "FpMat5" }), -- World 2: Infinite Rooms (ids kept from Frost Peaks)
	table.freeze({ "W3Mat1", "W3Mat2", "W3Mat3", "W3Mat4", "W3Mat5" }), -- World 3: Spiral Town
	table.freeze({ "W4Mat1", "W4Mat2", "W4Mat3", "W4Mat4", "W4Mat5" }), -- World 4: Cursed School (event)
})

function Stages.Valid(world: any, stage: any): boolean
	return Worlds.Valid(world) and type(stage) == "number" and stage % 1 == 0 and stage >= 1 and stage <= Stages.Count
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
-- `first` adds the one-time clear bonus; `mul` is the run's own pay multiplier (Challenge, Ranger), on top of the world's.
function Stages.Reward(world: number, stage: number, first: boolean, mul: number?, completedWaves: number?)
	-- a repeat clear pays RepeatMul of what an Infinite run of the same length pays; the first clear pays FirstMul times that.
	-- Unified: the pay follows the waves only (no HP term), and the first clear ignores the world's and the run's multipliers, so it never snowballs.
	local m = if first then 1 else (mul or 1)
	local pay = Formulas.WorldMul(if first then 1 else world)
	local clear = Stages.ClearWave(world, stage)
	local waves = if first
		then (if world == 1 then Stages.FirstWaves[stage] else 30)
		else math.clamp(completedWaves or clear, 0, math.max(clear, Stages.FightWaves))
	local k = Stages.RepeatMul * (if first then Stages.FirstMul else 1)
	local gold, gems, xp = Formulas.RewardGold(waves) * k, Formulas.RewardGems(waves) * k, Formulas.RewardXp(waves) * k
	return {
		Gold = math.floor(gold * m * pay.Gold),
		Gems = math.floor(gems * m * pay.Gems),
		Xp = math.floor(xp * m * pay.Xp),
		TraitCrystals = if first then Stages.FirstTraitCrystals else nil,
		-- stage materials (Stages.Material) are not paid for now: the owner will revisit them
	}
end

return table.freeze(Stages)
