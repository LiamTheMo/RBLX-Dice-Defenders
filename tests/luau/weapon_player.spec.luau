-- Shared/WeaponPlayer: swing cooldown, tap detection, blend weights, clip sampling, and the baked WeaponAnims clips
-- (data shape and idle == first/last attack pose). NOT covered (Studio): the Motor6D writes and the replicated swing.

local Shared = game:GetService("ReplicatedStorage").Shared
local WeaponPlayer = require(Shared.WeaponPlayer)
local Weapons = require(Shared.Weapons)

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

test("CanSwing: waits for the longer of cooldown and clip, never mid-swing", function()
	expect(WeaponPlayer.CanSwing(5, nil, 0.8, 0.8), "first swing")
	expect(not WeaponPlayer.CanSwing(5.5, 5, 0.8, 0.8), "inside the cooldown")
	expect(WeaponPlayer.CanSwing(5.9, 5, 0.8, 0.8), "cooldown over")
	expect(not WeaponPlayer.CanSwing(5.6, 5, 0.1, 0.8), "clip still playing")
	expect(WeaponPlayer.ServerAccepts(1, nil, 0.8), "server first")
	expect(not WeaponPlayer.ServerAccepts(1.2, 1, 0.8), "server too early")
	expect(WeaponPlayer.ServerAccepts(1.7, 1, 0.8), "server within slack of the cooldown")
end)

test("ScaledSeconds: 2x room halves every swing timing, 1 and bad values leave it", function()
	expect(near(WeaponPlayer.ScaledSeconds(0.8, 2), 0.4), "halved")
	expect(near(WeaponPlayer.ScaledSeconds(0.8, 1), 0.8), "1x")
	expect(near(WeaponPlayer.ScaledSeconds(0.8, 0), 0.8), "mult 0 is ignored")
	-- a legit 2x client (cooldown / 2) passes the server's 2x check but not the 1x one
	expect(WeaponPlayer.ServerAccepts(1.4, 1, WeaponPlayer.ScaledSeconds(0.8, 2)), "2x accepted")
	expect(not WeaponPlayer.ServerAccepts(1.4, 1, 0.8), "same gap at 1x is spam")
	expect(not WeaponPlayer.ServerAccepts(1.2, 1, WeaponPlayer.ScaledSeconds(0.8, 2)), "faster than 2x still rejected")
end)

test("IsTap: short and still", function()
	expect(WeaponPlayer.IsTap(3, 4, 0.2), "a tap")
	expect(not WeaponPlayer.IsTap(30, 0, 0.2), "a drag")
	expect(not WeaponPlayer.IsTap(0, 0, 0.6), "a hold")
end)

test("Weight: ramps in 0.12 s, holds 1, ramps out 0.25 s, then nil", function()
	expectEq(WeaponPlayer.Weight(0.8, -0.1), nil, "before")
	expect(near(WeaponPlayer.Weight(0.8, 0.06) :: number, 0.5), "half way in")
	expectEq(WeaponPlayer.Weight(0.8, 0.4), 1, "holding")
	expect(near(WeaponPlayer.Weight(0.8, 0.925) :: number, 0.5), "half way out")
	expectEq(WeaponPlayer.Weight(0.8, 1.1), nil, "after")
	expectEq(WeaponPlayer.FadeIn(0), 0, "fade start")
	expectEq(WeaponPlayer.FadeIn(1), 1, "fade end")
end)

test("Sample: lerps, wraps a loop, clamps a one-shot, shortest-path quaternion", function()
	local data = { 0, 0, 0, 0, 0, 0, 1, 2, 4, 6, 0, 0, 0, 1 } -- two frames, identity rotation
	local px, py, pz, _, _, _, qw = WeaponPlayer.Sample(data, 1, false, 0.5)
	expect(near(px, 1) and near(py, 2) and near(pz, 3) and near(qw, 1), "mid frame")
	px = WeaponPlayer.Sample(data, 1, false, 9)
	expect(near(px, 2), "one-shot clamps to the last frame")
	px = WeaponPlayer.Sample(data, 2, true, 2.5) -- loop of 2 samples: frame 2.5 == 0.5
	expect(near(px, 1), "loop wraps")
	local flip = { 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, -1 } -- the same rotation with the opposite sign
	local _, _, _, _, _, _, w = WeaponPlayer.Sample(flip, 1, false, 0.5)
	expect(near(math.abs(w), 1), "no collapse through the antipode")
	local _, _, _, x, y, z, ww = WeaponPlayer.Sample({ 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0 }, 1, false, 0.5)
	expect(near(x * x + y * y + z * z + ww * ww, 1), "unit quaternion")
end)

test("Resolve: both generated layouts", function()
	local a, b = { Frames = 1 }, { Frames = 2 }
	local i, s = WeaponPlayer.Resolve({ Idle = a, Swing = b }, "BatIdle", "BatSwing")
	expect(i == a and s == b, "top-level Idle / Swing")
	i, s = WeaponPlayer.Resolve({ Clips = { IcicleIdle = a, IcicleStab = b } }, "IcicleIdle", "IcicleStab")
	expect(i == a and s == b, "nested Clips")
	i, s = WeaponPlayer.Resolve(nil, "x", "y")
	expect(i == nil and s == nil, "bad module")
end)

local MODULES = { WoodenBat = Shared.WeaponAnims.WoodenBat_Anim, Icicle = Shared.WeaponAnims.Icicle_Anim }

for id, module in MODULES do
	test(id .. " clips: shape, length per frame, one-shot ends on the idle pose", function()
		local data = Weapons.ById[id]
		local idle, attack = WeaponPlayer.Resolve(require(module), data.IdleClip, data.AttackClip)
		expect(idle ~= nil and attack ~= nil, "both clips found")
		local i, a = idle :: WeaponPlayer.Clip, attack :: WeaponPlayer.Clip
		expect(i.Loop and not a.Loop, "idle loops, attack does not")
		expect(near(WeaponPlayer.Seconds(a, data.Fps), data.Cooldown, 0.05), "attack length matches the cooldown")
		for name, arr in i.Joints do
			expectEq(#arr, i.Frames * 7, id .. " idle " .. name)
		end
		for name, arr in a.Joints do
			expectEq(#arr, (a.Frames + 1) * 7, id .. " attack " .. name)
			expect(i.Joints[name] ~= nil, id .. " attack joint also in idle: " .. name)
			-- first attack sample == idle frame 0 (quaternion sign-insensitive)
			local ix, iy, iz = WeaponPlayer.Sample(i.Joints[name], i.Frames, true, 0)
			local ax, ay, az = WeaponPlayer.Sample(arr, a.Frames, false, 0)
			expect(
				near(ix, ax, 0.01) and near(iy, ay, 0.01) and near(iz, az, 0.01),
				id .. " " .. name .. " starts at idle"
			)
		end
		for _, joint in { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder" } do
			expect(i.Joints[joint] ~= nil, id .. " keys " .. joint)
		end
		expect(i.Joints["Left Hip"] == nil and i.Joints["Right Hip"] == nil, "upper body only")
	end)
end

test("the bat clips drive the weapon's own WeaponGrip joint", function()
	local bat = require(MODULES.WoodenBat)
	expect(bat.Idle.Joints.Grip ~= nil and bat.Swing.Joints.Grip ~= nil, "Grip channel")
end)
