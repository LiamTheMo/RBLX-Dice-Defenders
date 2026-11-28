-- C08 Anvil / C09 Wager / C10 Shackle / C11 Blast client effects: every die has a profile, mesh keys exist, emitter and part
-- budgets hold in every variant, brief colours and timings, record fields -> what plays, Low tier and reduced motion.
-- Instances are not available headless: CommonsFx's billboards / chain parts / pooled emitters are NOT covered (Studio pass).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local RarityStyles = require(Effects.RarityStyles)
local NewDiceStyles = require(Effects.NewDiceStyles)
local StylesCommons = require(Effects.NewDice.StylesCommons)
local Logic = require(Effects.NewDice.CommonsLogic)

local IDS = { "C08", "C09", "C10", "C11" }
local NAMES = { C08 = "Anvil", C09 = "Wager", C10 = "Shackle", C11 = "Blast" }
-- new\timing-and-design-brief.txt: surface / motif / effect
local BRIEF = {
	C08 = { "6B7380", "2B2F38", "FFB347" },
	C09 = { "7A3FB5", "F4D03F", "FF5CA8" },
	C10 = { "3F6B4F", "B8B8B8", "9BE564" },
	C11 = { "D9622B", "FFD166", "FF8C42" },
}

local function same(a, b)
	return math.abs(a.R - b.R) < 1e-6 and math.abs(a.G - b.G) < 1e-6 and math.abs(a.B - b.B) < 1e-6
end

test("every Common has a registered profile and style, colours from the brief", function()
	for _, id in IDS do
		local profile = NewDiceStyles.profiles[id]
		expect(profile ~= nil, id .. " profile registered")
		expect(RarityStyles.Profiles[id] == profile, id .. " merged into RarityStyles.Profiles")
		local style = RarityStyles.Styles[id]
		expect(style ~= nil and style.profile == profile, id .. " style carries its profile")
		expectEq(style.name, NAMES[id], id .. " name")
		local p = StylesCommons.palettes[id]
		for i, key in { "surface", "motif", "effect" } do
			expect(same(p[key], Color3.fromHex(BRIEF[id][i])), id .. " " .. key .. " is " .. BRIEF[id][i])
		end
		expect(
			same(style.color, p.effect) and same(style.streak, p.surface) and same(style.accent, p.motif),
			id .. " style tints"
		)
	end
end)

local function meshKeys(profile)
	local keys = { profile.core.mesh }
	for _, layer in profile.impact do
		table.insert(keys, layer.mesh)
	end
	if profile.followers then
		table.insert(keys, profile.followers.mesh)
	end
	if profile.fx.root then
		table.insert(keys, profile.fx.root.linkMesh)
		table.insert(keys, profile.fx.root.ringMesh)
	end
	return keys
end

test("every mesh key exists in FxMeshes (no new uploads)", function()
	for _, id in IDS do
		for _, key in meshKeys(NewDiceStyles.profiles[id]) do
			expect(FxMeshes[key] ~= nil, id .. " uses unknown mesh " .. tostring(key))
		end
	end
end)

-- Emitter layers a single hit can start: profile.emitters + the plan's plays for the given record.
local function hitLayers(profile, attack)
	local layers = {}
	for _, l in profile.emitters or {} do
		table.insert(layers, l)
	end
	for _, play in Logic.plan(profile.fx, attack).plays do
		for _, l in play.layers do
			table.insert(layers, l)
		end
	end
	return layers
end

local RECORDS = { {}, { Hv = true }, { Wg = 1 }, { Wg = 4 }, { Wg = 5 }, { Wg = 6 }, { Rt = 99 } }

