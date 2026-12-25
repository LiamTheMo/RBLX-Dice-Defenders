-- World 1 leftovers R04 Gate Hound (rewrite of the old wind kit) and S04 Sanguine (docs/DICE_MOVESETS_W1_EXTRA.md): every entry
-- validates, rows show their numbers inside the word limits with original wording, each ability fires at its pip on a small
-- deterministic Match.Step scenario with the documented numbers, bosses get the reduced effect, and edge cases (one enemy, boss only,
-- empty lane) do not crash.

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

local IDS = { "R04", "S04" }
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

-- Data and text ---------------------------------------------------------------------------------------------------------------------

test("R04 and S04 validate (and so does every other entry), with rows at pip 3, 5 and 7 and one Tap at most", function()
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
end)

test("pip rows come from the data: numbers, word limits, original wording, no old wind kit left", function()
	local EVO = { S04 = 2 }
	local BANNED = { "arise", "tablet", "monarch", "domain", "igris", "marshal", "shadow monarch", "gale cut" }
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
		expect(e.pip7:find("^All earlier effects") ~= nil, id .. " pip7 opens with the capstone scale")
		for _, move in Data.Dice[id].moves do
			local line = PipText.line(move, Data.Tags)
			expect(PipText.words(line) <= 14, id .. "." .. move.id .. " is over 14 words: " .. line)
			expect(not line:find("?", 1, true), id .. "." .. move.id .. " has an unfilled placeholder: " .. line)
			expect(move.on == "Passive" or digits(line), id .. "." .. move.id .. " shows a number: " .. line)
			if move.txt then
				expect(not digits(move.txt:gsub("{[^}]*}", "")), id .. "." .. move.id .. " writes a number in its txt")
			end
		end
	end
	for _, old in { "shove", "cyclone", "tornado", "breeze", "tailwind", "squall" } do
		for _, move in Data.Dice.R04.moves do
			expect(move.id ~= old, "the old wind move " .. old .. " is gone")
		end
	end
	expect(PipAbilities.Dice.R04.pip3:find("bite") ~= nil, "R04 reads as the three-head die")
end)

test(
	"neighbouring entries are untouched: R05 R06 R01 R02 keep their rows, S04 is a boss-only Secret with an entry",
	function()
		for _, id in { "R01", "R02", "R05", "R06", "S03" } do
			expect(Data.Dice[id] ~= nil, id .. " keeps its entry")
		end
		expectEq(Dice.Types.S04.rarity, "Secret", "S04 is a Secret")
		expectEq(Balance.BossDice.CourtJester, "S04", "S04 is still the Crimson Knight drop")
		expect(Data.Dice.S04.meters.oath.max == 8, "the oath meter holds 8")
	end
)

-- R04 Gate Hound -------------------------------------------------------------------------------------------------------------------

test("R04 core: three bites on three different enemies when possible; the old wind effects are gone", function()
	local base = Dice.Types.R04.base
	local s, d = solo("R04", 1)
	local a, b, c = addEnemy(s, "Grunt", HUGE, 90), addEnemy(s, "Grunt", HUGE, 70), addEnemy(s, "Grunt", HUGE, 50)
	untilHits(s, d, 1)
	expectEq(lost(a), base, "100% on each")
	expectEq(lost(b), base, "100% on each")
	expectEq(lost(c), base, "100% on each")
	expectEq(next(fired(s, "R04")), nil, "no move fires at pip 1")
	-- a lone enemy takes all three bites
	local s2, d2 = solo("R04", 1)
	local only = addEnemy(s2, "Grunt", HUGE, 90)
	untilHits(s2, d2, 1)
	expectEq(lost(only), base * 3, "three bites on one enemy")
end)

