-- Roll cutscene: timeline data is contiguous and inside each total, the hold-until-known clock, deadlines, camera
-- continuity and poses (design.json), push end, face lock, ring revolve pose, clearance and framing (rings_check), pip
-- contrast, overlay / Secret track, and the VFX peak cost per tier within the hard budgets.

local Cut = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.Cutscene
local Data = require(Cut.RollCutsceneData)
local Logic = require(Cut.RollCutsceneLogic)
local FxData = require(Cut.RollFxData)

local TOTALS = { Common = 2.2, Rare = 3.1, Epic = 4.2, Legendary = 5.8, Mythic = 7.2, Secret = 12.0 }

local function near(a, b, tol)
	return math.abs(a - b) <= (tol or 1e-6)
end

local function vnear(a, b, tol)
	return near(a[1], b[1], tol) and near(a[2], b[2], tol) and near(a[3], b[3], tol)
end

test("shots are contiguous from 0 and totals match the storyboard", function()
	for name, total in TOTALS do
		local spec = Data.Rarities[name]
		expectEq(spec.total, total, name .. " total")
		expectEq(Logic.Total(name), total, name .. " schedule total")
		local prev = 0
		for i, s in spec.camera do
			expect(near(s[1], prev), name .. " shot " .. i .. " starts where the last ended")
			expect(s[2] > s[1], name .. " shot " .. i .. " has length")
			prev = s[2]
		end
		expect(prev <= total, name .. " shots inside total")
	end
end)

test("every fx, cue and colour time is inside its total; colour stages ascend", function()
	for name, total in TOTALS do
		local spec = Data.Rarities[name]
		for _, list in { spec.fx, spec.cues, spec.colour } do
			for _, e in list do
				expect(e[1] >= 0 and e[1] <= total, name .. " event at " .. e[1])
			end
		end
		local last = 0
		for _, c in spec.colour do
			expect(c[2] > last, name .. " colour stage ascends")
			last = c[2]
		end
		expectEq(last, Logic.FinalStage(name), name .. " ends on its final surface")
	end
end)

test("Secret climbs to pink, turns crimson on the third ?, and cuts at 7.0", function()
	local s = Data.Rarities.Secret
	expectEq(s.cut, 7.0, "cut")
	for _, c in s.colour do
		expect(c[2] <= 5, "the colour events stop at pink")
		expect(c[1] + Data.Sweep.seconds < 5.0, "pink done before the first ? at 5.0")
	end
	local _, pink = Logic.ColourAt("Secret", 6.19)
	expectEq(pink, 5, "still pink before the third ?")
	local from, to, a = Logic.ColourAt("Secret", 6.2 + 0.001)
	expect(from == 5 and to == 6 and a < 0.01, "the sweep to crimson starts with the third ?")
	local _, crimson, done = Logic.ColourAt("Secret", 6.99)
	expect(crimson == 6 and done == 1, "crimson at the cut")
	expect(Data.Rarities.Secret.crimson + Data.Sweep.seconds < s.cut, "crimson lands before the cut")
	expect(Data.Rarities.Secret.qmarks[3][1] == Data.Rarities.Secret.crimson, "on the third ?")
	local sched = Logic.Schedule("Secret")
	expectEq(sched.restoreAt, 7.0, "restore under the black at the cut")
	expectEq(Logic.OverlayAt(sched, 7.0), 0, "black at 7.0")
	expectEq(Logic.OverlayAt(sched, 11.4), 0, "still black before the fade up")
	expectEq(Logic.OverlayAt(sched, 12.0), 1, "clear at the end")
end)

