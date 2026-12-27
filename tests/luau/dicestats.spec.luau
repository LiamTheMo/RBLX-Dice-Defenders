-- @release XR05
-- Die stats popup (docs/DICE_STATS_POPUP.md): the pure server stats rows (Rules/DiceStats), the client sections built from them
-- (DiceStatsLogic), and the removal of the in-match MP upgrade (no PowerUp remote, handler, bot move or HUD text).

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local DiceStats = require(Server.Rules.DiceStats)
local Dice = require(Server.Config.Dice)
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Net.Remotes)
local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.DiceStatsLogic)

local function newState(deck)
	return Match.New(1, Random.new(3), 0, deck or { "C01", "XR05", "C03", "C04", "C05" })
end

local function place(state, cell, typeId, pip)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip or 1
	return state.board[cell]
end

local function find(rows, key, stat)
	for _, r in rows do
		if r.Key == key and (stat == nil or r.Stat == stat) then
			return r
		end
	end
	return nil
end

test("base only: pips, total pips, hit, period and DPS from the shared formulas, no modifier rows", function()
	local state = newState()
	place(state, 5, "C01", 3)
	place(state, 6, "C01", 2)
	local s = DiceStats.Of(state, 1, "C01")
	expectEq(s.OnBoard, true, "on board")
	expectEq(s.Pip, 3, "highest copy")
	expectEq(s.Copies, 2, "copies")
	expectEq(s.TotalPips, 5, "total pips")
	expectEq(s.MaxPip, Board.MAX_PIP, "max pip")
	expectEq(
		s.Hit,
		Formulas.HitDamage("C01", "Grunt", 0, false, false, 0, nil, Formulas.PipDamage(state, 3)),
		"level-1 hit at 3 pips"
	)
	expectNear(s.Period, Formulas.Period("C01", 3, 0), 1e-9, "period")
	expectNear(s.Dps, s.Hit * (Dice.Types.C01.shots or 1) / s.Period, 1e-9, "dps")
	expectEq(#s.Mods, 0, "a level-1 die with no buffs has no rows")
	expectEq(#s.Status, 0, "no status")
end)

test("a die not on the board: base numbers incl. a pip-1 DPS", function()
	local s = DiceStats.Of(newState(), 1, "C03")
	expectEq(s.OnBoard, false, "off board")
	expectEq(s.Pip, 0, "no pip")
	expect(s.Dps > 0, "base dps")
	expectEq(DiceStats.Of(newState(), 1, "ZZZ"), nil, "unknown id")
end)

test(
	"buff: an adjacent Beacon aura shows as a speed row and shortens the period exactly like the attack loop",
	function()
		local state = newState()
		place(state, 8, "C01", 1)
		place(state, 7, "XR05", 1)
		local s = DiceStats.Of(state, 1, "C01")
		local aura = find(s.Mods, "Aura", "spd")
		expect(aura ~= nil and aura.Kind == "buff", "aura row")
		expectNear(aura.Value, Match.Auras(state)[8], 1e-12, "aura value")
		expectNear(s.Period, Formulas.Period("C01", 1, aura.Value), 1e-9, "period with aura")
		expectNear(s.SpdBonus, aura.Value, 1e-12, "total speed bonus")
	end
)

test("buff: a trait adds damage and the damage multiplier is the loop's classMul", function()
	local state = newState()
	place(state, 5, "C01", 1)
	state.traits.C01 = "Sharp1"
	local s = DiceStats.Of(state, 1, "C01")
	local row = find(s.Mods, "Trait", "dmg")
	expect(row ~= nil and row.Kind == "buff" and row.Value > 0, "trait damage row")
	expectNear(s.DmgMul, Match.ClassMul(state, "C01"), 1e-12, "total multiplier")
	expect(s.Hit > Formulas.HitDamage("C01", "Grunt"), "hits harder")
end)

test("debuffs: boss slow lowers speed, a lock and a silence are status flags with their end time", function()
	local state = newState()
	local die = place(state, 5, "C01", 2)
	local base = DiceStats.Of(state, 1, "C01")
	die.bSlow, die.bSlowUntil = 0.25, state.lastNow + 5
	local slowed = DiceStats.Of(state, 1, "C01")
	local slow = find(slowed.Mods, "BossSlow", "spd")
	expect(slow ~= nil and slow.Kind == "debuff" and slow.Value == -0.25, "slow row")
	expectEq(slow.Until, state.lastNow + 5, "ends at")
	expect(slowed.Period > base.Period and slowed.Dps < base.Dps, "slower, lower DPS")
	die.lockedUntil = state.lastNow + 3
	state.silencedUntil = state.lastNow + 4
	local s = DiceStats.Of(state, 1, "C01")
	expect(find(s.Status, "Locked") ~= nil and find(s.Status, "Silenced") ~= nil, "locked and silenced")
	expectEq(find(s.Status, "Silenced").Until, state.lastNow + 4, "silence ends at")
	die.bSlowUntil, die.lockedUntil, state.silencedUntil = 0, 0, 0 -- all expired
	local clear = DiceStats.Of(state, 1, "C01")
	expectEq(#clear.Mods + #clear.Status, 0, "expired modifiers vanish")
end)

test("View: one row per distinct deck die in deck order", function()
	local rows = DiceStats.View(newState({ "C03", "C01", "C03" }), 1)
	expectEq(#rows, 2, "duplicates once")
	expect(rows[1].Id == "C03" and rows[2].Id == "C01", "deck order")
end)

test("the card: figures, ability lines lit by pip, evolution, bond and mode, and only what is running now", function()
	local state = newState()
	local die = place(state, 8, "C01", 5)
	place(state, 7, "XR05", 1)
	die.bSlow, die.bSlowUntil = 0.2, state.lastNow + 8
	local stats = DiceStats.Of(state, 1, "C01")
	local model =
		Logic.build({ Id = "C01", Stats = stats, Move = { Id = "C01", Pip = 5, Evo = 0 }, Now = state.lastNow })
	expectEq(model.Figures[1].Value, Logic.num(stats.Hit), "damage")
	expectEq(model.Figures[2].Value, string.format("%.1f/s", 1 / stats.Period), "speed")
	expectEq(model.Figures[3].Value, "5/7", "pips")
	expectEq(#model.Mods, 1, "the aura is a lasting bonus: it is in the figures, not a chip")
	expect(
		model.Mods[1].Value == "-20%" and model.Mods[1].Icon == "spdDown" and model.Mods[1].Left == "8.0s",
		"boss slow with its countdown"
	)
	expectEq(Logic.tile(stats), tostring(stats.TotalPips), "tile shows the total pips")
	expectEq(Logic.tile(nil), "-", "no stats, no pips")

	local function lit(input)
		local out = {}
		for _, r in Logic.build(input).Rows do
			out[r.Key] = if r.On then "on" else r.Need or "off"
		end
		return out
	end
	local low = lit({ Id = "L09", Move = { Pip = 2, TapPip = 3, Evo = 0 }, OnBoard = {} })
	expect(low.hit == "on" and low.skill == "on" and low.merge == "on", "hit, skill and merge work from pip 1")
	expect(low.ult == "3 PIPS" and low.evo1 == "EVOLVE" and low.bond == "off", "what is missing is named")
	local high = lit({ Id = "L09", Move = { Pip = 3, TapPip = 3, Evo = 1 }, OnBoard = { L10 = true }, Duel = true })
	expect(high.ult == "on" and high.evo1 == "on" and high.bond == "on", "all unlocked")
	expectEq(high.merge, "NOT IN 1V1", "a Duel has no merge abilities")
end)

test("the in-match MP upgrade is gone: no PowerUp remote, no Match / Formulas / Balance API, no HUD send", function()
	expectEq(Remotes.Kinds.PowerUp, nil, "remote")
	expectEq(Match.TryPowerUp, nil, "TryPowerUp")
	expectEq(Formulas.PowerUpCost, nil, "PowerUpCost")
	for path, source in __sources do
		if
			string.find(path, "Hud$")
			or string.find(path, "NetClient$")
			or string.find(path, "MatchService$")
			or string.find(path, "RemoteGuard$")
		then
			expect(not string.find(source, '"PowerUp"', 1, true), path .. " still names the PowerUp remote")
		end
	end
end)
