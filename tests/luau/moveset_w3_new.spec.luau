-- World 3 movesets (docs/DICE_MOVESETS_W3_NEW.md): validation, text rules, triggers and numbers on Match.Step scenarios, edge cases, determinism.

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

local IDS = { "C11", "C12", "C13", "R09", "R10", "R11", "R12", "E08", "E09", "L05", "L06", "M03", "S01" }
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

-- rows that need a state the smoke scenario cannot give (a Brute kill, a tagged kill); each has its own test
local NEEDS_STATE = { ["E09.rush"] = true, ["C13.scribe"] = true }

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

local function speedOf(state, die): number
	return Moveset.Speed(die, state.lastNow)
end

-- Data and text ---------------------------------------------------------------------------------------------------------------------

test(
	"the thirteen entries validate (and so does every other entry), with rows at pip 3, 5 and 7 and one Tap at most",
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

test("pip rows come from the data: numbers, word limits, original wording (shards, no franchise words)", function()
	local EVO = { L05 = 1, L06 = 1, M03 = 2, S01 = 2 }
	local BANNED =
		{ "tablet", "okarun", "momo", "turbo", "granny", "evil eye", "serpo", "vamola", "dandadan", "kaiju", "yokai" }
	for _, id in IDS do
		local e = PipAbilities.Dice[id]
		expect(e.legacy == nil, id .. " is not a legacy row")
		expectEq(e.base, Dice.Types[id].description, id .. " base is the Dice description")
		expect(digits(e.base), id .. " base shows a number")
		local keys = { "pip3", "pip5", "pip7" }
		for stage = 1, EVO[id] or 0 do
			table.insert(keys, "evo" .. stage)
		end
		for _, key in keys do
			expectEq(e.Source[key], "data", id .. "." .. key .. " is generated from the data")
			expect(digits(e[key]) and PipText.words(e[key]) <= 30, id .. "." .. key .. ": " .. e[key])
			expect(not e[key]:find("%.%."), id .. "." .. key .. " has a doubled full stop")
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
			expect(
				move.on == "Passive" or id == "E09" and move.id == "rush" or digits(line),
				id .. "." .. move.id .. " shows a number: " .. line
			)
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

test("Config patches: descriptions without the old inflated numbers, E09 keeps the Epic anchor", function()
	local T = Dice.Types
	expect(T.E09.base == 7280 and T.E09.rate == 0.40, "Snapfist: 7280 at 0.40/s")
	expect(near(T.E09.base * T.E09.rate, 2912), "Snapfist DPS stays 2912")
	expect(T.R10.description:find("^Gaze 100%%") ~= nil and not T.R10.description:find("130"), "Maleye: 100%, no 130%")
	expect(T.R11.description:find("^Note 100%%") ~= nil, "Bassline: 100%")
	expect(T.R12.description:find("55%%") ~= nil, "Brolly: 55% to the next")
	expect(T.L05.description:find("100%%") ~= nil and not T.L05.description:find("130"), "Gigabot: 100% / 30%")
	expect(T.S01.description:find("^Beam 100%%") ~= nil, "Abductor: 100%")
	expect(T.M03.description:find("Every 12th hit") ~= nil, "Hellrush: the crit is on the 12th hit")
	expect(T.E08.description:find("50%%") ~= nil, "Dissonance: ghosts strike for 50%")
	expect(T.C11.base == 150 and T.C12.base == 150 and T.C13.base == 130, "Commons keep their bases")
	expect(
		T.R09.base == 500 and T.L05.base == 16000 and T.M03.base == 26000 and T.S01.base == 48000,
		"other cores kept"
	)
end)

-- Engine facts of this batch --------------------------------------------------------------------------------------------------------

test("Haste slots: a named slot keeps its own stacks and timer next to the default one", function()
	local s, d = solo("C11", 5)
	addEnemy(s, "Grunt", HUGE, 90)
	untilHits(s, d, 2)
	local stacks = speedOf(s, d)
	expect(near(stacks, 0.08), "two hits, +4% each: " .. stacks)
	Match.Fire(s, "Leak", 1, { enemy = s.enemies[1] })
	expect(near(speedOf(s, d), stacks + 0.5), "the lost-life burst adds +50% on top of the stacks")
	untilHits(s, d, 3)
	expect(speedOf(s, d) >= 0.12 + 0.5 - 1e-6, "the next hit adds its stack and the burst stays: " .. speedOf(s, d))
	-- on an empty lane nothing refreshes the stacks, so the burst runs out on its own 4s timer
	local e = solo("C11", 5, 0, true)
	local de = Match.Seat(e, 1).board[5]
	Match.Fire(e, "Leak", 1, nil)
	expect(near(speedOf(e, de), 0.5), "burst alone")
	runFor(e, 4.5)
	expect(speedOf(e, de) < 1e-9, "the burst ends on its own timer")
end)

-- C11 Hustle ----------------------------------------------------------------------------------------------------------------------------

test(
	"C11: surge stacks, dash every 7th hit, relay on kill, pace, scramble on a lost life, lap every 10s; capstone scales",
	function()
		local base = Dice.Types.C11.base
		local s0, d0 = solo("C11", 1)
		addEnemy(s0, "Grunt", HUGE, 90)
		untilHits(s0, d0, 3)
		expect(near(speedOf(s0, d0), 0.12), "three hits, +12%: " .. speedOf(s0, d0))
		local s1, d1 = solo("C11", 3)
		local line = {}
		for i = 1, 5 do
			line[i] = addEnemy(s1, "Grunt", HUGE, 90 - i * 10)
		end
		untilHits(s1, d1, 7)
		expectEq(fired(s1, "C11").dash, 1, "dash on the 7th hit")
		expectEq(stat(s1, "C11.dash").dmg, 3 * math.floor(base * 0.7), "70% on 3 behind")
		expectEq(lost(line[5]), 0, "only the 3 enemies behind the target")
		-- relay: a kill hands +12% attack speed to the neighbours
		local s2, d2 = solo("C11", 3)
		local mate = place(s2, 4, "C01", 1, true)
		local away = place(s2, 5 + Layout.COLS * 2, "C01", 1, true)
		addEnemy(s2, "Grunt", base, 90)
		untilHits(s2, d2, 1)
		expectEq(fired(s2, "C11").relay, 1, "relay on the kill")
		expect(
			near(speedOf(s2, mate), 0.12) and speedOf(s2, away) == 0,
			"only the neighbour is faster: " .. speedOf(s2, mate) .. " / " .. speedOf(s2, away)
		)
		-- pace and scramble
		local s3, d3 = solo("C11", 5)
		addEnemy(s3, "Grunt", HUGE, 90)
		local _, spd = Moveset.Bonus(Match.Seat(s3, 1), d3)
		expect(near(spd, 0.10), "pace +10% attack speed")
		Match.Fire(s3, "Leak", 1, { enemy = s3.enemies[1] })
		expect(near(speedOf(s3, d3), 0.5), "scramble +50%")
		-- lap and the capstone scales
		local s4 = solo("C11", 7, 0, true)
		local e4 = addEnemy(s4, "Grunt", HUGE, 90)
		runFor(s4, 10.3)
		expectEq(fired(s4, "C11").lap, 1, "lap at 10s")
		expectEq(lost(e4), math.floor(base * 0.9), "90% to every enemy")
		local s5, d5 = solo("C11", 7)
		addEnemy(s5, "Grunt", HUGE, 90)
		untilHits(s5, d5, 1)
		expect(near(speedOf(s5, d5), 0.06), "pip 7: each stack is x1.5 (+6%)")
	end
)

-- C12 Telekin ---------------------------------------------------------------------------------------------------------------------------

test(
	"C12: shove every 5th hit (boss 1%), slam marks, rescue at 75%, snatch the strongest, crush on a chosen enemy",
	function()
		local len, base = laneLen(), Dice.Types.C12.base
		local s0, d0 = solo("C12", 1)
		local grunt = addEnemy(s0, "Grunt", HUGE, len * 0.5)
		untilHits(s0, d0, 5)
		expect(near(grunt.dist, len * 0.5 - len * 0.04, 0.6), "pulled back 4%: " .. grunt.dist)
		local s1, d1 = solo("C12", 1)
		local boss = addEnemy(s1, "Boss", HUGE, len * 0.5)
		untilHits(s1, d1, 5)
		expect(near(boss.dist, len * 0.5 - len * 0.01, 0.6), "a boss 1%: " .. boss.dist)
		-- slam: the target and everything within 6 studs take 70% and +10%
		local s2, d2 = solo("C12", 3)
		local a, b = addEnemy(s2, "Grunt", HUGE, 80), addEnemy(s2, "Grunt", HUGE, 76)
		local c = addEnemy(s2, "Grunt", HUGE, 40)
		untilHits(s2, d2, 4)
		expectEq(fired(s2, "C12").slam, 1, "slam on the 4th hit")
		expectEq(stat(s2, "C12.slam").dmg, 2 * math.floor(base * 0.7), "the target and its neighbour")
		expect(a.weak ~= nil and b.weak ~= nil and near(a.weak.mul, 1.10), "both marked +10%")
		expect(c.weak == nil and lost(c) == 0, "the far one is untouched")
		-- rescue at 75%, never a boss
		local s3 = solo("C12", 3, 0, true)
		local g3 = addEnemy(s3, "Grunt", HUGE, len * 0.76)
		runFor(s3, 0.3)
		expect(near(g3.dist, len * 0.76 - len * 0.06, 0.2), "the grunt is pulled back 6%: " .. g3.dist)
		local s3b = solo("C12", 3, 0, true)
		local b3 = addEnemy(s3b, "Boss", HUGE, len * 0.76)
		runFor(s3b, 0.3)
		expect(b3.dist >= len * 0.76 - 0.01, "a boss is not pulled: " .. b3.dist)
		-- snatch: every 8s the strongest is pulled back and hit for 150%
		local s4 = solo("C12", 5, 0, true)
		local weak, strong = addEnemy(s4, "Grunt", 5e11, 90), addEnemy(s4, "Grunt", HUGE, 60)
		runFor(s4, 8.3)
		expectEq(fired(s4, "C12").snatch, 1, "snatch at 8s")
		expect(
			strong.dist < 60 - len * 0.1 and lost(strong) >= math.floor(base * 1.5) - 2 and lost(weak) == 0,
			"the strongest only"
		)
		-- crush: a Tap on a chosen enemy
		local s5 = solo("C12", 7, 0, true)
		local target, other = addEnemy(s5, "Grunt", HUGE, 70), addEnemy(s5, "Grunt", HUGE, 66)
		local bad, code = Match.TryCast(s5, "C12", 1, { enemy = 99999 })
		expect(bad == false, "an invalid pick is refused: " .. tostring(code))
		expect(Match.TryCast(s5, "C12", 1, { enemy = target.id }), "crush casts on a chosen enemy")
		expect(target.stunned == true, "stunned 1.5s")
		runFor(s5, 1.2)
		expect(
			lost(target) >= base * 5 and lost(other) > 0 and lost(other) < base * 2,
			"500% on the pick, the blast on the next"
		)
	end
)

-- C13 Paper Tag -------------------------------------------------------------------------------------------------------------------------

test("C13: tag every hit, scatter every 4th, scribe only on a kill of an ALREADY tagged enemy, seal, rain", function()
	local base = Dice.Types.C13.base
	local s0, d0 = solo("C13", 1)
	local e0 = addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 1)
	expect(e0.weak ~= nil and near(e0.weak.mul, 1.08), "tagged +8%")
	local s1, d1 = solo("C13", 3)
	local a, b, c = addEnemy(s1, "Grunt", HUGE, 90), addEnemy(s1, "Grunt", HUGE, 84), addEnemy(s1, "Grunt", HUGE, 78)
	untilHits(s1, d1, 4)
	expectEq(fired(s1, "C13").scatter, 1, "scatter on the 4th hit")
	expect(b.weak ~= nil and c.weak ~= nil and lost(b) == math.floor(base * 0.5), "two chained enemies tagged, 50%")
	expect(lost(a) >= 4 * base, "the target took four hits")
	-- scribe: no haste when the killing hit is the first (not yet tagged), haste when an earlier hit tagged it
	local s2, d2 = solo("C13", 3)
	addEnemy(s2, "Grunt", base, 90)
	untilHits(s2, d2, 1)
	expectEq(fired(s2, "C13").scribe, nil, "an untagged kill gives no haste")
	local s3, d3 = solo("C13", 3)
	addEnemy(s3, "Grunt", base * 2, 90)
	untilHits(s3, d3, 2)
	expectEq(fired(s3, "C13").scribe, 1, "killing a tagged enemy")
	expect(near(speedOf(s3, d3), 0.15), "+15% attack speed")
	-- seal on a boss spawn, from pip 7
	local early = solo("C13", 5, 0, true)
	local eb = addEnemy(early, "Boss", HUGE, 70)
	Match.Fire(early, "Spawn", 1, { enemy = eb })
	expect(eb.weak == nil, "no seal below pip 7")
	local s4 = solo("C13", 7, 0, true)
	local boss = addEnemy(s4, "Boss", HUGE, 70)
	boss.ability = { phase = "idle", castAt = 0 }
	Match.Fire(s4, "Spawn", 1, { enemy = boss })
	expect(boss.ability.castAt >= s4.lastNow + 5 - 1e-6 and near(boss.weak.mul, 1.15), "sealed 5s and +15%")
	-- rain
	local s5 = solo("C13", 7, 0, true)
	local t1, t2 = addEnemy(s5, "Grunt", HUGE, 70), addEnemy(s5, "Grunt", HUGE, 60)
	expect(Match.TryCast(s5, "C13", 1), "rain casts")
	expect(near(t1.weak.mul, 1.3) and near(t2.weak.mul, 1.3), "every enemy +30%")
	expectEq(stat(s5, "C13.rain").dmg, 2 * math.floor(base * 0.35 * 1.5), "35% x1.5 (capstone) to all")
end)

-- R09 Silkflip --------------------------------------------------------------------------------------------------------------------------

test("R09: whip chain, flip every 4th attack, bind every 7th, knot links three, agile, ballet", function()
	local base = Dice.Types.R09.base
	local s0, d0 = solo("R09", 1)
	local a, b, c = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80), addEnemy(s0, "Grunt", HUGE, 70)
	untilHits(s0, d0, 1)
	expect(lost(a) == base and lost(b) == math.floor(base * 0.6) and lost(c) == 0, "whip: 100% and 60% to one more")
	local s1, d1 = solo("R09", 3)
	for i = 1, 5 do
		addEnemy(s1, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s1, d1, 4)
	expectEq(fired(s1, "R09").flip, 1, "flip on the 4th attack")
	expectEq(stat(s1, "R09.flip").dmg, 3 * math.floor(base * 0.8), "80% on 3 behind")
	local s2, d2 = solo("R09", 3)
	local front = addEnemy(s2, "Grunt", HUGE, 90)
	untilHits(s2, d2, 7)
	expect(front.frozen == true, "bind freezes the target")
	local s2b, d2b = solo("R09", 3)
	local bb = addEnemy(s2b, "Boss", HUGE, 90)
	untilHits(s2b, d2b, 7)
	expect(not bb.frozen and bb.slowMul ~= nil, "a boss is slowed, not frozen")
	-- knot
	local early, de = solo("R09", 5)
	addEnemy(early, "Grunt", HUGE, 90)
	untilHits(early, de, 5)
	expectEq(fired(early, "R09").knot, nil, "no knot below pip 7")
	local s3, d3 = solo("R09", 7)
	local k = {}
	for i = 1, 4 do
		k[i] = addEnemy(s3, "Grunt", HUGE, 95 - i * 10)
	end
	untilHits(s3, d3, 5)
	expectEq(fired(s3, "R09").knot, 1, "knot on the 5th hit")
	local linked = 0
	for _, e in k do
		linked += if e.mvLink ~= nil then 1 else 0
	end
	expectEq(linked, 3, "three enemies linked")
	local _, spd = Moveset.Bonus(Match.Seat(s3, 1), d3)
	expect(near(spd, 0.12), "agile +12% attack speed")
	-- ballet
	local s4 = solo("R09", 7, 0, true)
	addEnemy(s4, "Grunt", HUGE, 90)
	addEnemy(s4, "Grunt", HUGE, 80)
	expect(Match.TryCast(s4, "R09", 1), "ballet casts")
	expectEq(stat(s4, "R09.ballet").dmg, 7 * math.floor(base * 0.85 * 1.5), "seven strikes of 85% x1.5")
end)

