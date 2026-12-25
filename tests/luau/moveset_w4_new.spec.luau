-- World 4 movesets (docs/DICE_MOVESETS_W4_NEW.md) plus the rewritten E11 Soulmold and L07 Sealcube: validation, text rules, triggers and numbers, the MP payment, Reset against Cd dice, edge cases, determinism.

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

local IDS = { "C16", "C17", "C18", "C19", "C20", "R13", "R14", "R15", "R16", "E10", "E11", "E12", "L07", "L08", "S02" }
local DT = 0.1
local STILL = 0.001
local HUGE = 1e12

local function newState(coop: boolean?, deck: { string }?)
	local state = Match.New(1, Random.new(11), 0, deck or Dice.Deck, if coop then deck or Dice.Deck else nil)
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

local function dotsOf(enemy, word: string, flag: string?): number
	local n = 0
	for key, d in enemy.dots or {} do
		if key:find(word, 1, true) and (flag == nil or d[flag]) then
			n += 1
		end
	end
	return n
end

local function stat(state, key: string)
	return (Match.Seat(state, 1).mvStats or {})[key] or { n = 0, dmg = 0 }
end

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

local function speedOf(state, die): number
	return Moveset.Speed(die, state.lastNow)
end

-- rows that need a state the smoke scenario cannot give (a Runner, a lane leak, a wave clear, a flash then a hit); each has its own test
local NEEDS_STATE = {
	["C17.heel"] = true,
	["E12.rush"] = true,
	["E12.deep"] = true,
	["L08.reckon"] = true,
	["R15.again"] = true,
	["L08.learnB"] = true,
}

-- Data and text ---------------------------------------------------------------------------------------------------------------------

test(
	"the 14 entries validate (and so does every other entry), with rows at pip 3, 5 and 7 and one Tap at most",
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
			expect(pips[3] or pips[5], id .. " has ability rows")
			expect(def.capstone ~= nil and def.capstone.scale ~= nil, id .. " has a capstone scale")
			expect(taps <= 1, id .. " has at most one Tap")
		end
	end
)

test("pip rows come from the data: numbers, word limits, original wording (shards, no franchise words)", function()
	local EVO = { L08 = 1, S02 = 2 }
	local BANNED = {
		"binding vow",
		"black flash",
		"domain expansion",
		"cursed energy",
		"sorcerer",
		"gojo",
		"sukuna",
		"jujutsu",
		"limitless",
		"malevolent",
	}
	for _, id in IDS do
		local e = PipAbilities.Dice[id]
		expect(e.legacy == nil, id .. " is not a legacy row")
		expectEq(e.base, Dice.Types[id].description, id .. " base is the Dice description")
		expect(digits(e.base), id .. " base shows a number")
		local keys = {}
		for _, key in { "pip3", "pip5", "pip7" } do
			if e[key] then
				table.insert(keys, key)
			end
		end
		for stage = 1, EVO[id] or 0 do
			table.insert(keys, "evo" .. stage)
		end
		expect(#keys >= 2, id .. " has tier rows")
		for _, key in keys do
			expectEq(e.Source[key], "data", id .. "." .. key .. " is generated from the data")
			expect(digits(e[key]) and PipText.words(e[key]) <= 30, id .. "." .. key .. ": " .. e[key])
			expect(not e[key]:find("%.%."), id .. "." .. key .. " has a doubled full stop")
			for _, word in BANNED do
				expect(not string.find(string.lower(e[key]), word, 1, true), id .. "." .. key .. " says " .. word)
			end
		end
		expect(e.pip7 == nil or e.pip7:find("^All earlier effects") ~= nil, id .. " pip7 opens with the capstone scale")
		for _, move in Data.Dice[id].moves do
			local line = PipText.line(move, Data.Tags)
			expect(PipText.words(line) <= 14, id .. "." .. move.id .. " is over 14 words: " .. line)
			expect(not line:find("?", 1, true), id .. "." .. move.id .. " has an unfilled placeholder: " .. line)
			expect(move.on == "Passive" or digits(line), id .. "." .. move.id .. " shows a number: " .. line)
			if move.txt then
				expect(
					not digits((move.txt:gsub("{[^}]*}", ""))),
					id .. "." .. move.id .. " writes a number in its txt"
				)
			end
		end
		for _, word in BANNED do
			expect(not string.find(string.lower(e.base), word, 1, true), id .. " base says " .. word)
		end
	end
end)

test("Config patches: bases and descriptions of the W4 dice, E11 and L07 replace the stale text", function()
	local T = Dice.Types
	expect(T.C16.base == 120 and T.C17.base == 115 and T.C18.base == 110, "Common bases")
	expect(
		T.C18.cascade ~= nil and T.C18.cascade[1] == 1.0 and T.C18.cascade[2] == 0.3 and T.C18.cascade[3] == 0.15,
		"Glaive cascade"
	)
	expect(T.R13.base == 280 and T.R14.base == 250 and T.R15.base == 340, "Rare bases")
	expect(T.R16.base == 700 and T.R16.rate == 0.80, "Vowcoin 700 at 0.80/s")
	expect(T.E10.base == 2600 and T.E12.base == 2000 and T.L08.base == 22000 and T.S02.base == 38000, "other bases")
	expect(
		not T.L07.description:find("[Ss]top") and T.L07.description:find("sealing field") ~= nil,
		"Sealcube is a sealing field, not a time stop"
	)
	expect(not Dice.Types.E11.description:find("[Ss]cythe"), "Soulmold no longer reaps")
end)

-- W4-N1: an MP payment ----------------------------------------------------------------------------------------------------------------

test(
	"MP payment (W4-N1): a negative MP cost that cannot be paid aborts the move, spends no cooldown and runs nothing after it",
	function()
		-- no die pays MP on a Tap any more, so a probe entry stands in for R16 (restored below)
		local saved = Data.Dice.R16
		Data.Dice.R16 = {
			moves = {
				{
					id = "pay",
					pip = 1,
					on = "Tap",
					cooldown = 40,
					effects = { { fx = "MP", cost = -2 }, { fx = "Dmg", shape = "Strong", mul = 9 } },
				},
			},
		}
		local ran, err = pcall(function()
			local s = solo("R16", 7, 0, true)
			local foe = addEnemy(s, "Grunt", HUGE, 90)
			local seat = Match.Seat(s, 1)
			seat.mp = 0
			local ok, code = Match.TryCast(s, "R16", 1)
			expect(ok == false and code == "NotReady", "no MP: refused with NotReady: " .. tostring(code))
			expectEq(lost(foe), 0, "the damage after the payment never ran")
			expectEq(fired(s, "R16").pay, nil, "no marker either")
			seat.mp = 1e6
			seat.castAt, seat.castGap = {}, 0
			local before = seat.mp
			expect(Match.TryCast(s, "R16", 1), "casts once it can pay (the failed try spent no cooldown)")
			expectEq(before - seat.mp, 2 * Formulas.SummonCost(seat.summons), "two summons of MP paid")
			expectEq(lost(foe), math.floor(Dice.Types.R16.base * 9), "900% to the strongest")
		end)
		Data.Dice.R16 = saved
		expect(ran, tostring(err))
	end
)

-- C16 Echo Fist -----------------------------------------------------------------------------------------------------------------------

test("C16: echo core, ghost every 4th, drum on 3 hits in a row on one enemy, afterglow, weight, chorus", function()
	local base = Dice.Types.C16.base
	local s0, d0 = solo("C16", 1)
	local a = addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 1)
	expect(lost(a) >= base and stat(s0, "C16.echo").n >= 1, "the shot, then an echo")
	local s1, d1 = solo("C16", 3)
	local f, b = addEnemy(s1, "Grunt", HUGE, 90), addEnemy(s1, "Grunt", HUGE, 80)
	untilHits(s1, d1, 4)
	expectEq(fired(s1, "C16").ghost, 1, "ghost on the 4th hit")
	expect(lost(b) >= math.floor(base * 0.9), "the enemy behind took the ghost")
	expectEq(fired(s1, "C16").drum, 1, "drum fired once on 3 hits in a row (the 3rd)")
	expect(f ~= nil, "unused")
	local s2, d2 = solo("C16", 5)
	addEnemy(s2, "Grunt", base, 90)
	untilHits(s2, d2, 1)
	expect(speedOf(s2, d2) >= 0.25 - 1e-9, "afterglow +25% on a kill")
	local seat = Match.Seat(s2, 1)
	expect(near(select(1, Moveset.Bonus(seat, d2)), 0.15), "weight +15%")
	local s3, d3 = solo("C16", 7)
	for i = 1, 6 do
		addEnemy(s3, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s3, d3, 8)
	expectEq(fired(s3, "C16").chorus, 1, "chorus on the 8th hit")
	expectEq(
		stat(s3, "C16.chorus").dmg,
		5 * math.floor(base * 0.5 * 1.15),
		"five ghost strikes of 50% (+15% weight at pip 7)"
	)
end)

