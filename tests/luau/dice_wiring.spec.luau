-- @release XC10 XC11 XM02
-- Effects/DiceWiring routing with a fake host: which phase plays when, fallback to the old path, status replace / cancel,
-- ring caps, leaks after Clear. NOT covered (Studio): real emitters/meshes, Projectiles/EnemyView/BoardView glue, geometry.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Wiring = require(Effects.DiceWiring)

local now, clockNow, low = 100, 0, false
local calls, cancels = {}, 0

local function handle(tag)
	return function()
		cancels += 1
		table.insert(calls, "cancel:" .. tag)
	end
end

local function profile(extra)
	return setmetatable(extra or {}, { __index = {
		statusMs = function(s)
			return s * 1000
		end,
	} })
end

local profiles = {
	C01 = profile(),
	C02 = profile(),
	C07 = profile({
		extraHitCtx = function(ctx, cf)
			return { cf = cf, extra = true, ageMs = ctx.ageMs }
		end,
	}),
	C14 = profile(),
	C15 = profile({
		impactFor = function(b)
			return { bucket = b }
		end,
	}),
	XC10 = profile(),
	XC11 = profile({
		impactPhase = function(_, isLow)
			return if isLow then "impactLite" else "impact"
		end,
	}),
	R05 = profile({
		freezeMs = function(s)
			return math.floor(s * 1000 + 0.5)
		end,
	}),
	R06 = profile({
		statusFor = function(n)
			return { stacks = n }
		end,
	}),
	R01 = profile({
		statusFor = function(n, boss)
			return { hex = n, boss = boss }
		end,
		stacksOf = function(n)
			return n
		end,
	}),
	E04 = profile({
		detonationPhase = function(r)
			return { ring = r }
		end,
	}),
	L07 = profile({
		riftPhase = function(r)
			return { rift = r }
		end,
	}),
	XM02 = profile({
		statusFor = function(boss)
			return { ecl = boss }
		end,
	}),
	R04 = profile(),
}

local function setup(impactPlayed: boolean?)
	Wiring.Clear() -- first: its cancels must not land in the next test's call log
	table.clear(calls)
	cancels, now, clockNow, low = 0, 100, 0, false
	Wiring.setHost({
		Get = function(id)
			return profiles[id]
		end,
		Play = function(id, phase, ctx)
			if phase == "impact" and ctx.impactAudio then
				ctx.impactAudio.played = impactPlayed == true
			end
			table.insert(calls, { id = id, phase = phase, ctx = ctx })
			return true, handle(id .. "." .. phase)
		end,
		Run = function(phase, ctx)
			table.insert(calls, { run = phase, ctx = ctx })
			return handle("run")
		end,
		Travel = function(travel, ctx)
			table.insert(calls, { travel = travel, ctx = ctx })
			return handle("travel")
		end,
		Low = function()
			return low
		end,
		Now = function()
			return now
		end,
		Clock = function()
			return clockNow
		end,
	})
end

local function lastCall()
	for i = #calls, 1, -1 do
		if type(calls[i]) == "table" then
			return calls[i]
		end
	end
end

local function phases()
	local out = {}
	for _, c in calls do
		if type(c) == "table" then
			table.insert(out, (c.id or "run") .. "." .. (c.phase or (c.run and "run" or "travel")))
		end
	end
	return table.concat(out, ",")
end

local function shot(id, rec, extra)
	rec = rec or {}
	rec.Type, rec.Id, rec.Distance, rec.Flight = id, rec.Id or 7, rec.Distance or 10, rec.Flight or 0.5
	local part = { Parent = {} }
	local g = {
		enemy = { part = part, kind = "Grunt" },
		parent = {},
		reduced = false,
		dieSize = 4,
		from = 1,
		to = 2,
		flight = rec.Flight,
		launchCf = "L",
		impactCf = "I",
		groundCf = "G",
		onImpact = function()
			calls.hit = (calls.hit or 0) + 1
		end,
	}
	for k, v in extra or {} do
		g[k] = v
	end
	return rec, g, part
end