-- R10 Maleye ----------------------------------------------------------------------------------------------------------------------------

test("R10: stacked gaze, scald on a burning enemy, steam burns the blast, grudge keeps its store, omen", function()
	local base = Dice.Types.R10.base
	local s0, d0 = solo("R10", 1)
	local e0 = addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 4)
	expect(e0.curse ~= nil and e0.curse.n == 3 and near(e0.curse.amount, 0.08), "three stacks of +8%")
	-- scald: +40% on a burning target
	local s1, d1 = solo("R10", 3)
	local burning = addEnemy(s1, "Grunt", HUGE, 90)
	burning.dots = { test = { dps = 0, endsAt = math.huge, burn = true } }
	untilHits(s1, d1, 1)
	expectEq(stat(s1, "R10.scald").dmg, math.floor(base * 0.4), "scald 40%")
	-- steam: every 6th hit blasts 8 studs and burns what it hit
	local s2, d2 = solo("R10", 3)
	local x, y, z = addEnemy(s2, "Grunt", HUGE, 80), addEnemy(s2, "Grunt", HUGE, 76), addEnemy(s2, "Grunt", HUGE, 30)
	untilHits(s2, d2, 6)
	expectEq(fired(s2, "R10").steam, 1, "steam on the 6th hit")
	expect(
		dotsOf(x, "steam", "burn") == 1 and dotsOf(y, "steam", "burn") == 1 and dotsOf(z, "steam") == 0,
		"burn on the blast only"
	)
	-- grudge on an enemy that already carries a gaze curse keeps the larger store
	local early = solo("R10", 5, 0, true)
	addEnemy(early, "Grunt", HUGE, 70)
	runFor(early, 8.3)
	expectEq(fired(early, "R10").grudge, nil, "no grudge below pip 7")
	local s3 = solo("R10", 7, 0, true)
	local strong = addEnemy(s3, "Grunt", HUGE, 70)
	strong.curse = { n = 1, amount = 0.08, at = s3.lastNow + 30, store = 0, stored = 0 }
	runFor(s3, 8.3)
	expectEq(fired(s3, "R10").grudge, 1, "grudge at 8s")
	expect(strong.curse.store == 0.5 and strong.curse.amount == 0.15, "store 50% and +15% after the grudge")
	-- omen
	local s4 = solo("R10", 7, 0, true)
	local big, small = addEnemy(s4, "Grunt", HUGE, 70), addEnemy(s4, "Grunt", 5e11, 60)
	expect(Match.TryCast(s4, "R10", 1), "omen casts")
	expect(
		lost(big) == 3 * base * 1.5 and big.curse.store == 0.4 and near(big.curse.amount, 0.5),
		"300% on the strongest, +50%, 40% returns: "
			.. lost(big)
			.. " "
			.. tostring(big.curse and big.curse.store)
			.. " "
			.. tostring(big.curse and big.curse.amount)
	)
	expect(small.curse == nil, "only the strongest")