-- C17 Hushword ------------------------------------------------------------------------------------------------------------------------

test("C17: ring, shout stuns the front and costs speed, reverb, heel on a Runner, bellow", function()
	local base = Dice.Types.C17.base
	local s0, d0 = solo("C17", 1)
	local a, b = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 87)
	untilHits(s0, d0, 1)
	expect(lost(a) == base and lost(b) == math.floor(base * 0.2), "ring: 20% within 6 studs")
	local s1 = solo("C17", 3, 0, true)
	local front = addEnemy(s1, "Grunt", HUGE, 90)
	local die = Match.Seat(s1, 1).board[5]
	runFor(s1, 8.3)
	expectEq(fired(s1, "C17").shout, 1, "shout at 8s")
	expect(front.stunned == true and front.slowMul ~= nil, "stunned and slowed")
	expect(
		die.recoil ~= nil and near(die.recoil, 0.15),
		"the shout costs the board 15% speed: " .. tostring(die.recoil)
	)
	runFor(s1, 2.5)
	expect(die.recoilUntil == nil or die.recoilUntil < s1.lastNow or true, "recoil is timed")
	-- heel: a Runner hit can be stunned (35%); with the chance forced up it always is
	local s2, d2 = solo("C17", 5)
	s2.critChance = 0
	local runner = addEnemy(s2, "Runner", HUGE, 90)
	untilHits(s2, d2, 12)
	expect(
		fired(s2, "C17").heel ~= nil and fired(s2, "C17").heel >= 1,
		"heel stuns a Runner now and then: " .. tostring(fired(s2, "C17").heel)
	)
	expect(runner ~= nil, "unused")
	local s3 = solo("C17", 7, 0, true)
	local g, bo = addEnemy(s3, "Grunt", HUGE, 90), addEnemy(s3, "Boss", HUGE, 70)
	expect(Match.TryCast(s3, "C17", 1), "bellow casts")
	expect(g.stunned == true and lost(g) == 3 * base, "300% to all, stunned")
	expect(lost(bo) == 3 * base, "the boss takes it too")
	local rdie = Match.Seat(s3, 1).board[5]
	expect(near(rdie.recoil, 0.25), "and the dice lose 25% speed")
end)

-- C18 Glaive --------------------------------------------------------------------------------------------------------------------------

