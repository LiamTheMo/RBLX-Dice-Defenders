-- Pip-text vocabulary: turns a moveset entry (Shared/Movesets) into the player-facing pip rows, so every number a player reads comes
-- from the data that the engine runs. Pure; client and server may require it.
--   Formatting helpers   pct, num, secs, studs, ord, cd, mult, count: one place for how a number is written.
--   Auto text            PipText.line(move, tags)   "Every 4th hit: splash 8 studs for 120% damage"  (trigger + effects)
--   Template override    a move may carry `txt = "Every {every:ord} hit: {fx1.count} lightning hits for {fx1.mul:pct}"`: a
--                        {field:fmt} placeholder reads `field` from the move, or `fxN.field` from its Nth effect; the tags are
--                        resolved first (mul = "high" shows 500%). A template must contain NO digits of its own (a spec checks).
--   Tier rows            PipText.tiers(def, tags) = { pip3, pip5, pip7, evo1, evo2 } strings (a missing tier is nil).
-- Row rule: every move line carries its numbers and stays within 14 words (a spec checks).
local Display = require(script.Parent.Display)

local PipText = {}

-- Helpers -------------------------------------------------------------------------------------------------------------------

function PipText.num(x: number): string
	local r = math.floor(x * 100 + 0.5) / 100
	if r == math.floor(r) then
		return tostring(math.floor(r))
	end
	return (string.format("%.2f", r):gsub("0+$", ""))
end

function PipText.pct(x: number): string -- 1.2 -> "120%"
	return PipText.num(x * 100) .. "%"
end

function PipText.secs(x: number): string
	return PipText.num(x) .. "s"
end

function PipText.studs(x: number): string
	return PipText.num(x) .. " studs"
end

function PipText.cd(x: number): string
	return PipText.num(x) .. "s cooldown"
end

function PipText.mult(x: number): string
	return PipText.num(x) .. "x"
end

function PipText.ord(n: number): string
	local t = n % 100
	local s = if t >= 11 and t <= 13 then "th" else ({ [1] = "st", [2] = "nd", [3] = "rd" })[n % 10] or "th"
	return PipText.num(n) .. s
end

-- 3 "enemy" -> "3 enemies"; 1 -> "1 enemy".
function PipText.count(n: number, one: string, many: string?): string
	local word = if n == 1 then one else (many or (one .. "s"))
	return PipText.num(n) .. " " .. word
end

local FMT = {
	num = PipText.num,
	pct = PipText.pct,
	secs = PipText.secs,
	studs = PipText.studs,
	cd = PipText.cd,
	mult = PipText.mult,
	ord = PipText.ord,
}

-- Numbers: tag groups and which field uses which ---------------------------------------------------------------------------

-- field -> tag group (the same table the engine resolves with).
local GROUP = {
	mul = "dmg",
	dps = "dmg",
	add = "buff",
	amount = "buff",
	secs = "dur",
	count = "count",
	pct = "pct",
	share = "share",
	frac = "frac",
	cost = "mp",
	cooldown = "cd",
}
PipText.Groups = GROUP

-- The number of `field` of a move or effect `t`: a tag resolves through `tags`; a Cd move's `every` is a cd tag.
function PipText.value(t: any, field: string, tags: any, move: any?): number?
	local v = t[field]
	if type(v) == "string" then
		local group = if field == "every" then "cd" else GROUP[field]
		return if group and tags[group] then tags[group][v] else nil
	end
	if type(v) == "number" and field == "every" and move and move.on == "Cd" then
		return v
	end
	return v
end

-- Templates -------------------------------------------------------------------------------------------------------------------

-- Fills "{field:fmt}" / "{fxN.field:fmt}" from the move. Returns the text (an unknown field or tag leaves "?" so a spec fails).
function PipText.render(template: string, move: any, tags: any): string
	local out = template:gsub("{([%w_%.]+):?(%w*)}", function(path, fmt)
		local holder, field = move, path
		local n, rest = path:match("^fx(%d+)%.(.+)$")
		if n then
			holder, field = (move.effects or {})[tonumber(n)], rest
		end
		local v = if holder then PipText.value(holder, field, tags, move) else nil
		if type(v) ~= "number" then
			return "?"
		end
		return (FMT[if fmt == "" then "num" else fmt] or PipText.num)(v)
	end)
	return out
