-- What a merge, an ultimate or a proc just did, as one or two chips: an icon and a short value ("1.2M", "1.2s", "+25%"). The amounts are the
-- ones the server put on the record (Rules/Moveset `run`, Rules/Abilities `also`), the rest is read from the move's own data, so a text cannot
-- drift from the rules. Pure: DiceWiring shows it (MergeCallout) and EnemyView lands the damage.

local Shared = game:GetService("ReplicatedStorage").Shared
local Display = require(Shared.Display)
local Movesets = require(Shared.Movesets)
local StatusIcons = require(Shared.StatusIcons)
local Sprites = require(script.Parent.Parent.Sprites)
local Format = require(script.Parent.DamageText).Format
local parse = require(script.Parent.Dice.DiceMoves).parse

local AbilityText = {}

AbilityText.EVERY = 4 -- the same proc of a player shows at most this often (seconds)
AbilityText.SAME = 10 -- the very same words of the same proc: a buff that comes back all the time
AbilityText.GAP = 0.8 -- between two procs of a player
AbilityText.CHIPS = 2

local GOOD = "#8CF58A"
-- How a chip looks: its icon (nil = words only) and the colour of its value. Statuses wear the icon the enemy gets over its health bar.
AbilityText.Look = {
	damage = { Image = Sprites.Stat.Damage, Color = "#FFA63D" }, -- DamageText.SKILL_COLOR: the colour of its numbers on the enemies
	power = { Image = Sprites.Stat.Damage, Color = GOOD },
	speed = { Image = Sprites.Stat.Speed, Color = GOOD },
	mp = { Image = Sprites.Hud.MpCrystal, Color = "#7FD8FF" },
	good = { Color = GOOD },
	name = { Color = "#FFE14D" },
}
for id, icon in StatusIcons do
	AbilityText.Look[id] = icon
end