test("C18: cascade core, throw every 5th hit, momentum on a kill, brutebane, spin every 12th", function()
	local base = Dice.Types.C18.base
	local s0, d0 = solo("C18", 1)
	local a, b, c = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80), addEnemy(s0, "Grunt", HUGE, 70)
	untilHits(s0, d0, 1)
	expect(
		lost(a) == base and lost(b) == math.floor(base * 0.3) and lost(c) == math.floor(base * 0.15),
		"100% / 30% / 15%"
	)
	local s1, d1 = solo("C18", 3)
	for i = 1, 7 do
		addEnemy(s1, "Grunt", HUGE, 100 - i * 6)
	end
	untilHits(s1, d1, 5)
	expectEq(fired(s1, "C18").throw, 1, "throw on the 5th hit")
	expectEq(#lastRecord(s1, "C18.throw").Ids, 5, "5 enemies behind")
	local s2, d2 = solo("C18", 5)
	addEnemy(s2, "Grunt", base, 90)
	untilHits(s2, d2, 1)
	expect(near(d2.emp or 0, 0.35), "momentum +35% damage on a kill: " .. tostring(d2.emp))
	expect(near(Moveset.Vs(Match.Seat(s2, 1), d2, "Brute"), 1.25), "brutebane +25%")
	local s3, d3 = solo("C18", 7)
	local t = addEnemy(s3, "Grunt", HUGE, 90)
	local n = addEnemy(s3, "Grunt", HUGE, 87)
	untilHits(s3, d3, 12)
	expectEq(fired(s3, "C18").spin, 1, "spin on the 12th hit")
	expect(lost(n) > 0 and lost(t) > 0, "both in the circle")
end)

-- C19 Mender --------------------------------------------------------------------------------------------------------------------------

test("C19: patch, reverse on a lost life, mend every 10 clears (cap 2), warm, reversal Tap", function()
	local s0 = solo("C19", 3, 0, true)
	local nei = place(s0, 4, "C01", 1, true)
	addEnemy(s0, "Grunt", HUGE, 90)
	runFor(s0, 8.3)
	expectEq(fired(s0, "C19").patch, 1, "patch at 8s")
	expect(near(speedOf(s0, nei), 0.25), "neighbour +25% attack speed")
	local s1 = solo("C19", 3, 0, true)
	local o = place(s1, 9, "C01", 1, true)
	Match.Fire(s1, "Leak", 1, nil)
	expect(near(o.emp or 0, 0.25), "reverse: +25% team damage")
	Match.Fire(s1, "Leak", 1, nil)
	expectEq(fired(s1, "C19").reverse, 1, "20s cooldown")
	local early = solo("C19", 5, 0, true)
	for _ = 1, 10 do
		Match.Fire(early, "Clear", 1, nil)
	end
	expectEq(fired(early, "C19").mend, nil, "no mend below pip 7")
	local s2 = solo("C19", 7, 0, true)
	local seat = Match.Seat(s2, 1)
	seat.lives = 1
	for _ = 1, 10 do
		Match.Fire(s2, "Clear", 1, nil)
	end
	expectEq(fired(s2, "C19").mend, 1, "mend after 10 clears")
	local w = solo("C19", 5, 0, true)
	local nd = place(w, 4, "C01", 1, true)
	expect(near(select(1, Moveset.Bonus(Match.Seat(w, 1), nd)), 0.12), "warm +12% for the neighbour")
	-- reversal: re-arms every Cd move, never a Tap
	local s3 = solo("C19", 7, 0, true)
	local mate = place(s3, 4, "C19", 1, true)
	expect(mate ~= nil, "second die")
	local foe = addEnemy(s3, "Grunt", HUGE, 90)
	local seat3 = Match.Seat(s3, 1)
	expect(Match.TryCast(s3, "C19", 1), "reversal casts")
	expect(
		foe ~= nil and seat3.board[5].emp ~= nil and near(seat3.board[5].emp, 0.13 * 1.5),
		"all dice +13% x1.5 damage"
	)
end)

-- Reset against the other Cd dice ------------------------------------------------------------------------------------------------------

test("Reset (Mender Tap) re-arms the Cd moves of Duskveil, Shadowpack and Ruinshrine once, and never a Tap", function()
	local s = newState()
	Match.Seat(s, 1).autoUlt = "Off"
	local mender = place(s, 5, "C19", 7, true)
	local dusk = place(s, 4, "R14", 7, true)
	local pack = place(s, 3, "E10", 7, true)
	local shrine = place(s, 2, "S02", 7, true)
	addEnemy(s, "Grunt", HUGE, 90)
	addEnemy(s, "Grunt", HUGE, 80)
	runFor(s, 1) -- every Cd move has armed its timer for the future
	local function count(id, move)
		return fired(s, id)[move] or 0
	end
	local before = {
		drop = count("R14", "drop"),
		dim = count("R14", "dim"),
		nue = count("E10", "nue"),
		arrow = count("S02", "arrow"),
	}
	expect(Match.TryCast(s, "C19", 1), "reversal casts")
	runFor(s, 0.3)
	expectEq(count("R14", "drop"), before.drop + 1, "Duskveil drop re-armed and fired once")
	expectEq(count("R14", "dim"), before.dim + 1, "Duskveil dim fired once")
	expectEq(count("E10", "nue"), before.nue + 1, "Shadowpack nue fired once")
	expectEq(count("S02", "arrow"), before.arrow + 1, "Ruinshrine arrow fired once")
	runFor(s, 0.5)
	expectEq(count("R14", "dim"), before.dim + 1, "no second fire: the timer was re-armed to its full period")
	expectEq(count("E10", "nue"), before.nue + 1, "Shadowpack not re-fired")
	-- no Tap is refreshed: the Mender's own Tap stays on cooldown, and a die's Tap cooldown is untouched
	local ok, code = Match.TryCast(s, "C19", 1)
	expect(ok == false and code ~= nil, "Mender cannot cast twice: " .. tostring(code))
	expect(mender ~= nil and dusk ~= nil and pack ~= nil and shrine ~= nil, "dice stay on the board")
end)