end

-- Effect phrases ---------------------------------------------------------------------------------------------------------------

local function dmgText(v: number?): string
	return PipText.pct(v or 0) .. " damage"
end

local KIND = { Grunt = "Grunts", Brute = "Brutes", Boss = "Bosses" }
local function kindsText(kinds: any): string
	local list = {}
	for _, k in { "Grunt", "Brute", "Boss" } do
		if kinds[k] then
			table.insert(list, KIND[k])
		end
	end
	return table.concat(list, " and ")
end

local WHO = {
	Self = "this die",
	Nei = "adjacent dice",
	Row = "the row",
	Col = "the column",
	All = "all dice",
	High = "the highest pip die",
	Mate = "teammate dice",
	Trig = "that die",
	Merged = "the merged die",
}

-- Each phrase: function(e, v, r) -> string. v(field) = the resolved number of `field`; r = the whole effect list context.
local E = {}

function E.Dmg(e, v)
	local x = dmgText(v("mul"))
	if e.perKey then
		x ..= (", +%s per %s"):format(PipText.pct(e.perMul or 0), e.perKey)
	end
	if e.over then
		return ("hit enemies behind for %s of the overkill"):format(PipText.pct(e.over))
	end
	local s = e.shape
	local n = if e.per == "pip" then nil else v("count")
	if s == "All" then
		return "hit every enemy for " .. x
	elseif s == "Zone" then
		return ("blast %s for %s"):format(PipText.studs(e.radius or 0), x)
	elseif s == "Chain" then
		return ("chain %s for %s"):format(PipText.count(n or 1, "enemy", "enemies"), x)
	elseif s == "Behind" then
		return ("hit %s behind for %s"):format(PipText.count(n or 1, "enemy", "enemies"), x)
	elseif s == "Linked" then
		return "hit linked enemies for " .. x
	elseif s == "Pick" then
		return "hit the chosen enemy for " .. x
	elseif s == "Crosser" then
		return "hit the crossing enemy for " .. x
	elseif s == "Target" then
		return "hit the target for " .. x
	end
	local who = ({ Front = "front", Strong = "toughest", Weak = "weakest", Rand = "random" })[s] or "front"
	if e.per == "pip" then
		return ("hit one %s enemy per pip for %s"):format(who, x)
	end
	return ("hit %s %s for %s"):format(
		if n and n > 1 then PipText.num(n) else "the",
		who .. (if n and n > 1 then " enemies" else " enemy"),
		x
	)
end

function E.Repeat(e, _v)
	return "repeat the hit for " .. dmgText(e.mul)
end

function E.Pierce(e, _v)
	return ("pierce %s for %s"):format(PipText.count(e.count or 1, "enemy", "enemies"), dmgText(e.mul))
end

function E.Charge(e, _v)
	local s = ("gain %s %s"):format(PipText.num(e.add or 0), e.key)
	if e.grant then
		s ..= (" (every %s earns %s)"):format(PipText.num(e.grant.every), e.grant.key)
	end
	return s
end

function E.Haste(e, v)
	local s = ("+%s attack speed for %s"):format(PipText.pct(v("add") or 0), PipText.secs(v("secs") or 0))
	if e.stacks then
		s ..= (", stacks %s times"):format(PipText.num(e.stacks))
	end
	if e.who and e.who ~= "Self" then
		s ..= " to " .. (WHO[e.who] or e.who)
	end
	return s
end

function E.Weak(_e, v)
	return ("enemies take +%s damage for %s"):format(PipText.pct(v("amount") or 0), PipText.secs(v("secs") or 0))
end

function E.Slow(_e, v)
	return ("slow %s for %s"):format(PipText.pct(v("amount") or 0), PipText.secs(v("secs") or 0))
end

function E.Stun(_e, v)
	return "stun " .. PipText.secs(v("secs") or 0)
end

local function dot(name)
	return function(e, v)
		local s = ("%s %s damage/s for %s"):format(name, PipText.pct(v("dps") or 0), PipText.secs(v("secs") or 0))
		if e.stacks then
			s ..= (" (up to %s stacks)"):format(PipText.num(e.stacks))
		end
		return s
	end
