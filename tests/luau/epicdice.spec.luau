-- @release XE12 XE13 XE14
-- New Epic dice (Rules/NewDice/Epics): E11 Reaper, XE12 Tether, XE13 Mint, XE14 Surge; numbers, Brute/Boss rules, timers
-- and a die removed mid-effect. Server only: no remote or client input is involved.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local DiceClasses = require(Server.Config.DiceClasses)
local Enemies = require(Server.Config.Enemies)
local Epics = require(Server.Rules.NewDice).Epics

local DT = 0.1

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.critChance = 0 -- exact damage
	state.waveState, state.nextWaveAt = "Prep", math.huge -- no wave starts: no spawns, no kills, no kill MP
	return state
end

local function place(state, cell, typeId, seat)
	seat = seat or state
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = 1
	seat.board[cell].cd = state.lastNow
end

local function addEnemy(state, kind, hp, dist)
	local speed = Enemies.Kinds[kind].speed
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

-- Every F record so far carrying `field` (specs never drain the outbox).
local function records(state, field)
	local list = {}
	for _, f in state.out.F do
		if f[field] ~= nil then
			table.insert(list, f)
		end
	end
	return list
end

test("released ids moved to Types with class rows and Display", function()
	for _, id in { "E11", "XE12", "XE13", "XE14" } do
		expect(Dice.Types[id] ~= nil and Dice.Pending[id] == nil, id .. " released")
		expectEq(DiceClasses.View(id, 5).base, Dice.Types[id].base, id .. " start class is the plain entry")
		expect(#DiceClasses.Stats(id, 8) > 0, id .. " bag stats")
	end
end)

test("Reaper: every 4th hit adds 5% of current HP and the counter spans targets", function()
	local state = newState()
	place(state, 5, "E11")
	local grunt = addEnemy(state, "Grunt", 5e5, 40)
	runFor(state, 3.9)
	local fs = records(state, "Reap")
	expectEq(#fs, 4, "four attacks")
	for i, f in fs do
		expectEq(f.Reap, i, "Reap counter " .. i)
		expectEq(f.Chunk ~= nil, i == 4, "chunk only on the 4th")
	end
	expectEq(fs[4].Chunk, math.floor((5e5 - 3 * 2800) * 0.05), "5% of the hp before the hit")
	expectEq(fs[4].Damage, 2800 + fs[4].Chunk, "added to the hit")
	expectEq(grunt.maxHp - grunt.hp, 4 * 2800 + fs[4].Chunk, "hp lost")
	grunt.hp = 0 -- the counter is the die's, not the target's
	local second = addEnemy(state, "Grunt", 5e5, 40)
	runFor(state, 4.0)
	local more = records(state, "Reap")
	expectEq(more[8].Reap, 4, "eighth hit is another 4th")
	expectEq(more[8].Chunk, math.floor((5e5 - 3 * 2800) * 0.05), "chunk of the second target")
	expect(second.hp < second.maxHp, "second target hit")
end)

test("Reaper: a boss takes a quarter chunk, a Brute the full 5%; any chunk is capped at 12 x the hit", function()
	local s = newState()
	place(s, 5, "E11")
	addEnemy(s, "Boss", 2e6, 40)
	runFor(s, 4.05)
	expectEq(records(s, "Chunk")[1].Chunk, math.floor((2e6 - 3 * 2800) * 0.05 * 0.25), "boss quarter")
	local b = newState()
	place(b, 5, "E11")
	addEnemy(b, "Brute", 5e5, 40)
	runFor(b, 4.05)
	expectEq(records(b, "Chunk")[1].Chunk, math.floor((5e5 - 3 * 2800) * 0.05), "brute chunk is the full 5%")
	local big = newState()
	place(big, 5, "E11")
	addEnemy(big, "Boss", 1e9, 40)
	runFor(big, 4.05)
	expectEq(records(big, "Chunk")[1].Chunk, 12 * 2800, "boss chunk capped at 12 x the hit")
	local grunt = newState()
	place(grunt, 5, "E11")
	addEnemy(grunt, "Brute", 1e9, 40)
	runFor(grunt, 4.05)
	expectEq(records(grunt, "Chunk")[1].Chunk, 12 * 2800, "a normal enemy's chunk is capped too")
end)

test("Tether: target + 2 nearest non-Boss enemies share 30% of a hit (Brutes half), never a Boss", function()
	local state = newState()
	place(state, 5, "XE12")
	local front = addEnemy(state, "Grunt", 1e6, 60)
	local near = addEnemy(state, "Grunt", 1e6, 58)
	local brute = addEnemy(state, "Brute", 1e6, 55)
	local far = addEnemy(state, "Grunt", 1e6, 30)
	local boss = addEnemy(state, "Boss", 1e6, 59)
	runFor(state, 0.1)
	local tt = records(state, "Tt")[1]
	expect(tt ~= nil and #tt.Tt == 3, "set formed on the first attack")
	expect(table.find(tt.Tt, front.id) and table.find(tt.Tt, near.id) and table.find(tt.Tt, brute.id), "members")
	expect(not table.find(tt.Tt, boss.id) and not table.find(tt.Tt, far.id), "no Boss, no far enemy")
	runFor(state, 1.0) -- the second attack shares
	local shared = records(state, "Sh")
	expectEq(#shared, 1, "one shared hit")
	local dmg = shared[1].Damage
	expectEq(near.maxHp - near.hp, math.floor(dmg * 0.3), "grunt member: 30%")
	expectEq(brute.maxHp - brute.hp, math.floor(dmg * 0.3 * 0.5), "brute member: half share")
	expectEq(far.hp, far.maxHp, "outsider untouched")
	expectEq(boss.hp, boss.maxHp, "boss untouched")
	expectEq(#shared[1].Sh, 4, "two shares reported")
	near.hp = 0 -- a member dies: the set is re-picked at the next attack
	runFor(state, 1.0)
	local again = records(state, "Tt")
	expectEq(#again, 2, "re-picked")
	expect(not table.find(again[2].Tt, near.id), "dead member left the set")
end)

test("Tether: fewer than 2 eligible enemies makes no set; a sold die leaves no sharing behind", function()
	local state = newState()
	place(state, 5, "XE12")
	local only = addEnemy(state, "Grunt", 1e6, 60)
	runFor(state, 1.1)
	expectEq(#records(state, "Tt"), 0, "no set with one enemy")
	local other = addEnemy(state, "Grunt", 1e6, 58)
	runFor(state, 1.0)
	expectEq(#records(state, "Tt"), 1, "set forms with two")
	state.board[5] = false
	local before = other.hp
	runFor(state, 1.0)
	expectEq(other.hp, before, "no damage once the die is gone")
	expect(only.hp < only.maxHp, "target was hit")
end)

test("Mint: 10 MP per 10 s for the first 3 Mints by cell; the 4th is paused and resumes", function()
	local state = newState()
	for _, cell in { 2, 4, 6, 8 } do
		place(state, cell, "XE13")
	end
	local mp = state.mp
	runFor(state, 9.9)
	expectEq(state.mp, mp, "nothing before 10 s")
	runFor(state, 0.3)
	expectEq(state.mp, mp + 30, "three Mints paid")
	local paid = records(state, "Mp")
	expectEq(#paid, 3, "three payout records")
	expect(paid[1].Cell == 2 and paid[1].Mp == 10 and paid[1].MintAt ~= nil, "record fields")
	expect(paid[1].Mk == 1 and paid[3].Mk == 3, "Mk = the Mint's rank")
	expect(state.board[8].mintHold ~= nil, "4th Mint paused")
	state.board[2] = false -- selling one frees a slot: the 4th arms its own 10 s timer
	runFor(state, 10.0)
	expectEq(state.mp, mp + 30 + 20, "two old Mints paid again, the resumed one is not due yet")
	runFor(state, 0.6)
	expectEq(state.mp, mp + 30 + 20 + 10, "the resumed Mint pays after its own 10 s")
end)

test("Mint pays its owner's seat only and nothing once the match is over", function()
	local state = Match.NewDuel(1, Random.new(3), 0, Dice.Deck, Dice.Deck)
	state.waveState, state.nextWaveAt = "Prep", math.huge
	place(state, 3, "XE13", state.partner)
	local mine, theirs = state.mp, state.partner.mp
	runFor(state, 10.2)
	expectEq(state.mp, mine, "seat one unchanged")
	expectEq(state.partner.mp, theirs + 10, "partner seat paid")
	state.phase = "Finished"
	runFor(state, 10)
	expectEq(state.partner.mp, theirs + 10, "no pay after the end")
end)

test("Surge: after 8 s a random unlocked die gets +50% attack speed for 6 s, never stacked", function()
	local state = newState()
	place(state, 5, "XE14")
	place(state, 7, "C01")
	addEnemy(state, "Grunt", 1e12, 20)
	runFor(state, 7.9)
	expectEq(#records(state, "Su"), 0, "first fire 8 s after placement")
	runFor(state, 0.3)
	local su = records(state, "Su")[1]
	expect(su ~= nil and su.Cell == 5 and (su.Su == 5 or su.Su == 7), "a die of the board is picked")
	local die = state.board[su.Su]
	local from, untilAt = die.surgeFrom, die.surgeUntil
	state.board[7].lockedBy = 99 -- a locked die is never picked
	for _ = 1, 10 do
		state.board[5].nextAt.surge, state.board[5].surgeUntil, state.board[7].surgeUntil = state.lastNow, nil, nil
		Epics.Timers(nil, state, state.board[5], DiceClasses.View("XE14", 5), state.lastNow)
		expect(state.board[5].surgeUntil ~= nil and state.board[7].surgeUntil == nil, "skips the locked die")
	end
	die.surgeFrom, die.surgeUntil = from, untilAt
	state.board[7].lockedBy = nil
	expectNear(die.surgeUntil - die.surgeFrom, 6.0, 1e-6, "6 s buff")
	expectEq(Epics.Speed(die, die.surgeFrom - 0.01), 0, "not yet")
	expectEq(Epics.Speed(die, die.surgeFrom + 1), 0.5, "+50% inside the window")
	expectEq(Epics.Speed(die, die.surgeUntil + 0.01), 0, "over after 6 s")
	place(state, 9, "XE14") -- a second Surge refreshes, it does not add
	state.board[9].nextAt = { surge = state.lastNow }
	runFor(state, 0.2)
	expect(Epics.Speed(die, state.lastNow + 1) <= 0.5 and Epics.Speed(state.board[9], state.lastNow + 1) <= 0.5, "cap")
end)

test("Surge: a buffed die attacks 1.5x as often", function()
	local function attacks(buffed)
		local state = newState()
		place(state, 5, "C01")
		addEnemy(state, "Grunt", 1e12, 20)
		runFor(state, 1.0) -- past the spawn grace
		local die = state.board[5]
		if buffed then
			die.surgeFrom, die.surgeUntil, die.surgeSpeed = state.lastNow, state.lastNow + 100, 0.5
		end
		local n0 = #state.out.F
		runFor(state, 12)
		return #state.out.F - n0
	end
	expectNear(attacks(true) / attacks(false), 1.5, 0.1, "attack count ratio")
end)

local function merge(state, cell, newType)
	local other = cell + 1
	place(state, other, state.board[cell].type)
	expect((Board.Merge(state.board, other, cell, newType)), "merged")
	return state.board[cell]
end

test("Merge ends Tether, Mint and Surge state of the old type (no sharing from the new die)", function()
	local state = newState()
	place(state, 5, "XE12")
	local a = addEnemy(state, "Grunt", 1e6, 60)
	local b = addEnemy(state, "Grunt", 1e6, 58)
	runFor(state, 0.1)
	expect(state.board[5].tether ~= nil, "set formed")
	local die = merge(state, 5, "C01")
	expect(die.tether == nil, "tether cleared")
	local shared = {}
	local env = {
		damage = function(_, e, n)
			shared[e] = n
		end,
	}
	Epics.OnHit(env, state, die, {}, a, state.lastNow, 100, {})
	expectEq(next(shared), nil, "no share after the merge")
	die.tether = { m = { a, b }, share = 0.3 } -- stale set on a non-Tether type is ignored too
	Epics.OnHit(env, state, die, {}, a, state.lastNow, 100, {})
	expectEq(next(shared), nil, "type-gated")
	place(state, 8, "XE13")
	state.board[8].mintHold, state.board[8].surgeUntil, state.board[8].surgeSpeed = 1, 99, 0.5
	local m = merge(state, 8, "XE14")
	expect(m.mintHold == nil and m.surgeUntil == nil and m.surgeSpeed == nil and m.nextAt == nil, "mint/surge cleared")
end)

test("Tether: N Tethers on one set pay each recipient the largest share, not the sum", function()
	local state = newState()
	local a = addEnemy(state, "Grunt", 1e6, 60)
	local b = addEnemy(state, "Grunt", 1e6, 58)
	for _, cell in { 1, 2, 3, 4, 5 } do
		place(state, cell, "XE12")
		state.board[cell].tether = { m = { a, b }, share = 0.3 }
	end
	local paid, calls = {}, 0
	local env = {
		damage = function(_, e, n)
			paid[e] = n
			calls += 1
		end,
	}
	local extra = {}
	Epics.OnHit(env, state, state.board[1], {}, a, state.lastNow, 1000, extra)
	expectEq(paid[b], 300, "one 30% share")
	expectEq(calls, 1, "one damage call")
	expectEq(#extra.Sh, 2, "one Sh pair")
end)

test("Surge: overlapping buffs keep the max speed and the later end", function()
	local state = newState()
	place(state, 5, "XE14")
	local die = state.board[5]
	local now = state.lastNow
	die.surgeFrom, die.surgeUntil, die.surgeSpeed = now, now + 50, 0.9
	die.nextAt = { surge = now }
	Epics.Timers(nil, state, die, DiceClasses.View("XE14", 5), now)
	expectEq(die.surgeSpeed, 0.9, "stronger buff kept")
	expectEq(die.surgeUntil, now + 50, "later end kept")
	die.surgeFrom, die.surgeUntil, die.surgeSpeed = now, now + 1, 0.1
	die.nextAt = { surge = now }
	Epics.Timers(nil, state, die, DiceClasses.View("XE14", 5), now)
	expectEq(die.surgeSpeed, 0.5, "new stronger buff wins")
	expect(die.surgeUntil > now + 1, "later end wins")
end)

test("Mint and Surge fire once after a long lock, then wait a full period", function()
	local state = newState()
	place(state, 5, "XE13")
	place(state, 6, "XE14")
	local now = state.lastNow
	state.board[5].nextAt = { mint = now - 35 }
	state.board[6].nextAt = { surge = now - 35 }
	local mp = state.mp
	Epics.Timers(nil, state, state.board[5], DiceClasses.View("XE13", 5), now)
	Epics.Timers(nil, state, state.board[6], DiceClasses.View("XE14", 5), now)
	expectEq(state.mp - mp, 10, "a single payout")
	expectEq(state.board[5].nextAt.mint, now + 10, "mint rearmed to now + every")
	expectEq(state.board[6].nextAt.surge, now + 8, "surge rearmed to now + every")
end)