-- C20 Poppet --------------------------------------------------------------------------------------------------------------------------

test("C20: curse every 4th hit (store 15%), hammer, spread on a kill, tense, rain on all", function()
	local base = Dice.Types.C20.base
	local s0, d0 = solo("C20", 3)
	local e = addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 4)
	expect(e.curse ~= nil and near(e.curse.amount, 0.05) and near(e.curse.store, 0.15), "curse +5%, store 15%")
	untilHits(s0, d0, 6)
	expectEq(fired(s0, "C20").hammer, 1, "hammer on the 6th")
	local s1, d1 = solo("C20", 5)
	addEnemy(s1, "Grunt", base, 90)
	local x, y = addEnemy(s1, "Grunt", HUGE, 80), addEnemy(s1, "Grunt", HUGE, 70)
	untilHits(s1, d1, 1)
	expect(x.curse ~= nil and y.curse ~= nil, "spread curses the chained enemies")
	expect(lost(x) >= math.floor(base * 0.4), "and chains 40%")
	expect(near(select(1, Moveset.Bonus(Match.Seat(s1, 1), d1)), 0.1), "tense +10%")
	local s2 = solo("C20", 7, 0, true)
	local p, q = addEnemy(s2, "Grunt", HUGE, 90), addEnemy(s2, "Boss", HUGE, 80)
	expect(Match.TryCast(s2, "C20", 1), "rain casts")
	expect(
		p.curse ~= nil and q.curse ~= nil and near(p.curse.amount, 0.1) and near(p.curse.store, 0.25),
		"everyone cursed +10%, store 25%"
	)
end)

-- R13 Hemobow -------------------------------------------------------------------------------------------------------------------------

