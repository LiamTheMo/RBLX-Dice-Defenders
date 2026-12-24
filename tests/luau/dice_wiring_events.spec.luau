-- Effects/DiceWiring event routing (Record / Board / Merge / Handles) with a fake host and a fake world: which new-profile
-- phase plays for each server field, holds / link sets end on removal, Clear and expiry, caps, Low / reduced pass-through,
-- and the old cue modules defer only once the world is registered. NOT covered (Studio): real emitters, beams, geometry.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Wiring = require(Effects.DiceWiring)

local now, clockNow, low, reduced = 100, 0, false, false
local calls, cancels = {}, {}

local function handle(tag)
	return function()
		table.insert(cancels, tag)
	end
end

local function profile(extra)
	extra.launch = extra.launch or {}
	return extra
end

local function edges(n)
	if n == 2 then
		return { { 1, 2 } }
	end
	local out = {}
	for i = 1, n do
		out[i] = { i, i % n + 1 }
	end
	return out
end

local profiles = {
	E01 = profile({ proc = {} }),
	E07 = profile({ proc = {}, status = {}, bossSlowMs = 1500 }),
	E11 = profile({
		WINDUP_MS = 250,
		RESET_MS = 150,
		windup = {},
		proc = {},
		chunkFraction = function(chunk, maxHp)
			return chunk / maxHp
		end,
		statusFor = function(reap)
			return { reap = reap }
		end,
	}),
	XE12 = profile({
		edges = edges,
		form = {},
		shouldPulse = function(share, boss)
			return share > 0 and not boss
		end,
	}),
	XE13 = profile({
		proc = {},
		periodSeconds = function()
			return 10
		end,
		statusPhase = function(period)
			return { period = period }
		end,
	}),
	XE14 = profile({ TELEGRAPH_MS = 300, STRIKE_MS = 100, WARN_MS = 500, pre = {}, proc = {}, status = {}, warn = {} }),
	XL02 = profile({ merge = {}, free = {} }),
	XL07 = profile({
		every = 5,
		pre = {},
		proc = {},
		status = {},
		chunkFraction = function(chunk, maxHp)
			return chunk / maxHp
		end,
	}),
	XL08 = profile({
		growthMax = 2,
		proc = {},
		accent = {},
		density = function(gw, max)
			return (gw - 1) / max
		end,
		statusFor = function(d)
			return { density = d }
		end,
	}),
	XL09 = profile({
		edges = edges,
		form = {},
		bounce = {},
		rippleSchedule = function(n, formation)
			local out = {}
			for i in edges(n) do
				out[i] = { edge = i, t = (if formation then 300 else 0) + (i - 1) * 150 }
			end
			return out
		end,
		shouldRipple = function(share, boss)
			return share > 0 and not boss
		end,
	}),
	XL10 = profile({
		accent = {},
		cells = function(pr)
			return pr.cells
		end,
		lockMs = function(pr)
			return pr.lk and (pr.lk[2] - pr.t) * 1000 or nil
		end,
	}),
	XL11 = profile({ accent = {}, proc = {}, status = {} }),
	XM02 = profile({
		radius = 9,
		reducedRadius = 6,
		pre = {},
		proc = {},
		eclipsePhase = function(radius, window)
			return { radius = radius, window = window }
		end,
	}),
	XR02 = profile({
		chainPlan = function(dists)
			local out = {}
			for i in dists or {} do
				out[i] = { delayMs = i * 70, hitScale = 0.8 }
			end
			return out
		end,
		hitCtx = function(ctx, cf, scale)
			return { cf = cf, scale = scale, enemy = ctx.enemy }
		end,
	}),
	XR05 = profile({ LINK_REPLAY_MS = 1000, pre = {}, proc = {}, status = {} }),
	XS01 = profile({
		pierceCount = function(n)
			return n
		end,
		pierceDelayMs = function(k)
			return 80 * k
		end,
		pre = {},
		proc = {},
		laneSegments = function(_, isLow)
			return if isLow then 2 else 3
		end,
		lanePhase = function(seconds)
			return { burn = seconds }
		end,
	}),
	XS02 = profile({
		telegraph = {},
		proc = {},
		drain = {},
		periodSeconds = function()
			return 30
		end,
		quarter = function(elapsed, period)
			return math.clamp(math.floor(elapsed / period * 4), 0, 4)
		end,
		statusPhase = function(q)
			return { q = q }
		end,
	}),
	C02 = profile({}),
}

local enemies = {}
local function enemy(id, kind)
	enemies[id] = { part = { Parent = {}, name = "e" .. id }, kind = kind or "Grunt", maxHp = 1000 }
	return enemies[id]
end

