local Balance = require(script.Parent.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Parent.Config.Dice)
local Economy = require(script.Parent.Parent.Economy)

-- New Epic dice rules: E11 Reaper (every Nth hit adds a share of the target's current HP), XE12 Tether (3 enemies share
-- damage), XE13 Mint (pays MP on a timer), XE14 Surge (random die gets +attack speed). Hooks are documented in Rules/NewDice.
-- Server only. State lives on the die (tether, nextAt, surge*) or on the enemy objects, so selling a die or an enemy's
-- death leaves nothing behind. Client fields (never read back by the server):
--   Det = {t, radius, pos, ids, burnUntil} marker: E04 detonated (pos = path distance, ids = re-ignited enemies).
--   F record of a shot: Burning + BurnUntil = E04's own hit left the target burning; Ss = tether share fraction (XE12); Reap = 1..N (N = the chunk hit), Chunk = extra damage (E11); Sh = {id, amt, id, amt..} shares
--     this hit paid (XE12); Tt = {id..} when this attack formed a tether set; MintAt = the Mint's next payout time (XE13).
--   Marker F records (no Id, no Damage, the client skips them): Mint payout { Cell, Seat, Type, Mp, MintAt }; Surge
--     { Cell = source, Seat, Type, Su = target cell, SuAt = buff end (the buff starts SURGE_DELAY after the record) }.
-- Merging a die ends its Tether/Surge/Mint state (Board.Merge clears it). Known limit: Tether shares only direct shot hits (OnHit), not splash, chain or DoT damage.

local Epics = {}

local SURGE_DELAY = 0.4 -- telegraph 0.3 s + strike 0.1 s before the buff starts
local PULL_FX = 1.2 -- seconds the Gravity vortex shows at a pulled enemy (client info only)
local TETHER_LEASE = 2.5 -- seconds the Tether status icon outlives an attack (refreshed by each attack; a sold die lets it lapse)

-- Same contract as the local due() in Rules/Abilities (shares die.nextAt).
local function due(die, key: string, every: number, now: number): boolean
	die.nextAt = die.nextAt or {}
	local at = die.nextAt[key]
	if at == nil then
		die.nextAt[key] = now + every
		return false
	end
	if now >= at then
		die.nextAt[key] = now + every -- a late fire after a lock never catches up
		return true
	end
	return false
end

-- The seat (state or state.partner), its 1-based index and the cell holding `die`.
local function find(state, die)
	for index, seat in { state, state.partner } do
		for cell, d in seat.board do
			if d == die then
				return seat, index, cell
			end
		end
	end
	return nil, nil, nil
end

local function marker(state, index: number, cell: number, die, fields)
	fields.Cell, fields.Seat, fields.Type = cell, index, die.type
	fields.PlayerCount, fields.Arena = state.playerCount, state.mode
	table.insert(state.out.F, fields)
end

function Epics.Amount(_env, _state, die, ab, target, amount: number, extra)
	local p = ab.pctHit
	if p and die and die.hits % p.every == 0 then
		local frac = if target.kind == "Boss" then p.bossPct or p.pct * (p.bossMul or 1) else p.pct
		local chunk = math.max(1, math.floor(target.hp * frac + 1e-9))
		if p.cap then
			chunk = math.min(chunk, math.max(1, math.floor(p.cap * amount)))
		end
		extra.Chunk = chunk
		amount += chunk
	end
	if p and die then
		extra.Reap = (die.hits - 1) % p.every + 1
	end
	if ab.mint and die and die.nextAt and die.nextAt.mint and not die.mintHold then
		extra.MintAt = die.nextAt.mint
	end
	if die and die.detonated then -- E04: the first shot after a detonation carries it (once)
		extra.Detonated, extra.BlastRadius, die.detonated = true, die.detonated, nil
	end
	return amount
end

local function alive(state)
	local set = {}
	for _, e in state.enemies do
		if e.hp > 0 then
			set[e] = true
		end
	end
	return set
end

-- Any die's shot that damaged a tether member pays a share to the other members (damage dealt through env.damage never
-- comes back here, so a share is never shared again).
function Epics.OnHit(env, state, _die, ab, target, _now, amount: number, extra)
	local burn = ab.burn and target.hp > 0 and target.dots and target.dots.burn
	if burn then
		extra.Burning, extra.BurnUntil = true, burn.endsAt
	end
	local live
	local shareFrac
	local best = {} -- one share per recipient per hit: the largest across Tether dice, never the sum
	for _, seat in { state, state.partner } do
		for _, d in seat.board do
			local set = d and Dice.Types[d.type].tether and d.tether
			if set and table.find(set.m, target) then
				live = live or alive(state)
				shareFrac = math.max(shareFrac or 0, set.share)
				for _, m in set.m do
					if m ~= target and live[m] then
						local part = math.floor(amount * set.share * (if m.kind == "Brute" then 0.5 else 1) + 1e-9)
						if part > (best[m] or 0) then
							best[m] = part
						end
					end
				end
			end
		end
	end
	for m, part in best do
		env.damage(state, m, part)
		extra.Sh = extra.Sh or {}
		table.insert(extra.Sh, m.id)
		table.insert(extra.Sh, part)
		extra.Ss = shareFrac
	end
end

