-- Legendary dice effects L07..L11: pure timeline / counter / density / web / prism / vault rules (LegendaryFxLogic), the data
-- module (budgets, palette, meshes, texture keys, registration) and the one-line NewDiceStyles hook.
-- LegendaryFx / MpFlight themselves need Instances and stay a Studio check (see ND\reports\V4.md).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local NewDiceStyles = require(Effects.NewDiceStyles)
local RarityStyles = require(Effects.RarityStyles)
local Logic = require(Effects.NewDice.LegendaryFxLogic)
local Styles = require(Effects.NewDice.StylesLegendaries)

local IDS = { "L07", "L08", "L09", "L10", "L11" }

test("Sunder: counter lights k pips, the proc resets at Ti+0.50..0.65 (server impact time)", function()
	local p3 = Logic.sunderPips(3, 10, 10)
	expect(p3[1] == 1 and p3[3] == 1 and p3[4] == 0 and p3[5] == 0, "3 lit")
	local hold = Logic.sunderPips(5, 10, 10.49)
	expect(hold[1] == 1 and hold[5] == 1, "all five held until Ti + 0.50")
	local mid = Logic.sunderPips(5, 10, 10.575)
	expect(mid[1] > 0 and mid[1] < 1, "shrinking inside the 0.15 s reset")
	local gone = Logic.sunderPips(5, 10, 10.66)
	expect(gone[1] == 0 and gone[5] == 0, "reset done at Ti + 0.65")
end)

test(
	"Sunder cues anchor to the impact: windup -0.30, crack +0, drain +0.10, reset +0.50; none before the 5th",
	function()
		local c = Logic.sunderCues(5, 20)
		expect(c ~= nil, "proc cues")
		expectNear(c.windup, 19.7, 1e-9, "wind-up is the projectile's last 0.30 s")
		expectNear(c.crack, 20, 1e-9, "crack at Ti")
		expectNear(c.drain, 20.1, 1e-9, "drain after the 0.10 s crack")
		expectNear(c.reset, 20.5, 1e-9, "reset after the 0.40 s drain")
		for k = 1, 4 do
			expect(Logic.sunderCues(k, 20) == nil, "hit " .. k .. " has no proc cues")
		end
		expectNear(
			Logic.SUNDER_DRAIN_AT + Logic.SUNDER.drain,
			Logic.SUNDER_RESET_AT,
			1e-9,
			"drain ends where the reset starts"
		)
		expectNear(Logic.SUNDER_RESET_AT + Logic.SUNDER.reset, 0.65, 1e-9, "chain ends at Ti + 0.65")
		expectNear(Logic.chunkFraction(2, 100), 0.02, 1e-9, "2% chunk")
		expect(Logic.chunkFraction(nil, 100) == 0 and Logic.chunkFraction(5, 0) == 0, "no chunk, no bar")
	end
)

test("Overgrowth: ease-out density, stages and leaves follow Gw, cap shows MAX", function()
	expectNear(Logic.growthFraction(1), 0, 1e-9, "Gw 1 = no growth")
	expectNear(Logic.growthFraction(3), 1, 1e-9, "Gw 3 = cap")
	expectNear(Logic.growthFraction(9), 1, 1e-9, "clamped")
	expectNear(Logic.vineDensity(0), 0, 1e-9, "wave 0 shows nothing")
	expectNear(Logic.vineDensity(1), 1, 1e-9, "full growth = full density")
	expectNear(Logic.vineDensity(0.5), 0.75, 1e-9, "ease-out: half growth = 75%")
	expect(Logic.vineDensity(0.15) > 0.15 * 1.5, "early waves already show")
	local last = -1
	for i = 0, 20 do
		local d = Logic.vineDensity(i / 20)
		expect(d >= last, "density never falls")
		last = d
	end
	expectEq(Logic.vineLeaves(0, false), 0, "no leaves at 0")
	expectEq(Logic.vineLeaves(1, false), 12, "12 leaves at full")
	expectEq(Logic.vineLeaves(1, true), 6, "Low tier caps at 6")
	expectEq(Logic.vineStage(0), 1, "stage 1")
	expectEq(Logic.vineStage(0.5), 2, "stage 2")
	expectEq(Logic.vineStage(1), 3, "stage 3")
	expectEq(Logic.growthTag(1.3), "+2%", "tag per wave clear")
	expectEq(Logic.growthTag(3), "MAX", "tag at the cap")
	expectNear(Logic.growthFromWave(16), 0.15, 1e-9, "wave 16 = 15 cleared = 30% of the +100% step")
end)