test("return windows split out 1/3, black 1/6, in 1/2", function()
	for name in TOTALS do
		if name ~= "Secret" then
			local r = Data.Rarities[name].ret
			local w = r[4] - r[1]
			expect(near(r[2] - r[1], w / 3, 0.01), name .. " out")
			expect(near(r[3] - r[2], w / 6, 0.01), name .. " black")
			expect(near(r[4] - r[3], w / 2, 0.01), name .. " in")
			expectEq(r[4], TOTALS[name], name .. " ends at total")
			local sched = Logic.Schedule(name)
			expectEq(Logic.OverlayAt(sched, r[1] - 0.01), 1, name .. " clear before")
			expectEq(Logic.OverlayAt(sched, (r[2] + r[3]) / 2), 0, name .. " black")
			expectEq(sched.doneAt, r[2], name .. " done at the black")
		end
	end
end)

test("reduced motion: short totals and nothing flashes faster than 3 per second", function()
	expectEq(Logic.Total("Epic", true), 1.35, "reduced")
	expectEq(Logic.Total("Secret", true), 1.95, "reduced Secret")
	local R = Data.Reduced
	local flashes = { R.colour[1], R.radial, R.Secret.qmarks }
	table.sort(flashes)
	for i = 2, #flashes do
		expect(flashes[i] - flashes[i - 1] >= 0.34 or flashes[i] == flashes[i - 1], "gap " .. i)
	end
	expect(R.colour[2] - R.colour[1] >= 0.3 - 1e-9, "one slow colour tween")
	local from, to = Logic.ColourAt("Legendary", 0.5, true)
	expect(from == 0 and to == 4, "straight to the final surface")
	expectEq(Logic.SpeedAt("Mythic", 3, true), 0.5, "fixed ring mult")
	expectEq(Logic.TumbleAt("Mythic", 3, true), 0.8, "fixed tumble")
	local sched = Logic.Schedule("Rare", true)
	expectEq(Logic.OverlayAt(sched, 0.12), 0, "black at the cut to M")
	expectEq(Logic.OverlayAt(sched, 0.5), 1, "clear in the middle")
	expectEq(Logic.OverlayAt(sched, 1.2), 0, "black at restore")
	expectEq(sched.doneAt, 1.2, "done at 1.2")
	local ss = Logic.Schedule("Secret", true)
	expectEq(ss.restoreAt, 1.05, "Secret restore at the cut")
	expectEq(ss.doneAt, 1.8, "Secret done")
end)

test("top rarity follows Common < Rare < Epic < Legendary < Mythic < Secret", function()
	local r, id = Logic.TopRarity({
		{ Id = "C01", Rarity = "Common" },
		{ Id = "XL02", Rarity = "Legendary" },
		{ Id = "E04", Rarity = "Epic" },
		{ Id = "XL07", Rarity = "Legendary" },
	})
	expectEq(r, "Legendary", "rarity")
	expectEq(id, "XL02", "first die at the top rarity")
	expectEq(
		(Logic.TopRarity({ { Id = "XS01", Rarity = "Secret" }, { Id = "M04", Rarity = "Mythic" } })),
		"Secret",
		"secret"
	)
	expectEq((Logic.TopRarity(nil)), "Common", "nil payload")
	expectEq((Logic.TopRarity({ { Rarity = "Bogus" }, 5, "x" })), "Common", "junk entries")
end)

test("clock holds at 0.30 until known, then resumes; deadline", function()
	local c = { t0 = 0, holdAt = Data.HOLD_AT }
	expectEq(Logic.Clock(c, 0.1), 0.1, "runs")
	expectEq(Logic.Clock(c, 2.0), 0.30, "holds")
	local tauK = Logic.MarkKnown(c, 2.0)
	expectEq(tauK, 0.30, "tauK")
	expect(near(Logic.Clock(c, 2.5), 0.80), "resumes from the hold")
	expect(near(Logic.Deadline(2.0, 0.3, "Mythic"), 2.0 + 7.2 - 0.3 + 2), "deadline")
	local early = { t0 = 0, holdAt = Data.HOLD_AT }
	expectEq(Logic.MarkKnown(early, 0.1), 0.1, "known before the hold")
end)