test("emitter budgets: <= 6 layers and <= 150 estimated live per hit, every record variant", function()
	for _, id in IDS do
		local profile = NewDiceStyles.profiles[id]
		for _, list in StylesCommons.specs(profile) do
			expect(FxCore.validateSpec(list) == nil, id .. " spec valid: " .. tostring(FxCore.validateSpec(list)))
		end
		expect(FxCore.validateSpec(profile.emitters or {}) == nil, id .. " profile.emitters valid")
		for _, attack in RECORDS do
			local layers = hitLayers(profile, attack)
			local live = 0
			for _, l in layers do
				live += FxCore.layerLive(l, l.burst or 0, l.rate or 0)
			end
			expect(#layers <= FxCore.EMITTERS_PER_EFFECT, id .. " emitters " .. #layers)
			expect(live <= FxCore.LIVE_PER_EFFECT, id .. " live " .. live)
		end
	end
end)

local function impactParts(profile, heavy)
	local n = 0
	for _, layer in profile.impact do
		if layer.when == nil or layer.when == (if heavy then "heavy" else "normal") then
			n += layer.count or 1
		end
	end
	return n
end

test("part budgets: <= 12 pooled parts per effect (flight, impact, chain ring)", function()
	for _, id in IDS do
		local profile = NewDiceStyles.profiles[id]
		expect(1 + (profile.followers and profile.followers.count or 0) <= 12, id .. " flight parts")
		for _, heavy in { false, true } do
			expect(impactParts(profile, heavy) <= 12, id .. " impact parts")
		end
	end
	local root = NewDiceStyles.profiles.C10.fx.root
	expect(root.links + 1 <= 12, "chain ring parts")
	expectEq(root.links, Logic.ROOT.links, "link count shared with the timer")
end)

test("Low tier keeps a flash layer in every variant; reduced motion drops spark layers only", function()
	for _, id in IDS do
		local profile = NewDiceStyles.profiles[id]
		for _, heavy in { false, true } do
			local kept = 0
			for _, layer in profile.impact do
				local on = layer.when == nil
					or (heavy and layer.when == "heavy")
					or (not heavy and layer.when == "normal")
				if on and FxCore.layerAllowed("Low", layer.role) then
					kept += 1
				end
			end
			expect(kept >= 1, id .. " keeps a hit on Low (heavy=" .. tostring(heavy) .. ")")
		end
		for _, list in StylesCommons.specs(profile) do
			for _, l in list do
				local n = l.burst or 0
				local reduced = FxCore.scaleCount("Low", true, l, n)
				if l.spark or n == 0 then
					expectEq(reduced, 0, id .. " spark layer silent under reduced motion")
				end
				expect(FxCore.scaleCount("Low", false, l, n) <= n, id .. " Low never exceeds full")
			end
		end
	end
	local wager = NewDiceStyles.profiles.C09.fx.roll[6]
	expectEq(FxCore.scaleCount("Low", false, wager[2], wager[2].burst), 0, "stars skipped on Low")
end)

test("C08 Anvil: lift 0.5 / hold 0.1 / slam 0.12 ending at the hit; heavy hit x1.5", function()
	local lift, slam = Logic.anvilPhase(0, 0.72)
	expectEq(lift, 0, "starts at rest")
	expectEq(slam, 0, "no slam yet")
	lift, slam = Logic.anvilPhase(0.5, 0.72)
	expectNear(lift, 1, 1e-9, "lift done at 0.5 s")
	expectEq(slam, 0, "hold")
	lift, slam = Logic.anvilPhase(0.6, 0.72)
	expectEq(slam, 0, "slam starts at 0.6 s")
	lift, slam = Logic.anvilPhase(0.66, 0.72)
	expectNear(slam, 0.5, 1e-9, "half way through the 0.12 s slam")
	lift, slam = Logic.anvilPhase(0.72, 0.72)
	expectNear(slam, 1, 1e-9, "lands at the server stamp")
	-- shorter flight: same shape compressed, always lands at t = flight
	lift, slam = Logic.anvilPhase(0.36, 0.36)
	expectNear(slam, 1, 1e-9, "compressed flight lands on time")
	lift, slam = Logic.anvilPhase(0.25 * 0.5, 0.36)
	expectNear(lift, 0.5, 1e-9, "compressed lift keeps its ratio")
	-- longer flight: idles, then the same 0.72 s
	lift, slam = Logic.anvilPhase(0.5, 1.5)
	expectEq(lift, 0, "idle before the lift on a long flight")
	lift, slam = Logic.anvilPhase(1.5 - 0.22, 1.5)
	expectNear(lift, 1, 1e-9, "lift complete 0.22 s before the hit")
	local rings = {}
	for _, layer in NewDiceStyles.profiles.C08.impact do
		if layer.mesh == "Fx_Ring" then
			rings[layer.when] = layer
		end
	end
	expectNear(rings.heavy.full.X / rings.normal.full.X, 1.5, 1e-9, "heavy ring x1.5")
	expectEq(rings.normal.full.X, 10, "radius 5 studs")
	expect(rings.normal.absolute == true, "ring is in real studs")
	expect(rings.normal.role == "flash", "ring survives Low")
end)

test("C09 Wager: rays scale with the bucket, stars from bucket 5, digit 2.0 to 5.0 studs, 20 Hz flicker", function()
	local roll = NewDiceStyles.profiles.C09.fx.roll
	expectEq(#roll, 6, "six buckets")
	local last = 0
	for b = 1, 6 do
		expect(roll[b][1].burst > last, "rays grow with the bucket")
		last = roll[b][1].burst
		expectEq(#roll[b], if b >= 5 then 2 else 1, "stars only at 5-6")
	end
	expectEq(roll[1][1].burst, 6, "smallest burst")
	expectEq(roll[6][1].burst, 24, "largest burst")
	expectNear(Logic.digitStuds(1), 2.0, 1e-9, "bucket 1")
	expectNear(Logic.digitStuds(6), 5.0, 1e-9, "bucket 6")
	expect(Logic.digitScale(0.1, true) == 1 and Logic.digitScale(0.1, false) ~= 1, "no pop when still")
	expectEq(Logic.digitFade(0.29), 0, "opaque until the last 0.1 s")
	expectNear(Logic.digitFade(0.4), 1, 1e-9, "gone at 0.4 s")
	expectEq(Logic.faceIndex(0, 3), 1, "first face")
	expectEq(Logic.faceIndex(0.05, 3), 2, "next face after 50 ms")
	expectEq(Logic.faceIndex(0.0499, 3), 1, "20 Hz steps")
end)

test("C10 Shackle: wrap 0.15 / hold / snap 0.2 inside the server's 1.5 s root; arc timer shrinks", function()
	local wrap, arc, snap = Logic.rootState(0, 0, 1.5)
	expectEq(wrap, 0, "wrap starts")
	expectEq(arc, 1, "arc full")
	wrap, arc, snap = Logic.rootState(0.15, 0, 1.5)
	expectNear(wrap, 1, 1e-9, "wrapped at 0.15 s")
	expectNear(arc, 1, 1e-9, "hold begins full")
	wrap, arc, snap = Logic.rootState(0.725, 0, 1.5)
	expectNear(arc, 0.5, 1e-9, "arc half way through the 1.15 s hold")
	wrap, arc, snap = Logic.rootState(1.3, 0, 1.5)
	expectEq(arc, 0, "arc empty at the snap")
	expectEq(snap, 0, "snap begins")
	wrap, arc, snap = Logic.rootState(1.4, 0, 1.5)
	expectNear(snap, 0.5, 1e-9, "snap half way")
	expectEq(Logic.visibleLinks(1, 8), 8, "all links at the start")
	expectEq(Logic.visibleLinks(0.5, 8), 4, "half the links half way")
	expectEq(Logic.visibleLinks(0, 8), 0, "none at the end")
	expectEq(Logic.visibleLinks(0.01, 8), 1, "last link stays until its slice ends")
end)

test("C11 Blast: ring 0 to 8 studs in 0.18 s then fades by 0.30 s; marker dashes sit on radius 8", function()
	local profile = NewDiceStyles.profiles.C11
	local ring, dashes
	for _, layer in profile.impact do
		if layer.mesh == "Fx_Ring" then
			ring = layer
		elseif layer.motion then
			dashes = layer
		end
	end
	expectEq(ring.full.X, 16, "diameter 16 = radius 8")
	expectEq(ring.dur, 0.3, "ring done at 0.30 s")
	expectNear(FxCore.sample(ring.scale, 0.18), 1, 1e-9, "full size at 0.18 s")
	expectEq(FxCore.sample(ring.scale, 0), 0, "starts at 0")
	expect(FxCore.sample(ring.opacity, 0.29) < 0.1, "faded by the end")
	expect(ring.absolute and dashes.absolute, "real studs, not die-scaled")
	expectEq(dashes.count, 8, "eight dashes")
	for i = 1, 8 do
		local p = dashes.motion(i, 0.5, { ground = Vector3.new(0, 0, 0) })
		expectNear(math.sqrt(p.X * p.X + p.Z * p.Z), 8, 1e-6, "dash " .. i .. " on radius 8")
	end
end)

test("record fields decide what plays: Hv, Wg, Rt; nothing without them", function()
	local c08, c09, c10 = NewDiceStyles.profiles.C08.fx, NewDiceStyles.profiles.C09.fx, NewDiceStyles.profiles.C10.fx
	local plain = Logic.plan(c08, {})
	expectEq(#plain.plays, 1, "std: ground dust only (sparks come from profile.emitters)")
	expect(plain.badge == false and plain.digit == nil and plain.root == nil, "no marks on a plain hit")
	local heavy = Logic.plan(c08, { Hv = true })
	expectEq(#heavy.plays, 3, "heavy: dust + extra sparks + extra dust")
	expect(heavy.badge == true, "x1.6 badge on Hv")
	local w = Logic.plan(c09, { Wg = 6 })
	expectEq(w.digit, 6, "digit = bucket")
	expectEq(#w.plays, 1, "bucket 6 roll layers")
	expectEq(Logic.plan(c09, { Wg = 9 }).digit, 6, "clamped")
	expect(Logic.plan(c09, {}).digit == nil, "no Wg, no digit")
	expectEq(Logic.plan(c10, { Rt = 12.5 }).root, 12.5, "root end = the server's Rt")
	expect(Logic.plan(c10, { Rt = "x" }).root == nil, "garbage Rt ignored")
	expect(Logic.plan(c10, {}).root == nil, "no root without Rt")
end)