end
E.Bleed, E.Burn, E.Poison = dot("bleed"), dot("burn"), dot("poison")

function E.CritNext(_e, _v)
	return "the next shot is a guaranteed crit"
end

local function pctOf(of)
	return function(e, v)
		local s = ("%s of %s health"):format(PipText.pct(v("pct") or 0), of)
		if e.shape == "All" or e.shape == nil then
			s = "every enemy loses " .. s
		else
			s = "the target loses " .. s
		end
		return s .. (" (bosses %s)"):format(PipText.pct((v("pct") or 0) * (e.bossMul or 0.25)))
	end
end
E.PctCur, E.PctMax = pctOf("current"), pctOf("max")

function E.Gather(_e, v)
	return ("pull enemies %s toward each other"):format(PipText.pct(v("frac") or 0))
end

function E.Shadow(e, _v)
	return ("raise a shadow ally (up to %s) at %s damage"):format(PipText.num(e.cap or 1), PipText.pct(e.mul or 0))
end

function E.Arise(_e, v)
	return ("Arise for %s"):format(PipText.secs(v("secs") or 0))
end

function E.ShadowHit(_e, v)
	return ("a shadow hits the front for %s of the fallen's health"):format(PipText.pct(v("share") or 0))
end

function E.MP(e, v)
	local who = if e.mate then " to your teammate" else ""
	return ("pay %s a summon of MP%s"):format(PipText.num(v("cost") or 0), who)
end

function E.Boon(_e, v)
	return ("teammate dice +%s attack speed for %s"):format(PipText.pct(v("add") or 0), PipText.secs(v("secs") or 0))
end

function E.PipUp(e, _v)
	return ("%s teammate dice gain a pip"):format(PipText.num(e.n or 1))
end

function E.DLock(e, v)
	return ("lock %s enemy dice for %s"):format(PipText.num(e.n or 1), PipText.secs(v("secs") or 0))
end
function E.DPipDown(e, _v)
	return ("knock %s enemy dice down a pip"):format(PipText.num(e.n or 1))
end
function E.DGrunts(e, _v)
	return ("send %s Grunts at %s health"):format(PipText.num(e.n or 1), PipText.pct(e.hpMul or 1))
end
function E.DSilence(_e, v)
	return "silence the opponent " .. PipText.secs(v("secs") or 0)
end
function E.DDrain(_e, v)
	return ("drain %s a summon of opponent MP"):format(PipText.num(v("cost") or 0))
end
function E.DHaste(_e, v)
	return ("enemy lane runs +%s faster for %s"):format(PipText.pct(v("amount") or 0), PipText.secs(v("secs") or 0))
end
function E.DSwap(_e, _v)
	return "swap two enemy dice"
end

-- Phase 3 effects
function E.Freeze(e, v)
	local s = "freeze " .. PipText.secs(v("secs") or 0)
	if e.bossSlow then
		s ..= (", bosses slowed %s"):format(PipText.pct(v("bossSlow") or 0))
	end
	return s
end
function E.Root(_e, v)
	return "root " .. PipText.secs(v("secs") or 0) .. " (once per enemy)"
end
function E.Seal(_e, v)
	return "seal boss abilities for " .. PipText.secs(v("secs") or 0)
end
function E.Link(e, v)
	return ("link %s, sharing %s of damage for %s"):format(
		PipText.count(e.count or 2, "enemy", "enemies"),
		PipText.pct(v("share") or 0),
		PipText.secs(v("secs") or 0)
	)
end
function E.Curse(e, v)
	local parts = {}
	if e.amount then
		table.insert(parts, ("+%s damage taken per stack"):format(PipText.pct(v("amount") or 0)))
	end
	if e.stacks then
		table.insert(parts, ("max %s"):format(PipText.num(e.stacks)))
	end
	if e.store then
		table.insert(parts, ("echoes %s later"):format(PipText.pct(e.store)))
	end
	return "curse " .. PipText.secs(v("secs") or 0) .. ", " .. table.concat(parts, ", ")
end
function E.Exec(e, v)
	return ("execute enemies under %s health (bosses lose %s)"):format(
		PipText.pct(v("pct") or 0),
		PipText.pct(e.bossPct or 0)
	)
