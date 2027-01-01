-- @release XL02
-- Formulas, breach/loss, boss warning, kill MP, perk damage, First
-- targeting, layout geometry, and a scripted endless run.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Formulas = require(Server.Rules.Formulas)
local Balance = require(Server.Config.Balance)
local CoopWaves = require(Server.Config.CoopWaves)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)

require(game:GetService("ServerStorage").TestSupport.PilotKits).Use(require(Server.Config.Movesets)) -- the test kits, not the live ones

local DT = 0.1

local function newState(now)
	local state = Match.New(1, Random.new(11), now or 0, Dice.Deck)
	state.infiniteHpMul = 1 -- the specs below assume the unscaled enemy HP
	return state
end

local function place(state, cell, typeId, pip)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip or 1
end

-- An Active wave that never spawns or clears on its own (one queued enemy whose
-- spawn time is never reached), so a spec controls the enemies by hand.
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

test("wave formulas", function()
	expectNear(Formulas.SpawnInterval(1), 1.593, 1e-9, "interval 1")
	expectNear(Formulas.SpawnInterval(10), 1.53, 1e-9, "interval 10")
	expectEq(Formulas.SpawnInterval(1000), 0.35, "interval floor")
	expectEq(Formulas.SpeedMul(1), 1, "speed 1")
	expectNear(Formulas.SpeedMul(10), 1.054, 1e-9, "speed 10")
	expectEq(Formulas.SpeedMul(500), 1.6, "speed cap")
	expectEq(Formulas.RewardGold(0), 0, "reward 0")
	expectEq(Formulas.RewardGold(10), 240, "reward 10: 1.5 x the wave gems (15 / 30 / 45 a wave)")
	expectEq(Formulas.RewardXp(10), 100, "xp 10")
	local gems = {}
	for w = 1, 10 do
		gems[w] = Formulas.WaveGems(w)
	end
	expectEq(
		table.concat(gems, ","),
		"10,10,20,10,30,10,10,20,10,30",
		"gems: Random Dice's 1,1,2,1,3 cycle x10 (mini-boss 20, boss 30)"
	)
	expectEq(Formulas.RewardGems(0), 0, "gems 0")
	expectEq(Formulas.RewardGems(15), 240, "gems 15")
	local expect = {
		[35] = 30,
		[36] = 20,
		[37] = 60,
		[40] = 20,
		[111] = 60,
		[112] = 40,
		[113] = 120,
		[499] = 120,
		[500] = 60,
		[501] = 180,
		[1000] = 60,
		[1001] = 240,
		[1500] = 80,
		[1501] = 300,
		[1502] = 100,
	}
	for w, g in expect do
		expectEq(Formulas.WaveGems(w), g, "gems wave " .. w)
	end
end)

test("perk damage: hitDamage = max(1, floor(base * perk * tierMul)) plus flat, no pip term", function()
	expectEq(Formulas.HitDamage("C01", "Grunt"), 157, "pebble vs grunt (x1.05)")
	expectEq(Formulas.HitDamage("C01", "Runner"), 150, "pebble vs runner (no perk)")
	expectEq(Formulas.HitDamage("C03", "Brute"), 319, "hammer vs armored x1.12")
	expectEq(Formulas.HitDamage("C03", "Grunt"), 285, "hammer vs grunt")
	expectEq(Formulas.HitDamage("C03", "Boss"), 285, "boss is not armored")
	expectEq(Formulas.HitDamage("C05", "Boss"), 210, "longshot has no boss penalty")
	expectEq(Formulas.HitDamage("C05", "Grunt"), 210, "longshot vs grunt")
	expectEq(Formulas.HitDamage("C04", "Grunt"), 65, "Twinshot base damage per projectile")
	expectEq(Formulas.HitDamage("C02", "Grunt"), 85, "needle plain")
	expectEq(Formulas.HitDamage("C02", "Grunt", 150), 235, "needle with proc")
	expectEq(Formulas.HitDamage("C04", "Grunt") >= 1, true, "never below 1")
end)

