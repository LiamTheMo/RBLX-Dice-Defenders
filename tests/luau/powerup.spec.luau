-- @release XR05
-- Pip rate, aura adjacency/cap, Catalog fields, Astral Singularity.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local Catalog = require(Server.Rules.Catalog)
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)
require(game:GetService("ServerStorage").TestSupport.PilotKits).Use(require(Server.Config.Movesets)) -- the test kits, not the live ones

local function newState(deck)
	return Match.New(1, Random.new(3), 0, deck or Dice.Deck)
end

local function place(state, cell, typeId, pip)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip or 1
end

-- An Active wave that never spawns on its own, with one far-from-exit enemy of huge HP to hit.
local function arena(deck)
	local state = newState(deck)
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
	local enemy = { id = 1, kind = "Runner", hp = 1e6, maxHp = 1e6, speed = 0.01, spawnAt = 0, dist = 5 }
	table.insert(state.enemies, enemy)
	return state, enemy
end

test("PipRate is 1..7 and attack period is 1 / (rate x PipRate[pip])", function()
	for pip = 1, Board.MAX_PIP do
		expectEq(Balance.PipRate[pip], pip, "PipRate " .. pip)
	end
	expectEq(#Balance.PipRate, Board.MAX_PIP, "one entry per pip")
	for id, cfg in Dice.Types do
		for pip = 1, Board.MAX_PIP do
			expectNear(Formulas.Period(id, pip), 1 / (cfg.rate * pip), 1e-9, id .. " pip " .. pip)
		end
	end
	expectNear(Formulas.Period("C01", 1, 0.5), 1 / 1.5, 1e-9, "aura shortens the period")
end)

test("MaxAttacksPerTick covers the fastest die at 7 pips with a full aura over one MaxStep", function()
	local fastest = 0
	for _, cfg in Dice.Types do
		fastest = math.max(fastest, cfg.rate)
	end
	local needed = Balance.MaxStep * fastest * Board.MAX_PIP * (1 + Balance.AuraCap)
	expect(Balance.MaxAttacksPerTick >= math.ceil(needed), "cap " .. Balance.MaxAttacksPerTick .. " >= " .. needed)
end)

test("a pip-7 die fires 7x as often as a pip-1 die, and its hits carry the merge bonus (Balance.PipDamage)", function()
	local hits = {}
	for _, pip in { 1, 7 } do
		local state, enemy = arena()
		place(state, 5, "C01", pip)
		for i = 1, 100 do
			Match.Step(state, i * 0.1)
		end
		hits[pip] = (enemy.maxHp - enemy.hp) / (Formulas.HitDamage("C01", "Runner") * Balance.PipDamage[pip])
		expectNear(hits[pip], math.floor(hits[pip] + 0.5), 0.1, "whole hits, pip " .. pip)
	end
	expectNear(hits[7] / hits[1], 7, 0.7, "7 pips shoot about 7x as often")
	expect(hits[1] >= 9, "pip 1 fires about once a second for 10 s")
end)

test("Board.Neighbours: orthogonal only, no wrap across rows", function()
	local function sorted(list)
		table.sort(list)
		return table.concat(list, ",")
	end
	expectEq(sorted(Board.Neighbours(1)), "2,6", "corner")
	expectEq(sorted(Board.Neighbours(5)), "4,10", "right edge does not wrap to 6")
	expectEq(sorted(Board.Neighbours(6)), "1,7,11", "left edge does not wrap to 5")
	expectEq(sorted(Board.Neighbours(8)), "3,7,9,13", "centre")
	expectEq(sorted(Board.Neighbours(15)), "10,14", "far corner")
end)

test("aura: formula, adjacency, cap, recomputed (no accumulation)", function()
	expectNear(Formulas.Aura("XR05", 1), 0.06, 1e-9, "beacon base")
	expectNear(Formulas.Aura("XR05", 4), 0.06 + 0.01 * 3, 1e-9, "beacon pip 4")
	expectEq(Formulas.Aura("C01", 7), 0, "no aura, no bonus")

	local state = newState({ "XR05", "C01" })
	place(state, 8, "XR05", 1)
	local a = Match.Auras(state)
	expectNear(a[7], 0.06, 1e-9, "left neighbour")
	expectNear(a[9], 0.06, 1e-9, "right neighbour")
	expectNear(a[3], 0.06, 1e-9, "above")
	expectNear(a[13], 0.06, 1e-9, "below")
	expectEq(a[8], nil, "not the source itself")
	expectEq(a[2], nil, "diagonal gets nothing")
	expectEq(a[4], nil, "two away gets nothing")
	-- Many sources add, then the total caps at AuraCap.
	place(state, 6, "XR05", 7)
	place(state, 12, "XR05", 7)
	place(state, 2, "XR05", 7)
	local b = Match.Auras(state)
	for cell, v in b do
		expect(v <= Balance.AuraCap + 1e-12, "cap at cell " .. cell)
	end
	expectNear(b[7], Balance.AuraCap, 1e-12, "stacked sources hit the cap")
	local c = Match.Auras(state) -- nothing accumulates between calls
	for cell, v in b do
		expectNear(c[cell], v, 1e-15, "repeatable " .. cell)
	end
	expect(Formulas.Period("C01", 1, b[7]) < Formulas.Period("C01", 1, nil), "shorter period")
end)

test("aura follows the board: removing a source removes its bonus at once", function()
	local state = newState({ "XR05" })
	place(state, 1, "XR05", 1)
	place(state, 2, "XR05", 1)
	expectNear(Match.Auras(state)[1], 0.06, 1e-9, "neighbour gives its aura")
	state.board[2] = false
	expectEq(Match.Auras(state)[1], nil, "gone with the source")
end)

test(
	"Catalog dice rows: AttackSpeed (2 dp, 1 pip) for all, Aura (base %) for aura dice, and no PowerUp block",
	function()
		local c = Catalog.Build()
		local byId = {}
		for _, row in c.Dice do
			byId[row.Id] = row
			local t = Dice.Types[row.Id]
			expectEq(row.AttackSpeed, math.floor(1 / t.rate * 100 + 0.5) / 100, row.Id .. " AttackSpeed")
			if t.aura then
				expectEq(row.Aura, math.floor(Formulas.Aura(row.Id, 1) * 1000 + 0.5) / 10, row.Id .. " Aura")
			else
				expectEq(row.Aura, nil, row.Id .. " no Aura")
			end
		end
		expectEq(byId.XR05.Aura, 6, "Beacon 6%")
		expectEq(byId.C01.AttackSpeed, 1, "Pebble 1.00 s")
		expectEq(byId.C02.AttackSpeed, 0.57, "Needle 0.57 s")
		expectEq(c.PowerUp, nil, "the in-match Power Up is gone")
	end
)

test("no die deals a zero-damage hit to any enemy kind", function()
	for id in Dice.Types do
		for kind in Enemies.Kinds do
			expect(Formulas.HitDamage(id, kind) >= 1, id .. " vs " .. kind)
		end
	end
end)

test("Singularity applies only to the sole Astral on a board", function()
	local astral = { type = "M04", pip = 3 }
	expect(not Formulas.HasSingularity({ false, { type = "C01" } }), "zero Astral")
	expect(Formulas.HasSingularity({ false, astral, { type = "C01" } }), "one Astral at any pip count")
	expect(not Formulas.HasSingularity({ astral, false, { type = "M04" } }), "two Astrals disable it")
	expectEq(Formulas.HitDamage("M04", "Grunt"), Dice.Types.M04.base, "unbuffed")
	expectEq(Formulas.HitDamage("M04", "Grunt", nil, true, false), Dice.Types.M04.base * 10, "exactly ten times base")
	expectEq(
		Formulas.HitDamage("M04", "Grunt", nil, true, true),
		Dice.Types.M04.base * 20,
		"crit doubles the buffed hit"
	)
	expectEq(
		Formulas.HitDamage("C01", "Grunt", nil, true, true),
		315,
		"a crit doubles any die; only Astral gets the x5"
	)
end)

test("every die crits on 3 of 100 tickets; a lone Astral on 10", function()
	local ticket, draws = 10, 0
	local rng = {
		NextInteger = function(_, low, high)
			draws += 1
			expectEq(low, 1, "lower bound")
			expectEq(high, 100, "upper bound")
			return ticket
		end,
	}
	expect(Formulas.SingularityCrit("M04", true, rng), "ticket ten crits a lone Astral")
	ticket = 11
	expect(not Formulas.SingularityCrit("M04", true, rng), "ticket eleven misses")
	expect(not Formulas.SingularityCrit("M04", false, rng), "Astral off Singularity uses the account chance")
	ticket = 3
	expect(Formulas.SingularityCrit("C01", false, rng), "ticket three crits any die")
	expect(Formulas.SingularityCrit("M04", false, rng), "and an Astral that is not alone")
	ticket = 4
	expect(not Formulas.SingularityCrit("C01", true, rng), "ticket four misses")
	expectEq(draws, 6, "one draw per shot")
end)

test("the in-match Power Up is removed: no TryPowerUp, TierMul, PowerUpCost, Balance.PowerUp or state.tiers", function()
	expectEq(Match.TryPowerUp, nil, "TryPowerUp")
	expectEq(Formulas.TierMul, nil, "TierMul")
	expectEq(Formulas.PowerUpCost, nil, "PowerUpCost")
	expectEq(Balance.PowerUp, nil, "Balance.PowerUp")
	expectEq(newState().tiers, nil, "state.tiers")
end)

test("TiersView: deck order, one row per distinct die with its trait only", function()
	local v = Match.TiersView(newState({ "C03", "C01", "C03" }))
	expectEq(#v, 2, "duplicates listed once")
	expect(v[1].Id == "C03" and v[2].Id == "C01", "deck order")
	expect(v[1].Tier == nil and v[1].Cost == nil, "no tier or cost")
end)