test("camera is continuous across every shot boundary", function()
	local ctx = { D = { 0, Data.LIFT, 0 }, player = { pos = { 30, 5, 60 }, aim = { 0, 0, 0 }, fov = 70 } }
	for name in TOTALS do
		for i, s in Data.Rarities[name].camera do
			local b = s[2]
			local p0, a0, f0 = Logic.CameraAt(name, b - 1e-6, ctx)
			local p1, a1, f1 = Logic.CameraAt(name, b + 1e-6, ctx)
			expect(vnear(p0, p1, 1e-3) and vnear(a0, a1, 1e-3) and near(f0, f1, 1e-3), name .. " boundary " .. i)
		end
		local p, _, f = Logic.CameraAt(name, 0, ctx)
		expect(vnear(p, ctx.player.pos) and f == 70, name .. " starts at the player camera")
	end
end)

test("pose positions match design.json (lifted D)", function()
	local D = { 0, Data.LIFT, 0 }
	local want = {
		W = { 0, 6.53, 51.21 },
		E = { 0, 7.66, 46.29 },
		M = { 0, 9.14, 43.33 },
		MS = { 0, 10.99, 45.30 },
		P = { 0, 3.32, 10.34 },
	}
	for name, w in want do
		local pos = Logic.Pose(name, D)
		expect(vnear(pos, w, 0.01), name)
	end
end)

test("push ends at 10.5 studs and FOV 34; orbit yaw returns to 0", function()
	local d, aimY, fov = Logic.PushAt(1, 43, 0)
	expectEq(d, 10.5, "dist")
	expectEq(aimY, 0, "aim")
	expectEq(fov, 34, "fov")
	expect(d > Data.DIE_CIRCUM * Data.MESH_SCALE + 0.5, "no clip at any die orientation (scaled corners)")
	local flat = (Data.DIE_HALF - Data.DIE_BEVEL) * Data.MESH_SCALE
	local faceDist = d - Data.DIE_HALF * Data.MESH_SCALE
	expect(faceDist * math.tan(math.rad(fov / 2)) * 2.78 <= flat, "one face fills the viewport up to aspect 2.78")
	expect(near(Logic.OrbitYaw(0), 0) and near(Logic.OrbitYaw(1), 0), "orbit ends")
	expect(near(Logic.OrbitYaw(0.5), 18), "orbit peak 18")
end)

test("face lock turns one die axis onto the camera direction", function()
	local R = Logic.MulMM(Logic.AxisAngle({ 0.3, 1, 0.2 }, 1.1), Logic.AxisAngle({ 1, 0, 0 }, 0.7))
	local dir = Logic.Unit({ 0, 0.17, 0.98 })
	local F = Logic.FaceLock(R, dir)
	local best = 0
	for j = 1, 3 do
		best = math.max(best, math.abs(Logic.Dot({ F[j], F[3 + j], F[6 + j] }, dir)))
	end
	expect(near(best, 1, 1e-9), "axis on camDir " .. best)
	local I = Logic.MulMM(F, Logic.Transpose(F))
	expect(near(I[1], 1) and near(I[5], 1) and near(I[9], 1) and near(I[2], 0), "still a rotation")
end)

test("ring fade is 0 at tube + 2 and beyond, 1 when touching", function()
	expectEq(Logic.RingFade(1.15 + 2, 1.15), 0, "edge")
	expectEq(Logic.RingFade(10, 1.15), 0, "far")
	expectEq(Logic.RingFade(0, 1.15), 1, "touching")
end)

test("pip colour takes the higher contrast and matches the stage table", function()
	for i = 1, 5 do
		local s = Data.Stages[i]
		expectEq(Logic.PipColour(s.surface), s.pips, s.name)
	end
end)