-- A set lasts until a member dies or leaves reach; the next attack then picks again: the target and the nearest others
-- on the lane, never a Boss.
-- Status icon: every member carries tetherUntil (a lease each attack renews) and its H record is resent.
local function leaseTether(env, state, set, on: boolean)
	for _, m in set.m do
		if m.hp > 0 then
			m.tetherUntil = if on then state.lastNow + TETHER_LEASE else nil
			env.updateEnemy(state, m)
		end
	end
end

function Epics.OnAttack(env, state, die, ab, first, _amount, reach, rec)
	local t = ab.tether
	if not t then
		return
	end
	local live = alive(state)
	local set = die.tether
	if set then
		for _, m in set.m do
			if not (live[m] and reach(m)) then
				leaseTether(env, state, set, false) -- the broken set's icons end now
				set = nil
				break
			end
		end
		if set then
			leaseTether(env, state, set, true)
			return
		end
	end
	local pool = {}
	for _, e in state.enemies do
		if e ~= first and e.kind ~= "Boss" and reach(e) then
			table.insert(pool, e)
		end
	end
	table.sort(pool, function(a, b)
		local da, db = math.abs(a.dist - first.dist), math.abs(b.dist - first.dist)
		return da < db or (da == db and a.id < b.id)
	end)
	local members = {}
	if first.kind ~= "Boss" then
		members[1] = first
	end
	for _, e in pool do
		if #members >= t.count then
			break
		end
		table.insert(members, e)
	end
	if #members < 2 then
		die.tether = nil
		return
	end
	die.tether = { m = members, share = t.share }
	leaseTether(env, state, die.tether, true)
	if rec then
		local ids = {}
		for i, m in members do
			ids[i] = m.id
		end
		rec.Tt = ids
	end
end

function Epics.Timers(_env, state, die, ab, now: number)
	local blast = die.blast -- E04: Abilities.Timers detonated this step
	if blast then
		die.blast = nil
		local seat, index, cell = find(state, die)
		if seat then
			local hurt = blast.hurt
			blast.hurt = nil
			marker(
				state,
				index,
				cell,
				die,
				{ Id = 0, Damage = 0, Det = blast, Hi = hurt.Hi, Ha = hurt.Ha, Did = "Burst" }
			)
		end
	end
	local pulled = die.pulled -- E07: Abilities.Timers pulled these enemies this step; one marker names them
	if pulled then
		die.pulled = nil
		local seat, index, cell = find(state, die)
		if seat and #pulled > 0 then
			local bosses = {} -- Pb: the Boss ids among them (slowed, not pulled)
			for _, e in state.enemies do
				if e.kind == "Boss" and table.find(pulled, e.id) then
					table.insert(bosses, e.id)
				end
			end
			marker(state, index, cell, die, {
				Id = 0,
				Damage = 0,
				PullIds = pulled,
				Did = "Pull",
				PullUntil = now + PULL_FX,
				Pn = die.nextAt.pull, -- the next pull stamp
				Pb = if #bosses > 0 then bosses else nil,
			})
		end
	end
	local mint, surge = ab.mint, ab.surge
	if not (mint or surge) or state.phase ~= "Playing" then
		return
	end
	local seat, index, cell = find(state, die)
	if not seat then
		return
	end
	if mint then
		local rank = 0 -- only the first maxPerBoard Mints by cell pay; the rest keep shooting with a paused timer
		for c = 1, cell do
			local d = seat.board[c]
			if d and Dice.Types[d.type].mint then
				rank += 1
			end
		end
		if rank > mint.maxPerBoard then
			die.mintHold = die.mintHold or now
		else
			if die.mintHold then
				if die.nextAt and die.nextAt.mint then
					die.nextAt.mint += now - die.mintHold
				end
				die.mintHold = nil
			end
			if due(die, "mint", mint.every, now) then
				Economy.TryChange(seat, "mp", mint.mp)
				marker(state, index, cell, die, { Mp = mint.mp, MintAt = die.nextAt.mint, Mk = rank }) -- Mk = this Mint's rank on the board
			end
		end
	end
	if surge and due(die, "surge", surge.every, now) then
		local pool, fresh = {}, {}
		for c = 1, Balance.BoardCells do
			local d = seat.board[c]
			if d and not d.lockedBy then
				table.insert(pool, c)
				if not (d.surgeUntil and d.surgeUntil > now) then
					table.insert(fresh, c)
				end
			end
		end
		if #fresh > 0 then
			pool = fresh
		end
		if #pool > 0 then
			local to = pool[state.rng:NextInteger(1, #pool)]
			local target = seat.board[to]
			if not (target.surgeUntil and target.surgeUntil > now) and target.cd > now then
				target.cd = now + (target.cd - now) / (1 + surge.speed) -- felt at once
			end
			local from = now + SURGE_DELAY
			local live = target.surgeUntil and target.surgeUntil > from
			target.surgeFrom = if live then math.min(target.surgeFrom, from) else from
			target.surgeUntil = math.max(target.surgeUntil or 0, from + surge.duration)
			target.surgeSpeed = math.max(live and target.surgeSpeed or 0, surge.speed) -- overlap: max speed, later end
			marker(state, index, cell, die, { Su = to, SuAt = target.surgeUntil })
		end
	end
end

-- Attack-speed fraction added to Formulas.Period (summed with auras by Match).
function Epics.Speed(die, now: number): number
	local until_ = die.surgeUntil
	if until_ and now >= die.surgeFrom and now < until_ then
		return die.surgeSpeed
	end
	return 0
end
return Epics
