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
