-- M02 Eclipse / S02 Doomsday client effects (StylesMythicSecret): registration, emitter budgets, the brief's timings,
-- readability caps (lane dim 0.45, tint <= 0.6, <= 3 flashes/s), sigil geometry rules and the no-spoke corona.
-- The Instance side (MythicSecretFx) needs a Studio pass; only its pure inputs are covered here.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local RarityStyles = require(Effects.RarityStyles)
local NewDiceStyles = require(Effects.NewDiceStyles)
local S = require(Effects.NewDice.StylesMythicSecret)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local ECL, DOOM = S.Eclipse, S.Doomsday

test("M02 / S02 register through NewDiceStyles and merge into RarityStyles", function()
	for _, id in { "M02", "S02" } do
		expect(NewDiceStyles.profiles[id] ~= nil, id .. " profile registered")
		local style = RarityStyles.Styles[id]
		expect(style ~= nil and style.profile == RarityStyles.Profiles[id], id .. " style uses its profile")
		local profile = RarityStyles.Profiles[id]
		expect(FxMeshes[profile.core.mesh] ~= nil, id .. " core mesh")
		expect(FxMeshes[profile.core.heart.mesh] ~= nil, id .. " heart mesh")
		local parts = 0
		for _, layer in profile.impact do
			expect(FxMeshes[layer.mesh] ~= nil, id .. " impact mesh " .. layer.mesh)
			parts += layer.count or 1
		end
		expect(parts <= 12, id .. " hit parts " .. parts)
		expectEq(FxCore.validateSpec(profile.emitters), nil, id .. " impact emitters")
	end
	expectEq(RarityStyles.Styles.M02.name, "Eclipse", "M02 name")
	expectEq(RarityStyles.Styles.S02.name, "Doomsday", "S02 name")
end)

test("ability and merge cues pass the emitter caps, also stacked with the impact spec", function()
	for name, spec in S.Cues do
		expectEq(FxCore.validateSpec(spec), nil, name)
	end
	for id, spec in S.Merge do
		expectEq(FxCore.validateSpec(spec), nil, id .. " merge")
	end
	local function live(spec)
		local n = 0
		for _, layer in spec do
			n += FxCore.layerLive(layer, layer.burst or 0, layer.rate or 0)
		end
		return n, #spec
	end
	local eLive, eLayers = live(S.Cues.eclipsePulse)
	local hLive, hLayers = live(S.Profiles.M02.emitters)
	expect(eLive + hLive <= FxCore.LIVE_PER_EFFECT and eLayers + hLayers <= 6, "Eclipse pulse + hit within one budget")
	local dLive, dLayers = live(S.Cues.doomStrike)
	local sLive, sLayers = live(S.Profiles.S02.emitters)
	expect(
		dLive + sLive <= FxCore.LIVE_PER_EFFECT and dLayers + sLayers <= 6,
		"Doomsday strike + hit within one budget"
	)
	for _, spec in { S.Cues.eclipsePulse, S.Cues.doomStrike } do
		for _, layer in spec do
			expect(layer.spark or layer.flash, "every ability layer is gated by reduced motion")
		end
	end
end)

test("Eclipse timings: 0.4 + 5.0 + 0.5 + 9.1 = 15 s, lane dims to 0.45 and clears", function()
	expectNear(ECL.telegraph + ECL.active + ECL.fade + ECL.cooldown, 15, 1e-9, "cycle")
	expectEq(S.laneDim(-0.1, false), 0, "before")
	expectEq(S.laneDim(0, false), 0, "telegraph start")
	expectNear(S.laneDim(0.2, false), 0.45 * 0.25, 1e-9, "quadIn telegraph")
	expectEq(S.laneDim(0.4, false), 0.45, "window start")
	expectEq(S.laneDim(5.39, false), 0.45, "window end")
	expectEq(S.laneDim(5.9, false), 0, "fade end")
	expectEq(S.laneDim(5.4 + 0.15, true), 0, "reduced fade 0.15 s")
	local peak = 0
	for i = 0, 1600 do
		peak = math.max(peak, S.laneDim(i / 100, false), S.laneDim(i / 100, true))
	end
	expect(peak <= 0.45 + 1e-9, "lane dim never above 0.45")
end)

