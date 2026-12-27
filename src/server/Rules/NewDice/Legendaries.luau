local Balance = require(script.Parent.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Parent.Config.Dice)
local DiceClasses = require(script.Parent.Parent.Parent.Config.DiceClasses)
local Progression = require(script.Parent.Parent.Parent.Config.Progression)
local Board = require(script.Parent.Parent.Board)
local Economy = require(script.Parent.Parent.Economy)

local Registry = require(script.Parent.TimerRegistry)
-- New Legendary dice rules: XL07 Sunder (every 5th hit adds % of current health), XL08 Overgrowth (damage grows per cleared
-- wave), XL09 Nexus (damage shared along a web of enemies), XL10 Prism (re-fires adjacent dice's timers), XL11 Vault (MP
-- dividend + cheaper Power Ups). Hooks are documented in Rules/NewDice. State lives on the die (die.web, die.nextAt, reset
-- by a merge), on the enemy or on the seat, so a die sold mid-effect strands nothing.
-- Per-shot F record fields (client info only):
--   Sk 1..5  Sunder hit counter after this hit (5 = proc); the chunk itself is Epics' generic pctHit rule (field Chunk)
--   Se       Sunder proc period (hits per proc)
--   Gw       Overgrowth damage multiplier (2 decimals; 1 + growth.max = capped), Gp = its growth per wave at the die's class
--   Ns       Nexus share fraction of the relay (Brutes take bruteShare of it)
--   Nx       Nexus web member ids (target first, <= 6), only when the web was formed or its members changed
--   Nr       Nexus ids that received a relay from this hit (<= 5)
-- Marker records (Id = 0, Damage = 0, Type = die id, Cell/Seat of the die):
--   Pq       Prism: server time its re-fire lands (the charge starts now)
--   Pr       Prism: { t = re-fire time, cells = cells re-fired, lk = { cell, until }? } lk = a neighbour that is locked
--   Va       Vault: MP paid out at this tick
--   Rf       L07 Chrono: { t, radius, pos (path distance), S = {id, slow, statusMs, ...}, Sl = { {id, slowFraction, statusMs} }, Rw = rewound ids }

local Legendaries = {}

local SUNDER_CAP = 30 -- the proc chunk is at most this many times the hit that carried it (tune)
local MAX_WEBS = 2 -- Nexus webs one enemy may belong to (tune)
local CHARGE = 0.55 -- Prism: charge 0.40 + beam 0.15 before the re-fire lands
local WINDOW = 2 -- Vault: dividend window, seconds

local function viewOf(seat, die)
	return DiceClasses.View(die.type, Progression.Class(Dice.Types[die.type].rarity, seat.levels[die.type] or 1))
end

local function seatsOf(state): { any }
	return if state.partner then { state, state.partner } else { state }
end

local function marker(state, die, cell: number, index: number, fields)
	local rec = {
		Cell = cell,
		Seat = index,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = 0,
		Type = die.type,
		Damage = 0,
	}
	for key, value in fields do
		rec[key] = value
	end
	table.insert(state.out.F, rec)
end

local function locate(state, die): (number, number, any)
	for index, seat in seatsOf(state) do
		for cell, d in seat.board do
			if d == die then
				return cell, index, seat
			end
		end
	end
	return 0, 1, state
end

-- Overgrowth --------------------------------------------------------------------------------

function Legendaries.Amount(_env, state, die, ab, _target, amount: number, extra)
	local chunk = extra.Chunk
	if chunk and die and die.type == "XL07" then
		-- Sunder: Epics' pctHit already added the chunk to `amount`; keep it under SUNDER_CAP x the hit that carried it
		local cap = SUNDER_CAP * (amount - chunk)
		if chunk > cap then
			extra.Chunk, amount = cap, amount - chunk + cap
		end
		return amount
	end
	local g = ab.growth
	if not g then
		return amount
	end
	local mul = 1 + math.min(g.max, g.perWave * (state.wavesCompleted or 0)) -- the match's cleared waves, never per die
	extra.Gw, extra.Gp = math.floor(mul * 100 + 0.5) / 100, g.perWave
	return math.max(1, math.floor(amount * mul + 1e-9))
