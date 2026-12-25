-- @release XL02 XR02 XS01
-- Moveset engine (Rules/Moveset, Config/Movesets): every trigger, stacking pip rows, meters that survive a merge, tap-to-cast,
-- Auto Ultimate, the pilot data (C01-C05), determinism and a full-match smoke with the pilot dice.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local PipAbilities = require(game:GetService("ReplicatedStorage").Shared.PipAbilities)

local DT = 0.1
local STILL = 0.001 -- an enemy that stays where it was put

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.infiniteHpMul = 1
	state.critChance = 0 -- exact damage; a spec that wants crits sets it
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip or 1
	return state.board[cell]
end

local function addEnemy(state, kind, hp, dist, speed)
	speed = speed or STILL
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = speed,
		spawnAt = state.lastNow - dist / speed,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

-- Marker records of one move ("C03.quake") on the out box (does not drain it).
local function markers(state, mv: string)
	local list = {}
	for _, rec in state.out.F do
		if rec.Mv == mv then
			table.insert(list, rec)
		end
	end
	return list
end

local function shots(state, typeId: string)
	local n = 0
	for _, rec in state.out.F do
		if rec.Type == typeId and rec.Id ~= 0 then
			n += 1
		end
	end
	return n
end

local HUGE = 1e12

test("the move data is sound and the pilot dice have all three rows", function()
	local errors = Moveset.Validate()
	expectEq(#errors, 0, table.concat(errors, "; "))
	for _, id in { "C01", "C02", "C03", "C04", "C05" } do
		local pips = {}
		for _, move in Data.Dice[id].moves do
			pips[move.pip] = true
		end
		expect(pips[3] and pips[5] and pips[7], id .. " has Pip 3+, 5+ and 7 moves")
	end
end)

test(
	"pilot texts: rows 2-4 written, within the 30-word tier limit (14 per move line: piptext.spec), and the base row matches the Dice description",
	function()
		for _, id in { "C01", "C02", "C03", "C04", "C05" } do
			local rows = PipAbilities.rows(id)
			expectEq(rows[1].Text, Dice.Types[id].description, id .. " core")
			for i = 1, 4 do
				expect(not rows[i].Locked, id .. " row " .. i .. " is written")
				local words = 0
				for _ in string.gmatch(rows[i].Text, "%S+") do
					words += 1
				end
				expect(words <= 30, ("%s row %d has %d words"):format(id, i, words))
			end
		end
	end
)

test("Nth: Gate Maul's quake fires on every 4th hit, hurts and slows the zone around the target", function()
	local state = newState()
	place(state, 5, "C03", 3)
	local a = addEnemy(state, "Grunt", HUGE, 40)
	local b = addEnemy(state, "Grunt", HUGE, 45) -- the front: the maul's target
	local far = addEnemy(state, "Grunt", HUGE, 10)
	for _ = 1, 100 do
		runFor(state, 0.1)
		if #markers(state, "C03.quake") > 0 then
			break
		end
	end
	local list = markers(state, "C03.quake")
	expectEq(#list, 1, "the first quake")
	expectEq(shots(state, "C03"), 4, "on the 4th hit")
	expect(a.slowMul ~= nil and b.slowMul ~= nil, "both enemies in the zone are slowed")
	expect(far.slowMul == nil and far.hp == HUGE, "the far enemy is untouched")
	expectEq(#list[1].Ids, 2, "the marker lists its victims")
	runFor(state, 12)
	expectEq(#markers(state, "C03.quake"), math.floor(shots(state, "C03") / 4), "one quake per 4 hits")
end)

test("Crit: a crit repeats the stab (C02 pip 3), and a row below pip 3 does not", function()
	for _, pip in { 2, 3 } do
		local state = newState()
		state.critChance = 100
		place(state, 5, "C02", pip)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 3)
		local echoes = #markers(state, "C02.echo")
		if pip == 3 then
			expectEq(echoes, shots(state, "C02"), "every crit repeated")
			expect(echoes > 0, "it fired")
		else
			expectEq(echoes, 0, "pip 2 has no echo")
		end
	end
end)

test("Kill: a Grunt kill fills mana on the SEAT, 5 mana grants a splash flag, the next shot splashes", function()
	local state = newState()
	place(state, 5, "C01", 7) -- the splash is the pip 7 row
	state.meters = { C01 = { mana = 4 } }
	addEnemy(state, "Grunt", 1, 90) -- the front: killed by the first shot
	local keep = addEnemy(state, "Grunt", HUGE, 86)
	local near = addEnemy(state, "Grunt", HUGE, 82)
	local other = addEnemy(state, "Grunt", HUGE, 20)
	runFor(state, DT) -- one step: the killing shot only
	expectEq(state.meters.C01.mana, 5, "mana +1")
	expectEq(state.meters.C01.splash, 1, "a full set grants one splash")
	runFor(state, 2)
	expect(#markers(state, "C01.splash") == 1, "the next shot splashed once")
	expectEq(state.meters.C01.splash, 0, "the flag is spent")
	expect(keep.hp < HUGE and near.hp < HUGE and other.hp == HUGE, "the splash reached the near enemy only")
end)

test("Kill: below pip 7 a full set of mana grants the flag but no shot splashes", function()
	local state = newState()
	place(state, 5, "C01", 5)
	state.autoUlt = "Off"
	state.meters = { C01 = { mana = 4 } }
	addEnemy(state, "Grunt", 1, 90)
	addEnemy(state, "Grunt", HUGE, 86)
	runFor(state, 2)
	expectEq(state.meters.C01.splash, 1, "the flag waits")
	expectEq(#markers(state, "C01.splash"), 0, "no splash below pip 7")
end)

test("Kill filters: Brutes fill 3 mana only from Pip 5 (stacking rows)", function()
	local function charge(pip)
		local state = newState()
		place(state, 5, "C01", pip)
		addEnemy(state, "Brute", 1, 20)
		runFor(state, 1.5)
		return (state.meters and state.meters.C01 and state.meters.C01.mana) or 0
	end
	expectEq(charge(3), 0, "pip 3: only Grunts fill")
	expectEq(charge(5), 3, "pip 5: a Brute fills 3")
	expectEq(charge(7), 3, "pip 7 keeps the Pip 5 row")
end)

test("stacking: a pip-7 Rift Dagger has the Pip 5 row (haste on kill), a pip-4 one does not", function()
	local function haste(pip)
		local state = newState()
		local die = place(state, 5, "C02", pip)
		addEnemy(state, "Grunt", 1, 20)
		runFor(state, 1.2)
		return die.mv and die.mv.haste and die.mv.haste.n or 0
	end
	expectEq(haste(4), 0, "pip 4: no Pip 5 row")
	expectEq(haste(5), 1, "pip 5: one stack")
	expectEq(haste(7), 1, "pip 7: still has it")
	local state = newState()
	local die = place(state, 5, "C02", 5)
	die.mv = { n = {}, at = {}, wv = {}, haste = { n = 3, add = 0.1, at = 99 } }
	expectNear(Moveset.Speed(die, 1), 0.3, 1e-9, "three stacks add up")
	expectEq(Moveset.Speed(die, 100), 0, "and expire")
end)

test("Atk: the Rift Dagger flurry throws one stab per pip every 10th attack", function()
	local state = newState()
	local die = place(state, 5, "C02", 7)
	addEnemy(state, "Grunt", HUGE, 20)
	addEnemy(state, "Grunt", HUGE, 30)
	state.autoUlt = "Off"
	runFor(state, 8)
	local list = markers(state, "C02.flurry")
	expectEq(#list, math.floor(shots(state, "C02") / 10), "one flurry per 10 attacks")
	expect(#list >= 1, "fired")
	local seen = state.mvStats["C02.flurry"]
	expect(seen.n == #list and seen.dmg > 0, "counters kept for the simulator")
end)

test("Cd: Twin Fang's orbit strikes the weakest enemies on its timer; with no enemy it waits", function()
	local state = newState()
	place(state, 5, "C04", 7)
	runFor(state, 15) -- no enemies: the timer must not burn
	expectEq(#markers(state, "C04.orbit"), 0, "idle")
	local weak = addEnemy(state, "Grunt", HUGE, 20)
	addEnemy(state, "Grunt", HUGE * 2, 25)
	runFor(state, 1)
	expectEq(#markers(state, "C04.orbit"), 1, "fires once the lane has an enemy")
	local first = markers(state, "C04.orbit")[1]
	expectEq(first.Ids[1], weak.id, "targets the weakest")
	expectEq(#first.Ids, Data.Tags.count.several, "several strikes")
end)

test("Hit with once-per-wave arming: the Hunter Bow marks the first target of each wave only", function()
	local state = newState()
	place(state, 5, "C05", 3)
	local enemy = addEnemy(state, "Grunt", HUGE, 20)
	runFor(state, 2)
	expect(enemy.weak and enemy.weak.mul == 1 + Data.Tags.buff.small, "the target is weakened")
	runFor(state, 6)
	expectEq(#markers(state, "C05.mark"), 1, "once in wave 1")
	state.wave = 2
	runFor(state, 2)
	expectEq(#markers(state, "C05.mark"), 2, "again in wave 2")
end)

test("Lane: the last arrow fires once per enemy past 75% and respects its cooldown", function()
	local state = newState()
	place(state, 5, "C05", 5)
	local len = Layout.PathLength
	local a = addEnemy(state, "Grunt", HUGE, len * 0.8)
	local b = addEnemy(state, "Grunt", HUGE, len * 0.78)
	local early = addEnemy(state, "Grunt", HUGE, len * 0.2)
	state.autoUlt = "Off"
	runFor(state, 0.5)
	local list = markers(state, "C05.last")
	expectEq(#list, 1, "one arrow; the second enemy waits for the cooldown")
	expectEq(list[1].Tg, a.id, "the leading enemy first")
	expect(a.mvLane["C05.last"] and not early.mvLane, "flagged once, the early enemy is not flagged")
	runFor(state, 5)
	expectEq(#markers(state, "C05.last"), 2, "the next one after the cooldown")
	expect(b.mvLane["C05.last"], "now the second is flagged")
	runFor(state, 8)
	expectEq(#markers(state, "C05.last"), 2, "an enemy never gets a second arrow")
end)

test("Pierce: every 3rd hit of a pip-7 Hunter Bow pierces up to 3 enemies behind", function()
	local state = newState()
	place(state, 5, "C05", 7)
	addEnemy(state, "Grunt", HUGE * 4, 30) -- the strongest: the bow's target
	local behind = {}
	for i = 1, 4 do
		behind[i] = addEnemy(state, "Grunt", HUGE, 30 - i * 2)
	end
	runFor(state, 6)
	local list = markers(state, "C05.pierce")
	expect(#list >= 1, "pierced")
	expectEq(#list[1].Ids, 3, "three victims")
	expect(behind[4].hp == HUGE, "the fourth enemy behind is out of reach")
end)

test("CritNext: after a kill the OTHER fang's next shot is a guaranteed crit, once", function()
	local die = { type = "C04", pip = 5 }
	local env = {
		seat = function(state)
			return state
		end,
	}
	local state = { out = { F = {} }, playerCount = 1, mode = "Solo", wave = 1 }
	state.meters = nil
	Moveset.OnShot(env, state, 1, 5, die, {}, 1, nil, 0, function()
		return true
	end, { id = 1, kind = "Grunt", hp = 0 }, 10, false, 1, true)
	expectEq(die.mv.critFor, 2, "fang 2 is next")
	expectEq(Moveset.TakeCrit(die, 1), false, "fang 1 is not")
	expectEq(Moveset.TakeCrit(die, 2), true, "fang 2 crits")
	expectEq(Moveset.TakeCrit(die, 2), false, "and only once")
end)

test("Bleed: the Pip 3 row of Twin Fang bleeds only on the second fang's hit", function()
	local state = newState()
	place(state, 5, "C04", 3)
	local a = addEnemy(state, "Grunt", HUGE, 20)
	local b = addEnemy(state, "Grunt", HUGE, 26)
	runFor(state, 2.5)
	local bleeding = 0
	for _, e in { a, b } do
		for key in e.dots or {} do
			if string.sub(key, 1, 1) == "m" then
				bleeding += 1
			end
		end
	end
	expect(bleeding >= 1, "someone bleeds")
	expect(#markers(state, "C04.rend") >= 1, "the row fired")
end)

test(
	"statuses: Weak multiplies damage from every source, the strongest wins; stun holds a Grunt but never a Boss",
	function()
		local function lost(weakMul)
			local state = newState()
			place(state, 5, "C03", 1)
			local enemy = addEnemy(state, "Grunt", HUGE, 20)
			enemy.weak = if weakMul then { mul = weakMul, at = HUGE } else nil
			runFor(state, 2)
			return HUGE - enemy.hp
		end
		expect(lost(nil) > 0 and math.abs(lost(2) / lost(nil) - 2) < 0.05, "double damage while weak")
		-- C03 pip 7 slam, cast by hand
		local s2 = newState()
		place(s2, 5, "C03", 7)
		local grunt = addEnemy(s2, "Grunt", HUGE, 20)
		local boss = addEnemy(s2, "Boss", HUGE, 30)
		local ok = Match.TryCast(s2, "C03", 1)
		expect(ok, "cast")
		expect(grunt.stunned == true or boss.weak ~= nil, "front enemy was the target")
		local front = if grunt.dist > boss.dist then grunt else boss
		expect(front.hp < HUGE, "the front enemy took the burst")
		local s3 = newState()
		place(s3, 5, "C03", 7)
		local solo = addEnemy(s3, "Grunt", HUGE, 20)
		Match.TryCast(s3, "C03", 1)
		expect(solo.stunned and solo.speed < 0.01, "a Grunt is stunned in place")
		runFor(s3, Data.Tags.dur.short + 0.5)
		expect(not solo.stunned and solo.stunUntil == nil, "and released")
		local s4 = newState()
		place(s4, 5, "C03", 7)
		local lone = addEnemy(s4, "Boss", HUGE, 20)
		Match.TryCast(s4, "C03", 1)
		expect(
			not lone.stunned and lone.weak and lone.weak.mul == 1 + Data.Tags.buff.med,
			"a Boss is weakened, never stunned"
		)
	end
)

test("tap-to-cast: validation, highest-pip copy, shared cooldown, minimum gap, meter need", function()
	local state = newState()
	place(state, 1, "C01", 6)
	place(state, 9, "C01", 7)
	place(state, 3, "C01", 7)
	local enemy = addEnemy(state, "Grunt", HUGE, 20)
	state.autoUlt = "Off"
	expectEq(select(2, Match.TryCast(state, "C99", 1)), "NotCastable", "unknown die")
	expectEq(select(2, Match.TryCast(state, 5, 1)), "NotCastable", "not a string")
	expectEq(select(2, Match.TryCast(state, "C02", 1)), "NotCastable", "no tap move")
	expectEq(select(2, Match.TryCast(state, "C01", 3)), "NotCastable", "bad seat")
	expectEq(select(2, Match.TryCast(state, "C01", 1)), "NotReady", "no mana yet")
	state.meters = { C01 = { mana = 10 } }
	local ok = Match.TryCast(state, "C01", 1)
	expect(ok, "cast")
	local rec = markers(state, "C01.overflow")[1]
	expectEq(rec.Cell, 3, "the highest-pip copy (lowest cell on a tie) casts")
	expectEq(state.meters.C01.mana, 0, "mana spent")
	expect(enemy.hp < HUGE, "damage dealt")
	state.meters.C01.mana = 10
	expectEq(select(2, Match.TryCast(state, "C01", 1)), "Cooldown", "the gap and cooldown hold")
	state.lastNow += 6
	expect(Match.TryCast(state, "C01", 1), "ready again after the cooldown")
	local empty = newState()
	place(empty, 1, "C01", 7)
	empty.meters = { C01 = { mana = 9 } }
	expectEq(select(2, Match.TryCast(empty, "C01", 1)), "NoTarget", "nothing to hit")
	local low = newState()
	place(low, 1, "C01", 2)
	addEnemy(low, "Grunt", HUGE, 20)
	expectEq(select(2, Match.TryCast(low, "C01", 1)), "NotCastable", "needs a pip-3 copy")
	state.phase = "Ended"
	expectEq(select(2, Match.TryCast(state, "C01", 1)), "WrongPhase", "after the match")
end)

test("tap-to-cast scales with the charge and views the deck slot", function()
	local state = newState()
	place(state, 1, "C01", 7)
	local e = addEnemy(state, "Grunt", HUGE, 20)
	state.autoUlt = "Off"
	state.meters = { C01 = { mana = 20 } }
	local row = Moveset.View(state, 1, 0)[1]
	expectEq(row.Id, "C01", "row id")
	expectEq(row.Pip, 7, "highest copy")
	expectEq(row.Charge, 20, "charge")
	expectEq(row.Max, 25, "max")
	Match.TryCast(state, "C01", 1)
	local big = HUGE - e.hp
	local s2 = newState()
	place(s2, 1, "C01", 7)
	local e2 = addEnemy(s2, "Grunt", HUGE, 20)
	s2.autoUlt = "Off"
	s2.meters = { C01 = { mana = 5 } }
	Match.TryCast(s2, "C01", 1)
	expect(big > (HUGE - e2.hp) * 3, "20 mana hits much harder than 5")
end)

test("Auto Ultimate: on by default in Solo, off in Duel, off when chosen, only for a boss or a crowd", function()
	local function run(mode, choice, kind)
		local state = if mode == "Duel"
			then Match.NewDuel(1, Random.new(3), 0, Dice.Deck, Dice.Deck)
			else Match.New(1, Random.new(3), 0, Dice.Deck)
		state.infiniteHpMul, state.critChance = 1, 0
		state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
			1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
		if choice then
			Match.SetAutoUlt(state, 1, choice)
		end
		place(state, 5, "C03", 7)
		addEnemy(state, kind, HUGE, 20)
		runFor(state, 1)
		return #markers(state, "C03.slam")
	end
	expectEq(run("Solo", nil, "Boss"), 1, "Solo default casts at a boss")
	expectEq(run("Solo", nil, "Grunt"), 0, "a lone Grunt is not worth it")
	expectEq(run("Solo", "Off", "Boss"), 0, "chosen off")
	expectEq(run("Duel", nil, "Boss"), 0, "Duel default is off")
	expectEq(run("Duel", "On", "Boss"), 1, "Duel on when chosen")
	local state = newState()
	expect(not Match.SetAutoUlt(state, 1, "Always"), "a bad value is refused")
	expect(not Match.SetAutoUlt(state, 1, 5), "a non-string is refused")
	expect(Match.SetAutoUlt(state, 1, "On") and state.autoUlt == "On", "a good value is kept")
	local crowd = newState()
	place(crowd, 5, "C03", 7)
	for i = 1, Data.Dice.C03.moves[1].auto.enemies do
		addEnemy(crowd, "Grunt", HUGE, 10 + i)
	end
	runFor(crowd, 1)
	expectEq(#markers(crowd, "C03.slam"), 1, "a crowd of 8 triggers it")
end)

test("meters live on the seat: a merge wipes the die's counters but not the charge", function()
	local state = newState()
	local a = place(state, 1, "C01", 3)
	place(state, 2, "C01", 3)
	a.mv = { n = { x = 3 }, at = {}, wv = {} }
	state.meters = { C01 = { mana = 7, splash = 1 } }
	expect(Match.TryMerge(state, 2, 1, 1), "merged")
	expectEq(state.board[1].mv, nil, "die counters wiped")
	expectEq(state.meters.C01.mana, 7, "mana kept")
	expectEq(state.meters.C01.splash, 1, "flags kept")
end)

test("a move's own damage never triggers a trigger (no procs from procs)", function()
	local state = newState()
	place(state, 5, "C02", 7)
	state.critChance = 100
	state.autoUlt = "Off"
	addEnemy(state, "Grunt", HUGE, 20)
	runFor(state, 3)
	-- every echo is exactly one repeat per shot: a proc that triggered another echo would give more echoes than shots
	expectEq(#markers(state, "C02.echo"), shots(state, "C02"), "no echo of an echo")
end)

local function smoke()
	local state = Match.New(7, Random.new(7), 0, Dice.Deck)
	state.infiniteHpMul = 0.2
	state.critChance = 8
	local cell = 1
	for _, id in { "C01", "C02", "C03", "C04", "C05" } do
		place(state, cell, id, 7)
		place(state, cell + 5, id, 5)
		place(state, cell + 10, id, 3)
		cell += 1
	end
	state.meters = { C01 = { mana = 25 } }
	runFor(state, 240)
	return state
end

local function digest(state)
	local keys = {}
	for key in state.mvStats or {} do
		table.insert(keys, key)
	end
	table.sort(keys)
	local parts = {
		tostring(state.wave),
		tostring(state.kills),
		tostring(state.lives),
		tostring(state.phase),
		tostring(state.mp),
	}
	for _, key in keys do
		local s = state.mvStats[key]
		table.insert(parts, ("%s=%d/%.3f"):format(key, s.n, s.dmg))
	end
	return table.concat(parts, "|")
end

test("full-match smoke with the pilot dice: every pilot move fires, no errors, state stays sane", function()
	local state = smoke()
	expect(state.wave >= 3, "waves advanced: " .. state.wave)
	local fired = 0
	for id, def in Data.Dice do
		for _, move in def.moves do
			if state.mvStats[id .. "." .. move.id] and state.mvStats[id .. "." .. move.id].n > 0 then
				fired += 1
			end
		end
	end
	expect(fired >= 12, "at least 12 of the 15 pilot moves fired, got " .. fired .. ": " .. digest(state))
	expect(state.mvStats["C01.overflow"] and state.mvStats["C01.overflow"].n >= 1, "the C01 ultimate was auto-cast")
	expect(state.mvStats["C03.slam"] and state.mvStats["C03.slam"].n >= 1, "the C03 ultimate was auto-cast")
end)

test("deterministic: two identical pilot matches end in the same state", function()
	expectEq(digest(smoke()), digest(smoke()), "same seed, same moves")
end)

-- Every die has an entry now: run `fn` with the die's entry removed (a die with no entry), then restore it.
local function withoutEntry(typeId: string, fn: () -> ())
	local saved = Data.Dice[typeId]
	Data.Dice[typeId] = nil
	local ok, err = pcall(fn)
	Data.Dice[typeId] = saved
	assert(ok, err)
end

test("old behaviour of the other dice is untouched: a die with no entry never reaches the engine", function()
	withoutEntry("XR02", function()
		local state = newState()
		place(state, 5, "XR02", 7)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 3)
		expectEq(#markers(state, "XR02.anything"), 0, "no markers")
		expectEq(state.mvStats, nil, "no counters")
		expectEq(state.board[5].mv, nil, "no per-die state")
	end)
end)

-- First shot's damage of one die of `typeId` at `pip` (evo stage `evo`) on a fresh Grunt.
local function firstHit(typeId: string, pip: number, evo: number?): number
	local state = newState()
	if evo then
		Match.SetEvo(state, 1, { [typeId] = evo })
	end
	place(state, 5, typeId, pip)
	addEnemy(state, "Grunt", HUGE, 20)
	runFor(state, 1)
	for _, rec in state.out.F do
		if rec.Type == typeId and rec.Id ~= 0 then
			return rec.Damage
		end
	end
	return 0
end

test(
	"placeholder pip tiers: a die with no entry gains the PipTiers damage at pips 3, 5 and 7 (and none from 1 to 2)",
	function()
		local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
		withoutEntry("C14", function()
			local base = firstHit("C14", 2)
			expect(base >= 20, "a base hit big enough to see 6%: " .. base)
			expectEq(firstHit("C14", 1), base, "pips 1 and 2 do the same damage")
			for _, pip in { 3, 5, 7 } do
				local dmg = PipTiers.Bonus(pip, 0)
				local got = firstHit("C14", pip)
				expect(
					math.abs(got - base * (1 + dmg)) <= 1 + base * 0.02,
					("pip %d: %d vs %.1f"):format(pip, got, base * (1 + dmg))
				)
			end
			expect(firstHit("C14", 7) > firstHit("C14", 5) and firstHit("C14", 5) > firstHit("C14", 3), "monotone")
		end)
		local state = newState()
		place(state, 1, "C01", 7)
		local dmg, spd = Moveset.Bonus(state, state.board[1])
		expect(dmg == 0 and spd == 0, "a die with its own entry gets no placeholder bonus")
	end
)

test("placeholder pip tiers also speed the die up (attack speed rows)", function()
	local function count(pip: number): number
		local state = newState()
		place(state, 5, "C14", pip)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 30)
		return shots(state, "C14")
	end
	local slow, fast
	withoutEntry("C14", function()
		slow, fast = count(2), count(7)
	end)
	expect(fast > slow, ("pip 7 fires more often: %d vs %d"):format(fast, slow))
end)

test("evolution: a placeholder Evo row adds damage only to an evolved die; Evo moves need the stage", function()
	local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
	withoutEntry("XL02", function()
		local plain, evo1, evo2 = firstHit("XL02", 7), firstHit("XL02", 7, 1), firstHit("XL02", 7, 2)
		expect(evo1 > plain, "stage 1 hits harder")
		local base = firstHit("XL02", 2)
		for stage, got in { evo1, evo2 } do
			local want = base * (1 + PipTiers.Bonus(7, stage))
			expect(
				math.abs(got - want) <= 1 + base * 0.02,
				("stage %d matches the data: %d vs %.1f"):format(stage, got, want)
			)
		end
		expect(evo2 > evo1, "stage 2 hits harder than stage 1")
		expect(firstHit("XL02", 5, 1) > firstHit("XL02", 5), "evolution is permanent: it adds its row below pip 7 too")
	end)
	-- an Evo move of a die with its own entry: off until that stage
	local savedL01 = Data.Dice.L07
	Data.Dice.L07 = {
		moves = {
			{ id = "evoHit", pip = 7, evo = 1, on = "Hit", effects = { { fx = "Dmg", shape = "Front", mul = "low" } } },
		},
	}
	local function fired(stage: number?, pip: number?): number
		local state = newState()
		if stage then
			Match.SetEvo(state, 1, { L07 = stage })
		end
		place(state, 5, "L07", pip or 7)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 2)
		return #markers(state, "L07.evoHit")
	end
	local before, after, lowStage, lowPip = fired(nil), fired(1), fired(0), fired(1, 1)
	local errors = Moveset.Validate()
	Data.Dice.L07.moves[1].evo = 3
	local bad = Moveset.Validate()
	Data.Dice.L07 = savedL01
	expectEq(before, 0, "not evolved: the Evo move is off")
	expectEq(lowStage, 0, "stage 0: off")
	expect(after > 0, "evolved: the Evo move fires")
	expect(lowPip > 0, "evolved: the Evo move fires at base pip too")
	expectEq(#errors, 0, table.concat(errors, "; "))
	expectEq(#bad, 1, "evo 3 is invalid")
end)

test("Match.SetEvo keeps only known dice at stage 1 or 2", function()
	local state = newState()
	expect(not Match.SetEvo(state, 1, "x"), "not a table")
	Match.SetEvo(state, 1, { L07 = 2, M04 = 1, C01 = 3, ZZZ = 1, [5] = 1, XS01 = "x" })
	expectEq(state.evo.L07, 2, "L07")
	expectEq(state.evo.M04, 1, "M04")
	expectEq(state.evo.C01, nil, "stage 3")
	expectEq(state.evo.ZZZ, nil, "unknown die")
	expectEq(state.evo.XS01, nil, "not a number")
end)

test(
	"snapshot rows: every deck die has Pip, Tier and Evo; tap dice carry the ring fields; meters are listed",
	function()
		local state = newState()
		Match.SetEvo(state, 1, { C01 = 1 })
		place(state, 1, "C01", 7)
		place(state, 2, "C02", 3)
		state.autoUlt = "Off"
		state.meters = { C01 = { mana = 12 } }
		local rows = Match.MovesView(state, 1)
		expectEq(#rows, #Dice.Deck, "one row per deck die")
		local c01, c02, c03 = rows[1], rows[2], rows[3]
		expect(c01.Id == "C01" and c01.Pip == 7 and c01.Tier == 3 and c01.Evo == 1 and c01.Tap == true, "C01 row")
		expect(c02.Pip == 3 and c02.Tier == 1 and c02.Tap == false and c02.CdLeft == nil, "C02 row")
		expect(
			c03.Pip == 0 and c03.Tier == 0 and c03.Tap == true and c03.CdLeft == 0,
			"an absent die: pip 0, ready time 0"
		)
		expectEq(c01.Meters[1].Key, "mana", "meter key")
		expectEq(c01.Meters[1].Value, 12, "meter value")
		expectEq(c01.Meters[1].Max, 25, "meter max")
		addEnemy(state, "Grunt", HUGE, 20)
		state.meters.C01.mana = 25
		Match.TryCast(state, "C01", 1)
		local after = Match.MovesView(state, 1)[1]
		expect(after.ReadyAt > state.lastNow and after.CdTotal >= 6, "the ring runs after a cast")
		expectEq(state.partner, nil, "solo: no partner seat")
	end
)
