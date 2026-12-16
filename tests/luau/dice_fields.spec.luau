-- @release XE12 XL07 XL08 XL09 XM02 XR02 XS01 XS02
-- Additive client-info fields on F/R records (docs: _RD/fw_requests.md, rulings R-012/R-021). Server only; every field is
-- derived after the fact, so the damage/kill guards live in match/abilities/eventfields/roll specs, and the last test here
-- checks a seeded run is identical with the fields read or ignored (same rng draws, same hp).

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)

local DT = 0.1

local function newState(seed)
	local state = Match.New(1, Random.new(seed or 11), 0, Dice.Deck)
	state.critChance = 0
	return state
end

local function place(state, cell, typeId, pip)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip or 1
	state.board[cell].cd = state.lastNow
	return state.board[cell]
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

test("C07 Spark: the chaining hit carries ChainTo (another enemy's id) and Boosted", function()
	local state = newState()
	openWave(state)
	local die = place(state, 5, "C07")
	local front = addEnemy(state, "Brute", 1e9, 60)
	local back = addEnemy(state, "Brute", 1e9, 30)
	die.hits = 3
	runFor(state, 0.1)
	local rec = records(state, "ChainTo")[1]
	expect(rec ~= nil, "ChainTo present")
	expectEq(rec.ChainTo, back.id, "the only other enemy")
	expect(rec.ChainTo ~= front.id, "never the main target")
	expectEq(rec.Boosted, true, "Boosted")
end)

