-- Dice VFX budgets and quality tiers: live-particle estimate (burst + rate * lifetime), rarity caps, Low / Reduced rules
-- (W-019), refusal of over-cap profiles, schema-2 beat -> Loop phase adapter, texture merge stays additive.
-- Not covered (needs Studio): real particle counts, the Low appearance on a phone, flash limiter in motion.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local Logic = require(Effects.Dice.DiceVfxLogic)
local Loop = require(Effects.Dice.Loop)
local Quality = require(Effects.Dice.Quality)

local function mesh(id, over)
	local l = {
		id = id,
		role = "CORE",
		kind = "mesh",
		tier = "low",
		mesh = "Fx_Orb",
		start_ms = 0,
		dur_ms = 200,
		curves = { size = "backOut", alpha = "decay" },
		colors = { "#E6FDFF", "#7FEFFF" },
		size_studs = { 1, 1, 1 },
		count = 0,
	}
	for k, v in over or {} do
		l[k] = v
	end
	return l
end

local function emitter(id, count, rate, life, over)
	local l = mesh(id, {
		role = "SPARKS",
		kind = "emitter",
		tier = "full",
		mesh = nil,
		texture = "sparkles",
		count = count,
		rate = rate,
		lifetime = life,
	})
	for k, v in over or {} do
		l[k] = v
	end
	return l
end

local function profile(id, layers)
	return {
		schema = 2,
		id = id,
		name = "T",
		palette = { hot = "#FFFFFF", mid = "#FFFFFF", cool = "#FFFFFF" },
		beats = { hit = { normal = { dur_ms = 500, layers = layers } } },
	}
end

test("Quality.of: tier from reduced motion and phone", function()
	local q, r = Quality.of(false, false)
	expectEq(q, "Full", "desktop")
	expect(r == false, "not reduced")
	q, r = Quality.of(true, false)
	expectEq(q, "Reduced", "reduced motion")
	expect(r, "reduced flag")
	q, r = Quality.of(false, true)
	expectEq(q, "Low", "phone")
	q, r = Quality.of(true, true)
	expectEq(q, "Low", "phone with reduced motion stays Low")
	expect(r, "and keeps the reduced flag")
end)

test("Quality.select: Low keeps flashes + 2 strongest, drops screen; Reduced drops screen only", function()
	local layers = {
		mesh("a", { tier = "full" }),
		mesh("flash", { role = "FLASH", tier = "full" }),
		mesh("b"),
		mesh("c"),
		mesh("d"),
		mesh("sc", { role = "SCREEN", kind = "screen", tier = "low" }),
	}
	local ids = function(list)
		local out = {}
		for _, l in list do
			table.insert(out, l.id)
		end
		return table.concat(out, ",")
	end
	expectEq(ids(Quality.select(layers, "Full")), "a,flash,b,c,d,sc", "Full keeps all")
	expectEq(ids(Quality.select(layers, "Reduced")), "a,flash,b,c,d", "Reduced = Full minus screen")
	expectEq(ids(Quality.select(layers, "Low")), "flash,b,c", "Low = flash + 2 strongest, no screen")
	expectEq(ids(Quality.select(layers, "Full", true)), "a,flash,b,c,d", "reduced flag drops screen on Full")
end)

test("flash opacity and flash rate under reduced motion", function()
	expectEq(Quality.flashOpacity("Full", false, 0.9), 0.9, "full untouched")
	expectEq(Quality.flashOpacity("Reduced", false, 0.9), 0.6, "reduced capped at 0.6")
	expectEq(Quality.flashOpacity("Low", true, 0.9), 0.6, "reduced flag caps on Low")
	expectEq(Quality.flashOpacity("Reduced", false, 0.3), 0.3, "lower stays")
	local lim = Quality.newFlashLimiter()
	expect(lim.allow(0) and lim.allow(0.1) and lim.allow(0.2), "three flashes pass")
	expect(not lim.allow(0.5), "fourth within a second refused")
	expect(lim.allow(1.05), "window slides")
	expectEq(Quality.scaleCount("Low", 5), 3, "Low halves up")
	expectEq(Quality.scaleCount("Low", 1), 1, "a lone burst survives")
	expectEq(Quality.scaleCount("Full", 5), 5, "Full untouched")
end)

test("estimate = burst + rate * lifetime, Low halves", function()
	local beat = { dur_ms = 500, layers = { emitter("e1", 8, 20, 0.5, { tier = "low" }), mesh("m1") } }
	local e = Logic.estimate(beat, "Full")
	expectEq(e.live, 18, "8 + 20 * 0.5")
	expectEq(e.emitters, 1, "emitters")
	expectEq(e.meshes, 1, "meshes")
	e = Logic.estimate(beat, "Low")
	expectEq(e.live, 9, "ceil(8/2) + ceil(20/2) * 0.5")
	local noLife = { dur_ms = 500, layers = { emitter("e2", 0, 10, nil) } }
	expectEq(Logic.estimate(noLife, "Full").live, 10 * Logic.DEFAULT_LIFETIME, "default lifetime")
end)

test("rarity caps: live particles at the cap pass, one over is refused", function()
	local function at(id, live)
		return Logic.validate(id, profile(id, { emitter("e", live, 0, 0.5, { tier = "low" }) }))
	end
	local caps = { C01 = 30, R05 = 60, E04 = 100, L07 = 150, M04 = 150, XS01 = 150 }
	for id, cap in caps do
		if cap <= FxCore.MAX_BURST then
			expect(at(id, cap) == nil, id .. " at cap: " .. tostring(at(id, cap)))
			expect(at(id, cap + 1) ~= nil, id .. " over cap refused")
		end
	end
	-- caps above one burst come from rate * lifetime: 100/s * 1 s = 100 live
	local big = profile("E04", { emitter("e", 0, 100, 1, { tier = "low" }) })
	expect(Logic.validate("E04", big) == nil, "E at its 100 cap")
	big = profile("E04", { emitter("e", 1, 100, 1, { tier = "low" }) })
	expect(Logic.validate("E04", big) ~= nil, "E 101 refused")
end)