end
function E.Pull(_e, v)
	return ("pull back %s of the lane"):format(PipText.pct(v("frac") or 0))
end
function E.Zone(e, v)
	local parts = { ("%s radius"):format(PipText.studs(e.radius or 0)), PipText.secs(v("secs") or 0) }
	if e.dps then
		table.insert(parts, ("%s damage/s"):format(PipText.pct(v("dps") or 0)))
	end
	if e.slow then
		table.insert(parts, ("slow %s"):format(PipText.pct(v("slow") or 0)))
	end
	return "lay a ground zone: " .. table.concat(parts, ", ")
end
function E.Emp(e, v)
	return ("%s +%s damage for %s"):format(
		WHO[e.who or "Self"] or e.who,
		PipText.pct(v("add") or 0),
		PipText.secs(v("secs") or 0)
	)
end
function E.Recoil(_e, v)
	return ("all dice -%s attack speed for %s"):format(PipText.pct(v("amount") or 0), PipText.secs(v("secs") or 0))
end
function E.Free(e, _v)
	return ("the next %s free"):format(PipText.count(e.n or 1, "summon is", "summons are"))
end
function E.Life(e, _v)
	return ("restore %s (max %s per match)"):format(PipText.count(e.n or 1, "life", "lives"), PipText.num(e.cap or 1))
end
function E.Pip(e, _v)
	return ("%s gains +%s pip"):format(WHO[e.who or "Self"] or e.who, PipText.num(e.n or 1))
end
function E.Spawn(e, _v)
	if e.own then
		return ("%s of its own joins the board"):format(PipText.count(e.n or 1, "free copy", "free copies"))
	end
	return ("spawn %s free basic"):format(PipText.count(e.n or 1, "die", "dice"))
end
function E.Eat(e, _v)
	local s = ("eat a die of up to %s"):format(PipText.count(e.pip or 1, "pip"))
	return if e.key then ("%s, +%s %s"):format(s, PipText.num(e.add or 1), e.key) else s
end
function E.Remold(_e, _v)
	return "reshape a die to match another"
end
function E.Swap(_e, _v)
	return "swap two dice"
end
function E.Rotate(e, _v)
	return ("rotate a row by %s"):format(PipText.count(e.n or 1, "cell"))
end
function E.Morph(e, v)
	local t = if e.secs then (" for " .. PipText.secs(v("secs") or 0)) else ""
	return "copy the chosen die's type" .. t
end
function E.Wild(_e, _v)
	return "the summon is a wildcard that merges with any die"
end
function E.Reset(e, _v)
	return ("reset the timers of %s"):format(WHO[e.who or "All"] or e.who)
end
function E.Mimic(_e, _v)
	return "repeat the last move of an adjacent die"
end
E.Refund = E.MP
PipText.Effects = E -- a spec checks every effect the engine runs has a phrase here

-- Lines -----------------------------------------------------------------------------------------------------------------------

local EVENT_TEXT = {
	Wave = "Each wave start",
	Clear = "Each wave clear",
	Spawn = "When an enemy spawns",
	Leak = "When a life is lost",
	Summon = "On every summon",
	MergeA = "On every merge",
	PU = "On every Power Up",
	Merged = "When this die is merged into",
	Crit = "On crit",
}
local OF_TEXT = { Summon = "summons", MergeA = "merges", KillA = "kills", PU = "buys a Power Up", Cast = "casts" }