test("layout: path length, clamped PositionAt, constant Y, camera, cell grid", function()
	expect(Layout.PathLength >= 110 and Layout.PathLength <= 150, "path length " .. Layout.PathLength)
	local crossing = Layout.PathLength / Enemies.Kinds.Grunt.speed
	expect(crossing >= 18 and crossing <= 25, "grunt crossing ~20 s: " .. crossing)
	expect(Layout.PositionAt(-5) == Layout.Waypoints[1], "clamped below")
	expect(Layout.PositionAt(0) == Layout.Waypoints[1], "start")
	expect(Layout.PositionAt(Layout.PathLength) == Layout.Waypoints[#Layout.Waypoints], "end")
	expect(Layout.PositionAt(1e9) == Layout.Waypoints[#Layout.Waypoints], "clamped above")
	for d = 0, Layout.PathLength, 3 do
		expectEq(Layout.PositionAt(d).Y, Layout.Y, "constant Y at " .. d)
	end
	local a, b = Layout.PositionAt(40), Layout.PositionAt(41)
	local real = 0
	for i = 2, #Layout.Waypoints do
		real += (Layout.Waypoints[i] - Layout.Waypoints[i - 1]).Magnitude
	end
	expectNear(
		(b - a).Magnitude,
		real / Layout.PathLength,
		1e-6,
		"constant speed along a segment (real route onto balance studs)"
	)
	expectEq(
		Layout.PositionAt(Layout.CoopJunction, 1, 2),
		Layout.PositionAt(Layout.CoopJunction, 2, 2),
		"co-op lanes meet at the junction"
	)
	expect(Layout.PositionAt(0, 1, 2) ~= Layout.PositionAt(0, 2, 2), "co-op lanes start apart")
	expect(Layout.Camera.Position ~= nil and Layout.Camera.LookAt ~= nil, "camera")
	expectEq(Balance.BoardCells, Layout.COLS * Layout.ROWS, "board size matches layout")
	expect(Layout.CellPosition(1).X < Layout.CellPosition(5).X, "row-major columns")
	expect(Layout.CellPosition(1).Z < Layout.CellPosition(11).Z, "row-major rows")
	expectEq(Layout.CellPosition(8).X, Layout.ORIGIN.X, "centre cell on the arena origin")
	expectEq(Layout.CellPosition(8).Z, Layout.ORIGIN.Z, "centre cell on the arena origin")
	for _, point in Layout.Waypoints do
		expect(point.X >= 500, "arena clear of the lobby map")
	end
end)

test("layout: duel arena (two boards, two U routes, 124-stud scaling, pads match the model)", function()
	local O = Layout.DUEL_ORIGIN
	expectEq(Layout.ArenaOf(1), "Solo", "legacy 1")
	expectEq(Layout.ArenaOf(2), "Coop", "legacy 2")
	expectEq(Layout.ArenaOf("Duel"), "Duel", "duel key")
	expect(Layout.PositionAt(0, 1, "Duel") ~= Layout.PositionAt(0, 2, "Duel"), "duel seats start apart")
	expect(
		Layout.PositionAt(Layout.PathLength, 1, "Duel") ~= Layout.PositionAt(Layout.PathLength, 2, "Duel"),
		"duel seats end apart"
	)
	for seat = 1, 2 do
		local points = Layout.Path(seat, "Duel")
		expectEq(Layout.PositionAt(-5, seat, "Duel"), points[1], "clamped below")
		expectEq(Layout.PositionAt(1e9, seat, "Duel"), points[#points], "clamped above")
		expectEq(Layout.PositionAt(Layout.PathLength, seat, "Duel"), points[#points], "end")
		for d = 0, Layout.PathLength, 3 do
			expectEq(Layout.PositionAt(d, seat, "Duel").Y, Layout.Y, "constant Y at " .. d)
		end
		local real = 0
		for i = 2, #points do
			real += (points[i] - points[i - 1]).Magnitude
		end
		local a, b = Layout.PositionAt(40, seat, "Duel"), Layout.PositionAt(41, seat, "Duel")
		expectNear((b - a).Magnitude, real / Layout.PathLength, 1e-6, "constant speed on the first leg")
	end
	-- Rift Dungeon duel: seat 1 board west (x -28), seat 2 east (x 28); each route starts at its outer portal, ends at its exit gate.
	expectNear((Layout.Path(1, "Duel")[1] - O).X, -56, 1e-6, "seat 1 portal x")
	expectNear((Layout.Path(1, "Duel")[1] - O).Z, -20, 1e-6, "seat 1 portal z")
	expectNear((Layout.Path(2, "Duel")[1] - O).X, 56, 1e-6, "seat 2 portal x")
	local boardX = { -28, 28 }
	for seat = 1, 2 do
		for cell = 1, 15 do
			local c = Layout.CellPosition(cell, seat, "Duel") - O
			expectNear(c.X, boardX[seat] + (((cell - 1) % 5) - 2) * 6, 1e-6, "pad x seat " .. seat .. " cell " .. cell)
			expectNear(c.Z, (((cell - 1) // 5) - 1) * 6, 1e-6, "pad z seat " .. seat .. " cell " .. cell)
			expectEq(c.Y, Layout.Y, "pad Y")
		end
	end
	expectEq(Layout.CellPosition(1, 1, 2), Layout.CellPosition(1, 1, "Coop"), "numeric key = name")
	expect(
		Layout.DuelCamera(1).Position.Z > Layout.DuelCamera(1).LookAt.Z,
		"world 1: every seat sees the room from the south"
	)
	expectEq(Layout.DuelCamera(1), Layout.DuelCamera(2), "both duel seats share one view")
end)

test("display data covers every die and enemy; pip 7 shows as 7 star", function()
	for _, id in { "C01", "C02", "C03", "C04", "C05" } do
		expect(Display.Dice[id] ~= nil and Display.Dice[id].Name ~= nil, "dice " .. id)
	end
	for kind in Enemies.Kinds do
		expect(Display.Enemies[kind] ~= nil, "enemy " .. kind)
	end
	expectEq(Display.PipLabel(3), "3", "pip 3")
	expectEq(Display.PipLabel(6), "6", "pip 6")
	expectEq(Display.PipLabel(7), "7\u{2605}", "pip 7")
end)

test("first wave starts 4 s after Start and spawns on schedule", function()
	local state = newState(100)
	expectEq(state.nextWaveAt, 104, "first wave at +4")
	runFor(state, 3.5)
	expectEq(state.wave, 0, "not yet")
	runFor(state, 1)
	expectEq(state.wave, 1, "wave 1 started")
	expectEq(state.waveState, "Active", "active")
	expectEq(#state.queue, 10, "ten spawns queued")
	expectEq(#state.enemies >= 1, true, "first enemy out")
	local batch = Match.TakeOut(state)
	expectEq(batch.S[1].Kind, "Grunt", "spawn record kind")
	expectEq(
		batch.S[1].Hp,
		CoopWaves.Next(1, CoopWaves.InitialHp)[1].hp,
		"spawn record hp: the wave model's first slot"
	)
	expectNear(batch.S[1].Speed, 6 * Balance.PveSpeed.Grunt, 1e-9, "wave 1 speed")
	local again = Match.TakeOut(state)
	expectEq(#again.S, 0, "outbox drained")
end)

test("breach costs the kind's lives, loss at 0, no reward state change by Match", function()
	expectEq(Balance.StartLives, 3, "start lives")
	local state = newState()
	expectEq(state.lives, Balance.StartLives, "fresh match lives = snapshot MaxLives")
	openWave(state)
	addEnemy(state, "Grunt", 80, Layout.PathLength - 0.1)
	runFor(state, 0.3)
	expectEq(state.lives, 2, "grunt breach -1")
	expectEq(#state.enemies, 0, "removed")
	local batch = Match.TakeOut(state)
	expectEq(batch.R[1].Why, "Breach", "breach record")

	for kind, cost in { Brute = 2, Boss = 2 } do
		local s = newState()
		openWave(s)
		addEnemy(s, kind, 1000, Layout.PathLength - 0.1)
		runFor(s, 0.5)
		expectEq(s.lives, 3 - cost, kind .. " breach")
	end

	local dying = newState()
	dying.lives = 1
	openWave(dying)
	addEnemy(dying, "Grunt", 80, Layout.PathLength - 0.1)
	runFor(dying, 0.3)
	expectEq(dying.phase, "Ended", "ended")
	expectEq(dying.result, "Lost", "lost")
	expectEq(dying.lives, 0, "lives floor at 0")
	local brute = newState()
	brute.lives = 1
	openWave(brute)
	addEnemy(brute, "Brute", 1000, Layout.PathLength - 0.1)
	runFor(brute, 0.5)
	expect(brute.lives == 0 and brute.phase == "Ended" and brute.result == "Lost", "Brute breach at 1 life loses")
	expectEq(dying.rewardGranted, false, "Match never grants")
	local before = dying.lastNow
	Match.Step(dying, before + 5)
	expectEq(dying.lastNow, before, "no stepping after the end")
end)

test("an undefended run is lost after the breaches add up", function()
	local state = newState()
	runFor(state, 600)
	expectEq(state.phase, "Ended", "ended")
	expectEq(state.result, "Lost", "lost")
	expectEq(state.lives, 0, "lives 0")
end)

test("kill MP bands and kind multipliers", function()
	local bands =
		{ [1] = 10, [5] = 10, [6] = 20, [10] = 20, [11] = 30, [15] = 30, [16] = 40, [20] = 40, [21] = 50, [99] = 50 }
	for w, band in bands do
		expectEq(Formulas.KillMp("Grunt", w), band, "grunt w" .. w)
		expectEq(Formulas.KillMp("Runner", w), band, "runner w" .. w)
		expectEq(Formulas.KillMp("Brute", w), band * 5, "brute w" .. w)
		expectEq(Formulas.KillMp("Boss", w), band * 10, "boss w" .. w)
	end
	for kind, expected in { Grunt = 20, Runner = 20, Brute = 50, Boss = 100 } do -- a mob pays double outside a Duel (half as many come)
		local state = newState()
		state.mp = 0
		state.autoUlt = "Off" -- Gate Maul pip 7 would auto-cast Gate Slam (Rules/Moveset) before its shot
		openWave(state)
		place(state, 5, "C03", 7) -- Hammer pip 7: one-shots any 1 hp target
		local enemy = addEnemy(state, kind, 1, 55)
		runFor(state, 2)
		expect(enemy.hp <= 0, kind .. " died")
		expectEq(state.mp, expected, kind .. " kill mp")
		local batch = Match.TakeOut(state)
		local why
		for _, r in batch.R do
			if r.Id == enemy.id then
				why = r.Why
			end
		end
		expectEq(why, "Kill", kind .. " removal reason")
		expectEq(batch.F[1].Type, "C03", "attack identifies the firing die")
		expectEq(batch.F[1].Distance, enemy.dist, "Hammer keeps the lethal impact position")
	end
end)

test("all Common dice report confirmed hits and the visual ability flags", function()
	for _, id in { "C01", "C02", "C03", "C04", "C05", "C06", "C07" } do
		local state = newState()
		openWave(state)
		place(state, 5, id, 1)
		local target = addEnemy(state, "Grunt", 1000, 1)
		local cfg = Dice.Types[id]
		state.board[5].hits = (cfg.procEvery or 1) - 1
		Match.Step(state, state.lastNow + DT)
		local batch = Match.TakeOut(state)
		expectEq(#batch.F, cfg.shots or 1, id .. " shot count")
		for _, shot in batch.F do
			expectEq(shot.Type, id, "effect identifier")
			expectEq(shot.Distance, target.dist, id .. " confirmed impact position")
			expectEq(shot.Boosted, if cfg.procEvery then true else nil, id .. " boosted impact")
			expectEq(shot.Slowed, if cfg.slow then true else nil, id .. " slow marker")
		end
	end
end)

test("Global First: the alive enemy closest to the exit is hit, wherever it is", function()
	local state = newState()
	openWave(state)
	place(state, 1, "C01", 1) -- cell 1 at (-12, -6), far from the enemies below
	local back = addEnemy(state, "Brute", 5000, 50)
	local front = addEnemy(state, "Brute", 5000, 100) -- (22, 19): ~40 studs from the die
	local mid = addEnemy(state, "Brute", 5000, 56)
	Match.Step(state, state.lastNow + DT)
	expect(front.hp < front.maxHp, "closest to the exit was hit despite distance")
	expectEq(back.hp, back.maxHp, "back untouched")
	expectEq(mid.hp, mid.maxHp, "middle untouched")
	local batch = Match.TakeOut(state)
	local shot = batch.F[1]
	expect(shot and shot.Cell == 1 and shot.Id == front.id and shot.Type == "C01", "Pebble attack record")
	expectEq(shot.Distance, front.dist, "confirmed impact distance")
	expect(#batch.H >= 1 and batch.H[1].Id == front.id, "hp record")
end)

test("Needle: every 6th hit of that die adds 75 flat damage", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C02", 1)
	local target = addEnemy(state, "Brute", 100000, 50)
	local deltas, last, t = {}, target.hp, state.lastNow
	for _ = 1, 80 do
		t += DT
		Match.Step(state, t)
		local batch = Match.TakeOut(state)
		if target.hp ~= last then
			table.insert(deltas, last - target.hp)
			expectEq(#batch.F, 1, "one visual event for the hit")
			local shot = batch.F[1]
			expectEq(shot.Type, "C02", "Needle attack record")
			expectEq(shot.Distance, target.dist, "confirmed impact distance")
			expectEq(shot.Boosted, if #deltas % 6 == 0 then true else nil, "only the sixth hit brightens")
			last = target.hp
		else
			expectEq(#batch.F, 0, "no attack effect without a hit")
		end
	end
	expect(#deltas >= 12, "enough hits: " .. #deltas)
	for i, d in deltas do
		expectEq(d, if i % 6 == 0 then 160 else 85, "hit " .. i)
	end
end)

test("every projectile carries the server's flight time and a slower die flies longer; overkill is reported", function()
	local ProjectileFlight = require(game:GetService("ReplicatedStorage").Shared.ProjectileFlight)
	local flights = {}
	for _, id in { "C02", "C03" } do -- Needle 170 studs/s, Hammer 145
		local state = newState()
		openWave(state)
		place(state, 5, id, 1)
		local enemy = addEnemy(state, "Brute", 1e6, 55)
		Match.Step(state, state.lastNow + DT)
		local shot = Match.TakeOut(state).F[1]
		expectEq(
			shot.Flight,
			ProjectileFlight.Seconds(id, 5, 1, enemy.seat, enemy.dist, state.mode or state.playerCount),
			id .. " flight comes from the shared formula"
		)
		expect(shot.Flight > 0 and shot.Flight < 1, id .. " flight is a fraction of a second")
		flights[id] = shot.Flight
	end
	expect(flights.C03 > flights.C02, "the slower die's shot stays in the air longer")

	local state = newState()
	openWave(state)
	place(state, 5, "C03", 7) -- Hammer pip 7 hits far harder than 1 hp
	local enemy = addEnemy(state, "Grunt", 1, 55)
	Match.Step(state, state.lastNow + DT)
	local record = Match.TakeOut(state).H[1]
	expectEq(record.Hp, 0, "hp is clamped at 0 on the wire")
	expect(
		record.Over ~= nil and record.Over > 0,
		"the overshoot rides along so the client can find the lethal landing"
	)
	expectEq(record.Id, enemy.id, "record belongs to the enemy")
end)

test("Twinshot targets the front and uniformly samples the living enemies", function()
	local solo = newState()
	openWave(solo)
	place(solo, 5, "C04", 1)
	local only = addEnemy(solo, "Brute", 6, 56)
	Match.Step(solo, solo.lastNow + DT)
	local batch = Match.TakeOut(solo)
	expectEq(#batch.F, 2, "both shots emitted when the first one is lethal")
	expectEq(#batch.R, 1, "kill counted once")
	for i, shot in batch.F do
		expectEq(shot.Id, only.id, "same target")
		expectEq(shot.Distance, only.dist, "confirmed impact distance")
		expectEq(shot.Lane, if i == 1 then 1 else -1, "separate visual lanes")
		expectEq(shot.SharedTarget, true, "shared target uses two impact offsets")
	end

	-- the second shot picks a different living enemy with Twinshot's chance (50% at class 1), else joins the front enemy
	for roll = 1, 2 do
		local state = newState()
		openWave(state)
		place(state, 5, "C04", 1)
		state.critChance = 0
		local rear = addEnemy(state, "Brute", 5000, 40)
		addEnemy(state, "Brute", 0, 62)
		local front = addEnemy(state, "Brute", 5000, 56)
		local middle = addEnemy(state, "Brute", 5000, 50)
		local others = { rear, middle } -- the living enemies except the front, in enemy order
		state.rng = {
			NextNumber = function()
				return 0.25 -- under the 50% chance: a different enemy
			end,
			NextInteger = function(_, min, max)
				expectEq(min, 1, "first living index")
				expectEq(max, #others, "every living enemy but the front, the dead skipped")
				return roll
			end,
		}
		Match.Step(state, state.lastNow + DT)
		local fired = Match.TakeOut(state).F
		expectEq(#fired, 2, "two actual attack records")
		expectEq(fired[1].Id, front.id, "first shot always targets the front")
		expectEq(fired[2].Id, others[roll].id, "second shot picks another living enemy")
		expectEq(fired[2].Distance, others[roll].dist, "random target impact distance")
		expectEq(fired[2].SharedTarget, nil, "a different target offsets nothing")
		expectEq(front.maxHp - front.hp, 65, "front took one shot")
		expectEq(others[roll].maxHp - others[roll].hp, 65, "the picked enemy took the other")
	end

	local state = newState()
	openWave(state)
	place(state, 5, "C04", 1)
	state.critChance = 0
	local front = addEnemy(state, "Brute", 5000, 56)
	addEnemy(state, "Brute", 5000, 40)
	state.rng = {
		NextNumber = function()
			return 0.75 -- over the chance: both shots hit the front enemy
		end,
		NextInteger = function()
			return 1
		end,
	}
	Match.Step(state, state.lastNow + DT)
	local fired = Match.TakeOut(state).F
	expectEq(fired[2].Id, front.id, "over the chance the second shot joins the first")
	expectEq(fired[2].SharedTarget, true, "shared target")
end)

test("a new enemy cannot be hit until Balance.SpawnGrace has passed", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C03", 1)
	state.critChance = 0
	local enemy = addEnemy(state, "Brute", 1e9, 5)
	enemy.bornAt = state.lastNow -- just spawned
	runFor(state, Balance.SpawnGrace - 0.2)
	expectEq(enemy.hp, enemy.maxHp, "untouched during the grace")
	runFor(state, 0.5)
	expect(enemy.hp < enemy.maxHp, "hit once the grace is over")
end)

test("cooldown does not bank while idle, and a die fires at most twice per tick", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C02", 1)
	runFor(state, 5) -- idle for 5 s with nothing to shoot
	local target = addEnemy(state, "Brute", 100000, 56)
	local hp0 = target.hp
	Match.Step(state, state.lastNow + DT)
	expect(hp0 - target.hp <= 320, "idle time did not bank a burst")
end)

test("a summoned die lands exactly one hit in its first tick", function()
	local state = newState(100)
	openWave(state)
	state.lastNow = 100
	Match.Step(state, 100.1) -- long-running: clock well past 0
	expect(Match.TrySummon(state), "summon")
	local die
	for _, d in state.board do
		die = die or d or nil
	end
	addEnemy(state, "Brute", 100000, 50)
	Match.Step(state, state.lastNow + DT)
	expectEq(die.hits, 1, "one hit, no catch-up from cd = 0")
end)

test("endless run warns before the wave 10 boss; historical waves use the shared queue", function()
	local state = newState()
	state.critChance = 0 -- a crit can kill the boss in the step it spawns, which this spec samples
	for cell = 1, 15 do
		place(state, cell, if cell % 2 == 0 then "C03" else "C05", 7)
	end
	state.mp = 0
	-- wave -> lead seconds; waves now follow a clear at once (nextWaveAt = now, WaveGap unused), so the lead is 0
	local warned = {}
	local lastWarn
	local bossAtWave, bossSpawn = {}, {}
	local queues = {}
	local t = 0
	for _ = 1, 40000 do
		if state.phase ~= "Playing" or state.wave > 10 then
			break
		end
		t += DT
		Match.Step(state, t)
		if state.waveState == "Prep" and state.bossAt ~= nil and lastWarn ~= state.bossAt then
			lastWarn = state.bossAt
			warned[state.wave + 1] = state.bossAt - t
		end
		if state.waveState == "Active" and CoopWaves.IsBoss(state.wave) and bossAtWave[state.wave] == nil then
			bossAtWave[state.wave] = state.bossAt
		end
		for _, enemy in state.enemies do
			if enemy.kind == "Boss" and bossSpawn[state.wave] == nil then
				bossSpawn[state.wave] = enemy.spawnAt
			end
		end
		if state.waveState == "Active" and queues[state.wave] == nil then
			queues[state.wave] = table.clone(state.queue)
		end
		Match.TakeOut(state)
	end
	expectEq(state.phase, "Playing", "no win: the run goes on past wave 10")
	expectEq(state.result, nil, "no result")
	expect(state.wavesCompleted >= 10, "ten waves cleared")
	expectEq(state.wave, 11, "wave 11 started")
	expectEq(state.lives, 3, "no breaches")
	expectEq(warned[3], nil, "miniboss is not a boss wave")
	expect(warned[5] ~= nil and warned[5] >= 0, "warning before wave 5: " .. tostring(warned[5]))
	expect(warned[10] ~= nil and warned[10] >= 0, "warning before wave 10: " .. tostring(warned[10]))
	expectEq(warned[6], nil, "no warning before wave 6")
	expectEq(warned[8], nil, "wave 8 is a miniboss wave")
	for _, w in { 5, 10 } do
		expect(
			bossAtWave[w] ~= nil and bossSpawn[w] ~= nil and math.abs(bossAtWave[w] - bossSpawn[w]) <= DT,
			"wave "
				.. w
				.. " bossAt is the Boss spawn time: "
				.. tostring(bossAtWave[w])
				.. " vs "
				.. tostring(bossSpawn[w])
		)
	end
	expectEq(#queues[2], 10, "ordinary wave size")
	expectEq(queues[4][1].kind, "Brute", "wave 4 first-slot miniboss")
	expectEq(queues[4][10].kind, "Runner", "wave 4 last-slot runner")
	expectEq(queues[9][1].kind, "Brute", "wave 9 first-slot miniboss")
	expectEq(#queues[5], 1, "wave 5 is a single boss")
	expectEq(#queues[10], 1, "boss replaces the wave")
	expectEq(queues[10][1].hp, CoopWaves.Next(10, 4600)[1].hp, "wave 10 boss: the chain starts at 4600")
end)

test("max 90 alive: spawns wait and are never dropped", function()
	local state = newState()
	state.wave = 1
	state.waveState = "Active"
	state.queue = table.create(3, { kind = "Grunt", hp = 20 })
	state.qi = 1
	state.nextSpawnAt = 0
	for _ = 1, Balance.MaxAlive do
		addEnemy(state, "Brute", 1e9, 0).spawnAt = state.lastNow
	end
	runFor(state, 2)
	expectEq(#state.enemies, 90, "capped")
	expectEq(state.qi, 1, "nothing consumed from the queue")
	state.enemies = {}
	runFor(state, 0.5)
	expect(state.qi > 1 and #state.enemies >= 1, "spawns resume")
	runFor(state, 10)
	expectEq(state.qi, 4, "every queued enemy eventually spawned")
end)

test("Finish ends once with a valid result; Ended match ignores intents", function()
	local state = newState()
	expect(not Match.Finish(state, "Nope"), "invalid result")
	expect(Match.Finish(state, "Aborted"), "abort")
	expectEq(state.result, "Aborted", "result")
	expect(not Match.Finish(state, "Lost"), "only once")
	expect(not Match.Finish(state, "Won"), "Won is no result")
	expectEq(state.result, "Aborted", "result kept")
	local ok, code = Match.TrySummon(state)
	expect(not ok and code == "WrongPhase", "no summon after end")
end)

test("summons and merges draw only from the passed deck, which Match copies", function()
	local deck = { "C03", "C03", "C03", "C03", "C03" }
	local state = Match.New(1, Random.new(4), 0, deck)
	expect(state.deck ~= deck, "own copy")
	deck[1] = "C01" -- caller mutation must not leak in
	state.mp = 100000
	for _ = 1, 6 do
		state.mp = 100000
		expect(Match.TrySummon(state), "summon")
	end
	for _, die in state.board do
		if die then
			expectEq(die.type, "C03", "only the deck type")
		end
	end
	local cells = {}
	for i, die in state.board do
		if die then
			table.insert(cells, i)
		end
	end
	expect(Match.TryMerge(state, cells[1], cells[2]), "merge")
	expectEq(state.board[cells[2]].type, "C03", "merge result from the deck")
end)

test("firstPair: the second die repeats the first, on that seat only; the third is random again", function()
	local function types(board)
		local list = {}
		for _, die in board do
			if die then
				table.insert(list, die.type)
			end
		end
		return list
	end
	local othersMatched, thirdDiffers = 0, 0
	for seed = 1, 60 do
		local state = Match.New(1, Random.new(seed), 0, Dice.Deck, Dice.Deck) -- Co-op: seat 2 is a veteran
		Match.Seat(state, 1).firstPair = true
		for index = 1, 2 do
			expect(Match.TrySummon(state, index) and Match.TrySummon(state, index), "two summons")
		end
		local mine, other = types(Match.Seat(state, 1).board), types(Match.Seat(state, 2).board)
		expectEq(mine[1], mine[2], "a pair after two summons")
		othersMatched += if other[1] == other[2] then 1 else 0
		expect(Match.TrySummon(state, 1), "third summon")
		for _, typeId in types(Match.Seat(state, 1).board) do
			if typeId ~= mine[1] then
				thirdDiffers += 1
			end
		end
	end
	expect(othersMatched < 30, "without the flag two summons rarely match")
	expect(thirdDiffers > 30, "only the second die is fixed")
end)

test("HoldFirstWave: wave 1 waits for the first merge, then 30 seconds at most, and does not spawn a burst", function()
	local function run(merge: boolean): number
		local state = Match.New(1, Random.new(3), 0, Dice.Deck)
		state.firstPair = true
		Match.HoldFirstWave(state)
		local at = 0
		while state.wave == 0 and at < 60 do
			at += 0.1
			Match.Step(state, at)
			if merge and at >= 12 and state.merges == nil then
				expect(Match.TrySummon(state) and Match.TrySummon(state), "summons while waiting")
				local cells = {}
				for i = 1, Balance.BoardCells do
					if state.board[i] then
						table.insert(cells, i)
					end
				end
				expect(Match.TryMerge(state, cells[1], cells[2]), "merge while waiting")
			end
		end
		expect(#state.enemies <= 1, "no burst")
		return at
	end
	local merged, idle = run(true), run(false)
	expect(merged > 12 and merged < 14, "starts right after the merge: " .. merged)
	expect(idle > 30 and idle < 32, "starts by itself: " .. idle)
end)

test("a Rare/Epic/Legendary deck summons, merges and deals damage", function()
	local deck = { "R04", "E04", "XL02", "R06", "E07" }
	local state = Match.New(1, Random.new(7), 0, deck)
	openWave(state)
	for _ = 1, Balance.BoardCells do
		state.mp = 100000
		expect(Match.TrySummon(state), "summon")
	end
	local from, to
	for a = 1, Balance.BoardCells do
		for b = a + 1, Balance.BoardCells do
			if from == nil and state.board[a].type == state.board[b].type then
				from, to = a, b
			end
		end
	end
	expect(from ~= nil, "15 dice of 5 types hold a same-type pair")
	expect(Match.TryMerge(state, from, to), "merge")
	expectEq(state.board[to].pip, 2, "merged pip")
	expect(table.find(deck, state.board[to].type) ~= nil, "merge result from the deck")
	local target = addEnemy(state, "Brute", 1e9, 50)
	runFor(state, 3)
	expect(target.hp < target.maxHp, "the board dealt damage")
	expectEq(state.phase, "Playing", "still playing")
end)

test("stat-only dice: one pip-1 hit deals exactly base, with no perk", function()
	for id, cfg in Dice.Types do
		if
			cfg.rarity ~= "Common"
			and not cfg.singularity
			and not (cfg.poison or cfg.burn or cfg.rift or cfg.pull or cfg.variety or cfg.vsArmored)
			and not string.find(cfg.description, "bleed", 1, true) -- a bleed ticks inside the first 0.1s
		then
			local state = newState()
			openWave(state)
			place(state, 5, id, 1)
			local brute = addEnemy(state, "Brute", 5000, 56)
			runFor(state, 0.1)
			expectEq(
				brute.maxHp - brute.hp,
				if cfg.cascade then math.floor(cfg.base * cfg.cascade[1]) else cfg.base * (cfg.shots or 1),
				id .. " first hit"
			)
		end
	end
end)

test("kills count only deaths by damage, never breaches", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C03", 7)
	addEnemy(state, "Grunt", 1, 55)
	addEnemy(state, "Grunt", 80, Layout.PathLength - 0.1)
	expectEq(state.kills, 0, "starts at 0")
	runFor(state, 2)
	expectEq(state.kills, 1, "one kill, one breach")
	expectEq(state.lives, 2, "the breach still cost a life")
end)

test("Chill slows without stacking, then restores speed and reports movement", function()
	local state = newState()
	openWave(state)
	place(state, 1, "C06")
	local enemy = addEnemy(state, "Grunt", 10000, 0)
	runFor(state, 0.1)
	expectNear(enemy.speed, 6 * 0.85, 1e-8, "slow applied")
	local batch = Match.TakeOut(state)
	expectNear(batch.H[1].Speed, enemy.speed, 1e-8, "slow speed sent")
	runFor(state, 1)
	expectNear(enemy.speed, 6 * 0.85, 1e-8, "refresh does not stack")
	state.board[1] = nil
	runFor(state, 1.6)
	expectNear(enemy.speed, 6, 1e-8, "speed restored")
	batch = Match.TakeOut(state)
	expectNear(batch.H[1].Speed, 6, 1e-8, "restoration sent")
end)

test("gems per wave follow the card table x10 and the Challenge Tier multiplier at its boundaries", function()
	-- Wave 111 is x1, 112 x2, 499 x2, 500 x3, 1000 x3, 1001 x4, 1500 x4, 1501 x5 (a plain even wave 112+ is a mini-boss wave: 20 base).
	expectEq(Formulas.WaveGems(111), 60, "111 boss x1")
	expectEq(Formulas.WaveGems(112), 40, "112 mini x2")
	expectEq(Formulas.WaveGems(499), 120, "499 boss x2")
	expectEq(Formulas.WaveGems(500), 60, "500 mini x3")
	expectEq(Formulas.WaveGems(1000), 60, "1000 mini x3")
	expectEq(Formulas.WaveGems(1001), 240, "1001 boss x4")
	expectEq(Formulas.WaveGems(1500), 80, "1500 mini x4")
	expectEq(Formulas.WaveGems(1501), 300, "1501 boss x5")
	expectEq(Formulas.RewardGems(1500) - Formulas.RewardGems(1499), 80, "sum steps by the wave gems")
end)

test("solo drop pause freezes the sim clock for exactly the pause, coop does not pause", function()
	local T = 9
	local solo = newState(0)
	openWave(solo)
	local enemy = addEnemy(solo, "Grunt", 50, 10)
	Match.Step(solo, 0.2)
	local distBefore = enemy.dist
	Match.Pause(solo, 0.2, T)
	Match.TakeOut(solo)
	Match.Step(solo, 0.2 + T - 0.1)
	expectEq(solo.lastNow, 0.2, "clock frozen while paused")
	expectEq(enemy.dist, distBefore, "enemy frozen")
	Match.Step(solo, 0.2 + T)
	expectEq(solo.paused, T, "paused total is exactly TOTAL")
	expect(math.abs(solo.lastNow - 0.2) < 1e-9, "resumes from the same sim time")
	Match.Step(solo, 0.4 + T)
	expect(math.abs(solo.lastNow - 0.4) < 1e-9, "0.2 s after resume = 0.2 sim seconds")
	local coop = Match.New(1, Random.new(11), 0, Dice.Deck, Dice.Deck)
	Match.Pause(coop, 0, T)
	expectEq(coop.pauseUntil, nil, "coop never pauses")
end)

test("a second drop extends the pause, finishing while paused ends it", function()
	local s = newState(0)
	Match.Pause(s, 0, 6)
	Match.Pause(s, 1, 6)
	expectEq(s.pauseUntil, 12, "extended")
	Match.Finish(s, "Lost")
	Match.Step(s, 20)
	expectEq(s.phase, "Ended", "ended while paused")
end)

-- SEND NEXT WAVE
local function sent(coop: boolean?, stage: number?)
	local s = Match.New(1, Random.new(11), 0, Dice.Deck, if coop then Dice.Deck else nil)
	s.stage = stage
	s.lives = 1000 -- nobody plays here: the mobs may walk through
	while s.wave < 1 or s.qi < 4 do
		Match.Step(s, s.lastNow + DT)
	end
	return s
end

test(
	"send next wave: the two waves take turns twice as close, every mob still comes, a second one has to wait",
	function()
		local s = sent()
		local left, mp = #s.queue - s.qi + 1, s.mp
		expect(left > 1, "wave 1 is still coming: " .. left)
		expect(Match.CanSend(s), "allowed")
		expectEq(Match.TrySend(s, 1), true)
		expectEq(s.wave, 2, "wave 2 is on")
		expectEq(s.mp, mp + Balance.SendWaveMp, "paid once")
		expectEq(#s.queue, left + #CoopWaves.Next(2, 1, false), "nobody is lost")
		expectEq(table.concat({ s.queue[1].wave, s.queue[2].wave, s.queue[3].wave, s.queue[4].wave }, " "), "2 1 2 1")
		expectEq(s.queue[1].gap, 0.5, "twice as close")
		expectEq(s.queue[#s.queue].gap, nil, "the rest comes at the normal pace")
		expectEq(Match.CanSend(s), false, "not two waves ahead")
		expectEq(Match.TrySend(s, 1), false)
		while s.queue[s.qi] and s.wave == 2 and not Match.CanSend(s) do
			Match.Step(s, s.lastNow + DT)
		end
		expect(s.wave == 2 and Match.CanSend(s), "again once wave 1 is all out")
	end
)

test("send next wave: a wave counts when its own mobs are gone, in order", function()
	local s = sent()
	Match.TrySend(s, 1)
	while s.qi <= #s.queue do
		Match.Step(s, s.lastNow + DT)
	end
	local old = nil
	for _, enemy in s.enemies do
		if enemy.wave == 1 and old == nil then
			old = enemy
		else
			enemy.hp = 0
		end
	end
	expect(old ~= nil, "a mob of wave 1 is alive")
	Match.Step(s, s.lastNow + DT)
	expectEq(s.wavesCompleted, 0, "wave 1 still walks: nothing counts, though all of wave 2 is dead")
	old.hp = 0
	Match.Step(s, s.lastNow + DT)
	expectEq(s.wavesCompleted, 2, "both count")
	expectEq(s.shared, false, "back to one wave")
end)

test("send next wave: never into or during a boss wave, past a stage's last wave, or in a Duel", function()
	local s = sent()
	for wave, may in { [3] = true, [4] = false, [5] = false, [6] = true } do
		s.wave = wave
		for i = s.qi, #s.queue do
			s.queue[i].wave = wave
		end
		expectEq(Match.CanSend(s), may, "wave " .. wave)
	end
	local last = sent(false, 1)
	last.wave = 11 -- past Stage 1's ten waves, no boss near
	expectEq(Match.CanSend(last), false, "last wave of the stage")
	s.mode = "Duel"
	expectEq(Match.CanSend(s), false, "Duel")
end)

test("send next wave: in Co-op both players ask, or the only one left", function()
	local s = sent(true)
	expectEq(Match.TrySend(s, 1, 2), true, "asked")
	expectEq(s.wave, 1, "waits for the partner")
	expectEq(Match.TrySend(s, 1, 2), true, "asking twice is still one vote")
	expectEq(s.wave, 1)
	local mp = s.partner.mp
	Match.TrySend(s, 2, 2)
	expectEq(s.wave, 2, "both asked")
	expectEq(s.partner.mp, mp + Balance.SendWaveMp, "both are paid")
	expectEq(Match.SendVotes(s), 0, "a new wave, new votes")
	local alone = sent(true)
	Match.TrySend(alone, 2, 1)
	expectEq(alone.wave, 2, "the partner left")
end)

-- A new player's first game, as MatchService sets it up: the borrowed die, the cast lesson and the boss who waits for his own ability.
local function firstGame(press: boolean)
	local lent = Balance.LentDie
	local deck = table.clone(Dice.Deck)
	deck[5] = lent
	local state = Match.New(7, Random.new(7), 0, deck)
	state.stage, state.firstPair, state.lent, state.showBoss = 1, true, lent, true
	local at, held, castsAtDeath, hpAtHold, hpAfter = 0, 0, {}, nil, nil
	local bosses = {}
	while state.phase == "Playing" and at < 600 do
		at += 0.1
		if state.castHold then
			held += 1
			for _, e in state.enemies do
				hpAtHold = if e.kind == "Boss" then e.hp / e.maxHp else hpAtHold
			end
			expectEq(
				select(2, Match.TryCast(state, "C01", 1)),
				"NotReady",
				"no other star while the match stands still"
			)
			if press and held == 20 then
				expect(Match.TryCast(state, lent, 1), "the press")
			end
		elseif math.floor(at * 10 + 0.5) % 20 == 0 then
			local seen, done = {}, false
			for cell = 1, Balance.BoardCells do
				local die = state.board[cell]
				local key = if die then die.type .. die.pip else nil
				if key and seen[key] and not done and die.pip < 7 then
					done = Match.TryMerge(state, seen[key], cell)
				elseif key then
					seen[key] = cell
				end
			end
			if not done then
				Match.TrySummon(state)
			end
		end
		if state.summons == 1 then
			for _, die in state.board do
				expect(not die or die.type == lent, "the borrowed die comes first")
			end
		end
		local was = state.castHold
		Match.Step(state, at)
		for _, e in state.enemies do
			if e.kind == "Boss" then
				bosses[e.id] = e
				hpAfter = if was and not state.castHold then e.hp / e.maxHp else hpAfter
			end
		end
	end
	for _, e in bosses do
		table.insert(castsAtDeath, e.ability.casts)
	end
	return state, held, castsAtDeath, hpAtHold, hpAfter
end

test(
	"a first game stands still on its first boss until the star is pressed; no boss falls before his first ability",
	function()
		for _, press in { true, false } do
			local state, held, casts, before, after = firstGame(press)
			expectEq(state.result, "Cleared", "won")
			expect(if press then held == 20 else math.abs(held - 120) <= 1, "stood still until the press, 12 s at most")
			expectEq(#casts, 2, "two bosses")
			expect(casts[1] >= 1 and casts[2] >= 1, "both used an ability")
			expect(
				before >= Balance.CastLesson.BossAt and after <= 0.6,
				`the star is what hurts him: {before} -> {after}`
			)
		end
	end
)

test("standStill: a pressed star stops the match for its seconds, once, and nothing is lost", function()
	local state = Match.New(1, Random.new(3), 0, Dice.Deck)
	Match.Step(state, 0.1)
	state.standStill = 1.2
	Match.Step(state, 0.2)
	local stood = state.lastNow
	Match.Step(state, 1.3)
	expectEq(state.lastNow, stood, "stands still")
	Match.Step(state, 1.5)
	expect(state.lastNow > stood and state.standStill == nil and state.pauseUntil == nil, "goes on")
	expect(math.abs(state.paused - 1.2) < 1e-6, "the clients' clock is shifted by it")
end)
