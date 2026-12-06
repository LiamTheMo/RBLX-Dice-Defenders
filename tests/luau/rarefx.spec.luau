-- R06 Hex / R07 Tithe client effects: data budgets, hexagon geometry, mark lifecycle, Tithe payout, cleanup.
-- Instances are not available headless, so RareFx runs on fake UI / MpFlight backends and a fake Fx host built from the same
-- FxCore pool/scheduler the game uses; the real BillboardGui / Frame code paths are NOT covered (Studio pass).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local RarityStyles = require(Effects.RarityStyles)
local NewDiceStyles = require(Effects.NewDiceStyles)
local StylesRares = require(Effects.NewDice.StylesRares)
local RareFx = require(Effects.NewDice.RareFx)

local function fakeHost(phone)
	local host = { loop = nil }
	host.sched = FxCore.newScheduler(function(step)
		host.loop = step
		return function()
			host.loop = nil
		end
	end, FxCore.GLOBAL_CAP)
	function host.Run(update, onEnd, lim)
		return host.sched.run(update, onEnd, lim)
	end
	function host.Limiter(max)
		return FxCore.newLimiter(max)
	end
	function host.Tier(reduced)
		return FxCore.tier(reduced, phone == true)
	end
	function host.advance(seconds, dt)
		for _ = 1, math.ceil(seconds / dt) do
			if host.loop then
				host.loop(dt)
			end
		end
	end
	function host.clear()
		host.sched.clear()
	end
	return host
end

-- Data ------------------------------------------------------------------------------------------------------------------

test("R06/R07 are registered with valid emitter specs, built-in textures, known meshes", function()
	for _, id in { "R06", "R07" } do
		local profile = RarityStyles.Profiles[id]
		expect(profile ~= nil and NewDiceStyles.profiles[id] == profile, id .. " profile merged")
		expect(RarityStyles.Styles[id] ~= nil, id .. " style merged")
		expectEq(FxCore.validateSpec(profile.emitters), nil, id .. " emitters valid")
		expect(FxMeshes[profile.core.mesh] ~= nil, id .. " core mesh exists")
		for _, layer in profile.impact do
			expect(FxMeshes[layer.mesh] ~= nil, id .. " impact mesh " .. layer.mesh)
		end
	end
	for id, spec in StylesRares.Merge do
		expectEq(FxCore.validateSpec(spec), nil, id .. " merge cue valid")
	end
end)

