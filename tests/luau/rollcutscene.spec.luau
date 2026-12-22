-- Roll cutscene: timeline data is contiguous and inside each total, the hold-until-known clock, deadlines, camera
-- continuity and poses (design.json), push end, face lock, the comet orbits (clear of the die, one way round, framed, gathered and flung), pip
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

test(
	"Secret climbs to pink, turns black on the first heartbeat, falls into the dark at 7.0 and opens on the void",
	function()
		local s, V = Data.Rarities.Secret, Data.SecretVoid
		for _, c in s.colour do
			expect(c[2] <= 5, "the colour events stop at pink")
			expect(c[1] + Data.Sweep.seconds < s.beats[1], "pink done before the first heartbeat")
		end
		expectEq(s.crimson, s.beats[1], "black with the first heartbeat")
		local _, pink = Logic.ColourAt("Secret", s.crimson - 0.01)
		expectEq(pink, 5, "still pink before it")
		local _, black, done = Logic.ColourAt("Secret", 6.99)
		expect(black == 6 and done == 1, "black at the cut")
		expect(s.cut == V.dark[2] and s.camera[#s.camera][2] == s.cut, "the push ends in the blackout")
		expectEq(V.slash[1], 7.55, "the Secret score resumes on the blade slice")
		expectEq(V.open[1], 8.0, "the void opens on the low boom")
		expectEq(V.shatter, 9.3, "the shell shatter matches its impact")
		expectEq(V.crown, 10.1, "the awakening matches its shimmer")
		local sched = Logic.Schedule("Secret")
		expectEq(Logic.OverlayAt(sched, 6.9), 1, "clear before")
		expectEq(Logic.OverlayAt(sched, 7.0), 0, "black at 7.0")
		expectEq(Logic.OverlayAt(sched, 7.9), 0, "black until the cut opens")
		expectEq(Logic.OverlayAt(sched, 8.1), 1, "the void")
		expectEq(Logic.OverlayAt(sched, 11.4), 0, "black over the reward")
		expectEq(Logic.OverlayAt(sched, 12.0), 1, "clear at the end")
		expectEq(sched.restoreAt, s.ret[2], "the lobby comes back under the second black")
	end
)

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
	expectEq(Logic.Total("Secret", true), 2.9, "reduced Secret")
	local R = Data.Reduced
	local flashes = { R.colour[1], R.radial, R.Secret.dark[4] }
	table.sort(flashes)
	for i = 2, #flashes do
		expect(flashes[i] - flashes[i - 1] >= 0.34 or flashes[i] == flashes[i - 1], "gap " .. i)
	end
	expect(R.colour[2] - R.colour[1] >= 0.3 - 1e-9, "one slow colour tween")
	local from, to = Logic.ColourAt("Legendary", 0.5, true)
	expect(from == 0 and to == 4, "straight to the final surface")
	expectEq(Logic.SpeedAt("Mythic", 3, true), 0.5, "fixed orbit mult")
	expectEq(Logic.TumbleAt("Mythic", 3, true), 0.8, "fixed tumble")
	local sched = Logic.Schedule("Rare", true)
	expectEq(Logic.OverlayAt(sched, 0.12), 0, "black at the cut to M")
	expectEq(Logic.OverlayAt(sched, 0.5), 1, "clear in the middle")
	expectEq(Logic.OverlayAt(sched, 1.2), 0, "black at restore")
	expectEq(sched.doneAt, 1.2, "done at 1.2")
	local ss = Logic.Schedule("Secret", true)
	expectEq(Logic.OverlayAt(ss, 1.2), 0, "Secret black")
	expectEq(Logic.OverlayAt(ss, 2.0), 1, "Secret void")
	expectEq(ss.doneAt, 2.6, "Secret done")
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

test("pip colour takes the higher contrast and matches the stage table", function()
	for i = 1, 5 do
		local s = Data.Stages[i]
		expectEq(Logic.PipColour(s.surface), s.pips, s.name)
	end
end)

test("comets keep their radius, clear the die and pass in front of and behind it", function()
	for i, c in Data.Comets do
		for _, climb in { 0, 0.5, 1 } do
			local lo, hi = math.huge, -math.huge
			for k = 0, 47 do
				local p, n = Logic.CometPoint(c, k / 48 * 2 * math.pi / c.rate, climb, 1)
				expect(near(Logic.Len(p), c.r, 1e-9), "comet " .. i .. " radius")
				expect(near(Logic.Len(n), 1, 1e-9) and near(Logic.Dot(p, n), 0, 1e-9), "comet " .. i .. " normal")
				local depth = Logic.Dot(p, Data.DepthAxis)
				lo, hi = math.min(lo, depth), math.max(hi, depth)
			end
			expect(lo < 0 and hi > 0, "comet " .. i .. " circles the die at climb " .. climb)
		end
		expect(c.r - c.width >= Data.DIE_CIRCUM * Data.MESH_SCALE + 2, "comet " .. i .. " clears the die's corners")
	end
	for tier, counts in Data.CometCount do
		for stage = 1, 6 do
			expect(counts[stage] <= #Data.Comets and counts[stage] >= (counts[stage - 1] or 1), tier .. " " .. stage)
		end
	end
end)

test("comets go one way round without a wagon-wheel, and their ribbons never close", function()
	for name in TOTALS do
		local top = Data.Ramp.peak[name] * (if name == "Secret" then Data.Ramp.secretTail else 1)
		for i, c in Data.Comets do
			expect(c.rate > 0 and c.rate * top / 60 < 0.6, name .. " comet " .. i .. " step per frame")
			expect(Logic.CometLife(c, top, 1) * c.rate * top <= 2 * math.pi, name .. " comet " .. i .. " ribbon")
		end
	end
	expect(near(Logic.CometLife(Data.Comets[1], 1, 0), math.rad(Data.CometArc.idle) / Data.Comets[1].rate), "idle")
end)

test(
	"the comets gather into the die for the climax and are flung out of it; Secret keeps them until the die swallows them",
	function()
		for name in TOTALS do
			local at = Logic.RadialAt(name)
			local implode
			for _, e in Data.Rarities[name].fx do
				if e[2] == "implode" then
					implode = e[1]
				end
			end
			expect(near(implode, at - Data.CometClimax.gather, 1e-6), name .. " implosion starts with the gathering")
			local r, a = Logic.CometSpread(name, implode - 0.01)
			expect(r == 1 and a == 1, name .. " full orbits before it")
			expect(near((Logic.CometSpread(name, at)), Data.CometClimax.core), name .. " in the die at the burst")
			r, a = Logic.CometSpread(name, at + Data.CometClimax.fling)
			if name == "Secret" then
				expect(r > 0.9 and a == 1, "back in orbit")
			else
				expect(near(r, Data.CometClimax.out) and near(a, 0), name .. " flung out and gone")
			end
		end
		local before, after = Logic.CometSpread("Secret", 5.59), Logic.CometSpread("Secret", 6.0)
		expect(after < before, "a step closer with every heartbeat")
		expect(near((Logic.CometSpread("Secret", 7.0)), Data.CometClimax.core), "in the die at the cut")
		local r, a = Logic.CometSpread("Mythic", 5.25, true)
		expect(r == 1 and a == 1, "reduced motion: no climax")
	end
)

test("the comets (reach 17.8 studs) fit the wide shots at FOV 55", function()
	local D = { 0, Data.LIFT, 0 }
	local REACH = 17.8 -- FOV is vertical, so this also binds at 2.16:1
	local half = Data.Camera.fovScene / 2
	for _, pose in { "W", "E", "M", "M39", "M38", "MS" } do
		local pos, aim = Logic.Pose(pose, D)
		local toD, look = Logic.Sub(D, pos), Logic.Unit(Logic.Sub(aim, pos))
		local off = math.deg(math.acos(math.clamp(Logic.Dot(Logic.Unit(toD), look), -1, 1)))
		local ang = math.deg(math.asin(REACH / Logic.Len(toD)))
		expect(off + ang <= half, pose .. " comets reach " .. off + ang .. " deg")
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

test("the die tumbles one way about a fixed axis", function()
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

test(
	"Secret void: lights go out by heartbeats, the cut parts, the camera and the shards move without a jump",
	function()
		local V, beats = Data.SecretVoid, Data.Rarities.Secret.beats
		local dim, veil, kick = Logic.LightsAt(beats[1])
		expect(dim == 1 and veil == 1 and kick == 0, "lit until the first")
		for i = 1, 3 do
			dim, veil = Logic.LightsAt(beats[i] + 0.4)
			expect(near(dim, V.dim[i]) and near(veil, V.veil[i]), "after heartbeat " .. i)
		end
		local line, open = Logic.SlashAt(V.slash[1])
		expect(line == 0 and open == 0, "no line yet")
		line, open = Logic.SlashAt(V.open[1])
		expect(line == 1 and open == 0, "across before it opens")
		expectEq(select(2, Logic.SlashAt(V.open[2])), 1, "open")
		local last, lastSpin = Logic.VoidCamera(V.dark[3]), Logic.VoidSpin(V.dark[3])
		for i = 1, 340 do
			local tau = V.dark[3] + i * 0.01
			local pos, _, fov = Logic.VoidCamera(tau)
			expect(Logic.Len(Logic.Sub(pos, last)) < 0.6, "camera jumps at " .. tau)
			expect(pos[2] > V.water + 1 and Logic.Len(pos) > 20 and fov < 80, "camera over the water, off the die")
			expect(Logic.VoidSpin(tau) > lastSpin, "one way round")
			last, lastSpin = pos, Logic.VoidSpin(tau)
		end
		for i = 1, V.shards do
			expect(near(Logic.Len(Logic.ShardAt(i, 0)), 5), "shard starts on the shell")
			expect(Logic.Len(Logic.ShardAt(i, 2)) > 12, "and flies clear of the die")
		end
	end
)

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

test("every layer names a known texture and stays under the emitter caps", function()
	local FxCore = require(Cut.Parent.Parent.Effects.FxCore)
	local function check(name, layers)
		for i, l in layers do
			local at = name .. " " .. i
			expect(
				FxCore.EMITTER_TEXTURES[l.tex] ~= nil and not FxCore.isPlaceholderTexture(l.tex),
				at .. " texture " .. l.tex
			)
			expect(FxData.MaxLife(l) <= FxCore.MAX_LIFETIME, at .. " lifetime")
			expect((l.burst or 0) <= FxCore.MAX_BURST and (l.rate or 0) <= FxCore.MAX_RATE, at .. " count")
			expect((l.burst == nil) ~= (l.rate == nil), at .. " is a burst or a rate")
			expect(l.at == "cup" or l.at == "die" or l.at == "rim", at .. " place")
		end
	end
	for name, r in FxData.Recipes do
		check(name, r.layers)
	end
	expectEq(#FxData.Auras, 6, "one aura per colour")
	for i, layers in FxData.Auras do
		check("aura " .. i, layers)
	end
end)
