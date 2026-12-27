-- EmitterLayers + FxCore emitter rules: pool reuse, release reset, hard caps, tiers, budget, cleanup.
-- FxLib needs Instances, so a fake host is built from the same FxCore pool/scheduler/reset the game uses.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local EmitterLayers = require(Effects.EmitterLayers)
local NewDiceStyles = require(Effects.NewDiceStyles)

local DEFAULTS = { Lifetime = 1, Size = 1 }
local AT = {} -- stands in for a CFrame (the fake host ignores it)

-- Records every emitter the fake host hands out, in order.
local function fakeHost(poolMax, phone)
	local host = { created = 0, loop = nil, refs = {} }
	local pool = FxCore.newPool(function()
		host.created += 1
		local e = { Enabled = false, Rate = 0, Parent = {}, cleared = 0, emitted = 0 }
		function e:Clear()
			self.cleared += 1
		end
		function e:Emit(n)
			self.emitted += n
		end
		return e
	end, function(e)
		FxCore.resetEmitter(e, DEFAULTS)
	end, poolMax)
	host.pool = pool
	host.sched = FxCore.newScheduler(function(step)
		host.loop = step
		return function()
			host.loop = nil
		end
	end, FxCore.GLOBAL_CAP)
	function host.Emitter(_, props)
		local e = pool.borrow()
		if e == nil then
			return nil
		end
		for k, v in props do
			e[k] = v
		end
		e.Parent = {}
		table.insert(host.refs, e)
		return e
	end
	function host.SetEmitter(e, name, v)
		e[name] = v
	end
	function host.Emit(e, n)
		e:Emit(n)
	end
	function host.ReleaseEmitter(e)
		pool.release(e)
	end
	function host.Tier(reduced)
		return FxCore.tier(reduced, phone == true)
	end
	function host.Limiter(max)
		return FxCore.newLimiter(max)
	end
	function host.Run(update, onEnd, limiter)
		return host.sched.run(update, onEnd, limiter)
	end
	function host.advance(seconds, dt)
		for _ = 1, math.ceil(seconds / dt) do
			if host.loop then
				host.loop(dt)
			end
		end
	end
	EmitterLayers.setHost(host)
	return host
end

local function layer(extra)
	local l = { texture = "sparkles", lifetime = 0.5, burst = 8 }
	for k, v in extra or {} do
		l[k] = v
	end
	return l
end

test("pool reuse: a released emitter is handed out again, none created per play", function()
	local host = fakeHost(24)
	local spec = { layer(), layer({ burst = 4 }) }
	EmitterLayers.Play(spec, AT, false, 1)
	expectEq(host.created, 2, "two emitters created")
	host.advance(2, 0.1)
	expectEq(host.pool.live(), 0, "all released after the effect")
	for _ = 1, 10 do
		EmitterLayers.Play(spec, AT, false, 1)
		host.advance(2, 0.1)
	end
	expectEq(host.created, 2, "ten more plays create nothing")
	expectEq(host.pool.total(), 2, "pool did not grow")
	expectEq(EmitterLayers.Budget().live(), 0, "budget returned")
end)