local function setup(withWorld)
	Wiring.Clear()
	table.clear(calls)
	table.clear(cancels)
	table.clear(enemies)
	now, clockNow, low, reduced = 100, 0, false, false
	Wiring.setHost({
		Get = function(id)
			return profiles[id]
		end,
		Play = function(id, phase, ctx)
			table.insert(calls, { id = id, phase = phase, ctx = ctx })
			return true, handle(id .. "." .. phase)
		end,
		Run = function(phase, ctx)
			table.insert(calls, { run = phase, ctx = ctx })
			return handle("run")
		end,
		Travel = function()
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
	if withWorld ~= false then
		Wiring.setWorld({
			parent = "folder",
			reduced = function()
				return reduced
			end,
			size = function()
				return 4
			end,
			enemy = function(id)
				return enemies[id]
			end,
			dieAt = function(side, cell)
				return "die" .. side .. ":" .. cell
			end,
			cellCf = function(side, cell, _, up)
				return { side = side, cell = cell, up = up, Position = { cell = cell, up = up } }
			end,
			atPart = function(part)
				return { at = part.name }
			end,
			ground = function(part)
				return { ground = part.name }
			end,
			mid = function(a, b)
				return { mid = a.name .. b.name }
			end,
			lookAt = function(a, b)
				return { look = a.name .. b.name }
			end,
			centroid = function()
				return { centroid = true }
			end,
			lane = function()
				return {
					centre = "centre",
					length = 100,
					segments = function(n)
						local out = {}
						for i = 1, n do
							out[i] = "seg" .. i
						end
						return out
					end,
				}
			end,
			victims = function()
				return { { name = "v1" }, { name = "v2" } }
			end,
		})
	end
end

local function count(id, phase)
	local n = 0
	for _, c in calls do
		if c.id == id and c.phase == phase then
			n += 1
		end
	end
	return n
end

local function find(id, phase)
	for _, c in calls do
		if c.id == id and c.phase == phase then
			return c
		end
	end
	return nil
end

local function countIdx(id, phase, index)
	local n = 0
	for _, c in calls do
		if c.id == id and c.phase == phase and c.ctx.abilityIndex == index then
			n += 1
		end
	end
	return n
end

local function findIdx(id, phase, index)
	for _, c in calls do
		if c.id == id and c.phase == phase and c.ctx.abilityIndex == index then
			return c
		end
	end
	return nil
end

local function cancelled(tag)
	local n = 0
	for _, t in cancels do
		if t == tag then
			n += 1
		end
	end
	return n
end

local function shotRec(id, fields)
	local rec = { Type = id, Id = 1, Cell = 3, Seat = 1, Flight = 0.4 }
	for k, v in fields do
		rec[k] = v
	end
	return rec
end

local function board(entries)
	local out = {}
	for cell, id in entries do
		out[cell] = { T = id, P = 1 }
	end
	return out
end

test("old cue modules defer only once EnemyView and BoardView registered the world", function()
	setup(false)
	expectEq(Wiring.Handles("XL08", "launch"), false, "no world yet")
	expectEq(Wiring.Record(shotRec("E11", { Reap = 1 })), false, "Record is inert without the world")
	setup()
	expectEq(Wiring.Handles("XL08", "launch"), true, "profile with the cue")
	expectEq(Wiring.Handles("XL08", "nope"), false, "profile without the cue")
	expectEq(Wiring.Handles("C99", "launch"), false, "no profile")
end)

test(
	"E11 Reaper: 4th shot plays windup now and proc after the flight, status follows Reap and resets after the chunk",
	function()
		setup()
		enemy(1)
		Wiring.Record(shotRec("E11", { Reap = 2 }))
		expectEq(count("E11", "windup"), 0, "no windup before the 4th")
		local run = calls[#calls]
		expectEq(run.run.reap, 2, "ring 2/4")
		expectEq(run.ctx.holdS, 35, "held")
		Wiring.Record(shotRec("E11", { Reap = 4, Chunk = 80 }))
		expectEq(count("E11", "windup"), 1, "windup at fire")
		Wiring.Step(0.3)
		expectEq(count("E11", "proc"), 0, "proc waits for the longer of flight and windup")
		Wiring.Step(0.2)
		local proc = find("E11", "proc")
		expect(proc ~= nil, "proc at landing")
		expectNear(proc.ctx.chunkFrac, 0.08, 1e-9, "server chunk / maxHp")
		Wiring.Step(0.1)
		expectEq(cancelled("run"), 2, "4/4 replaced 2/4, then the reset after the chunk stopped it")
	end
)

test("E11 merge restarts the ring: Merge stops the reap hold of that die", function()
	setup()
	enemy(1)
	Wiring.Record(shotRec("E11", { Reap = 3 }))
	expectEq(Wiring.counts().holds, 1, "ring held")
	expectEq(Wiring.Merge("E11", "cf", false, 4, "1:3"), true, "E11 merge owned")
	expectEq(Wiring.counts().holds, 0, "ring stopped")
end)

test(
	"XE12 Tether: Tt forms the set at landing, beams replay with ageMs 200, Sh pulses, member leaving fades it",
	function()
		setup()
		enemy(1)
		enemy(2)
		enemy(3)
		Wiring.Record(shotRec("XE12", { Tt = { 1, 2, 3 } }))
		expectEq(count("XE12", "form"), 0, "nothing before the shot lands")
		Wiring.Step(0.5)
		expectEq(count("XE12", "form"), 3, "triangle: 3 threads")
		expectEq(count("XE12", "status"), 3, "a mark per member")
		Wiring.Step(1.8)
		expectEq(count("XE12", "form"), 6, "threads replayed inside their 2 s life")
		expectEq(find("XE12", "form").ctx.ageMs, 0, "first form from zero")
		expectEq(calls[#calls - 1].ctx.ageMs, 200, "replay with ageMs 200")
		Wiring.Record(shotRec("XE12", { Id = 1, Cell = nil, Type = "C01", Sh = { 2, 30 }, Ss = 0.3 }))
		Wiring.Step(0.5)
		local pulse = find("XE12", "pulse")
		expect(pulse ~= nil and pulse.ctx.share == 0.3, "pulse with the server share")
		Wiring.CancelEnemy(enemies[2].part)
		expectEq(count("XE12", "fade"), 3, "fade per thread")
		expectEq(Wiring.counts().sets, 0, "set gone")
		expectEq(cancelled("XE12.status"), 3, "marks stopped")
	end
)

test("XE12 pulse is skipped for a Boss receiver and a set that never gets another record expires", function()
	setup()
	enemy(1)
	enemy(2, "Boss")
	Wiring.Record(shotRec("C01", { Cell = nil, Sh = { 2, 30 }, Ss = 0.3 }))
	Wiring.Step(2)
	expectEq(count("XE12", "pulse"), 0, "bosses are never members")
	enemy(3)
	Wiring.Record(shotRec("XE12", { Tt = { 1, 3 } }))
	Wiring.Step(0.5)
	expectEq(Wiring.counts().sets, 1, "live set")
	Wiring.Step(3.5)
	expectEq(Wiring.counts().sets, 0, "idle 3 s expiry")
	expectEq(count("XE12", "fade"), 1, "single thread fades")
end)

test(
	"XL09 Nexus: Nx builds aura + strands + highlights, Brute strand is thin, Nr ripples, boss shot bounces, member leaving unlinks",
	function()
		setup()
		enemy(1)
		enemy(2, "Brute")
		enemy(3)
		Wiring.Record(shotRec("XL09", { Nx = { 1, 2, 3 }, Nr = { 2 }, Ns = 0.2 }))
		Wiring.Step(0.5)
		expectEq(count("XL09", "aura"), 1, "aura at the centroid, held")
		expectEq(count("XL09", "status"), 3, "highlight per member")
		expectEq(count("XL09", "form") + count("XL09", "formThin"), 3, "closed ring of strands")
		expectEq(count("XL09", "formThin"), 1, "the strand ending at the Brute is thin")
		Wiring.Step(2)
		expectEq(count("XL09", "ripple"), 3, "ripple per strand after the formation delay")
		expectNear(find("XL09", "ripple").ctx.share, 0.1, 1e-9, "server share, halved at the Brute")
		Wiring.Step(2)
		expect(count("XL09", "form") + count("XL09", "formThin") >= 6, "strands replayed while the web lives")
		Wiring.CancelEnemy(enemies[1].part)
		expectEq(count("XL09", "unlink"), 1, "unlink on the leaver")
		expectEq(Wiring.counts().sets, 0, "web dropped; the server's next Nx re-forms it")
		setup()
		local boss = enemy(9, "Boss")
		Wiring.Shot({ Type = "XL09", Id = 9, Distance = 5, Flight = 0.2 }, {
			enemy = { part = boss.part, kind = "Boss" },
			flight = 0.2,
			dieSize = 4,
		})
		Wiring.Step(0.3)
		expectEq(count("XL09", "bounce"), 1, "sparks only on a Boss")
	end
)

test(
	"XR05 Beacon: board links follow occupied orthogonal neighbours: proc once, status each second, drop when empty",
	function()
		setup()
		Wiring.Board(1, board({ [7] = "XR05", [8] = "C01" }), { arena = "Solo" })
		expectEq(count("XR05", "pre"), 1, "aura start hold")
		expectEq(count("XR05", "proc"), 1, "one link to the neighbour")
		Wiring.Step(1.05)
		expectEq(count("XR05", "status"), 1, "sustain beam replayed")
		Wiring.Step(1.05)
		expectEq(count("XR05", "status"), 2, "again after another second")
		Wiring.Board(1, board({ [7] = "XR05", [8] = "C01", [12] = "C01" }), { arena = "Solo" })
		expectEq(count("XR05", "proc"), 2, "new neighbour links once")
		Wiring.Board(1, board({ [7] = "XR05" }), { arena = "Solo" })
		expectEq(Wiring.counts().sets, 0, "no neighbour: set ends")
		expectEq(cancelled("XR05.pre"), 1, "aura hold cancelled")
		Wiring.Board(1, board({ [5] = "XR05", [6] = "C01" }), { arena = "Solo" })
		expectEq(count("XR05", "proc"), 2, "cell 5 is the end of a row: 6 is not its neighbour")
	end
)

test(
	"board holds: accents, status, rings, timer follow the dice; sold die, nil board and Clear cancel them; refresh before the clamp",
	function()
		setup()
		Wiring.Board(
			1,
			board({ [1] = "XL08", [2] = "XL10", [3] = "XL11", [4] = "XM02", [5] = "XE13" }),
			{ arena = "Solo" }
		)
		expectEq(count("XL08", "accent"), 1, "XL08 accent")
		expectEq(count("XL10", "accent"), 1, "XL10 accent")
		expectEq(count("XL11", "accent"), 1, "XL11 accent")
		expectEq(count("XL11", "status"), 1, "XL11 interest buff held while owned")
		expectEq(count("XM02", "pre"), 1, "XM02 rings")
		expectEq(calls[#calls].run.period, 10, "XE13 timer ring from the default server period")
		expectEq(find("XL11", "accent").ctx.cf.up, 4 + 4.3, "accent 4.3 above the die top")
		Wiring.Board(1, board({ [1] = "XL08", [2] = "XL10" }), { arena = "Solo" })
		expectEq(cancelled("XL11.accent"), 1, "sold XL11 loses its accent")
		expectEq(cancelled("XL11.status"), 1, "and its buff")
		expectEq(cancelled("XM02.pre"), 1, "XM02 rings end")
		Wiring.Step(31)
		expectEq(count("XL08", "accent"), 2, "re-run before the 35 s hold clamp")
		Wiring.Board(1, nil, { arena = "Solo" })
		expectEq(Wiring.counts().holds, 0, "nil board clears the side")
		Wiring.Board(1, board({ [1] = "XL08" }), { arena = "Solo" })
		Wiring.Clear()
		expectEq(Wiring.counts().holds, 0, "Clear leaves no hold")
		expectEq(Wiring.counts().sets, 0, "or set")
	end
)

test("board holds respect the dice cap and effects off / reduced motion reach the ctx", function()
	setup()
	reduced = true
	local entries = {}
	for cell = 1, 15 do
		entries[cell] = "XL10"
	end
	Wiring.Board(1, board(entries), { arena = "Solo" })
	expectEq(count("XL10", "accent"), 15, "all cells can request a hold")
	Wiring.Board(2, board(entries), { arena = "Duel" })
	expectEq(count("XL10", "accent"), 30, "opposite seat has independent slots")
	expectEq(find("XL10", "accent").ctx.reducedMotion, true, "reduced motion passed to the profile")
end)

test("XL08 growth: Gw drives the vine status, wave clear pops the server per-wave gain, MAX when capped", function()
	setup()
	enemy(1)
	Wiring.Board(1, board({ [3] = "XL08" }), { arena = "Solo", wave = 4, own = true })
	Wiring.Record(shotRec("XL08", { Gw = 1.5, Gp = 0.25 }))
	Wiring.Step(0.5)
	local vines = calls[#calls]
	expectNear(vines.run.density, 0.25, 1e-9, "density from the server multiplier")
	Wiring.Board(1, board({ [3] = "XL08" }), { arena = "Solo", wave = 5, own = true })
	local pop = find("XL08", "proc")
	expectEq(pop.ctx.perWave, 0.25, "server per-wave gain")
	expectEq(pop.ctx.capped, false, "not capped")
	for wave = 6, 10 do
		Wiring.Board(1, board({ [3] = "XL08" }), { arena = "Solo", wave = wave, own = true })
	end
	local last
	for _, c in calls do
		if c.id == "XL08" and c.phase == "proc" then
			last = c
		end
	end
	expectEq(last.ctx.capped, true, "capped at 1 + max")
end)

test(
	"XL07 Sunder: status readout per hit, pre 300 ms before the 5th hit lands, proc with the chunk fraction",
	function()
		setup()
		enemy(1)
		Wiring.Record(shotRec("XL07", { Sk = 2, Se = 5, Flight = 0.5 }))
		Wiring.Step(0.6)
		expectEq(find("XL07", "status").ctx.sk, 2, "counter readout")
		expectEq(count("XL07", "proc"), 0, "no proc before the 5th")
		table.clear(calls)
		Wiring.Record(shotRec("XL07", { Sk = 5, Se = 5, Chunk = 50, Flight = 0.5 }))
		Wiring.Step(0.15)
		expectEq(count("XL07", "pre"), 0, "pre not yet")
		Wiring.Step(0.1)
		expectEq(count("XL07", "pre"), 1, "pre 300 ms before the landing")
		Wiring.Step(0.3)
		expectNear(find("XL07", "proc").ctx.chunkFrac, 0.05, 1e-9, "server chunk")
		expectEq(cancelled("XL07.pre"), 1, "gather ends at the crack")
	end
)

test(
	"E01 / E07 / XL02 markers are handled (old Projectiles.Marker must not run); free die follows a forge merge",
	function()
		setup()
		enemy(1)
		enemy(2, "Boss")
		Wiring.Board(1, board({ [4] = "XL10" }), { arena = "Solo" }) -- the die exists before the forge event
		expectEq(Wiring.Record({ Type = "E01", Id = 0, Cell = 3, Seat = 1, CopiedCell = 9 }), true, "E01 handled")
		local copy = find("E01", "proc")
		expect(copy.ctx.from == "die1:9" and copy.ctx.to == "die1:3", "beam from the copied die to this one")
		expectEq(Wiring.Record({ Type = "E07", Id = 0, Cell = 3, Seat = 1, PullIds = { 1, 2 } }), true, "E07 handled")
		expectEq(count("E07", "proc"), 2, "one vortex per pulled enemy")
		expectEq(count("E07", "status"), 1, "boss slow badge only on the boss")
		expectEq(find("E07", "status").ctx.statusMs, 1500, "server boss slow window")
		expectEq(
			Wiring.Record({ Type = "XL02", Id = 0, Cell = 3, Seat = 1, TransformedCell = 4 }),
			true,
			"XL02 handled"
		)
		expectEq(count("XL02", "merge"), 1, "anvil on the forged die")
		Wiring.Board(1, board({ [4] = "XL10", [8] = "XL10" }), { arena = "Solo" })
		expectEq(count("XL02", "free"), 1, "the new pip-1 die right after the forge event")
		Wiring.Step(2)
		Wiring.Board(1, board({ [4] = "XL10", [8] = "XL10", [9] = "XL10" }), { arena = "Solo" })
		expectEq(count("XL02", "free"), 1, "a later roll is not a free die")
		expectEq(Wiring.Record({ Type = "C01", Id = 0, Cell = 3, Det = {} }), false, "other markers fall through")
	end
)

test(
	"XE14 Surge: telegraph, strike after 300 ms, buff after 400 ms, warn 500 ms before SuAt, buff ends at SuAt",
	function()
		setup()
		Wiring.Record({ Type = "XE14", Id = 0, Cell = 3, Seat = 1, Su = 8, SuAt = 107, Sp = 0.5 })
		expectEq(count("XE14", "pre"), 1, "telegraph on the target die")
		expectEq(find("XE14", "pre").ctx.enemy, "die1:8", "target board die part")
		Wiring.Step(0.35)
		expectEq(cancelled("XE14.pre"), 1, "telegraph ends at the strike")
		expectEq(count("XE14", "proc"), 1, "strike")
		Wiring.Step(0.1)
		expectEq(count("XE14", "status"), 1, "buff ring")
		expectEq(find("XE14", "status").ctx.speed, 0.5, "server speed passes through")
		Wiring.Step(6.1)
		expectEq(count("XE14", "warn"), 1, "warn")
		Wiring.Step(2)
		expectEq(cancelled("XE14.status"), 1, "buff stops at SuAt")
	end
)

test("XE13 Mint: payout marker pops and restarts the timer ring for the server period", function()
	setup()
	Wiring.Board(1, board({ [3] = "XE13" }), { arena = "Solo" })
	Wiring.Record({ Type = "XE13", Id = 0, Cell = 3, Seat = 1, Mp = 10, MintAt = 109 })
	expectEq(find("XE13", "proc").ctx.mp, 10, "server MP")
	expectEq(calls[#calls].run.period, 9, "period from MintAt")
	expectEq(cancelled("run"), 1, "old ring replaced")
end)

test("XL10 Prism and XL11 Vault markers: charge, fan + proc per cell, lock status until its end, payout pop", function()
	setup()
	Wiring.Record({ Type = "XL10", Id = 0, Cell = 3, Seat = 1, Pq = 100.55 })
	Wiring.Step(0.01)
	expectEq(count("XL10", "charge"), 1, "charge now")
	Wiring.Record({
		Type = "XL10",
		Id = 0,
		Cell = 3,
		Seat = 1,
		Pr = { t = 100.55, cells = { 2, 4 }, lk = { 4, 102.55 } },
	})
	Wiring.Step(0.5)
	expectEq(count("XL10", "fan"), 2, "fan per cell")
	Wiring.Step(0.2)
	expectEq(count("XL10", "proc"), 2, "proc per cell")
	expectNear(find("XL10", "status").ctx.lockMs, 2000, 1e-6, "server lock length")
	Wiring.Step(2.1)
	expectEq(cancelled("XL10.status"), 1, "lock cue stops at lk.until")
	expectEq(Wiring.Record({ Type = "XL11", Id = 0, Cell = 3, Seat = 1, Va = 12 }), true, "vault handled")
	expectEq(find("XL11", "proc").ctx.paid, 12, "server payout")
end)

test(
	"XM02 Eclipse cycle: Ec0 marker runs the server-timed proc with ageMs catch-up; reduced motion shrinks the radius",
	function()
		setup()
		now = 100.5
		Wiring.Record({ Type = "XM02", Id = 0, Cell = 3, Seat = 1, Ec0 = 100, EcOn = 100.4, EcOff = 105.4 })
		local run = calls[#calls]
		expectEq(run.run.radius, 9, "radius")
		expectNear(run.run.window, 5, 1e-9, "window from EcOn..EcOff")
		expectNear(run.ctx.ageMs, 500, 1e-6, "late marker catches up")
		setup()
		reduced = true
		Wiring.Record({ Type = "XM02", Id = 0, Cell = 3, Seat = 1, Ec0 = 100, EcOn = 100.4, EcOff = 105.4 })
		expectEq(calls[#calls].run.radius, 6, "reduced radius")
		Wiring.Clear()
		expectEq(cancelled("run"), 1, "Clear cancels the held cycle")
	end
)

test(
	"XS01 Wyrmfire: pre 300 ms before, proc + lane burn per segment at Wf.T, burn end at T + Dur; Low halves segments",
	function()
		setup()
		local wf = { T = 101, Dur = 4, Pct = 0.05, Every = 12 }
		Wiring.Record({ Type = "XS01", Id = 0, Cell = 3, Seat = 1, Wf = wf })
		Wiring.Step(0.6)
		expectEq(count("XS01", "pre"), 0, "pre waits")
		Wiring.Step(0.2)
		expectEq(count("XS01", "pre"), 1, "pre at T - 300 ms")
		now = 101
		Wiring.Step(0.3)
		expectEq(find("XS01", "proc").ctx.pct, 0.05, "server pct")
		expectEq(#cancels, 0, "burn still running")
		now = 105
		Wiring.Step(4.5)
		expectEq(cancelled("run"), 3, "burn stopped on 3 segments at T + Dur")
		expectEq(count("XS01", "burnEnd"), 3, "burn end per segment")
		setup()
		low = true
		Wiring.Record({ Type = "XS01", Id = 0, Cell = 3, Seat = 1, Wf = wf })
		now = 101
		Wiring.Step(1.1)
		expectEq(#cancels, 0, "burn running")
		Wiring.Clear()
		expectEq(cancelled("run"), 2, "Low: two segments, and Clear stops them")
	end
)

test(
	"XS02 Doomsday: telegraph at Dm - 1 s, quarter status steps, strike proc with the server pct and a drain per victim",
	function()
		setup()
		Wiring.Board(1, board({ [3] = "XS02" }), { arena = "Solo" })
		Wiring.Record({ Type = "XS02", Id = 0, Cell = 3, Seat = 1, Dm = 130, Dp = 0.1 })
		Wiring.Step(0.1)
		expectEq(calls[#calls].run.q, 0, "countdown starts empty")
		now = 105
		Wiring.Step(0.1)
		expectEq(calls[#calls].run.q, 0, "still the first quarter")
		now = 110
		Wiring.Step(0.1)
		expectEq(calls[#calls].run.q, 1, "second quarter")
		expectEq(count("XS02", "telegraph"), 0, "telegraph not yet")
		now = 129.5
		Wiring.Step(40)
		expectEq(count("XS02", "telegraph"), 1, "telegraph one second before the strike")
		Wiring.Record({ Type = "XS02", Id = 0, Cell = 3, Seat = 1, Dm = 160, Ds = 2, Dp = 0.1 })
		expectEq(find("XS02", "proc").ctx.pct, 0.1, "server chunk fraction")
		local tele, strike = find("XS02", "telegraph").ctx.cf, find("XS02", "proc").ctx.cf
		expectEq(tele.cell, 3, "telegraph is centred on the activating die's cell, not the lane centre")
		expectEq(tele.up, 0, "telegraph on the die's ground point")
		expectEq(strike.cell, 3, "strike is centred on the activating die's cell")
		expectEq(count("XS02", "drain"), 2, "drain flash per victim")
	end
)

test("XR02 chain and C02 flat proc use the new server fields", function()
	setup()
	local front = enemy(1)
	enemy(2)
	enemy(3)
	Wiring.Shot(
		{ Type = "XR02", Id = 1, Distance = 5, Flight = 0.1, ChainDistances = { 4, 3 }, ChainIds = { 2, 3 } },
		{ enemy = { part = front.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
	)
	Wiring.Step(0.12)
	expectEq(count("XR02", "proc"), 0, "chain waits for its step delay")
	Wiring.Step(0.1)
	Wiring.Step(0.1)
	expectEq(count("XR02", "proc"), 2, "one beam per chained enemy")
	local proc = find("XR02", "proc")
	expect(proc.ctx.from == front.part and proc.ctx.to == enemies[2].part, "front enemy to the first chained one")
	expectEq(count("XR02", "impact"), 3, "front hit plus one smaller hit per chained enemy")
	setup()
	Wiring.Shot(
		{ Type = "C02", Id = 1, Distance = 5, Flight = 0.1, Boosted = true, ProcFlat = 12 },
		{ enemy = { part = enemy(1).part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
	)
	Wiring.Step(0.2)
	expectEq(find("C02", "proc").ctx.procFlat, 12, "server flat amount")
end)

test("L07 rift: per-enemy slow marks use the server Sl list and statusMs, a rewound enemy loses its mark", function()
	setup()
	profiles.L07 = profile({
		status = {},
		rewind = {},
		riftPhase = function(radius)
			return { rift = radius }
		end,
	})
	enemy(1)
	enemy(2)
	local rec = {
		Type = "L07",
		Id = 0,
		Cell = 3,
		Seat = 1,
		Rf = {
			t = 99.5,
			radius = 18,
			pos = 40,
			Sl = { { id = 1, slowFraction = 0.6, statusMs = 4000 }, { id = 2, slowFraction = 0.3, statusMs = 4000 } },
			Rw = { 2 },
		},
	}
	expectEq(Wiring.Marker(rec, { cf = "ground", reduced = false }), true, "rift ring drawn")
	local first = find("L07", "status")
	expectEq(first.ctx.slow, 0.6, "server slow fraction")
	expectNear(first.ctx.statusMs, 3500, 1e-6, "remaining time of the server window (0.5 s old event)")
	-- W-168: resolveBeat has no "rewind" phase, so the rewind plays as proc + abilityIndex 2 (L07 ability[2] = rewind)
	expectEq(count("L07", "rewind"), 0, "no dead 'rewind' phase any more")
	expectEq(count("L07", "proc"), 1, "rewind on the rewound enemy")
	expectEq(find("L07", "proc").ctx.abilityIndex, 2, "ability[2]")
	expectEq(cancelled("L07.status"), 1, "its slow mark ended with the rewind")
	Wiring.CancelEnemy(enemies[1].part)
	expectEq(cancelled("L07.status"), 2, "an enemy that leaves loses its mark")
	profiles.L07 = nil
end)

test("R04 schema 2: spread plays once when one tick carries more than one bolt of a cell", function()
	setup()
	profiles.R04 = profile({ schema = 2, beats = {} })
	enemy(1)
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4, launchCf = "cf" }
	local function bolt(cell, vo)
		Wiring.Shot({ Type = "R04", Id = 1, Distance = 5, Flight = 0.1, Cell = cell, Seat = 1, Vo = vo }, g)
	end
	bolt(3)
	expectEq(count("R04", "ability"), 0, "single bolt: no spread")
	Wiring.Step(0.2)
	bolt(3)
	bolt(3, true)
	bolt(3)
	expectEq(count("R04", "ability"), 1, "3-bolt volley: one spread (server Vo on bolt 2)")
	expectEq(find("R04", "ability").ctx.abilityIndex, 1)
	bolt(4)
	expectEq(count("R04", "ability"), 1, "another cell's first bolt: none")
	Wiring.Clear()
	profiles.R04 = nil
	-- a non-schema-2 R04 never routes the new beat
	profiles.R04 = profile({})
	table.clear(calls)
	bolt(3)
	bolt(3, true)
	expectEq(count("R04", "ability"), 0, "legacy profile untouched")
	profiles.R04 = nil
end)

test("C02/C03/C04 schema 2: ability beats, hit status, fork only on a different target", function()
	setup()
	for _, id in { "C02", "C03", "C04" } do
		profiles[id] = profile({
			schema = 2,
			beats = {},
			bonusText = function(m)
				return "+" .. m
			end,
		})
	end
	enemy(1)
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.5, dieSize = 4 }
	local function hit(rec)
		rec.Id, rec.Distance, rec.Flight = 1, 5, 0.5
		Wiring.Shot(rec, g)
		Wiring.Step(0.1)
		Wiring.Step(0.5)
	end
	hit({ Type = "C02", Boosted = true })
	expectEq(countIdx("C02", "ability", 1), 1, "boosted")
	expectEq(count("C02", "status"), 1, "hit mark")
	hit({ Type = "C02" })
	expectEq(countIdx("C02", "ability", 1), 1, "plain hit: none")
	hit({ Type = "C03", Vs = 2 })
	expectEq(countIdx("C03", "ability", 1), 1)
	expectEq(count("C03", "status"), 1)
	hit({ Type = "C03" })
	expectEq(countIdx("C03", "ability", 1), 1, "no armour bonus: none")
	hit({ Type = "C04", Lane = 1 })
	hit({ Type = "C04", Lane = -1, SharedTarget = true })
	expectEq(count("C04", "ability"), 0, "same target: no fork")
	hit({ Type = "C04", Lane = -1 })
	expectEq(count("C04", "ability"), 1, "different target: fork")
	expectEq(count("C04", "status"), 3, "status per landed hit")
	Wiring.Clear()
	for _, id in { "C02", "C03", "C04" } do
		profiles[id] = nil
	end
end)

test("C06/C14/C15 schema 2: slow ability once, C14 badge status, C15 roll beats", function()
	setup()
	for _, id in { "C06", "C14", "C15" } do
		profiles[id] = profile({
			schema = 2,
			beats = {},
			badgeText = function(v)
				return "x" .. tostring(v)
			end,
		})
	end
	enemy(1)
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.5, dieSize = 4 }
	local function hit(rec)
		rec.Id, rec.Distance, rec.Flight = 1, 5, 0.5
		Wiring.Shot(rec, g)
		Wiring.Step(0.1)
		Wiring.Step(0.5)
	end
	hit({ Type = "C06", SlowUntil = now + 3 })
	hit({ Type = "C06", SlowUntil = now + 3 })
	expectEq(count("C06", "ability"), 1, "slow ability once per new slow")
	hit({ Type = "C14", Hv = true, Vs = 2 })
	expectEq(find("C14", "status").ctx.badgeText, "x2")
	expectEq(count("C14", "proc"), 0, "no legacy proc phase")
	hit({ Type = "C15", Wg = 6 })
	expectEq(find("C15", "ability").ctx.badgeText, "6")
	expectEq(find("C15", "impact").ctx.boss, true, "bucket 6 = boss hit")
	Wiring.Clear()
	for _, id in { "C06", "C14", "C15" } do
		profiles[id] = nil
	end
end)

test("R05/R06/XR05 schema 2: freeze+slow abilities, poison stack beat, beacon ability indices and halo", function()
	setup()
	for _, id in { "R05", "R06", "XR05" } do
		profiles[id] = profile({ schema = 2, beats = {}, LINK_REPLAY_MS = 1000 })
	end
	enemy(1)
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.5, dieSize = 4 }
	local function hit(rec)
		rec.Id, rec.Distance, rec.Flight = 1, 5, 0.5
		Wiring.Shot(rec, g)
		Wiring.Step(0.1)
		Wiring.Step(0.5)
	end
	hit({ Type = "R05", SlowUntil = now + 3, FrozenUntil = now + 0.6 })
	expectEq(count("R05", "ability"), 2, "freeze ability[1] + slow ability[2]")
	expectEq(count("R05", "status"), 1, "slow start only (no freeze status; the loop follows the 2.65 s start beat)")
	hit({ Type = "R06", PoisonStacks = 2, PoisonUntil = now + 3 })
	hit({ Type = "R06", PoisonStacks = 2, PoisonUntil = now + 3 })
	expectEq(countIdx("R06", "ability", 2), 1, "stack beat once per count")
	Wiring.Kill({ SpreadTo = 2, PoisonStacks = 2 }, { dead = enemies[1].part, receiver = { part = enemies[1].part } })
	Wiring.Step(0.7)
	expectEq(count("R06", "proc"), 1, "spread = ability[1] via proc")
	setup()
	Wiring.Board(1, board({ [7] = "XR05", [8] = "C01" }), { arena = "Solo" })
	expectEq(count("XR05", "pre"), 0, "no legacy pre")
	expectEq(count("XR05", "proc"), 2, "aura ability[2] + link ability[1]")
	expectEq(count("XR05", "status"), 2, "neighbour halo start + loop")
	Wiring.Step(1.05)
	expectEq(count("XR05", "proc"), 3, "sustain beam replay = proc ability[3]")
	Wiring.Board(1, board({ [7] = "XR05" }), { arena = "Solo" })
	expectEq(cancelled("XR05.status"), 1, "halo loop cancelled")
	Wiring.Clear()
	for _, id in { "R05", "R06", "XR05" } do
		profiles[id] = nil
	end
end)

test("XC10/E07/E11 schema 2: root ability + stamp status, boss stopwatch stop, windup as proc ability[2]", function()
	setup()
	for _, id in { "XC10", "E07", "E11" } do
		profiles[id] = profile({
			schema = 2,
			beats = {},
			bossSlowMs = 1500,
			RESET_MS = 150,
			WINDUP_MS = 250,
			chunkFraction = function(chunk, maxHp)
				return chunk / maxHp
			end,
		})
	end
	enemy(1)
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.5, dieSize = 4 }
	local rec = { Type = "XC10", Id = 1, Distance = 5, Flight = 0.5, Rt = now + 2, Rc = 0.2 }
	Wiring.Shot(rec, g)
	Wiring.Step(0.1)
	Wiring.Step(0.5)
	expectEq(count("XC10", "ability"), 1, "root = ability[1]")
	expectEq(count("XC10", "status"), 1, "stamp status start (the mark loop follows the root)")
	Wiring.Record(shotRec("E11", { Reap = 4, Chunk = 80 }))
	expectEq(count("E11", "windup"), 0, "no windup phase for schema 2")
	expectEq(find("E11", "proc").ctx.abilityIndex, 2, "windup = ability[2]")
	Wiring.Step(0.6)
	expectEq(find("E11", "status").ctx.statusStage, "start", "reap status start")
	enemy(2, "Boss")
	Wiring.Record({ Type = "E07", Id = 0, Cell = 3, Seat = 1, PullIds = { 2 } })
	local before = count("E07", "status")
	Wiring.Step(1.6)
	expectEq(count("E07", "status"), before + 1, "boss stopwatch stop at slow end")
	Wiring.Clear()
	for _, id in { "XC10", "E07", "E11" } do
		profiles[id] = nil
	end
end)

test("XE14/XL02/XL07 schema 2: ability indices, status start/loop/stop, free die spawn, boss crack", function()
	setup()
	for _, id in { "XE14", "XL02", "XL07" } do
		profiles[id] = profile({
			schema = 2,
			beats = {},
			TELEGRAPH_MS = 300,
			STRIKE_MS = 100,
			WARN_MS = 500,
			every = 5,
			chunkFraction = function(chunk, maxHp)
				return chunk / maxHp
			end,
		})
	end
	Wiring.Record({ Type = "XE14", Id = 0, Cell = 3, Seat = 1, Su = 8, SuAt = 107, Sp = 0.5 })
	expectEq(find("XE14", "ability").ctx.abilityIndex, 2, "telegraph = ability[2]")
	Wiring.Step(0.5)
	expectEq(count("XE14", "proc"), 1, "strike (ability[1])")
	Wiring.Step(6.1)
	expectEq(count("XE14", "ability"), 2, "warn (ability[3])")
	Wiring.Step(2)
	expectEq(count("XE14", "status"), 3, "start + loop + stop")
	expectEq(cancelled("XE14.status"), 1, "loop stops at SuAt")
	Wiring.Record({ Type = "XL02", Id = 0, Cell = 3, Seat = 1, TransformedCell = 4 })
	expectEq(count("XL02", "ability"), 1, "pip fill on the forge merge")
	Wiring.Board(1, board({ [4] = "XL10", [8] = "XL10" }), { arena = "Solo" }) -- no crash on schema 2
	expectEq(count("XL02", "free"), 0, "no legacy free call")
	expect(count("XL02", "ability") > 1, "free die spawn = ability[3]")
	enemy(1, "Boss")
	Wiring.Record(shotRec("XL07", { Sk = 5, Se = 5, Chunk = 50, Flight = 0.5 }))
	Wiring.Step(2)
	expectEq(find("XL07", "ability").ctx.abilityIndex, 3, "windup = ability[3]")
	expectEq(count("XL07", "status"), 2, "start + stop on the crack")
	Wiring.Clear()
	for _, id in { "XE14", "XL02", "XL07" } do
		profiles[id] = nil
	end
end)

test("C05/C07/XC11 schema 2: lock at launch, chain arc at the chained enemy, splash telegraph", function()
	setup()
	for _, id in { "C05", "C07", "XC11" } do
		profiles[id] = profile({
			schema = 2,
			beats = {},
			extraHitCtx = function(ctx, cf)
				local out = table.clone(ctx)
				out.cf = cf
				return out
			end,
		})
	end
	enemy(1)
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "hit" }
	Wiring.Shot({ Type = "C05", Id = 1, Distance = 5, Flight = 0.1 }, g)
	expectEq(find("C05", "ability").ctx.abilityIndex, 1, "lock at launch")
	expect(find("C05", "ability").ctx.enemy == enemies[1].part, "on the target")
	Wiring.Step(0.2)
	expectEq(find("C05", "status").ctx.statusStage, "start", "status.start at the hit")
	Wiring.Shot({ Type = "XC11", Id = 1, Distance = 5, Flight = 0.1 }, g)
	expectEq(find("XC11", "ability").ctx.abilityIndex, 2, "splash telegraph")
	expect(find("XC11", "ability").ctx.cf == "hit", "at the aim point")
	g.chain = function()
		return { part = enemies[1].part, cf = "chainCf" }
	end
	Wiring.Shot({ Type = "C07", Id = 1, Distance = 5, Flight = 0.1, Boosted = true, ChainTo = 2 }, g)
	Wiring.Step(0.2)
	local arc = findIdx("C07", "ability", 1)
	expectEq(arc.ctx.abilityIndex, 1, "arc = ability[1]")
	expect(arc.ctx.cf == "chainCf" and arc.ctx.from ~= nil and arc.ctx.to ~= nil, "arc at the chain cf")
	expect(arc.ctx.from == enemies[1].part and arc.ctx.to == enemies[1].part, "arc ends are enemy parts, never Vector3")
	Wiring.Clear()
	for _, id in { "C05", "C07", "XC11" } do
		profiles[id] = nil
	end
end)

test(
	"XR02/R01/R02 schema 2: chain ability per link, hex status start/loop/stop + stack_pop, paying-kill payout",
	function()
		setup()
		profiles.XR02 = profile({
			schema = 2,
			beats = {},
			chainPlan = profiles.XR02.chainPlan,
			hitCtx = profiles.XR02.hitCtx,
		})
		profiles.R01 = profile({ schema = 2, beats = {} })
		profiles.R02 = profile({
			schema = 2,
			beats = {},
			shouldPlay = function(rec, seat)
				return rec.Tt ~= nil and rec.Ts == seat
			end,
		})
		local front = enemy(1)
		enemy(2)
		enemy(3)
		local g = { enemy = { part = front.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
		Wiring.Shot(
			{ Type = "XR02", Id = 1, Distance = 5, Flight = 0.1, ChainDistances = { 4, 3 }, ChainIds = { 2, 3 } },
			g
		)
		Wiring.Step(0.12)
		Wiring.Step(0.1)
		Wiring.Step(0.1)
		expectEq(count("XR02", "proc"), 0, "no legacy proc for schema 2")
		expectEq(count("XR02", "ability"), 2, "ability[1] per chain link")
		local link = find("XR02", "ability")
		expect(link.ctx.abilityIndex == 1 and link.ctx.from == front.part and link.ctx.to == enemies[2].part, "from/to")
		expect(link.ctx.cf ~= nil, "cf at the chained enemy")
		setup()
		local victim = enemy(1)
		g = { enemy = { part = victim.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
		Wiring.Shot({ Type = "R01", Id = 1, Distance = 5, Flight = 0.1, Hx = 1 }, g)
		Wiring.Step(0.2)
		expectEq(count("R01", "status"), 1, "start on the first Hx (the hex row replaces the loop)")
		expectEq(countIdx("R01", "ability", 1), 1, "stack_pop on the first Hx")
		expectEq(countIdx("R01", "ability", 2), 1, "hex row for 1 stack")
		Wiring.Shot({ Type = "R01", Id = 2, Distance = 5, Flight = 0.1, Hx = 2 }, g)
		Wiring.Step(0.2)
		expectEq(countIdx("R01", "ability", 1), 2, "stack_pop when Hx rises")
		expectEq(count("R01", "status"), 1, "no second start")
		Wiring.Shot({ Type = "R01", Id = 3, Distance = 5, Flight = 0.1, Hx = 2 }, g)
		Wiring.Step(0.2)
		expectEq(countIdx("R01", "ability", 1), 2, "no pop when Hx is unchanged")
		Wiring.CancelEnemy(victim.part)
		expectEq(cancelled("R01.ability"), 2, "row replaced once, then stopped on cancel")
		expectEq(count("R01", "status"), 2, "stop beat on cancel")
		setup()
		local at = { cf = "k", enemy = victim.part, localSeat = 1 }
		expectEq(Wiring.Payout({ Tt = 5, Ts = 2 }, at), true, "other seat's payout is drawn too")
		expectEq(Wiring.Payout({}, at), false, "non-paying kill")
		expectEq(Wiring.Payout({ Tt = 5, Ts = 1 }, at), false, "coalesced within 250 ms, any seat")
		for i = 1, 8 do
			clockNow = 0.3 * i
			Wiring.Payout({ Tt = 5, Ts = 1 }, at)
		end
		expectEq(count("R02", "ability"), 9, "kills 300 ms apart each play")
		expectEq(find("R02", "ability").ctx.abilityIndex, 1, "payout = ability[1]")
		Wiring.Clear()
		for _, id in { "XR02", "R01", "R02" } do
			profiles[id] = nil
		end
	end
)

test("XS01 pierce plays per server victim id once the field exists (inert without it)", function()
	setup()
	enemy(1)
	enemy(2)
	enemy(3)
	local rec = { Type = "XS01", Id = 1, Distance = 5, Flight = 0.1, PierceIds = { 2, 3 } }
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
	Wiring.Shot(rec, g)
	Wiring.Step(0.2)
	Wiring.Step(0.5)
	expectEq(count("XS01", "pierce"), 2, "one burst per victim behind")
	setup()
	enemy(1)
	rec.PierceIds = nil
	Wiring.Shot(rec, { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4 })
	Wiring.Step(0.5)
	expectEq(count("XS01", "pierce"), 0, "no field, no burst")
end)

test("the pending cap keeps event timers bounded and Clear leaves nothing behind", function()
	setup()
	enemy(1)
	enemy(2)
	for _ = 1, 300 do
		Wiring.Record(shotRec("C01", { Cell = nil, Sh = { 2, 5 }, Ss = 0.3 }))
	end
	Wiring.Clear()
	local c = Wiring.counts()
	expectEq(c.pending + c.statuses + c.holds + c.sets, 0, "everything cleared")
end)

test(
	"E04/XE12/XE13/L04 schema 2: detonation + fill + telegraph, tether beats, mint payout + timer, L04 rows",
	function()
		setup()
		local saved = { E04 = profiles.E04, XE12 = profiles.XE12, XE13 = profiles.XE13, L04 = profiles.L04 }
		profiles.E04 = profile({ schema = 2, beats = {} })
		profiles.XE12 = profile({ schema = 2, beats = {}, edges = edges, shouldPulse = profiles.XE12.shouldPulse })
		profiles.XE13 = profile({
			schema = 2,
			beats = {},
			TELEGRAPH_MS = 500,
			mpText = function(mp)
				return ("+%d MP"):format(mp)
			end,
		})
		profiles.L04 = profile({ schema = 2, beats = {} })
		-- E04: Marker draws ability[1] scaled by the event radius; the Det record starts the fill, the next Det cancels it
		local det = { Type = "E04", Id = 0, Cell = 3, Seat = 1, Det = { t = now, radius = 5 } }
		expectEq(Wiring.Record(det), false, "the marker is not claimed (the old flight still runs)")
		Wiring.Marker(det, { cf = "g", dieSize = 4 })
		expectEq(count("E04", "ability"), 2, "fill + detonation ring")
		expectEq(countIdx("E04", "ability", 3), 1, "fill = ability[3]")
		expectNear(find("E04", "ability").ctx.dieSize, 2, 1e-9, "radius 5 sizes the 20-stud ring to 10")
		Wiring.Record(det)
		expectEq(cancelled("E04.ability"), 1, "the next detonation cancels the previous fill")
		Wiring.Step(5.5)
		expectEq(countIdx("E04", "ability", 2), 1, "telegraph when the fill ends (only the newest)")
		-- E04 burn: status start + loop, stop at the stamp
		setup()
		local victim = enemy(1)
		local g = { enemy = { part = victim.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
		Wiring.Shot({ Type = "E04", Id = 1, Distance = 5, Flight = 0.1, Burning = true, BurnUntil = now + 2 }, g)
		Wiring.Step(0.2)
		expectEq(count("E04", "status"), 2, "burn start + loop")
		Wiring.Step(2.5)
		expectEq(count("E04", "status"), 3, "burn stop at the stamp")
		-- XE12: form / pulse / death as proc abilityIndex 2 / 1 / 3, status start + loop + stop
		setup()
		enemy(1)
		enemy(2)
		Wiring.Record(shotRec("XE12", { Tt = { 1, 2 } }))
		Wiring.Step(0.5)
		expectEq(count("XE12", "form"), 0, "no legacy form")
		expectEq(countIdx("XE12", "proc", 2), 1, "form = proc[2]")
		expect(find("XE12", "proc").ctx.from ~= nil and find("XE12", "proc").ctx.to ~= nil, "thread ends")
		expectEq(count("XE12", "status"), 4, "start + loop on both members")
		Wiring.Record(shotRec("XE12", { Id = 1, Sh = { 2, 5 }, Ss = 0.3 }))
		Wiring.Step(0.5)
		expectEq(countIdx("XE12", "proc", 1), 1, "pulse = proc[1]")
		Wiring.Step(4)
		expect(countIdx("XE12", "proc", 3) >= 1, "death = proc[3] when the set ends")
		expect(find("XE12", "status") ~= nil and count("XE12", "status") >= 6, "stop on both members")
		-- XE13: payout ability[1], telegraph ability[2] 500 ms before the next MintAt, status stop / start / loop
		setup()
		Wiring.Record({ Type = "XE13", Id = 0, Cell = 3, Seat = 1, Mp = 40, MintAt = now + 10 })
		expectEq(countIdx("XE13", "proc", 1), 1, "payout = ability[1]")
		expectEq(find("XE13", "proc").ctx.badgeText, "+40 MP", "payout label from the server Mp")
		expectEq(count("XE13", "status"), 3, "stop, then start + held loop")
		Wiring.Step(9.4)
		expectEq(countIdx("XE13", "proc", 2), 0, "no telegraph yet")
		Wiring.Step(0.2)
		expectEq(countIdx("XE13", "proc", 2), 1, "telegraph at MintAt - 500 ms")
		-- L04: a row of 5 with an L04 activates, holds, then breaks
		setup()
		Wiring.Board(1, board({ "C02", "C02", "L04", "C02" }), { arena = 1 })
		expectEq(countIdx("L04", "proc", 1), 0, "4 cells: no row")
		Wiring.Board(1, board({ "C02", "C02", "L04", "C02", "C02" }), { arena = 1 })
		expectEq(countIdx("L04", "proc", 1), 1, "row_activate at the completing die")
		local act = find("L04", "proc")
		expect(act.ctx.from == "die1:1" and act.ctx.to == "die1:5" and act.ctx.cf.cell == 5, "beam = row ends")
		expectEq(countIdx("L04", "proc", 3), 5, "row_held on each die")
		Wiring.Step(0.5)
		expectEq(countIdx("L04", "proc", 2), 5, "row_cell on each die, staggered")
		Wiring.Board(1, board({ "C02", false, "L04", "C02", "C02" }), { arena = 1 })
		expectEq(cancelled("L04.proc"), 5, "held cancelled on break")
		expectEq(countIdx("L04", "proc", 4), 1, "row_break")
		Wiring.Board(1, nil, { arena = 1 })
		expectEq(countIdx("L04", "proc", 4), 1, "a cleared board plays no break")
		setup()
		Wiring.Board(1, board({ "C02", "C02", "C02", "C02", "C02" }), { arena = 1 })
		expectEq(countIdx("L04", "proc", 1), 0, "no L04 in the row")
		Wiring.Clear()
		for _, id in { "E04", "XE12", "XE13", "L04" } do
			profiles[id] = saved[id]
		end
	end
)

test("XL04 / XL05 / XL06 schema 2: column, full board, gem count beats", function()
	setup()
	for _, id in { "XL04", "XL05", "XL06" } do
		profiles[id] = profile({ schema = 2, beats = {} })
	end
	local function cells(fill, extra)
		local out = {}
		for cell = 1, 15 do
			out[cell] = fill
		end
		for cell, id in extra or {} do
			out[cell] = id
		end
		return out
	end
	-- XL04: column 1 (cells 1, 6, 11) with an XL04
	Wiring.Board(1, board(cells(false, { [1] = "XL04", [6] = "C02" })), { arena = 1 })
	expectEq(countIdx("XL04", "proc", 1), 0, "2 of 3: no column")
	Wiring.Board(1, board(cells(false, { [1] = "XL04", [6] = "C02", [11] = "C02" })), { arena = 1 })
	expectEq(countIdx("XL04", "proc", 1), 1, "column_activate")
	local act = find("XL04", "proc")
	expect(
		act.ctx.from.cell == 11 and act.ctx.to.cell == 1 and act.ctx.cf.cell == 11,
		"beam = column ends as points, not die parts"
	)
	expect(act.ctx.from.up == 4 + 1.8 and act.ctx.to.up == 4 + 1.8, "beam ends at cap height (1.8 above the top)")
	expectEq(countIdx("XL04", "proc", 3), 3, "column_held on each die")
	Wiring.Step(0.5)
	expectEq(countIdx("XL04", "proc", 2), 3, "column_cell on each die, staggered")
	Wiring.Board(1, board(cells(false, { [1] = "XL04", [11] = "C02" })), { arena = 1 })
	expectEq(cancelled("XL04.proc"), 3, "held cancelled on break")
	expectEq(countIdx("XL04", "proc", 4), 1, "column_break")
	-- XL05: 14 -> 15 plays on / cell / held, 15 -> 14 plays off
	setup()
	Wiring.Board(1, board(cells("C02", { [8] = false })), { arena = 1 })
	Wiring.Board(1, board(cells("C02", { [3] = "XL05" })), { arena = 1 })
	expectEq(countIdx("XL05", "proc", 1), 1, "board_on at the completing cell")
	expectEq(countIdx("XL05", "proc", 3), 15, "board_held covers all 15 dice")
	Wiring.Step(2)
	expectEq(countIdx("XL05", "proc", 2), 15, "board_cell on all 15 after dist / 12")
	Wiring.Board(1, board(cells("C02", { [3] = "XL05", [8] = false })), { arena = 1 })
	expectEq(cancelled("XL05.proc"), 15, "all held cues cancelled")
	expectEq(countIdx("XL05", "proc", 4), 14, "board_off on the remaining dice")
	-- XL06: gem count up / down by distinct types, set held at 5
	setup()
	Wiring.Board(1, board({ "XL06" }), { arena = 1 })
	Wiring.Board(1, board({ "XL06", "C01", "C02" }), { arena = 1 })
	expectEq(countIdx("XL06", "proc", 2), 1, "count_up_2")
	expectEq(countIdx("XL06", "proc", 3), 1, "count_up_3")
	Wiring.Board(1, board({ "XL06", "C01", "C02", "C03", "C04" }), { arena = 1 })
	expectEq(countIdx("XL06", "proc", 11), 1, "set_held at 5")
	Wiring.Board(1, board({ "XL06", "C01", "C02", "C03" }), { arena = 1 })
	expectEq(countIdx("XL06", "proc", 10), 1, "count_down_5 = ability[10]")
	expectEq(cancelled("XL06.proc"), 1, "set_held cancelled")
	Wiring.Clear()
	for _, id in { "XL04", "XL05", "XL06" } do
		profiles[id] = nil
	end
end)

test(
	"M04 / XM02 / XM03 / XM04 / XM05 / XL09 / XL10 schema 2: crit sweep, singularity, eclipse, merge forks, web, prism",
	function()
		setup()
		local saved = {}
		for _, id in { "M04", "XM02", "XM03", "XM04", "XM05", "XL09", "XL10" } do
			saved[id] = profiles[id]
			profiles[id] = profile({
				schema = 2,
				beats = {},
				edges = edges,
				rippleSchedule = saved[id] and saved[id].rippleSchedule,
				shouldRipple = saved[id] and saved[id].shouldRipple,
			})
		end
		local function cells(extra)
			local out = {}
			for cell, id in extra do
				out[cell] = id
			end
			return out
		end
		-- M04: crit = ability[1] + one sweep (ability[2]) per lane, aimed along the lane
		local victim = enemy(1)
		local g = {
			enemy = { part = victim.part, kind = "Grunt" },
			flight = 0.1,
			dieSize = 4,
			impactCf = "I",
			from = { name = "d" },
			to = victim.part,
		}
		Wiring.Shot({ Type = "M04", Id = 1, Distance = 5, Flight = 0.1, Critical = true, Seat = 1, Cell = 3 }, g)
		Wiring.Shot({ Type = "M04", Id = 2, Distance = 5, Flight = 0.1, Critical = true, Seat = 1, Cell = 3 }, g)
		Wiring.Step(0.2)
		expectEq(countIdx("M04", "ability", 1), 2, "crit per critical shot")
		expectEq(countIdx("M04", "ability", 2), 1, "one sweep per lane at a time")
		expectEq(find("M04", "ability").ctx.abilityIndex, 1, "crit first")
		-- M04 singularity: the die that becomes the only Twin Void gathers once; nothing is held and nothing stays behind
		Wiring.Board(1, board(cells({ [3] = "M04" })), { arena = 1 })
		expectEq(count("M04", "proc"), 0, "nothing on the first sync")
		Wiring.Board(1, board(cells({ [3] = "M04", [8] = "M04" })), { arena = 1 })
		expectEq(count("M04", "proc"), 0, "a second one plays nothing")
		Wiring.Board(1, board(cells({ [8] = "M04" })), { arena = 1 })
		Wiring.Board(1, board(cells({ [8] = "M04" })), { arena = 1 })
		expectEq(countIdx("M04", "proc", 1), 1, "gathers once when merged back to one")
		Wiring.Board(1, board(cells({})), { arena = 1 })
		expectEq(count("M04", "proc"), 1, "leaving the board plays no looping rift")
		-- XM02: Ecl marker = status start / loop / stop; Ec0 = telegraph, active at EcOn, fade at EcOff
		setup()
		victim = enemy(1)
		g = { enemy = { part = victim.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
		Wiring.Shot({ Type = "XM02", Id = 1, Distance = 5, Flight = 0.1, Ecl = true }, g)
		Wiring.Step(0.2)
		expectEq(count("XM02", "status"), 2, "start + loop")
		Wiring.Step(0.7)
		expectEq(count("XM02", "status"), 3, "stop when the marker lapses")
		Wiring.Record({ Type = "XM02", Id = 0, Cell = 3, Seat = 1, Ec0 = 100, EcOn = 100.4, EcOff = 105.4 })
		expectEq(countIdx("XM02", "proc", 1), 1, "telegraph now")
		Wiring.Step(0.5)
		expectEq(countIdx("XM02", "proc", 2), 1, "active at EcOn")
		Wiring.Step(5)
		expectEq(cancelled("XM02.proc"), 1, "active cancelled at EcOff")
		expectEq(countIdx("XM02", "proc", 3), 1, "fade")
		-- XM03: Duel locks the opponent cells, Co-op decrees every own die
		setup()
		Wiring.Record({ Type = "XM03", Id = 0, Cell = 3, Seat = 1, Gv = { Cells = { 2, 4 }, Seat = 2, Until = 103 } })
		expectEq(countIdx("XM03", "proc", 1), 1, "duel telegraph")
		Wiring.Step(1.3)
		expectEq(countIdx("XM03", "proc", 2), 2, "plate per target")
		expectEq(countIdx("XM03", "proc", 3), 2, "slam per target")
		Wiring.Step(2)
		expectEq(count("XM03", "status"), 6, "lock start + loop + stop per target")
		setup()
		Wiring.Board(1, board({ [3] = "XM03", [4] = "XM04" }), { arena = 1 })
		Wiring.Record({ Type = "XM03", Id = 0, Cell = 3, Seat = 1, Gv = { Decree = 0.2, Speed = 1, Until = 103 } })
		Wiring.Step(1)
		expectEq(countIdx("XM03", "proc", 4), 1, "coop telegraph")
		expectEq(countIdx("XM03", "proc", 5), 1, "wave")
		expectEq(countIdx("XM03", "proc", 6), 2, "peak on each own die")
		Wiring.Step(0.5)
		expectEq(countIdx("XM03", "proc", 7), 2, "decree held on each own die")
		Wiring.Step(2)
		expectEq(countIdx("XM03", "proc", 8), 2, "decree end")
		expectEq(cancelled("XM03.proc"), 2, "held stopped at Until")
		-- XM04: Duel = [1]-[4] + afterglow [9], Co-op = [5]-[8] + [10]
		setup()
		Wiring.Record({ Type = "XM04", Id = 0, Cell = 3, Seat = 1, Hq = { Cells = { 2 }, Pips = { 3 }, Seat = 2 } })
		Wiring.Step(1)
		expectEq(countIdx("XM04", "proc", 1), 1, "duel tele")
		expectEq(countIdx("XM04", "proc", 3), 1, "duel card")
		expectEq(find("XM04", "proc").ctx.abilityIndex, 1, "tele first")
		expect(calls[#calls].ctx.abilityIndex == 4, "flip last")
		Wiring.Step(0.6)
		expectEq(countIdx("XM04", "proc", 9), 1, "afterglow down")
		Wiring.Step(2)
		expectEq(cancelled("XM04.proc"), 1, "afterglow stops at +3.5 s")
		setup()
		Wiring.Record({ Type = "XM04", Id = 0, Cell = 3, Seat = 1, Hq = { Cells = { 2 }, Pips = { 3 }, Seat = 1 } })
		Wiring.Step(1.6)
		expectEq(countIdx("XM04", "proc", 5), 1, "coop tele")
		expectEq(countIdx("XM04", "proc", 8), 1, "coop flip")
		expectEq(countIdx("XM04", "proc", 10), 1, "afterglow up")
		-- XM05: Duel raid (telegraph, portal at the lane, pour per Grunt, close), Co-op payout
		setup()
		Wiring.Record({ Type = "XM05", Id = 0, Cell = 3, Seat = 1, Mr = { Grunts = 3, Seat = 2 } })
		expectEq(countIdx("XM05", "proc", 1), 1, "raid telegraph")
		Wiring.Step(3)
		expectEq(countIdx("XM05", "proc", 2), 1, "portal")
		expectEq(countIdx("XM05", "proc", 3), 3, "pour per Grunt")
		expectEq(countIdx("XM05", "proc", 4), 1, "close")
		expectEq(find("XM05", "proc").ctx.cf.cell, 3, "telegraph at the merged die")
		setup()
		Wiring.Record({ Type = "XM05", Id = 0, Cell = 3, Seat = 1, Mr = { Mp = 40 } })
		Wiring.Step(0.4)
		expectEq(countIdx("XM05", "proc", 5), 1, "coop loot")
		-- XL09: web_form / ripple / expire as abilities, status start + loop per member, stop on unlink
		setup()
		enemy(1)
		enemy(2, "Brute")
		enemy(3)
		Wiring.Record(shotRec("XL09", { Nx = { 1, 2, 3 }, Nr = { 2 }, Ns = 0.2 }))
		Wiring.Step(0.5)
		expectEq(countIdx("XL09", "proc", 1), 2, "web_form per normal strand")
		expectEq(countIdx("XL09", "proc", 6), 1, "web_form_thin on the strand to the Brute")
		expectEq(count("XL09", "form") + count("XL09", "formThin") + count("XL09", "aura"), 0, "no legacy phases")
		expectEq(countIdx("XL09", "status", nil), 6, "start + loop per member")
		Wiring.Step(2)
		expectEq(countIdx("XL09", "proc", 2), 2, "ripple per normal strand")
		expectEq(countIdx("XL09", "proc", 7), 1, "ripple_thin on the Brute strand")
		Wiring.CancelEnemy(enemies[1].part)
		expectEq(count("XL09", "unlink"), 0, "no legacy unlink")
		-- XL10: charge [2], proc [1] per neighbour, fan [3] per cell, trigger [4], lock status start / loop / stop
		setup()
		Wiring.Record({ Type = "XL10", Id = 0, Cell = 3, Seat = 1, Pq = 100.55 })
		Wiring.Step(0.01)
		expectEq(countIdx("XL10", "proc", 2), 1, "charge")
		Wiring.Record({
			Type = "XL10",
			Id = 0,
			Cell = 3,
			Seat = 1,
			Pr = { t = 100.55, cells = { 2, 4 }, lk = { 4, 102.55 } },
		})
		Wiring.Step(0.7)
		expectEq(countIdx("XL10", "proc", 3), 2, "fan per cell")
		expectEq(countIdx("XL10", "proc", 1), 2, "proc per cell")
		expectEq(countIdx("XL10", "proc", 4), 1, "trigger on the source")
		Wiring.Step(2.1)
		expectEq(count("XL10", "status"), 3, "lock start + loop + stop")
		expectEq(cancelled("XL10.status"), 1, "loop stops at lk.until")
		Wiring.Clear()
		for id, p in saved do
			profiles[id] = p
		end
		for _, id in { "M04", "XM03", "XM04", "XM05" } do
			profiles[id] = nil
		end
	end
)

test(
	"XL11/XS01/XS02 schema 2: interest ability[1], status start/loop, Wyrmfire abilities 2-5, Doomsday abilities 1-3",
	function()
		setup()
		local saved = { XL11 = profiles.XL11, XS01 = profiles.XS01, XS02 = profiles.XS02 }
		profiles.XL11 = profile({ schema = 2, beats = { idle = {} } })
		profiles.XS01 = profile({
			schema = 2,
			beats = {},
			pierceCount = saved.XS01.pierceCount,
			pierceDelayMs = saved.XS01.pierceDelayMs,
			laneSegments = saved.XS01.laneSegments,
		})
		profiles.XS02 =
			profile({ schema = 2, beats = {}, periodSeconds = saved.XS02.periodSeconds, quarter = saved.XS02.quarter })
		Wiring.Board(1, board({ [3] = "XL11" }), { arena = "Solo" })
		expectEq(count("XL11", "status"), 2, "buff start + held loop")
		Wiring.Record({ Type = "XL11", Id = 0, Cell = 3, Seat = 1, Va = 12 })
		expectEq(countIdx("XL11", "proc", 1), 1, "interest = ability[1]")
		expectEq(find("XL11", "proc").ctx.badgeText, "+12", "interest label from the server Va")
		expectEq(count("XL11", "accent"), 0, "no legacy accent")
		-- XS01 pierce = ability[1] per victim
		enemy(1)
		enemy(2)
		Wiring.Shot(
			shotRec("XS01", { PierceIds = { 1, 2 }, Distance = 5, Flight = 0.1 }),
			{ enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
		)
		Wiring.Step(0.2)
		Wiring.Step(0.3)
		expectEq(countIdx("XS01", "ability", 1), 2, "pierce per victim")
		-- Wyrmfire
		local wf = { T = 101, Dur = 4, Pct = 0.05, Every = 12 }
		Wiring.Record({ Type = "XS01", Id = 0, Cell = 3, Seat = 1, Wf = wf })
		Wiring.Step(0.8)
		expectEq(countIdx("XS01", "proc", 2), 1, "pre")
		now = 101
		Wiring.Step(0.3)
		expectEq(countIdx("XS01", "proc", 3), 1, "trigger")
		expectEq(countIdx("XS01", "proc", 4), 3, "lane loop per segment")
		now = 105
		Wiring.Step(4.5)
		expectEq(countIdx("XS01", "proc", 5), 3, "burn end per segment")
		expectEq(count("XS01", "pre"), 0, "no legacy pre")
		-- Doomsday
		setup()
		profiles.XL11, profiles.XS01, profiles.XS02 = nil, nil, profile({ schema = 2, beats = {} })
		Wiring.Board(1, board({ [3] = "XS02" }), { arena = "Solo" })
		Wiring.Record({ Type = "XS02", Id = 0, Cell = 3, Seat = 1, Dm = 130, Dp = 0.1 })
		expectEq(count("XS02", "status"), 2, "countdown start + loop")
		now = 129.5
		Wiring.Step(40)
		expectEq(countIdx("XS02", "proc", 1), 1, "telegraph = ability[1]")
		Wiring.Record({ Type = "XS02", Id = 0, Cell = 3, Seat = 1, Dm = 160, Ds = 2, Dp = 0.1 })
		expectEq(countIdx("XS02", "proc", 2), 1, "strike = ability[2]")
		expectEq(countIdx("XS02", "proc", 3), 2, "drain per victim = ability[3]")
		expect(cancelled("XS02.status") >= 1, "loop stops at the strike")
		expectEq(find("XS02", "status").ctx.statusStage, "start", "countdown starts with status.start")
		Wiring.Clear()
		profiles.XL11, profiles.XS01, profiles.XS02 = saved.XL11, saved.XS01, saved.XS02
	end
)

test("XS01 lane burn: a segment whose Play returns nil (pool/budget full) is retried and still ignites", function()
	setup()
	local saved = profiles.XS01
	profiles.XS01 = profile({ schema = 2, beats = {}, laneSegments = saved.laneSegments })
	local refused = 0
	Wiring.setHost({
		Get = function(id)
			return profiles[id]
		end,
		Play = function(id, phase, ctx)
			table.insert(calls, { id = id, phase = phase, ctx = ctx })
			if ctx.abilityIndex == 4 and refused < 62 then -- 60 more than the old 40-try (2 s) cap
				refused += 1
				return false, nil
			end
			return true, handle(id .. "." .. phase)
		end,
		Run = function()
			return handle("run")
		end,
		Travel = function()
			return handle("travel")
		end,
		Low = function()
			return false
		end,
		Now = function()
			return now
		end,
		Clock = function()
			return clockNow
		end,
	})
	Wiring.Board(1, board({ [3] = "XS01" }), { arena = "Solo" })
	Wiring.Record({ Type = "XS01", Id = 0, Cell = 3, Seat = 1, Wf = { T = 101, Dur = 4, Pct = 0.05, Every = 12 } })
	now = 101
	Wiring.Step(1)
	for _ = 1, 120 do
		Wiring.Step(0.05)
	end
	expectEq(refused, 62, "62 plays were refused")
	local lit = 0
	for _, c in calls do
		if c.id == "XS01" and c.ctx.abilityIndex == 4 and c.ctx.cf ~= nil then
			lit += 1
		end
	end
	expectEq(lit, 3 + 62, "3 segments + 62 retries (never dropped, even past 2 s)")
	local keys, distinct = {}, 0
	for _, c in calls do
		local dk = c.ctx.abilityIndex == 4 and c.ctx.dieKey
		if dk and not keys[dk] then
			keys[dk] = true
			distinct += 1
		end
	end
	expectEq(distinct, 3, "each lane segment has its own dieKey (own Dice scene-budget slot)")
	profiles.XS01 = saved
	Wiring.Clear()
end)

test(
	"batch 12: crit heavy hit, XC11 splash victims, XC10 / C02 badge values, C04 single fire, status on hit",
	function()
		local function land(id, rec, kind)
			local victim = enemy(1)
			rec.Type, rec.Id, rec.Distance, rec.Flight = id, 1, 5, 0.1
			Wiring.Shot(
				rec,
				{ enemy = { part = victim.part, kind = kind or "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
			)
			Wiring.Step(0.2)
		end
		local keep = {}
		for _, id in { "C01", "XR02", "R04", "R02", "XC11", "XC10", "C04", "C02" } do
			keep[id] = profiles[id]
			profiles[id] = profile({
				schema = 2,
				beats = {},
				bonusText = function()
					return nil
				end,
			})
		end
		profiles.C02.procText = function(flat)
			return "+" .. flat
		end
		setup()
		land("C01", { Critical = true })
		expectEq(find("C01", "impact").ctx.heavy, true, "crit upgrades a normal hit to heavy")
		setup()
		land("C01", { Critical = true }, "Boss")
		expectEq(
			find("C01", "impact").ctx.boss and not find("C01", "impact").ctx.heavy,
			true,
			"boss stays boss on a crit"
		)
		setup()
		land("C01", {})
		expectEq(find("C01", "impact").ctx.heavy, false, "no crit, no heavy")
		setup()
		enemy(2)
		enemy(3)
		land("XC11", { SpIds = { 2, 3 } })
		Wiring.Step(0.5)
		expectEq(count("XC11", "ability"), 3, "telegraph at launch + splash_victim per SpIds entry")
		setup()
		land("XC10", { Rc = 0.08, Rt = now + 2 })
		expectEq(find("XC10", "ability").ctx.badgeText, "8%", "server chance in the badge")
		setup()
		land("C02", { Boosted = true, ProcFlat = 75 })
		expectEq(findIdx("C02", "ability", 1).ctx.badgeText, "+75", "server flat value in the badge")
		setup()
		local rec = { Type = "C04", Id = 1, Distance = 5, Flight = 0.1, Lane = 1 }
		local g = { enemy = { part = enemy(1).part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
		Wiring.Shot(rec, g)
		Wiring.Shot({ Type = "C04", Id = 2, Distance = 5, Flight = 0.1, Lane = -1, SharedTarget = true }, g)
		expectEq(count("C04", "launch"), 1, "twin shot: one fire beat per attack")
		for _, id in { "XR02", "R04", "R02" } do
			setup()
			land(id, {})
			expectEq(count(id, "status"), 1, id .. " status.start on the hit")
		end
		for id, saved in keep do
			profiles[id] = saved
		end
		for _, id in { "C01", "XR02", "R04", "R02", "XC11", "XC10", "C04", "C02" } do
			if keep[id] == nil then
				profiles[id] = nil
			end
		end
	end
)

test(
	"batch 12: E04 burn restarts on Det ids and stops at the detonation, XS01 status, XS02 re-arms, M merge beats, XM05 cap",
	function()
		setup()
		local saved = { E04 = profiles.E04, XS01 = profiles.XS01, XS02 = profiles.XS02 }
		profiles.E04 = profile({ schema = 2, beats = {} })
		Wiring.Board(1, board({ [3] = "E04" }), { arena = "Solo" })
		local burning, fresh = enemy(1), enemy(2)
		Wiring.Shot(
			{ Type = "E04", Id = 1, Distance = 5, Flight = 0.1, Burning = true, BurnUntil = now + 3 },
			{ enemy = { part = burning.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
		)
		Wiring.Step(0.2)
		local before = count("E04", "status")
		Wiring.Record({
			Type = "E04",
			Id = 0,
			Cell = 3,
			Seat = 1,
			Det = { t = now, radius = 10, ids = { 2 }, burnUntil = now + 3 },
		})
		local stops = 0
		for _, c in calls do
			if
				c.id == "E04"
				and c.phase == "status"
				and c.ctx.statusStage == "stop"
				and c.ctx.enemy == burning.part
			then
				stops += 1
			end
		end
		expectEq(stops, 1, "burning enemy gets the stop beat at the detonation")
		expectEq(count("E04", "status") - before, 3, "stop + start + loop on the re-ignited enemy")
		expect(fresh.part ~= nil, "re-ignited enemy present")
		-- XS01 status on the lane enemies
		setup()
		profiles.XS01 = profile({
			schema = 2,
			beats = { status = {} },
			laneSegments = function()
				return 1
			end,
		})
		Wiring.Board(1, board({ [3] = "XS01" }), { arena = "Solo" })
		enemy(1)
		Wiring.Record({ Type = "XS01", Id = 0, Cell = 3, Seat = 1, Wf = { T = now, Dur = 6, Pct = 0.004, Every = 12 } })
		Wiring.Step(0.1)
		expectEq(count("XS01", "status"), 4, "start + loop per victim, one victim in the fake world x2 listed")
		saved.XS01, profiles.XS01 = saved.XS01, saved.XS01
		-- XS02: the strike marker re-arms the next countdown and telegraph
		setup()
		profiles.XS02 = profile({ schema = 2, beats = {} })
		Wiring.Board(1, board({ [3] = "XS02" }), { arena = "Solo" })
		Wiring.Record({ Type = "XS02", Id = 0, Cell = 3, Seat = 1, Dm = 130, Dp = 0.1 })
		now = 130
		Wiring.Record({ Type = "XS02", Id = 0, Cell = 3, Seat = 1, Dm = 160, Ds = 2, Dp = 0.1 })
		local starts = 0
		for _, c in calls do
			if c.id == "XS02" and c.phase == "status" and c.ctx.statusStage == "start" then
				starts += 1
			end
		end
		expectEq(starts, 2, "countdown starts again after the strike")
		now = 159.5
		Wiring.Step(40)
		expectEq(countIdx("XS02", "proc", 1), 2, "telegraph before the second strike too")
		-- merge beats from the marker, XM05 pour past 6
		setup()
		for _, id in { "XM03", "XM04", "XM05" } do
			profiles[id] = profile({ schema = 2, beats = {} })
		end
		Wiring.Record({ Type = "XM03", Id = 0, Cell = 3, Seat = 1, Gv = { Decree = 0.2, Until = now + 5 } })
		Wiring.Record({ Type = "XM04", Id = 0, Cell = 3, Seat = 1, Hq = { Cells = {}, Seat = 2 } })
		Wiring.Record({ Type = "XM04", Id = 0, Cell = 3, Seat = 1, Hq = { Cells = {}, Seat = 1 } })
		Wiring.Record({ Type = "XM05", Id = 0, Cell = 3, Seat = 1, Mr = { Grunts = 10, Seat = 2 } })
		expectEq(count("XM03", "merge"), 1, "XM03 merge from the marker")
		expectEq(count("XM04", "merge"), 1, "XM04 merge in Duel only")
		expectEq(count("XM05", "merge"), 1, "XM05 merge from the marker")
		Wiring.Step(10)
		expectEq(countIdx("XM05", "proc", 3), 10, "pour follows the server grunt count")
		Wiring.Clear()
		profiles.E04, profiles.XS01, profiles.XS02 = saved.E04, saved.XS01, saved.XS02
		for _, id in { "XM03", "XM04", "XM05" } do
			profiles[id] = nil
		end
	end
)

-- Batch 13: the gap beats built in audit_cov/built_*.md ---------------------------------------------------------------------

local function v2Stubs(ids)
	local saved = {}
	for _, id in ids do
		saved[id] = profiles[id] or false
		local p = table.clone(profiles[id] or {})
		p.schema, p.beats = 2, p.beats or {}
		profiles[id] = p
	end
	return function()
		for id, old in saved do
			profiles[id] = old or nil
		end
	end
end

local function fire(id, fields, kind, seat)
	local e = enemy(1, kind)
	local rec = shotRec(id, fields)
	rec.Distance, rec.Seat = 5, seat or 1
	local g = {
		enemy = { part = e.part, kind = e.kind },
		flight = 0.1,
		dieSize = 4,
		launchCf = "L",
		impactCf = "I",
		groundCf = "G",
	}
	Wiring.Shot(rec, g)
	Wiring.Step(0.2)
	return e
end

local function stageCount(id, stage)
	local n = 0
	for _, c in calls do
		if c.id == id and c.phase == "status" and (c.ctx.statusStage or "start") == stage then
			n += 1
		end
	end
	return n
end

test("batch 13: C06 / R05 slow loops start after the start beat, XC10 keeps a capped mark after the root", function()
	setup()
	local restore = v2Stubs({ "C06", "XC10", "R05" })
	local e = fire("C06", { SlowUntil = now + 4 })
	expectEq(stageCount("C06", "start"), 1, "start beat on first sight")
	expectEq(stageCount("C06", "loop"), 0, "loop waits for the 1.75 s start beat")
	Wiring.Step(1.7)
	expectEq(stageCount("C06", "loop"), 0, "still inside the start beat")
	Wiring.Step(0.1)
	expectEq(stageCount("C06", "loop"), 1, "loop after the start beat")
	Wiring.CancelEnemy(e.part)
	expectEq(cancelled("C06.status"), 1, "the loop ends with the enemy")
	setup()
	fire("R05", { SlowUntil = now + 1.5 })
	Wiring.Step(3)
	expectEq(stageCount("R05", "loop"), 0, "a slow shorter than the 2.65 s start beat never loops")
	expectEq(stageCount("R05", "stop"), 1, "stop beat at the stamp")
	setup()
	local mark = fire("XC10", { Rt = now + 2 })
	expectEq(stageCount("XC10", "start"), 1, "root start")
	expectEq(stageCount("XC10", "loop"), 0, "no loop while rooted")
	Wiring.Step(2)
	expectEq(stageCount("XC10", "stop"), 1, "root stop")
	expectEq(stageCount("XC10", "loop"), 1, "mark loop after the root")
	local loop
	for _, c in calls do
		if c.id == "XC10" and c.ctx.statusStage == "loop" then
			loop = c
		end
	end
	expectEq(loop.ctx.holdS, 10, "10 s cap")
	Wiring.CancelEnemy(mark.part)
	expectEq(cancelled("XC10.status"), 1, "mark cancelled on death")
	restore()
end)

test(
	"batch 13: R06 / R01 hold one stack row (never status.loop), pop on a drop, boss rows, stop with the enemy",
	function()
		setup()
		local restore = v2Stubs({ "R06", "R01" })
		local e = fire("R06", { PoisonStacks = 2, PoisonUntil = now + 3 })
		expectEq(stageCount("R06", "loop"), 0, "no status.loop")
		expectEq(countIdx("R06", "ability", 4), 1, "row for 2 stacks = ability[2 + n]")
		local g = { enemy = { part = e.part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
		local function hit(stacks)
			Wiring.Shot(shotRec("R06", { PoisonStacks = stacks, PoisonUntil = now + 3, Distance = 5 }), g)
			Wiring.Step(0.2)
		end
		hit(3)
		expectEq(countIdx("R06", "ability", 5), 1, "row replaced on a count change")
		expectEq(cancelled("R06.ability"), 1, "old row stopped")
		hit(2)
		expectEq(countIdx("R06", "ability", 13), 1, "pop of the lost slot 3 = ability[10 + 3]")
		Wiring.Step(3.5)
		expectEq(Wiring.counts().statuses, 0, "row and status gone with the poison")
		setup()
		fire("R06", { PoisonStacks = 1, PoisonUntil = now + 3 }, "Boss")
		expectEq(countIdx("R06", "ability", 7), 1, "boss row = ability[6 + n]")
		setup()
		local hex = fire("R01", { Hx = 2 })
		expectEq(stageCount("R01", "loop"), 0, "no status.loop")
		expectEq(countIdx("R01", "ability", 3), 1, "hex row = ability[1 + n]")
		Wiring.Shot(
			shotRec("R01", { Hx = 3, Distance = 5 }),
			{ enemy = { part = hex.part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
		)
		Wiring.Step(0.2)
		expectEq(countIdx("R01", "ability", 4), 1, "row replaced on a count change")
		expectEq(cancelled("R01.ability"), 1, "old row stopped")
		Wiring.CancelEnemy(hex.part)
		expectEq(cancelled("R01.ability"), 2, "row stopped with the enemy")
		expectEq(stageCount("R01", "stop"), 1, "stop beat")
		setup()
		fire("R01", { Hx = 1 }, "Boss")
		expectEq(countIdx("R01", "ability", 5), 1, "boss row = ability[4 + n]")
		restore()
	end
)

test(
	"batch 13: launch extras (fire_special, M04 pulse, XM03 decree, XL06 gems) and hit extras (XM03 boss, XL06 gem, C15 settle)",
	function()
		setup()
		local restore = v2Stubs({ "C02", "C03", "C07", "C14", "C15", "M04", "XM03", "XL06" })
		profiles.C03.bonusText = function(m)
			return "+" .. m
		end
		profiles.C14.badgeText = function(v)
			return "x" .. tostring(v)
		end
		local function launches(id, index)
			local n = 0
			for _, c in calls do
				if c.id == id and c.phase == "ability" and c.ctx.abilityIndex == index and c.ctx.cf == "L" then
					n += 1
				end
			end
			return n
		end
		fire("C02", {})
		expectEq(launches("C02", 2), 0, "plain C02 shot: no telegraph")
		fire("C02", { Boosted = true })
		expectEq(launches("C02", 2), 1, "C02 boosted telegraph at the muzzle")
		fire("C03", { Vs = 1.5, Ar = true })
		expectEq(launches("C03", 2), 1, "C03 armoured")
		fire("C07", { Boosted = true })
		expectEq(launches("C07", 2), 1, "C07 boosted")
		fire("C14", {})
		expectEq(launches("C14", 1), 0, "C14 on a Grunt: none")
		fire("C14", {}, "Brute")
		fire("C14", { Hv = true })
		expectEq(launches("C14", 1), 2, "C14 Brute and Hv")
		fire("XM03", { Bm = 1.2 })
		expectEq(launches("XM03", 10), 1, "XM03 decree pulse")
		expectEq(countIdx("XM03", "ability", 9), 0, "no boss_extra on a normal hit")
		fire("XM03", { Bm = 1.2 }, "Boss")
		expectEq(countIdx("XM03", "ability", 9), 1, "boss_extra beside hit.boss")
		fire("M04", { Sg = true })
		expectEq(launches("M04", 6), 1, "M04 pulse on the server Sg flag")
		fire("M04", {})
		expectEq(launches("M04", 6), 1, "no flag, no pulse")
		setup()
		for _ = 1, 6 do
			fire("XL06", {})
		end
		expectEq(countIdx("XL06", "ability", 12), 2, "gem 1 fires again on the 6th shot")
		expectEq(countIdx("XL06", "ability", 15), 1, "gem 2")
		expectEq(countIdx("XL06", "ability", 24), 1, "gem 5")
		expectEq(countIdx("XL06", "ability", 14), 2, "gem_hit_1 follows gem 1 at the landing")
		expectEq(countIdx("XL06", "ability", 26), 1, "gem_hit_5")
		setup()
		fire("C15", { Wg = 2 })
		expectEq(countIdx("C15", "ability", 1), 1, "roll readout")
		local settle
		for _, c in calls do
			if c.id == "C15" and c.ctx.abilityIndex == 2 then
				settle = c
			end
		end
		expect(settle ~= nil and settle.ctx.cf == "L", "settle at the die's top face")
		fire("C15", { Wg = 6 })
		expectEq(countIdx("C15", "ability", 3), 1, "bucket 6 settles with the Pips5 variant")
		restore()
	end
)

test("wiring 2: E01 merge beam, XL02 telegraph + counter, XL11 tag, XL09 Brute share", function()
	setup()
	local restore = v2Stubs({ "E01", "XL02", "XL11", "XL09" })
	Wiring.Record({ Type = "E01", Id = 0, Cell = 3, Seat = 1, CopiedCell = 9 })
	Wiring.Merge("E01", "cf", false, 4, "1:3")
	local merge = find("E01", "merge")
	expect(merge.ctx.from == "die1:9" and merge.ctx.to == "die1:3", "merge beam: copied-from die to the merged die")
	Wiring.Merge("E01", "cf", false, 4, "1:5")
	expectEq(calls[#calls].ctx.from, nil, "no copy source for another die: no beam")
	Wiring.Record({ Type = "XL02", Id = 0, Cell = 3, Seat = 1, TransformedCell = 4, Fp = 2, Fe = 4 })
	expectEq(countIdx("XL02", "ability", 2), 0, "no free die: no telegraph")
	expectEq(find("XL02", "ability").ctx.badgeText, "2/4", "pip counter")
	Wiring.Record({ Type = "XL02", Id = 0, Cell = 3, Seat = 1, TransformedCell = 4, FreeCell = 7, Fp = 0, Fe = 4 })
	expectEq(countIdx("XL02", "ability", 2), 1, "telegraph on the server's free cell")
	expectEq(calls[#calls].ctx.cf.cell, 7, "at FreeCell")
	Wiring.Record({ Type = "XL11", Id = 0, Cell = 3, Seat = 1, Pt = 0.15 })
	local tag = find("XL11", "proc")
	expect(tag.ctx.abilityIndex == 3 and tag.ctx.badgeText == "-15%", "powerup_tag with the discount")
	enemy(1)
	enemy(2, "Brute")
	Wiring.Record(shotRec("XL09", { Nx = { 1, 2 } }))
	Wiring.Step(1)
	local texts = {}
	for _, c in calls do
		if c.id == "XL09" and c.phase == "status" and c.ctx.statusStage == "start" then
			table.insert(texts, c.ctx.badgeText or "-")
		end
	end
	table.sort(texts)
	expectEq(table.concat(texts, ","), "-,7.5%", "Brute status carries the half share")
	restore()
end)

test("batch 13: XL08 heavy / boss impact and summon, XM02 boost_up, XL09 thin strands, L07 boss slow", function()
	setup()
	local restore = v2Stubs({ "XM02", "XL09", "L07" })
	fire("XL08", {}, "Brute")
	fire("XL08", {}, "Boss")
	fire("XL08", {})
	expectEq(count("XL08", "impact_heavy"), 1, "Brute")
	expectEq(count("XL08", "impact_boss"), 1, "Boss")
	expectEq(count("XL08", "impact"), 1, "Grunt")
	Wiring.Board(1, board({}), { arena = "Solo" })
	Wiring.Board(1, board({ [3] = "XL08" }), { arena = "Solo" })
	expectEq(count("XL08", "summon"), 1, "seedling on a fresh die")
	Wiring.Board(1, board({ [3] = "XL08", [4] = "XL08" }), { arena = "Solo" })
	expectEq(count("XL08", "summon"), 2, "and on the next new one only")
	setup()
	fire("XM02", { Ecl = true })
	fire("XM02", { Ecl = true, Eb = 0.25 }, "Boss")
	expectEq(countIdx("XM02", "ability", 4), 1, "boost_up")
	expectEq(countIdx("XM02", "ability", 5), 1, "boost_up_boss")
	setup()
	enemy(1)
	enemy(2, "Brute")
	enemy(3)
	Wiring.Record(shotRec("XL09", { Nx = { 1, 2, 3 }, Nr = { 2 }, Ns = 0.2 }))
	Wiring.Step(0.5)
	expectEq(countIdx("XL09", "proc", 6), 1, "thin web_form strand to the Brute")
	expectEq(countIdx("XL09", "proc", 1), 2, "normal strands")
	Wiring.Step(2)
	expectEq(countIdx("XL09", "proc", 7), 1, "thin ripple")
	expectEq(countIdx("XL09", "proc", 2), 2, "normal ripples")
	setup()
	enemy(1, "Boss")
	enemy(2)
	local slows = { { id = 1, slowFraction = 0.3, statusMs = 4000 }, { id = 2, slowFraction = 0.3, statusMs = 4000 } }
	Wiring.Marker({ Type = "L07", Id = 0, Rf = { t = now, radius = 10, Sl = slows } }, { cf = "c", dieSize = 4 })
	expectEq(countIdx("L07", "proc", 5), 1, "slow_boss on the Boss")
	expectEq(countIdx("L07", "proc", 6), 1, "held slow_boss_loop")
	expectEq(count("L07", "status"), 1, "normal slow start on the Grunt only")
	Wiring.CancelEnemy(enemies[1].part)
	expectEq(cancelled("L07.proc"), 1, "boss loop ends with the enemy")
	restore()
end)

test(
	"batch 13: E07 fill / telegraph cycle, XE13 mint badge, XL10 cycle_fill, XM04 tint + afterglow end, XM05 receiver",
	function()
		setup()
		local restore = v2Stubs({ "E07", "XE13", "XL10", "XM04", "XM05" })
		Wiring.Board(1, board({}), { arena = "Solo" })
		Wiring.Board(1, board({ [3] = "E07" }), { arena = "Solo" })
		expectEq(countIdx("E07", "proc", 2), 1, "fill from the summon")
		Wiring.Step(2)
		enemy(1)
		Wiring.Record({ Type = "E07", Id = 0, Cell = 3, Seat = 1, PullIds = { 1 } })
		expectEq(countIdx("E07", "proc", 2), 2, "the pull restarts the fill")
		Wiring.Step(4.4)
		expectEq(countIdx("E07", "proc", 3), 0, "a replaced cycle never plays its telegraph")
		Wiring.Step(2)
		expectEq(countIdx("E07", "proc", 3), 1, "telegraph 0.4 s before the next pull")
		setup()
		Wiring.Board(1, board({ [3] = "XE13", [4] = "XE13" }), { arena = "Solo" })
		expectEq(countIdx("XE13", "proc", 4), 2, "two Mints: two filled slots on each")
		Wiring.Board(1, board({ [3] = "XE13", [4] = "XE13", [5] = "XE13", [6] = "XE13" }), { arena = "Solo" })
		expectEq(countIdx("XE13", "proc", 5), 4, "capped at three slots")
		Wiring.Board(1, board({ [3] = "XE13" }), { arena = "Solo" })
		expectEq(countIdx("XE13", "proc", 3), 1, "one Mint")
		setup()
		Wiring.Record({ Type = "XL10", Id = 0, Cell = 3, Seat = 1, Pr = { t = now + 0.5, cells = { 4 } } })
		Wiring.Step(0.6)
		expectEq(countIdx("XL10", "proc", 5), 1, "cycle_fill from the trigger")
		Wiring.Record({ Type = "XL10", Id = 0, Cell = 3, Seat = 1, Pq = now + 1.0 })
		Wiring.Step(0.5)
		expectEq(cancelled("XL10.proc"), 1, "fill held until the charge")
		expectEq(countIdx("XL10", "proc", 2), 1, "charge")
		setup()
		Wiring.Record({ Type = "XM04", Id = 0, Cell = 3, Seat = 1, Hq = { Cells = { 4 }, Seat = 1 } })
		expectEq(countIdx("XM04", "proc", 11), 1, "Co-op merge tint")
		Wiring.Step(4)
		expectEq(countIdx("XM04", "proc", 13), 1, "Co-op afterglow end")
		setup()
		Wiring.Record({ Type = "XM04", Id = 0, Cell = 3, Seat = 1, Hq = { Cells = { 4 }, Seat = 2 } })
		expectEq(countIdx("XM04", "proc", 11), 0, "no tint in Duel")
		Wiring.Step(4)
		expectEq(countIdx("XM04", "proc", 12), 1, "Duel afterglow end")
		setup()
		Wiring.Board(1, board({}), { arena = "Duel", own = true })
		Wiring.Record({ Type = "XM05", Id = 0, Cell = 3, Seat = 2, Mr = { Seat = 1, Grunts = 1 } })
		expectEq(countIdx("XM05", "proc", 6), 1, "receiver juice on the raided client")
		Wiring.Record({ Type = "XM05", Id = 0, Cell = 3, Seat = 1, Mr = { Seat = 2, Grunts = 1 } })
		expectEq(countIdx("XM05", "proc", 6), 1, "not on the raider")
		restore()
	end
)