end)

-- R11 Bassline --------------------------------------------------------------------------------------------------------------------------

test("R11: heavy note every 4th shot, gravity well, weight, crescendo on spawn, rhythm, finale", function()
	local base = Dice.Types.R11.base
	local s0, d0 = solo("R11", 1)
	local a, b = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 86)
	addEnemy(s0, "Grunt", HUGE, 20)
	untilHits(s0, d0, 4)
	expectEq(fired(s0, "R11").heavy, 1, "heavy on the 4th shot")
	expect(
		lost(b) == 3 * 0 + math.floor(base * 0.7) and a.slowMul ~= nil and b.slowMul ~= nil,
		"70% in 8 studs and slowed"
	)
	-- weight on a slowed enemy
	local s1, d1 = solo("R11", 3)
	local w = addEnemy(s1, "Grunt", HUGE, 90)
	untilHits(s1, d1, 5)
	expect(w.weak ~= nil and near(w.weak.mul, 1.12), "a hit on a slowed enemy: +12%")
	-- well
	local s2 = solo("R11", 3, 0, true)
	addEnemy(s2, "Grunt", HUGE, 90)
	runFor(s2, 8.3)
	expect(#(s2.zones or {}) == 1 and s2.zones[1].radius == 9, "a 9-stud field")
	-- crescendo: every spawn is slowed
	local s3 = solo("R11", 5, 0, true)
	local g = addEnemy(s3, "Grunt", HUGE, 10)
	Match.Fire(s3, "Spawn", 1, { enemy = g })
	expect(g.slowMul ~= nil, "slowed on spawn")
	local other = place(s3, 4, "C01", 1, true)
	local offRow = place(s3, 5 + Layout.COLS, "C01", 1, true)
	local seat = Match.Seat(s3, 1)
	expect(
		near(select(2, Moveset.Bonus(seat, other)), 0.10) and select(2, Moveset.Bonus(seat, offRow)) == 0,
		"rhythm: its row only: "
			.. select(2, Moveset.Bonus(seat, other))
			.. " / "
			.. select(2, Moveset.Bonus(seat, offRow))
	)
	-- finale
	local s4 = solo("R11", 7, 0, true)
	local grunt, boss = addEnemy(s4, "Grunt", HUGE, 90), addEnemy(s4, "Boss", HUGE, 80)
	expect(Match.TryCast(s4, "R11", 1), "finale casts")
	expect(grunt.frozen == true and not boss.frozen and boss.slowMul ~= nil, "frozen all but the boss, which is slowed")
	expectEq(lost(grunt), 2 * base, "200% to all")
end)

