-- Live stats of one deck die type for the in-match stats popup (docs/DICE_STATS_POPUP.md). Pure and read-only: it reuses the same
-- Match / Moveset / Abilities / Formulas reads the attack loop uses and never mutates the match. The numbers are the die's
-- highest-pip copy on the seat's board (lowest cell on a tie); a type with no copy on the board gets its board-independent rows only.
--
-- Row = { Key, Stat = "dmg" | "spd" | "crit", Kind = "base" | "buff" | "debuff", Value, Until? }
--   dmg / spd  Value is a fraction (0.10 = +10%); crit Value is crit damage percentage points.
--   Until      sim time a timed modifier ends (client countdown via MatchClock); nil = lasts while its source does.
-- Status = { Key, Until? } flags that change how the die behaves (Locked, Silenced, Marked) rather than a number.
-- To add a modifier: push one more row in modsOf (same formula the attack loop uses), then a label in Hud/StatsPopupLogic.

local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Progression = require(script.Parent.Parent.Config.Progression)
local Abilities = require(script.Parent.Abilities)
local Board = require(script.Parent.Board)
local Formulas = require(script.Parent.Formulas)
local Match = require(script.Parent.Match)
local Moveset = require(script.Parent.Moveset)

local DiceStats = {}

local function row(rows, key: string, stat: string, kind: string, value: number, untilAt: number?)
	if value ~= 0 then
		table.insert(rows, { Key = key, Stat = stat, Kind = kind, Value = value, Until = untilAt })
	end
end

local function timed(die, field: string, now: number): (number, number?)
	local at = die[field .. "Until"]
	if at and now < at then
		return die[field], at
	end
	return 0, nil
end

-- The modifier rows (and status flags) for `die` standing on `cell` of `seat`.
local function modsOf(state, seat, die, cell: number?, now: number)
	local rows, status = {}, {}
	local typeId = die.type
	local trait = Match.Trait(seat, typeId)
	local mpDmg, mpSpd = Match.MpStats(seat, trait)
	row(rows, "Level", "dmg", "base", Progression.DamageMul(Dice.Types[typeId].rarity, seat.levels[typeId] or 1) - 1)
	row(rows, "Trait", "dmg", "buff", trait and trait.Dmg or 0)
	row(rows, "Bank", "dmg", "buff", mpDmg)
	row(rows, "Mastery", "dmg", "buff", seat.mastery[typeId] or 0)
	local bonusDmg, bonusSpd = 0, 0 -- Moveset.Bonus: passive rows of every die that reaches this one, placeholder pip tiers, Emp
	if cell then
		bonusDmg, bonusSpd = Moveset.Bonus(seat, die, now, cell)
	end
	local emp, empUntil = timed(die, "emp", now)
	row(rows, "Emp", "dmg", "buff", emp, empUntil)
	row(rows, "Passives", "dmg", if bonusDmg - emp >= 0 then "buff" else "debuff", bonusDmg - emp)
	row(rows, "Passives", "spd", if bonusSpd >= 0 then "buff" else "debuff", bonusSpd)
	if cell then
		row(rows, "Aura", "spd", "buff", Match.Auras(seat)[cell] or 0)
		row(rows, "Abilities", "spd", "buff", Abilities.Speed(die, now, seat, cell))
	end
	row(rows, "Trait", "spd", "buff", trait and trait.Spd or 0)
	row(rows, "Bank", "spd", "buff", mpSpd)
	local jack, jackUntil = timed(die, "tSpd", now)
	row(rows, "Jackpot", "spd", "buff", jack, jackUntil)
	local decree, decreeUntil = timed(die, "dSpd", now)
	row(rows, "Decree", "spd", "buff", decree, decreeUntil)
	row(rows, "Moves", "spd", "buff", Moveset.Speed(die, now))
	local slow, slowUntil = timed(die, "bSlow", now)
	row(rows, "BossSlow", "spd", "debuff", -slow, slowUntil)
	row(rows, "Crit", "crit", "buff", seat.critBonus or 0)
	if die.lockedBy or (die.lockedUntil and now < die.lockedUntil) then
		table.insert(status, { Key = "Locked", Until = if die.lockedBy then nil else die.lockedUntil })
	end
	if (seat.silencedUntil or 0) > now then
		table.insert(status, { Key = "Silenced", Until = seat.silencedUntil })
	end
	for _, m in state.marks or {} do
		if m.die == die then
			table.insert(status, { Key = "Marked", Until = m.at + (state.paused or 0) })
		end
	end
	return rows, status, bonusDmg
end

-- One die type's stats for seat `index`, or nil when the type is not a die.
function DiceStats.Of(state, index: number?, typeId: string)
	local cfgBase = Dice.Types[typeId]
	if cfgBase == nil then
		return nil
	end
	local seat = Match.Seat(state, index)
	local now = state.lastNow
	local best, bestCell, copies, total = nil, nil, 0, 0
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		if die and die.type == typeId then
			copies += 1
			total += die.pip
			if best == nil or die.pip > best.pip then
				best, bestCell = die, cell
			end
		end
	end
	local probe = best or { type = typeId, pip = 1 }
	local rows, status, bonusDmg = modsOf(state, seat, probe, bestCell, now)
	local dmgMul, spd = Match.ClassMul(seat, typeId) * (1 + bonusDmg) * Formulas.PipDamage(state, probe.pip), 0 -- the attack loop's hitMul
	for _, r in rows do
		if r.Stat == "spd" then
			spd += r.Value
		end
	end
	local cfg = Match.DieCfg(seat, typeId)
	local hit = Formulas.HitDamage(typeId, "Grunt", 0, false, false, 0, cfg, dmgMul)
	local shots = cfg.shots or 1
	local period = Formulas.Period(typeId, probe.pip, spd)
	local critChance = state.critChance or Balance.Crit.Chance
	local critMul = Balance.Crit.Damage + (seat.critBonus or 0) / 100
	return {
		Id = typeId,
		OnBoard = best ~= nil,
		Copies = copies,
		Pip = if best then best.pip else 0,
		MaxPip = Board.MAX_PIP,
		TotalPips = total,
		Hit = hit,
		Shots = shots,
		Period = period,
		Dps = hit * shots / period, -- a type off the board shows its pip-1 base
		DmgMul = dmgMul,
		SpdBonus = spd,
		CritChance = critChance,
		CritMul = critMul,
		Level = seat.levels[typeId] or 1,
		Mods = rows,
		Status = status,
	}
end

-- State snapshot rows: one per distinct deck die in deck order.
function DiceStats.View(state, index: number?): { any }
	local seat = Match.Seat(state, index)
	local out, seen = {}, {}
	for _, id in seat.deck do
		if not seen[id] then
			seen[id] = true
			table.insert(out, DiceStats.Of(state, index, id))
		end
	end
	return out
end

return DiceStats