end

-- Nexus --------------------------------------------------------------------------------------

local function linkable(enemy, now: number): boolean
	return enemy.hp > 0 and enemy.kind ~= "Boss" and (enemy.bornAt == nil or now - enemy.bornAt >= Balance.SpawnGrace)
end

local function websOf(state, enemy, now: number): number
	local n = 0
	for _, seat in seatsOf(state) do
		for _, die in seat.board do
			if die and die.web and now < die.web.at and die.web.set[enemy] then
				n += 1
			end
		end
	end
	return n
end

-- Adds the nearest valid unlinked enemies (path distance to the target, same lane) until the web has link.count members.
local function fill(state, web, target, link, now: number): boolean
	local need = link.count - #web.list
	if need <= 0 then
		return false
	end
	local pool = {}
	for _, e in state.enemies do
		if e.seat == target.seat and not web.set[e] and linkable(e, now) and websOf(state, e, now) < MAX_WEBS then
			table.insert(pool, e)
		end
	end
	table.sort(pool, function(a, b)
		local ga, gb = math.abs(a.dist - target.dist), math.abs(b.dist - target.dist)
		if ga ~= gb then
			return ga < gb
		end
		return a.id < b.id
	end)
	for i = 1, math.min(need, #pool) do
		web.set[pool[i]] = true
		table.insert(web.list, pool[i])
	end
	return #pool > 0
end

local function nexus(env, state, die, link, target, now: number, amount: number, extra)
	if target.kind == "Boss" then
		return -- bosses are never linked: the shot works normally and no web forms
	end
	local web = die.web
	if web and now >= web.at then
		web = nil
	end
	local changed = false
	if not (web and web.set[target]) then
		if target.hp <= 0 then
			die.web = nil
			return
		end
		die.web = nil -- not counted against the enemy cap while its candidates are picked
		web = { list = { target }, set = { [target] = true }, at = now }
		fill(state, web, target, link, now)
		changed = true
	end
	web.at = now + link.expires -- expires `expires` s after the last shot
	local ids = {}
	for _, m in web.list do
		if m ~= target and m.hp > 0 then
			local share = link.share * (if m.kind == "Brute" or target.kind == "Brute" then link.bruteShare else 1)
			env.damage(state, m, math.max(1, math.floor(amount * share + 1e-9))) -- no relay of a relay, no on-hit effects
			table.insert(ids, m.id)
		end
	end
	extra.Nr, extra.Ns = ids, link.share
	local alive = {}
	for _, m in web.list do
		if m.hp > 0 then
			table.insert(alive, m)
		else
			web.set[m] = nil
			changed = true
		end
	end
	web.list = alive
	if target.hp > 0 and fill(state, web, target, link, now) then
		changed = true
	end
	if #web.list < 2 then
		die.web = nil
		return
	end
	die.web = web
	for _, m in web.list do
		m.linkUntil = web.at -- status icon: the web's expiry; the member's H record is resent
		env.updateEnemy(state, m)
	end
	if changed then
		local members = {}
		for i, m in web.list do
			members[i] = m.id
		end
		extra.Nx = members
	end
end

function Legendaries.OnHit(env, state, die, ab, target, now: number, amount: number, extra)
	local sunder = ab.pctHit
	if sunder and die.type == "XL07" then -- pctHit is shared with E11 Reaper
		local k = die.hits % sunder.every
		extra.Sk = if k == 0 then sunder.every else k
		extra.Se = sunder.every -- client info: the proc period
	end
	if ab.link then
		nexus(env, state, die, ab.link, target, now, amount, extra)
	end
end

-- Prism --------------------------------------------------------------------------------------

-- Existing timers (Rules/Abilities): forcing the due time to now makes the next check fire and rearm a full period.
for _, key in { "detonate", "pull", "rift", "wyrmfire", "mint", "surge" } do
	Registry[key] = function(die, ab, now: number): boolean
		if not (ab[key] and die.nextAt and die.nextAt[key]) or die.mintHold then
			return false -- no such timer, not started yet, or a Mint held over the board cap
		end
		die.nextAt[key] = now
		return true
	end
end

local function refire(state, die, relay, now: number)
	local cell, index, seat = locate(state, die)
	local cells, lock = {}, nil
	for _, c in Board.Neighbours(cell) do
		local n = seat.board[c]
		local nab = n and viewOf(seat, n)
		if n and not n.lockedBy and not (nab.relay or nab.doom) then -- Prism chains would loop; Doomsday is a Secret wipe
			local last = n.nextAt and n.nextAt.relayAt
			if nab.eclipse and last and now - last < relay.eclipseGap then
				lock = { c, last + relay.eclipseGap }
			else
				local fired = false
				for _, fire in Registry do
					fired = fire(n, nab, now) or fired
				end
				if fired then
					n.nextAt = n.nextAt or {}
					n.nextAt.relayAt = now
					table.insert(cells, c)
				end
			end
		end
	end
	marker(state, die, cell, index, { Pr = { t = now, cells = cells, lk = lock } })
end

function Legendaries.Timers(_env, state, die, ab, now: number, _reach)
	local rift = die.riftFx -- L07: Abilities.Timers fired the rift this step
	if rift then
		die.riftFx = nil
		local cell, index = locate(state, die)
		marker(state, die, cell, index, { Rf = rift, Did = "Barrier" })
	end
	local relay = ab.relay
	if not relay then
		return
	end
	die.nextAt = die.nextAt or {}
	local t = die.nextAt
	if t.prism == nil then
		t.prism = now + relay.every
	elseif now >= t.prism then
		t.prism = math.max(t.prism + relay.every, now + 0.001)
		t.prismFire = now + CHARGE
		local cell, index = locate(state, die)
		marker(state, die, cell, index, { Pq = t.prismFire })
	end
	if t.prismFire and now >= t.prismFire then
		t.prismFire = nil
		refire(state, die, relay, now)
	end
end

-- Vault --------------------------------------------------------------------------------------

-- Best Vault of a seat: the largest dividend and discount count, they never stack. nil without a Vault.
local function bestVault(seat)
	local best, bestCell
	for cell, die in seat.board do
		if die and die.type == "XL11" then
			local v = viewOf(seat, die).vault
			if best == nil or v.interest > best.interest then
				best, bestCell = v, cell
			end
		end
	end
	return best, bestCell
end

-- Fraction off a Power Up price for this seat (0 without a Vault).
function Legendaries.Discount(seat): number
	local v = bestVault(seat)
	return if v then v.powerUpDiscount else 0
end

-- Every WINDOW s the Vault pays `interest` of the MP the seat EARNED in that window (Economy counts seat.mpEarned),
-- never of the bank, so holding MP earns nothing and the payout itself is not income. Zero income, zero payout.
function Legendaries.Tick(_env, state, now: number, _dt)
	for index, seat in seatsOf(state) do
		local earned = seat.mpEarned or 0
		local v, cell = bestVault(seat)
		if v == nil then
			seat.vaultAt, seat.vaultMark = nil, earned
		elseif seat.vaultAt == nil then
			seat.vaultAt, seat.vaultMark = now + WINDOW, earned
		elseif now >= seat.vaultAt then
			seat.vaultAt = math.max(seat.vaultAt + WINDOW, now + 0.001)
			local income = earned - (seat.vaultMark or earned)
			seat.vaultMark = earned
			if income > 0 then
				local pay = math.ceil(income * v.interest - 1e-9)
				local ok, total = Economy.Sum(seat.mp, pay) -- not TryChange: the dividend is not income
				if ok then
					seat.mp = total
					state.out.dirty = true
					marker(state, seat.board[cell], cell, index, { Va = pay })
				end
			end
		end
	end
end
return Legendaries
