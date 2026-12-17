-- In-match die stats popup, pure logic (docs/DICE_STATS_POPUP.md): turns one State.DiceStats row (Rules/DiceStats), the deck slot's
-- Moves row and the die's static data into display sections. No Roblox APIs apart from reading shared data: unit-tested headless.
--
-- build(input) -> { Id, Name, Rarity, Sections = { { Id, Title, Rows = { Row } } } }
--   Row = { Key, Icon, Label, Value, Kind = "base" | "buff" | "debuff" | "info", Text?, On?, Locked?, Left? }
--   Icon is a key of DiceStatsLogic.Icons (the view draws a small coloured chip with its glyph); Text is a wrapped description line;
--   On marks an ability tier the highest copy has unlocked; Left is a countdown string for a timed modifier.
-- To add a modifier row, add its Key to LABELS (the server row comes from Rules/DiceStats).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Display = require(ReplicatedStorage.Shared.Display)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local PipAbilities = require(ReplicatedStorage.Shared.PipAbilities)
local TraitDefs = require(ReplicatedStorage.Shared.TraitDefs)

local DiceStatsLogic = {}

-- Chip glyph and colour per icon key (small icons, no text labels needed to tell a row's stat apart).
DiceStatsLogic.Icons = table.freeze({
	pip = table.freeze({ Glyph = "P", Color = Color3.fromRGB(255, 226, 150) }),
	dmg = table.freeze({ Glyph = "D", Color = Color3.fromRGB(255, 120, 96) }),
	spd = table.freeze({ Glyph = "S", Color = Color3.fromRGB(96, 200, 255) }),
	crit = table.freeze({ Glyph = "C", Color = Color3.fromRGB(255, 200, 40) }),
	dps = table.freeze({ Glyph = "X", Color = Color3.fromRGB(255, 160, 60) }),
	trait = table.freeze({ Glyph = "T", Color = Color3.fromRGB(190, 140, 255) }),
	evo = table.freeze({ Glyph = "E", Color = Color3.fromRGB(250, 215, 130) }),
	gem = table.freeze({ Glyph = "G", Color = Color3.fromRGB(110, 230, 190) }),
	lock = table.freeze({ Glyph = "L", Color = Color3.fromRGB(255, 120, 120) }),
	info = table.freeze({ Glyph = "i", Color = Color3.fromRGB(180, 180, 200) }),
})

-- Server modifier Key -> label. A function gets (statsRow) so a label can carry a number (the die level).
local LABELS = {
	Level = function(s)
		return "Level " .. s.Level
	end,
	Trait = "Trait",
	Bank = "MP bank",
	Mastery = "Mastery",
	Passives = "Pip passives",
	Emp = "Empower",
	Aura = "Aura",
	Abilities = "Ability haste",
	Jackpot = "Jackpot",
	Decree = "Decree",
	Moves = "Move haste",
	BossSlow = "Boss slow",
	Crit = "Level crit damage",
	Locked = "Locked",
	Silenced = "Silenced",
	Marked = "Marked",
}
local STATUS_NOTE = {
	Locked = "Cannot attack",
	Silenced = "Abilities off",
	Marked = "Strike incoming",
}
local STAT_ICON = { dmg = "dmg", spd = "spd", crit = "crit" }

-- "+12%" / "-8%": whole percents, one decimal when it matters.
function DiceStatsLogic.pct(fraction: number): string
	local v = (if fraction >= 0 then 1 else -1) * math.floor(math.abs(fraction) * 1000 + 0.5) / 10
	return (if v >= 0 then "+" else "") .. NumberFormat.Compact(v) .. "%"
end

function DiceStatsLogic.num(n: number): string
	return NumberFormat.Compact(math.floor(n + 0.5))
end

-- "3.5s" (under 10 s) or "12s".
local function secs(left: number): string
	return if left < 10 then string.format("%.1fs", left) else string.format("%ds", math.ceil(left))
end

-- Countdown text of a timed row at sim time `now`; nil for an untimed one.
function DiceStatsLogic.left(untilAt: number?, now: number): string?
	if untilAt == nil then
		return nil
	end
	return secs(math.max(0, untilAt - now))
end

local function modValue(m): string
	if m.Stat == "crit" then
		return "+" .. DiceStatsLogic.num(m.Value) .. "%"
	end
	return DiceStatsLogic.pct(m.Value)
end

local function labelOf(key: string, stats: any, trait: any): string
	if key == "Trait" and trait then
		return trait.Name
	end
	local l = LABELS[key] or key
	return if type(l) == "function" then l(stats) else l
end

-- Sections for one deck die. input = { Id, Stats = State.DiceStats row, Move = State.Moves row?, Trait = trait id?, Now = sim time,
-- GemBonus = State.GemBonus? }. Missing pieces just drop their rows (an old snapshot, a die with no Moves row).
function DiceStatsLogic.build(input: any)
	local id, stats, move, now = input.Id, input.Stats, input.Move, input.Now or 0
	local info = Display.Dice[id]
	local trait = TraitDefs.ById[input.Trait or ""]
	local out = {
		Id = id,
		Name = if info then info.Name else id,
		Rarity = if info then info.Rarity else "Common",
		Sections = {},
	}
	if stats == nil then
		return out
	end
	local pip = if move then tonumber(move.Pip) or 0 else stats.Pip
	local evo = if move then tonumber(move.Evo) or 0 else 0

	local statRows = {
		{
			Key = "Pips",
			Icon = "pip",
			Label = "Pips",
			Value = if stats.OnBoard then `{pip}/{stats.MaxPip}` else "Not on board",
			Kind = "info",
		},
		{
			Key = "TotalPips",
			Icon = "pip",
			Label = "Total pips",
			Value = `{stats.TotalPips} ({stats.Copies}x)`,
			Kind = "info",
		},
	}
	if trait then
		table.insert(
			statRows,
			{ Key = "TraitName", Icon = "trait", Label = "Trait", Value = trait.Name, Kind = "info" }
		)
	end
	local rows = PipAbilities.rows(id)
	local maxEvo = 0
	for _, r in rows or {} do
		if string.sub(r.Key, 1, 3) == "evo" then
			maxEvo += 1
		end
	end
	if maxEvo > 0 then
		table.insert(
			statRows,
			{ Key = "Evo", Icon = "evo", Label = "Evolution", Value = `{evo}/{maxEvo}`, Kind = "info" }
		)
	end
	table.insert(out.Sections, { Id = "Stats", Title = "STATS", Rows = statRows })

	local abilityRows = {}
	for _, r in rows or {} do
		local stage = tonumber(string.match(r.Key, "^evo(%d)$"))
		local on = if stage then stage <= evo and pip >= 7 else stats.OnBoard and pip >= r.Pips
		table.insert(abilityRows, {
			Key = r.Key,
			Icon = if stage then "evo" else "pip",
			Label = if stage then r.Label else "Pip " .. r.Label,
			Text = if r.Locked then "Coming soon" else r.Text,
			On = on,
			Locked = r.Locked,
			Kind = "info",
		})
	end
	table.insert(out.Sections, { Id = "Abilities", Title = "ABILITIES", Rows = abilityRows })

	local buffs, debuffs = {}, {}
	for _, m in stats.Mods do
		local row = {
			Key = m.Key .. m.Stat,
			Icon = STAT_ICON[m.Stat],
			Label = labelOf(m.Key, stats, trait),
			Value = modValue(m),
			Kind = m.Kind,
			Left = DiceStatsLogic.left(m.Until, now),
		}
		table.insert(if m.Kind == "debuff" then debuffs else buffs, row)
	end
	for _, s in stats.Status do
		table.insert(debuffs, {
			Key = s.Key,
			Icon = if s.Key == "Locked" then "lock" else "info",
			Label = labelOf(s.Key, stats, trait),
			Value = STATUS_NOTE[s.Key] or "",
			Kind = "debuff",
			Left = DiceStatsLogic.left(s.Until, now),
		})
	end
	table.insert(out.Sections, { Id = "Buffs", Title = "BUFFS", Rows = buffs })
	table.insert(out.Sections, { Id = "Debuffs", Title = "DEBUFFS", Rows = debuffs })

	local hit = DiceStatsLogic.num(stats.Hit) .. (if stats.Shots > 1 then ` x{stats.Shots}` else "")
	table.insert(out.Sections, {
		Id = "Totals",
		Title = "TOTALS",
		Rows = {
			{
				Key = "DmgTotal",
				Icon = "dmg",
				Label = "Damage bonus",
				Value = DiceStatsLogic.pct(stats.DmgMul - 1),
				Kind = "base",
			},
			{
				Key = "SpdTotal",
				Icon = "spd",
				Label = "Attack speed bonus",
				Value = DiceStatsLogic.pct(stats.SpdBonus),
				Kind = "base",
			},
			{ Key = "Hit", Icon = "dmg", Label = "Damage per hit", Value = hit, Kind = "base" },
			{
				Key = "Rate",
				Icon = "spd",
				Label = "Attacks per second",
				Value = string.format("%.2f", 1 / stats.Period),
				Kind = "base",
			},
			{
				Key = "Crit",
				Icon = "crit",
				Label = "Crit",
				Value = `{NumberFormat.Compact(stats.CritChance)}% x{string.format("%.2f", stats.CritMul)}`,
				Kind = "base",
			},
			{ Key = "Dps", Icon = "dps", Label = "DPS", Value = DiceStatsLogic.num(stats.Dps), Kind = "base" },
		},
	})

	local gb = input.GemBonus
	if type(gb) == "table" and type(gb.Total) == "number" and gb.Total > 0 then
		local gems = { { Key = "GemTotal", Icon = "gem", Label = "Gem bonus", Value = `+{gb.Total}%`, Kind = "buff" } }
		for i, src in gb.Sources or {} do
			table.insert(
				gems,
				{ Key = "Gem" .. i, Icon = "gem", Label = src.Name, Value = `+{src.Pct}%`, Kind = "buff" }
			)
		end
		table.insert(out.Sections, { Id = "Run", Title = "RUN BONUSES", Rows = gems })
	end
	return out
end

-- The tile's pips tag: total pips across the board (the popup's "Total pips"), "-" when the die is not on the board.
function DiceStatsLogic.tile(stats: any): string
	if stats == nil or not stats.OnBoard then
		return "-"
	end
	return tostring(stats.TotalPips)
end

return DiceStatsLogic