test("a die with no new profile returns false and plays nothing (old path keeps running)", function()
	setup()
	local rec, g = shot("C99")
	expectEq(Wiring.Shot(rec, g), false, "no profile")
	local rec2, g2 = shot("C01", { Distance = 10 })
	rec2.Distance = nil
	expectEq(Wiring.Shot(rec2, g2), false, "no drawn shot (Distance nil)")
	expectEq(#calls, 0, "nothing played")
end)

test("The original hit sound only stands in for a missing or throttled impact voice", function()
	for _, ready in { true, false } do
		setup(ready)
		local rec, g = shot("R04")
		expect(Wiring.Shot(rec, g))
		Wiring.Step(0.5)
		expectEq(calls.hit or 0, if ready then 0 else 1)
	end
end)

test("shot identity follows seat and cell through launch, flight and impact", function()
	setup()
	for side = 1, 2 do
		for cell = 1, 15 do
			local rec, g = shot("R04", { Seat = side, Cell = cell })
			Wiring.Shot(rec, g)
		end
	end
	Wiring.Step(0.5)
	local counts = {}
	for _, call in calls do
		if type(call) == "table" then
			local key = call.ctx.dieKey
			expect(key ~= nil, "shot phase carries key")
			counts[key] = (counts[key] or 0) + 1
		end
	end
	for side = 1, 2 do
		for cell = 1, 15 do
			expectEq(counts[side .. ":" .. cell], 3, "three distinct cues per slot")
		end
	end
end)

test("launch and travel play at fire, impact only when the server Flight elapses, with ageMs catch-up", function()
	setup()
	local rec, g = shot("R04")
	expectEq(Wiring.Shot(rec, g), true, "routed")
	expectEq(phases(), "R04.launch,R04.travel", "fire phases")
	expectEq(calls[2].ctx.flight, 0.5, "travel carries the server flight")
	Wiring.Step(0.4)
	expectEq(#calls, 2, "still in the air")
	expectEq(calls.hit, nil, "no hit sound yet")
	Wiring.Step(0.2) -- 0.1 s late
	expectEq(phases(), "R04.launch,R04.travel,R04.impact", "impact on landing")
	expect(math.abs(calls[3].ctx.ageMs - 100) < 1, "ageMs catch-up")
	expectEq(calls.hit, 1, "hit sound once")
	Wiring.Step(1)
	expectEq(#calls, 3, "never again")
end)

test("proc routing follows the server flags", function()
	setup()
	local rec, g = shot("C01", { Vs = 1.5 })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "C01.launch,C01.travel,C01.impact,C01.proc", "armored bonus proc")
	expectEq(calls[4].ctx.vsMult, 1.5, "server multiplier")
	setup()
	rec, g = shot("C01")
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "C01.launch,C01.travel,C01.impact", "no flag, no proc")
	setup()
	rec, g = shot("C02", { Boosted = true })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "C02.launch,C02.travel,C02.impact,C02.proc", "boosted needle")
	setup()
	rec, g = shot("C14", { Hv = true, Vs = 1.6 })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "C14.launch,C14.travel,C14.proc,C14.status", "heavy hit replaces impact, badge follows")
	expectEq(calls[4].ctx.vsMult, 1.6, "badge text source")
	setup()
	rec, g = shot("C15", { Wg = 5 })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(calls[3].run.bucket, 5, "wager burst by bucket")
	setup()
	rec, g = shot("XC11")
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(calls[3].phase, "impact", "ring phase")
	setup()
	low = true
	rec, g = shot("XC11")
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(calls[3].phase, "impactLite", "Low tier / ring cap falls back to impactLite")
end)

test("C07 chain: proc beam to the chained enemy plus a reduced impact there; no chain target, no proc", function()
	setup()
	local chained = { Parent = {} }
	local rec, g = shot("C07", { Boosted = true, ChainTo = 9 }, {
		chain = function()
			return { part = chained, cf = "CC" }
		end,
	})
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "C07.launch,C07.travel,C07.impact,C07.proc,C07.impact", "main + proc + extra")
	expectEq(calls[4].ctx.to, chained, "beam ends at the chained enemy")
	expectEq(calls[5].ctx.cf, "CC", "extra impact at the chain point")
	setup()
	rec, g = shot("C07", { Boosted = true })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "C07.launch,C07.travel,C07.impact", "boosted without ChainTo")
end)

test("XC10 root: proc + status for the server window, cancelled when the enemy leaves", function()
	setup()
	local rec, g, part = shot("XC10", { Rt = 101.5, Rc = 0.2 })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "XC10.launch,XC10.travel,XC10.impact,XC10.proc,XC10.status", "root cue")
	expectEq(calls[4].ctx.statusMs, 1500, "fitted to the server root time")
	expectEq(calls[4].ctx.rootChance, 0.2, "server chance")
	expectEq(calls[4].ctx.cf, "G", "at the ground point")
	local before = cancels
	Wiring.CancelEnemy(part)
	expectEq(cancels - before, 2, "both root handles cancelled on death")
	expectEq(Wiring.counts().statuses, 0, "bookkeeping empty")
