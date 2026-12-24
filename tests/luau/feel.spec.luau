-- FeelLogic: trauma, settings gates, effect clock (hit stop / slow-mo), flash limiter, debris pool sizing and layout, presets.

local FeelLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.FeelLogic)

test("trauma adds, caps at 1 and decays linearly to 0", function()
	expectEq(FeelLogic.AddTrauma(0.6, 0.7), 1, "cap")
	expectEq(FeelLogic.AddTrauma(0.2, -5), 0.2, "negative adds nothing")
	expectEq(FeelLogic.DecayTrauma(1, 1.2, 0.5), 0.4, "linear")
	expectEq(FeelLogic.DecayTrauma(0.1, 1.2, 1), 0, "floor")
end)

test("offset is zero without trauma, scales with trauma squared and never exceeds the amplitude", function()
	local x, y, z, r = FeelLogic.Offset(0, 1.3, 18, 0.9, 2.5, nil)
	expect(x == 0 and y == 0 and z == 0 and r == 0, "zero")
	local peak1, peak5 = 0, 0
	for i = 1, 200 do
		local a, b = FeelLogic.Offset(1, i * 0.037, 18, 0.9, 2.5, nil)
		local c, d = FeelLogic.Offset(0.5, i * 0.037, 18, 0.9, 2.5, nil)
		peak1 = math.max(peak1, math.abs(a), math.abs(b))
		peak5 = math.max(peak5, math.abs(c), math.abs(d))
	end
	expect(peak1 <= 0.9 + 1e-9 and peak1 > 0.2, "bounded " .. peak1)
	expect(peak5 <= peak1 * 0.25 + 1e-9, "trauma^2: half trauma, quarter size")
	local ax, _, az = FeelLogic.Offset(1, 0.31, 18, 0.9, 0, Vector3.new(1, 0, 1))
	expect(az ~= 0 or ax ~= 0, "dir bias")
	-- stateless: the same inputs give the same offset (nothing accumulates)
	expectEq(
		select(1, FeelLogic.Offset(0.8, 2.2, 18, 0.9, 2.5, nil)),
		select(1, FeelLogic.Offset(0.8, 2.2, 18, 0.9, 2.5, nil)),
		"pure"
	)
end)

test("settings gate: screenShake and reducedMotion", function()
	local full = FeelLogic.Gate(true, false)
	expect(full.Shake and full.Punch and full.Slowmo and full.HitStop and full.Debris, "all on")
	expectEq(full.ShakeScale, 1, "full shake")
	local off = FeelLogic.Gate(false, false)
	expect(not off.Shake and not off.Punch, "screenShake off: no shake or punch")
	expect(off.Slowmo and off.HitStop and off.Debris, "screenShake off keeps the rest")
	local red = FeelLogic.Gate(true, true)
	expect(red.Shake and not red.Slowmo and not red.Debris and not red.HitStop and not red.Punch, "reduced motion")
	expectEq(red.ShakeScale, 0.5, "shake halved")
	expectEq(FeelLogic.FlashAlpha(0.9, red), 0.2, "flash dimmed")
	expectEq(FeelLogic.FlashAlpha(0.3, full), 0.3, "flash kept")
	expectEq(FeelLogic.FlashAlpha(2, full), 1, "alpha clamped")
end)

test("punch eases from delta back to rest", function()
	expectEq(FeelLogic.PunchValue(-5, 0), -5, "start")
	expect(math.abs(FeelLogic.PunchValue(-5, 1)) < 1e-9, "end")
	expect(math.abs(FeelLogic.PunchValue(-5, 0.5)) < 5, "between")
end)

test("hit stop freezes the clock, never stacks and is capped at 300 ms", function()
	local c = FeelLogic.NewClock()
	FeelLogic.Freeze(c, 5)
	expectEq(c.Freeze, 0.3, "cap")
	FeelLogic.Freeze(c, 0.1)
	expectEq(c.Freeze, 0.3, "longest wins, no stacking")
	expectEq(FeelLogic.Rate(c), 0, "rate while frozen")
	local total = 0
	for _ = 1, 30 do -- 30 frames of 1/60: 0.5 s real
		total += FeelLogic.Step(c, 1 / 60)
	end
	expect(math.abs(c.Now - 0.2) < 1e-6, "0.3 s frozen of 0.5 s real -> 0.2 s effect time, got " .. c.Now)
	expectEq(c.Freeze, 0, "drained")
	expectEq(FeelLogic.Rate(c), 1, "running again")
end)

test("slow-mo scales effect time, drains on real time and resets", function()
	local c = FeelLogic.NewClock()
	FeelLogic.Slowmo(c, 0.3, 0.5)
	for _ = 1, 30 do
		FeelLogic.Step(c, 1 / 60)
	end
	expect(math.abs(c.Now - 0.15) < 1e-6, "0.5 s real at 0.3x, got " .. c.Now)
	expectEq(c.Scale, 1, "scale back")
	FeelLogic.Slowmo(c, 0.01, 99)
	expectEq(c.Scale, FeelLogic.SLOWMO_MIN_SCALE, "scale floor")
	expectEq(c.Slow, FeelLogic.SLOWMO_MAX, "duration cap")
end)