-- R12 Brolly ----------------------------------------------------------------------------------------------------------------------------

test("R12: throw pierces one, skewer three, the umbrella returns on a kill, shelter, canopy, ghosts", function()
	local base = Dice.Types.R12.base
	local s0, d0 = solo("R12", 1)
	local a, b = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80)
	untilHits(s0, d0, 1)
	expect(lost(a) == base and lost(b) == math.floor(base * 0.55), "100% and 55% to the next")
	local early, de = solo("R12", 5)
	addEnemy(early, "Grunt", HUGE, 90)
	untilHits(early, de, 4)
	expectEq(fired(early, "R12").skewer, nil, "no skewer below pip 7")
	local s1, d1 = solo("R12", 7)
	for i = 1, 5 do
		addEnemy(s1, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s1, d1, 4)
	expectEq(stat(s1, "R12.skewer").dmg, 3 * math.floor(base * 1.5), "150% on 3 behind")
	local s2, d2 = solo("R12", 3)
	addEnemy(s2, "Grunt", base, 90)
	addEnemy(s2, "Grunt", HUGE, 80)
	untilHits(s2, d2, 1)
	expectEq(stat(s2, "R12.return").dmg, math.floor(base * 0.7), "the umbrella returns for 70%")
	local s3 = solo("R12", 5, 0, true)
	local nei = place(s3, 4, "C01", 1, true)
	Match.Fire(s3, "Wave", nil, nil)
	expect(near(speedOf(s3, nei), 0.2), "shelter +20% attack speed: " .. speedOf(s3, nei))
	local seat = Match.Seat(s3, 1)
	expect(
		near(select(1, Moveset.Bonus(seat, nei)), 0.08),
		"canopy +8% damage for the neighbour: " .. select(1, Moveset.Bonus(seat, nei))
	)
	expect(
		near(Moveset.Vs(seat, seat.board[5], "Brute"), 1.15) and Moveset.Vs(seat, nei, "Brute") == 1,
		"own +15% vs Brutes only"
	)
	local s4 = solo("R12", 7, 0, true)
	for i = 1, 6 do
		addEnemy(s4, "Grunt", HUGE, 100 - i * 8)
	end
	expect(Match.TryCast(s4, "R12", 1), "ghosts casts")
	expectEq(stat(s4, "R12.ghosts").dmg, 5 * math.floor(base * 1.2), "five hits of 120%")
	expectEq(#(s4.zones or {}), 1, "and a rain zone")
end)