end)

test("R06 poison: replaced on a stack change, kept on the same count, ended by PoisonUntil and enemy death", function()
	setup()
	local rec, g, part = shot("R06", { PoisonStacks = 1, PoisonUntil = 103 })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(calls[4].run.stacks, 1, "bubbles for 1 stack")
	local rec2, g2 = shot("R06", { PoisonStacks = 1, PoisonUntil = 103 })
	g2.enemy.part = part
	Wiring.Shot(rec2, g2)
	Wiring.Step(1)
	local runs = 0
	for _, c in calls do
		if type(c) == "table" and c.run then
			runs += 1
		end
	end
	expectEq(runs, 1, "same count: no re-play")
	local rec3, g3 = shot("R06", { PoisonStacks = 2, PoisonUntil = 103 })
	g3.enemy.part = part
	local before = cancels
	Wiring.Shot(rec3, g3)
	Wiring.Step(1)
	expect(cancels > before, "old bubbles cancelled on the stack change")
	expectEq(lastCall().run.stacks, 2, "new count plays")
	before = cancels
	Wiring.Step(5) -- the poison timer (PoisonUntil - now = 3 s) fires
	expect(cancels > before, "ended at PoisonUntil")
	expectEq(Wiring.counts().statuses, 0, "no leftover status")
end)

test("R06 spread on death: proc beam to the receiver then its bubbles", function()
	setup()
	local ok = Wiring.Kill({ SpreadTo = 4, PoisonStacks = 2 }, {
		dead = "D",
		deadCf = "DC",
		receiver = { part = "RP" },
		receiverCf = "RC",
		parent = {},
		reduced = false,
	})
	expectEq(ok, true, "handled")
	expectEq(calls[1].phase, "proc", "spread beam")
	expectEq(calls[1].ctx.to, "RP", "to the receiver")
	expectEq(calls[2].run.stacks, 2, "receiver stacks")
	expectEq(Wiring.Kill({}, { receiver = {} }), false, "no SpreadTo: nothing")
end)