test("a hitch never fast-forwards or stalls the clock", function()
	local c = FeelLogic.NewClock()
	expectEq(FeelLogic.Step(c, 5), FeelLogic.DT_MAX, "dt clamped")
	expectEq(FeelLogic.Step(c, -1), 0, "negative dt")
end)

test("flash limiter allows 3 per second", function()
	local l = FeelLogic.NewLimiter()
	expect(FeelLogic.Allow(l, 0) and FeelLogic.Allow(l, 0.1) and FeelLogic.Allow(l, 0.2), "three")
	expect(not FeelLogic.Allow(l, 0.3), "fourth refused")
	expect(not FeelLogic.Allow(l, 0.99), "still inside the window")
	expect(FeelLogic.Allow(l, 1.05), "first one expired")
	expect(not FeelLogic.Allow(l, 1.06), "but only one slot")
end)

test("debris pool sizing: 12 desktop, 6 phone, 0 reduced, bounded by free slots", function()
	expectEq(FeelLogic.DebrisCount(30, false, false), 12, "desktop cap")
	expectEq(FeelLogic.DebrisCount(30, true, false), 6, "phone cap")
	expectEq(FeelLogic.DebrisCount(10, false, true), 0, "reduced")
	expectEq(FeelLogic.DebrisCount(10, false, false, 4), 4, "free slots")
	expectEq(FeelLogic.DebrisCount(10, false, false, -3), 0, "no negative")
	expectEq(FeelLogic.DebrisCount(-2, false, false), 0, "negative request")
	expectEq(FeelLogic.CrackCap(true), 3, "phone cracks")
end)

test("debris layout: counts, two rings travel outward, fixed yaw", function()
	local one = FeelLogic.Layout(8, 6, 1)
	expectEq(#one, 8, "count")
	for _, s in one do
		expectEq(s.Radius, 6, "radius")
		expectEq(s.Delay, 0, "no delay")
		expect(s.Yaw >= 8 and s.Yaw <= 20, "yaw")
	end
	local two = FeelLogic.Layout(11, 10, 2)
	expectEq(#two, 11, "split with remainder")
	local inner, outer = 0, 0
	for _, s in two do
		if s.Ring == 1 then
			inner += 1
			expectEq(s.Radius, 6, "inner at 60%")
		else
			outer += 1
			expectEq(s.Radius, 10, "outer at 100%")
			expectEq(s.Delay, FeelLogic.RING_DELAY_S, "outer pops later")
		end
	end
	expect(inner == 5 and outer == 6, "remainder goes outward")
	expectEq(#FeelLogic.Layout(0, 5, 2), 0, "empty")
end)

test("debris height: hidden, pop with overshoot, hold, sink, done", function()
	local h, alive = FeelLogic.DebrisHeight(0.01, 0.04, 0.18, 0.8, 0.3)
	expect(h == 0 and alive, "before its delay")
	local peak = 0
	for i = 1, 40 do
		peak = math.max(peak, (FeelLogic.DebrisHeight(0.04 + i * 0.18 / 40, 0.04, 0.18, 0.8, 0.3)))
	end
	expect(peak > 1, "Back Out overshoots")
	h, alive = FeelLogic.DebrisHeight(0.5, 0.04, 0.18, 0.8, 0.3)
	expect(h == 1 and alive, "hold")
	h, alive = FeelLogic.DebrisHeight(0.04 + 0.18 + 0.8 + 0.15, 0.04, 0.18, 0.8, 0.3)
	expect(h > 0 and h < 1 and alive, "sink")
	h, alive = FeelLogic.DebrisHeight(5, 0.04, 0.18, 0.8, 0.3)
	expect(h == 0 and not alive, "done")
end)

test("presets follow the playbook ranges", function()
	local want =
		{ "SlamLight", "SlamHeavy", "PhaseChange", "ParryFreeze", "RushImpact", "MeteorImpact", "BossDeath", "Roar" }
	for _, name in want do
		local p = FeelLogic.Presets[name]
		expect(p ~= nil, name)
		expect(p.trauma > 0 and p.trauma <= 1, name .. " trauma")
		expect((p.hit or 0) * FeelLogic.FRAME <= FeelLogic.FREEZE_MAX, name .. " hit stop cap")
		if p.slowmo then
			expect(p.slowmo[2] / 1000 <= FeelLogic.SLOWMO_MAX, name .. " slowmo cap")
		end
		if p.debris then
			expect(p.debris.Count <= FeelLogic.DEBRIS_DESKTOP, name .. " debris cap")
		end
	end
	expect(FeelLogic.Presets.SlamHeavy.trauma >= 0.7 and FeelLogic.Presets.SlamLight.trauma < 0.5, "hierarchy")
	expect(
		FeelLogic.Presets.PhaseChange.slowmo ~= nil and FeelLogic.Presets.ParryFreeze.vignette ~= nil,
		"signature beats"
	)
end)

test("Reduce Flashes caps flashes without touching the shake", function()
	local gate, full = FeelLogic.Gate(true, false, true), FeelLogic.Gate(true, false)
	expectEq(gate.FlashMaxAlpha, FeelLogic.REDUCED_FLASH_ALPHA, "flash capped")
	gate.FlashMaxAlpha = full.FlashMaxAlpha
	expectEq(snap(gate), snap(full), "everything else as before")
end)