test("two full boards share one idle driver and leave every other slot for action", function()
	local host = fakeHost(FxCore.EMITTER_POOL_MAX)
	local held = { layer({ burst = 1, rate = 1, window = { 0, 35 }, hold = true }) }
	local idles = {}
	for i = 1, 30 do
		idles[i] = EmitterLayers.Play(held, AT, false, 1, nil, "Ambient")
	end
	expectEq(host.sched.live(), 1, "one shared idle driver")
	expectEq(host.pool.live(), 30, "each slot keeps its own emitter")
	for _ = 1, FxCore.EMITTER_PLAYS - 1 do
		expect(EmitterLayers.Play({ layer({ burst = 1 }) }, AT, false, 1, nil, "Action") ~= nil, "action admitted")
	end
	expectEq(host.sched.live(), FxCore.EMITTER_PLAYS, "no cap raised")
	expect(EmitterLayers.Play({ layer() }, AT, false) == nil, "legacy admission still capped")
	idles[15].cancel()
	idles[15].cancel()
	expectEq(host.pool.live(), 29 + FxCore.EMITTER_PLAYS - 1, "only one slot returned")
	local renewed = EmitterLayers.Play(held, AT, false, 1, nil, "Ambient")
	expect(renewed ~= nil, "renewing a slot uses the live driver")
	local boss = EmitterLayers.Play({ layer() }, AT, false, 1, nil, "Boss")
	expect(boss ~= nil, "boss retains priority at capacity")
	host.advance(0.1, 0.1)
	expect(not idles[14].isDone() and not idles[16].isDone(), "neighbors unaffected")
	host.sched.clear()
	expect(renewed.isDone() and idles[1].isDone() and idles[30].isDone(), "clear drains both boards")
	expectEq(host.pool.live(), 0, "all emitters returned")
	expectEq(EmitterLayers.Budget().live(), 0, "all claims released")
end)

test("idle clocks, last cancellation, host replacement and denied drivers clean up independently", function()
	local host = fakeHost(8)
	local function start()
		return EmitterLayers.Play({ layer({ burst = 1, lifetime = 0.3 }) }, AT, false, 1, nil, "Ambient")
	end
	local first = start()
	host.advance(0.25, 0.05)
	local second = start()
	host.advance(0.15, 0.05)
	expect(first.isDone() and not second.isDone(), "later start has a separate clock")
	second.cancel()
	expectEq(host.sched.live(), 0, "last cancel returns the driver immediately")
	local old = start()
	local nextHost = fakeHost(8)
	expect(old.isDone(), "old lease ends at host replacement")
	expectEq(host.pool.live(), 0, "old host has no leases")
	local fresh = start()
	old.cancel()
	host.sched.clear()
	expect(not fresh.isDone(), "old cancellation cannot reach the new driver")
	nextHost.advance(0.5, 0.05)
	expectEq(nextHost.sched.live(), 0, "driver expires with last lease")
	nextHost.Run = function()
		return nil
	end
	expect(start() == nil, "refusal rolled back")
	expectEq(nextHost.pool.live(), 0, "no pool leak")
	expectEq(EmitterLayers.Budget().live(), 0, "no claim leak")
end)

test("identical dice keep separate repeat timers and replacements start fresh", function()
	local Dice = require(Effects.Dice)
	local Quality = require(Effects.Dice.Quality)
	local host = fakeHost(FxCore.EMITTER_POOL_MAX)
	host.CFrameLocal = function()
		return AT
	end
	Dice.Layers.setHost(host)
	Quality.override = "Full"
	Dice.Forget(nil)
	local function launch(side, cell)
		local _, cancel =
			Dice.Play("E04", "launch", { cf = AT, seat = side, cell = cell, meshWaited = true, reducedMotion = false })
		return cancel
	end
	local perLaunch = 0
	for _, layerDef in Dice.Get("E04").beats.fire.layers do
		if layerDef.kind == "emitter" then
			perLaunch += 1
		end
	end
	expect(perLaunch > 0, "Rangoko launch has emitters")
	for cell = 1, 15 do
		expect(launch(1, cell) ~= nil, "same profile, unique cell")
	end
	expectEq(host.pool.live(), 15 * perLaunch, "each cell got a full set of launch emitters")
	expect(launch(1, 15) == nil, "repeat on same die suppressed")
	expect(launch(2, 15) ~= nil, "opposite seat independent")
	Dice.Forget("1:15")
	expect(launch(1, 15) ~= nil, "new die does not inherit the old cooldown")
	host.sched.clear()
	Dice.Forget(nil)
	Quality.override = nil
	expectEq(EmitterLayers.Budget().live(), 0, "cleanup")
end)