test("layer caps by rarity and the Low 2-strongest rule", function()
	local function n(count, tier)
		local layers = {}
		for i = 1, count do
			table.insert(layers, mesh("l" .. i, { tier = tier or "full" }))
		end
		return layers
	end
	expect(Logic.validate("C01", profile("C01", n(3))) == nil, "Common 3 layers")
	expect(Logic.validate("C01", profile("C01", n(4))) ~= nil, "Common 4 refused")
	expect(Logic.validate("R05", profile("R05", n(4))) == nil, "Rare 4")
	expect(Logic.validate("R05", profile("R05", n(5))) ~= nil, "Rare 5 refused")
	expect(Logic.validate("E04", profile("E04", n(5))) == nil, "Epic 5")
	expect(Logic.validate("L07", profile("L07", n(6))) == nil, "Legendary 6")
	expect(Logic.validate("L07", profile("L07", n(7))) ~= nil, "Legendary 7 refused")
	expect(Logic.validate("R05", profile("R05", n(3, "low"))) ~= nil, "3 non-flash layers kept on Low refused")
	local layers = n(2, "low")
	table.insert(layers, mesh("flash", { role = "FLASH", tier = "low" }))
	expect(Logic.validate("R05", profile("R05", layers)) == nil, "2 + flash kept on Low ok")
end)

test("pooled-kind caps and key existence", function()
	local function many(kind, role, count)
		local layers = {}
		for i = 1, count do
			table.insert(layers, mesh("k" .. i, { kind = kind, role = role, tier = "full" }))
		end
		return layers
	end
	expect(Logic.validate("L07", profile("L07", many("badge", "BADGE", 2))) ~= nil, "2 badges refused")
	expect(Logic.validate("L07", profile("L07", many("badge", "BADGE", 1))) == nil, "1 badge ok")
	expect(Logic.validate("L07", profile("L07", many("screen", "SCREEN", 2))) ~= nil, "2 screens refused")
	local function texts(count)
		local layers = many("text", "BADGE", count)
		for _, l in layers do
			l.text, l.anchor = "x2", "enemy"
		end
		return layers
	end
	expect(Logic.validate("L07", profile("L07", texts(2))) == nil, "2 text labels ok")
	expect(Logic.validate("L07", profile("L07", texts(3))) ~= nil, "3 text labels refused")
	expect(Logic.estimate({ dur_ms = 1, layers = texts(2) }, "Full").labels == 2, "labels counted")
	local long = texts(1)
	long[1].text = "way too long label"
	expect(Logic.validate("L07", profile("L07", long)) ~= nil, "text over 12 characters refused")
	local phase = Logic.toPhase({ dur_ms = 1, layers = texts(1) }, "Full", false)
	expect(phase.layers.k1.kind == "label" and phase.layers.k1.text == "x2", "text maps to the label layer")
	expect(Logic.validate("L07", profile("L07", many("decal", "DECAL", 4))) ~= nil, "4 decals refused")
	expect(
		Logic.validate("R05", profile("R05", { emitter("e", 5, 0, 0.5, { texture = "nope" }) })) ~= nil,
		"unknown texture"
	)
	expect(Logic.validate("R05", profile("R05", { mesh("m", { mesh = "Fx_Nope" }) })) ~= nil, "unknown mesh")
end)

test("toPhase: schema-2 beat becomes a Loop phase that Loop.validate accepts", function()
	local beat = {
		dur_ms = 500,
		layers = {
			mesh("m", { start_ms = 100 }),
			emitter("e", 8, 20, 0.5, { tier = "low", start_ms = 0, dur_ms = 300 }),
			mesh("flash", { role = "FLASH", start_ms = 0 }),
			mesh("d", { role = "DECAL", kind = "decal", mesh = nil, texture = "glow" }),
		},
	}
	local phase, skipped = Logic.toPhase(beat, "Full")
	expectEq(skipped, 0, "the decal has its builder (LayerFx)")
	expectEq(#phase.timeline, 4, "four entries")
	expectEq(phase.timeline[1].t, 0, "sorted by start")
	expectEq(phase.timeline[4].layer, "m", "latest last")
	expect(Loop.validate(phase :: any) == nil, tostring(Loop.validate(phase :: any)))
	local e = phase.layers.e
	expectEq(e.burst, 8, "burst")
	expectEq(e.window[2], 0.3, "window from dur_ms")
	expect(e.spark == true, "SPARKS flag")
	expect(phase.layers.flash.kind == "mesh", "flash mesh")
	local low = Logic.toPhase(beat, "Low")
	expectEq(#low.timeline, 3, "Low keeps flash + the 2 strongest roles (CORE, SPARKS); the decal is cut")
	expect(Loop.validate(low :: any) == nil, "Low phase validates")
end)

test("texture merge keeps the built-in keys byte-identical and stays frozen", function()
	local builtin = {
		sparkles = "rbxasset://textures/particles/sparkles_main.dds",
		glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
		dot = "rbxasset://textures/whiteCircle.png",
		square = "rbxasset://textures/particles/SquareParticle.png",
	}
	for k, v in builtin do
		expectEq(FxCore.EMITTER_TEXTURES[k], v, "built-in " .. k)
	end
	expect(table.isfrozen(FxCore.EMITTER_TEXTURES), "frozen")
	local n = 0
	for _ in FxCore.EMITTER_TEXTURES do
		n += 1
	end
	expect(n >= 14, "at least the 14 built-ins")
end)
