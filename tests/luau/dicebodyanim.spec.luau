-- DiceBodyAnim (docs/DICE_BODY_ANIM.md): pose math and every baked and generated body track.
-- NOT covered (Studio): the mesh capture / BulkMoveTo on a real board die, hooks,
-- how it looks.
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local Body = require(Dice.DiceBodyAnim)
local A = require(Dice.FxAnimLogic)
local Data = Dice.ClipData

local Overhaul = require(game:GetService("ReplicatedStorage").Shared.DiceOverhaul)
local BodyClips = require(Dice.BodyClips)
local IDS = {}
for id in Overhaul.Dice do
	table.insert(IDS, id)
end
for id in Overhaul.MoveRouted do
	table.insert(IDS, id)
end
local function clipsOf(id)
	if Overhaul.MoveRouted[id] then
		return BodyClips.get(id)
	end
	local key = if id == "C01" then "C01B" else id
	local d = require(Data[key])
	return d[key .. "_idle"], d[key .. "_fire"], d[key .. "_cast"], key
end
local function angle(s)
	return 2 * math.deg(math.acos(math.min(1, math.abs(s.qw))))
end
local function scan(clip)
	local s = A.sample(clip, "die", 0)
	local maxP, maxA, minS, maxS, moved = 0, 0, 1, 1, false
	local dur = A.duration(clip)
	for i = 0, 200 do
		s = A.sample(clip, "die", dur * i / 200, s)
		local lift = math.max(math.abs(s.px), math.abs(s.py), math.abs(s.pz))
		maxP, maxA = math.max(maxP, lift), math.max(maxA, angle(s))
		minS, maxS = math.min(minS, s.sx, s.sy, s.sz), math.max(maxS, s.sx, s.sy, s.sz)
		moved = moved or lift > 0.001 or angle(s) > 0.05 or math.abs(s.sy - 1) > 0.001
	end
	return maxP, maxA, minS, maxS, moved
end

