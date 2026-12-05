-- Dice VFX baked-clip sampler (FxAnimLogic, pure): dense lerp, quaternion nlerp, held tracks, events, loop, done.
-- Not covered (needs Studio): FxAnimPlayer pooled MeshParts, the shared Heartbeat, Pause / Seek on real parts.
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local A = require(Dice.FxAnimLogic)

-- 4 frames at 10 fps: pos x 0,1,2,3 ; scale 1..4 ; alpha 0,1/3,2/3,1 ; a few unit quaternions
local function clip(extra)
	local s = math.sqrt(0.5)
	local c = {
		Fps = 10,
		Frames = 4,
		Events = { spawn = 0, impact = 2 },
		Tracks = {
			a = {
				Pos = { 0, 0, 0, 1, 0, 0, 2, 0, 0, 3, 0, 0 },
				Scale = { 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4 },
				Alpha = { 0, 1 / 3, 2 / 3, 1 },
				Rot = { 0, 0, 0, 1, s, 0, 0, s, 0, 0, s, s, 0, 0, 1, 0 },
			},
			held = {},
		},
	}
	for k, v in extra or {} do
		c[k] = v
	end
	return c
end

test("validate accepts a dense clip and rejects wrong lengths", function()
	expect(A.validate(clip()) == nil, "valid")
	local bad = clip()
	bad.Tracks.a.Alpha = { 0, 1 }
	expect(A.validate(bad) ~= nil, "short alpha")
	bad = clip({ Fps = 0 })
	expect(A.validate(bad) ~= nil, "fps 0")
end)

test("frames are hit exactly, between frames lerp", function()
	local c = clip()
	local s = A.sample(c, "a", 0.1)
	expectNear(s.px, 1, 1e-9, "frame 1 pos")
	expectNear(s.sx, 2, 1e-9, "frame 1 scale")
	expectNear(s.alpha, 1 / 3, 1e-9, "frame 1 alpha")
	s = A.sample(c, "a", 0.15)
	expectNear(s.px, 1.5, 1e-9, "half way pos")
	expectNear(s.sy, 2.5, 1e-9, "half way scale")
	expectNear(s.alpha, 0.5, 1e-9, "half way alpha")
end)

test("clamps outside the clip; duration = frames / fps; done", function()
	local c = clip()
	expectNear(A.sample(c, "a", -5).px, 0, 1e-9, "before start")
	expectNear(A.sample(c, "a", 99).px, 3, 1e-9, "after end holds last frame")
	expectNear(A.duration(c), 0.4, 1e-9, "duration")
	expectNear(A.duration(clip({ Duration = 0.5 })), 0.5, 1e-9, "explicit duration")
	expect(not A.done(c, 0.39), "not done")
	expect(A.done(c, 0.4), "done")
	expect(not A.done(clip({ Loop = true }), 100), "a loop never finishes")
end)

test("rotation nlerp stays unit length and takes the short arc", function()
	local s = A.sample(clip(), "a", 0.05)
	expectNear(s.qx * s.qx + s.qy * s.qy + s.qz * s.qz + s.qw * s.qw, 1, 1e-9, "unit")
	-- q and -q are the same rotation: the mid sample must not collapse toward zero
	local flip = { Fps = 10, Frames = 2, Tracks = { r = { Rot = { 0, 0, 0, 1, 0, 0, 0, -1 } } } }
	local m = A.sample(flip, "r", 0.05)
	expectNear(math.abs(m.qw), 1, 1e-9, "same rotation stays identity")
end)

test("omitted channels are held at their defaults", function()
	local s = A.sample(clip(), "held", 0.2)
	expectEq(s.px + s.py + s.pz, 0, "pos 0")
	expectEq(s.qw, 1, "identity rot")
	expectEq(s.sx * s.sy * s.sz, 1, "scale 1")
	expectEq(s.alpha, 1, "alpha 1")
end)

test("reused output table, unknown track errors", function()
	local c = clip()
	local out = A.sample(c, "a", 0)
	local again = A.sample(c, "a", 0.3, out)
	expect(out == again, "same table reused")
	expectNear(out.px, 3, 1e-9, "updated in place")
	expect(not pcall(A.sample, c, "nope", 0), "unknown track")
end)

test("events fire once, in order, in (t0, t1]", function()
	local c = clip({ Events = { b = 2, a = 2, first = 0, last = 3 } })
	expectEq(table.concat(A.events(c, -1, 0.05), ","), "first", "frame 0 event on the first call")
	expectEq(table.concat(A.events(c, 0.05, 0.25), ","), "a,b", "same-time events sorted by name")
	expectEq(#A.events(c, 0.2, 0.25), 0, "t0 is exclusive")
	expectEq(table.concat(A.events(c, 0.25, 9), ","), "last", "rest")
end)

test("looping clips wrap samples and report events across the wrap", function()
	local c = clip({ Loop = true, Events = { tick = 1 } })
	expectNear(A.sample(c, "a", 0.4).px, 0, 1e-9, "wraps to frame 0")
	expectNear(A.sample(c, "a", 0.35).px, 1.5, 1e-9, "lerps last -> first (3 -> 0)")
	expectEq(#A.events(c, 0.05, 0.35), 1, "one tick in the first cycle")
	expectEq(#A.events(c, 0.05, 0.75), 2, "two ticks over two cycles")
end)
