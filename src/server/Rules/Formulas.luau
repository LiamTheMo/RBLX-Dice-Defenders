-- Formulas from docs/_archive/MVP.md. Random rolls use a caller-supplied server RNG.
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Enemies = require(script.Parent.Parent.Config.Enemies)

local Formulas = {}

-- MP cost of the next summon after `summons` successful ones.
function Formulas.SummonCost(summons: number): number
	local c = Balance.SummonCost
	return c.base + c.step * summons
end

function Formulas.WaveCount(w: number): number
	return math.min(45, 8 + math.floor(0.35 * (w - 1)))
end

function Formulas.SpawnInterval(w: number): number
	return math.clamp(1.6 - 0.007 * w, 0.35, 1.6)
end

function Formulas.SpeedMul(w: number): number
	return math.min(1.6, 1 + 0.006 * (w - 1))
end

-- MP for a kill in wave `w`.
function Formulas.KillMp(kind: string, w: number): number
	local band = 0
	for _, b in Balance.KillMp do
		if w <= b.maxWave then
			band = b.mp
			break
		end
	end
	if kind == "Brute" then
		return band * Balance.BruteMpMul
	elseif kind == "Boss" then
		return band * Balance.BossMpMul
	end
	return band
end

-- Run reward parts for `waves` cleared.
-- Gold for clearing wave `w`: the wave's gems (boss / mini-boss waves, challenge tiers) x Balance.GoldPerGem.
function Formulas.WaveGold(w: number): number
	return math.floor(Formulas.WaveGems(w) * Balance.GoldPerGem)
end

function Formulas.RewardGold(waves: number): number
	local sum = 0
	for w = 1, waves do
		sum += Formulas.WaveGold(w)
	end
	return sum
end

function Formulas.RewardXp(waves: number): number
	return Balance.Reward.xpPerWave * waves
end

-- Gems for clearing wave `w` (Balance.WaveGems). Gem waves follow the Random Dice card table, not the enemy schedule:
-- up to 35 boss = every 5th, mini-boss = w % 5 == 3; from 36 odd waves are boss waves, even waves mini-boss waves.
function Formulas.WaveGems(w: number): number
	local boss = if w <= 35 then w % 5 == 0 else w % 2 == 1
	local mini = if w <= 35 then w % 5 == 3 else w % 2 == 0
	local gems = 0
	for _, b in Balance.WaveGems do
		if w <= b.maxWave then
			gems = if boss then b.boss elseif mini then b.brute else b.wave
			break
		end
	end
	local mul = 1
	for _, t in Balance.ChallengeTiers do
		if w >= t.from then
			mul = t.GemMul
		end
	end
	return gems * mul
end

function Formulas.RewardGems(waves: number): number
	local sum = 0
	for w = 1, waves do
		sum += Formulas.WaveGems(w)
	end
	return sum
end

-- Gems with a gem bonus (whole percent, e.g. 25 for +25%) added on, rounded UP. Integer maths: 100 gems at +10% is exactly 110.
function Formulas.BonusGems(gems: number, bonusPct: number): number
	return math.ceil(gems * (100 + bonusPct) / 100)
end

-- Duel Xp, Gems and Gold: one roll in the winner's or loser's range per player (Balance.DuelReward), from the caller's seeded
-- `rng`. A bot match scales Xp and Gems by BotFactor (floored); the Gold is returned whole (the caller scales it).
function Formulas.DuelReward(won: boolean, vsBot: boolean, rng): (number, number, number)
	local cfg = Balance.DuelReward
	local r = if won then cfg.Win else cfg.Loss
	local scale = if vsBot then cfg.BotFactor else 1
	local xp = math.floor(rng:NextInteger(r.Xp[1], r.Xp[2]) * scale)
	local gems = math.floor(rng:NextInteger(r.Gems[1], r.Gems[2]) * scale)
	return xp, gems, rng:NextInteger(r.Gold[1], r.Gold[2])
end

-- Seconds between attacks: each pip is its own shooter (rate x PipRate[pip]); `aura` is the attack-speed
-- bonus (a fraction) the die receives from adjacent aura dice.
function Formulas.Period(typeId: string, pip: number, aura: number?): number
	return 1 / (Dice.Types[typeId].rate * Balance.PipRate[pip] * (1 + (aura or 0)))