test("short emitter leases end independently and late bursts keep their full tail", function()
	local host = fakeHost(2)
	local group = EmitterLayers.Play(
		{ layer({ burst = 3, lifetime = { 0.05, 0.10 }, at = 0.05 }), layer({ burst = 7, lifetime = 1 }) },
		AT,
		false
	)
	host.advance(0.25, 0.25)
	expectEq(host.pool.live(), 2, "late first frame cannot erase a burst")
	host.advance(0.11, 0.11)
	expectEq(host.pool.live(), 1, "short layer returned independently")
	expectEq(EmitterLayers.Budget().live(), 7, "only long particles reserved")
	local nextFx = EmitterLayers.Play({ layer({ burst = 5 }) }, AT, false)
	group.cancel()
	group.cancel()
	expectEq(host.pool.live(), 1, "old cancel cannot clear a reborrowed emitter")
	expectEq(EmitterLayers.Budget().live(), 5, "no duplicate refund")
	nextFx.cancel()
	expectEq(EmitterLayers.Budget().live(), 0, "budget clear")
end)

test("a delayed window close keeps particles until the last actual tail expires", function()
	local host = fakeHost(1)
	local fx = EmitterLayers.Play({ layer({ burst = 0, rate = 8, window = { 0, 0.25 }, lifetime = 0.1 }) }, AT, false)
	host.advance(0.1, 0.1)
	host.advance(0.35, 0.35)
	expect(not host.refs[1].Enabled and not fx.isDone(), "closed but draining")
	host.advance(0.11, 0.11)
	expect(fx.isDone(), "tail finished")
end)

test("pressure protects idle cores and action cues, restores held detail without a second burst", function()
	local host = fakeHost(3)
	local function hold(rank)
		return layer({ burst = 1, rate = 3, window = { 0, 3 }, hold = true, priorityRank = rank })
	end
	local idle = EmitterLayers.Play({ hold(9), hold(1), hold(7) }, AT, false, 1, nil, "Ambient")
	host.advance(0.05, 0.05)
	local primary = host.refs[1]
	local shot = EmitterLayers.Play({ layer({ burst = 2 }) }, AT, false, 1, nil, "Action")
	local boss = EmitterLayers.Play({ layer({ burst = 3 }) }, AT, false, 1, nil, "Boss")
	expect(shot ~= nil and boss ~= nil, "key cues admitted")
	expectEq(host.pool.live(), 3, "pool cap unchanged")
	expect(primary.Enabled and primary.cleared == 0, "idle core held")
	host.advance(0.05, 0.05)
	local emitted = 0
	for i = 1, 3 do
		emitted += host.refs[i].emitted
	end
	boss.cancel()
	shot.cancel()
	host.advance(0.5, 0.05)
	expectEq(host.pool.live(), 3, "ambient restored")
	for i = 1, 3 do
		emitted -= host.refs[i].emitted
	end
	expectEq(emitted, 0, "restored idles never re-fire bursts")
	idle.cancel()
	expectEq(host.pool.live(), 0, "all returned")
	expectEq(EmitterLayers.Budget().live(), 0, "budget returned")
end)

test("boss cues can reclaim action slots when the simultaneous play limit binds", function()
	local host = fakeHost(FxCore.EMITTER_POOL_MAX)
	for _ = 1, FxCore.EMITTER_PLAYS do
		EmitterLayers.Play({ layer({ burst = 1 }) }, AT, false, 1, nil, "Remote")
	end
	local boss = EmitterLayers.Play({ layer({ burst = 10 }) }, AT, false, 1, nil, "Boss")
	expect(boss ~= nil, "boss admitted")
	expectEq(host.pool.live(), FxCore.EMITTER_PLAYS, "one play displaced")
	host.sched.clear()
	expectEq(EmitterLayers.Budget().live(), 0, "budget returned on clear")
end)

