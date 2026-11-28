-- E11 Reaper / E12 Tether / E13 Mint / E14 Surge effects: registration, budgets, brief/rulings timings and the pure
-- helpers EpicCues draws from (the Instance side needs a Studio pass).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local RarityStyles = require(Effects.RarityStyles)
local Styles = require(Effects.NewDice.StylesEpics)

local Cues = Styles.Cues
local IDS = { "E11", "E12", "E13", "E14" }

test("E11..E14 are registered styles with valid profiles, known meshes and valid emitter specs", function()
	for _, id in IDS do
		local style = RarityStyles.Styles[id]
		expect(style ~= nil and style.profile == RarityStyles.Profiles[id], id .. " registered")
		local p = style.profile
		expect(FxMeshes[p.core.mesh] ~= nil, id .. " core mesh")
		expect(#p.impact <= 6, id .. " Epic hit <= 6 parts")
		for _, layer in p.impact do
			expect(FxMeshes[layer.mesh] ~= nil, id .. " impact mesh " .. tostring(layer.mesh))
		end
		expectEq(FxCore.validateSpec(p.emitters), nil, id .. " hit emitters")
	end
end)

test("brief palette: main colours", function()
	local P = Styles.Palette
	local function same(c, hex)
		local h = Color3.fromHex(hex)
		return math.abs(c.R - h.R) + math.abs(c.G - h.G) + math.abs(c.B - h.B) < 1e-6
	end
	expect(same(P.E11.glow, "7CF5D0") and same(P.E11.body, "1F1B2E") and same(P.E11.scythe, "A0A8C0"), "Reaper")
	expect(same(P.E12.bright, "4DD2FF") and same(P.E12.soft, "BFE9FF") and same(P.E12.body, "1E6F8F"), "Tether")
	expect(same(P.E13.coin, "F4D35E") and same(P.E13.mint, "A8F0B8") and same(P.E13.body, "2E8B57"), "Mint")
	expect(same(P.E14.body, "F2A900") and same(P.E14.ring, "FFF3B0") and same(P.E14.bolt, "FFE066"), "Surge")
end)

test("cue emitter specs validate and every cue stays in budget (<= 6 emitters, ~150 live, <= 12 parts)", function()
	local specs = {
		Cues.E11.merge,
		Cues.E12.merge,
		Cues.E13.merge,
		Cues.E13.popEmit,
		Cues.E14.merge,
		Cues.E14.strikeEmit,
		Cues.E14.speedLines,
	}
	for i, spec in specs do
		expectEq(FxCore.validateSpec(spec), nil, "cue spec " .. i)
	end
	for _, id in IDS do
		expect(Styles.PARTS[id] <= 12, id .. " parts " .. Styles.PARTS[id])
	end
end)

test("one bolt: the Surge projectile is not a bolt mesh, strikes never overlap", function()
	expect(RarityStyles.Profiles.E14.core.mesh ~= "Arc_Bolt", "projectile is a streak")
	local busy = 0
	local a, b
	a, busy = Styles.strikeSlot(10, busy)
	b, busy = Styles.strikeSlot(10, busy) -- two Surges firing in the same frame
	expectNear(a, 10 + Cues.E14.telegraph, 1e-9, "first strike after the telegraph")
	expect(b >= a + Cues.E14.strike, "second waits for the first bolt to go")
	local c = Styles.strikeSlot(20, busy)
	expectNear(c, 20 + Cues.E14.telegraph, 1e-9, "a later strike is not delayed")
end)

test("Surge cycle = 8.0 s: telegraph 0.3, strike 0.1, buff 6.0 (warning last 0.5), idle 1.6", function()
	local s = Cues.E14
	expectNear(s.telegraph + s.strike + s.buff + s.idle, s.interval, 1e-9, "start to start")
	expectEq(s.interval, 8.0, "interval")
	expectEq(s.warn, 0.5, "warning")
	-- server: buff end = marker + 0.4 + 6.0; client phases from the marker
	local untilAt = s.telegraph + s.strike + s.buff
	local function at(t)
		return Styles.surgePhase(t, untilAt - t, s.telegraph)
	end
	expectEq(at(0.1), "telegraph", "0.1")
	expectEq(at(0.35), "strike", "0.35")
	expectEq(at(3), "buff", "3")
	expectEq(at(6.0), "warning", "6.0")
	expectEq(at(6.5), "done", "6.5")
end)

test("warning flicker: High alternates, Low / reduced motion fades once (no flashes)", function()
	local function rises(low)
		local n, last = 0, nil
		for i = 0, 50 do
			local v = Styles.warnOpacity(0.5 - i * 0.01, low)
			if last and v > last + 1e-9 then
				n += 1
			end
			last = v
		end
		return n
	end
	expectEq(rises(true), 0, "low: one monotonic dim")
	expect(rises(false) >= 2, "high: flickers")
	expect(rises(false) <= Cues.E14.warnHz, "high: at most warnHz rises in the 0.5 s window")
end)

test("Mint: pop 0.15, flight 0.5, label 0.6 from arrival; HUD lags the credit 0.65 s; linear fill", function()
	expectNear(Styles.mintLag(), 0.65, 1e-9, "lag")
	expectEq((Styles.mintPhase(0.1)), "pop", "pop")
	expectEq((Styles.mintPhase(0.4)), "flight", "flight")
	expectEq((Styles.mintPhase(0.7)), "label", "label starts at arrival")
	expectEq((Styles.mintPhase(1.3)), "done", "done")
	expectNear(Styles.mintFill(105, 110, 10), 0.5, 1e-9, "half")
	expectEq(Styles.mintFill(95, 110, 10), 0, "clamped low")
	expectEq(Styles.mintFill(111, 110, 10), 1, "clamped high")
	expectNear(Styles.mintFill(105, 110, nil), 0.5, 1e-9, "display fallback period")
	expectEq(Styles.mintFill(105, nil, 10), 0, "no timer yet")
end)

test("Reaper ring: one segment per hit at landing, all four on the chunk hit, reset after the drain", function()
	local land = 0.3
	expectEq(Styles.reaperLit(1, false, 0.1, land, false), 0, "hit 1 before landing")
	expectNear(Styles.reaperLit(1, false, land + 0.05, land, false), 0.5, 1e-9, "fills over 0.1 s")
	expectEq(Styles.reaperLit(3, false, 1, land, false), 3, "3 lit")
	expectEq(Styles.reaperLit(4, true, 0.2, land, false), 4, "chunk hit: full")
	expectEq(Styles.reaperLit(4, true, land + 0.39, land, false), 4, "full during the drain")
	expectEq(Styles.reaperLit(4, true, land + 0.4 + 0.15, land, false), 0, "reset in 0.15 s")
	expectEq(Styles.reaperLit(2, false, land + 0.01, land, true), 2, "reduced motion snaps")
	local chords = Styles.ringChords()
	expectEq(#chords, 8, "4 arcs x 2 chords")
	local segs = {}
	for _, c in chords do
		segs[c.segment] = (segs[c.segment] or 0) + 1
	end
	expect(segs[1] == 2 and segs[4] == 2, "two per arc")
	local gap = chords[3].angle - chords[2].angle - math.rad(35)
	expectNear(gap, math.rad(20), 1e-6, "20 degree gaps")
	local start, dur = Styles.reaperSweep(1.0)
	expectNear(start + dur, 1.0, 1e-9, "sweep ends on the landing")
	expectNear(dur, 0.15, 1e-9, "sweep 0.15 s")
	local _, short = Styles.reaperSweep(0.2)
	expect(short < 0.15, "scaled for short flights")
	expectNear(Styles.ghostLeft(0, false), 1, 1e-9, "ghost full at landing")
	expectNear(Styles.ghostLeft(0.4, false), 0, 1e-9, "drained in 0.4 s")
	expectEq(Styles.ghostLeft(0.2, true), 0, "reduced: 0.15 s flash")
end)

test("Tether: triangle for 3, one thread for 2; shares pair the hit enemy with each paid one", function()
	expectEq(#Styles.tetherEdges(3), 3, "triangle")
	expectEq(#Styles.tetherEdges(2), 1, "pair")
	expectEq(#Styles.tetherEdges(1), 0, "none")
	local s = Styles.shares(7, { 8, 30, 9, 15 })
	expectEq(#s, 2, "two shares")
	expect(s[1][1] == 7 and s[1][2] == 8 and s[1][3] == 30, "first")
	expect(s[2][2] == 9 and s[2][3] == 15, "second")
	expectEq(#Styles.shares(7, nil), 0, "no Sh")
end)

test("merge cue: pip grew and the result is one of these dice", function()
	expect(Styles.isMerge({ T = "C01", P = 2 }, { T = "E11", P = 3 }), "merge into Reaper")
	expect(not Styles.isMerge(nil, { T = "E11", P = 1 }), "placement")
	expect(not Styles.isMerge({ T = "E11", P = 3 }, { T = "E11", P = 3 }), "unchanged")
	expect(not Styles.isMerge({ T = "E11", P = 2 }, { T = "C01", P = 3 }), "other die")
end)

test("empty board cells arrive as false: isMerge never indexes them", function()
	local entry = { T = "E11", P = 2 }
	expect(not Styles.isMerge(false, entry), "false before")
	expect(not Styles.isMerge(entry, false), "false now")
	expect(not Styles.isMerge(false, false), "both false")
end)
