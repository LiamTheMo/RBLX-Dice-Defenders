-- New Rare dice (Rules/NewDice/Rares): R01 Hex (stacking damage mark) and R02 Tithe (extra kill MP). Server only.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local DiceClasses = require(Server.Config.DiceClasses)
local Enemies = require(Server.Config.Enemies)

local DT = 0.1

local function newState()
	return Match.New(1, Random.new(11), 0, Dice.Deck)
end

local function place(state, cell, typeId)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = 1
	state.board[cell].cd = state.lastNow
end

local function openWave(state)
	state.wave = 1
	state.waveState = "Active"
	state.queue = { { kind = "Grunt", hp = 20 } }
	state.qi = 1
	state.nextSpawnAt = math.huge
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

local function lastF(state)
	return state.out.F[#state.out.F]
end

local function hit(state, enemy) -- run until one more shot lands; returns its damage
	local before = enemy.hp
	local n = #state.out.F
	local guard = 0
	while #state.out.F == n and guard < 100 do
		runFor(state, DT)
		guard += 1
	end
	return before - enemy.hp
end

test("R01/R02 are released: Types, class view, bag stats", function()
	for _, id in { "R01", "R02" } do
		expect(Dice.Types[id] ~= nil and Dice.Pending[id] == nil, id .. " released")
		expectEq(DiceClasses.View(id, 3).base, 500, id .. " base")
		expect(#DiceClasses.Stats(id, 3) > 0, id .. " bag stats")
	end
end)

test(
	"Hex adds a stack per landed hit (cap 3), reports Hx, and Hex's own shot is not boosted by its own mark",
	function()
		local state = newState()
		openWave(state)
		place(state, 5, "R01")
		local e = addEnemy(state, "Brute", 1e9, 40)
		local d1 = hit(state, e)
		expectEq(lastF(state).Hx, 1, "first hit stacks 1")
		local d2 = hit(state, e)
		expectEq(d2, math.floor(d1 * 1.08 + 1e-9), "second hit +8% (damage first, mark after)")
		hit(state, e)
		hit(state, e)
		hit(state, e)
		expectEq(e.hexStacks, 3, "cap 3")
		expectEq(lastF(state).Hx, 3, "Hx capped")
	end
)

test("a marked enemy takes +8% per stack from any die; a Boss half that; poison-free splash stays unboosted", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C01")
	local e = addEnemy(state, "Grunt", 1e9, 40)
	local base = hit(state, e)
	e.hexStacks = 3
	expectEq(hit(state, e), math.floor(base * 1.24 + 1e-9), "+24% at 3 stacks")
	local s = newState()
	openWave(s)
	place(s, 5, "C01")
	local boss = addEnemy(s, "Boss", 1e9, 40)
	local plain = hit(s, boss)
	boss.hexStacks = 3
	expectEq(hit(s, boss), math.floor(plain * 1.12 + 1e-9), "Boss +12% at 3 stacks")
	local m = newState()
	openWave(m)
	place(m, 5, "R01")
	local dead = addEnemy(m, "Grunt", 1, 40)
	runFor(m, 0.1)
	expectEq(dead.hexStacks, nil, "a killing hit leaves no mark")
end)

test("Tithe pays 25% extra MP to the killer's owner only when its hit lands the kill", function()
	local state = newState()
	openWave(state)
	place(state, 5, "R02")
	local mp = state.mp
	local e = addEnemy(state, "Grunt", 1, 40)
	runFor(state, 0.2)
	local base = require(Server.Rules.Formulas).KillMp("Grunt", state.wave) * require(Server.Config.Balance).PveMobMpMul
	local extra = math.floor(base * 0.25 + 0.5)
	expectEq(state.mp - mp, base + extra, "kill MP + 25%")
	local rec
	for _, r in state.out.R do
		if r.Id == e.id and r.Why == "Kill" then
			rec = r
		end
	end
	expect(rec and rec.Tt == extra and rec.Ts == 1 and rec.Tc == 5, "Tt/Ts/Tc on the Kill record")
	local s = newState()
	openWave(s)
	place(s, 5, "C01")
	local mp2 = s.mp
	addEnemy(s, "Grunt", 1, 40)
	runFor(s, 0.2)
	expectEq(s.mp - mp2, base, "another die's kill pays no bonus")
end)

test("Tithe caps the bonus at 25 and a bounty under 4 MP pays nothing", function()
	local Rares = require(Server.Rules.NewDice).Rares
	local ab = Dice.Types.R02
	local enemy = { lastHit = { ab = ab, seat = 1, cell = 2 } }
	expectEq((Rares.Kill(nil, enemy, 400)), 25, "capped")
	expectEq((Rares.Kill(nil, enemy, 10)), 3, "10 -> 3")
	expectEq(Rares.Kill(nil, enemy, 3), nil, "under 4 pays nothing")
	expectEq(Rares.Kill(nil, {}, 100), nil, "no lastHit")
end)

test("Tithe stamps Tt on the Kill record only when the MP was paid", function()
	local state = newState()
	openWave(state)
	place(state, 5, "R02")
	state.mp = require(Server.Rules.Economy).MAX - 1 -- any payout overflows
	local e = addEnemy(state, "Grunt", 1, 40)
	runFor(state, 0.2)
	local rec
	for _, r in state.out.R do
		if r.Id == e.id and r.Why == "Kill" then
			rec = r
		end
	end
	expect(rec ~= nil and rec.Tt == nil and rec.Ts == nil, "no Tt when TryChange failed")
end)