test("every die has idle / fire / cast with a moving die track, valid and in safe bounds", function()
	expectEq(#IDS, 64, "dice")
	for _, id in IDS do
		local idle, fire, cast = clipsOf(id)
		expect(idle and fire and cast, id .. " clips present")
		for name, clip in { idle = idle, fire = fire, cast = cast } do
			expectEq(A.validate(clip), nil, id .. " " .. name)
			expect(clip.Tracks.die ~= nil, id .. " " .. name .. " has a die track")
			local maxP, maxA, minS, maxS, moved = scan(clip)
			expect(moved, id .. " " .. name .. " actually moves the body")
			-- 6-stud pitch, 4-stud die: <= 0.7 stud lift, <= 12 degrees, scale 0.85..1.15 never reaches a neighbour or hides pips
			expect(maxP <= 0.7 and maxA <= 12 and minS >= 0.85 and maxS <= 1.15, id .. " " .. name .. " amplitude")
		end
		expect(idle.Loop == true and fire.Loop ~= true and cast.Loop ~= true, id .. " loop flags")
	end
end)

test("rarity personality: idle grows from Common to Secret", function()
	local function bob(id)
		local idle = clipsOf(id)
		local maxP = scan(idle)
		return maxP
	end
	expect(bob("C02") < bob("E01") + 0.2 and bob("C02") < bob("L01") and bob("L01") <= bob("S04"), "bob by rarity")
end)

test("one-shot kicks start and end on the identity pose; the idle loop closes on itself", function()
	for _, id in IDS do
		local idle, fire, cast = clipsOf(id)
		for name, clip in { fire = fire, cast = cast } do
			for _, t in { 0, A.duration(clip) } do
				local s = A.sample(clip, "die", t)
				-- the baked last frame can sit up to one frame short of the end key; the kick weight fades to 0 there anyway
				expectNear(s.px, 0, 1e-4, id .. name .. " x")
				expectNear(s.py, 0, 0.03, id .. name .. " y")
				expectNear(s.sy, 1, 0.01, id .. name .. " sy")
				expectNear(s.qw, 1, 1e-3, id .. name .. " qw")
			end
		end
		local a, b = A.sample(idle, "die", 0), A.sample(idle, "die", A.duration(idle))
		expectNear(a.py, b.py, 1e-4, id .. " idle loop y")
		expectNear(a.sy, b.sy, 1e-4, id .. " idle loop sy")
	end
end)

test("mode: Full / Low / Reduced", function()
	local f, l, r = Body.mode("Full", false), Body.mode("Low", false), Body.mode("Reduced", false)
	expect(f.idle and f.amp == 1 and f.rate == 60, "full")
	expect(l.idle and l.amp < f.amp and l.rate == 30, "low: smaller and half rate")
	expect(not r.idle and r.amp < l.amp, "reduced: no idle, small kicks")
	expect(
		not Body.mode("Full", true).idle and not Body.mode("Low", true).idle,
		"reduced flag skips the idle on every tier"
	)
end)

test("weight ramps in and out and is 0 outside the clip", function()
	expectEq(Body.weight(-0.1, 0.3), 0, "before")
	expectEq(Body.weight(0.3, 0.3), 0, "after")
	expect(Body.weight(0.01, 0.3) < 1 and Body.weight(0.15, 0.3) == 1 and Body.weight(0.29, 0.3) < 1, "ramps")
end)

test("poseAt: no drift after many cycles, same pose a whole period later", function()
	local idle = clipsOf("S04")
	local m = Body.mode("Full", false)
	local p1, p2 = Body.newPose(), Body.newPose()
	local dur = A.duration(idle)
	for _, t in { 0.37, 1.1, 2.9 } do
		Body.poseAt(idle, nil, nil, m, t, 0.3, p1)
		Body.poseAt(idle, nil, nil, m, t + dur * 5000, 0.3, p2)
		expectNear(p1.py, p2.py, 1e-3, "py")
		expectNear(p1.sy, p2.sy, 1e-3, "sy")
		expectNear(p1.qx, p2.qx, 1e-3, "qx")
	end
end)

test("poseAt: reduced motion has no idle; low amplitude is smaller; a kick blends in and out without a jump", function()
	local idle, fire = clipsOf("L01")
	local p = Body.newPose()
	local mr = Body.mode("Reduced", false)
	Body.poseAt(idle, nil, nil, mr, 1.3, 0, p)
	expect(p.py == 0 and p.sy == 1 and p.qw == 1, "reduced: rest pose")
	local pf, pl = Body.newPose(), Body.newPose()
	Body.poseAt(idle, nil, nil, Body.mode("Full", false), idle.Duration / 2, 0, pf)
	Body.poseAt(idle, nil, nil, Body.mode("Low", false), idle.Duration / 2, 0, pl)
	expect(pf.py > 0.05 and pl.py < pf.py, "idle lift peaks mid-loop, Low is smaller")
	-- fire at t0: frames either side of the clip ends are close to the plain idle pose (continuous)
	local m = Body.mode("Full", false)
	local dur = A.duration(fire)
	local prev, maxStep = nil, 0
	for i = 0, 100 do
		local t = 5 + (dur + 0.2) * i / 100
		Body.poseAt(idle, fire, 5.05, m, t, 0, p)
		if prev then
			maxStep = math.max(maxStep, math.abs(p.py - prev.py), math.abs(p.sy - prev.sy))
		end
		prev = { py = p.py, sy = p.sy }
	end
	expect(maxStep < 0.08, "no jump across the kick, max step " .. maxStep)
	local before, after = Body.newPose(), Body.newPose()
	Body.poseAt(idle, nil, nil, m, 5.0, 0, before)
	Body.poseAt(idle, fire, 5.05, m, 5.0, 0, after)
	expectNear(before.py, after.py, 1e-6, "before the kick starts the pose is the idle")
end)

test("compose: positions add, scales multiply, rotations multiply, nil samples are the identity", function()
	local a = A.sample({ Fps = 1, Frames = 1, Tracks = { die = { Pos = { 0, 1, 0 }, Scale = { 1, 2, 1 } } } }, "die", 0)
	local b =
		A.sample({ Fps = 1, Frames = 1, Tracks = { die = { Pos = { 0, 0.5, 0 }, Scale = { 1, 3, 1 } } } }, "die", 0)
	local out = Body.newPose()
	Body.compose(a, b, 1, 1, 1, out)
	expectNear(out.py, 1.5, 1e-6, "pos")
	expectNear(out.sy, 6, 1e-6, "scale")
	Body.compose(nil, nil, 1, 1, 1, out)
	expect(out.py == 0 and out.sy == 1 and out.qw == 1, "identity")
	Body.compose(a, nil, 1, 0, 0.5, out)
	expectNear(out.py, 0.5, 1e-6, "amp")
end)

test("axisScale: an axis-aligned part squashes along the matching anchor axis", function()
	expectNear(Body.axisScale({ 1, 0, 0 }, 2, 3, 4), 2, 1e-6, "x")
	expectNear(Body.axisScale({ 0, 1, 0 }, 2, 3, 4), 3, 1e-6, "swapped axis")
end)

test("interval: LOD by distance", function()
	expectEq(Body.interval(60, 10), 1 / 60, "near")
	expectEq(Body.interval(60, 100), 3 / 60, "mid")
	expectEq(Body.interval(60, 200), nil, "far")
end)