test("Eclipse corona: expands over the telegraph, pulses each 1 s, smooth ring only", function()
	local r0 = S.corona(0.0, false)
	local r1 = S.corona(0.4, false)
	expect(r0 ~= nil and r0 < 1, "starts at the die")
	expectNear(r1, ECL.coronaRadius, 1e-6, "full radius at window start")
	local bumped = S.corona(1.4 + ECL.pulseDur / 2, false)
	expectNear(bumped, ECL.coronaRadius + ECL.pulseGrow, 1e-6, "pulse peak")
	expectNear(S.corona(1.9, false), ECL.coronaRadius, 1e-6, "rests between pulses")
	expectEq(S.corona(5.9, false), nil, "gone after the fade")
	for _, t in { 0, 1.55, 3, 5.45 } do
		expectEq(S.corona(t, true), if t < 5.4 + ECL.reducedFade then ECL.reducedRadius else nil, "reduced: static")
	end
	expectEq(S.pulsesDue(1.39), 0, "no pulse in the telegraph")
	expectEq(S.pulsesDue(5.4), 5, "five pulses")
	for i = 2, #ECL.pulses do
		expectNear(ECL.pulses[i] - ECL.pulses[i - 1], 1, 1e-9, "1 s steps")
	end
	for _, layer in S.Profiles.M02.impact do
		expect(string.find(layer.mesh, "Star") == nil, "M02 uses no rayed star mesh: " .. layer.mesh)
	end
	expect(S.Cues.eclipsePulse[1].texture ~= "star" and S.Cues.eclipsePulse[1].texture ~= "flare", "no rayed sprites")
end)

test("Eclipse timer arc fills over the 9.1 s cooldown", function()
	expectEq(S.arc(0), 0, "empty in the telegraph")
	expectEq(S.arc(5.9), 0, "empty at fade end")
	expectNear(S.arc(5.9 + 9.1 / 2), 0.5, 1e-9, "half")
	expectEq(S.arc(15), 1, "full at the next cycle")
end)

test("Doomsday countdown, sigil draw-in, strike tint and shock timings", function()
	local dm = 100
	expectEq(S.doomFill(dm - 30, dm), 0, "countdown start")
	expectNear(S.doomFill(dm - 30 + 14.5, dm), 0.5, 1e-9, "linear")
	expectEq(S.doomFill(dm - 1, dm), 1, "full at the telegraph")
	local tele0 = dm - DOOM.telegraph
	local draw0 = S.sigil(tele0, tele0, nil, false)
	local draw1, op1 = S.sigil(tele0 + 1, tele0, nil, false)
	expectEq(draw0, 0, "sigil starts undrawn")
	expect(draw1 == 1 and op1 == 1, "sigil fully drawn at the strike")
	local drawStill, opStill = S.sigil(tele0 + 0.15, tele0, nil, true)
	expect(drawStill == 1 and opStill < 1, "Low / reduced: fades in instead of drawing")
	local _, gone = S.sigil(dm + 0.25 + DOOM.sigilFadeOut, tele0, dm, false)
	expectNear(gone, 0, 1e-9, "sigil gone after the strike")
	expectNear(S.tint(dm + 0.25 + 0.6, tele0, dm, false), 0, 1e-9, "tint gone 0.6 s after the shockwave")
	expect(S.tint(dm + 0.25 + 0.3, tele0, dm, false) > 0, "tint still fading into the next cycle")
	local u, op = S.shock(0.25)
	expect(u == 1 and op > 0, "shock reaches the lane edge at 0.25 s")
	expectEq(S.shock(0.4), nil, "shock done")
end)

test("full-screen tint stays subtle: <= 0.6 always, <= 0.2 under reduced motion", function()
	local tele0, strike = 10, 11
	for i = 0, 400 do
		local now = 9 + i / 100
		local a = S.tint(now, tele0, if now >= strike then strike else nil, false)
		local r = S.tint(now, tele0, if now >= strike then strike else nil, true)
		expect(a <= 0.6 and a <= DOOM.tintPeak + 1e-9, "tint " .. a)
		expect(r <= 0.2 + 1e-9, "reduced tint " .. r)
	end
end)

