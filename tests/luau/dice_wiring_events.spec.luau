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
	E02 = profile({ proc = {} }),
	E03 = profile({ proc = {}, status = {}, bossSlowMs = 1500 }),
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
	E12 = profile({
		edges = edges,
		form = {},
		shouldPulse = function(share, boss)
			return share > 0 and not boss
		end,
	}),
	E13 = profile({
		proc = {},
		periodSeconds = function()
			return 10
		end,
		statusPhase = function(period)
			return { period = period }
		end,
	}),
	E14 = profile({ TELEGRAPH_MS = 300, STRIKE_MS = 100, WARN_MS = 500, pre = {}, proc = {}, status = {}, warn = {} }),
	L02 = profile({ merge = {}, free = {} }),
	L07 = profile({
		every = 5,
		pre = {},
		proc = {},
		status = {},
		chunkFraction = function(chunk, maxHp)
			return chunk / maxHp
		end,
	}),
	L08 = profile({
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
	L09 = profile({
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
	L10 = profile({
		accent = {},
		cells = function(pr)
			return pr.cells
		end,
		lockMs = function(pr)
			return pr.lk and (pr.lk[2] - pr.t) * 1000 or nil
		end,
	}),
	L11 = profile({ accent = {}, proc = {}, status = {} }),
	M02 = profile({
		radius = 9,
		reducedRadius = 6,
		pre = {},
		proc = {},
		eclipsePhase = function(radius, window)
			return { radius = radius, window = window }
		end,
	}),
	R02 = profile({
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
	R05 = profile({ LINK_REPLAY_MS = 1000, pre = {}, proc = {}, status = {} }),
	S01 = profile({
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
	S02 = profile({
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
				return { side = side, cell = cell, up = up }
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
	expectEq(Wiring.Handles("L08", "launch"), false, "no world yet")
	expectEq(Wiring.Record(shotRec("E11", { Reap = 1 })), false, "Record is inert without the world")
	setup()
	expectEq(Wiring.Handles("L08", "launch"), true, "profile with the cue")
	expectEq(Wiring.Handles("L08", "nope"), false, "profile without the cue")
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
	"E12 Tether: Tt forms the set at landing, beams replay with ageMs 200, Sh pulses, member leaving fades it",
	function()
		setup()
		enemy(1)
		enemy(2)
		enemy(3)
		Wiring.Record(shotRec("E12", { Tt = { 1, 2, 3 } }))
		expectEq(count("E12", "form"), 0, "nothing before the shot lands")
		Wiring.Step(0.5)
		expectEq(count("E12", "form"), 3, "triangle: 3 threads")
		expectEq(count("E12", "status"), 3, "a mark per member")
		Wiring.Step(1.8)
		expectEq(count("E12", "form"), 6, "threads replayed inside their 2 s life")
		expectEq(find("E12", "form").ctx.ageMs, 0, "first form from zero")
		expectEq(calls[#calls - 1].ctx.ageMs, 200, "replay with ageMs 200")
		Wiring.Record(shotRec("E12", { Id = 1, Cell = nil, Type = "C01", Sh = { 2, 30 }, Ss = 0.3 }))
		Wiring.Step(0.5)
		local pulse = find("E12", "pulse")
		expect(pulse ~= nil and pulse.ctx.share == 0.3, "pulse with the server share")
		Wiring.CancelEnemy(enemies[2].part)
		expectEq(count("E12", "fade"), 3, "fade per thread")
		expectEq(Wiring.counts().sets, 0, "set gone")
		expectEq(cancelled("E12.status"), 3, "marks stopped")
	end
)

test("E12 pulse is skipped for a Boss receiver and a set that never gets another record expires", function()
	setup()
	enemy(1)
	enemy(2, "Boss")
	Wiring.Record(shotRec("C01", { Cell = nil, Sh = { 2, 30 }, Ss = 0.3 }))
	Wiring.Step(1)
	expectEq(count("E12", "pulse"), 0, "bosses are never members")
	enemy(3)
	Wiring.Record(shotRec("E12", { Tt = { 1, 3 } }))
	Wiring.Step(0.5)
	expectEq(Wiring.counts().sets, 1, "live set")
	Wiring.Step(3.5)
	expectEq(Wiring.counts().sets, 0, "idle 3 s expiry")
	expectEq(count("E12", "fade"), 1, "single thread fades")
end)

test(
	"L09 Nexus: Nx builds aura + strands + highlights, Brute strand is thin, Nr ripples, boss shot bounces, member leaving unlinks",
	function()
		setup()
		enemy(1)
		enemy(2, "Brute")
		enemy(3)
		Wiring.Record(shotRec("L09", { Nx = { 1, 2, 3 }, Nr = { 2 }, Ns = 0.2 }))
		Wiring.Step(0.5)
		expectEq(count("L09", "aura"), 1, "aura at the centroid, held")
		expectEq(count("L09", "status"), 3, "highlight per member")
		expectEq(count("L09", "form") + count("L09", "formThin"), 3, "closed ring of strands")
		expectEq(count("L09", "formThin"), 1, "the strand ending at the Brute is thin")
		Wiring.Step(1)
		expectEq(count("L09", "ripple"), 3, "ripple per strand after the formation delay")
		expectNear(find("L09", "ripple").ctx.share, 0.1, 1e-9, "server share, halved at the Brute")
		Wiring.Step(1)
		expect(count("L09", "form") + count("L09", "formThin") >= 6, "strands replayed while the web lives")
		Wiring.CancelEnemy(enemies[1].part)
		expectEq(count("L09", "unlink"), 1, "unlink on the leaver")
		expectEq(Wiring.counts().sets, 0, "web dropped; the server's next Nx re-forms it")
		setup()
		local boss = enemy(9, "Boss")
		Wiring.Shot({ Type = "L09", Id = 9, Distance = 5, Flight = 0.2 }, {
			enemy = { part = boss.part, kind = "Boss" },
			flight = 0.2,
			dieSize = 4,
		})
		Wiring.Step(0.3)
		expectEq(count("L09", "bounce"), 1, "sparks only on a Boss")
	end
)

test(
	"R05 Beacon: board links follow occupied orthogonal neighbours: proc once, status each second, drop when empty",
	function()
		setup()
		Wiring.Board(1, board({ [7] = "R05", [8] = "C01" }), { arena = "Solo" })
		expectEq(count("R05", "pre"), 1, "aura start hold")
		expectEq(count("R05", "proc"), 1, "one link to the neighbour")
		Wiring.Step(1.05)
		expectEq(count("R05", "status"), 1, "sustain beam replayed")
		Wiring.Step(1.05)
		expectEq(count("R05", "status"), 2, "again after another second")
		Wiring.Board(1, board({ [7] = "R05", [8] = "C01", [12] = "C01" }), { arena = "Solo" })
		expectEq(count("R05", "proc"), 2, "new neighbour links once")
		Wiring.Board(1, board({ [7] = "R05" }), { arena = "Solo" })
		expectEq(Wiring.counts().sets, 0, "no neighbour: set ends")
		expectEq(cancelled("R05.pre"), 1, "aura hold cancelled")
		Wiring.Board(1, board({ [5] = "R05", [6] = "C01" }), { arena = "Solo" })
		expectEq(count("R05", "proc"), 2, "cell 5 is the end of a row: 6 is not its neighbour")
	end
)

test(
	"board holds: accents, status, rings, timer follow the dice; sold die, nil board and Clear cancel them; refresh before the clamp",
	function()
		setup()
		Wiring.Board(1, board({ [1] = "L08", [2] = "L10", [3] = "L11", [4] = "M02", [5] = "E13" }), { arena = "Solo" })
		expectEq(count("L08", "accent"), 1, "L08 accent")
		expectEq(count("L10", "accent"), 1, "L10 accent")
		expectEq(count("L11", "accent"), 1, "L11 accent")
		expectEq(count("L11", "status"), 1, "L11 interest buff held while owned")
		expectEq(count("M02", "pre"), 1, "M02 rings")
		expectEq(calls[#calls].run.period, 10, "E13 timer ring from the default server period")
		expectEq(find("L11", "accent").ctx.cf.up, 4 + 4.3, "accent 4.3 above the die top")
		Wiring.Board(1, board({ [1] = "L08", [2] = "L10" }), { arena = "Solo" })
		expectEq(cancelled("L11.accent"), 1, "sold L11 loses its accent")
		expectEq(cancelled("L11.status"), 1, "and its buff")
		expectEq(cancelled("M02.pre"), 1, "M02 rings end")
		Wiring.Step(31)
		expectEq(count("L08", "accent"), 2, "re-run before the 35 s hold clamp")
		Wiring.Board(1, nil, { arena = "Solo" })
		expectEq(Wiring.counts().holds, 0, "nil board clears the side")
		Wiring.Board(1, board({ [1] = "L08" }), { arena = "Solo" })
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
		entries[cell] = "L10"
	end
	Wiring.Board(1, board(entries), { arena = "Solo" })
	expectEq(count("L10", "accent"), 14, "14 dice at most carry holds")
	expectEq(find("L10", "accent").ctx.reducedMotion, true, "reduced motion passed to the profile")
end)

test("L08 growth: Gw drives the vine status, wave clear pops the server per-wave gain, MAX when capped", function()
	setup()
	enemy(1)
	Wiring.Board(1, board({ [3] = "L08" }), { arena = "Solo", wave = 4, own = true })
	Wiring.Record(shotRec("L08", { Gw = 1.5, Gp = 0.25 }))
	Wiring.Step(0.5)
	local vines = calls[#calls]
	expectNear(vines.run.density, 0.25, 1e-9, "density from the server multiplier")
	Wiring.Board(1, board({ [3] = "L08" }), { arena = "Solo", wave = 5, own = true })
	local pop = find("L08", "proc")
	expectEq(pop.ctx.perWave, 0.25, "server per-wave gain")
	expectEq(pop.ctx.capped, false, "not capped")
	for wave = 6, 10 do
		Wiring.Board(1, board({ [3] = "L08" }), { arena = "Solo", wave = wave, own = true })
	end
	local last
	for _, c in calls do
		if c.id == "L08" and c.phase == "proc" then
			last = c
		end
	end
	expectEq(last.ctx.capped, true, "capped at 1 + max")
end)

test("L07 Sunder: status readout per hit, pre 300 ms before the 5th hit lands, proc with the chunk fraction", function()
	setup()
	enemy(1)
	Wiring.Record(shotRec("L07", { Sk = 2, Se = 5, Flight = 0.5 }))
	Wiring.Step(0.6)
	expectEq(find("L07", "status").ctx.sk, 2, "counter readout")
	expectEq(count("L07", "proc"), 0, "no proc before the 5th")
	table.clear(calls)
	Wiring.Record(shotRec("L07", { Sk = 5, Se = 5, Chunk = 50, Flight = 0.5 }))
	Wiring.Step(0.15)
	expectEq(count("L07", "pre"), 0, "pre not yet")
	Wiring.Step(0.1)
	expectEq(count("L07", "pre"), 1, "pre 300 ms before the landing")
	Wiring.Step(0.3)
	expectNear(find("L07", "proc").ctx.chunkFrac, 0.05, 1e-9, "server chunk")
	expectEq(cancelled("L07.pre"), 1, "gather ends at the crack")
end)

test(
	"E02 / E03 / L02 markers are handled (old Projectiles.Marker must not run); free die follows a forge merge",
	function()
		setup()
		enemy(1)
		enemy(2, "Boss")
		Wiring.Board(1, board({ [4] = "L10" }), { arena = "Solo" }) -- the die exists before the forge event
		expectEq(Wiring.Record({ Type = "E02", Id = 0, Cell = 3, Seat = 1, CopiedCell = 9 }), true, "E02 handled")
		local copy = find("E02", "proc")
		expect(copy.ctx.from == "die1:9" and copy.ctx.to == "die1:3", "beam from the copied die to this one")
		expectEq(Wiring.Record({ Type = "E03", Id = 0, Cell = 3, Seat = 1, PullIds = { 1, 2 } }), true, "E03 handled")
		expectEq(count("E03", "proc"), 2, "one vortex per pulled enemy")
		expectEq(count("E03", "status"), 1, "boss slow badge only on the boss")
		expectEq(find("E03", "status").ctx.statusMs, 1500, "server boss slow window")
		expectEq(Wiring.Record({ Type = "L02", Id = 0, Cell = 3, Seat = 1, TransformedCell = 4 }), true, "L02 handled")
		expectEq(count("L02", "merge"), 1, "anvil on the forged die")
		Wiring.Board(1, board({ [4] = "L10", [8] = "L10" }), { arena = "Solo" })
		expectEq(count("L02", "free"), 1, "the new pip-1 die right after the forge event")
		Wiring.Step(2)
		Wiring.Board(1, board({ [4] = "L10", [8] = "L10", [9] = "L10" }), { arena = "Solo" })
		expectEq(count("L02", "free"), 1, "a later roll is not a free die")
		expectEq(Wiring.Record({ Type = "C01", Id = 0, Cell = 3, Det = {} }), false, "other markers fall through")
	end
)

test(
	"E14 Surge: telegraph, strike after 300 ms, buff after 400 ms, warn 500 ms before SuAt, buff ends at SuAt",
	function()
		setup()
		Wiring.Record({ Type = "E14", Id = 0, Cell = 3, Seat = 1, Su = 8, SuAt = 107, Sp = 0.5 })
		expectEq(count("E14", "pre"), 1, "telegraph on the target die")
		expectEq(find("E14", "pre").ctx.enemy, "die1:8", "target board die part")
		Wiring.Step(0.35)
		expectEq(cancelled("E14.pre"), 1, "telegraph ends at the strike")
		expectEq(count("E14", "proc"), 1, "strike")
		Wiring.Step(0.1)
		expectEq(count("E14", "status"), 1, "buff ring")
		expectEq(find("E14", "status").ctx.speed, 0.5, "server speed passes through")
		Wiring.Step(6.1)
		expectEq(count("E14", "warn"), 1, "warn")
		Wiring.Step(1)
		expectEq(cancelled("E14.status"), 1, "buff stops at SuAt")
	end
)

test("E13 Mint: payout marker pops and restarts the timer ring for the server period", function()
	setup()
	Wiring.Board(1, board({ [3] = "E13" }), { arena = "Solo" })
	Wiring.Record({ Type = "E13", Id = 0, Cell = 3, Seat = 1, Mp = 10, MintAt = 109 })
	expectEq(find("E13", "proc").ctx.mp, 10, "server MP")
	expectEq(calls[#calls].run.period, 9, "period from MintAt")
	expectEq(cancelled("run"), 1, "old ring replaced")
end)

test("L10 Prism and L11 Vault markers: charge, fan + proc per cell, lock status until its end, payout pop", function()
	setup()
	Wiring.Record({ Type = "L10", Id = 0, Cell = 3, Seat = 1, Pq = 100.55 })
	Wiring.Step(0.01)
	expectEq(count("L10", "charge"), 1, "charge now")
	Wiring.Record({
		Type = "L10",
		Id = 0,
		Cell = 3,
		Seat = 1,
		Pr = { t = 100.55, cells = { 2, 4 }, lk = { 4, 102.55 } },
	})
	Wiring.Step(0.5)
	expectEq(count("L10", "fan"), 2, "fan per cell")
	Wiring.Step(0.2)
	expectEq(count("L10", "proc"), 2, "proc per cell")
	expectNear(find("L10", "status").ctx.lockMs, 2000, 1e-6, "server lock length")
	Wiring.Step(2.1)
	expectEq(cancelled("L10.status"), 1, "lock cue stops at lk.until")
	expectEq(Wiring.Record({ Type = "L11", Id = 0, Cell = 3, Seat = 1, Va = 12 }), true, "vault handled")
	expectEq(find("L11", "proc").ctx.paid, 12, "server payout")
end)

test(
	"M02 Eclipse cycle: Ec0 marker runs the server-timed proc with ageMs catch-up; reduced motion shrinks the radius",
	function()
		setup()
		now = 100.5
		Wiring.Record({ Type = "M02", Id = 0, Cell = 3, Seat = 1, Ec0 = 100, EcOn = 100.4, EcOff = 105.4 })
		local run = calls[#calls]
		expectEq(run.run.radius, 9, "radius")
		expectNear(run.run.window, 5, 1e-9, "window from EcOn..EcOff")
		expectNear(run.ctx.ageMs, 500, 1e-6, "late marker catches up")
		setup()
		reduced = true
		Wiring.Record({ Type = "M02", Id = 0, Cell = 3, Seat = 1, Ec0 = 100, EcOn = 100.4, EcOff = 105.4 })
		expectEq(calls[#calls].run.radius, 6, "reduced radius")
		Wiring.Clear()
		expectEq(cancelled("run"), 1, "Clear cancels the held cycle")
	end
)

test(
	"S01 Wyrmfire: pre 300 ms before, proc + lane burn per segment at Wf.T, burn end at T + Dur; Low halves segments",
	function()
		setup()
		local wf = { T = 101, Dur = 4, Pct = 0.05, Every = 12 }
		Wiring.Record({ Type = "S01", Id = 0, Cell = 3, Seat = 1, Wf = wf })
		Wiring.Step(0.6)
		expectEq(count("S01", "pre"), 0, "pre waits")
		Wiring.Step(0.2)
		expectEq(count("S01", "pre"), 1, "pre at T - 300 ms")
		now = 101
		Wiring.Step(0.3)
		expectEq(find("S01", "proc").ctx.pct, 0.05, "server pct")
		expectEq(#cancels, 0, "burn still running")
		now = 105
		Wiring.Step(4.5)
		expectEq(cancelled("run"), 3, "burn stopped on 3 segments at T + Dur")
		expectEq(count("S01", "burnEnd"), 3, "burn end per segment")
		setup()
		low = true
		Wiring.Record({ Type = "S01", Id = 0, Cell = 3, Seat = 1, Wf = wf })
		now = 101
		Wiring.Step(1.1)
		expectEq(#cancels, 0, "burn running")
		Wiring.Clear()
		expectEq(cancelled("run"), 2, "Low: two segments, and Clear stops them")
	end
)

test(
	"S02 Doomsday: telegraph at Dm - 1 s, quarter status steps, strike proc with the server pct and a drain per victim",
	function()
		setup()
		Wiring.Board(1, board({ [3] = "S02" }), { arena = "Solo" })
		Wiring.Record({ Type = "S02", Id = 0, Cell = 3, Seat = 1, Dm = 130, Dp = 0.1 })
		Wiring.Step(0.1)
		expectEq(calls[#calls].run.q, 0, "countdown starts empty")
		now = 105
		Wiring.Step(0.1)
		expectEq(calls[#calls].run.q, 0, "still the first quarter")
		now = 110
		Wiring.Step(0.1)
		expectEq(calls[#calls].run.q, 1, "second quarter")
		expectEq(count("S02", "telegraph"), 0, "telegraph not yet")
		now = 129.5
		Wiring.Step(40)
		expectEq(count("S02", "telegraph"), 1, "telegraph one second before the strike")
		Wiring.Record({ Type = "S02", Id = 0, Cell = 3, Seat = 1, Dm = 160, Ds = 2, Dp = 0.1 })
		expectEq(find("S02", "proc").ctx.pct, 0.1, "server chunk fraction")
		expectEq(count("S02", "drain"), 2, "drain flash per victim")
	end
)

test("R02 chain and C02 flat proc use the new server fields", function()
	setup()
	local front = enemy(1)
	enemy(2)
	enemy(3)
	Wiring.Shot(
		{ Type = "R02", Id = 1, Distance = 5, Flight = 0.1, ChainDistances = { 4, 3 }, ChainIds = { 2, 3 } },
		{ enemy = { part = front.part, kind = "Grunt" }, flight = 0.1, dieSize = 4, impactCf = "I" }
	)
	Wiring.Step(0.12)
	expectEq(count("R02", "proc"), 0, "chain waits for its step delay")
	Wiring.Step(0.1)
	Wiring.Step(0.1)
	expectEq(count("R02", "proc"), 2, "one beam per chained enemy")
	local proc = find("R02", "proc")
	expect(proc.ctx.from == front.part and proc.ctx.to == enemies[2].part, "front enemy to the first chained one")
	expectEq(count("R02", "impact"), 3, "front hit plus one smaller hit per chained enemy")
	setup()
	Wiring.Shot(
		{ Type = "C02", Id = 1, Distance = 5, Flight = 0.1, Boosted = true, ProcFlat = 12 },
		{ enemy = { part = enemy(1).part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
	)
	Wiring.Step(0.2)
	expectEq(find("C02", "proc").ctx.procFlat, 12, "server flat amount")
end)

test("L01 rift: per-enemy slow marks use the server Sl list and statusMs, a rewound enemy loses its mark", function()
	setup()
	profiles.L01 = profile({
		status = {},
		rewind = {},
		riftPhase = function(radius)
			return { rift = radius }
		end,
	})
	enemy(1)
	enemy(2)
	local rec = {
		Type = "L01",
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
	local first = find("L01", "status")
	expectEq(first.ctx.slow, 0.6, "server slow fraction")
	expectNear(first.ctx.statusMs, 3500, 1e-6, "remaining time of the server window (0.5 s old event)")
	expectEq(count("L01", "rewind"), 1, "rewind on the rewound enemy")
	expectEq(cancelled("L01.status"), 1, "its slow mark ended with the rewind")
	Wiring.CancelEnemy(enemies[1].part)
	expectEq(cancelled("L01.status"), 2, "an enemy that leaves loses its mark")
	profiles.L01 = nil
end)

test("S01 pierce plays per server victim id once the field exists (inert without it)", function()
	setup()
	enemy(1)
	enemy(2)
	enemy(3)
	local rec = { Type = "S01", Id = 1, Distance = 5, Flight = 0.1, PierceIds = { 2, 3 } }
	local g = { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4 }
	Wiring.Shot(rec, g)
	Wiring.Step(0.2)
	Wiring.Step(0.5)
	expectEq(count("S01", "pierce"), 2, "one burst per victim behind")
	setup()
	enemy(1)
	rec.PierceIds = nil
	Wiring.Shot(rec, { enemy = { part = enemies[1].part, kind = "Grunt" }, flight = 0.1, dieSize = 4 })
	Wiring.Step(0.5)
	expectEq(count("S01", "pierce"), 0, "no field, no burst")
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