test("release reset: Enabled false, Rate 0, cleared, detached, defaults restored", function()
	local e = { Enabled = true, Rate = 80, Parent = {}, Lifetime = 9, Size = 7, cleared = 0 }
	function e:Clear()
		self.cleared += 1
	end
	FxCore.resetEmitter(e, DEFAULTS)
	expect(e.Enabled == false and e.Rate == 0, "stopped")
	expectEq(e.cleared, 1, "Clear called")
	expect(e.Parent == nil, "detached")
	expect(e.Lifetime == 1 and e.Size == 1, "defaults restored")
end)

test("burst fires once at `at`, window toggles Enabled, effect ends and releases", function()
	local host = fakeHost(24)
	local h = EmitterLayers.Play({ layer({ burst = 6, at = 0.2, rate = 20, window = { 0.1, 0.3 } }) }, AT, false, 1)
	expect(h ~= nil, "playing")
	local e = host.refs[1]
	host.advance(0.05, 0.05)
	expectEq(e.emitted, 0, "no burst before at")
	expect(e.Enabled == false, "window not open")
	host.advance(0.1, 0.05) -- t = 0.15
	expect(e.Enabled == true, "window open")
	host.advance(0.1, 0.05) -- t = 0.25
	expectEq(e.emitted, 6, "burst once")
	host.advance(0.1, 0.05) -- t = 0.35
	expect(e.Enabled == false, "window closed")
	host.advance(1, 0.05)
	expectEq(e.emitted, 6, "still once")
	expect(h.isDone(), "finished")
	expectEq(host.pool.live(), 0, "released")
	expectEq(e.Rate, 0, "reset Rate")
	expectEq(e.cleared, 1, "cleared on release")
end)

test("cancel mid-play releases immediately and ends the loop", function()
	local host = fakeHost(24)
	local h = EmitterLayers.Play({ layer({ rate = 30, window = { 0, 1 }, burst = 0 }) }, AT, false, 1)
	host.advance(0.2, 0.05)
	expectEq(host.pool.live(), 1, "borrowed")
	h.cancel()
	expectEq(host.pool.live(), 0, "released on cancel")
	expectEq(EmitterLayers.Budget().live(), 0, "budget returned")
	host.advance(0.1, 0.05)
	expect(not host.sched.isConnected(), "loop disconnected")
end)

test("teardown (Fx.Clear) releases every playing effect", function()
	local host = fakeHost(24)
	for _ = 1, 3 do
		EmitterLayers.Play({ layer(), layer() }, AT, false, 1)
	end
	expectEq(host.pool.live(), 6, "six borrowed")
	host.sched.clear()
	expectEq(host.pool.live(), 0, "all released")
	expectEq(EmitterLayers.Budget().live(), 0, "budget returned")
end)

test("hard caps: pool max, per-effect and global live budget, simultaneous plays", function()
	local host = fakeHost(3)
	EmitterLayers.Play({ layer(), layer(), layer(), layer() }, AT, false, 1)
	expectEq(host.pool.live(), 3, "pool capped at 3")
	expectEq(EmitterLayers.Budget().live(), 24, "unused claim returned")
	host.sched.clear()

	host = fakeHost(24)
	EmitterLayers.Play(
		{ layer({ burst = 40 }), layer({ burst = 40 }), layer({ burst = 40 }), layer({ burst = 40 }) },
		AT,
		false,
		1
	)
	expectEq(host.pool.live(), 3, "4th 40-burst passes the 150 per-effect cap and is dropped")
	host.sched.clear()

	host = fakeHost(FxCore.EMITTER_POOL_MAX)
	local full = FxCore.EMITTER_LIVE_BUDGET // 120 -- 3 x 40 = 120 each: `full` effects fit under the global budget, the rest do not
	for _ = 1, full + 2 do
		EmitterLayers.Play({ layer({ burst = 40 }), layer({ burst = 40 }), layer({ burst = 40 }) }, AT, false, 1)
	end
	expect(EmitterLayers.Budget().live() <= FxCore.EMITTER_LIVE_BUDGET, "budget never exceeded")
	expect(host.pool.live() >= full * 3 and host.pool.live() < (full + 1) * 3, "later effects dropped layers")
	host.sched.clear()

	host = fakeHost(FxCore.EMITTER_POOL_MAX)
	local started = 0
	for _ = 1, FxCore.EMITTER_PLAYS + 4 do
		if EmitterLayers.Play({ layer({ burst = 1 }) }, AT, false, 1) then
			started += 1
		end
	end
	expectEq(started, FxCore.EMITTER_PLAYS, "plays capped")
	expectEq(host.pool.live(), FxCore.EMITTER_PLAYS, "refused plays hold nothing")
	host.sched.clear()
end)