test("rings start at the captured pose, stay centred on the die and revolve about an in-plane axis", function()
	local D = { 0.3, 1.2, -0.4 }
	for _, name in Data.RING_NAMES do
		local ring = Data.Rings[name]
		local c, rot = Logic.RingFrame(ring, 0, D)
		expect(vnear(c, D), name .. " centre")
		for i = 1, 9 do
			expect(near(rot[i], Logic.IDENTITY[i], 1e-9), name .. " rotation " .. i)
		end
		local n = ring.n0
		expect(vnear(n, { -ring.nLocal[1], ring.nLocal[2], -ring.nLocal[3] }), name .. " n0 is the client normal in L")
		local ax = Logic.Unit(ring.axis)
		-- axis near the ring plane (not the ring's own normal), so the revolve is visible
		expect(
			math.abs(Logic.Dot(ax, Logic.Unit(n))) < math.sin(math.rad(15)),
			name .. " axis within 15 deg of the plane"
		)
		for _, s in { 0.37, 3.7, 41.3 } do
			local cs, r2 = Logic.RingFrame(ring, s, D)
			expect(vnear(cs, D), name .. " centre fixed on D at s " .. s)
			expect(vnear(Logic.MulMV(r2, Logic.Unit(n)), Logic.RingNormal(ring, s), 1e-9), name .. " normal at " .. s)
			expect(vnear(Logic.MulMV(r2, ax), ax, 1e-9), name .. " rotation is about the axis")
		end
		-- the sweep tip swings in front of and behind the die every revolution
		local lo, hi = math.huge, -math.huge
		for i = 0, 59 do
			local dd = Logic.RingDepth(ring, (60 / ring.rpm) * i / 60)
			lo, hi = math.min(lo, dd), math.max(hi, dd)
		end
		expect(lo < -0.5 and hi > 0.5, name .. " passes in front and behind " .. lo .. " " .. hi)
	end
end)

test("ring tubes clear the die by >= 0.6 at every ring angle and die orientation", function()
	local rots = {
		Logic.IDENTITY,
		Logic.AxisAngle({ 1, 2, 3 }, 0.9),
		Logic.AxisAngle({ -2, 1, 0.5 }, 2.3),
		Logic.AxisAngle({ 0.2, -1, 1 }, 4.0),
		Logic.AxisAngle({ 1, 1, 1 }, math.rad(54.7)), -- a corner on the ring plane
	}
	for _, name in Data.RING_NAMES do
		local ring = Data.Rings[name]
		local worst = math.huge
		for _, R in rots do
			worst = math.min(worst, Logic.Clearance(name, R, 96, 180))
		end
		expect(worst >= Data.MIN_CLEAR, name .. " clearance " .. worst)
		expect(worst >= ring.clearance - 0.01, name .. " no worse than the design value " .. worst)
		-- analytic bound: a centred ring keeps every point at R; the die fits its circumsphere
		local circum = math.sqrt(3) * (Data.DIE_HALF - Data.DIE_BEVEL) + Data.DIE_BEVEL
		expect(ring.R - ring.tube - circum >= Data.MIN_CLEAR, name .. " analytic clearance")
	end
end)

test("cutscene frames: rings clear the tumbling die for every rarity, speed and the Secret tail", function()
	local dt = 1 / 60
	for name, total in TOTALS do
		local s, m, w = 0, Data.Ramp.m0, 0
		local R = Logic.IDENTITY
		local worst, lastA = math.huge, {}
		local tauEnd = if name == "Secret" then Data.Rarities.Secret.cut else total
		for f = 1, math.floor(tauEnd / dt) do
			local tau = f * dt
			m = Logic.Approach(m, Logic.SpeedAt(name, tau), dt)
			s = Logic.Advance(s, dt, m)
			w = Logic.Approach(w, Logic.TumbleAt(name, tau), dt)
			R = Logic.TumbleStep(R, Logic.TumbleAxis(s), w, dt)
			for _, rn in Data.RING_NAMES do
				local a = Logic.RingAngle(Data.Rings[rn], s)
				local step = a - (lastA[rn] or 0)
				expect(step >= 0 and step < 0.6, rn .. " one sense, no wagon-wheel at " .. name .. " " .. tau)
				lastA[rn] = a
				if f % 3 == 0 then
					worst = math.min(worst, Logic.ClearanceAt(rn, s, R, 48))
				end
			end
		end
		expect(worst >= Data.MIN_CLEAR, name .. " frame clearance " .. worst)
	end
end)

test("ring A (world reach 19.25 around the die centre) fits the wide shots at FOV 55", function()
	local D = { 0, Data.LIFT, 0 }
	local REACH = 19.25 -- ring A mesh ornaments incl. MESH_SCALE (torus alone 17.98); FOV is vertical, so this also binds at 2.16:1
	local half = Data.Camera.fovScene / 2
	for _, pose in { "W", "E", "M", "M39", "M38", "MS" } do
		local pos, aim = Logic.Pose(pose, D)
		local toD, look = Logic.Sub(D, pos), Logic.Unit(Logic.Sub(aim, pos))
		local off = math.deg(math.acos(math.clamp(Logic.Dot(Logic.Unit(toD), look), -1, 1)))
		local ang = math.deg(math.asin(REACH / Logic.Len(toD)))
		expect(off + ang <= half, pose .. " ring A reaches " .. off + ang .. " deg")
	end
end)

test("spin speed rises continuously: never steps, never falls, ends fastest", function()
	for name, total in TOTALS do
		local last, lastT = Logic.SpeedAt(name, 0), Logic.TumbleAt(name, 0)
		expect(near(last, Data.Ramp.m0), name .. " starts at m0")
		local peakAt = Data.Ramp.rampEnd[name]
		for i = 1, math.floor(total / 0.01) do
			local tau = i * 0.01
			local m, w = Logic.SpeedAt(name, tau), Logic.TumbleAt(name, tau)
			expect(m >= last - 1e-12 and w >= lastT - 1e-12, name .. " never falls at " .. tau)
			expect(m - last < 0.02 * last, name .. " no step at " .. tau) -- 10 ms, under 2%
			last, lastT = m, w
		end
		expect(near(Logic.SpeedAt(name, peakAt), Data.Ramp.peak[name]), name .. " peak at the end of the climb")
	end
	for name, total in TOTALS do
		local top = 0
		for i = 0, math.floor(total / 0.05) do
			top = math.max(top, Logic.TumbleAt(name, i * 0.05))
		end
		expect(top <= Data.Ramp.maxOmega, name .. " die spin " .. top .. " rad/s over the aliasing cap")
	end
	expect(Data.Ramp.peak.Common >= 4.5 and Data.Ramp.peak.Mythic >= 13, "spin-up peaks are the fast set")
	expect(Logic.SpeedAt("Secret", 6.9) > Logic.SpeedAt("Secret", 2.6), "Secret keeps rising after 2.6")
	expect(near(Logic.SpeedAt("Secret", 2.6), Logic.SpeedAt("Mythic", 5.5)), "Secret reaches the Mythic speed by 2.6")
	expectEq(Logic.SpeedAt(nil, 0.2), 1.0, "unknown rarity: base")
end)

test("everything spins one way: ring rates positive and faster outward-in, tumble axis fixed", function()
	for _, name in Data.RING_NAMES do
		expect(Data.Rings[name].rpm > 0, name .. " rpm")
		expect(Logic.RingAngle(Data.Rings[name], 2) > Logic.RingAngle(Data.Rings[name], 1), name .. " angle rises")
	end
	expect(Data.Rings.GoldA.rpm < Data.Rings.GoldB.rpm and Data.Rings.GoldB.rpm < Data.Rings.Purple.rpm, "rates")
	local a0, a1 = Logic.TumbleAxis(0), Logic.TumbleAxis(7.3)
	expect(vnear(a0, a1), "tumble axis does not move")
	expect(Logic.TumbleAt("Legendary", 2) > 0, "omega positive")
end)

test("colour stages hold >= 0.6 s, sweep >= 0.5 s, the final colour lands last, just before the push", function()
	expect(Data.Sweep.seconds >= 0.5, "slow sweep")
	for name, total in TOTALS do
		local spec = Data.Rarities[name]
		for i = 2, #spec.colour do
			local hold = spec.colour[i][1] - (spec.colour[i - 1][1] + Data.Sweep.seconds)
			expect(hold >= 0.6 - 1e-9, name .. " colour " .. i - 1 .. " holds " .. hold)
		end
		local lastColour = spec.colour[#spec.colour][1]
		local radial, push
		for _, e in spec.fx do
			if e[2] == "radial" then
				radial = e[1]
			end
		end
		for _, sh in spec.camera do
			if sh[5] == "push" then
				push = sh[1]
			end
		end
		if name ~= "Secret" then
			expect(radial and radial > lastColour and radial < push, name .. " climax between final colour and push")
			expect(
				push - radial <= 0.3 and radial - lastColour <= Data.Sweep.seconds,
				name .. " climax with the final colour"
			)
			expectEq(Data.Ramp.rampEnd[name], push, name .. " ramp ends at the push")
			for _, e in spec.fx do
				if e[2] == "radial" then
					for _, c in spec.colour do
						expect(c[1] <= lastColour, name)
					end
				end
			end
		else
			expect(radial and radial >= lastColour and radial < spec.camera[3][2], "Secret climax right after pink")
		end
		expect(total > 0, "total")
	end
end)

test("stage, lift and colour curves", function()
	expect(near(Logic.TumbleAt("Mythic", 3.0), 3.2 * Logic.SpeedAt("Mythic", 3.0)), "omega = base x mult")
	expectEq(Logic.TumbleAt("Mythic", 0), 0, "tumble ramps from 0")
	local lift, k = Logic.LiftAt("Common", 0)
	expect(lift == 0 and k == 0, "lift starts at rest")
	lift, k = Logic.LiftAt("Common", 0.3)
	expect(near(lift, 1.5) and near(k, 1), "lifted by the end of shot 1")
	local from, to, a = Logic.ColourAt("Epic", 2.4 + Data.Sweep.seconds)
	expect(from == 2 and to == 3 and near(a, 1), "epic purple done")
	expect(Logic.SweepAt("Epic", 1.0) ~= nil and Logic.SweepAt("Epic", 1.6) == nil, "sweep window")
	expectEq(#Logic.EventsBetween(Data.Rarities.Common.fx, -1, 0), 1, "tau 0 event fires on the first frame")
end)

test("Secret dark track: outline, break, reveal, fade", function()
	local k = Logic.SecretTrackAt(8.0)
	expectEq(k.outline, 0, "no outline yet")
	k = Logic.SecretTrackAt(8.55)
	expect(near(k.outline, 4), "a third traced")
	k = Logic.SecretTrackAt(9.1)
	expect(near(k.outline, 12) and k.outlineT == 0, "complete, solid")
	k = Logic.SecretTrackAt(9.4)
	expect(k.outlineT == 1 and k.silhouette == 0, "outline gone, silhouette in")
	k = Logic.SecretTrackAt(10.45)
	expect(near(k.reveal, 1) and near(k.glow, 0.75), "revealed, glow held")
	k = Logic.SecretTrackAt(11.33)
	expectEq(k.content, 1, "content faded")
	k = Logic.SecretTrackAt(1.2, true)
	expect(k.silhouette == 0 and k.reveal == 1 and k.outline == 0, "reduced: static reveal")
end)

test("vfx peak cost per tier stays inside the budgets", function()
	for name in TOTALS do
		for tier, budget in FxData.Budgets do
			local peak = FxData.PeakCost(name, tier)
			for key, cap in budget do
				expect(peak[key] <= cap, ("%s %s %s %d > %d"):format(name, tier, key, peak[key], cap))
			end
		end
	end
end)

test("RollFx loads headless without FxLib", function()
	local RollFx = require(Cut.RollFx)
	expect(type(RollFx.Event) == "function", "loaded")
	RollFx.Event("stage", 1) -- no Begin: a no-op
	RollFx.End()
end)