-- E08 Dissonance ------------------------------------------------------------------------------------------------------------------------

test(
	"E08: six notes make a recital of six portraits and empty the meter; verse, haunt, duet, encore, finale",
	function()
		local base = Dice.Types.E08.base
		local s0, d0 = solo("E08", 1)
		addEnemy(s0, "Grunt", HUGE, 90)
		untilHits(s0, d0, 6)
		expectEq(fired(s0, "E08").recital, nil, "six hits earn the chord")
		untilHits(s0, d0, 7)
		expectEq(fired(s0, "E08").recital, 1, "the recital strikes on the 7th hit")
		expectEq(stat(s0, "E08.recital").dmg, 6 * math.floor(base * 0.5), "six portraits of 50%")
		expectEq(Match.Seat(s0, 1).meters.E08.note, 1, "the notes reset (then +1 for the hit)")
		-- haunt slows every enemy after a recital
		local s1, d1 = solo("E08", 3)
		addEnemy(s1, "Grunt", HUGE, 90)
		local far = addEnemy(s1, "Grunt", HUGE, 10)
		untilHits(s1, d1, 7)
		expect(far.slowMul ~= nil, "the whole lane is slowed after a recital")
		-- verse (a kill) adds a note
		local sv, dv = solo("E08", 3)
		addEnemy(sv, "Grunt", base, 90)
		untilHits(sv, dv, 1)
		expectEq(Match.Seat(sv, 1).meters.E08.note, 2, "the hit and the kill: two notes")
		-- duet, encore
		local s2 = solo("E08", 5, 0, true)
		local seat = Match.Seat(s2, 1)
		seat.meters = { E08 = { note = 0 } }
		addEnemy(s2, "Grunt", HUGE, 60)
		Match.Fire(s2, "Wave", 1, nil)
		expectEq(seat.meters.E08.note, 2, "duet +2 notes")
		local boss = addEnemy(s2, "Boss", HUGE, 70)
		Match.Fire(s2, "Spawn", 1, { enemy = boss })
		expectEq(seat.meters.E08.note, 2, "no encore below pip 7")
		seat.board[5].pip = 7
		Match.Fire(s2, "Spawn", 1, { enemy = boss })
		expectEq(seat.meters.E08.note, 6, "encore fills the meter")
		expectEq(seat.meters.E08.chord, 1, "and earns the chord")
		-- finale: needs 3 notes, spends them, scales with them
		local s3 = solo("E08", 7, 0, true)
		local e3 = addEnemy(s3, "Grunt", HUGE, 90)
		local ok, code = Match.TryCast(s3, "E08", 1)
		expect(ok == false and code == "NotReady", "needs 3 notes: " .. tostring(code))
		Match.Seat(s3, 1).meters = { E08 = { note = 4 } }
		expect(Match.TryCast(s3, "E08", 1), "finale casts with 4 notes")
		expectEq(lost(e3), math.floor(base * (0.25 * 1.5 + 0.3 * 4)), "25% x1.5 (capstone) plus 30% per note")
		expectEq(Match.Seat(s3, 1).meters.E08.note, 0, "the notes are spent")
		-- pip 7: nine portraits
		local s4, d4 = solo("E08", 7)
		addEnemy(s4, "Grunt", HUGE, 90)
		Match.Seat(s4, 1).meters = { E08 = { note = 5, chord = 1 } }
		untilHits(s4, d4, 1)
		expectEq(#lastRecord(s4, "E08.recital").Ids, 9, "x1.5 portraits at pip 7")
	end
)

-- E09 Snapfist --------------------------------------------------------------------------------------------------------------------------

test("E09: bubble around each punch, burst every 3rd, rush after a Brute, dent, brawn, quake; DPS anchor", function()
	local base = Dice.Types.E09.base
	local s0, d0 = solo("E09", 1)
	local a, near1 = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 87)
	local far = addEnemy(s0, "Grunt", HUGE, 40)
	untilHits(s0, d0, 1)
	expect(
		lost(a) == base and lost(near1) == math.floor(base * 0.2) and lost(far) == 0,
		"punch 100%, bubble 20% in 5 studs"
	)
	local early, de = solo("E09", 5)
	addEnemy(early, "Grunt", HUGE, 90)
	untilHits(early, de, 3)
	expectEq(fired(early, "E09").burst, nil, "no burst below pip 7")
	local s1, d1 = solo("E09", 7)
	local p, q = addEnemy(s1, "Grunt", HUGE, 90), addEnemy(s1, "Grunt", HUGE, 84)
	untilHits(s1, d1, 3)
	expectEq(fired(s1, "E09").burst, 1, "burst on the 3rd punch")
	expect(q.stunned == true and not p.stunned, "the blast stuns what it hit (not the target)")
	local s2, d2 = solo("E09", 3)
	addEnemy(s2, "Brute", base, 90)
	untilHits(s2, d2, 1)
	expectEq(d2.mv.critFor, 0, "killing a Brute arms the next crit")
	local s3, d3 = solo("E09", 5)
	local t3 = addEnemy(s3, "Grunt", HUGE, 90)
	untilHits(s3, d3, 1)
	expect(near(t3.weak.mul, 1.15), "dent +15%")
	local seat = Match.Seat(s3, 1)
	expect(
		near(Moveset.Vs(seat, d3, "Brute"), 1.2) and near(Moveset.Vs(seat, d3, "Boss"), 1.2),
		"brawn +20% vs Brutes and Bosses"
	)
	local s4 = solo("E09", 7, 0, true)
	local front = addEnemy(s4, "Grunt", HUGE, 90)
	expect(Match.TryCast(s4, "E09", 1), "quake casts")
	expectEq(lost(front), math.floor(base * 3.5 * 1.5), "350% x1.5 (capstone) on the front enemy")
	expectEq(#(s4.zones or {}), 1, "and a crater")
	expect(near(Dice.Types.E09.base * Dice.Types.E09.rate, 2912), "the Epic DPS anchor is kept")
end)

-- L05 Gigabot ---------------------------------------------------------------------------------------------------------------------------

test(
	"L05: stomp splash, tremor every 5th hit (no boss knock-back), roar, aftershock, muster, plating; evo missiles; rampage",
	function()
		local len, base = laneLen(), Dice.Types.L05.base
		local s0, d0 = solo("L05", 1)
		local a, b, c =
			addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 82), addEnemy(s0, "Grunt", HUGE, 40)
		untilHits(s0, d0, 1)
		expect(
			lost(a) == base and lost(b) == math.floor(base * 0.3) and lost(c) == 0,
			"100% on the target, 30% within 10 studs"
		)
		local s1, d1 = solo("L05", 3)
		local g = addEnemy(s1, "Grunt", HUGE, len * 0.5)
		local boss = addEnemy(s1, "Boss", HUGE, len * 0.5 - 5)
		untilHits(s1, d1, 5)
		expectEq(fired(s1, "L05").tremor, 1, "tremor on the 5th hit")
		expect(stat(s1, "L05.tremor").dmg == 2 * math.floor(base * 0.6), "60% to all")
		expect(
			g.dist < len * 0.5 - len * 0.03 and near(boss.dist, len * 0.5 - 5, 0.01),
			"the grunt is knocked back, the boss is not"
		)
		local s2 = solo("L05", 3, 0, true)
		local bo = addEnemy(s2, "Boss", HUGE, 60)
		Match.Fire(s2, "Spawn", 1, { enemy = bo })
		expect(bo.slowMul ~= nil, "roar slows a boss")
		-- aftershock, muster, plating
		local s3, d3 = solo("L05", 5)
		addEnemy(s3, "Grunt", base, 90)
		local near3 = addEnemy(s3, "Grunt", HUGE, 86)
		untilHits(s3, d3, 1)
		expect(stat(s3, "L05.aftershock").dmg >= math.floor(base * 0.45), "the corpse quakes for 45%")
		expect(
			lost(near3) >= math.floor(base * 0.3) + math.floor(base * 0.45),
			"the neighbour took stomp and aftershock"
		)
		local early = solo("L05", 5, 0, true)
		local m0 = addEnemy(early, "Grunt", HUGE, 90)
		runFor(early, 20.3)
		expectEq(lost(m0), 0, "no muster below pip 7")
		local s4 = solo("L05", 7, 0, true)
		local m4 = addEnemy(s4, "Grunt", HUGE, 90)
		runFor(s4, 20.3)
		expectEq(lost(m4), math.floor(base * 0.6), "muster hits every enemy for 60% every 20s")
		expect(near(Moveset.Vs(Match.Seat(s4, 1), Match.Seat(s4, 1).board[5], "Boss"), 1.25), "plating +25% vs Bosses")
		-- Evo 1 missiles, rampage
		local e1, de1 = solo("L05", 7, 1)
		addEnemy(e1, "Grunt", HUGE, 90)
		untilHits(e1, de1, 1)
		expectEq(#lastRecord(e1, "L05.missiles").Ids, 3, "three missiles")
		local e0, de0 = solo("L05", 7, 0)
		addEnemy(e0, "Grunt", HUGE, 90)
		untilHits(e0, de0, 1)
		expectEq(fired(e0, "L05").missiles, nil, "no missiles below Evo 1")
		local r = solo("L05", 7, 0, true)
		local rg, rb = addEnemy(r, "Grunt", HUGE, 90), addEnemy(r, "Boss", HUGE, 80)
		expect(Match.TryCast(r, "L05", 1), "rampage casts")
		expect(
			rg.stunned == true and not rb.stunned and lost(rg) == math.floor(base * 2.65 * 1.5),
			"265% x1.5 to all, the grunt is stunned"
		)
		expect(rb.weak ~= nil and near(rb.weak.mul, 1.25) and rg.weak == nil, "bosses take +25%")
	end
)

-- L06 Phantom ---------------------------------------------------------------------------------------------------------------------------

test("L06: echo, slip every 6s, strike every 6th hit, pact boon, evo twin and mate buff, out of body", function()
	local base = Dice.Types.L06.base
	local s0, d0 = solo("L06", 1)
	local a = addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 1)
	expectEq(lost(a), base + math.floor(base * 0.4), "the shot and a 40% echo")
	local s1 = solo("L06", 3, 0, true)
	addEnemy(s1, "Grunt", HUGE, 90)
	local die1 = Match.Seat(s1, 1).board[5]
	runFor(s1, 6.3)
	expect(near(speedOf(s1, die1), 0.5), "slip +50%")
	runFor(s1, 3)
	expect(speedOf(s1, die1) < 1e-9, "for 3s")
	local early, de = solo("L06", 5)
	addEnemy(early, "Grunt", HUGE, 90)
	untilHits(early, de, 6)
	expectEq(fired(early, "L06").strike, nil, "no strike below pip 7")
	local s2, d2 = solo("L06", 7)
	addEnemy(s2, "Grunt", HUGE, 90)
	untilHits(s2, d2, 6)
	local boost = 1 + Moveset.Bonus(Match.Seat(s2, 1), d2)
	expectEq(stat(s2, "L06.strike").dmg, math.floor(math.floor(base * boost) * 3), "a spirit strike of 300%")
	local s3 = solo("L06", 5, 0, true)
	local o = place(s3, 9, "C01", 1, true)
	Match.Fire(s3, "Wave", nil, nil)
	expect(near(speedOf(s3, o), 0.2), "pact: the other dice +20%")
	expect(o.emp == nil, "no damage buff below Evo 1")
	local ev, dev = solo("L06", 7, 1)
	local o2 = place(ev, 9, "C01", 1, true)
	addEnemy(ev, "Grunt", HUGE, 90)
	Match.Fire(ev, "Wave", nil, nil)
	expect(o2.emp ~= nil and o2.emp >= 0.15, "Evo 1: the teammate row also gets +15% damage: " .. tostring(o2.emp))
	untilHits(ev, dev, 1)
	expectEq(
		stat(ev, "L06.twin").n,
		dev.hits,
		"the twin shoots once per hit (a fast evolved die can land two hits in one tick)"
	)
	local one = solo("L06", 1, 0, true)
	addEnemy(one, "Grunt", HUGE, 90)
	local od = Match.Seat(one, 1).board[5]
	expect(Match.TryCast(one, "L06", 1), "out of body casts from pip 1")
	expect(near(speedOf(one, od), 0.2) and near(od.emp, 0.2), "+20% damage and speed")
	local c = solo("L06", 7, 0, true)
	addEnemy(c, "Grunt", HUGE, 90)
	local die = Match.Seat(c, 1).board[5]
	expect(Match.TryCast(c, "L06", 1), "out of body casts")
	expect(near(speedOf(c, die), 0.3) and near(die.emp, 0.3), "+30% damage and speed")
	runFor(c, 6.3)
	expect(speedOf(c, die) >= 0.3 - 1e-9, "slip stacks on top while the window runs: " .. speedOf(c, die))
end)

