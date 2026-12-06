-- Loader for the new dice rules (one group module per rarity: Commons, Rares, ...). Rules/Abilities calls Attach once
-- at its end; this wraps its hooks so every group sees them, and adds two: Amount and Stamp.
--
-- To add a group: create a module in Rules/NewDice returning a table of any of these hooks, then add it to GROUPS below. To release a die: add its id to RELEASED in Config/Dice.
-- Hooks (every argument but the trailing ones is exactly as in Rules/Abilities; `ab` is the die's config at its class):
--   Copy(board, cell, now)                                        summon / merge
--   Amount(env, state, die, ab, target, amount, extra) -> amount  before a shot's damage (the group may change it)
--   OnHit(env, state, die, ab, target, now, amount, extra)        after a shot damaged `target` (amount = final damage)
--   OnAttack(env, state, die, ab, first, amount, reach, rec)      once per attack after its shots; rec = its last F record
--   Timers(env, state, die, ab, now, reach)                       once per die per Step
--   Tick(env, state, now, dt)                                     once per Step
--   Discount(seat) -> fraction                                    off Power Up prices (Abilities.PowerUpDiscount takes the max)
--   Merge(state, index, cell, now, typeId)                        two dice of `typeId` were merged into `cell` of seat `index`
--   Kill(state, enemy, gain) -> extraMp?, seat?, cell?            as an enemy dies (gain = its base MP); first group to answer pays
-- `extra` is a per-shot table the groups fill with compact client fields; Match copies it onto the F record (Stamp).
-- Server only: nothing here reads client input. Hooks must not yield and must not leave state that outlives the match.

local TimerRegistry = require(script.TimerRegistry)
local Commons = require(script.Commons)
local Rares = require(script.Rares)
local MythicSecret = require(script.MythicSecret)
local Epics = require(script.Epics)
local Legendaries = require(script.Legendaries)
local Ascended = require(script.Ascended)

local GROUPS = { Commons, Rares, MythicSecret, Epics, Legendaries, Ascended } -- Legendaries after Epics: Sunder's cap trims the chunk Epics' pctHit added

local dice = {}

local function each(hook: string, ...)
	for _, group in GROUPS do
		local fn = group[hook]
		if fn then
			fn(...)
		end
	end
end

function dice.Attach(Abilities)
	local copy, onHit, onAttack, timers, tick =
		Abilities.Copy, Abilities.OnHit, Abilities.OnAttack, Abilities.Timers, Abilities.Tick
	function Abilities.Copy(board, cell, now)
		local source = copy(board, cell, now)
		each("Copy", board, cell, now)
		return source
	end
	function Abilities.OnHit(env, state, die, ab, target, now, amount, extra)
		local slowed = onHit(env, state, die, ab, target, now)
		each("OnHit", env, state, die, ab, target, now, amount, extra)
		return slowed
	end
	function Abilities.OnAttack(env, state, die, ab, first, amount, reach, rec)
		onAttack(env, state, die, ab, first, amount, reach, rec)
		each("OnAttack", env, state, die, ab, first, amount, reach, rec)
	end
	function Abilities.Timers(env, state, die, ab, now, reach)
		timers(env, state, die, ab, now, reach)
		each("Timers", env, state, die, ab, now, reach)
	end
	function Abilities.Tick(env, state, now, dt)
		tick(env, state, now, dt)
		each("Tick", env, state, now, dt)
	end
	function Abilities.Amount(env, state, die, ab, target, amount, extra)
		for _, group in GROUPS do
			if group.Amount then
				amount = group.Amount(env, state, die, ab, target, amount, extra)
			end
		end
		return amount
	end
	function Abilities.Kill(state, enemy, gain)
		for _, group in GROUPS do
			if group.Kill then
				local mp, seat, cell = group.Kill(state, enemy, gain)
				if mp then
					return mp, seat, cell
				end
			end
		end
		return nil
	end
	-- Attack-speed fraction a die gets on top of its auras (Surge); Match adds it to Formulas.Period's aura.
	function Abilities.Speed(die, now, seat, cell)
		local bonus = 0
		for _, group in GROUPS do
			if group.Speed then
				bonus += group.Speed(die, now, seat, cell)
			end
		end
		return bonus
	end
	-- Fraction off Power Up prices for a seat (Vault); the best group answer wins, they never stack.
	function Abilities.PowerUpDiscount(seat)
		local best = 0
		for _, group in GROUPS do
			if group.Discount then
				best = math.max(best, group.Discount(seat))
			end
		end
		return best
	end
	-- Two dice of `typeId` were merged into `cell` of seat `index` (Gavel, Harlequin, Marauder).
	function Abilities.Merge(state, index, cell, now, typeId)
		each("Merge", state, index, cell, now, typeId)
	end
	function Abilities.Stamp(rec, extra)
		for key, value in extra do
			rec[key] = value
		end
	end
end

dice.TimerRegistry, dice.Commons, dice.Rares, dice.MythicSecret, dice.Epics, dice.Legendaries =
	TimerRegistry, Commons, Rares, MythicSecret, Epics, Legendaries

return dice