test("slow marks follow SlowUntil, are not re-played every hit, and R05 freezes on FrozenUntil", function()
	setup()
	local rec, g, part = shot("R05", { SlowUntil = 102, FrozenUntil = 100.6 })
	Wiring.Shot(rec, g)
	Wiring.Step(1)
	expectEq(phases(), "R05.launch,R05.travel,R05.impact,R05.status,R05.proc", "slow then freeze")
	expectEq(calls[4].ctx.statusMs, 2000, "server slow seconds")
	expectEq(calls[5].ctx.freezeMs, 600, "server freeze seconds")
	local n = #calls
	local rec2, g2 = shot("R05", { SlowUntil = 103 })
	g2.enemy.part = part
	Wiring.Shot(rec2, g2)
	Wiring.Step(1)
	expectEq(#calls - n, 3, "launch + travel + impact only: slow still running")
	now = 101.8 -- 0.2 s left on the old mark
	local rec3, g3 = shot("R05", { SlowUntil = 103.3 })
	g3.enemy.part = part
	Wiring.Shot(rec3, g3)
	Wiring.Step(1)
	expectEq(lastCall().phase, "status", "refreshed when nearly over")
end)

test("R01 hex and XM02 boost glow are owned by the new status; other types are not", function()
	setup()
	local rec = { Type = "R01", Hx = 2, Distance = 5, Flight = 0.4 }
	expectEq(Wiring.Owns(rec, "Hx"), true, "hex owned")
	expectEq(Wiring.Owns({ Type = "R01", Hx = 2 }, "Hx"), false, "no drawn shot: old mark stays")
	expectEq(Wiring.Owns({ Type = "R02", Hx = 2, Distance = 5, Flight = 1 }, "Hx"), false, "wrong die")
	expectEq(Wiring.Owns({ Type = "XM02", Ecl = true, Distance = 5, Flight = 1 }, "Ecl"), true, "boost owned")
	local r, g = shot("R01", { Hx = 3 })
	g.enemy.kind = "Boss"
	Wiring.Shot(r, g)
	Wiring.Step(1)
	expectEq(calls[4].run.hex, 3, "stacks from the server")
	expectEq(calls[4].run.boss, true, "boss tint")
end)

test("a shot at a vanished enemy is dropped without an impact or sound", function()
	setup()
	local rec, g, part = shot("R04")
	Wiring.Shot(rec, g)
	Wiring.CancelEnemy(part)
	Wiring.Step(2)
	expectEq(phases(), "R04.launch,R04.travel", "no impact")
	expectEq(calls.hit, nil, "a cancelled shot did not land")
	expectEq(cancels, 1, "travel cancelled")
	expectEq(Wiring.counts().pending, 0, "nothing left")
end)

test("a lethal landing sounds once before the remaining shots are cancelled", function()
	setup()
	local rec, g, part = shot("R04")
	local start = Wiring.FlightClock()
	Wiring.Shot(rec, g)
	local other, later = shot("R04", { Flight = 0.8 }, { enemy = g.enemy })
	Wiring.Shot(other, later)
	now += 1 -- a fast room has already advanced past both flights
	Wiring.Step(0.5)
	expectEq(Wiring.FlightClock(), start + 0.5)
	Wiring.CancelEnemy(part)
	Wiring.Step(1)
	expectEq(phases(), "R04.launch,R04.travel,R04.launch,R04.travel,R04.impact")
	expectEq(calls.hit, 1)
	expectEq(cancels, 1)
end)

test("area damage plays the victim hit immediately without a projectile or an extra cast", function()
	setup()
	local rec, g = shot("R04", { ImpactOnly = true })
	rec.Flight, g.flight = nil, nil
	expect(Wiring.Shot(rec, g))
	expectEq(phases(), "R04.impact")
	expectEq(calls[1].ctx.impactOnly, true)
	expectEq(calls[1].ctx.cf, "I")
	expectEq(calls.hit, 1)
	expectEq(Wiring.counts().pending, 0)
end)

test("Det / Rf event rings: ageMs catch-up, 3 per second (2 on Low), stale events skipped", function()
	setup()
	local g = { cf = "R", dieSize = 4, parent = {}, reduced = false }
	local function det(t)
		return { Type = "E04", Det = { t = t, radius = 10 } }
	end
	expectEq(Wiring.Marker(det(99.9), g), true, "handled")
	expect(math.abs(calls[1].ctx.ageMs - 100) < 1, "late event catches up")
	Wiring.Marker(det(100), g)
	Wiring.Marker(det(100), g)
	Wiring.Marker(det(100), g)
	expectEq(#calls, 3, "4th ring in the same second dropped")
	clockNow = 2
	Wiring.Marker({ Type = "L07", Rf = { t = 100, radius = 18 } }, g)
	expectEq(calls[4].run.rift, 18, "rift ring")
	low = true
	clockNow = 5
	Wiring.Marker(det(100), g)
	Wiring.Marker(det(100), g)
	Wiring.Marker(det(100), g)
	expectEq(#calls, 6, "Low allows 2 per second")
	clockNow = 9
	Wiring.Marker(det(90), g)
	expectEq(#calls, 6, "a 10 s old event draws nothing")
	expectEq(Wiring.Marker({ Type = "C01", Det = {} }, g), false, "wrong die")
end)

test("merge plays only for ids whose old merge cue is in the groups BoardView gates", function()
	setup()
	profiles.C14.merge = {}
	expectEq(Wiring.Merge("C14", "cf", false, 4), true, "C14 owned")
	expectEq(calls[1].phase, "merge", "merge phase")
	expectEq(Wiring.Merge("E11", "cf", false, 4), false, "E11 has no profile in this fake host")
	expectEq(Wiring.Merge("C01", "cf", false, 4), false, "no owned old merge")
end)

test("Clear leaves no pending landings or marks; the pending cap skips visuals but keeps the hit sound", function()
	setup()
	for i = 1, 5 do
		local rec, g = shot("R06", { PoisonStacks = i, Id = i })
		Wiring.Shot(rec, g)
	end
	Wiring.Step(1)
	Wiring.Clear()
	expectEq(Wiring.counts().pending, 0, "pending empty")
	expectEq(Wiring.counts().statuses, 0, "marks empty")
	setup()
	local hits = 0
	for i = 1, 250 do
		local rec, g = shot("R04", { Id = i })
		g.onImpact = function()
			hits += 1
		end
		Wiring.Shot(rec, g)
	end
	expectEq(Wiring.counts().pending, 240, "capped")
	expectEq(hits, 10, "overflow shots still count their hit immediately")
	Wiring.Clear()
end)
