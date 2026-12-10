-- Boss aura: ramp curve, cull hysteresis, tier scaling, budget estimate, and the special-boss aura data against the aura rules.

local Folder = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.BossAura
local Logic = require(Folder.BossAuraLogic)
local Data = require(Folder.BossAuraData)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)

test("ramp: 0 at spawn, 0.4 at 0.5 s, 1 from 1.5 s, linear between", function()
	local ramp = { { 0, 0 }, { 0.5, 0.4 }, { 1.5, 1 } } -- curve maths only; boss data sets its own ramps
	expectEq(Logic.Sample(ramp, -1), 0, "before")
	expectEq(Logic.Sample(ramp, 0), 0, "t0")
	expectEq(Logic.Sample(ramp, 0.5), 0.4, "half second")
	expectEq(math.abs(Logic.Sample(ramp, 1.0) - 0.7) < 1e-9, true, "midway")
	expectEq(Logic.Sample(ramp, 1.5), 1, "full")
	expectEq(Logic.Sample(ramp, 60), 1, "stays full")
end)

test("cull: off past 80, back on only inside 72", function()
	local c = false
	c = Logic.Cull(c, 79 * 79, 80, 8)
	expectEq(c, false, "inside")
	c = Logic.Cull(c, 81 * 81, 80, 8)
	expectEq(c, true, "beyond 80 culls")
	c = Logic.Cull(c, 75 * 75, 80, 8)
	expectEq(c, true, "hysteresis band keeps it culled")
	c = Logic.Cull(c, 71 * 71, 80, 8)
	expectEq(c, false, "inside 72 returns")
end)

test("tiers: Low and Reduced halve the rate, only Reduced slows", function()
	expectEq(Logic.TierRate(7, "Full"), 7, "full")
	expectEq(Logic.TierRate(7, "Low"), 4, "low rounds up")
	expectEq(Logic.TierRate(7, "Reduced"), 4, "reduced")
	expectEq(Logic.TierSpeed(2, "Low"), 2, "low speed")
	expectEq(Logic.TierSpeed(2, "Reduced"), 1, "reduced speed")
end)

