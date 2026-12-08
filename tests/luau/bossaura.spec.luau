-- Boss aura: ramp curve, cull hysteresis, tier scaling, budget estimate, and the placeholder data against the aura rules.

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

test("data: every boss has both phases within the aura budget and rules", function()
	for _, boss in Bosses.List do
		local aura = Data[boss]
		expectEq(aura ~= nil, true, boss .. " has an aura")
		expectEq(aura.cull.distance, 80, boss .. " cull")
		expectEq(#aura.phases.default.layers, #aura.phases.special.layers, boss .. " same layer count (in-place swap)")
		for _, phase in { aura.phases.default, aura.phases.special } do
			expectEq(#phase.layers <= Logic.EMITTERS, true, boss .. " emitter count")
			expectEq(Logic.Budget(phase.layers, "Full") <= Logic.LIVE_FULL, true, boss .. " Full budget")
			expectEq(Logic.Budget(phase.layers, "Low") <= Logic.LIVE_LOW, true, boss .. " Low budget")
			for _, l in phase.layers do
				expectEq(l.rate * l.lifetime[1] >= 3, true, boss .. " rate*life >= 3")
				expectEq(l.color ~= Color3.new(1, 1, 1), true, boss .. " no white")
				expectEq(string.sub(l.tex, 1, 6) == "FxTex_", true, boss .. " texture key")
			end
		end
	end
end)

test("stops: flat colour repeats, 3-stop ramp passes through and blends", function()
	local flat = Logic.Stops({ color = Color3.new(1, 0, 0) })
	expectEq(#flat, 3, "flat 3 stops")
	expectEq(flat[3].R, 1, "flat end")
	local d = { colors = { Color3.new(0, 0, 0), Color3.new(0, 1, 0), Color3.new(0, 0, 1) } }
	local s = { color = Color3.new(1, 1, 1) }
	local mid = Logic.BlendStops(d, s, 0.5)
	expectEq(math.abs(mid[2].G - 1) + math.abs(mid[2].R - 0.5) < 1e-6, true, "mid stop blended")
	expectEq(Logic.BlendStops(d, s, 0)[3].B, 1, "m=0 is default")
end)

test("swap helpers: maxLife over both phases, pick flips at midpoint, light follows mix and ramp", function()
	local def = {
		phases = {
			default = { layers = { { lifetime = { 1, 2 } }, { lifetime = { 1, 4 } } } },
			special = { layers = { { lifetime = { 1, 5 } }, { lifetime = { 1, 3 } } } },
		},
	}
	expectEq(Logic.MaxLife(def), 5, "max of both phases")
	expectEq(Logic.Pick("d", "s", 0.49), "d", "before midpoint")
	expectEq(Logic.Pick("d", "s", 0.5), "s", "at midpoint")
	expectEq(Logic.Lerp(2, 4, 0.25), 2.5, "lerp")
	local light = { brightness = 0.6 }
	expectEq(Logic.LightLevel(nil, 1, 1), 0, "no light")
	expectEq(Logic.LightLevel(light, 0, 1), 0, "default phase dark")
	expectEq(math.abs(Logic.LightLevel(light, 1, 0.5) - 0.3) < 1e-9, true, "special at half ramp")
end)