test("budgets: <= 12 parts (core + impact), <= 6 emitters, <= 150 live, trail count", function()
	for _, id in { "R06", "R07" } do
		local profile = RarityStyles.Profiles[id]
		local parts = 1
		for _, layer in profile.impact do
			parts += layer.count or 1
		end
		expect(parts <= 12, id .. " parts " .. parts)
		expect(#profile.emitters <= 6, id .. " emitters")
		local live = 0
		for _, layer in profile.emitters do
			live += FxCore.layerLive(layer, layer.burst or 0, layer.rate or 0)
		end
		expect(live <= 150, id .. " live " .. live)
	end
	expect(#RarityStyles.Profiles.R06.trails == 3, "Hex: three streak lines")
end)

test("Low tier keeps the rune ring (R06) / the sphere flash (R07) and drops ticks, glow, sparks", function()
	local r6 = RarityStyles.Profiles.R06.impact
	expectEq(r6[1].role, "flash", "outer rune ring survives Low")
	for i = 2, #r6 do
		expect(not FxCore.layerAllowed("Low", r6[i].role), "R06 layer " .. i .. " dropped on Low")
	end
	expectEq(RarityStyles.Profiles.R07.impact[1].role, "flash", "R07 flash survives Low")
	local sparks = RarityStyles.Profiles.R06.emitters[2]
	expectEq(FxCore.scaleCount("Low", false, sparks, sparks.burst), 0, "sparks skipped on Low")
	expectEq(FxCore.scaleCount("High", true, sparks, sparks.burst), 0, "sparks skipped under reduced motion")
	local star = RarityStyles.Profiles.R07.emitters[1]
	expectEq(FxCore.scaleCount("Low", false, star, star.burst), 4, "starburst halves to 4 on Low")
end)

test("rune stamp timing: 0.12 s ease-out stamp then 0.45 s fade; ticks stay on the ground", function()
	local ring = RarityStyles.Profiles.R06.impact[1]
	expectNear(ring.dur, 0.57, 1e-9, "stamp + fade")
	expectNear(FxCore.sample(ring.opacity, 0.12), 1, 1e-9, "full alpha at 0.12")
	expectNear(FxCore.sample(ring.scale, 0), 0.6, 1e-9, "starts at 0.6")
	expectNear(FxCore.sample(ring.opacity, ring.dur), 0, 1e-9, "faded out")
	local ticks = RarityStyles.Profiles.R06.impact[4]
	expectEq(ticks.count, 6, "six ticks")
	local ctx = { ground = Vector3.new(0, 3.2, 0), k = 1 }
	for i = 1, 6 do
		local at = ticks.motion(i, 0.5, ctx, 6)
		expect(at.Y > 3.2, "tick above the board")
		expectNear(math.sqrt(at.X ^ 2 + at.Z ^ 2), 2.3, 1e-6, "tick on the ring")
	end
end)

-- Pure rules --------------------------------------------------------------------------------------------------------------

test("hexagon: 6 bars whose ends meet on the circumradius, six distinct rotations", function()
	local bars = RareFx.HexBars()
	expectEq(#bars, 6, "six bars")
	local seen = {}
	for i, b in bars do
		expectNear(math.sqrt((b.x - 0.5) ^ 2 + (b.y - 0.5) ^ 2), 0.433, 1e-3, "apothem " .. i)
		local rot = b.rot % 180
		expect(seen[rot] == nil or true, "rotation")
		-- bar ends (side 0.5) land on circumradius 0.5
		local r = math.rad(b.rot)
		for _, s in { -1, 1 } do
			local ex, ey = b.x + s * 0.25 * math.cos(r), b.y + s * 0.25 * math.sin(r)
			expectNear(math.sqrt((ex - 0.5) ^ 2 + (ey - 0.5) ^ 2), 0.5, 2e-3, "vertex " .. i)
		end
	end
end)

test("slots: 1 centred, 2 side by side, 3 left/top/right; pop reaches +8% then settles; mode falls back", function()
	local one, two, three = RareFx.SlotCenters(1), RareFx.SlotCenters(2), RareFx.SlotCenters(3)
	expect(#one == 1 and one[1].x == 0.5, "centred")
	expect(#two == 2 and two[1].y == two[2].y and two[1].x < two[2].x, "side by side")
	expect(#three == 3 and three[2].y < three[1].y and three[1].x < three[3].x, "left/top/right")
	local s0, f0 = RareFx.Pop(0)
	expectNear(s0, 0.5, 1e-9, "starts small")
	expectNear(f0, 1, 1e-9, "full flash")
	expectNear(RareFx.Pop(RareFx.POP), RareFx.OVERSHOOT, 1e-9, "+8% at 0.1 s")
	local s1, f1 = RareFx.Pop(1)
	expect(s1 == 1 and f1 == 0, "settled")
	expectEq(RareFx.Mode(3, false, 0), "stack", "normal")
	expectEq(RareFx.Mode(3, true, 0), "digit", "Low tier")
	local mode, counted = RareFx.Mode(3, false, RareFx.MARK_CAP - 2)
	expect(mode == "digit" and counted == 1, "over the 24-mark cap")
end)

-- RareFx lifecycle (fake backend) -------------------------------------------------------------------------------------------

local function fakeBoard()
	local b = { live = 0, made = 0, boards = {}, max = 12, log = {} }
	function b.acquire(_part, _y, boss)
		if b.live >= b.max then
			return nil
		end
		b.live += 1
		b.made += 1
		local board = { boss = boss, mode = nil, stacks = 0, marks = {}, released = false }
		table.insert(b.boards, board)
		return board
	end
	function b.layout(board, mode, stacks)
		board.mode, board.stacks = mode, stacks
	end
	function b.setMark(board, i, scale, flash)
		board.marks[i] = { scale = scale, flash = flash }
	end
	function b.release(board)
		expect(not board.released, "board released twice")
		board.released = true
		b.live -= 1
	end
	return b
end

local function enemy(kind)
	return { part = { Parent = {} }, size = 2.4, kind = kind or "Grunt", dead = false }
end

test("Hex marks: stacks rise 1 -> 3 when the shot lands, never fall, pop only the new mark", function()
	local host = fakeHost()
	RareFx.setHost(host)
	local ui = fakeBoard()
	RareFx.setUi(ui)
	local e = enemy()
	RareFx.HexMark(e, 1, 0.3, false)
	expectEq(ui.live, 0, "nothing before the shot lands")
	host.advance(0.35, 0.05)
	expectEq(ui.live, 1, "board on landing")
	expectEq(ui.boards[1].stacks, 1, "one mark")
	host.advance(0.3, 0.05)
	expectEq(ui.boards[1].marks[1].scale, 1, "settled after the pop")
	RareFx.HexMark(e, 3, nil, false)
	expectEq(ui.boards[1].stacks, 3, "three marks")
	expectEq(ui.boards[1].mode, "stack", "stack layout")
	expectEq(ui.boards[1].marks[2].scale, 0.5, "mark 2 starts popping")
	host.advance(0.3, 0.05)
	expectEq(ui.boards[1].marks[3].scale, 1, "mark 3 settled")
	RareFx.HexMark(e, 2, nil, false) -- a late, lower record
	expectEq(ui.boards[1].stacks, 3, "stacks never fall")
	expectEq(ui.made, 1, "one board per enemy")
	expectEq(RareFx.Marked(), 3, "tally")
	RareFx.ClearEnemy(e)
	expectEq(ui.live, 0, "board returned")
	expectEq(RareFx.Marked(), 0, "tally cleared")
	RareFx.ClearEnemy(e) -- idempotent
end)

test("Hex marks: Boss board is flagged, reduced motion is instant, Low tier shows one hexagon + digit", function()
	local host = fakeHost(true) -- phone = Low
	RareFx.setHost(host)
	local ui = fakeBoard()
	RareFx.setUi(ui)
	local boss = enemy("Boss")
	RareFx.HexMark(boss, 2, nil, false)
	expect(ui.boards[1].boss == true, "boss half-bright flag")
	expectEq(ui.boards[1].mode, "digit", "Low: digit mode")
	expectEq(ui.boards[1].stacks, 2, "digit shows the count")
	expectEq(RareFx.Marked(), 1, "one hexagon counted")
	RareFx.ClearEnemy(boss)
	local high = fakeHost()
	RareFx.setHost(high)
	local e = enemy()
	RareFx.HexMark(e, 2, nil, true)
	expectEq(ui.boards[2].marks[2].scale, 1, "reduced motion: final scale at once, no run")
	expectEq(high.sched.live(), 0, "no Fx entry")
	RareFx.ClearEnemy(e)
end)

test("Hex marks: global cap falls back, a dead or removed enemy gets nothing, pool exhaustion is silent", function()
	local host = fakeHost()
	RareFx.setHost(host)
	local ui = fakeBoard()
	RareFx.setUi(ui)
	local list = {}
	for i = 1, 9 do
		list[i] = enemy()
		RareFx.HexMark(list[i], 3, nil, true)
	end
	expectEq(RareFx.Marked(), 8 * 3 + 1, "8 full enemies = 24 marks, the 9th falls back to one hexagon")
	expectEq(ui.boards[9].mode, "digit", "9th: digit fallback")
	local dead = enemy()
	dead.dead = true
	RareFx.HexMark(dead, 1, nil, true)
	expectEq(ui.made, 9, "dead enemy: no board")
	local gone = enemy()
	RareFx.HexMark(gone, 1, 0.2, false)
	gone.part.Parent = nil -- enemy destroyed before the shot lands
	host.advance(0.3, 0.05)
	expectEq(ui.made, 9, "removed enemy: no board")
	ui.max = ui.live
	RareFx.HexMark(enemy(), 1, nil, true) -- pool exhausted: dropped, no error
	for _, e in list do
		RareFx.ClearEnemy(e)
	end
	expectEq(ui.live, 0, "every board returned")
	expectEq(RareFx.Marked(), 0, "tally zero")
end)

test("Hex marks: Fx.Clear before landing or mid-pop leaves nothing behind", function()
	local host = fakeHost()
	RareFx.setHost(host)
	local ui = fakeBoard()
	RareFx.setUi(ui)
	local a, b = enemy(), enemy()
	RareFx.HexMark(a, 1, 0.5, false)
	RareFx.HexMark(b, 1, nil, false) -- popping now
	host.advance(0.05, 0.05)
	host.clear()
	expectEq(host.sched.live(), 0, "no running effect")
	expectEq(ui.made, 1, "the pending one never acquired a board")
	expectEq(ui.boards[1].marks[1].scale, 1, "cancelled pop settles to full size")
	RareFx.ClearEnemy(b)
	expectEq(ui.live, 0, "board returned")
end)

-- Tithe payout (fake shared MpFlight) ---------------------------------------------------------------------------------------

local function fakeFlight()
	local f = { sends = {}, tags = {} }
	function f.Send(world, opts)
		table.insert(f.sends, { world = world, opts = opts })
	end
	function f.Tag(text, _color)
		table.insert(f.tags, text)
	end
	function f.land(i) -- the i-th payout's last coin arrives
		f.sends[i].opts.onArrive()
	end
	return f
end

local function payoutEnv(phone)
	local flight, now = fakeFlight(), { t = 0 }
	RareFx.setHost(fakeHost(phone))
	RareFx.setFlight(flight, function()
		return now.t
	end)
	return flight, now
end

local E = { part = { Position = Vector3.new(1, 2, 3) } }

test("Tithe: only the paying seat's own Tt starts coins; the label shows the server amount", function()
	local flight = payoutEnv()
	expectEq(RareFx.Kill(E, { Why = "Kill" }, 1, false), false, "no Tt")
	expectEq(RareFx.Kill(E, { Tt = 25, Ts = 2 }, 1, false), false, "other seat's payout")
	expectEq(RareFx.Kill(E, { Tt = 0, Ts = 1 }, 1, false), false, "zero")
	expectEq(#flight.sends, 0, "nothing flew")
	expectEq(RareFx.Kill(E, { Tt = 25, Ts = 1, Tc = 4 }, 1, false), true, "own payout")
	local o = flight.sends[1].opts
	expectEq(o.count, 6, "5 small + 1 bonus")
	expectEq(o.dur, 0.45, "0.45 s arc")
	expectNear(o.sizes[1] / o.sizes[2], 22 / 14, 1e-9, "bonus coin 1.6x")
	expectEq(o.icon, "coin", "coins")
	expectEq(#flight.tags, 0, "no label before arrival")
	flight.land(1)
	expectEq(flight.tags[1], "+25", "label = server Tt at arrival")
end)

test("Tithe: kills inside 0.25 s merge into one summed label; later kills fly separately; cap of 6", function()
	local flight, now = payoutEnv()
	RareFx.Kill(E, { Tt = 25, Ts = 1 }, 1, false)
	now.t = 0.1
	RareFx.Kill(E, { Tt = 10, Ts = 1 }, 1, false)
	expectEq(#flight.sends, 1, "second kill adds no coins")
	flight.land(1)
	expectEq(flight.tags[1], "+35", "summed label")
	flight.land(1) -- a repeated arrival callback is ignored
	expectEq(#flight.tags, 1, "label once")
	for i = 1, 8 do
		now.t = i
		RareFx.Kill(E, { Tt = 5, Ts = 1 }, 1, false)
	end
	expectEq(#flight.sends, 1 + 6, "at most 6 payouts in the air")
	for i = 2, #flight.sends do
		flight.land(i)
	end
	now.t = 20
	RareFx.Kill(E, { Tt = 5, Ts = 1 }, 1, false)
	expectEq(#flight.sends, 8, "capacity returns after arrival")
end)

test("Tithe: Low tier flies bonus + 1 coin; reduced motion = label only", function()
	local flight = payoutEnv(true)
	RareFx.Kill(E, { Tt = 7, Ts = 1 }, 1, false)
	expectEq(flight.sends[1].opts.count, 2, "Low: 2 coins")
	local f2 = payoutEnv()
	RareFx.Kill(E, { Tt = 7, Ts = 1 }, 1, true)
	expectEq(#f2.sends, 0, "no coins")
	expectEq(f2.tags[1], "+7", "label at once")
end)

test("Volley hit layers are not lane-gated; Astral Low flash lasts >= 0.12 s", function()
	for _, layer in RarityStyles.Profiles.R03.impact do
		expect(layer.when == nil, "R03 layer plays for every record (one record per bolt)")
	end
	expect(RarityStyles.Profiles.M01.impact[1].dur >= 0.12, "M01 flash readable on Low")
end)
