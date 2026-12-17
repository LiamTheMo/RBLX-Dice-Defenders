-- Ornament data + player (docs/DICE_ORNAMENTS.md): validator limits, the OrnGlow rarity rule, pure pose / envelope math,
-- reduced-motion and phone reduction, attach bookkeeping without an asset. NOT covered (Studio): real models, Heartbeat loop, culling.

local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local Data = require(Dice.OrnamentData)
local Player = require(Dice.OrnamentPlayer)
local Model = require(game:GetService("ServerScriptService").Server.Services.DiceModelService)

-- Sample entries shaped like the W1 brief of C03 (frost-hammer charm, rear-right, 1.1 stud) and an Epic orbiting object.
local function sample(extra)
	local s = {
		model = "C03_orn",
		size = 1.1,
		tris = 280,
		offset = { x = 1.5, y = 4.2, z = 1.5 },
		tilt = { x = 0, y = 0, z = 25 },
		bob = { amp = 0.08, period = 3.2 },
		glow = { "Mauler_OrnGlow" },
		baked = { main = "#C0D2E9", trim = "#455673", glow = "#FFFFFF" },
		kicks = { recoil = { lift = 0.15, pitch = 4, ms = 400 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}
	for k, v in extra or {} do
		s[k] = v
	end
	return s
end

local function bad(id, spec, needle)
	local errs = Data.validate(id, spec)
	for _, e in errs do
		if e:find(needle, 1, true) then
			return true
		end
	end
	return false
end

test("a W1-style spec validates", function()
	expectEq(#Data.validate("C03", sample()), 0, "C03 sample valid")
	local e = sample({
		model = "E02_orn",
		offset = { x = 1.6, y = 4.2, z = 1.6 },
		orbit = { radius = 0.25, period = 6 },
		spin = 90,
		sway = { deg = 8, period = 4 },
	})
	expectEq(#Data.validate("E02", e), 0, "Epic orbit and spin valid")
end)

test("validator rejects overhang, missing fields, oversize", function()
	expect(
		bad("C03", sample({ offset = { x = 1.0, y = 4.2, z = 1.0 } }), "central"),
		"inside the clear square is rejected"
	)
	expect(bad("C03", sample({ offset = { x = 2.4, y = 4.2, z = 0 } }), "beyond"), "centre past 1.7 rejected")
	local limit = Data.MAX_OVERHANG -- the other limits keep real specs under 0.7: tighten to prove the check fires
	Data.MAX_OVERHANG = 0.2
	expect(
		bad("C03", sample({ size = 1.2, offset = { x = 1.7, y = 4.2, z = 1.7 } }), "overhang"),
		"overhang over the limit rejected"
	)
	Data.MAX_OVERHANG = limit
	expect(bad("C03", sample({ size = 1.5 }), "size"), "oversize rejected")
	expect(bad("C03", sample({ tris = 400 }), "tris"), "tris budget")
	-- Legendary and above: the briefs allow an envelope of 1.8 studs and 800 tris
	expect(bad("E02", sample({ model = "E02_orn", size = 1.5 }), "size"), "Epic keeps the 1.2 size cap")
	expect(bad("E02", sample({ model = "E02_orn", tris = 380 }), "tris"), "Epic keeps the 300 tris cap")
	for _, id in { "L02", "M01", "S03" } do
		local big = sample({ model = id .. "_orn", size = 1.52, tris = 380, offset = { x = 1.5, y = 4.0, z = 1.5 } })
		expectEq(#Data.validate(id, big), 0, id .. " accepts 1.52 studs and 380 tris")
		expect(bad(id, sample({ model = id .. "_orn", size = 1.9 }), "size"), id .. " refuses over 1.8 studs")
		expect(bad(id, sample({ model = id .. "_orn", tris = 900 }), "tris"), id .. " refuses over 800 tris")
	end
	expect(bad("C03", sample({ offset = { x = 1.5, y = 2.5, z = 1.5 } }), "hover"), "too low rejected")
	expect(bad("C03", sample({ offset = { x = 1.5, y = 4.6, z = 1.5 } }), "hover"), "too high rejected")
	expect(bad("C03", sample({ model = "C04_orn" }), "model"), "model name must match id")
	for _, field in { "offset", "bob", "glow", "baked" } do
		expect(bad("C03", sample({ [field] = false }), field), "missing " .. field)
	end
	expect(bad("C03", sample({ glow = { "Mauler_Orn" } }), "OrnGlow"), "glow parts end in OrnGlow")
	expect(bad("C03", sample({ baked = { main = "red", trim = "#000000", glow = "#ffffff" } }), "baked"), "hex colours")
	expect(bad("Z99", sample(), "rarity"), "unknown rarity")
	expect(bad("C03", "x", "table"), "non-table")
	expect(bad("C03", sample({ spin = 90 }), "spin"), "Common spin limited")
	expect(bad("C03", sample({ orbit = { radius = 0.2, period = 5 } }), "orbit"), "Common has no orbit")
end)

test("OrnGlow stays dull on Common/Rare and glows on Epic+", function()
	for id, want in { C03 = false, R01 = false, E01 = true, L01 = true, M01 = true, S03 = true } do
		expectEq(Model.IsNeon(id, "OrnGlow"), want, id .. " OrnGlow neon")
		expectEq(Data.neonGlow(id), want, id .. " data rule")
	end
	expect(not Model.IsNeon("E01", "OrnTrim") and not Model.IsNeon("E01", "Orn"), "Orn and OrnTrim never glow")
	expect(Model.IsNeon("E01", "Gem") and not Model.IsNeon("C01", "Gem"), "existing rules unchanged")
end)

test("pose math: bob, orbit, spin, sway are periodic and bounded", function()
	local spec = sample({ orbit = { radius = 0.2, period = 4 }, spin = 30, sway = { deg = 6, period = 2 } })
	local m = Data.motion(spec, "Full", false)
	local p0, p1 = Player.pose(spec, m, 0, 0), Player.pose(spec, m, 3.2, 0)
	expectNear(p0.y, 4.2, 1e-6, "bob starts at the hover height")
	expectNear(p1.y, 4.2, 1e-6, "bob period returns to the start")
	local q = Player.pose(spec, m, 0.8, 0) -- quarter bob period: peak
	expectNear(q.y, 4.28, 1e-6, "bob peak = amp")
	local o = Player.pose(spec, m, 1, 0) -- quarter orbit period
	expectNear(o.x, 1.5, 1e-6, "orbit x quarter turn")
	expectNear(o.z, 1.7, 1e-6, "orbit z quarter turn")
	expectNear(Player.pose(spec, m, 2, 0).yaw, 60, 1e-6, "spin deg/s")
	expectNear(Player.pose(spec, m, 0, 0).roll, 25, 1e-6, "sway adds to the tilt roll")
	for t = 0, 20, 0.7 do
		local p = Player.pose(spec, m, t, 0.3)
		expect(math.abs(p.y - 4.2) <= 0.08 + 1e-9 and math.abs(p.x - 1.5) <= 0.2 + 1e-9, "stays within amp and radius")
	end
end)

test("phone and reduced motion reduction", function()
	local spec = sample({ orbit = { radius = 0.2, period = 4 }, spin = 30, sway = { deg = 6, period = 2 } })
	local low = Data.motion(spec, "Low", false)
	expect(
		low.orbit == 0
			and low.swayDeg == 0
			and low.bob == 0.04
			and low.spin == 15
			and low.rate < Data.motion(spec, "Full").rate,
		"Low trims"
	)
	local still = Data.motion(spec, "Reduced", false)
	expect(still.bob == 0 and still.spin == 0 and still.rate == 0 and not still.kicks, "Reduced is static")
	expect(not Data.motion(spec, "Low", true).kicks, "phone with reduced motion is static")
	local p = Player.pose(spec, still, 5, 0.5)
	expect(p.x == 1.5 and p.y == 4.2 and p.yaw == 0, "static pose is the offset")
end)

test("event envelopes and LOD", function()
	expect(Player.recoilEnv(0) == 0 and Player.recoilEnv(1) == 0 and Player.recoilEnv(0.3) > 0, "recoil settles")
	expect(Player.castEnv(0.5) == 1 and Player.castEnv(-1) == 0 and Player.castEnv(2) == 0, "cast pulse")
	expect(
		Player.interval(60, 10) == 1 / 60 and Player.interval(60, 100) == 3 / 60 and Player.interval(60, 200) == nil,
		"distance LOD"
	)
	expect(Player.interval(0, 1) == nil, "static never ticks")
end)

test("attach bookkeeping without an asset", function()
	Player._lookup = function()
		return nil
	end
	local fake = { Size = { X = 4 } }
	expect(not Player.Attach(fake, "C03"), "no data entry: false")
	Data._set("C03", sample())
	expect(Data.get("C03") ~= nil and table.find(Data.ids(), "C03") ~= nil, "entry registered")
	expect(not Player.Attach(fake, "C03") and Player.Count() == 0, "asset not loaded: false, nothing live")
	Player.Detach(fake)
	Player.Recoil(fake)
	Player.Cast(fake, 3)
	Player.SetGlow(fake, 1)
	expect(Player.Count() == 0 and not Player.Has(fake), "hooks are no-ops for a die without an ornament")
	Data._set("C03", nil)
	Player.Clear()
	expectEq(#Data.validateAll(), 0, "production table valid")
end)
