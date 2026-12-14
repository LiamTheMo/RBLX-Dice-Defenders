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
		expectEq(#aura.layers + #aura.streams <= Logic.EMITTERS, true, boss .. " emitter count (layers + streams)")
		expectEq(Logic.BossBudget(aura, "Full") <= Logic.LIVE_FULL, true, boss .. " Full budget")
		expectEq(Logic.BossBudget(aura, "Low") <= Logic.LIVE_LOW, true, boss .. " Low budget")
		for _, l in table.move(aura.streams, 1, #aura.streams, #aura.layers + 1, table.clone(aura.layers)) do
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
	"data r25: reach stays near the boss, feet haze, shell accents, smoke streams, thin core trails, accent layers survive Low",
	function()
		for _, boss in Bosses.List do
			local aura = Data[boss]
			local accent, feet = 0, 0
			for i, l in aura.layers do
				if l.host == nil or l.host == "halo" then
					local life, ay = l.lifetime[2], if l.accel then l.accel.Y else 0
					local reach = l.speed * life + 0.5 * ay * life * life + l.size / 2
					expectEq(reach <= 12, true, boss .. " layer " .. i .. " reach <= 12 studs (" .. reach .. ")")
				end
				if l.host == "feet" or l.host == "point" then
					feet += 1
				end
				expectEq(
					l.orient ~= "VelocityParallel" or (l.tex == "FxTex_Streak" and l.size <= 1),
					true,
					boss .. " no needle streak layers (only short soft streaks)"
				)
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
			expectEq(feet >= 1, true, boss .. " feet haze ring")
			expectEq(
				#aura.streams >= Logic.STREAMS_LOW and #aura.streams <= Logic.STREAMS_FULL,
				true,
				boss .. " smoke streams (GoblinKing gives 2 slots to the base mist + glow disc)"
			)
			for _, s in aura.streams do
				expectEq(s.space, "world", boss .. " stream emitter is world space (leaves the band behind)")
				expectEq(
					s.size >= 1.2 and s.size <= 1.5 and s.lifetime[2] <= 1.8 and s.rate <= 5,
					true,
					boss .. " stream mist small, low rate, short-lived"
				)
			end
			expectEq(
				aura.layers[1].host == "feet" or aura.layers[1].host == "point",
				true,
				boss .. " layer 1 is the floor haze / ring"
			)
			expectEq(#aura.trail, 2, boss .. " two core-line colourways")
			expectEq(
				(aura.coreWidth or 0.3) >= 0.28 and (aura.coreWidth or 0.3) <= 0.4,
				true,
				boss .. " thin core line"
			)
			expectEq((aura.glowWidth or 0.7) <= 1.1, true, boss .. " glow companion <= 1.1 (r37 crescents)")
			expectEq(aura.core ~= nil, true, boss .. " light core colour")
		end
	end
)

test(
	"ribbons r31: 4 streams Full / 2 Low, 5 / 3 thin ribbons, host paths rise and curl (no belt), clear of the body, no jump inside an arc",
	function()
		expectEq(Logic.StreamCount("Full"), 4, "Full streams")
		expectEq(Logic.StreamCount("Low"), 2, "Low streams")
		expectEq(Logic.RibbonCount("Full"), 5, "5 ribbons Full")
		expectEq(Logic.RibbonCount("Low"), 3, "3 ribbons Low")
		local mo = Logic.StreamPose(1, 4, 0.5, 1, 2.75, 7)
		expectEq(mo.Y + 2.75 <= 0.25 * 7 + 1e-6 and mo.Y + 2.75 >= 0.05 * 7 - 1e-6, true, "mist stays below the knees")
		local feetDrop, height, dt = 2.75, 7, 0.02
		local n = Logic.RibbonCount("Full")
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
					expectEq(r >= 2.6 and r <= 3.5, true, "ribbon orbits clear of the body (>= 1.3x half-width) " .. r)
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
					expectEq(sweep <= 3.7, true, "partial arc, never a belt (rad) " .. sweep)
					local rise = prev.Y - startE
					expectEq(rise >= 0.7 and rise <= 1.6, true, "rises at most 1.5 studs per arc: " .. rise)
				end
				prev, wasActive = o, active
			end
			expectEq(activeTime > 30 * 0.78 and activeTime < 30 * 0.92, true, "drawn about 85% of the time")
		end
	end
)

test(
	"r29: world-space ribbon turns >= 90 degrees inside one Trail lifetime (boss drifting 3 studs/s), no segment over 4 studs",
	function()
		local life, drift, dt = 0.9, 3, 0.1 -- the last 0.2 s of a 1.1 s Trail is already clear
		local n = Logic.RibbonCount("Full")
		for i = 1, n do
			local pts, act = {}, {}
			for s = 0, 300 do
				local o, a = Logic.RibbonPose(i, n, s * dt, 1, 2.75, 7)
				pts[s], act[s] = o + Vector3.new(drift * s * dt, 0, 0), a
			end
			local w, windows = life / dt, 0
			for s = 0, 300 - w do
				local ok = true
				for j = s, s + w do
					ok = ok and act[j]
				end
				if ok then
					windows += 1
					local d1, d2 = pts[s + 2] - pts[s], pts[s + w] - pts[s + w - 2]
					local turn = math.deg(math.acos(math.clamp(d1:Dot(d2) / (d1.Magnitude * d2.Magnitude), -1, 1)))
					expectEq(turn >= 90, true, "ribbon " .. i .. " turns " .. turn)
				end
			end
			expectEq(windows > 5, true, "ribbon " .. i .. " has full-lifetime windows")
			for s = 1, 300 do
				if act[s] and act[s - 1] then
					expectEq((pts[s] - pts[s - 1]).Magnitude < 4, true, "no segment over 4 studs")
				end
			end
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

test(
	"r35: GK deep amber ribbons + rising arrows, Low keeps >= 5 coins + ring, CJ underlay, emitters <= 8, CK 5-stud haze",
	function()
		local gk, ck, cj = Data.GoblinKing, Data.CursedKing, Data.CourtJester
		expectEq(gk.trail[1][1].R < 0.95 and gk.trail[1][1].B < 0.1, true, "GK ribbon colour is deep amber, not pale")
		local coins, ring, arrows = 0, false, 0
		for _, l in gk.layers do
			if l.tex == "FxTex_M05_Coin" then
				coins = Logic.TierRate(l.rate, "Low") * (l.lifetime[1] + l.lifetime[2]) / 2
				expectEq(
					l.size * (1 - l.var) >= 0.35 - 1e-6 and l.size * (1 + l.var) <= 0.5 + 1e-6,
					true,
					"coin size 0.35-0.5"
				)
			elseif l.tex == "FxTex_RingThin" then
				ring = Logic.TierRate(l.rate, "Low") >= 1
			elseif l.orient == "VelocityParallel" then
				arrows += 1
			end
		end
		expectEq(
			coins >= 5 and ring and arrows == 1,
			true,
			"GK Low: " .. coins .. " coins live, ring " .. tostring(ring)
		)
		expectEq(gk.ramp[1][2] >= 0.5, true, "GK ramp floor raised")
		expectEq(ck.feetSize >= 10, true, "CK haze radius 5")
		expectEq(
			cj.layers[2].colors[1].B > 0.85 and cj.layers[2].transparency == 0.4,
			true,
			"CJ lavender-cyan underlay"
		)
		for _, boss in Bosses.List do
			local a = Data[boss]
			expectEq(
				#a.layers + math.min(Logic.STREAMS_FULL, #a.streams) <= Logic.EMITTERS,
				true,
				boss .. " emitters <= 8"
			)
			expectEq(
				Logic.BossBudget(a, "Full") <= Logic.LIVE_FULL and Logic.BossBudget(a, "Low") <= Logic.LIVE_LOW,
				true,
				boss .. " budget"
			)
		end
	end
)

test(
	"r37 crescent ribbons (CK, CJ): varied radius 2.4-4.2, tilted planes, 4 of 5 above 0.6 height, continuous, GK keeps the old path",
	function()
		expectEq(Data.CursedKing.crescent and Data.CourtJester.crescent, true, "CK + CJ use crescents")
		expectEq(Data.GoblinKing.crescent, nil, "GK untouched")
		local feetDrop, height, dt, n = 2.75, 7, 0.02, 5
		local lifted, rmin, rmax = 0, 99, 0
		for i = 1, n do
			local prev: Vector3? = nil
			local ymin, ymax, hi = 99, -99, false
			for step = 0, 1500 do
				local o, active = Logic.RibbonPose(i, n, step * dt, 1, feetDrop, height, true)
				if active then
					local r = math.sqrt(o.X * o.X + o.Z * o.Z)
					rmin, rmax = math.min(rmin, r), math.max(rmax, r)
					ymin, ymax = math.min(ymin, o.Y), math.max(ymax, o.Y)
					hi = hi or (o.Y + feetDrop) / height >= 0.6
					expectEq(o.Y >= -feetDrop, true, "above the floor")
					if prev then
						expectEq((o - prev).Magnitude < 0.8, true, "continuous")
					end
					prev = o
				else
					prev = nil
				end
			end
			expectEq(ymax - ymin > 1.5, true, "ribbon " .. i .. " is not a flat hoop")
			lifted += if hi then 1 else 0
		end
		expectEq(lifted >= 3 and lifted <= 5, true, "lifted ribbons " .. lifted)
		expectEq(rmin < 3.0 and rmax > 3.6, true, "radius varies " .. rmin .. " .. " .. rmax)
		expectEq(
			Logic.RibbonPose(1, 5, 0.7, 1, feetDrop, height) == Logic.RibbonPose(1, 5, 0.7, 1, feetDrop, height, false),
			true,
			"default path unchanged"
		)
	end
)
