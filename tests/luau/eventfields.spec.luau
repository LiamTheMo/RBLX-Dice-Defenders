-- @release XL02 XR02
-- Informational F-record fields the client waits for (shipped dice whose effects never played): XR02 ChainDistances,
-- E04 Detonated/BlastRadius, E01 CopiedCell, E07 PullUntil/PullIds, XL02 TransformedCell, C07 Boosted on the 4th hit.
-- Server only; no gameplay number is touched here (the damage specs in abilities.spec cover those).

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)

local DT = 0.1

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.critChance = 0
	return state
end

local function place(state, cell, typeId, pip)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip or 1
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

local function records(state, field)
	local list = {}
	for _, f in state.out.F do
		if f[field] ~= nil then
			table.insert(list, f)
		end
	end
	return list
end

test("XR02 Arc stamps the path distance of each cascade target, nearest-behind first", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XR02")
	addEnemy(state, "Brute", 1e6, 60)
	local b = addEnemy(state, "Brute", 1e6, 40)
	local c = addEnemy(state, "Brute", 1e6, 30)
	addEnemy(state, "Brute", 1e6, 10)
	runFor(state, 0.1)
	local rec = records(state, "ChainDistances")[1]
	expect(rec ~= nil, "the shot carries ChainDistances")
	expectEq(#rec.ChainDistances, 2, "two cascade hits (40% and 20%)")
	expectNear(rec.ChainDistances[1], b.dist, 1, "second enemy")
	expectNear(rec.ChainDistances[2], c.dist, 1, "third enemy")
	local plain = newState()
	openWave(plain)
	place(plain, 5, "C01")
	addEnemy(plain, "Brute", 1e6, 60)
	runFor(plain, 0.1)
	expectEq(#records(plain, "ChainDistances"), 0, "dice without a cascade never carry it")
end)

test("E04 Emberstorm flags exactly the first shot after a detonation that hit a burn", function()
	local state = newState()
	openWave(state)
	place(state, 5, "E04")
	local e = addEnemy(state, "Brute", 1e9, 60)
	e.dots = { burn = { dps = 400, endsAt = state.lastNow + 3, burn = true } }
	state.board[5].nextAt = { detonate = 0 }
	runFor(state, 3)
	local flagged = records(state, "Detonated")
	expectEq(#flagged, 1, "once")
	expectEq(flagged[1].BlastRadius, 10, "the real blast radius")
	local quiet = newState()
	openWave(quiet)
	place(quiet, 5, "E04")
	addEnemy(quiet, "Brute", 1e9, 60)
	quiet.board[5].nextAt = { detonate = 0 }
	runFor(quiet, 1)
	expectEq(#records(quiet, "Detonated"), 0, "a detonation with no burning enemy is not announced")
end)

test("E01 Mirror: a marker names the die it copied, only when pips actually changed", function()
	local state = newState()
	state.deck = { "E01" }
	state.mp = 1e6
	place(state, 6, "R06", 5)
	local ok = Match.TrySummon(state)
	expect(ok, "summoned")
	local marker = records(state, "CopiedCell")[1]
	expect(marker ~= nil, "marker emitted")
	expectEq(marker.Id, 0, "Id = 0 marker")
	expectEq(marker.Damage, 0, "no damage")
	expectEq(marker.CopiedCell, 6, "source cell")
	expectEq(state.board[marker.Cell].type, "E01", "at the Mirror")
	local flat = newState()
	flat.deck = { "E01" }
	flat.mp = 1e6
	Match.TrySummon(flat)
	expectEq(#records(flat, "CopiedCell"), 0, "no higher pip: no marker")
end)

test("E07 Gravity: one marker lists every pulled or slowed enemy with PullUntil", function()
	local state = newState()
	openWave(state)
	place(state, 5, "E07")
	local grunt = addEnemy(state, "Grunt", 1e9, 60)
	local boss = addEnemy(state, "Boss", 1e9, 40)
	state.board[5].nextAt = { pull = 0 }
	runFor(state, 0.1)
	local list = records(state, "PullUntil")
	expectEq(#list, 1, "one marker")
	expectEq(list[1].Id, 0, "Id = 0 marker")
	expect(table.find(list[1].PullIds, grunt.id) ~= nil and table.find(list[1].PullIds, boss.id) ~= nil, "both ids")
	expect(list[1].PullUntil > state.lastNow - DT, "an end time")
	expect(list[1].Pn > state.lastNow, "Pn = the next pull stamp")
	expect(#list[1].Pb == 1 and list[1].Pb[1] == boss.id, "Pb lists the Boss in range")
	runFor(state, 2)
	expectEq(#records(state, "PullUntil"), 1, "not again before the next pull")
end)

test("XL02 Forge: a merge next to it emits a marker pointing at the merged die", function()
	local state = newState()
	state.deck = { "C01", "C02", "C03" }
	place(state, 3, "XL02") -- above the landing cell 8
	place(state, 7, "C03")
	place(state, 8, "C03")
	state.lastNow += 10
	expect(Match.TryMerge(state, 7, 8), "merged")
	local marker = records(state, "TransformedCell")[1]
	expect(marker ~= nil, "marker emitted")
	expectEq(marker.Id, 0, "Id = 0 marker")
	expectEq(marker.Type, "XL02", "from the Forge")
	expectEq(marker.Cell, 3, "forge cell")
	expectEq(marker.TransformedCell, 8, "merged die cell")
	local far = newState()
	far.deck = { "C01", "C02", "C03" }
	place(far, 7, "C03")
	place(far, 8, "C03")
	expect(Match.TryMerge(far, 7, 8), "merged")
	expectEq(#records(far, "TransformedCell"), 0, "no Forge near: no marker")
	local left = newState() -- the Forge touches only the cell the dragged die left (7), not where it lands (8)
	left.deck = { "C01", "C02", "C03" }
	place(left, 2, "XL02")
	place(left, 7, "C03")
	place(left, 8, "C03")
	expect(Match.TryMerge(left, 7, 8), "merged")
	expectEq(#records(left, "TransformedCell"), 0, "Forge next to the origin only: no proc")
end)

test("C07 Spark: Boosted marks the chaining 4th hit only", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C07")
	addEnemy(state, "Brute", 1e9, 60)
	state.board[5].hits = 2
	runFor(state, 0.1)
	expectEq(#records(state, "Boosted"), 0, "3rd hit is plain")
	state.board[5].cd = state.lastNow
	runFor(state, 0.1)
	local boosted = records(state, "Boosted")
	expectEq(#boosted, 1, "4th hit is boosted")
end)