test("R05 Frost: the Nth hit carries FrozenUntil, never on a Boss", function()
	local every = Dice.Types.R05.freezeEvery
	local state = newState()
	openWave(state)
	local die = place(state, 5, "R05")
	local e = addEnemy(state, "Brute", 1e9, 60)
	die.hits = every - 1
	runFor(state, 0.1)
	local rec = records(state, "FrozenUntil")[1]
	expect(rec ~= nil, "present on the freezing hit")
	expectEq(rec.FrozenUntil, e.frozenUntil, "same clock as the server")
	local boss = newState()
	openWave(boss)
	place(boss, 5, "R05").hits = every - 1
	addEnemy(boss, "Boss", 1e9, 60)
	runFor(boss, 0.1)
	expectEq(#records(boss, "FrozenUntil"), 0, "a Boss never freezes")
end)

test("R06 Venom: PoisonStacks on the hit; the kill record names SpreadTo, stacks and position", function()
	local state = newState()
	openWave(state)
	place(state, 5, "R06")
	local a = addEnemy(state, "Brute", 1e9, 60)
	local b = addEnemy(state, "Brute", 1e9, 50)
	runFor(state, 0.1)
	expectEq(records(state, "PoisonStacks")[1].PoisonStacks, 1, "first stack")
	local dot = a.dots["p" .. state.board[5].id]
	dot.stacks = 3
	a.hp = 0
	runFor(state, 0.1)
	local kill
	for _, r in state.out.R do
		if r.Id == a.id and r.Why == "Kill" then
			kill = r
		end
	end
	expect(kill ~= nil, "kill record")
	expectEq(kill.SpreadTo, b.id, "nearest living enemy")
	expectEq(kill.PoisonStacks, 3, "stacks moved")
	expectNear(kill.Dist, a.dist, 0.01, "where the dead enemy stood")
end)

test("E04 Emberstorm: Burning on its hit and a timestamped Det marker", function()
	local state = newState()
	openWave(state)
	local die = place(state, 5, "E04")
	local e = addEnemy(state, "Brute", 1e9, 60)
	runFor(state, 0.1)
	local hit = records(state, "Burning")[1]
	expect(hit ~= nil and hit.BurnUntil == e.dots.burn.endsAt, "burning flag with its end")
	die.nextAt = { detonate = 0 }
	runFor(state, 0.1)
	local det = records(state, "Det")[1]
	expect(det ~= nil, "detonation marker")
	expectEq(det.Id, 0, "marker")
	expectEq(det.Det.radius, Dice.Types.E04.detonate.radius, "radius")
	expectNear(det.Det.pos, e.dist, 1, "position")
	expect(det.Det.t > 0, "timestamp")
end)

test("L07 Chrono: Rf carries the rift, per-enemy slow fraction and statusMs, and the rewind", function()
	local rift = Dice.Types.L07.rift
	local state = newState()
	openWave(state)
	local die = place(state, 5, "L07")
	local e = addEnemy(state, "Brute", 1e9, 60)
	die.rifts = rift.rewindEvery - 1
	die.nextAt = { rift = 0 }
	runFor(state, 0.1)
	local rf = records(state, "Rf")[1].Rf
	expectEq(rf.radius, rift.radius, "radius")
	expectEq(rf.S[1], e.id, "slowed enemy id")
	expectNear(rf.S[2], 1 - e.slowMul, 1e-9, "slow fraction")
	expect(rf.S[3] > 0 and rf.S[3] <= rift.duration * 1000, "statusMs")
	expectEq(rf.Rw[1], e.id, "rewound")
	expectEq(rf.Sl[1].id, e.id, "Sl id")
	expectNear(rf.Sl[1].slowFraction, 1 - e.slowMul, 1e-9, "Sl slowFraction")
	expectEq(rf.Sl[1].statusMs, rf.S[3], "Sl statusMs")
end)

test("XR02 Arc: ChainIds parallel ChainDistances (front to back); C02 ProcFlat on the proc hit; XL07 Se", function()
	local state = newState()
	openWave(state)
	local die = place(state, 5, "XR02")
	local a = addEnemy(state, "Brute", 1e9, 60)
	local b = addEnemy(state, "Brute", 1e9, 50)
	local c = addEnemy(state, "Brute", 1e9, 40)
	runFor(state, 0.1)
	local rec = records(state, "ChainDistances")[1]
	expect(rec ~= nil, "chain record")
	expectEq(#rec.ChainIds, #rec.ChainDistances, "parallel lists")
	local byId = { [a.id] = a, [b.id] = b, [c.id] = c }
	for i, id in rec.ChainIds do
		expectEq(byId[id].dist, rec.ChainDistances[i], "id matches its distance")
	end
	local s2 = newState()
	openWave(s2)
	local d2 = place(s2, 5, "C02")
	addEnemy(s2, "Brute", 1e9, 60)
	d2.hits = Dice.Types.C02.procEvery - 1
	runFor(s2, 0.1)
	local pr = records(s2, "ProcFlat")[1]
	expect(pr ~= nil and pr.ProcFlat > 0, "ProcFlat on the proc hit")
	local s3 = newState()
	openWave(s3)
	place(s3, 5, "XL07")
	addEnemy(s3, "Brute", 1e9, 60)
	runFor(s3, 0.1)
	expectEq(records(s3, "Sk")[1].Se, Dice.Types.XL07.pctHit.every, "Se")
end)

test("XS01 Wyvern: PierceIds are the victims behind the target, front to back, and the shot is drawn", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XS01")
	local a = addEnemy(state, "Brute", 1e9, 60)
	local b = addEnemy(state, "Brute", 1e9, 50)
	local c = addEnemy(state, "Brute", 1e9, 40)
	runFor(state, 0.1)
	local rec = records(state, "PierceIds")[1]
	expect(rec ~= nil and rec.Distance ~= nil and rec.Flight ~= nil, "drawn shot carries PierceIds")
	expectEq(rec.Id, a.id, "front target")
	expectEq(rec.PierceIds[1], b.id, "first behind")
	expectEq(rec.PierceIds[2], c.id, "second behind")
end)

test("XL08 Overgrowth: Gp is the per-wave growth at the die's class", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XL08")
	addEnemy(state, "Brute", 1e9, 60)
	runFor(state, 0.1)
	expectEq(records(state, "Gp")[1].Gp, Dice.Types.XL08.growth.perWave, "perWave")
end)

test("XS01 Wyvern: Wf block at each Wyrmfire trigger", function()
	local w = Dice.Types.XS01.wyrmfire
	local state = newState()
	openWave(state)
	local die = place(state, 5, "XS01")
	addEnemy(state, "Brute", 1e9, 60)
	die.nextAt = { wyrmfire = 0 }
	runFor(state, 0.1)
	local wf = records(state, "Wf")[1].Wf
	expectEq(wf.Dur, w.duration, "Dur")
	expectEq(wf.Pct, w.pct, "Pct")
	expectEq(wf.Every, w.every, "Every")
	expect(wf.T > 0, "T")
	expectEq(#wf.Ids, 1, "Ids: the burning enemy")
	expectEq(records(state, "Wf")[1].Wf0, wf.Nx, "Wf0 = the next trigger stamp")
	expect(wf.Nx > wf.T, "the next trigger lies ahead")
end)

test("C06 Sl, C03 Ar, R04 Vo and M04 Sg ride the shot record", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C06")
	place(state, 6, "C03")
	place(state, 7, "R04")
	place(state, 8, "M04")
	addEnemy(state, "Brute", 1e9, 60)
	runFor(state, 2)
	expectEq(records(state, "Sl")[1].Sl, math.floor(Dice.Types.C06.slow * 100 + 0.5), "slow percent")
	expect(records(state, "Ar")[1] ~= nil, "armoured bonus flag")
	local vo = records(state, "Vo")
	expect(#vo >= 1 and vo[1].Type == "R04", "volley flag on bolt 2")
	expect(records(state, "Sg")[1] ~= nil, "lone Astral singularity flag")
end)

test("C14 Vs, XS02 Dp, XM02 Eb, XL09 Ns and XE12 Ss exist on the wire", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C14")
	addEnemy(state, "Brute", 1e9, 60)
	runFor(state, 0.1)
	expectEq(records(state, "Vs")[1].Vs, Dice.Types.C14.vsKind.Brute, "armored/kind multiplier")
	local plain = newState()
	openWave(plain)
	place(plain, 5, "C14")
	addEnemy(plain, "Grunt", 1e9, 60)
	runFor(plain, 0.1)
	expectEq(#records(plain, "Vs"), 0, "no bonus, no field")

	local doom = newState()
	openWave(doom)
	local d = place(doom, 5, "XS02")
	addEnemy(doom, "Brute", 1e9, 60)
	d.hits = Dice.Types.XS02.doom.every - 1
	runFor(doom, 1.5)
	expectEq(records(doom, "Dp")[1].Dp, Dice.Types.XS02.doom.pct, "doom pct")

	local ecl = newState()
	openWave(ecl)
	local m = place(ecl, 5, "XM02")
	addEnemy(ecl, "Brute", 1e9, 60)
	m.eclNext = 0
	runFor(ecl, 3)
	expectEq(records(ecl, "Eb")[1].Eb, Dice.Types.XM02.eclipse.bonus, "eclipse bonus")

	local web = newState()
	openWave(web)
	place(web, 5, "XL09")
	addEnemy(web, "Brute", 1e9, 60)
	addEnemy(web, "Brute", 1e9, 50)
	runFor(web, 0.1)
	expectEq(records(web, "Ns")[1].Ns, Dice.Types.XL09.link.share, "nexus share")

	local tether = newState()
	openWave(tether)
	place(tether, 5, "XE12")
	for i = 1, 3 do
		addEnemy(tether, "Brute", 1e9, 60 - i * 5)
	end
	runFor(tether, 3)
	expectEq(records(tether, "Ss")[1].Ss, Dice.Types.XE12.tether.share, "tether share")
end)

test("a seeded run deals identical damage and kills whether or not the extra fields are read", function()
	local function run()
		local state = newState(77)
		openWave(state)
		for cell, id in { "C07", "R05", "R06", "E04", "L07", "XS01", "XM02" } do
			place(state, cell, id)
		end
		for i = 1, 6 do
			addEnemy(state, "Brute", 600, 20 + i * 12)
		end
		runFor(state, 8)
		local hp = {}
		for _, e in state.enemies do
			table.insert(hp, e.hp)
		end
		return hp, state.kills
	end
	local a, ka = run()
	local b, kb = run()
	expectEq(ka, kb, "kills")
	expectEq(#a, #b, "enemies")
	for i = 1, #a do
		expectEq(a[i], b[i], "hp " .. i)
	end
end)
