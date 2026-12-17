-- Flash step pure core: travel clamp, ease, direction, cooldown, spring, FOV envelope.

local L = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.FlashStepLogic)

test("travel clamps to the obstacle and the wanted distance", function()
	expectEq(L.Travel(20, nil), 20, "clear")
	expectEq(L.Travel(20, 100), 20, "far wall")
	expectEq(L.Travel(20, 10, 1.5), 8.5, "wall at 10")
	expectEq(L.Travel(20, 1, 1.5), 0, "wall inside margin")
	expectEq(L.Travel(20, 0 / 0), 20, "NaN obstacle ignored")
	expectEq(L.Travel(0 / 0, nil), 0, "NaN wanted")
	expectEq(L.Travel(-5, nil), 0, "negative wanted")
end)

test("ease is monotonic 0..1", function()
	expectEq(L.EaseOut(0), 0, "start")
	expectEq(L.EaseOut(1), 1, "end")
	expectEq(L.EaseOut(5), 1, "clamped")
	expectEq(L.EaseOut(0 / 0), 0, "NaN")
	local prev = 0
	for i = 1, 20 do
		local e = L.EaseOut(i / 20)
		expect(e >= prev, "monotonic")
		prev = e
	end
	expect(L.EaseOut(0.5) > 0.5, "ease-out is front loaded")
end)

test("direction prefers input then facing", function()
	local d = L.Direction(Vector3.new(0, 0, -2), Vector3.new(1, 0, 0))
	expectEq(d.Z, -1, "input wins")
	local f = L.Direction(Vector3.new(0, 0, 0), Vector3.new(0, 0.5, 3))
	expectEq(f.Z, 1, "facing, flattened")
	expectEq(L.Direction(Vector3.new(0, 1, 0), Vector3.new(0, 1, 0)), nil, "vertical only")
end)

test("cooldown ready and fill", function()
	expect(L.Ready(0, nil), "never used")
	expect(not L.Ready(1, 0, 2.5), "cooling")
	expect(L.Ready(2.5, 0, 2.5), "exactly ready")
	expectEq(L.Fill(0, nil), 1, "no last = full")
	expectEq(L.Fill(1.25, 0, 2.5), 0.5, "half")
	expectEq(L.Fill(99, 0, 2.5), 1, "clamped")
end)

test("spring converges without overshoot and survives big dt", function()
	local x, v = 0, 0
	for _ = 1, 120 do
		x, v = L.Spring(x, v, 6, 1 / 60)
		expect(x <= 6.0001, "no overshoot")
	end
	expect(math.abs(x - 6) < 0.01, "settled")
	local bx, bv = L.Spring(0, 0, 6, 5)
	expect(bx == bx and bv == bv and bx <= 6.0001, "huge dt clamped")
end)

test("fov envelope is 0 at the ends and 1 at the peak", function()
	expectEq(L.FovEnvelope(0), 0, "start")
	expect(math.abs(L.FovEnvelope(0.3) - 1) < 1e-9, "peak")
	expect(math.abs(L.FovEnvelope(1)) < 1e-9, "end")
end)
