-- What a merge, an ultimate or a proc just did, as one short line ("1.2M DAMAGE · 8 HIT · STUN 1.5s"). The amounts are the ones the server
-- put on the record (Rules/Moveset `run`, Rules/Abilities `also`), the rest is read from the move's own data, so a text cannot drift from
-- the rules. Pure: DiceWiring shows it (MergeCallout) and EnemyView lands the damage.

local Shared = game:GetService("ReplicatedStorage").Shared
local Movesets = require(Shared.Movesets)
local Format = require(script.Parent.DamageText).Format
local parse = require(script.Parent.Dice.DiceMoves).parse

local AbilityText = {}

AbilityText.EVERY = 2.5 -- the same proc of a player shows at most this often (seconds)
AbilityText.SAME = 8 -- the very same words of the same proc: a buff that comes back all the time
AbilityText.GAP = 0.35 -- between two procs of a player
local PARTS = 4

-- Procs with no move of their own: the record's `Did`.
local BUILT_IN = {
	Chain = "CHAIN",
	Freeze = "FREEZE",
	Slow = "SLOW",
	Burst = "BURN BLAST",
	Pull = "PULLED BACK",
	Barrier = "TIME BARRIER",
	Grow = "+1 PIP",
	Overload = "OVERLOAD",
	Jackpot = "JACKPOT",
	Echo = "DOUBLE ATTACK",
}
local NAMED = { ["E12.flash"] = "BLACK FLASH", ["R01.pass"] = "EXECUTED" }
local PROC = { Nth = true, Atk = true, Cd = true, Crit = true, Kill = true, KillA = true, Wave = true, Summon = true }

local function secs(v: number): string
	return ("%.1f"):format(v):gsub("%.0$", "") .. "s"
end
local function pct(v: number): string
	return ("%d%%"):format(math.floor(v * 100 + 0.5))
end

-- The first word of a proc that has no name: what kind of blow it was.
local function word(move): string?
	for _, e in move.effects do
		if e.fx == "Repeat" then
			return "DOUBLE HIT"
		elseif e.fx == "Pierce" or e.shape == "Behind" then
			return "PIERCE"
		elseif e.fx == "Dmg" then
			return if e.shape == "Zone"
				then "BLAST"
				elseif e.shape == "Chain" then "CHAIN"
				elseif e.shape == "All" then "WAVE"
				elseif (e.count or 1) ~= 1 then "BARRAGE"
				else "POWER HIT"
		end
	end
	return nil
end

local STATUS = {
	Stun = "STUN",
	Freeze = "FREEZE",
	Bleed = "BLEED",
	Burn = "BURN",
	Poison = "POISON",
	Arise = "SHADOWS",
	Zone = "FIELD",
}
local HOLDS = { Stun = true, Freeze = true, Pull = true, Gather = true } -- a boss shrugs these off

-- What one effect did besides damage, or nil.
local function did(e, rec, pip: number, touched: boolean, bossOnly: boolean): string?
	local fx = e.fx
	local function num(group: string, v: any): any
		local n = if type(v) == "string" then Movesets.Tags[group][v] else v
		return if e.perPip == group and n then n * pip else n
	end
	if fx == "MP" then
		return if rec.Mg then ("+%d MP"):format(rec.Mg) else nil
	elseif fx == "Free" then
		return "FREE SUMMON"
	elseif fx == "PipUp" or fx == "Pip" then
		return if rec.Cl and #rec.Cl > 0 then "+1 PIP" else nil
	elseif fx == "Spawn" then
		return if rec.Cl and #rec.Cl > 0 then "+1 DIE" else nil
	elseif fx == "Shadow" then
		return if rec.Sh then "+1 SHADOW" else nil
	elseif fx == "Emp" then
		return ("+%s DAMAGE %s"):format(pct(num("buff", e.add)), secs(num("dur", e.secs)))
	elseif fx == "Haste" or fx == "Boon" then
		return ("+%s SPEED %s"):format(pct(num("buff", e.add)), secs(num("dur", e.secs)))
	elseif fx == "Zone" or fx == "Arise" then
		return STATUS[fx] .. " " .. secs(num("dur", e.secs))
	elseif not touched or (bossOnly and HOLDS[fx]) then
		return nil
	elseif STATUS[fx] then
		return STATUS[fx] .. " " .. secs(num("dur", e.secs))
	elseif fx == "Slow" then
		return "SLOW " .. pct(num("buff", e.amount))
	elseif fx == "Weak" then
		return ("+%s DAMAGE TAKEN"):format(pct(num("buff", e.amount)))
	elseif fx == "Pull" then
		return "PUSHED BACK"
	elseif fx == "Gather" then
		return "PULLED IN"
	end
	return nil