end

-- Level-1 damage per second of one pip of `typeId` (base x shots x rate): the figure Config/Dice quotes per rarity.
function Formulas.DiePower(typeId: string): number
	local die = Dice.Types[typeId]
	return die.base * (die.shots or 1) * die.rate
end

-- Mean DiePower of a deck.
function Formulas.DeckPower(deck: { string }): number
	local sum = 0
	for _, id in deck do
		sum += Formulas.DiePower(id)
	end
	return sum / math.max(1, #deck)
end

-- Duel strength ratio shared by both lanes (docs/DICE_RATING.md): both decks' mean power over Balance.Duel.PowerRef, at least 1 and
-- at most PowerCap. The boss and the regular mobs raise it to their own exponent.
function Formulas.DuelPower(deckA: { string }, deckB: { string }): number
	local cfg = Balance.Duel
	local mean = (Formulas.DeckPower(deckA) + Formulas.DeckPower(deckB)) / 2
	return math.clamp(mean / cfg.PowerRef, 1, cfg.PowerCap)
end

-- Damage multiplier of Power Up tier 1..Balance.PowerUp.Max.
function Formulas.TierMul(tier: number): number
	return 1 + Balance.PowerUp.DamagePerTier * (tier - 1)
end

-- MP to buy tier + 1 from `tier`; nil at the maximum tier. `discount` (a fraction, L11 Vault) rounds to whole MP.
function Formulas.PowerUpCost(tier: number, discount: number?): number?
	local cost = Balance.PowerUp.Costs[tier]
	if cost and discount and discount > 0 then
		return math.floor(cost * (1 - discount) + 0.5)
	end
	return cost
end

-- Attack-speed bonus (a fraction) a die gives each orthogonal neighbour; 0 for a die without an aura.
function Formulas.Aura(typeId: string, pip: number, tier: number, cfg: any?): number
	local aura = (cfg or Dice.Types[typeId]).aura
	if aura == nil then
		return 0
	end
	return aura.base + aura.perPip * (pip - 1) + aura.perTier * (tier - 1)
end

function Formulas.HasSingularity(board): boolean
	local found = false
	for _, die in board do
		if die and die.type == "M01" then
			if found then
				return false
			end
			found = true
		end
	end
	return found
end

-- Whether a shot crits: every die has the account-wide Balance.Crit.Chance; a lone Astral (Singularity) uses its own
-- higher chance instead.
function Formulas.SingularityCrit(typeId: string, active: boolean, rng: any, accountChance: number?): boolean
	local ability = Dice.Types[typeId].singularity
	local chance = accountChance or Balance.Crit.Chance
	if active and ability ~= nil then
		chance = math.max(chance, ability.critChance)
	end
	return rng:NextInteger(1, 100) <= chance
end

-- Damage of one shot: base x perks x Power Up x active ability, rounded down.
-- `procFlat` is the flat bonus already earned by the caller (Needle's every-6th-hit), added afterwards.
function Formulas.HitDamage(
	typeId: string,
	kind: string,
	procFlat: number?,
	tier: number?,
	singularity: boolean?,
	critical: boolean?,
	critBonus: number?, -- account crit damage percent from die levels (Upgrade.CritBonus), added to the crit multiplier
	classCfg: any?, -- the die's config at its class (Config/DiceClasses); the plain entry when nil
	classMul: number? -- Progression.DamageMul of the die's level (1 at level 1)
): number
	local cfg = classCfg or Dice.Types[typeId]
	local enemy = Enemies.Kinds[kind]
	local perk = 1
	if cfg.vsKind and cfg.vsKind[kind] then
		perk *= cfg.vsKind[kind]
	end
	if cfg.vsArmored and enemy.armored then
		perk *= cfg.vsArmored
	end
	local lone = singularity and cfg.singularity
	if lone then
		perk *= cfg.singularity.damage
	end
	if critical then
		perk *= (if lone then cfg.singularity.critDamage else Balance.Crit.Damage) + (critBonus or 0) / 100
	end
	-- 1e-9 keeps an exact product such as 10 x 1.3 from flooring one short on float noise.
	return math.max(1, math.floor(cfg.base * perk * Formulas.TierMul(tier or 1) * (classMul or 1) + 1e-9))
		+ (procFlat or 0)
end

return Formulas