test(
	"R04 triplebite: every 3rd attack bites front, strongest, weakest for 110% and bleeds them; not below pip 3",
	function()
		local base = Dice.Types.R04.base
		local s, d = solo("R04", 3)
		local a, b, c =
			addEnemy(s, "Grunt", HUGE, 90), addEnemy(s, "Grunt", HUGE * 2, 70), addEnemy(s, "Grunt", 5e11, 50)
		untilHits(s, d, 3)
		expectEq(fired(s, "R04").triplebite, 1, "once on the 3rd attack")
		local rec = lastRecord(s, "R04.triplebite")
		expectEq(#rec.Ids, 3, "three bites")
		local seat = Match.Seat(s, 1)
		expectEq(seat.mvStats["R04.triplebite"].dmg, 3 * math.floor(base * 1.1 + 1e-9), "110% each")
		local bleeding = 0
		for _, e in { a, b, c } do
			for key in e.dots or {} do
				if key:find("triplebite") then
					bleeding += 1
				end
			end
		end
		expect(bleeding >= 1, "the bitten enemies bleed")
		runFor(s, 1)
		expect(lost(b) > 0, "the strongest enemy took bites")
		local low, dl = solo("R04", 2)
		addEnemy(low, "Grunt", HUGE, 90)
		untilHits(low, dl, 3)
		expectEq(fired(low, "R04").triplebite, nil, "not at pip 2")
	end
)

test(
	"R04 lockjaw: a crit roots a non-boss once; a boss is never rooted; glare marks a boss on spawn only at pip 5",
	function()
		local s, d = solo("R04", 3)
		s.critChance = 100
		local grunt = addEnemy(s, "Grunt", HUGE, 90)
		local boss = addEnemy(s, "Boss", HUGE, 70)
		untilHits(s, d, 1)
		expect(grunt.rooted == true and grunt.frozen == true, "the crit root freezes a Grunt")
		expect(boss.rooted == nil and not boss.frozen, "a boss is never rooted")
		local firstFreeze = grunt.frozenUntil
		untilHits(s, d, 2)
		expectEq(grunt.frozenUntil, firstFreeze, "rooted once per enemy for life")
		-- glare
		local g = solo("R04", 5, 0, true)
		local bo = addEnemy(g, "Boss", HUGE, 70)
		local gr = addEnemy(g, "Grunt", HUGE, 60)
		Match.Fire(g, "Spawn", 1, { enemy = gr })
		expect(gr.weak == nil, "a Grunt spawn is not glared")
		Match.Fire(g, "Spawn", 1, { enemy = bo })
		expect(bo.weak ~= nil and math.abs(bo.weak.mul - 1.15) < 1e-9, "the boss takes +15%")
		expect(math.abs(bo.weak.at - (g.lastNow + 8)) < 1e-6, "for 8s")
		local g3 = solo("R04", 3, 0, true)
		local b3 = addEnemy(g3, "Boss", HUGE, 70)
		Match.Fire(g3, "Spawn", 1, { enemy = b3 })
		expect(b3.weak == nil, "no glare below pip 5")
	end
)

test("R04 packhowl and ward: kills speed it up (two stacks of 15% for 3s), passive +12% damage at pip 5", function()
	local s, d = solo("R04", 5)
	for i = 1, 3 do
		addEnemy(s, "Grunt", 1, 90 - i * 10)
	end
	addEnemy(s, "Grunt", HUGE, 30)
	untilHits(s, d, 1)
	expectEq(fired(s, "R04").packhowl, 3, "three kills, three procs")
	expect(math.abs(Moveset.Speed(d, s.lastNow) - 0.30) < 1e-9, "stacks twice: +30%, not more")
	expectEq(Moveset.Speed(d, s.lastNow + 4), 0, "ends after 3s")
	local seat = Match.Seat(s, 1)
	expect(math.abs(select(1, Moveset.Bonus(seat, d)) - 0.12) < 1e-9, "ward +12% damage")
	local s3, d3 = solo("R04", 3)
	expectEq(select(1, Moveset.Bonus(Match.Seat(s3, 1), d3)), 0, "no ward below pip 5")
end)

test(
	"R04 capstone: scale 150% / 125% on the earlier rows, fangstorm every 8th attack, hellbite Tap and its auto cast",
	function()
		local base = Dice.Types.R04.base
		local function tripleDmg(pip: number)
			local s, d = solo("R04", pip)
			addEnemy(s, "Grunt", HUGE, 90)
			addEnemy(s, "Grunt", HUGE, 70)
			addEnemy(s, "Grunt", HUGE, 50)
			untilHits(s, d, 3)
			return Match.Seat(s, 1).mvStats["R04.triplebite"].dmg
		end
		local ratio = tripleDmg(7) / tripleDmg(5)
		expect(math.abs(ratio - 1.5) < 0.01, "pip 7 scales triplebite damage x1.5: " .. ratio)
		local s, d = solo("R04", 7)
		for i = 1, 4 do
			addEnemy(s, "Grunt", HUGE, 100 - i * 10)
		end
		untilHits(s, d, 8)
		expectEq(fired(s, "R04").fangstorm, 1, "fangstorm on the 8th attack")
		expectEq(#lastRecord(s, "R04.fangstorm").Ids, 6, "six fangs")
		-- hellbite: 400% x3 and bleed, 40s cooldown
		local t = solo("R04", 7, 0, true)
		for i = 1, 3 do
			addEnemy(t, "Grunt", HUGE, 100 - i * 10)
		end
		expect(Match.TryCast(t, "R04", 1), "hellbite casts")
		expectEq(Match.Seat(t, 1).mvStats["R04.hellbite"].dmg, 3 * base * 4, "3 x 400%")
		local bleeding = 0
		for _, e in t.enemies do
			for key in e.dots or {} do
				bleeding += if key:find("hellbite") then 1 else 0
			end
		end
		expect(bleeding >= 1, "the bitten enemies bleed")
		local ok, code = Match.TryCast(t, "R04", 1)
		expect(not ok and code == "Cooldown", "40s cooldown")
		-- auto cast at 6 enemies
		local au = newState(false, { "R04", "C01", "C02", "C03", "C04" })
		Match.Seat(au, 1).autoUlt = "On"
		place(au, 5, "R04", 7, true)
		for i = 1, 6 do
			addEnemy(au, "Grunt", HUGE, 100 - i * 10)
		end
		runFor(au, 0.3)
		expectEq(fired(au, "R04").hellbite, 1, "auto cast with 6 enemies")
		-- a lone enemy: bites double up, no crash
		local one = solo("R04", 7, 0, true)
		local lone = addEnemy(one, "Grunt", HUGE, 90)
		expect(Match.TryCast(one, "R04", 1) and lost(lone) == 3 * base * 4, "all three heads bite the lone enemy")
		local boss = solo("R04", 7, 0, true)
		addEnemy(boss, "Boss", HUGE, 90)
		expect(Match.TryCast(boss, "R04", 1), "a lone boss takes the bite")
	end
)

-- S04 Sanguine ---------------------------------------------------------------------------------------------------------------------

test("S04 core and oath: the slash pierces 2 for 40%, kills fill the oath up to 8, the meter survives", function()
	local base = Dice.Types.S04.base
	local s, d = solo("S04", 1)
	local a, b, c = addEnemy(s, "Grunt", HUGE, 90), addEnemy(s, "Grunt", HUGE, 80), addEnemy(s, "Grunt", HUGE, 70)
	untilHits(s, d, 1)
	expectEq(lost(a), base, "100% on the front enemy")
	expectEq(lost(b), math.floor(base * 0.4), "40% pierce")
	expectEq(lost(c), math.floor(base * 0.4), "40% pierce")
	-- oath from this die's own kills, capped at 8
	local k, dk = solo("S04", 3)
	addEnemy(k, "Grunt", 1, 90)
	addEnemy(k, "Grunt", HUGE, 60)
	untilHits(k, dk, 1)
	expectEq(Match.Seat(k, 1).meters.S04.oath, 1, "one kill, one oath")
	Match.Seat(k, 1).meters.S04.oath = 8
	addEnemy(k, "Grunt", 1, 95)
	untilHits(k, dk, 2)
	expectEq(Match.Seat(k, 1).meters.S04.oath, 8, "capped at 8")
	local none, dn = solo("S04", 2)
	addEnemy(none, "Grunt", 1, 90)
	untilHits(none, dn, 1)
	expect(Match.Seat(none, 1).meters == nil or Match.Seat(none, 1).meters.S04 == nil, "no oath below pip 3")
end)

test("S04 flyingblade, oathedge, vigil: chain every 6th hit, +4% damage per oath, passive +10% / +5%", function()
	local s, d = solo("S04", 7)
	for i = 1, 6 do
		addEnemy(s, "Grunt", HUGE, 100 - i * 10)
	end
	untilHits(s, d, 6)
	expectEq(fired(s, "S04").flyingblade, 1, "6th hit")
	expectEq(#lastRecord(s, "S04.flyingblade").Ids, 4, "chains 4 enemies")
	local low, ld = solo("S04", 5)
	addEnemy(low, "Grunt", HUGE, 90)
	untilHits(low, ld, 6)
	expectEq(fired(low, "S04").flyingblade, nil, "no flying blade below pip 7")
	local function edge(oath: number)
		local st, dd = solo("S04", 5)
		Match.Seat(st, 1).meters = { S04 = { oath = oath } }
		addEnemy(st, "Grunt", HUGE, 90)
		untilHits(st, dd, 1)
		local stats = Match.Seat(st, 1).mvStats["S04.oathedge"]
		return stats.dmg
	end
	local e0, e4, e8 = edge(0), edge(4), edge(8)
	expect(e0 <= 1, "no oath, no extra damage")
	expect(e4 > 1000 and math.abs(e8 / e4 - 2) < 0.01, "+4% per oath: " .. e4 .. " / " .. e8)
	local st = solo("S04", 5)
	local dmg, spd = Moveset.Bonus(Match.Seat(st, 1), Match.Seat(st, 1).board[5])
	expect(math.abs(dmg - 0.1) < 1e-9 and math.abs(spd - 0.05) < 1e-9, "vigil")
end)

test(
	"S04 challenge and retort: boss duel mark (+20%, -20% speed, Seal at Evo 1), a counter on a life lost with a 30s cooldown",
	function()
		local function duel(evo: number)
			local s = solo("S04", 5, evo, true)
			local boss = addEnemy(s, "Boss", HUGE, 70)
			boss.ability = { phase = "idle", castAt = 0 }
			Match.Fire(s, "Spawn", 1, { enemy = boss })
			return s, boss
		end
		local s0, b0 = duel(0)
		expect(math.abs(b0.weak.mul - 1.2) < 1e-9, "+20% damage taken")
		expect(b0.slowMul ~= nil and math.abs(b0.slowMul - 0.8) < 1e-9, "20% slower")
		expectEq(b0.ability.castAt, 0, "no seal below Evo 1")
		local s1, b1 = duel(1)
		expect(math.abs(b1.ability.castAt - (s1.lastNow + 3)) < 1e-6, "Evo 1 seals the next ability for 3s")
		local base = Dice.Types.S04.base
		local r = solo("S04", 5, 0, true)
		local x, y = addEnemy(r, "Grunt", HUGE, 90), addEnemy(r, "Grunt", HUGE, 60)
		Match.Fire(r, "Leak", 1, { enemy = corpse(r, "Grunt", 100) })
		expectEq(lost(x), base * 3, "300% on every enemy")
		expectEq(lost(y), base * 3, "300% on every enemy")
		Match.Fire(r, "Leak", 1, { enemy = corpse(r, "Grunt", 100) })
		expectEq(lost(x), base * 3, "30s cooldown")
		runFor(r, 31)
		Match.Fire(r, "Leak", 1, { enemy = corpse(r, "Grunt", 100) })
		expectEq(lost(x), base * 6, "ready again")
		local low = solo("S04", 3, 0, true)
		local z = addEnemy(low, "Grunt", HUGE, 90)
		Match.Fire(low, "Leak", 1, { enemy = corpse(low, "Grunt", 100) })
		expectEq(lost(z), 0, "no retort below pip 5")
	end
)

test(
	"S04 capstone: bladestorm every 9s (6 blades, 75% +6% per oath), crimsonvow spends the oath, executes, Evo 2 surges",
	function()
		local base = Dice.Types.S04.base
		local s = solo("S04", 7, 0, true)
		Match.Seat(s, 1).meters = { S04 = { oath = 8 } }
		for i = 1, 3 do
			addEnemy(s, "Grunt", HUGE, 100 - i * 10)
		end
		runFor(s, 9.2)
		expectEq(fired(s, "S04").bladestorm, 1, "every 9s")
		expectEq(#lastRecord(s, "S04.bladestorm").Ids, 6, "six blades")
		expectEq(
			Match.Seat(s, 1).mvStats["S04.bladestorm"].dmg,
			6 * math.floor(base * (0.75 + 0.06 * 8) + 1e-9),
			"75% + 6% x 8 oath, unscaled"
		)
		-- crimsonvow
		local t = solo("S04", 7, 0, true)
		local seat = Match.Seat(t, 1)
		seat.meters = { S04 = { oath = 5 } }
		local strong = addEnemy(t, "Grunt", HUGE * 2, 90)
		local weakling = addEnemy(t, "Grunt", 100, 60)
		weakling.maxHp = HUGE
		local boss = addEnemy(t, "Boss", HUGE, 70)
		local before = boss.hp
		expect(Match.TryCast(t, "S04", 1), "crimsonvow casts")
		expectEq(lost(strong), math.floor(base * (9 + 0.4 * 5)), "900% + 40% per oath on the strongest")
		expectEq(seat.meters.S04.oath, 0, "the oath is spent")
		expect(weakling.hp <= 0, "a weak non-boss falls")
		expect(math.abs((before - boss.hp) - boss.maxHp * 0.03) < 2, "a boss loses 3%")
		expectEq(seat.board[5].emp, nil, "no surge below Evo 2")
		local ok, code = Match.TryCast(t, "S04", 1)
		expect(not ok and code == "Cooldown", "45s cooldown")
		local e2 = solo("S04", 7, 2, true)
		addEnemy(e2, "Grunt", HUGE, 90)
		Match.Seat(e2, 1).meters = { S04 = { oath = 0 } }
		expect(Match.TryCast(e2, "S04", 1), "casts with an empty oath too")
		expect(Match.Seat(e2, 1).board[5].emp == 0.3, "Evo 2: +30% damage")
		-- Evo 2 second vow: every hit +15% for 3s
		local v, dv = solo("S04", 7, 2)
		addEnemy(v, "Grunt", HUGE, 90)
		untilHits(v, dv, 1)
		expect(dv.emp ~= nil and dv.emp >= 0.15, "second vow after a hit")
		local v1, dv1 = solo("S04", 7, 1)
		addEnemy(v1, "Grunt", HUGE, 90)
		untilHits(v1, dv1, 1)
		expect(dv1.emp == nil, "none at Evo 1")
		-- auto cast with 5 enemies
		local au = newState(false, { "S04", "C01", "C02", "C03", "C04" })
		Match.Seat(au, 1).autoUlt = "On"
		place(au, 5, "S04", 7, true)
		for i = 1, 5 do
			addEnemy(au, "Grunt", HUGE, 100 - i * 10)
		end
		runFor(au, 0.3)
		expectEq(fired(au, "S04").crimsonvow, 1, "auto cast at 5 enemies")
		-- boss only and an empty lane
		local bo = solo("S04", 7, 2, true)
		addEnemy(bo, "Boss", HUGE, 90)
		expect(Match.TryCast(bo, "S04", 1), "a lone boss takes the vow")
		local empty = solo("S04", 7, 2, true)
		local ok2, code2 = Match.TryCast(empty, "S04", 1)
		expect(not ok2 and code2 == "NoTarget", "an empty lane does not cast")
	end
)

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
			for _ in fired(low, id) do
				n += 1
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
					if move.need then
						seat.meters = seat.meters or {}
						seat.meters[id] = seat.meters[id] or {}
						seat.meters[id][move.need.key] = def.meters[move.need.key].max
					end
					seat.castAt, seat.castGap = {}, 0
					expect(Match.TryCast(state, id, 1), id .. "." .. move.id .. " casts")
				end
			end
			fireEvents(state, def)
			runFor(state, 2)
			local got = fired(state, id)
			for _, move in def.moves do
				if move.on ~= "Passive" then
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

test("determinism: two identical smoke runs of R04 and S04 end with the same marker counts", function()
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