end

-- Why a merge or an ultimate did nothing: nobody on the road, or no die left to raise.
local function missed(move): string
	for _, e in move.effects do
		if e.fx == "Dmg" or e.fx == "PctCur" or e.fx == "Exec" then
			return "NO ENEMIES TO HIT"
		elseif e.fx == "PipUp" then
			return "NO DIE TO RAISE"
		end
	end
	return ""
end

-- rec = an F record, kindOf(id) = "Boss" | "Grunt" ... of an enemy on screen (nil when gone).
-- Returns what to show, or nil: { kind = "merge" | "ult" | "proc", key = the throttle key, name = the merge's name?, line = the result }.
function AbilityText.of(rec, kindOf: ((number) -> string?)?)
	local id, moveId = parse(rec.Mv)
	local parts, kind, name, first = {}, "proc", nil, nil
	local move
	for _, m in if id and Movesets.Dice[id] then Movesets.Dice[id].moves else {} do
		move = if m.id == moveId then m else move
	end
	local hits, damage = rec.Hn, rec.Hd
	if move then
		if move.on == "Merged" then
			kind, name = "merge", move.name
		elseif move.on == "Tap" then
			kind = "ult"
		elseif not (PROC[move.on] or move.chance or NAMED[rec.Mv]) then
			return nil -- it happens on every hit: not news
		end
		first = if kind == "merge" then nil else NAMED[rec.Mv] or word(move)
	elseif rec.Did or rec.Chunk then
		first = BUILT_IN[rec.Did] or "HEALTH CUT"
		if rec.Did == "Jackpot" or rec.Did == "Overload" then
			damage, hits = rec.Damage, nil
		elseif rec.Did == "Slow" then
			first ..= if rec.Sl then (" %d%%"):format(rec.Sl) else ""
		elseif rec.Did == "Pull" then
			hits = #rec.PullIds
		elseif rec.Hi then
			hits, damage = #rec.Hi, 0
			for _, amount in rec.Ha do
				damage += amount
			end
		elseif rec.Did == nil then
			damage = rec.Chunk
		end
	else
		return nil
	end
	if damage and damage > 0 then
		table.insert(parts, Format(damage) .. " DAMAGE")
	end
	if move then
		local ids = rec.Hi or rec.VisualIds or rec.Ids or {}
		local bossOnly = #ids > 0
		for _, enemyId in ids do
			bossOnly = bossOnly and kindOf ~= nil and kindOf(enemyId) == "Boss"
		end
		local seen = {}
		for _, e in move.effects do
			local text = did(e, rec, rec.Pp or 1, #ids > 0, bossOnly)
			if text and not seen[text] then
				seen[text] = true
				table.insert(parts, text)
			end
		end
	end
	if hits and hits > 1 then
		table.insert(parts, math.min(#parts + 1, 2), hits .. " HIT")
	end
	if (rec.Hk or 0) > 0 then
		table.insert(parts, math.min(#parts + 1, 3), rec.Hk .. " KO")
	end
	local line = table.concat(parts, " · ", 1, math.min(#parts, PARTS))
	if move and line == "" then
		if kind == "proc" and not NAMED[rec.Mv] then
			return nil -- its target was already gone
		end
		line = if kind == "proc" then "" else missed(move)
	end
	if first then
		line = if line == "" then first else first .. "  " .. line
	end
	if line == "" and name == nil then
		return nil
	end
	return { kind = kind, key = rec.Mv or (rec.Type .. (rec.Did or "Chunk")), name = name, line = line }
end

-- Whether a proc text may show now (`last` = the caller's table: when and what each key said).
function AbilityText.due(
	last: { [string]: { at: number, line: string? } },
	key: string,
	now: number,
	line: string?
): boolean
	local mine, any = last[key], last.any
	local wait = if mine and mine.line == line then AbilityText.SAME else AbilityText.EVERY
	if (mine and now - mine.at < wait) or (any and now - any.at < AbilityText.GAP) then
		return false
	end
	last[key], last.any = { at = now, line = line }, { at = now }
	return true
end

return AbilityText
