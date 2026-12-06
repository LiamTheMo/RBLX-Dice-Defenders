local Dice = require(script.Parent.Parent.Parent.Config.Dice)

-- New Rare dice rules: R06 Hex (stacking damage mark), R07 Tithe (extra MP for the kills it lands). Hooks are documented in
-- Rules/NewDice. State lives on the enemy (hexStacks, lastHit), so selling or merging a die mid-effect strands nothing.
-- Per-shot F record field (client info only): Hx = 1..3 (Hex stacks on the target after this hit; the existing Kill record
-- clears the marks), FrozenUntil = R01 froze the target (same clock as SlowUntil, never a Boss), PoisonStacks = the
-- die's poison stacks on the target (R04). Kill record fields: Tt = extra MP paid, Ts = the paying seat, Tc = the paying die's cell.

local Rares = {}

local TITHE_CAP = 25 -- extra MP per kill (tunable guardrail so a Boss payout cannot snowball)

-- Every die's direct hit on a marked enemy: +perStack per stack, half as much on a Boss. Poison/burn/splash bypass this.
function Rares.Amount(_env, _state, _die, _ab, target, amount: number, _extra)
	local stacks = target.hexStacks
	if not stacks then
		return amount
	end
	local mark = Dice.Types.R06.mark
	local step = mark.perStack * (if target.kind == "Boss" then mark.bossMul else 1)
	return math.max(1, math.floor(amount * (1 + stacks * step) + 1e-9))
end

function Rares.OnHit(_env, _state, die, ab, target, _now, _amount, extra)
	local mark = ab.mark
	if mark and target.hp > 0 then
		target.hexStacks = math.min(mark.maxStacks, (target.hexStacks or 0) + 1) -- shared cap, no decay
		extra.Hx = target.hexStacks
	end
	if ab.freezeEvery and die.hits % ab.freezeEvery == 0 and target.hp > 0 and target.kind ~= "Boss" then
		extra.FrozenUntil = target.frozenUntil
	end
	local dot = ab.poison and target.hp > 0 and target.dots and target.dots["p" .. die.id]
	if dot then
		extra.PoisonStacks = dot.stacks
	end
end

-- Killer's owner gets killMp x the kill's MP: floor(x + 0.5), nothing under 4 base MP, at most TITHE_CAP. Two Tithe dice do
-- not stack: only the die whose hit crossed 0 pays (enemy.lastHit, set by Match).
function Rares.Kill(_state, enemy, gain: number)
	local hit = enemy.lastHit
	local killMp = hit and hit.ab.killMp
	if not killMp or gain < 4 then
		return nil
	end
	return math.min(TITHE_CAP, math.floor(gain * killMp + 0.5)), hit.seat, hit.cell
end
return Rares
