-- Pure: which statuses are active on one enemy at match-clock time `now`, from the replicated record fields.
--   Apply(st, rec, authoritative)  merge an F record (only fields present) or an H record (Wd/Bd/Ws are cleared when absent)
--   Active(st, now, cap)           ordered list of { id, left = seconds or nil, n = stacks or nil }, at most `cap`
--   Sig(list)                      string that changes when the visible icons or stack counts change
-- H-record dice stamps (server Rules/StatusStamps): Bu burn, Pu/Ps poison + stacks, Su slow, Pl pull, Tu tether, Lu link,
-- Wk weak (Moveset), Sn stun (Moveset).
-- F-record Hu: the Deathmark trait mark (a timed vulnerable).
local EnemyStatus = {}

-- Strongest first: when more than the cap are active the control effects survive.
local ORDER =
	{ "freeze", "stun", "root", "vulnerable", "weak", "poison", "burn", "bleed", "slow", "pull", "tether", "link" }
local F_FIELDS =
	{ "SlowUntil", "FrozenUntil", "PoisonUntil", "BurnUntil", "Rt", "PoisonStacks", "Hx", "PullUntil", "Hu" }
local H_FIELDS = { "Wd", "Bd", "Ws", "Bu", "Pu", "Ps", "Su", "Pl", "Tu", "Lu", "Wk", "Sn" }

-- Returns true when the record carried at least one status field (the caller creates st lazily on that).
function EnemyStatus.Apply(st, rec, authoritative: boolean?): boolean
	local touched = false
	for _, f in F_FIELDS do
		if rec[f] ~= nil then
			st[f], touched = rec[f], true
		end
	end
	if authoritative then
		for _, f in H_FIELDS do
			st[f] = rec[f] -- the server omits an ended weapon status
			touched = touched or rec[f] ~= nil
		end
	end
	return touched
end

local function later(a: number?, b: number?): number?
	if a and b then
		return math.max(a, b)
	end
	return a or b
end

function EnemyStatus.Active(st, now: number, cap: number?)
	local ends = {
		freeze = st.FrozenUntil,
		root = st.Rt,
		poison = later(st.PoisonUntil, st.Pu),
		burn = later(st.BurnUntil, st.Bu),
		bleed = st.Bd,
		slow = later(later(st.SlowUntil, st.Ws), st.Su),
		pull = later(st.PullUntil, st.Pl),
		tether = st.Tu,
		link = st.Lu,
		weak = st.Wk,
		stun = st.Sn,
	}
	local out = {}
	for _, id in ORDER do
		if #out >= (cap or 4) then
			break
		end
		local untilT = ends[id]
		if id == "vulnerable" then
			untilT = later(st.Wd, st.Hu)
			if st.Hx and st.Hx > 0 then -- the Hex mark has no timer: it lasts until the enemy dies
				table.insert(out, { id = id, left = if untilT and untilT > now then untilT - now else nil, n = st.Hx })
				continue
			end
		end
		if untilT and untilT > now then
			local stacks = math.max(st.PoisonStacks or 0, st.Ps or 0)
			local n = if id == "poison" and stacks > 1 then stacks else nil
			table.insert(out, { id = id, left = untilT - now, n = n })
		end
	end
	return out
end

function EnemyStatus.Sig(list): string
	local parts = table.create(#list)
	for i, s in list do
		parts[i] = s.id .. (if s.n then "x" .. s.n else "")
	end
	return table.concat(parts, ",")
end

return EnemyStatus
