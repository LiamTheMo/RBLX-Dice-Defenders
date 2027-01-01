-- World 1 movesets R03 Mini Borru, E02 Arkitex, E03 Berukka, L01 Borru, L02 Kargolan, M01 Komysh, S03 Monarch Jino
-- (docs/DICE_MOVESETS_W1_NEW.md): every entry validates, shows its rows in the word limits, each ability fires at its pip on a small
-- deterministic Match.Step scenario with the documented numbers, the engine additions (Weak bossMul, `when` Weakened / Held, the
-- `crosser` recipient and the `weakened` filter) behave, a boss only gets the reduced effect, and edge cases (empty lane, boss only,
-- a full board) do not crash.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local More = require(Server.Rules.MovesetFx)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local Formulas = require(Server.Rules.Formulas)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)
local Layout = require(Shared.Layout)

local IDS = { "R03", "E02", "E03", "L01", "L02", "M01", "S03" }
local DT = 0.1
local STILL = 0.001
local HUGE = 1e12

local function newState(coop: boolean?)
	local state = Match.New(1, Random.new(11), 0, Dice.Deck, if coop then Dice.Deck else nil)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, quiet, index)
	local seat = Match.Seat(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
	if quiet then
		seat.board[cell].cd = math.huge -- the die's own shots stay quiet
	end
	return seat.board[cell]
end

local function addEnemy(state, kind, hp, dist, seat)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = seat or 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

-- A dead enemy that is NOT in the lane list (so the match loop never sees it): the trigger of a hand-fired KillA / Leak.
local function corpse(state, kind: string, dist: number)
	local enemy = { id = state.nextEnemyId, kind = kind, hp = 0, maxHp = 1, speed = STILL, dist = dist, seat = 1 }
	state.nextEnemyId += 1
	return enemy
end

local function runFor(state, seconds: number)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

-- Steps until `die.hits` reaches n (at most 40 s), so an Nth / Atk move has just fired when it returns.
local function untilHits(state, die, n: number)
	local t, guard = state.lastNow, 0
	while (die.hits or 0) < n and guard < 400 do
		t += DT
		guard += 1
		Match.Step(state, t)
	end
end

local function fired(state, id: string): { [string]: number }
	local out = {}
	for _, rec in state.out.F do
		if rec.Mv and rec.Type == id then
			local name = rec.Mv:sub(#id + 2)
			out[name] = (out[name] or 0) + 1
		end
	end
	return out
end

local function lastRecord(state, mv: string)
	local found
	for _, rec in state.out.F do
		if rec.Mv == mv then
			found = rec
		end
	end
	return found
end

local function lost(enemy): number
	return enemy.maxHp - enemy.hp
end

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

local function boardCount(state, index: number?): number
	local n = 0
	for cell = 1, Balance.BoardCells do
		if Match.Seat(state, index or 1).board[cell] then
			n += 1
		end
	end
	return n
end

-- One die alone (own shots on unless `quiet`), at a pip and evolution; the caller adds the enemies.
local function solo(id: string, pip: number, evo: number?, quiet: boolean?)
	local state = newState()
	Match.SetEvo(state, 1, { [id] = evo or 0 })
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, id, pip, quiet)
	if not quiet then
		die.cd = 0
	end
	return state, die
end

local function laneLen(): number
	return Layout.PathLength
end

-- Data and text ---------------------------------------------------------------------------------------------------------------------

test(
	"the seven entries validate (and so does every other entry), with rows at pip 3, 5 and 7 and one Tap at most",
	function()
		expectEq(#Moveset.Validate(), 0, table.concat(Moveset.Validate(), "; "))
		for _, id in IDS do
			local def = Data.Dice[id]
			expect(def ~= nil, id .. " has an entry")
			local pips, taps = {}, 0
			for _, move in def.moves do
				pips[move.pip] = true
				taps += if move.on == "Tap" then 1 else 0
			end
			expect(pips[3] and pips[5] and pips[7], id .. " has rows at pip 3, 5 and 7")
			expect(def.capstone ~= nil and def.capstone.scale ~= nil, id .. " has a capstone scale")
			expect(taps <= 1, id .. " has at most one Tap")
		end
	end
)

test(
	"pip rows are generated from the data: numbers, word limits, original wording (shards, no franchise words)",
	function()
		local EVO = { L01 = 1, L02 = 1, M01 = 2, S03 = 2 }
		local BANNED = { "arise", "tablet", "monarch", "domain", "shadow monarch", "igris", "beru" }
		for _, id in IDS do
			local e = PipAbilities.Dice[id]
			expect(e.legacy == nil, id .. " is not a legacy row")
			expectEq(e.base, Dice.Types[id].description, id .. " base is the Dice description")
			local keys = { "pip3", "pip5", "pip7" }
			for stage = 1, EVO[id] or 0 do
				table.insert(keys, "evo" .. stage)
			end
			for _, key in keys do
				expectEq(e.Source[key], "data", id .. "." .. key .. " is generated from the data")
				expect(digits(e[key]) and PipText.words(e[key]) <= 30, id .. "." .. key .. ": " .. e[key])
				for _, word in BANNED do
					expect(not string.find(string.lower(e[key]), word, 1, true), id .. "." .. key .. " says " .. word)
				end
			end
			expectEq(e.evo1 ~= nil, EVO[id] ~= nil and EVO[id] >= 1, id .. " evo1 row")
			expectEq(e.evo2 ~= nil, EVO[id] == 2, id .. " evo2 row")
			expect(e.pip7:find("^All earlier effects") ~= nil, id .. " pip7 opens with the capstone scale")
			for _, move in Data.Dice[id].moves do
				local line = PipText.line(move, Data.Tags)
				expect(PipText.words(line) <= 14, id .. "." .. move.id .. " is over 14 words: " .. line)
				expect(not line:find("?", 1, true), id .. "." .. move.id .. " has an unfilled placeholder: " .. line)
				expect(move.on == "Passive" or digits(line), id .. "." .. move.id .. " shows a number: " .. line)
			end
			for _, word in BANNED do
				expect(not string.find(string.lower(e.base), word, 1, true), id .. " base says " .. word)
			end
		end
	end
)

test("the pre-existing entries are all still there and none of the seven shadows them", function()
	local OLD = {
		"C01",
		"C02",
		"C03",
		"C04",
		"C05",
		"C06",
		"C07",
		"C14",
		"C15",
		"R01",
		"R02",
		"R04",
		"R05",
		"R06",
		"E01",
		"E04",
		"E07",
		"E11",
		"L04",
		"L07",
		"M04",
	}
	for _, id in OLD do
		expect(Data.Dice[id] ~= nil, id .. " keeps its entry")
	end
	for _, id in IDS do
		expect(table.find(OLD, id) == nil, id .. " is new")
	end
end)

-- Engine additions -----------------------------------------------------------------------------------------------------------------

test("Cond: Weakened needs a running Weak, Held needs a frozen / stunned / held enemy, Slowed is unchanged", function()
	local seat = { board = {} }
	local function cond(when, target, now)
		return More.Cond(seat, 1, when, target, now)
	end
	expect(cond({ Weakened = true }, { weak = { mul = 1.15, at = 10 } }, 5), "a Weak that runs")
	expect(not cond({ Weakened = true }, { weak = { mul = 1.15, at = 10 } }, 11), "a Weak that ended")
	expect(not cond({ Weakened = true }, {}, 5) and not cond({ Weakened = true }, nil, 5), "no Weak, no target")
	expect(cond({ Held = true }, { frozen = true }) and cond({ Held = true }, { stunned = true }), "frozen, stunned")
	expect(cond({ Held = true }, { held = true }), "held")
	expect(not cond({ Held = true }, {}) and not cond({ Held = true }, nil), "not held, no target")
	expect(cond({ Slowed = true }, { slowMul = 0.8 }) and not cond({ Slowed = true }, {}), "Slowed as before")
	expect(not cond({ Slowed = true, Held = true }, { slowMul = 0.8 }), "every condition must hold")
end)

test(
	"Weak bossMul: a boss takes the reduced amount, no bossMul keeps the full amount, the strongest still wins",
	function()
		local state, die = solo("M01", 1)
		local boss = addEnemy(state, "Boss", HUGE, 70)
		local grunt = addEnemy(state, "Grunt", HUGE, 60)
		runFor(state, 0.2) -- one breath: the boss is the front enemy and the grunt is behind it
		expect(math.abs(boss.weak.mul - 1.075) < 1e-9, "boss Dread +7.5%: " .. tostring(boss.weak and boss.weak.mul))
		expect(math.abs(grunt.weak.mul - 1.15) < 1e-9, "grunt Dread +15%")
		expect(die.hits >= 1, "the die shot")
		-- the same effect without bossMul (E03 holdline) gives the boss the whole amount
		local s2 = solo("E03", 5, 0, true)
		local b2 = addEnemy(s2, "Boss", HUGE, 70)
		Match.Fire(s2, "Spawn", 1, { enemy = b2 })
		expect(math.abs(b2.weak.mul - 1.15) < 1e-9, "no bossMul: the full +15% on a boss")
	end
)

test(
	"the crosser recipient reaches a Lane move's enemy; the weakened filter keeps only enemies under a Weak",
	function()
		local state = solo("E02", 3, 0, true)
		local runner = addEnemy(state, "Grunt", HUGE, laneLen() * 0.81)
		runFor(state, 0.2)
		expect(runner.frozen == true, "Threshold freezes the enemy that crossed 80% of the lane")
		expectEq(fired(state, "E02").threshold, 1, "once")
		-- weakened filter (M01 terror): only Dread enemies are slowed
		local s2, _ = solo("M01", 5)
		local front = addEnemy(s2, "Grunt", HUGE, 90)
		local behind = addEnemy(s2, "Grunt", HUGE, 80)
		addEnemy(s2, "Grunt", HUGE, 70)
		local far = addEnemy(s2, "Grunt", HUGE, 30)
		runFor(s2, 0.2)
		expect(front.slowMul ~= nil and math.abs(front.slowMul - 0.85) < 1e-9, "the front enemy is slowed 15%")
		expect(behind.slowMul ~= nil, "an enemy behind with Dread is slowed")
		expect(
			far.slowMul == nil and far.weak == nil,
			"an enemy beyond the 3 the breath reaches has no Dread and no slow"
		)
	end
)

-- R03 Mini Borru -------------------------------------------------------------------------------------------------------------------------

test("R03: core second ant, brood on a kill, gnaw every 5th hit, frenzy on a summon, colony every 10s", function()
	-- core: every 3rd attack a second ant hits another enemy for 60%
	local s0, d0 = solo("R03", 1)
	addEnemy(s0, "Grunt", HUGE, 90)
	local other = addEnemy(s0, "Grunt", HUGE, 60)
	untilHits(s0, d0, 3)
	expect(
		lost(other) > 0 and lost(other) < Dice.Types.R03.base,
		"the second ant bit the enemy behind for part of a hit"
	)
	-- brood: a kill sends 2 ants at 70%
	local s1, d1 = solo("R03", 3)
	addEnemy(s1, "Grunt", 1, 90)
	for i = 1, 3 do
		addEnemy(s1, "Grunt", HUGE, 60 - i * 10)
	end
	runFor(s1, 0.3)
	expectEq(fired(s1, "R03").brood, 1, "brood fired on the kill")
	expectEq(#lastRecord(s1, "R03.brood").Ids, 2, "two ants")
	expect(d1.pip == 3, "still pip 3")
	-- gnaw: every 5th hit bites the 2 behind for 90%
	local s2, d2 = solo("R03", 3)
	local front = addEnemy(s2, "Grunt", HUGE, 90)
	addEnemy(s2, "Grunt", HUGE, 80)
	addEnemy(s2, "Grunt", HUGE, 70)
	untilHits(s2, d2, 5)
	expectEq(fired(s2, "R03").gnaw, 1, "gnaw fired once on the 5th hit")
	expectEq(#lastRecord(s2, "R03.gnaw").Ids, 2, "it bit 2 enemies")
	expect(lost(front) > 0, "the front enemy took the shots")
	-- frenzy: +25% attack speed on a summon
	local s3, d3 = solo("R03", 5, 0, true)
	expectEq(Moveset.Speed(d3, s3.lastNow), 0, "no haste yet")
	Match.Fire(s3, "Summon", 1, { cell = 5 })
	expect(math.abs(Moveset.Speed(d3, s3.lastNow) - 0.25) < 1e-9, "frenzy: +25%")
	expect(Moveset.Speed(d3, s3.lastNow + 5) == 0, "it ends after 4s")
	local _, spd = Moveset.Bonus(Match.Seat(s3, 1), d3)
	expectEq(spd, 0, "chitin counts other Mini Beruhs only")
	place(s3, 9, "R03", 1, true)
	local _, spd2 = Moveset.Bonus(Match.Seat(s3, 1), d3)
	expect(math.abs(spd2 - 0.06) < 1e-9, "chitin: +6% attack speed per other Mini Borru")
	-- colony: 8 ants every 10s, and the capstone scales the pip 3 rows (+50% targets)
	local s4, d4 = solo("R03", 7, 0, true)
	for i = 1, 4 do
		addEnemy(s4, "Grunt", HUGE, 20 + i * 10)
	end
	runFor(s4, 10.2)
	expectEq(fired(s4, "R03").colony, 1, "colony at 10s")
	expectEq(#lastRecord(s4, "R03.colony").Ids, 8, "8 ants")
	addEnemy(s4, "Grunt", 1, 110)
	d4.cd = 0
	runFor(s4, 0.3)
	expectEq(#lastRecord(s4, "R03.brood").Ids, 3, "pip 7: brood bites 3 (2 x 1.5)")
end)

-- E02 Arkitex -------------------------------------------------------------------------------------------------------------------------

test(
	"E02: armored bonus, kneel, boss slowed not frozen, threshold cooldown, tribute (held kills only), reckoning",
	function()
		local base = Dice.Types.E02.base
		local s0 = solo("E02", 1)
		local brute = addEnemy(s0, "Brute", HUGE, 60)
		runFor(s0, 0.2)
		expectEq(lost(brute), math.floor(base * 1.25), "+25% against armored")
		local g0 = solo("E02", 1)
		local grunt = addEnemy(g0, "Grunt", HUGE, 60)
		runFor(g0, 0.2)
		expectEq(lost(grunt), base, "plain base against a Grunt")

		-- kneel every 6s: 150%, freeze 1.5s, +25% damage taken
		local s1 = solo("E02", 3, 0, true)
		local front = addEnemy(s1, "Grunt", HUGE, 90)
		local back = addEnemy(s1, "Grunt", HUGE, 50)
		runFor(s1, 6.2)
		expectEq(fired(s1, "E02").kneel, 1, "kneel at 6s")
		expect(front.frozen == true and back.frozen == nil, "the front enemy kneels")
		expectEq(lost(front), math.floor(base * 1.5), "150%")
		expect(math.abs(front.weak.mul - 1.25) < 1e-9, "+25% damage taken")

		-- a boss is slowed, never frozen
		local s2 = solo("E02", 3, 0, true)
		local boss = addEnemy(s2, "Boss", HUGE, 90)
		runFor(s2, 6.2)
		expect(not boss.frozen and boss.slowMul ~= nil and boss.slowMul < 1, "the boss is slowed instead of frozen")

		-- threshold: 8s cooldown between two crossers
		local s3 = solo("E02", 3, 0, true)
		local a = addEnemy(s3, "Grunt", HUGE, laneLen() * 0.85)
		local b = addEnemy(s3, "Grunt", HUGE, laneLen() * 0.82)
		runFor(s3, 0.5)
		expect(a.frozen == true and not b.frozen, "the first crosser is frozen, the second waits for the cooldown")
		runFor(s3, 8.0)
		expect(
			b.frozen == true or b.frozenUntil ~= nil or fired(s3, "E02").threshold == 2,
			"the second crosser is frozen after 8s"
		)

		-- tribute: a kill of a frozen enemy pays 0.1 summon of MP, a plain kill pays nothing, 1s cooldown
		local s4 = solo("E02", 5, 0, true)
		local seat = Match.Seat(s4, 1)
		local before = seat.mp
		local plain = corpse(s4, "Grunt", 50)
		Match.Fire(s4, "KillA", 1, { enemy = plain })
		expectEq(seat.mp, before, "an unfrozen kill pays nothing")
		local held = corpse(s4, "Grunt", 50)
		held.frozen = true
		Match.Fire(s4, "KillA", 1, { enemy = held })
		local paid = seat.mp - before
		expect(math.abs(paid - 0.1 * Formulas.SummonCost(seat.summons)) < 1e-6, "tribute pays 0.1 summon: " .. paid)
		local held2 = corpse(s4, "Grunt", 50)
		held2.stunned = true
		Match.Fire(s4, "KillA", 1, { enemy = held2 })
		expect(math.abs(seat.mp - before - paid) < 1e-9, "the 1s cooldown blocks a second payment")
		runFor(s4, 1.2)
		Match.Fire(s4, "KillA", 1, { enemy = held2 })
		expect(seat.mp - before > paid + 1e-9, "paid again after the cooldown (stunned counts as held)")

		-- reckoning: every 5th kill roots every non-boss and weakens all; 15s cooldown
		local s5 = solo("E02", 7, 0, true)
		local g1 = addEnemy(s5, "Grunt", HUGE, 60)
		local bo = addEnemy(s5, "Boss", HUGE, 70)
		for _ = 1, 4 do
			Match.Fire(s5, "KillA", 1, { enemy = corpse(s5, "Grunt", 10) })
		end
		expect(g1.rooted == nil, "four kills are not enough")
		Match.Fire(s5, "KillA", 1, { enemy = corpse(s5, "Grunt", 10) })
		expect(g1.rooted == true and g1.frozen == true, "the 5th kill roots the lane")
		expect(not bo.frozen and bo.rooted == nil, "a boss is never rooted")
		expect(math.abs(g1.weak.mul - 1.2) < 1e-9 and math.abs(bo.weak.mul - 1.2) < 1e-9, "+20% damage taken on all")
		expectEq(fired(s5, "E02").reckoning, 1, "once")
	end
)

-- E03 Berukka -----------------------------------------------------------------------------------------------------------------------

test("E03: core slow, spikes, rime, coldsnap, holdline (boss seal), ricochet, deepwinter", function()
	local base = Dice.Types.E03.base
	local s0, d0 = solo("E03", 1)
	local e0 = addEnemy(s0, "Grunt", HUGE, 60)
	untilHits(s0, d0, 1)
	expect(e0.slowMul ~= nil and math.abs(e0.slowMul - 0.8) < 1e-9, "the arrow slows 20%")

	local s1, d1 = solo("E03", 3)
	addEnemy(s1, "Grunt", HUGE, 60)
	untilHits(s1, d1, 4)
	expectEq(fired(s1, "E03").spikes, 1, "spikes on the 4th hit")
	expect(s1.zones ~= nil and #s1.zones == 1, "one ground zone")

	local s2, d2 = solo("E03", 3)
	s2.critChance = 100
	local g2 = addEnemy(s2, "Grunt", HUGE, 60)
	local b2 = addEnemy(s2, "Boss", HUGE, 30)
	untilHits(s2, d2, 1)
	expect(g2.frozen == true, "a crit freezes a Grunt")
	local s2b, d2b = solo("E03", 3)
	s2b.critChance = 100
	local boss = addEnemy(s2b, "Boss", HUGE, 60)
	untilHits(s2b, d2b, 1)
	expect(not boss.frozen and boss.slowMul ~= nil and boss.slowMul <= 0.75 + 1e-9, "a boss is slowed 25%, not frozen")
	expect(b2.frozen == nil, "the enemy behind is untouched")

	-- coldsnap: a hit on a slowed enemy adds 60% (the arrow's own slow is applied first)
	local s3, d3 = solo("E03", 5)
	local e3 = addEnemy(s3, "Grunt", HUGE, 60)
	untilHits(s3, d3, 1)
	expectEq(fired(s3, "E03").coldsnap, 1, "coldsnap")
	local first = lost(e3)
	expect(first >= base * 1.6 - 2 and first <= base * 1.6 + 2, "hit plus 60%: " .. first)

	-- holdline: a boss spawn is sealed and takes +15% (no bossMul: the whole amount)
	local s4 = solo("E03", 5, 0, true)
	local sealed = addEnemy(s4, "Boss", HUGE, 10)
	sealed.ability = { phase = "idle", castAt = 0 }
	Match.Fire(s4, "Spawn", 1, { enemy = sealed })
	expect(sealed.ability.castAt >= 5 - 1e-9, "its next ability waits 5s")
	local plain = addEnemy(s4, "Grunt", HUGE, 10)
	Match.Fire(s4, "Spawn", 1, { enemy = plain })
	expect(plain.weak == nil, "only a boss spawn triggers it")

	-- ricochet (pip 7): every 6th hit chains 4 enemies and slows them
	local s5, d5 = solo("E03", 7)
	for i = 1, 6 do
		addEnemy(s5, "Grunt", HUGE, 100 - i * 10)
	end
	untilHits(s5, d5, 6)
	expectEq(fired(s5, "E03").ricochet, 1, "ricochet on the 6th hit")
	expectEq(#lastRecord(s5, "E03.ricochet").Ids, 4, "chains 4 enemies")

	-- deepwinter (Tap): freeze all, hit all 150%, +20% damage taken; a boss is slowed 40%
	local s6 = solo("E03", 7, 0, true)
	local grunts = {}
	for i = 1, 3 do
		table.insert(grunts, addEnemy(s6, "Grunt", HUGE, 30 + i * 10))
	end
	local bo = addEnemy(s6, "Boss", HUGE, 90)
	expect(Match.TryCast(s6, "E03", 1), "deepwinter casts")
	for _, g in grunts do
		expect(g.frozen == true and math.abs(g.weak.mul - 1.2) < 1e-9, "a Grunt is frozen and weakened")
		expectEq(lost(g), math.floor(base * 1.5), "150%")
	end
	expect(not bo.frozen and bo.slowMul ~= nil and math.abs(bo.slowMul - 0.6) < 1e-9, "the boss is slowed 40%")
	local empty = solo("E03", 7, 0, true)
	local ok, code = Match.TryCast(empty, "E03", 1)
	expect(not ok and code == "NoTarget", "an empty lane: NoTarget")
end)

-- L01 Borru ------------------------------------------------------------------------------------------------------------------------

test("L01: strongest target, dive and stun (not bosses), devour, molt, free dice, feast, wing slash, apex", function()
	local base = Dice.Types.L01.base
	-- aims at the strongest enemy
	local s0, d0 = solo("L01", 1)
	local weak = addEnemy(s0, "Grunt", 5000 * 1000, 90)
	local strong = addEnemy(s0, "Grunt", 9000 * 1000, 60)
	untilHits(s0, d0, 1)
	expect(lost(strong) > 0 and lost(weak) == 0, "the strongest enemy is the target")

	-- dive: every 5th attack +200% and a 1s stun; a boss is not stunned
	local s1, d1 = solo("L01", 1)
	local g1 = addEnemy(s1, "Grunt", HUGE, 60)
	untilHits(s1, d1, 4)
	local four = lost(g1)
	expect(not g1.stunned, "no stun before the 5th attack")
	untilHits(s1, d1, 5)
	expect(g1.stunned == true, "the 5th attack stuns")
	expect(lost(g1) - four >= base * 3 - 2, "that attack deals 100% + 200%: " .. (lost(g1) - four))
	expectEq(fired(s1, "L01").dive, 1, "dive")
	local s1b, d1b = solo("L01", 1)
	local boss = addEnemy(s1b, "Boss", HUGE, 60)
	untilHits(s1b, d1b, 5)
	expect(not boss.stunned and fired(s1b, "L01").dive == 1, "a boss takes the dive but is not stunned")

	-- devour: +1 per kill, a Brute kill +2; capped at 10
	local s2, d2 = solo("L01", 3)
	addEnemy(s2, "Brute", 1, 60)
	runFor(s2, 0.3)
	local meter = Match.Seat(s2, 1).meters.L01
	expectEq(meter.devour, 2, "a Brute kill is worth 2")
	addEnemy(s2, "Grunt", 1, 60)
	d2.cd = 0
	runFor(s2, 1.3)
	expectEq(Match.Seat(s2, 1).meters.L01.devour, 3, "a Grunt kill is worth 1")
	Match.Seat(s2, 1).meters.L01.devour = 10
	addEnemy(s2, "Grunt", 1, 60)
	d2.cd = 0
	runFor(s2, 1.3)
	expectEq(Match.Seat(s2, 1).meters.L01.devour, 10, "capped at 10")

	-- molt: a life back on a leak (30s cooldown), at most 2 per match, from pip 7
	local s3low = solo("L01", 5, 0, true)
	s3low.lives = 1
	Match.Fire(s3low, "Leak", 1, { enemy = corpse(s3low, "Grunt", 10) })
	expectEq(s3low.lives, 1, "no molt below pip 7")
	local s3 = solo("L01", 7, 0, true)
	s3.lives = 1
	Match.Fire(s3, "Leak", 1, { enemy = corpse(s3, "Grunt", 10) })
	expectEq(s3.lives, 2, "restored 1")
	Match.Fire(s3, "Leak", 1, { enemy = corpse(s3, "Grunt", 10) })
	expectEq(s3.lives, 2, "the 30s cooldown blocks a second one")
	runFor(s3, 31)
	s3.lives = 1
	Match.Fire(s3, "Leak", 1, { enemy = corpse(s3, "Grunt", 10) })
	expectEq(s3.lives, 2, "the second life")
	runFor(s3, 31)
	s3.lives = 1
	Match.Fire(s3, "Leak", 1, { enemy = corpse(s3, "Grunt", 10) })
	expectEq(s3.lives, 1, "the cap of 2 per match holds")
	local s3b = solo("L01", 7, 0, true)
	Match.Fire(s3b, "Leak", 1, { enemy = corpse(s3b, "Grunt", 10) })
	expectEq(s3b.lives, Balance.StartLives, "never above the starting lives")

	-- free dice: 1 at pip 5, 2 at pip 7, none on a full board
	local s4 = solo("L01", 5, 0, true)
	Match.Fire(s4, "Wave", 1, nil)
	expectEq(boardCount(s4), 2, "one free die")
	local s4b = solo("L01", 7, 0, true)
	Match.Fire(s4b, "Wave", 1, nil)
	expectEq(boardCount(s4b), 3, "two free dice at pip 7")
	local s4c = solo("L01", 7, 0, true)
	for cell = 1, Balance.BoardCells do
		if not Match.Seat(s4c, 1).board[cell] then
			place(s4c, cell, "C01", 1, true)
		end
	end
	Match.Fire(s4c, "Wave", 1, nil)
	expectEq(boardCount(s4c), Balance.BoardCells, "a full board takes nothing and does not crash")

	-- feast: +5% per devour held
	local function feastLoss(devour: number)
		local s, d = solo("L01", 5)
		Match.Seat(s, 1).meters = { L01 = { devour = devour } }
		local e = addEnemy(s, "Grunt", HUGE, 60)
		untilHits(s, d, 1)
		return lost(e)
	end
	local ratio = feastLoss(10) / feastLoss(0)
	expect(math.abs(ratio - 1.5) < 0.01, "10 devour: 1.5x the hit: " .. ratio)

	-- wingslash: every 3rd hit pierces 2 enemies for 80%
	local s5, d5 = solo("L01", 5)
	addEnemy(s5, "Grunt", HUGE, 90)
	addEnemy(s5, "Grunt", HUGE, 70)
	addEnemy(s5, "Grunt", HUGE, 60)
	untilHits(s5, d5, 3)
	expectEq(fired(s5, "L01").wingslash, 1, "wingslash on the 3rd hit")

	-- apex (Tap from pip 3): eats a one-pip die for 3 devour, then 500% + 100% per devour on the front enemy and spends the meter
	local low = solo("L01", 2, 0, true)
	addEnemy(low, "Grunt", HUGE, 90)
	place(low, 9, "C01", 1, true)
	expectEq(select(2, Match.TryCast(low, "L01", 1)), "NotCastable", "no apex below pip 3")
	local s6 = solo("L01", 7, 0, true)
	local front = addEnemy(s6, "Grunt", HUGE, 90)
	addEnemy(s6, "Grunt", HUGE, 50)
	Match.Seat(s6, 1).meters = { L01 = { devour = 2 } }
	local ok, code = Match.TryCast(s6, "L01", 1)
	expect(not ok and code == "NotReady", "nothing to eat")
	place(s6, 9, "C01", 1, true)
	expect(Match.TryCast(s6, "L01", 1), "apex casts")
	expectEq(lost(front), math.floor(base * (5 * 1.5 + 1 * 5)), "500% x 1.5 (capstone) + 100% per devour")
	expectEq(Match.Seat(s6, 1).meters.L01.devour, 0, "the meter is spent")
	expect(not Match.Seat(s6, 1).board[9], "the die was eaten")
	local s6b = solo("L01", 7, 0, true)
	local bossFront = addEnemy(s6b, "Boss", HUGE, 90)
	place(s6b, 9, "C01", 1, true)
	expect(Match.TryCast(s6b, "L01", 1) and lost(bossFront) > 0, "a lone boss takes the apex")
end)

-- L02 Kargolan -----------------------------------------------------------------------------------------------------------------------

test("L02: splash, crush, chant, pyre, collapse (boss only does not crash), Evo 1 lane burn", function()
	local base = Dice.Types.L02.base
	-- blast: the target takes 100%, enemies within 8 studs 30%, others nothing
	local s0, d0 = solo("L02", 1)
	local target = addEnemy(s0, "Grunt", HUGE, 100)
	local near = addEnemy(s0, "Grunt", HUGE, 95)
	local far = addEnemy(s0, "Grunt", HUGE, 70)
	untilHits(s0, d0, 1)
	expectEq(lost(target), base, "100% on the target")
	expect(math.abs(lost(near) - base * 0.3) <= 1, "30% on a near enemy: " .. lost(near))
	expectEq(lost(far), 0, "none outside 8 studs")

	-- crush: the 6th hit gathers the enemies toward the target and blasts 120%
	local s1, d1 = solo("L02", 3)
	addEnemy(s1, "Grunt", HUGE, 100)
	local mate = addEnemy(s1, "Grunt", HUGE, 92)
	untilHits(s1, d1, 6)
	expectEq(fired(s1, "L02").crush, 1, "crush on the 6th hit")
	expect(mate.dist > 92, "the enemy was pulled toward the target")

	-- chant: all dice +15% (Solo: the teammate row is a no-op, the strongest buff stays 15%)
	local s2 = solo("L02", 3, 0, true)
	local other = place(s2, 9, "C01", 1, true)
	Match.Fire(s2, "Wave", nil, nil)
	expect(other.emp == 0.15 and Match.Seat(s2, 1).board[5].emp == 0.15, "every die +15%")

	-- pyre: a fire column on the front enemy that burns it
	local s3 = solo("L02", 5, 0, true)
	local front = addEnemy(s3, "Grunt", HUGE, 90)
	runFor(s3, 12.2)
	expectEq(fired(s3, "L02").pyre, 1, "pyre at 12s")
	expect(#s3.zones == 1 and front.dots ~= nil, "a zone and a burn")
	local _, bonusSpd = Moveset.Bonus(Match.Seat(s3, 1), Match.Seat(s3, 1).board[5])
	expect(bonusSpd == 0, "warcry is damage only")

	-- collapse (Tap): pull the lane together, 250% on all, slow 40%; a boss is slowed but never moved
	local s4 = solo("L02", 7, 0, true)
	local e1 = addEnemy(s4, "Grunt", HUGE, 100)
	local e2 = addEnemy(s4, "Grunt", HUGE, 40)
	local bo = addEnemy(s4, "Boss", HUGE, 70)
	expect(Match.TryCast(s4, "L02", 1), "collapse casts")
	expectEq(lost(e1), math.floor(base * 2.5), "250%")
	expect(e1.slowMul ~= nil and math.abs(e1.slowMul - 0.6) < 1e-9 and bo.slowMul ~= nil, "slowed 40%")
	expect(e2.dist > 40 and bo.dist == 70, "the lane is pulled together, the boss stays")
	local s4b = solo("L02", 7, 0, true)
	local only = addEnemy(s4b, "Boss", HUGE, 70)
	expect(Match.TryCast(s4b, "L02", 1) and lost(only) > 0, "a lone boss takes the collapse, no crash")

	-- Evo 1: the pyre also burns the whole lane
	local function lane(evo: number)
		local s = solo("L02", 5, evo, true)
		addEnemy(s, "Grunt", HUGE, 90)
		local back = addEnemy(s, "Grunt", HUGE, 20)
		runFor(s, 12.2)
		return back.dots ~= nil
	end
	expect(lane(1) and not lane(0), "the lane burns only at Evo 1")
end)

-- M01 Komysh ----------------------------------------------------------------------------------------------------------------------

test("M01: Dread markers name only affected enemies", function()
	local state, die = solo("M01", 7, 2)
	for i = 1, 4 do
		addEnemy(state, "Grunt", HUGE, 100 - i * 10)
	end
	untilHits(state, die, 1)
	for _, move in { "M01.terror", "M01.wyrm", "M01.sovereign" } do
		local rec = lastRecord(state, move)
		expectEq(#rec.VisualIds, 3, move)
		for i = 1, 3 do
			expect(table.find(rec.VisualIds, state.enemies[i].id) ~= nil, move)
		end
		expectEq(#rec.Ids, 0, "status does not invent hit victims")
	end
end)

test("M01: breath and Dread, contagion on a Dread kill, terror, roar, Evo 1 and 2, boss halving", function()
	local base = Dice.Types.M01.base
	-- breath: the front enemy and 2 behind; the 2 behind take 50%; all three get Dread
	local s0, d0 = solo("M01", 1)
	local a = addEnemy(s0, "Grunt", HUGE, 90)
	local b = addEnemy(s0, "Grunt", HUGE, 80)
	local c = addEnemy(s0, "Grunt", HUGE, 70)
	local f = addEnemy(s0, "Grunt", HUGE, 60)
	untilHits(s0, d0, 1)
	expectEq(lost(a), base, "100% on the front enemy")
	expectEq(lost(b), math.floor(base * 0.5), "50% behind")
	expectEq(lost(c), math.floor(base * 0.5), "50% behind")
	expectEq(lost(f), 0, "the 4th is out of reach")
	expect(a.weak and b.weak and c.weak and f.weak == nil, "Dread on exactly the three")

	-- a boss behind only ever gets half the Dread
	local s0b, d0b = solo("M01", 1)
	addEnemy(s0b, "Grunt", HUGE, 90)
	local bossBehind = addEnemy(s0b, "Boss", HUGE, 80)
	untilHits(s0b, d0b, 1)
	expect(math.abs(bossBehind.weak.mul - 1.075) < 1e-9, "boss Dread +7.5%")

	-- contagion: only a Dread kill chains 2 hits at 60% and spreads Dread
	local s1 = solo("M01", 3, 0, true)
	local dead = corpse(s1, "Grunt", 90)
	local n1 = addEnemy(s1, "Grunt", HUGE, 85)
	local n2 = addEnemy(s1, "Grunt", HUGE, 75)
	local n3 = addEnemy(s1, "Grunt", HUGE, 20)
	Match.Fire(s1, "KillA", 1, { enemy = dead })
	expectEq(fired(s1, "M01").contagion, nil, "an unmarked kill does nothing")
	dead.weak = { mul = 1.15, at = s1.lastNow + 4 }
	Match.Fire(s1, "KillA", 1, { enemy = dead })
	expectEq(fired(s1, "M01").contagion, 1, "a Dread kill fires it")
	expectEq(lastRecord(s1, "M01.contagion").FxFrom.At, dead.dist, "origin survives enemy cleanup")
	expect(lost(n1) > 0 and lost(n2) > 0 and lost(n3) == 0, "the 2 nearest are hit")
	expect(n1.weak ~= nil and n2.weak ~= nil and n3.weak == nil, "Dread jumps to them")
	-- an expired Dread does not count, and a lane with no one left does not crash
	local s1b = solo("M01", 3, 0, true)
	local gone = corpse(s1b, "Grunt", 90)
	gone.weak = { mul = 1.15, at = s1b.lastNow - 1 }
	Match.Fire(s1b, "KillA", 1, { enemy = gone })
	expectEq(fired(s1b, "M01").contagion, nil, "expired Dread")
	gone.weak = { mul = 1.15, at = s1b.lastNow + 4 }
	Match.Fire(s1b, "KillA", 1, { enemy = gone })
	expectEq(fired(s1b, "M01").contagion, 1, "empty lane: fires, hits nothing, no crash")

	-- roar: every 8th hit, all enemies +30% (boss +15%) and 100%
	local s2, d2 = solo("M01", 7)
	local fr = addEnemy(s2, "Grunt", HUGE, 90)
	local far = addEnemy(s2, "Grunt", HUGE, 20)
	local bo = addEnemy(s2, "Boss", HUGE, 10)
	untilHits(s2, d2, 8)
	expectEq(fired(s2, "M01").roar, 1, "roar on the 8th hit")
	expect(math.abs(far.weak.mul - 1.3) < 1e-9 and math.abs(bo.weak.mul - 1.15) < 1e-9, "all weakened, boss half")
	expect(lost(far) > 0 and lost(bo) > 0 and fr.weak ~= nil, "everyone is hit")

	-- evolution: Dread rises with the wyrm (Evo 1) and sovereign (Evo 2) rows on every Dread enemy, bosses halved
	local function dread(id: string): number
		for _, move in Data.Dice.M01.moves do
			if move.id == id then
				return 1 + move.effects[1].amount
			end
		end
		return 0
	end
	for evo, want in { [0] = 1.15, [1] = dread("wyrm"), [2] = dread("sovereign") } do
		local s, d = solo("M01", 7, evo)
		local g = addEnemy(s, "Grunt", HUGE, 90)
		local rear = addEnemy(s, "Boss", HUGE, 80)
		untilHits(s, d, 1)
		expect(math.abs(g.weak.mul - want) < 1e-9, ("evo %d: Dread %.2f"):format(evo, g.weak.mul))
		expect(math.abs(rear.weak.mul - (1 + (want - 1) * 0.5)) < 1e-9, "the boss gets half")
	end

	-- boss only: breath on a lone boss, no crash
	local sb, db = solo("M01", 5)
	local lone = addEnemy(sb, "Boss", HUGE, 60)
	untilHits(sb, db, 3)
	expect(lone.weak ~= nil and lone.slowMul ~= nil, "a lone boss: Dread and the terror slow")
end)

-- S03 Monarch Jino -----------------------------------------------------------------------------------------------------------------------

local function expectInstantKill(state, id, distance, owner, pip)
	local batch = Match.TakeOut(state)
	local hit
	for _, rec in batch.F do
		if rec.Id == id then
			expect(not hit, "only one impact for this target")
			hit = rec
		end
	end
	expect(hit and hit.ImpactOnly and not hit.Flight and hit.Damage > 0, "instant contact has no launch or flight")
	expectEq(hit.Type, owner)
	expectEq(hit.Cell, 5)
	expectEq(hit.Seat, 1)
	expectEq(hit.Pp, pip)
	expectEq(hit.Distance, distance)
	expectEq(batch.R[1].Id, id)
	expectEq(batch.R[1].Why, "Kill")
	return hit
end

test("L02 pyre kills a fresh spawn before the first shot and still reports the impact", function()
	local state = solo("L02", 5, 0, true)
	addEnemy(state, "Grunt", HUGE, 2)
	runFor(state, 12.2)
	local tickAt = state.zones[1].nextAt
	Match.TakeOut(state)
	state.queue[1].hp = 1
	state.nextSpawnAt = tickAt
	state.lastNow = tickAt - DT
	Match.Step(state, tickAt)
	local spawn = state.out.S[1]
	expectEq(spawn.SpawnAt, tickAt)
	expectInstantKill(state, spawn.Id, 0, "L02", 5)
end)

test("S03 shadows preserve the legacy marker and produce one immediate impact on a lethal hit", function()
	local state = solo("S03", 3, 0, true)
	for _ = 1, 5 do
		Match.Fire(state, "KillA", 1, { enemy = corpse(state, "Grunt", 10) })
	end
	local target = addEnemy(state, "Grunt", 1, 15)
	Match.Step(state, DT)
	expectEq(fired(state, "S03").shadowHit, 1)
	local hit = expectInstantKill(state, target.id, target.dist, "S03", 3)
	expectEq(hit.Damage, lost(target))
end)

test("S03 retains the original HP until an amplified lethal shot lands", function()
	local state = solo("S03", 1)
	local target = addEnemy(state, "Grunt", 1, 15)
	target.weak = { at = 3, mul = 1.5 }
	Match.Step(state, DT)
	local batch = Match.TakeOut(state)
	local shot, hp = batch.F[1], batch.H[1]
	expect(shot.Flight > 0 and not shot.ImpactOnly, "a standard projectile still flies")
	expectEq(shot.HpDamage, shot.Damage * 1.5)
	expectEq(hp.Hp - hp.Over + shot.HpDamage, 1)
end)

test("S03: drain, rise, reckon, dominion, cower, muster and march, evolutions", function()
	-- drain: every 15th hit takes 10% of the current health of every enemy, bosses 2.5%
	local s0, d0 = solo("S03", 1)
	addEnemy(s0, "Grunt", HUGE, 100)
	local g = addEnemy(s0, "Grunt", 1000000, 60)
	local bo = addEnemy(s0, "Boss", 1000000, 50)
	untilHits(s0, d0, 15)
	expectEq(fired(s0, "S03").drain, 1, "drain on the 15th hit")
	expectEq(lost(g), 100000, "10% of current health")
	expectEq(lost(bo), 25000, "bosses 2.5%")

	-- rise: every 5th kill raises a shadow ally until wave end, max 3 (6 at Evo 1); a Clear ends them
	local s1 = solo("S03", 3, 0, true)
	addEnemy(s1, "Grunt", HUGE, 60)
	local seat = Match.Seat(s1, 1)
	for _ = 1, 4 do
		Match.Fire(s1, "KillA", 1, { enemy = corpse(s1, "Grunt", 10) })
	end
	expectEq(#(seat.shadows or {}), 0, "four kills raise nothing")
	for _ = 1, 20 do
		Match.Fire(s1, "KillA", 1, { enemy = corpse(s1, "Grunt", 10) })
	end
	expectEq(#seat.shadows, 3, "capped at 3")
	runFor(s1, 2)
	expect(fired(s1, "S03").shadowHit ~= nil, "the shadows fight")
	Match.Fire(s1, "Clear", nil, nil)
	expectEq(#seat.shadows, 0, "they end with the wave")
	local s1b = solo("S03", 3, 1, true)
	for _ = 1, 40 do
		Match.Fire(s1b, "KillA", 1, { enemy = corpse(s1b, "Grunt", 10) })
	end
	expectEq(#Match.Seat(s1b, 1).shadows, 6, "Evo 1: cap 6")

	-- reckon: a lost life drains 4% current health from all (bosses 1%), 30s cooldown
	local s2 = solo("S03", 3, 0, true)
	local e = addEnemy(s2, "Grunt", 1000000, 60)
	local b2 = addEnemy(s2, "Boss", 1000000, 50)
	Match.Fire(s2, "Leak", 1, { enemy = corpse(s2, "Grunt", 10) })
	expectEq(lost(e), 40000, "4%")
	expectEq(lost(b2), 10000, "boss 1%")
	Match.Fire(s2, "Leak", 1, { enemy = corpse(s2, "Grunt", 10) })
	expectEq(lost(e), 40000, "the cooldown holds")

	-- dominion: every die +10% damage, +6% attack speed from pip 5 only
	local s3 = solo("S03", 5, 0, true)
	local ally = place(s3, 9, "C01", 1, true)
	local dmg, spd = Moveset.Bonus(Match.Seat(s3, 1), ally)
	expect(math.abs(dmg - 0.1) < 1e-9 and math.abs(spd - 0.06) < 1e-9, "dominion on another die")
	local s3b = solo("S03", 3, 0, true)
	local ally2 = place(s3b, 9, "C01", 1, true)
	local d2 = Moveset.Bonus(Match.Seat(s3b, 1), ally2)
	expectEq(d2, 0, "nothing below pip 5")

	-- cower: a boss spawn takes +20% for 8s and its ability waits 4s (a plain spawn does nothing)
	local s4 = solo("S03", 5, 0, true)
	local boss = addEnemy(s4, "Boss", HUGE, 10)
	boss.ability = { phase = "idle", castAt = 0 }
	Match.Fire(s4, "Spawn", 1, { enemy = boss })
	expect(math.abs(boss.weak.mul - 1.2) < 1e-9 and boss.ability.castAt >= 4 - 1e-9, "weakened and sealed")
	local grunt = addEnemy(s4, "Grunt", HUGE, 10)
	Match.Fire(s4, "Spawn", 1, { enemy = grunt })
	expect(grunt.weak == nil, "only bosses")

	-- muster (Tap) opens an 11s surge in which each kill sends a shadow for 11% of the fallen's max health; none outside it
	local s5 = solo("S03", 7, 0, true)
	local front = addEnemy(s5, "Grunt", HUGE, 90)
	local fallen = corpse(s5, "Grunt", 80)
	fallen.maxHp = 1000
	Match.Fire(s5, "KillA", 1, { enemy = fallen })
	expectEq(lost(front), 0, "no surge, no shadow hit")
	expect(Match.TryCast(s5, "S03", 1), "muster casts")
	Match.Fire(s5, "KillA", 1, { enemy = fallen })
	expectEq(lost(front), 110, "11% of the fallen's max health")
	expect(front.noKillA == true, "a shadow's kill never chains")
	runFor(s5, 12)
	front.noKillA = nil
	Match.Fire(s5, "KillA", 1, { enemy = fallen })
	expectEq(lost(front), 110, "the surge is over after 11s")
	local s5b = solo("S03", 7, 0, true)
	local lone = addEnemy(s5b, "Boss", HUGE, 60)
	local ok = Match.TryCast(s5b, "S03", 1)
	Match.Fire(s5b, "KillA", 1, { enemy = corpse(s5b, "Grunt", 10) })
	expect(ok and lost(lone) > 0, "a lone boss takes the surge hit")

	-- evolutions: Evo 1 seizes the strongest every 6s, Evo 2 chains bolts and Muster freezes the lane
	local s6 = solo("S03", 7, 1, true)
	local weakest = addEnemy(s6, "Grunt", HUGE / 2, 60)
	local strongest = addEnemy(s6, "Grunt", HUGE, 50)
	runFor(s6, 6.3)
	expectEq(fired(s6, "S03").seize, 1, "seize at 6s")
	expect(
		lost(weakest) > 0 and math.abs(lost(strongest) / lost(weakest) - 13.5 / 3.5) < 0.01,
		"the strongest enemy is slammed for 1000% on top of the 350% on all"
	)
	local s7, d7 = solo("S03", 7, 2)
	for i = 1, 5 do
		addEnemy(s7, "Grunt", HUGE, 100 - i * 10)
	end
	untilHits(s7, d7, 3)
	expectEq(fired(s7, "S03").chainbolt, 1, "chain bolts every 3rd hit at Evo 2")
	local s8 = solo("S03", 7, 2, true)
	local gr = addEnemy(s8, "Grunt", HUGE, 60)
	local bs = addEnemy(s8, "Boss", HUGE, 50)
	expect(Match.TryCast(s8, "S03", 1), "muster at Evo 2")
	expect(
		gr.frozen == true and not bs.frozen and bs.slowMul ~= nil and bs.slowMul <= 0.5 + 1e-9,
		"frozen, boss slowed 50%"
	)
	local s9 = solo("S03", 7, 1, true)
	local g9 = addEnemy(s9, "Grunt", HUGE, 60)
	Match.TryCast(s9, "S03", 1)
	expect(not g9.frozen, "no freeze below Evo 2")
end)

-- Smoke, edge cases, determinism --------------------------------------------------------------------------------------------------

local function populate(state, bossOnly: boolean?)
	if not bossOnly then
		for i = 1, 8 do
			addEnemy(state, "Grunt", HUGE, 10 + i * 10)
		end
		addEnemy(state, "Brute", HUGE, 60)
	end
	addEnemy(state, "Boss", HUGE, 70)
	if not bossOnly then
		for i, kind in { "Grunt", "Brute", "Boss", "Grunt", "Brute", "Boss" } do
			addEnemy(state, kind, 1, 112 + i)
		end
	end
end

local function fireEvents(state, def)
	local boss, any
	for _, e in state.enemies do
		any = any or e
		if e.kind == "Boss" then
			boss = e
		end
	end
	for _, move in def.moves do
		for _ = 1, move.every or 1 do
			local on = move.on
			if on == "Spawn" then
				Match.Fire(state, "Spawn", 1, { enemy = if move.kinds and move.kinds.Boss then boss else any })
			elseif on == "Leak" or on == "KillA" then
				Match.Fire(state, on, 1, { enemy = any })
			elseif on == "Summon" or on == "MergeA" then
				Match.Fire(state, on, 1, { cell = 5 })
			elseif on == "Wave" or on == "Clear" or on == "PU" then
				Match.Fire(state, on, 1, nil)
			end
		end
	end
end

local function smoke(id: string, pip: number, evo: number, secs: number, bossOnly: boolean?)
	local state = newState(true)
	Match.SetEvo(state, 1, { [id] = evo })
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, id, pip)
	die.cd = 0
	for cell = 1, 6 do
		if cell ~= 5 then
			place(state, cell, ({ "C01", "C02", "C03", "C04", "C05" })[cell % 5 + 1], 3)
		end
	end
	populate(state, bossOnly)
	state.critChance = 100
	runFor(state, secs)
	return state, die
end

test(
	"smoke: nothing fires below pip 3; at pip 7 every non-passive row fires; boss-only and empty lanes do not crash",
	function()
		for _, id in IDS do
			local def = Data.Dice[id]
			local low = smoke(id, 2, 2, 20)
			fireEvents(low, def)
			runFor(low, 1)
			local n = 0
			for name in fired(low, id) do
				if name ~= "shadowHit" then
					n += 1
				end
			end
			local core = 0
			for _, move in def.moves do
				if (move.pip == 1 or move.evo ~= nil) and fired(low, id)[move.id] then -- an evolved die keeps its Evo moves at any pip
					core += 1
				end
			end
			expectEq(n, core, id .. " fires only its pip 1 core moves at pip 2")

			local state = smoke(id, 7, 2, 60)
			for _, move in def.moves do
				if move.on == "Tap" then
					local seat = Match.Seat(state, 1)
					seat.meters = seat.meters or {}
					seat.meters[id] = seat.meters[id] or {}
					if move.need then
						seat.meters[id][move.need.key] = def.meters[move.need.key].max
					end
					seat.castAt, seat.castGap = {}, 0
					for _, e in move.effects do
						if e.fx == "Eat" then
							place(state, 15, "C01", e.pip) -- something to eat
						end
					end
					expect(Match.TryCast(state, id, 1), id .. "." .. move.id .. " casts")
				end
			end
			if id == "R03" then
				place(state, 13, id, 3)
				place(state, 14, id, 3)
				expect(Match.TryMerge(state, 13, 14, 1), "Mini Borru pair")
			end
			fireEvents(state, def)
			runFor(state, 2)
			local got = fired(state, id)
			for _, move in def.moves do
				-- Carapax aims at the strongest enemy, never at the frail ones its Kill rows need
				if move.on ~= "Passive" and not (id == "L01" and move.on == "Kill") then
					expect(got[move.id] ~= nil, id .. "." .. move.id .. " fired at pip 7")
				end
			end

			smoke(id, 7, 2, 30, true) -- boss only
			local empty = newState() -- nothing on the lane at all
			Match.SetEvo(empty, 1, { [id] = 2 })
			place(empty, 5, id, 7).cd = 0
			runFor(empty, 25)
			fireEvents(empty, def)
			local ok, code = Match.TryCast(empty, id, 1)
			expect(ok == false or code == nil, id .. " empty lane cast")
		end
	end
)

test("determinism: two identical smoke runs of the seven dice end with the same marker counts", function()
	local function summary()
		local out = {}
		for _, id in IDS do
			local state = smoke(id, 7, 1, 25)
			fireEvents(state, Data.Dice[id])
			runFor(state, 1)
			local names = {}
			for name, n in fired(state, id) do
				table.insert(names, name .. "=" .. n)
			end
			table.sort(names)
			table.insert(out, id .. ":" .. table.concat(names, ","))
		end
		return table.concat(out, "|")
	end
	expectEq(summary(), summary(), "same result twice")
end)