-- M03 Hellrush --------------------------------------------------------------------------------------------------------------------------

test("M03: stacks, crit on the 12th hit, lane dash, feed, leash, fury, overdrive; evo claws and cross", function()
	local base = Dice.Types.M03.base
	local s0, d0 = solo("M03", 1)
	addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 3)
	expect(near(speedOf(s0, d0), 0.15), "three stacks of +5%: " .. speedOf(s0, d0))
	untilHits(s0, d0, 12)
	expect(fired(s0, "M03").peak == 1 and d0.mv.critFor ~= nil, "the 12th hit arms a crit")
	local early, de = solo("M03", 5)
	addEnemy(early, "Grunt", HUGE, 90)
	untilHits(early, de, 12)
	expectEq(fired(early, "M03").lane, nil, "no lane dash below pip 7")
	local s1, d1 = solo("M03", 7)
	addEnemy(s1, "Grunt", HUGE, 90)
	local b = addEnemy(s1, "Grunt", HUGE, 40)
	untilHits(s1, d1, 12)
	local boost = 1 + Moveset.Bonus(Match.Seat(s1, 1), d1)
	expectEq(stat(s1, "M03.lane").dmg, 2 * math.floor(math.floor(base * boost) * 1.5), "the dash hits all for 150%")
	expect(lost(b) >= math.floor(base * 1.5), "the far enemy was hit too")
	-- feed: a kill is one more stack of the same size
	local s2, d2 = solo("M03", 3)
	addEnemy(s2, "Grunt", base, 90)
	untilHits(s2, d2, 1)
	expect(near(speedOf(s2, d2), 0.10), "hit stack + kill stack, both +5%: " .. speedOf(s2, d2))
	-- leash
	local s3 = solo("M03", 5, 0, true)
	local o = place(s3, 9, "C01", 1, true)
	addEnemy(s3, "Grunt", HUGE, 90)
	runFor(s3, 12.3)
	expectEq(fired(s3, "M03").leash, 1, "leash at 12s")
	expect(near(speedOf(s3, o), 0.2) and Match.Seat(s3, 1).board[5].emp == 0.2, "dice +20% speed, this die +20% damage")
	local _, spd = Moveset.Bonus(Match.Seat(s3, 1), Match.Seat(s3, 1).board[5])
	expect(near(spd, 0.05), "fury +5% attack speed")
	-- overdrive in its own slot
	local s4, d4 = solo("M03", 7)
	addEnemy(s4, "Grunt", HUGE, 90)
	untilHits(s4, d4, 2)
	local before = speedOf(s4, d4)
	expect(Match.TryCast(s4, "M03", 1), "overdrive casts")
	expect(near(speedOf(s4, d4), before + 0.33 * 1.5), "+33% x1.5 (capstone) on top of the stacks")
	untilHits(s4, d4, 4)
	expect(speedOf(s4, d4) >= 0.33 * 1.5 - 1e-9, "and it survives the next hits")
	-- evolutions
	local e1, de1 = solo("M03", 7, 1)
	addEnemy(e1, "Grunt", HUGE, 90)
	addEnemy(e1, "Grunt", HUGE, 80)
	addEnemy(e1, "Grunt", HUGE, 70)
	untilHits(e1, de1, 1)
	expectEq(#lastRecord(e1, "M03.rake").Ids, 2, "Evo 1: claws on 2 behind")
	local e2, de2 = solo("M03", 7, 2)
	local t2 = addEnemy(e2, "Grunt", HUGE, 90)
	untilHits(e2, de2, 1)
	expect(stat(e2, "M03.cross").n == 1 and lost(t2) > base, "Evo 2: a second cross slash")
end)