test("Nexus: hexagon ring of strands, ripple 0.15 s per strand, Brute thinner", function()
	expectEq(#Logic.strands(1), 0, "one member: no strand")
	expectEq(#Logic.strands(2), 1, "two members: one strand")
	expectEq(#Logic.strands(3), 3, "three: a triangle")
	expectEq(#Logic.strands(6), 6, "six: the hexagon ring")
	local ring = Logic.strands(6)
	expect(ring[6][1] == 6 and ring[6][2] == 1, "ring closes")
	expect(Logic.WEB.maxStrands == 6, "6 strands max")
	expectNear(Logic.ripple(1, 5, 5.075), 1, 1e-9, "strand 1 peaks mid its 0.15 s window")
	expectEq(Logic.ripple(2, 5, 5.05), 0, "strand 2 has not started")
	expectNear(Logic.ripple(2, 5, 5.225), 1, 1e-9, "strand 2 peaks after strand 1 ends")
	expectEq(Logic.ripple(1, 5, 5.2), 0, "strand 1 done")
	expectNear(Logic.rippleEnd(6, 5), 5.9, 1e-9, "6 strands = 0.90 s")
	expect(Logic.strandWidth(true) < Logic.strandWidth(false), "Brute strand thinner")
	expectNear(Logic.strandWidth(false), 0.30, 1e-9, "0.12 studs")
	expectNear(Logic.strandWidth(true), 0.15, 1e-9, "0.06 studs")
end)

test(
	"Prism: charge 0.4 + fan 0.15 end at the re-fire time, lock bar counts 10 s, fan targets are orthogonal timer dice",
	function()
		local at = 100
		expectNear(Logic.prismStart(at), 99.45, 1e-9, "charge starts 0.55 s before the re-fire")
		local phase, u = Logic.prismPhase(99.65, at)
		expect(phase == "charge" and math.abs(u - 0.5) < 1e-9, "charge half way")
		phase, u = Logic.prismPhase(99.925, at)
		expect(phase == "fan" and math.abs(u - 0.5) < 1e-9, "fan half way")
		phase = Logic.prismPhase(100.01, at)
		expect(phase == nil, "sequence over at the re-fire (flash takes over)")
		expect(Logic.prismPhase(99, at) == nil, "not started")
		expectNear(Logic.lockFraction(5, 15), 1, 1e-9, "lock starts full")
		expectNear(Logic.lockFraction(10, 15), 0.5, 1e-9, "half way")
		expectEq(Logic.lockFraction(20, 15), 0, "empty")
		-- cell 8 (row 2, col 3) has left 7, right 9, up 3, down 13
		local n = Logic.neighbours(8, 5, 15)
		expectEq(#n, 4, "four neighbours")
		expect(table.find(n, 7) and table.find(n, 9) and table.find(n, 3) and table.find(n, 13), "orthogonal only")
		expectEq(#Logic.neighbours(1, 5, 15), 2, "corner has two")
		local types = { [7] = "E03", [9] = "L10", [3] = "C01", [13] = "M02" }
		local list = Logic.fanTargets(8, 5, 15, function(c)
			return types[c]
		end, Styles.Cues.L10.refire)
		expectEq(#list, 2, "only timer dice, never Prism / Commons")
		expect(table.find(list, 7) and table.find(list, 13), "Gravity and Eclipse")
	end
)

test("Vault: sparkle count, arc ends at the meter, tag texts", function()
	expectEq(Logic.sparkleCount(false), 6, "6 sparkles")
	expectEq(Logic.sparkleCount(true), 3, "3 on Low")
	local a, b = Vector3.new(0, 0, 0), Vector3.new(10, 4, 2)
	local s, e = Logic.arc(a, b, 0, 3), Logic.arc(a, b, 1, 3)
	expect(s.X == 0 and s.Y == 0, "starts at the die")
	expectNear(e.X, 10, 1e-9, "ends at the meter x")
	expectNear(e.Y, 4, 1e-9, "ends at the meter y")
	expectNear(Logic.VAULT.flight, 0.5, 1e-9, "0.5 s flight")
	expectEq(Styles.Cues.L11.tag.text, "+5%", "dividend tag")
	expectEq(Styles.Cues.L11.badge.text, "-15%", "Power Up tag")
end)

test("shared helpers: orbit, bob, still, impact time", function()
	expectNear(Logic.orbitAngle(1, 5, 0, 4, false), 0, 1e-9, "pip 1 starts at 0")
	expectNear(Logic.orbitAngle(2, 5, 0, 4, false), math.pi * 2 / 5, 1e-9, "5-fold spacing")
	expectNear(Logic.orbitAngle(1, 5, 4, 4, false), math.pi * 2, 1e-9, "one turn per period")
	expectNear(Logic.orbitAngle(1, 5, 2, 4, true), 0, 1e-9, "reduced motion freezes the orbit")
	expectEq(Logic.bob(1, 0.2, 4, true), 0, "reduced motion freezes the bob")
	expectNear(Logic.bob(1, 0.2, 4, false), 0.2, 1e-9, "bob amplitude")
	expectNear(Logic.impactTime(10, 0.35), 10.35, 1e-9, "arrival + server flight")
	expectNear(Logic.impactTime(10, nil), 10.3, 1e-9, "fallback flight")
end)

test("data: every die has a profile, style, accent and merge cue; budgets hold", function()
	expect(Styles.validate() == nil, "validate: " .. tostring(Styles.validate()))
	for _, id in IDS do
		expect(Styles.profiles[id] ~= nil, id .. " profile")
		expect(Styles.Styles[id] ~= nil, id .. " style args")
		expect(Styles.Accents[id] ~= nil, id .. " accent")
		expect(Styles.Merge[id] ~= nil, id .. " merge cue")
		expect(NewDiceStyles.profiles[id] == Styles.profiles[id], id .. " registered in NewDiceStyles")
		expect(NewDiceStyles.Registry[id] ~= nil, id .. " builder registered")
		local p = Styles.profiles[id]
		expect(p.core ~= nil and p.trails ~= nil and p.impact ~= nil, id .. " core / trails / impact")
		expect(p.emitters ~= nil and FxCore.validateSpec(p.emitters) == nil, id .. " hit emitters valid")
		expect(FxCore.validateSpec(Styles.Merge[id].emitters) == nil, id .. " merge emitters valid")
		for _, g in Styles.Accents[id].groups do
			expect(#g.parts <= 12, id .. " " .. g.name .. " <= 12 parts")
		end
		expect(p.core.mesh == nil or FxMeshes[p.core.mesh] ~= nil, id .. " core mesh exists")
		for _, layer in p.impact do
			expect(FxMeshes[layer.mesh] ~= nil, id .. " impact mesh " .. layer.mesh)
		end
		local m = Styles.Merge[id]
		if m.star then
			expect(FxMeshes[m.star.mesh] ~= nil, id .. " merge star mesh")
		end
		if m.fan and m.fan.mesh ~= "Coin" then
			expect(FxMeshes[m.fan.mesh] ~= nil, id .. " merge fan mesh")
		end
		for _, g in Styles.Accents[id].groups do
			for _, spec in g.parts do
				expect(spec.kind ~= "Mesh" or FxMeshes[spec.mesh] ~= nil, id .. " accent mesh " .. tostring(spec.mesh))
			end
		end
	end
	local mesh = Styles.Accents.L08.vines.mesh
	expect(FxMeshes[mesh] ~= nil, "vine mesh")
	expectEq(#Styles.Accents.L08.vines.anchors, Logic.VINE_LEAVES, "12 leaf anchors")
	expect(Styles.Accents.L07.groups[2].orbit.n == 5, "5-pip counter")
	expect(
		Styles.Accents.L11.groups[1].parts[3] ~= nil and #Styles.Accents.L11.groups[1].parts == 7,
		"wheel: rim + coin + 5 spokes"
	)
	local spokes = 0
	for _, spec in Styles.Accents.L11.groups[1].parts do
		if spec.kind == "Block" then
			spokes += 1
		end
	end
	expectEq(spokes, 5, "five-spoke wheel (no cross in a ring)")
	local hub, nodes, spokes9 = 0, 0, 0
	for _, spec in Styles.Accents.L09.groups[1].parts do
		if spec.kind == "Ball" and spec.size[1] < 0.3 then
			nodes += 1
		elseif spec.kind == "Block" then
			spokes9 += 1
		else
			hub += 1
		end
	end
	expect(nodes == 6 and spokes9 == 3 and hub == 1, "orb: hexagon of 6 nodes + 3 spokes, no hexagram chords")
	expectEq(#Styles.Accents.L07.groups[1].parts, 3, "single axe: haft, one blade, edge")
end)

test("data: no uploads, only built-in particle textures and Fx_* meshes", function()
	local function walk(v, found)
		if type(v) == "table" then
			if v.texture ~= nil then
				table.insert(found, v.texture)
			end
			for _, child in v do
				if type(child) == "table" then
					walk(child, found)
				end
			end
		end
	end
	local found = {}
	walk(Styles.profiles, found)
	walk(Styles.Merge, found)
	walk(Styles.Cues, found)
	walk(Styles.Accents, found)
	expect(#found > 10, "textures were collected")
	for _, key in found do
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, "built-in texture key " .. tostring(key))
	end
end)

test("brief palette: three colours per die, projectile profiles reach RarityStyles", function()
	local brief = {
		L07 = { "8C1D18", "F5E6C8", "FF6B35" },
		L08 = { "2D6A3E", "C5F0A4", "6EDC6A" },
		L09 = { "1B4FA0", "D9E6FF", "5CC8FF" },
		L10 = { "7C4DFF", "FFFFFF", "FF8AF4" },
		L11 = { "3A4A5C", "FFD34D", "FFE9A0" },
	}
	for id, hexes in brief do
		local pal = Styles.Palette[id]
		for i, key in { "body", "accent", "glow" } do
			local c = Color3.fromHex(hexes[i])
			expect(
				pal[key].R == c.R and pal[key].G == c.G and pal[key].B == c.B,
				id .. " " .. key .. " = brief " .. hexes[i]
			)
		end
		expect(
			RarityStyles.Styles[id] ~= nil and RarityStyles.Styles[id].profile == Styles.profiles[id],
			id .. " style carries the profile"
		)
		expect(RarityStyles.Profiles[id] == Styles.profiles[id], id .. " profile merged")
	end
end)

test("cleanup contract: cue durations are bounded (every cue ends on its own)", function()
	for _, id in IDS do
		expect(Styles.Merge[id].dur <= 0.8, id .. " merge cue <= 0.8 s")
		for _, layer in Styles.Merge[id].emitters do
			expect(FxCore.layerEnd(layer) <= FxCore.MAX_LIFETIME + 0.5, id .. " merge layer ends")
		end
		for _, layer in Styles.profiles[id].emitters do
			expect(FxCore.layerEnd(layer) <= 1, id .. " hit layer ends within 1 s")
		end
	end
	expect(Logic.WEB.expires == 5, "web expires 5 s after the last shot")
	expect(Logic.PRISM.lock == 10, "Eclipse lock bar 10 s")
end)

test("L07 crack sits on the camera side of the body, L09 strands thicker and over the heads", function()
	expectNear(Logic.crackOffset(4.4), -2.35, 1e-9, "outside a 4.4 body")
	expect(Logic.crackOffset(nil) < -1.2, "default size still outside")
	expectNear(Logic.strandLift(4.4), 2.6, 1e-9, "above the head")
	expect(Logic.STRAND_WIDTH >= 0.3 and Logic.STRAND_WIDTH_BRUTE < Logic.STRAND_WIDTH, "thick, Brute thinner")
end)