local function trigger(move, tags): string
	local on = move.on
	local function n(field)
		return PipText.value(move, field, tags, move) or 0
	end
	local s
	if on == "Hit" then
		s = if move.armed == "Wave"
			then "First hit each wave"
			elseif move.streak then ("%s hit in a row"):format(PipText.ord(move.streak))
			else "Every hit"
		if move.shot then
			s = ("Shot %s"):format(PipText.num(move.shot))
		end
	elseif on == "Nth" then
		s = ("Every %s hit"):format(PipText.ord(move.every))
	elseif on == "Atk" then
		s = ("Every %s attack"):format(PipText.ord(move.every))
	elseif on == "Kill" then
		s = if move.kinds then ("Killing %s"):format(kindsText(move.kinds)) else "On kill"
	elseif on == "KillA" then
		s = if (move.every or 1) > 1 then ("Every %s kill"):format(PipText.ord(move.every)) else "On any kill"
	elseif on == "Cd" then
		s = ("Every %s"):format(PipText.secs(n("every")))
	elseif on == "Lane" then
		s = ("At %s of the lane"):format(PipText.pct(move.at))
	elseif on == "Tap" then
		s = "Tap"
	elseif on == "Ally" or on == "Opp" then
		local who = if on == "Ally" then "teammate" else "opponent"
		s = ("When the %s %s"):format(who, OF_TEXT[move.of] or "acts")
		if (move.every or 1) > 1 then
			s = ("Every %s time the %s %s"):format(PipText.ord(move.every), who, OF_TEXT[move.of] or "acts")
		end
	else
		s = EVENT_TEXT[on] or on
		if move.kinds and on == "Spawn" then
			s = ("When %s spawn"):format(kindsText(move.kinds))
		end
		if (move.every or 1) > 1 and (on == "Summon" or on == "MergeA" or on == "PU" or on == "Spawn") then
			s = ("Every %s %s"):format(
				PipText.ord(move.every),
				({ Summon = "summon", MergeA = "merge", PU = "Power Up", Spawn = "spawn" })[on]
			)
		end
	end
	if move.chance then
		s ..= (" (%s chance)"):format(PipText.pct(move.chance))
	end
	if move.when then
		local w = move.when
		s ..= if w.Row
			then " while the row is full"
			elseif w.Col then " while the column is full"
			elseif w.Board then " while the board is full"
			elseif w.Types then (" with %s different dice"):format(PipText.num(w.Types))
			elseif w.Slowed then " on a slowed enemy"
			elseif w.Burning then " on a burning enemy"
			elseif w.Poisoned then " on a poisoned enemy"
			elseif w.Marked then (" on an enemy with %s+ marks"):format(PipText.num(w.Marked))
			elseif w.Weakened then " on an enemy taking extra damage"
			elseif w.Held then " on a held enemy"
			elseif w.With then (" (needs %s)"):format(Display.Dice[w.With].Name)
			else " while alone"
	end
	if move.window then
		s ..= (" while %s runs"):format(move.window)
	end
	if move.after then
		s ..= (" within %s of %s"):format(PipText.secs(move.after.within), move.after.id)
	end
	local extra = {}
	if move.cooldown then
		table.insert(extra, PipText.num(PipText.value(move, "cooldown", tags, move) or 0) .. "s cd")
	end
	if move.pick then
		table.insert(extra, "pick " .. ({ Enemy = "target", Cell = "die", Cells = "2 dice", Row = "row" })[move.pick])
	end
	return if #extra > 0 then s .. " (" .. table.concat(extra, ", ") .. ")" else s
end

local function passive(move, _tags): string
	local parts = {}
	local function add(field, noun)
		if move[field] and move[field] ~= 0 then
			table.insert(parts, ("%s%s %s"):format(if move[field] > 0 then "+" else "", PipText.pct(move[field]), noun))
		end
	end
	add("dmg", "damage")
	add("spd", "attack speed")
	for kind, x in move.vs or {} do
		table.insert(parts, ("+%s vs %s"):format(PipText.pct(x), KIND[kind] or kind))
	end
	if move.pu then
		table.insert(parts, ("Power Ups cost %s less"):format(PipText.pct(move.pu)))
	end
	if move.per then
		local each = { Same = "other copy of it", Empty = "empty cell", Types = "different die", Sewn = "sewn die" }
		return ("%s per %s, max %s"):format(table.concat(parts, ", "), each[move.per], PipText.num(move.max))
	end
	local who = if move.who and move.who ~= "Self" then (" for " .. (WHO[move.who] or move.who)) else ""
	local s = table.concat(parts, ", ") .. who
	if move.when then
		local w = move.when
		s ..= if w.Row
			then " (full row)"
			elseif w.Col then " (full column)"
			elseif w.Board then " (full board)"
			elseif w.Types then (" (%s different dice)"):format(PipText.num(w.Types))
			elseif w.With then (" (needs %s)"):format(Display.Dice[w.With].Name)
			else " (alone)"
	end
	return s
end

