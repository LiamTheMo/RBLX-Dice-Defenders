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
	expectEq(Logic.Mix(0.25, 0.5), 0.5, "swap half")
	expectEq(Logic.Mix(5, 0.5), 1, "swap done")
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
	"data r15: reach stays near the boss, thin wisps, feet mist, streaks, ribbons, accent layers survive Low",
	function()
		for _, boss in Bosses.List do
			local aura = Data[boss]
			local accent = 0
			for i, l in aura.layers do
				if not l.feet then
					local life, ay = l.lifetime[2], if l.accel then l.accel.Y else 0
					local reach = l.speed * life + 0.5 * ay * life * life + l.size / 2
					expectEq(reach <= 12, true, boss .. " layer " .. i .. " reach <= 12 studs (" .. reach .. ")")
				end
				if l.role == "CORE" or l.role == "SPARKS" then
					accent += 1
					expectEq(l.size >= 0.3, true, boss .. " accent size")
					expectEq(Logic.TierRate(l.rate, "Low") >= 1, true, boss .. " accent kept at Low")
				end
			end
			expectEq(accent >= 2, true, boss .. " has accent + sparks")
			expectEq(aura.layers[1].size >= 4.5, true, boss .. " wisp size")
			expectEq(aura.layers[2].feet == true, true, boss .. " layer 2 is the feet mist")
			expectEq(aura.layers[5].orient, "VelocityParallel", boss .. " layer 5 streaks")
			expectEq(#aura.trail, 2, boss .. " two ribbon colourways")
			expectEq(string.find(aura.layers[1].tex, "Mist", 1, true) == nil, true, boss .. " wisp layer texture")
		end
	end
)

test("trails: counts per tier within the cap, ribbons stay between feet and above the head and never jump", function()
	expectEq(Logic.TrailCount("Full") <= 5 and Logic.TrailCount("Low") <= 2, true, "trail counts")
	local feetDrop, height = 2.75, 7
	local prev: Vector3? = nil
	for step = 0, 600 do
		local o = Logic.TrailOffset(2, 4, step * 0.02, 1, feetDrop, height)
		expectEq(o.Y >= -feetDrop and o.Y <= height - feetDrop + 1.01, true, "ribbon height in range")
		expectEq(math.sqrt(o.X * o.X + o.Z * o.Z) <= 2.3, true, "ribbon radius")
		if prev then
			expectEq((o - prev).Magnitude < 0.6, true, "no jump between frames")
		end
		prev = o
	end
end)