-- Procs with no move of their own (the record's `Did`): their chip. "" = the damage goes there.
local BUILT_IN = {
	Chain = { "damage", "" },
	Burst = { "burn", "" },
	Freeze = { "freeze", "FREEZE" },
	Slow = { "slow", "SLOW" },
	Pull = { "pull", "PULL" },
	Barrier = { "name", "TIME BARRIER" },
	Grow = { "good", "+1 PIP" },
	Overload = { "name", "OVERLOAD" },
	Jackpot = { "name", "JACKPOT" },
	Echo = { "name", "DOUBLE ATTACK" },
}
local NAMED = { ["E12.flash"] = "BLACK FLASH", ["R01.pass"] = "EXECUTED" }
local PROC = { Nth = true, Atk = true, Cd = true, Crit = true, Kill = true, KillA = true, Wave = true, Summon = true }

local function secs(v: number): string
	return ("%.1f"):format(v):gsub("%.0$", "") .. "s"
end
local function pct(v: number): string
	return ("%d%%"):format(math.floor(v * 100 + 0.5))
end

local STATUS = { Stun = "stun", Freeze = "freeze", Bleed = "bleed", Burn = "burn", Poison = "poison" }
local HOLDS = { Stun = true, Freeze = true, Pull = true, Gather = true } -- a boss shrugs these off

-- What one effect did besides damage (a chip's look and value), or nil.
local function did(e, rec, pip: number, touched: boolean, bossOnly: boolean): (string?, string?)
	local fx = e.fx
	local function num(group: string, v: any): any
		local n = if type(v) == "string" then Movesets.Tags[group][v] else v
		return if e.perPip == group and n then n * pip else n
	end
	if fx == "MP" then
		if rec.Mg then
			return "mp", "+" .. rec.Mg
		end
	elseif fx == "Free" then
		return "good", "FREE SUMMON"
	elseif fx == "PipUp" or fx == "Pip" or fx == "Spawn" then
		if rec.Cl and #rec.Cl > 0 then
			return "good", if fx == "Spawn" then "+1 DIE" else "+1 PIP"
		end
	elseif fx == "Shadow" then
		if rec.Sh then
			return "good", "+1 SHADOW"
		end
	elseif fx == "Emp" then
		return "power", "+" .. pct(num("buff", e.add))
	elseif fx == "Haste" or fx == "Boon" then
		return "speed", "+" .. pct(num("buff", e.add))
	elseif fx == "Zone" or fx == "Arise" then
		return "name", (if fx == "Zone" then "FIELD " else "SHADOWS ") .. secs(num("dur", e.secs))
	elseif not touched or (bossOnly and HOLDS[fx]) then
		return nil
	elseif STATUS[fx] then
		return STATUS[fx], secs(num("dur", e.secs))
	elseif fx == "Slow" then
		return "slow", pct(num("buff", e.amount))
	elseif fx == "Weak" then
		return "weak", "+" .. pct(num("buff", e.amount))
	elseif fx == "Pull" or fx == "Gather" then
		return "pull", if fx == "Pull" then "PUSH" else "PULL"
	end
	return nil
end

-- A move that needs an enemy on the road, or a die to raise.
local function aims(move): boolean
	for _, e in move.effects do
		if e.fx == "Dmg" or e.fx == "PctCur" or e.fx == "Exec" or e.fx == "PipUp" then
			return true
		end
	end
	return false
end

export type Chip = { look: string, text: string }

-- rec = an F record, kindOf(id) = "Boss" | "Grunt" ... of an enemy on screen (nil when gone).
-- Returns what to show, or nil: { kind = "merge" | "ult" | "proc", key = the throttle key, name = the merge's name or, for an ultimate, the die's, chips, line = the chips
-- as words (to tell two texts apart) }. nil, true = a merge ability that found nobody: nothing of it is shown, or it looks like a bug. A merge and an ultimate say two things at most, a proc one (its damage is already on the enemies).
function AbilityText.of(rec, kindOf: ((number) -> string?)?): (any?, boolean?)
	local id, moveId = parse(rec.Mv)
	local chips: { Chip }, kind, name = {}, "proc", nil
	local function chip(look: string, text: string)
		table.insert(chips, { look = look, text = text })
	end
	local move
	for _, m in if id and Movesets.Dice[id] then Movesets.Dice[id].moves else {} do
		move = if m.id == moveId then m else move
	end
	local damage = rec.Hd or 0
	if move then
		if move.on == "Merged" then
			kind, name = "merge", move.name
		elseif move.on == "Tap" then
			kind, name = "ult", Display.Dice[id].Name
		elseif not (PROC[move.on] or move.chance or NAMED[rec.Mv]) then
			return nil -- it happens on every hit: not news
		end
		local special = NAMED[rec.Mv]
		if special then
			chip("name", special)
		end
		if damage > 0 then
			chip("damage", Format(damage))
		end
		local ids = rec.Hi or rec.VisualIds or rec.Ids or {}
		local bossOnly = #ids > 0
		for _, enemyId in ids do
			bossOnly = bossOnly and kindOf ~= nil and kindOf(enemyId) == "Boss"
		end
		for _, e in move.effects do
			local look, text = did(e, rec, rec.Pp or 1, #ids > 0, bossOnly)
			if look and text and not (#chips > 0 and chips[#chips].text == text) then
				chip(look, text)
			end
		end
		if kind == "proc" and not special and #chips > 1 then
			chips = { chips[if damage > 0 then 2 else 1] }
		end
		if #chips == 0 then
			if kind == "proc" then
				return nil -- its target was already gone
			elseif kind == "merge" and #ids == 0 and aims(move) then
				return nil, true
			end
		end
	elseif rec.Did or rec.Chunk then
		if rec.Did == "Jackpot" or rec.Did == "Overload" then
			damage = rec.Damage or 0
		elseif rec.Hi then
			damage = 0
			for _, amount in rec.Ha do
				damage += amount
			end
		elseif rec.Did == nil then
			damage = rec.Chunk
		end
		local built = BUILT_IN[rec.Did] or { "damage", "" }
		if rec.Did == "Slow" and rec.Sl then
			chip("slow", rec.Sl .. "%")
		elseif built[2] ~= "" then
			chip(built[1], built[2])
			if damage > 0 and built[1] == "name" then
				chip("damage", Format(damage))
			end
		elseif damage > 0 then
			chip(built[1], Format(damage))
		end
	end
	if #chips == 0 and name == nil then
		return nil
	end
	local words = {}
	for i, c in chips do
		if i > AbilityText.CHIPS then
			chips[i] = nil
		else
			table.insert(words, c.look .. " " .. c.text)
		end
	end
	return {
		kind = kind,
		key = rec.Mv or (rec.Type .. (rec.Did or "Chunk")),
		name = name,
		chips = chips,
		line = table.concat(words, " · "),
	}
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