-- Effects of `move` shown in one tier: those with no evo field, or (evo = true) those of exactly that stage.
local function effectsText(move, tags, stage: number?): string
	local list = {}
	local function v(e)
		return function(field)
			return PipText.value(e, field, tags, move)
		end
	end
	for _, e in move.effects or {} do
		if e.evo == stage or (stage == nil and e.evo == nil) then
			local f = E[e.fx]
			table.insert(list, if f then f(e, v(e)) else e.fx)
		end
	end
	return table.concat(list, ", ")
end

-- One move's text: its template when it has one, else the trigger and effect phrases. `stage` = the evolution whose effects are shown.
function PipText.line(move: any, tags: any, stage: number?): string
	if move.txt and stage == nil then
		return PipText.render(move.txt, move, tags)
	end
	if move.on == "Passive" then
		return "Passive: " .. passive(move, tags)
	end
	local body = effectsText(move, tags, stage)
	local s = trigger(move, tags) .. ": " .. body
	return (s:gsub("^%l", string.upper))
end

local function words(s: string): number
	local n = 0
	for _ in string.gmatch(s, "%S+") do
		n += 1
	end
	return n
end
PipText.words = words

-- The capstone's scale of the earlier rows as text: "All earlier effects: +50% damage, +25% radius".
local SCALE_NOUN = {
	dmg = "damage",
	buff = "buffs",
	dur = "duration",
	count = "targets",
	radius = "radius",
	pct = "percent damage",
	share = "shared damage",
	frac = "pull",
}
function PipText.scale(scale: any): string
	local keys = {}
	for k in scale do
		table.insert(keys, k)
	end
	table.sort(keys)
	local parts = {}
	for _, k in keys do
		local x = scale[k]
		if k == "cd" then
			table.insert(parts, ("%s shorter cooldowns"):format(PipText.pct(1 - x)))
		else
			table.insert(
				parts,
				("%s%s %s"):format(if x >= 1 then "+" else "-", PipText.pct(math.abs(x - 1)), SCALE_NOUN[k] or k)
			)
		end
	end
	return "All earlier effects: " .. table.concat(parts, ", ")
end

-- What an evolution does to a Tap that is not there from the first pip: it opens a tier earlier (Movesets.TapPip).
local function unlock(move, stage: number): string?
	local from, to = math.max(1, move.pip - 2 * (stage - 1)), math.max(1, move.pip - 2 * stage)
	return if to < from then ("Tap opens at %s"):format(PipText.count(to, "pip")) else nil
end

local TIER_OF = { [3] = "pip3", [5] = "pip5", [7] = "pip7" }

-- Rows of a die entry: { pip3, pip5, pip7, evo1, evo2 } (missing = nil). A tier joins the lines of its moves (list order); pip7 starts
-- with the capstone scale. A move's evo-tagged effects go to the evo row as "<trigger>: <effects>".
function PipText.tiers(def: any, tags: any): { [string]: string }
	local lines = {}
	local function add(key: string, s: string)
		lines[key] = lines[key] or {}
		table.insert(lines[key], (string.gsub(s, "%.+$", ""))) -- the join below adds the period
	end
	if def.capstone and def.capstone.scale then
		add("pip7", PipText.scale(def.capstone.scale))
	end
	for stage = 1, if def.sprout then 2 else 0 do
		add("evo" .. stage, ("Grows every %s"):format(PipText.secs(def.sprout[stage + 1])))
	end
	for stage = 1, if def.sews then 2 else 0 do
		add("evo" .. stage, ("Keeps %d sewn dice"):format(def.sews[stage + 1]))
	end
	for _, move in def.moves do
		if move.evo then
			add("evo" .. move.evo, PipText.line(move, tags))
		else
			local key = TIER_OF[move.pip]
			if key then
				add(key, PipText.line(move, tags))
			end
			for stage = 1, if move.on == "Tap" then 2 else 0 do
				local s = unlock(move, stage)
				if s then
					add("evo" .. stage, s)
				end
			end
			for stage = 1, 2 do
				for _, e in move.effects or {} do
					if e.evo == stage then
						add("evo" .. stage, PipText.line(move, tags, stage))
						break
					end
				end
			end
		end
	end
	local out = {}
	for key, list in lines do
		out[key] = table.concat(list, ". ") .. "."
	end
	return out
end

return PipText