test("sigil = ONE tapering spiral: ~430 degrees, no 3-fold or 4-fold symmetry, no hooks, no hub", function()
	local turn = math.rad(430)
	local pcs = S.sigilSpiral(9.4, 5.6, turn, 0.3, 1.1, 0.12)
	expect(#pcs >= 5 and #pcs <= 6, "5 pieces of <= 90 degrees")
	local function rad(p)
		return math.sqrt(p.x ^ 2 + p.z ^ 2)
	end
	expectNear(rad(pcs[1].p0), 9.4, 1e-6, "starts at the outer radius")
	expectNear(rad(pcs[#pcs].p1), 5.6, 1e-6, "ends at the inner radius (empty centre)")
	expectEq(pcs[1].f0, 0, "draw share starts at 0")
	expectEq(pcs[#pcs].f1, 1, "draw share ends at 1")
	expect(pcs[1].w0 > 1 and pcs[#pcs].w1 < 0.2, "thick outer end, thin tip")
	local last = -1
	for i, a in pcs do
		if i > 1 then
			expectNear(a.p0.x, pcs[i - 1].p1.x, 1e-6, "pieces join x")
			expectNear(a.p0.z, pcs[i - 1].p1.z, 1e-6, "pieces join z")
			expectNear(a.f0, pcs[i - 1].f1, 1e-9, "draw shares are contiguous")
		end
		expect(rad(a.p1) < rad(a.p0), "radius shrinks along the whole spiral (a spiral, never a closed curl)")
		expectNear(a.d0.x ^ 2 + a.d0.z ^ 2, 1, 1e-6, "unit tangent")
		expect(a.c0 > 0 and a.c1 > 0, "forward control points")
		expect(a.f1 > last, "increasing")
		last = a.f1
	end
	-- no 3-fold or 4-fold symmetry: radius is a strictly monotone function of angle, and the turn is not a multiple of 120 / 90
	expect(
		math.abs(math.deg(turn) % 120) > 5 and math.abs(math.deg(turn) % 90) > 5,
		"turn is no multiple of 120 or 90 degrees"
	)
end)

test("beam draw-in keys are valid NumberSequence keys", function()
	for _, case in { { 0, 1 }, { 0.5, 0.9 }, { 1, 0.5 }, { 0.999, 1 }, { 0.0005, 1 } } do
		local keys = S.drawKeys(case[1], case[2])
		expectEq(keys[1][1], 0, "first key at 0")
		expectEq(keys[#keys][1], 1, "last key at 1")
		expect(#keys <= 16, "fits 16 beam segments")
		for i = 2, #keys do
			expect(keys[i][1] > keys[i - 1][1], "strictly increasing")
		end
		for _, k in keys do
			expect(k[2] >= 0 and k[2] <= 1, "transparency in range")
		end
	end
end)

test("flash gate keeps pulses and strike flashes at <= 3 per second", function()
	local gate = S.newFlashGate(1 / 3)
	local fired = 0
	for frame = 0, 59 do
		if gate(frame / 60) then
			fired += 1
		end
	end
	expect(fired <= 3, "flashes in one second: " .. fired)
	expect(fired >= 1, "the first flash plays")
end)

test("lane dim plates: <= 3 route segments per seat on every map", function()
	for _, arena in { "Solo", "Coop", "Duel" } do
		for seat = 1, 2 do
			expect(#Layout.Path(seat, arena) - 1 <= 3, arena .. " seat " .. seat)
		end
	end
end)

test("palettes follow the brief", function()
	local function same(a, hexValue)
		local b = Color3.fromHex(hexValue)
		return math.abs(a.R - b.R) < 1e-6 and math.abs(a.G - b.G) < 1e-6 and math.abs(a.B - b.B) < 1e-6
	end
	expect(same(S.Colors.eclDark, "0B0B1E") and same(S.Colors.eclGold, "F5C542"), "M02")
	expect(same(S.Colors.eclOrange, "FF9F1C"), "M02 orange")
	expect(same(S.Colors.doomBody, "101628") and same(S.Colors.doomRed, "32D9E6"), "S02")
	expect(same(S.Colors.doomGold, "6A86BC"), "S02 gold")
end)

test("Doomsday sigil: strike time follows the server Dm, built early, drawn for the whole 1 s", function()
	expectEq(S.strikeTime(100, 100.8), 100, "late marker still strikes at Dm")
	expectEq(S.strikeTime(100, 99.4), 100, "early marker too")
	expectEq(S.strikeTime(100, 105), 105, "stale Dm ignored")
	expectEq(S.strikeTime(nil, 7), 7, "no Dm: receipt time")
	expect(S.sigilBuildAt(100) < 100 - S.Doomsday.telegraph, "beams exist before the draw-in")
	local tele0 = 100 - S.Doomsday.telegraph
	local strike = S.strikeTime(100, 100.8)
	for _, dt in { 0.05, 0.3, 0.6, 0.95 } do
		local draw, op = S.sigil(tele0 + dt, tele0, strike, false)
		expect(draw > 0 and op > 0, "visible and drawing at strike - " .. (1 - dt))
	end
	expect(S.tint(tele0 - 0.3, tele0, nil, false) == 0, "no tint before tele0")
end)

test("sigil ribbons are lifted above the dice tops", function()
	expect(S.SIGIL_LIFT >= 3, "lift " .. S.SIGIL_LIFT)
end)
