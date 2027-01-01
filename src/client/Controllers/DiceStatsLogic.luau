-- In-match die card, pure logic (docs/DICE_STATS_POPUP.md): turns one State.DiceStats row (Rules/DiceStats), the deck slot's Moves row
-- and the die's ability lines into what the card draws. No Roblox APIs apart from reading shared data: unit-tested headless.
--
-- build(input) -> { Id, Name, Rarity, Trait?, TraitId?, Figures = { { Key, Label, Value } }, Rows = ability rows, Mods = { { Key, Icon, Value?, Text, Kind, Left? } } }
--   Rows are PipAbilities rows plus On (does it work right now) and Need (what is missing when it does not).
--   Mods are only what is happening NOW: timed buffs and debuffs and status flags (Left = countdown). Lasting bonuses (level, trait,
--   mastery) are already inside the damage and speed figures.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Display = require(ReplicatedStorage.Shared.Display)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local PipAbilities = require(ReplicatedStorage.Shared.PipAbilities)
local TraitDefs = require(ReplicatedStorage.Shared.TraitDefs)

local DiceStatsLogic = {}

local STAT = { dmg = "damage", spd = "speed", crit = "crit damage" }
local STATUS = { Locked = "Cannot attack", Silenced = "Abilities off", Marked = "Strike incoming" }

-- "+12%" / "-8%": whole percents, one decimal when it matters.
function DiceStatsLogic.pct(fraction: number): string
	local v = (if fraction >= 0 then 1 else -1) * math.floor(math.abs(fraction) * 1000 + 0.5) / 10
	return (if v >= 0 then "+" else "") .. NumberFormat.Compact(v) .. "%"
end

function DiceStatsLogic.num(n: number): string
	return NumberFormat.Compact(math.floor(n + 0.5))
end

-- Countdown text of a timed row at sim time `now` ("3.5s" under 10 s, "12s" above); nil for an untimed one.
function DiceStatsLogic.left(untilAt: number?, now: number): string?
	if untilAt == nil then
		return nil
	end
	local left = math.max(0, untilAt - now)
	return if left < 10 then string.format("%.1fs", left) else string.format("%ds", math.ceil(left))
end

-- Does this ability line work right now, and if not, what is missing (a short badge)?
local function status(row, input, pip: number, evo: number): (boolean, string?)
	if row.Key == "ult" then
		local need = if input.Move then tonumber(input.Move.TapPip) or 3 else 3
		return pip >= need, `{need} PIPS`
	elseif row.Key == "bond" then
		return input.OnBoard ~= nil and input.OnBoard[row.With] == true, nil
	elseif row.Key == "merge" then
		return not input.Duel, "NOT IN 1V1"
	end
	local stage = tonumber(string.match(row.Key, "^evo(%d)$"))
	return stage == nil or stage <= evo, "EVOLVE"
end

-- input = { Id, Stats = State.DiceStats row, Move = State.Moves row?, Trait = trait id?, Now = sim time, OnBoard = { [id] = true }?,
-- Duel = bool? }. Without Stats (an old snapshot) the card still shows the die and its abilities.
function DiceStatsLogic.build(input: any)
	local id, stats, now = input.Id, input.Stats, input.Now or 0
	local info, trait = Display.Dice[id], TraitDefs.ById[input.Trait or ""]
	local pip = if input.Move then tonumber(input.Move.Pip) or 0 elseif stats then stats.Pip else 0
	local evo = if input.Move then tonumber(input.Move.Evo) or 0 else 0
	local out = {
		Id = id,
		Name = if info then info.Name else id,
		Rarity = if info then info.Rarity else "Common",
		Trait = if trait then trait.Name else nil,
		TraitId = if trait then trait.Id else nil,
		Figures = {},
		Rows = {},
		Mods = {},
	}
	for _, row in PipAbilities.rows(id) or {} do
		local r = table.clone(row)
		local on, need = status(row, input, pip, evo)
		r.On, r.Need = on, if on then nil else need
		table.insert(out.Rows, r)
	end
	if stats == nil then
		return out
	end
	out.Figures = {
		{
			Key = "Hit",
			Label = "DAMAGE",
			Value = DiceStatsLogic.num(stats.Hit) .. (if stats.Shots > 1 then ` x{stats.Shots}` else ""),
		},
		{ Key = "Rate", Label = "SPEED", Value = string.format("%.1f/s", 1 / stats.Period) },
		{ Key = "Pips", Label = "PIPS", Value = if stats.OnBoard then `{pip}/{stats.MaxPip}` else "-" },
	}
	for _, m in stats.Mods do
		if m.Until then
			table.insert(out.Mods, {
				Key = m.Key .. m.Stat,
				Icon = if m.Stat == "crit" then "crit" else m.Stat .. (if m.Value >= 0 then "Up" else "Down"), -- SharedSprites.Buff
				Value = DiceStatsLogic.pct(m.Value),
				Text = STAT[m.Stat],
				Kind = m.Kind,
				Left = DiceStatsLogic.left(m.Until, now),
			})
		end
	end
	for _, s in stats.Status do
		table.insert(out.Mods, {
			Key = s.Key,
			Icon = s.Key,
			Text = STATUS[s.Key] or s.Key,
			Kind = "debuff",
			Left = DiceStatsLogic.left(s.Until, now),
		})
	end
	return out
end

-- The tile's pips tag: total pips across the board, "-" when the die is not on the board.
function DiceStatsLogic.tile(stats: any): string
	if stats == nil or not stats.OnBoard then
		return "-"
	end
	return tostring(stats.TotalPips)
end

return DiceStatsLogic