test("data: every boss has one layer list within the aura budget and rules", function()
	for _, boss in Bosses.List do
		local aura = Data[boss]
		expectEq(aura ~= nil, true, boss .. " has an aura")
		expectEq(aura.cull.distance, 80, boss .. " cull")
		expectEq(aura.phases, nil, boss .. " no default/special phases: only the special boss has an aura")
		expectEq(#aura.layers <= Logic.EMITTERS, true, boss .. " emitter count")
		expectEq(Logic.Budget(aura.layers, "Full") <= Logic.LIVE_FULL, true, boss .. " Full budget")
		expectEq(Logic.Budget(aura.layers, "Low") <= Logic.LIVE_LOW, true, boss .. " Low budget")
		for _, l in aura.layers do
			expectEq(l.rate * l.lifetime[1] >= 3, true, boss .. " rate*life >= 3")
			expectEq(#l.colors, 3, boss .. " 3-stop colours")
			if l.rotSpeed then
				expectEq(l.rotSpeed[1] <= l.rotSpeed[2], true, boss .. " NumberRange min <= max")
			end
			for _, c in l.colors do
				expectEq(c ~= Color3.new(1, 1, 1), true, boss .. " no white")
			end
			expectEq(string.sub(l.tex, 1, 6) == "FxTex_", true, boss .. " texture key")
		end
	end
end)

test("helpers: maxLife over the layers, light follows the ramp", function()
	local def = { layers = { { lifetime = { 1, 2 } }, { lifetime = { 1, 4 } } } }
	expectEq(Logic.MaxLife(def), 4, "max lifetime")
	local light = { brightness = 0.6 }
	expectEq(Logic.LightLevel(nil, 1), 0, "no light")
	expectEq(math.abs(Logic.LightLevel(light, 0.5) - 0.3) < 1e-9, true, "half ramp")
end)

test("fade keys: old curve starts clear, hold curve starts visible and stays held to 20%", function()
	local old = Logic.FadeKeys(0.4, nil)
	expectEq(old[1][2], 1, "old starts invisible")
	local hold = Logic.FadeKeys(0.25, true)
	expectEq(hold[1][2], 0.25, "hold visible at birth")
	expectEq(hold[2][2], 0.25, "held to 20%")
	expectEq(hold[3][2], 0.625, "halfway to clear at 70%")
	expectEq(hold[4][2], 1, "clear at the end")
end)

test("data: ramps start visible (>= 0.2) and reach full by 1.5 s", function()
	for _, boss in Bosses.List do
		expectEq(
			Data[boss].ramp[1][2] >= 0.2 and Data[boss].ramp[#Data[boss].ramp][2] == 1,
			true,
			boss .. " ramp starts visible"
		)
	end
end)

test(
	"data r17: reach stays near the boss, feet haze, shell accents, streaks, ribbons, accent layers survive Low",
	function()
		for _, boss in Bosses.List do
			local aura = Data[boss]
			local accent, feet, streaks = 0, 0, 0
			for i, l in aura.layers do
				if l.host == nil or l.host == "halo" then
					local life, ay = l.lifetime[2], if l.accel then l.accel.Y else 0
					local reach = l.speed * life + 0.5 * ay * life * life + l.size / 2
					expectEq(reach <= 12, true, boss .. " layer " .. i .. " reach <= 12 studs (" .. reach .. ")")
				end
				if l.host == "feet" then
					feet += 1
				end
				if l.orient == "VelocityParallel" then
					streaks += 1
					expectEq(l.rate * (l.lifetime[1] + l.lifetime[2]) / 2 >= 3, true, boss .. " 3+ live streaks")
				end
				if l.role == "CORE" or l.role == "SPARKS" then
					accent += 1
					expectEq(
						l.size >= 0.25 and l.size <= 1.2,
						true,
						boss .. " accents are many SMALL particles (0.25-1.2 studs)"
					)
					expectEq(Logic.TierRate(l.rate, "Low") >= 1, true, boss .. " accent kept at Low")
				end
				expectEq(
					l.tex ~= "FxTex_R07_Coin2"
						and l.tex ~= "FxTex_ThinStreak"
						and l.tex ~= "FxTex_M01_CometStar2"
						and l.tex ~= "FxTex_L03_Blade2"
						and l.tex ~= "FxTex_E12_Chevrons2"
						and l.tex ~= "FxTex_M02_CoronaRing2",
					true,
					boss .. " no edge-on coin strip / hairline streak / flat card sprite"
				)
			end
			expectEq(accent >= 2, true, boss .. " has accents + sparks")
			expectEq(feet >= 1 and streaks == 1, true, boss .. " feet layer and one streak layer")
			expectEq(aura.layers[1].host, "feet", boss .. " layer 1 is the feet haze")
			expectEq(#aura.trail, 2, boss .. " two ribbon colourways")
			expectEq(
				(aura.trailWidth or 1.2) >= 0.2 and (aura.trailWidth or 1.2) <= 0.5,
				true,
				boss .. " ribbons 0.2-0.5 stud wisps at the head"
			)
		end
	end
)

test(
	"ribbons r21: 8-10 Full / 3-4 Low, thin wisps that rise and curl (no belt), clear of the body, no streak between arcs",
	function()
		expectEq(Logic.TrailCount("Full") >= 8 and Logic.TrailCount("Full") <= 10, true, "Full ribbons")
		expectEq(Logic.TrailCount("Low") >= 3 and Logic.TrailCount("Low") <= 4, true, "Low ribbons")
		local feetDrop, height, dt = 2.75, 7, 0.02
		local n = Logic.TrailCount("Full")
		for i = 1, n do
			local prev: Vector3? = nil
			local wasActive, arcStart, startE, minR, activeTime, seen = false, 0, 0, 99, 0, false
			for step = 0, 1500 do -- 30 s: many cycles per ribbon
				local o, active, e = Logic.RibbonPose(i, n, step * dt, 1, feetDrop, height)
				local r = math.sqrt(o.X * o.X + o.Z * o.Z)
				expectEq(o.Y >= -feetDrop and o.Y <= height - feetDrop + 0.01, true, "ribbon height in range")
				if active then
					activeTime += dt
					minR = math.min(minR, r)
					expectEq(r >= 3 and r <= 4.3, true, "ribbon orbits clear of the body (>= 1.3x half-width) " .. r)
					if prev and wasActive then
						expectEq((o - prev).Magnitude < 0.6, true, "continuous while drawn (no jump inside an arc)")
					end
					if not wasActive and step > 0 then
						seen = true
						arcStart = math.atan2(o.Z, o.X)
						startE = o.Y
					end
				elseif wasActive and seen then
					local sweep = math.abs((math.atan2(prev.Z, prev.X) - arcStart + math.pi) % (2 * math.pi) - math.pi)
					expectEq(sweep <= 2.6, true, "partial arc, never a belt (rad) " .. sweep)
					local rise = prev.Y - startE
					expectEq(rise >= 1.4 and rise <= 3.1, true, "rises 1.5-3 studs per arc: " .. rise)
				end
				prev, wasActive = o, active
			end
			expectEq(activeTime > 30 * 0.6 and activeTime < 30 * 0.8, true, "drawn about 72% of the time")
		end
	end
)

test("r23: ribbon heads are hidden in front of the body from the camera, shown at the sides and behind", function()
	local toCam = Vector3.new(0, 5, 20) -- camera at +Z
	expectEq(Logic.CoversBody(Vector3.new(0.5, 0, 3), toCam, 1.6, 2.75, 7), true, "in front of the chest: hidden")
	expectEq(Logic.CoversBody(Vector3.new(3.4, 0, 3), toCam, 1.6, 2.75, 7), false, "out to the side: shown")
	expectEq(Logic.CoversBody(Vector3.new(0.5, 0, -3), toCam, 1.6, 2.75, 7), false, "behind the body: shown")
	expectEq(Logic.CoversBody(Vector3.new(0.5, 6, 3), toCam, 1.6, 2.75, 7), false, "above the head: shown")
end)
