-- New Common dice rules: C14 Anvil (Brute/Boss bonus, data only), C15 Wager (random damage roll), XC10 Shackle (rare root),
-- XC11 Blast (splash). Hooks are documented in Rules/NewDice. Everything is server-side and per enemy or per shot, so
-- removing, merging or selling a die mid-effect cannot strand state (a root ends on the enemy's own clock).
-- Per-shot F record fields (client info only): Hv = true (C14 hit a Brute/Boss), Wg = 1..6 (C15 roll bucket, never the
-- percent), Rt = root end time (XC10 just rooted the target) and Rc = its chance, Vs = the damage multiplier a die's vsKind /
-- vsArmored gave against the target (C01/C03/C14, only when > 1), Ar = true when the armoured-kind part of it applied (C03), Sp = victim count and SpIds = their ids, at most 8 (XC11).
local Enemies = require(script.Parent.Parent.Parent.Config.Enemies)

local Commons = {}

local SPLASH_MAX = 8
local ROOTABLE = { Grunt = true, Runner = true } -- Brutes and Bosses are immune

function Commons.Amount(_env, state, die, ab, target, amount: number, extra)
	local vs = (if ab.vsKind and ab.vsKind[target.kind] then ab.vsKind[target.kind] else 1)
		* (if ab.vsArmored and Enemies.Kinds[target.kind].armored then ab.vsArmored else 1)
	if vs > 1 then
		extra.Vs = vs
		if ab.vsArmored and Enemies.Kinds[target.kind].armored then
			extra.Ar = true -- C03: the armoured-kind bonus applied
		end
	end
	if ab.vsKind and ab.vsKind[target.kind] and die and die.type == "C14" then
		extra.Hv = true
	end
	local wager = ab.wager
	if wager then
		-- mean min + (max-min)/(1+skew) = 1.0 at the default 0.4..2.6 with skew 8/3; drawn from the match rng per shot
		local mult = wager.min + (wager.max - wager.min) * state.rng:NextNumber() ^ wager.skew
		extra.Wg = math.clamp(1 + math.floor((mult - wager.min) / (wager.max - wager.min) * 6), 1, 6)
		return math.max(1, math.floor(amount * mult + 1e-9))
	end
	return amount
end

function Commons.OnHit(env, state, _die, ab, target, now: number, _amount, extra)
	local root = ab.root
	if
		root
		and target.hp > 0
		and ROOTABLE[target.kind]
		and not target.rooted
		and state.rng:NextNumber() < root.chance
	then
		target.rooted = true -- once per enemy, for life
		target.frozen = true
		target.frozenUntil = math.max(target.frozenUntil or 0, now + root.duration)
		env.refreshSpeed(state, target, now)
		extra.Rt, extra.Rc = target.frozenUntil, root.chance
	end
end

function Commons.OnAttack(env, state, _die, ab, first, amount: number, reach, rec)
	local splash = ab.splash
	if not splash then
		return
	end
	local near = {}
	for _, e in state.enemies do
		if e ~= first and e.seat == first.seat and reach(e) and math.abs(e.dist - first.dist) <= splash.radius then
			table.insert(near, e)
		end
	end
	table.sort(near, function(a, b)
		return math.abs(a.dist - first.dist) < math.abs(b.dist - first.dist)
	end)
	local hit = math.max(1, math.floor(amount * splash.mul + 1e-9))
	local ids = {}
	for i = 1, math.min(SPLASH_MAX, #near) do
		env.damage(state, near[i], hit)
		ids[i] = near[i].id
	end
	if rec and #ids > 0 then
		rec.Sp, rec.SpIds = #ids, ids
	end
end
return Commons