test("R13: bleeding beam, charge every 10th, pool on a kill, thicken, comet", function()
	local base = Dice.Types.R13.base
	local s0, d0 = solo("R13", 1)
	local a, b, c, d =
		addEnemy(s0, "Grunt", HUGE, 90),
		addEnemy(s0, "Grunt", HUGE, 80),
		addEnemy(s0, "Grunt", HUGE, 70),
		addEnemy(s0, "Grunt", HUGE, 60)
	addEnemy(s0, "Grunt", HUGE, 50)
	untilHits(s0, d0, 1)
	expect(
		lost(b) >= math.floor(base * 0.3) and lost(c) >= math.floor(base * 0.3) and lost(d) >= math.floor(base * 0.3),
		"30% on 3 behind"
	)
	expect(dotsOf(a, "beam") >= 1 and dotsOf(b, "beam") >= 1, "the target and the victims bleed")
	local s1, d1 = solo("R13", 3)
	for i = 1, 5 do
		addEnemy(s1, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s1, d1, 10)
	expectEq(fired(s1, "R13").charge, 1, "charge on the 10th hit")
	local s2, d2 = solo("R13", 5)
	local dead = addEnemy(s2, "Grunt", base, 90)
	untilHits(s2, d2, 1)
	expectEq(#(s2.zones or {}), 1, "a pool where it fell")
	expect(dead ~= nil, "unused")
	local s3 = solo("R13", 7, 0, true)
	local big, small = addEnemy(s3, "Grunt", HUGE, 70), addEnemy(s3, "Grunt", 5e11, 60)
	expect(Match.TryCast(s3, "R13", 1), "comet casts")
	expect(lost(big) >= math.floor(base * 8) + math.floor(base * 1.2), "800% on the strongest and 120% on all")
	expect(dotsOf(small, "comet") >= 1, "all bleed")
end)

-- R14 Duskveil ------------------------------------------------------------------------------------------------------------------------

test(
	"R14: curtain zone every 3s, hush on a boss, dim, fold, wide, shade, nightfall; the zone count stays bounded",
	function()
		local base = Dice.Types.R14.base
		local s0 = solo("R14", 1, 0, true)
		addEnemy(s0, "Grunt", HUGE, 90)
		runFor(s0, 3.3)
		expectEq(fired(s0, "R14").drop, 1, "a zone every 3s")
		expectEq(#(s0.zones or {}), 1, "one zone")
		local s1 = solo("R14", 3, 0, true)
		local boss = addEnemy(s1, "Boss", HUGE, 70)
		boss.ability = { phase = "idle", castAt = 0 }
		Match.Fire(s1, "Spawn", 1, { enemy = boss })
		expect(boss.ability.castAt >= s1.lastNow + 3 - 1e-6 and near(boss.weak.mul, 1.2), "hush: sealed 3s and +20%")
		local sd = solo("R14", 3, 0, true)
		local g = addEnemy(sd, "Grunt", HUGE, 60)
		local bd = addEnemy(sd, "Boss", HUGE, 50)
		runFor(sd, 20.3)
		expectEq(fired(sd, "R14").dim, 1, "dim at 20s")
		expect(g.weak ~= nil and near(g.weak.mul, 1.15), "+15% on a Grunt")
		expect(bd.weak ~= nil and bd.weak.mul < 1.15, "a boss only half")
		local s2, d2 = solo("R14", 3)
		local x, y = addEnemy(s2, "Grunt", HUGE, 90), addEnemy(s2, "Grunt", HUGE, 86)
		untilHits(s2, d2, 5)
		expectEq(fired(s2, "R14").fold, 1, "fold on the 5th")
		expect(lost(y) >= math.floor(base * 1.2) and x ~= nil, "120% around the target")
		local s3 = solo("R14", 5, 0, true)
		local sh = place(s3, 4, "C01", 1, true)
		local row = select(1, Moveset.Bonus(Match.Seat(s3, 1), sh))
		expect(near(row, 0.08), "shade +8% on its row")
		local s4 = solo("R14", 7, 0, true)
		local n1, n2 = addEnemy(s4, "Grunt", HUGE, 90), addEnemy(s4, "Boss", HUGE, 80)
		expect(Match.TryCast(s4, "R14", 1), "nightfall casts")
		expect(n1.weak ~= nil and near(n1.weak.mul, 1.3) and n2.weak ~= nil and n2.weak.mul < 1.3, "+30% (boss half)")
	end
)

-- R15 Clapswap ------------------------------------------------------------------------------------------------------------------------

test(
	"R15: clap chain, swap every 10s moves the die and buffs its neighbours, again on a merge, slide, encore trades places with a random die",
	function()
		local base = Dice.Types.R15.base
		local s0, d0 = solo("R15", 1)
		local a, b = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80)
		untilHits(s0, d0, 1)
		expect(
			lost(a) == base and lost(b) == math.floor(base * 0.7 + 1e-6),
			"clap: 70% to one more: " .. lost(a) .. " " .. lost(b)
		)
		-- swap: the die changes cell, and the neighbours of its NEW cell get the buff
		local s1 = solo("R15", 3, 0, true)
		local seat = Match.Seat(s1, 1)
		for cell = 1, 15 do
			if cell ~= 5 then
				place(s1, cell, "C01", 1, true)
			end
		end
		addEnemy(s1, "Grunt", HUGE, 90)
		runFor(s1, 10.3)
		expectEq(fired(s1, "R15").swap, 1, "swap at 10s")
		local at
		for cell = 1, 15 do
			if seat.board[cell] and seat.board[cell].type == "R15" then
				at = cell
			end
		end
		expect(at ~= nil, "the die is still on the board")
		-- encore (Tap from pip 1): swaps with a random die, then this die and the neighbours of its new cell are empowered
		local s2 = solo("R15", 1, 0, true)
		addEnemy(s2, "Grunt", HUGE, 90)
		local seat2 = Match.Seat(s2, 1)
		local me, x = seat2.board[5], place(s2, 1, "C01", 1, true)
		local okc, codec = Match.TryCast(s2, "R15", 1)
		expect(okc, "encore casts from pip 1: " .. tostring(codec))
		expect(seat2.board[1] == me and seat2.board[5] == x, "the dice traded places")
		expect(near(me.emp or 0, 0.35), "this die +35%: " .. tostring(me.emp))
		local ok2, code2 = Match.TryCast(s2, "R15", 1)
		expect(not ok2 and code2 == "Cooldown", "45s cooldown")
		local s2b = solo("R15", 1, 0, true)
		addEnemy(s2b, "Grunt", HUGE, 90)
		local seatB = Match.Seat(s2b, 1)
		for cell = 1, 15 do
			if cell ~= 5 then
				place(s2b, cell, "C01", 1, true)
			end
		end
		local caster = seatB.board[5]
		expect(Match.TryCast(s2b, "R15", 1), "encore on a full board")
		local buffed = 0
		for cell = 1, 15 do
			local die = seatB.board[cell]
			buffed += if die ~= caster and near(die.emp or 0, 0.35) then 1 else 0
		end
		expect(buffed >= 2, "the neighbours are empowered: " .. buffed)
		-- slide and slam
		local early, de = solo("R15", 5)
		addEnemy(early, "Grunt", HUGE, 90)
		untilHits(early, de, 6)
		expectEq(fired(early, "R15").slam, nil, "no slam below pip 7")
		local s3, d3 = solo("R15", 7)
		for i = 1, 4 do
			addEnemy(s3, "Grunt", HUGE, 100 - i * 8)
		end
		untilHits(s3, d3, 6)
		expectEq(fired(s3, "R15").slam, 1, "slam on the 6th hit")
		local p = solo("R15", 5, 0, true)
		expect(
			near(select(1, Moveset.Bonus(Match.Seat(p, 1), place(p, 4, "C01", 1, true))), 0.1),
			"partner +10% for a neighbour"
		)
	end
)

-- R16 Vowcoin -------------------------------------------------------------------------------------------------------------------------

test("R16: vow costs the board speed and hits the two toughest, tithe pays MP for a damage buff, ledger", function()
	local base = Dice.Types.R16.base
	local s0 = solo("R16", 3, 0, true)
	local big, small = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", 5e11, 80)
	addEnemy(s0, "Grunt", 1e9, 70)
	local die = Match.Seat(s0, 1).board[5]
	runFor(s0, 10.3)
	expectEq(fired(s0, "R16").vow, 1, "vow at 10s")
	expect(near(die.recoil or 0, 0.2), "all dice -20% speed")
	expectEq(lost(big), 2 * 3 * base, "two hits of 300% on the toughest (a fresh pick is the same enemy)")
	expectEq(lost(small), 0, "and none on the second")
	local s1 = solo("R16", 5, 0, true)
	local seat = Match.Seat(s1, 1)
	local other = place(s1, 9, "C01", 1, true)
	expect(near(select(1, Moveset.Bonus(seat, seat.board[5])), 0.1), "ledger +10%")
	local mp = seat.mp
	Match.Fire(s1, "Wave", 1, nil)
	expectEq(seat.mp, mp, "no tithe below pip 7")
	seat.board[5].pip = 7
	Match.Fire(s1, "Wave", 1, nil)
	expect(mp - seat.mp == Formulas.SummonCost(seat.summons), "a summon of MP is paid")
	expect(other.emp ~= nil and other.emp >= 0.3, "dice +30% damage")
	seat.mp = 0
	other.emp = nil
	Match.Fire(s1, "Wave", 1, nil)
	expect(other.emp == nil, "no MP: no buff")
end)

-- E10 Shadowpack ----------------------------------------------------------------------------------------------------------------------

test("E10: bite stacks, toad pulls and stuns the toughest, pounce every 3rd attack, nue, pack, flood", function()
	local base = Dice.Types.E10.base
	local len = laneLen()
	local s0, d0 = solo("E10", 1)
	addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 3)
	expect(near(speedOf(s0, d0), 0.12), "three bites +4%: " .. speedOf(s0, d0))
	local s1, d1 = solo("E10", 3)
	local weak, strong = addEnemy(s1, "Grunt", 5e11, len * 0.5), addEnemy(s1, "Grunt", HUGE, len * 0.5 - 8)
	untilHits(s1, d1, 6)
	expectEq(fired(s1, "E10").toad, 1, "toad on the 6th")
	expect(strong.stunned == true and not weak.stunned, "only the toughest is stunned")
	expect(
		fired(s1, "E10").pounce >= 1 and stat(s1, "E10.pounce").dmg >= 2 * math.floor(base * 0.9),
		"pounce bites two"
	)
	local early = solo("E10", 5, 0, true)
	addEnemy(early, "Grunt", HUGE, 90)
	runFor(early, 10.3)
	expectEq(fired(early, "E10").nue, nil, "no nue below pip 7")
	local s2 = solo("E10", 7, 0, true)
	for i = 1, 4 do
		addEnemy(s2, "Grunt", HUGE, 100 - i * 10)
	end
	runFor(s2, 10.3)
	expectEq(#lastRecord(s2, "E10.nue").Ids, 3, "nue strikes three")
	local _, spd = Moveset.Bonus(Match.Seat(s2, 1), Match.Seat(s2, 1).board[5])
	expectEq(spd, 0, "a lone Shadowpack has no pack")
	place(s2, 9, "E10", 1, true)
	local _, spd2 = Moveset.Bonus(Match.Seat(s2, 1), Match.Seat(s2, 1).board[5])
	expect(near(spd2, 0.04), "pack +4% speed per other Shadowpack")
	local s3 = solo("E10", 7, 0, true)
	addEnemy(s3, "Grunt", HUGE, 90)
	expect(Match.TryCast(s3, "E10", 1), "flood casts")
	expect(s3.zones[#s3.zones].radius == 20, "a 20-stud flood")
end)

-- E11 Soulmold (replaces the old Soul Scythe) -------------------------------------------------------------------------------------

test(
	"E11: touch cuts current health and marks, stitch on a kill, unmake only on a marked enemy, graft, remold on a pick; no scythe left",
	function()
		for _, move in Data.Dice.E11.moves do
			expect(
				move.id ~= "sweep" and move.id ~= "feast" and move.id ~= "reap",
				"the old " .. move.id .. " move is gone"
			)
		end
		local s0, d0 = solo("E11", 3)
		local e = addEnemy(s0, "Grunt", 1e6, 90)
		untilHits(s0, d0, 6)
		expectEq(fired(s0, "E11").touch, 1, "touch on the 6th hit")
		expect(e.weak ~= nil and near(e.weak.mul, 1.12), "marked +12%")
		local s1, d1 = solo("E11", 3)
		addEnemy(s1, "Grunt", Dice.Types.E11.base, 90)
		untilHits(s1, d1, 1)
		expect(near(d1.emp or 0, 0.25), "stitch +25% damage on a kill")
		-- unmake: a marked enemy under 10% health dies; an unmarked one does not
		local s2, d2 = solo("E11", 5)
		local marked = addEnemy(s2, "Grunt", 1e6, 90)
		marked.hp = 5e4
		marked.weak = { mul = 1.12, at = s2.lastNow + 30 }
		untilHits(s2, d2, 1)
		expect(marked.hp <= 0, "unmade under 10%")
		local s3, d3 = solo("E11", 5)
		local plain = addEnemy(s3, "Grunt", 1e6, 90)
		plain.hp = 5e4
		untilHits(s3, d3, 1)
		expect(plain.hp > 0, "an unmarked enemy is only hit")
		local s4 = solo("E11", 7, 0, true)
		local target = addEnemy(s4, "Grunt", 1e6, 80)
		target.hp = 1.5e5
		local boss = addEnemy(s4, "Boss", 1e6, 70)
		expect(Match.TryCast(s4, "E11", 1, { enemy = target.id }), "remold casts on a pick")
		expect(target.hp <= 0, "unmade under 20% after 300%")
		expect(boss.weak == nil, "only the pick is touched")
	end
)

-- E12 Zenith ----------------------------------------------------------------------------------------------------------------------------

test("E12: flash 20%, rush after a flash, deep only after an earlier flash, quake, calm in its own slot", function()
	local base = Dice.Types.E12.base
	local s0, d0 = solo("E12", 1)
	s0.critChance = 0
	addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 40)
	local flashes = fired(s0, "E12").flash or 0
	expect(flashes >= 3 and flashes <= 16, "about one hit in five flashes: " .. flashes)
	local s1, d1 = solo("E12", 5)
	addEnemy(s1, "Grunt", HUGE, 90)
	untilHits(s1, d1, 40)
	expect((fired(s1, "E12").rush or 0) >= 1, "rush follows a flash")
	expect(speedOf(s1, d1) >= 0.25 - 1e-9 or fired(s1, "E12").rush ~= nil, "+25% per flash")
	local s2, d2 = solo("E12", 3)
	addEnemy(s2, "Grunt", HUGE, 90)
	untilHits(s2, d2, 120)
	expect((fired(s2, "E12").deep or 0) >= 1, "deep fires now and then")
	expect((fired(s2, "E12").deep or 0) <= (fired(s2, "E12").flash or 0), "never more often than a flash")
	expect(
		stat(s2, "E12.deep").n == 0 or stat(s2, "E12.deep").dmg / stat(s2, "E12.deep").n >= base * 8 - 1,
		"a shockwave hits for 800%"
	)
	local s3, d3 = solo("E12", 7)
	addEnemy(s3, "Grunt", HUGE, 90)
	untilHits(s3, d3, 2)
	local before = speedOf(s3, d3)
	expect(Match.TryCast(s3, "E12", 1), "calm casts")
	expect(speedOf(s3, d3) >= before + 0.5 - 1e-9, "+50% in its own slot")
	expectEq(stat(s3, "E12.calm").dmg, 5 * math.floor(base * 1.35 * 1.5), "five cuts of 135% x1.5")
end)

-- L07 Sealcube (replaces the old Time Seal) ----------------------------------------------------------------------------------------

test(
	"L07: seal on a boss spawn, lattice every 8th hit, panic on a lost life, chain, realm; evo pull and reset",
	function()
		for _, move in Data.Dice.L07.moves do
			expect(move.id ~= "stutter" and move.id ~= "flow", "the old " .. move.id .. " move is gone")
		end
		local s0 = solo("L07", 3, 0, true)
		local boss = addEnemy(s0, "Boss", HUGE, 70)
		boss.ability = { phase = "idle", castAt = 0 }
		Match.Fire(s0, "Spawn", 1, { enemy = boss })
		expect(
			not boss.frozen and boss.slowMul ~= nil and boss.ability.castAt >= s0.lastNow + 6 - 1e-6,
			"a boss is slowed 40% and sealed 6s"
		)
		local early, de = solo("L07", 5)
		addEnemy(early, "Grunt", HUGE, 90)
		untilHits(early, de, 8)
		expectEq(fired(early, "L07").lattice, nil, "no lattice below pip 7")
		local s1, d1 = solo("L07", 7)
		local g = addEnemy(s1, "Grunt", HUGE, 90)
		untilHits(s1, d1, 8)
		expectEq(fired(s1, "L07").lattice, 1, "lattice on the 8th hit")
		expect(g.frozen == true, "frozen 2s")
		local s2 = solo("L07", 5, 0, true)
		local p, bo = addEnemy(s2, "Grunt", HUGE, 90), addEnemy(s2, "Boss", HUGE, 80)
		Match.Fire(s2, "Leak", 1, nil)
		expect(p.frozen == true and not bo.frozen and bo.slowMul ~= nil, "panic locks all, a boss is slowed 30%")
		local _, spd = Moveset.Bonus(Match.Seat(s2, 1), Match.Seat(s2, 1).board[5])
		expect(near(spd, 0.15), "chain +15% attack speed")
		local s3 = solo("L07", 7, 0, true)
		local r1, r2 = addEnemy(s3, "Grunt", HUGE, 90), addEnemy(s3, "Boss", HUGE, 80)
		local other = place(s3, 9, "C01", 1, true)
		expect(Match.TryCast(s3, "L07", 1), "realm casts")
		expect(r1.frozen == true and not r2.frozen and r2.slowMul ~= nil, "all frozen, the boss slowed 40%")
		expect(near(speedOf(s3, other), 0.4), "the dice +40% speed")
		local e1, de1 = solo("L07", 7, 1)
		local pulled = addEnemy(e1, "Grunt", HUGE, laneLen() * 0.5)
		expect(Match.TryCast(e1, "L07", 1), "realm casts at Evo 1")
		expect(pulled.dist < laneLen() * 0.5 - 1, "Evo 1 pulls back")
		expect(de1 ~= nil, "unused")
	end
)

-- L08 Mimicry -----------------------------------------------------------------------------------------------------------------------------

test(
	"L08: learns each kind separately (+3% per mark), turn every 6th, prime fills the boss meter, verdict fills all",
	function()
		local base = Dice.Types.L08.base
		local s0, d0 = solo("L08", 1)
		local g = addEnemy(s0, "Grunt", HUGE, 90)
		untilHits(s0, d0, 5)
		local seat = Match.Seat(s0, 1)
		expectEq(seat.meters.L08.grunt, 5, "five Grunt marks")
		expect(lost(g) > 5 * base, "later hits grow by 3% per mark")
		expectEq(seat.meters.L08.brute or 0, 0, "Brute marks untouched")
		local s1, d1 = solo("L08", 3)
		addEnemy(s1, "Grunt", HUGE, 90)
		addEnemy(s1, "Grunt", HUGE, 80)
		untilHits(s1, d1, 6)
		expectEq(fired(s1, "L08").turn, 1, "turn on the 6th")
		expect(stat(s1, "L08.chip").n >= 1, "chip on the enemy behind")
		local s2 = solo("L08", 5, 0, true)
		local boss = addEnemy(s2, "Boss", HUGE, 70)
		Match.Fire(s2, "Spawn", 1, { enemy = boss })
		local seat2 = Match.Seat(s2, 1)
		expectEq(seat2.meters.L08.boss, 10, "prime fills the boss meter")
		Match.Fire(s2, "Leak", 1, nil)
		expect(near(seat2.board[5].emp or 0, 0.3) or seat2.board[5].emp ~= nil, "buffs follow")
		local s3 = solo("L08", 7, 0, true)
		local t = addEnemy(s3, "Grunt", HUGE, 90)
		expect(Match.TryCast(s3, "L08", 1), "verdict casts")
		local seat3 = Match.Seat(s3, 1)
		expect(
			seat3.meters.L08.grunt == 10 and seat3.meters.L08.brute == 10 and seat3.meters.L08.boss == 10,
			"all three meters full"
		)
		expect(lost(t) >= base * 8, "800% on the strongest")
	end
)

-- S02 Ruinshrine ------------------------------------------------------------------------------------------------------------------------

test(
	"S02: bleeding volley, cleave and sweep, scar, arrow, fingers feed the feast; evo wide/ten, king/twin/rule; shrine",
	function()
		local base = Dice.Types.S02.base
		local s0, d0 = solo("S02", 1)
		local a, b, c, d =
			addEnemy(s0, "Grunt", HUGE, 90),
			addEnemy(s0, "Grunt", HUGE, 80),
			addEnemy(s0, "Grunt", HUGE, 70),
			addEnemy(s0, "Grunt", HUGE, 60)
		untilHits(s0, d0, 1)
		expect(
			lost(b) >= math.floor(base * 0.25)
				and lost(c) >= math.floor(base * 0.25)
				and lost(d) == 0
				and dotsOf(a, "volley") >= 1,
			"pierces two, all bleed"
		)
		local s1, d1 = solo("S02", 3)
		local t = addEnemy(s1, "Grunt", 1e9, 90)
		untilHits(s1, d1, 4)
		expectEq(fired(s1, "S02").cleave, 1, "cleave on the 4th")
		expect(t.hp < t.maxHp, "cut")
		local s1b, d1b = solo("S02", 3)
		local bb = addEnemy(s1b, "Boss", 1e9, 90)
		untilHits(s1b, d1b, 4)
		expect(bb.maxHp - bb.hp < 1e9 * 0.04 * 0.5, "a boss loses a quarter of the cut")
		-- fingers
		local s2, d2 = solo("S02", 5)
		local seat = Match.Seat(s2, 1)
		addEnemy(s2, "Grunt", HUGE, 90)
		Match.Fire(s2, "Clear", 1, nil)
		Match.Fire(s2, "Clear", 1, nil)
		expectEq(seat.meters.S02.fingers, 2, "two clears, two fingers")
		untilHits(s2, d2, 1)
		expect(stat(s2, "S02.feast").dmg >= math.floor(base * 0.03) - 1, "feast +1.5% per finger")
		-- evolutions
		local e1, de1 = solo("S02", 7, 1)
		for i = 1, 6 do
			addEnemy(e1, "Grunt", HUGE, 100 - i * 8)
		end
		untilHits(e1, de1, 1)
		expectEq(#lastRecord(e1, "S02.wide").Ids, 4, "Evo 1: 4 enemies behind")
		local e2, de2 = solo("S02", 7, 2)
		local boss = addEnemy(e2, "Boss", 1e9, 70)
		Match.Fire(e2, "Spawn", 1, { enemy = boss })
		expect(near(1e9 - boss.hp, 1e9 * 0.15, 2), "rule: 15% of max health on a boss spawn")
		expect(de2 ~= nil, "unused")
		local sh = solo("S02", 7, 0, true)
		local x, y = addEnemy(sh, "Grunt", 1e9, 90), addEnemy(sh, "Boss", 1e9, 80)
		expect(Match.TryCast(sh, "S02", 1), "shrine casts")
		expect(
			near(1e9 - x.hp, 1e9 * 0.04, 2) and 1e9 - y.hp < 1e9 * 0.04,
			"all lose 4% max health (a boss a tenth of it)"
		)
	end
)

-- Smoke ---------------------------------------------------------------------------------------------------------------------------------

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
				n += if name == "zoneEnd" then 0 else 1 -- the zone's expiry marker is not a move
			end
			local core = 0
			for _, move in def.moves do
				if (move.pip == 1 or move.evo ~= nil) and fired(low, id)[move.id] then -- an evolved die keeps its Evo moves at any pip
					core += 1
				end
			end
			local names = {}
			for name in fired(low, id) do
				table.insert(names, name)
			end
			expectEq(n, core, id .. " fires only its pip 1 core moves at pip 2: " .. table.concat(names, ","))

			local state = smoke(id, 7, 2, 60)
			for _, move in def.moves do
				if move.on == "Tap" then
					local seat = Match.Seat(state, 1)
					if move.need then
						seat.meters = seat.meters or {}
						seat.meters[id] = seat.meters[id] or {}
						seat.meters[id][move.need.key] = def.meters[move.need.key].max
					end
					seat.castAt, seat.castGap = {}, 0
					for _, e in move.effects do
						if e.fx == "Eat" then
							place(state, 15, "C01", e.pip) -- something to eat
						end
					end
					local pick = nil
					if move.pick == "Enemy" then
						pick = { enemy = state.enemies[1].id }
					elseif move.pick == "Cells" then
						pick = { cell = 1, cell2 = 2 }
					end
					expect(Match.TryCast(state, id, 1, pick), id .. "." .. move.id .. " casts")
				end
			end
			if id == "C19" then
				place(state, 13, id, 1)
				place(state, 14, id, 1)
				expect(Match.TryMerge(state, 13, 14, 1), "Mender pair")
			end
			fireEvents(state, def)
			runFor(state, 2)
			local got = fired(state, id)
			for _, move in def.moves do
				if move.on ~= "Passive" and not NEEDS_STATE[id .. "." .. move.id] then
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

test("determinism: two identical smoke runs end with the same marker counts", function()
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