test("Low tier halves (rounding up) and skips low=skip", function()
	local host = fakeHost(24, true)
	EmitterLayers.Play({ layer({ burst = 9 }), layer({ burst = 5, low = "skip" }), layer({ burst = 1 }) }, AT, false, 1)
	host.advance(0.1, 0.05)
	expectEq(#host.refs, 2, "skip layer not even borrowed")
	expectEq(host.refs[1].emitted, 5, "9 -> 5")
	expectEq(host.refs[2].emitted, 1, "1 -> 1")
	host.sched.clear()
	expectEq(FxCore.scaleCount("High", false, { spark = true }, 8), 8, "High unchanged")
end)

test("reduced motion drops sparks and keeps flash opacity <= 0.6", function()
	local host = fakeHost(24)
	EmitterLayers.Play({
		layer({ burst = 8, spark = true }),
		layer({ burst = 2, flash = true, transparency = { { 0, 0 }, { 1, 1 } } }),
	}, AT, true, 1)
	expectEq(#host.refs, 1, "spark layer dropped")
	expectEq(host.refs[1].Transparency[1][2], 0.4, "flash transparency floor 0.4")
	expectEq(host.refs[1].Transparency[2][2], 1, "later keys unchanged")
	host.sched.clear()
end)

test("size and speed scale with k; validation rejects bad layers", function()
	local host = fakeHost(24)
	EmitterLayers.Play({ layer({ size = { { 0, 1 }, { 1, 3 } }, speed = 10 }) }, AT, false, 2)
	expectEq(host.refs[1].Size[2][2], 6, "size x k")
	expectEq(host.refs[1].Speed, 20, "speed x k")
	host.sched.clear()
	EmitterLayers.Play({ layer({ speed = { 4, 10 } }) }, AT, false, 2)
	expectEq(host.refs[2].Speed[1], 8, "speed range min x k")
	expectEq(host.refs[2].Speed[2], 20, "speed range max x k")
	host.sched.clear()
	expect(FxCore.validateLayer({ texture = "sparkles", rate = 101, window = { 0, 1 } }) ~= nil, "rate > 100 rejected")
	expect(FxCore.validateLayer({ texture = "nope" }) ~= nil, "unknown texture rejected")
	expect(FxCore.validateLayer({ texture = "glow", lifetime = 3 }) ~= nil, "lifetime > 2 rejected")
	expect(FxCore.validateLayer({ texture = "glow", rate = 10 }) ~= nil, "rate without window rejected")
	expect(FxCore.validateLayer({ texture = "glow", tween = { Color = { { 0, 1 } } } }) ~= nil, "tween whitelist")
	expect(FxCore.validateLayer({ texture = "glow", burst = 10, lifetime = 1 }) == nil, "valid layer")
	local seven = {}
	for i = 1, 7 do
		seven[i] = layer({ burst = 1 })
	end
	expect(FxCore.validateSpec(seven) ~= nil, "7 layers rejected")
end)

test("rate tween is sampled on the shared loop and halved on Low", function()
	local host = fakeHost(24, true)
	EmitterLayers.Play(
		{ layer({ burst = 0, rate = 40, window = { 0, 1 }, tween = { Rate = { { 0, 40 }, { 1, 0 } } } }) },
		AT,
		false,
		1
	)
	host.advance(0.5, 0.05)
	local e = host.refs[1]
	expect(e.Rate > 0 and e.Rate < 20, "rate fell and halved on Low")
	host.sched.clear()
end)

test("NewDiceStyles: merge adds exactly the registered ids and leaves other entries untouched", function()
	local styles, profiles = { A = 1 }, { A = 1 }
	NewDiceStyles.merge(styles, profiles, function()
		return {}
	end, function() end)
	expectEq(styles.A, 1, "existing style kept")
	expectEq(profiles.A, 1, "existing profile kept")
	for id, profile in NewDiceStyles.profiles do
		expect(profiles[id] == profile, id .. " profile merged")
	end
	for id in NewDiceStyles.Registry do
		expect(styles[id] ~= nil, id .. " style merged")
	end
end)

-- Persistent idle (docs/DICE_IDLE_PERSISTENT.md): decal-type layers are ONE steady particle, re-emitted only to dodge the lifetime cap.
local Layers = require(Effects.Dice.Layers)

test("steady layer: exactly one particle per period for 100 s, rotation phase kept, nothing left behind", function()
	local host = fakeHost(24)
	local ring = Layers.steadyOf({
		kind = "emitter",
		texture = "sparkles",
		role = "RING",
		rate = 0.6,
		lifetime = 2,
		rotSpeed = { 20, 20 },
		size = { { 0, 6 }, { 1, 6 } },
		transparency = { { 0, 1 }, { 0.3, 0.12 }, { 0.7, 0.12 }, { 1, 1 } },
	})
	local handle = EmitterLayers.Play({ ring }, AT, false, 1, nil, "Ambient")
	expect(handle ~= nil, "plays")
	host.advance(100, 0.1)
	local e = host.refs[1]
	expect(e.emitted >= 5 and e.emitted <= 6, "one particle per 20 s (+ the first), got " .. tostring(e.emitted))
	expectEq(#host.refs, 1, "one emitter for the whole time")
	expect(host.pool.live() == 1, "still held after 100 s (no restart, no end)")
	local phase = e.Rotation[1]
	expect(phase >= 0 and phase < 360 and e.Rotation[2] == phase, "re-emit keeps the spin phase")
	handle.cancel()
	expectEq(host.pool.live(), 0, "cancel returns the emitter")
end)

test("Layers.expand: persist makes decals steady and streams endless; without persist nothing changes", function()
	local ring = {
		kind = "emitter",
		texture = "sparkles",
		role = "RING",
		rate = 0.6,
		lifetime = 2,
		window = { 0, 2 },
		hold = true,
		transparency = { { 0, 1 }, { 0.3, 0.12 }, { 0.7, 0.12 }, { 1, 1 } },
	}
	local mote = {
		kind = "emitter",
		texture = "sparkles",
		role = "SPARKS",
		rate = 2,
		lifetime = 1.5,
		window = { 0, 2 },
		hold = true,
		speed = 1,
	}
	local s = Layers.expand(ring, { persist = true })
	expectEq(s.burst, 1, "one particle")
	expectEq(s.rate, nil, "no rate")
	expectEq(s.window, nil, "no window")
	expect(s.steady ~= nil and s.lifetime == s.steady.life, "long lifetime")
	expectEq(s.transparency[2][2], 0.12, "the plateau opacity is kept")
	local m = Layers.expand(mote, { persist = true })
	expect(m.rate == 2 and m.window[2] == math.huge, "a stream keeps its rate and runs until cancelled")
	expectEq(Layers.expand(ring, { holdS = 12 }).window[2], 12, "non-persist: the old safety stop")
end)