-- S01 Abductor --------------------------------------------------------------------------------------------------------------------------

test("S01: tug, lift on the 12th hit, beam zone that gathers, warden, tithe, escort, hull; evo rows; abduct", function()
	local len, base = laneLen(), Dice.Types.S01.base
	local s0, d0 = solo("S01", 1)
	local g = addEnemy(s0, "Grunt", HUGE, len * 0.5)
	untilHits(s0, d0, 1)
	expect(near(g.dist, len * 0.5 - len * 0.05, 0.6), "tug 5%: " .. g.dist)
	local sb, db = solo("S01", 1)
	local b = addEnemy(sb, "Boss", HUGE, len * 0.5)
	untilHits(sb, db, 1)
	expect(near(b.dist, len * 0.5 - len * 0.01, 0.6), "a boss 1%: " .. b.dist)
	local s1, d1 = solo("S01", 1)
	local t = addEnemy(s1, "Grunt", HUGE, len * 0.8)
	untilHits(s1, d1, 12)
	expectEq(fired(s1, "S01").lift, 1, "lift on the 12th hit")
	expect(t.dist < len * 0.8 - len * 0.3 and stat(s1, "S01.lift").dmg == 2 * base, "pulled back 30%, +200%")
	local s2 = solo("S01", 3, 0, true)
	local x, y = addEnemy(s2, "Grunt", HUGE, 90), addEnemy(s2, "Grunt", HUGE, 50)
	runFor(s2, 6.3)
	expectEq(#(s2.zones or {}), 1, "the beam zone")
	expect(x.dist - y.dist < 40 - 1, "the lane is gathered together: " .. (x.dist - y.dist))
	local bo = addEnemy(s2, "Boss", HUGE, 70)
	bo.ability = { phase = "idle", castAt = 0 }
	Match.Fire(s2, "Spawn", 1, { enemy = bo })
	expect(bo.ability.castAt >= s2.lastNow + 5 - 1e-6 and near(bo.weak.mul, 1.25), "warden: sealed 5s, +25%")
	-- tithe, escort, hull
	local s3, d3 = solo("S01", 5)
	local mate = place(s3, 9, "C01", 1, true)
	addEnemy(s3, "Grunt", 1, 90)
	addEnemy(s3, "Grunt", HUGE, 80)
	local seat = Match.Seat(s3, 1)
	local mp = seat.mp
	untilHits(s3, d3, 1)
	local c3, c3d = solo("S01", 3)
	place(c3, 9, "C01", 1, true)
	addEnemy(c3, "Grunt", 1, 90)
	addEnemy(c3, "Grunt", HUGE, 80)
	local mp3 = Match.Seat(c3, 1).mp
	untilHits(c3, c3d, 1)
	local extra = (seat.mp - mp) - (Match.Seat(c3, 1).mp - mp3)
	expect(
		near(extra, math.round(0.15 * Formulas.SummonCost(seat.summons)), 1e-6),
		"tithe pays 0.15 of a summon on a kill: "
			.. extra
			.. " fired "
			.. tostring(fired(s3, "S01").tithe)
			.. " mp "
			.. seat.mp
			.. " "
			.. mp
			.. " "
			.. Match.Seat(c3, 1).mp
			.. " "
			.. mp3
	)
	local dmg, spd = Moveset.Bonus(seat, d3)
	expect(near(dmg, 0.2) and near(spd, 0.1), "hull +20% / +10%")
	runFor(s3, 6.5)
	expect(mate.emp == nil, "no escort below pip 7")
	local es = solo("S01", 7, 0, true)
	local em = place(es, 9, "C01", 1, true)
	addEnemy(es, "Grunt", HUGE, 80)
	runFor(es, 6.5)
	expect(em.emp == 0.15, "escort +15% to the teammate row (the own board in Solo)")
	-- evo rows
	local e1, de1 = solo("S01", 7, 1)
	addEnemy(e1, "Grunt", HUGE, 90)
	addEnemy(e1, "Grunt", HUGE, 80)
	untilHits(e1, de1, 1)
	expectEq(#lastRecord(e1, "S01.armada").Ids, 2, "Evo 1: two saucers")
	local e2, de2 = solo("S01", 7, 2)
	addEnemy(e2, "Grunt", HUGE, 90)
	addEnemy(e2, "Grunt", HUGE, 80)
	addEnemy(e2, "Grunt", HUGE, 70)
	untilHits(e2, de2, 1)
	expect(#lastRecord(e2, "S01.descent").Ids >= 3, "Evo 2: the hull hits every enemy")
	-- abduct
	local a = solo("S01", 7, 0, true)
	local ag, ab = addEnemy(a, "Grunt", 1e6, 90), addEnemy(a, "Boss", 1e6, 80)
	expect(Match.TryCast(a, "S01", 1), "abduct casts")
	expect(ag.frozen == true and not ab.frozen, "lifted and held: the grunt frozen, the boss slowed")
	expectEq(lost(ab), 1e6 * 0.04 * 0.5 + math.floor(base * 1.35 * 1.5), "a boss loses 2% max health plus 135% x1.5")
end)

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
					local pick = nil
					if move.pick == "Enemy" then
						pick = { enemy = state.enemies[1].id }
					elseif move.pick == "Cells" then
						pick = { cell = 1, cell2 = 2 }
					end
					expect(Match.TryCast(state, id, 1, pick), id .. "." .. move.id .. " casts")
				end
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
