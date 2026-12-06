-- R07 Tithe profile: schema, ordered timelines, server-driven payout (Tt, never 25), cheap kill / other seat show
-- nothing, blank coins, no mesh layers. NOT covered (needs a Studio playtest): squashed-dot coin read, light cone read,
-- Highlight flash feel, bright-ground, phone and reduced-motion appearance, HUD coin flight (MpFlight, unchanged).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R07 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R07 = require(game:GetService("ServerStorage").TestSupport.LegacyR07)

local PHASES = { launch = R07.launch, impact = R07.impact, proc = R07.proc, merge = R07.merge }

test("R07 schema valid", function()
	expectEq(Dice.validate("R07", R07), nil, "valid profile")
	expectEq(Layers.validateTravel(R07.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("R07 timelines ordered, one-shot <= 1.2 s (merge <= 1.8 s), no mesh layers", function()
	for name, phase in PHASES do
		local limit = if name == "merge" then 1800 else 1200
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "mesh", name .. "." .. e.layer .. " is not a mesh layer")
			expect(e.t + Layers.duration(layer) <= limit, name .. "." .. e.layer .. " ends in time")
		end
	end
end)

test("R07 impact: flash is the brightest short frame, emitter + one highlight", function()
	expect(R07.impact.layers.flash.lifetime <= 0.12, "flash <= ~3 frames")
	expect(R07.impact.layers.flash.transparency[1][2] == 0, "flash opaque on frame one")
	expectEq(R07.impact.layers.hit.kind, "highlight", "enemy hit-flash")
	expect(#Loop.plan(R07.impact, 0) == 5 and #Loop.plan(R07.impact, 400) == 0, "plays once, over by 400 ms")
end)

test("R07 payout follows the server: Tt text, nothing for cheap kills or other seats", function()
	expectEq(R07.payoutText(7), "+7 MP", "server value")
	expectEq(R07.payoutText(25), "+25 MP", "cap value is just a server value")
	expectEq(R07.payoutText(0), nil, "no payout, no label")
	expectEq(R07.payoutText(nil), nil, "cheap kill (base MP < 4): server sends no Tt")
	expect(R07.shouldPlay({ Tt = 3, Ts = 1 }, 1), "paying kill, local seat")
	expect(not R07.shouldPlay({ Ts = 1 }, 1), "cheap kill: no coins")
	expect(not R07.shouldPlay({ Tt = 0, Ts = 1 }, 1), "zero payout: no coins")
	expect(not R07.shouldPlay({ Tt = 3, Ts = 2 }, 1), "other seat: nothing on this client")
	expect(not R07.shouldPlay(nil, 1), "no record")
	local fmt = R07.proc.layers.label.format
	expectEq(fmt({ tt = 9 }), "+9 MP", "label uses ctx.tt")
	expectEq(fmt({}), nil, "no ctx.tt, no label")
	expectEq(R07.coinCount(false), 6, "1 bonus + 5 small")
	expectEq(R07.coinCount(true), 2, "Low: bonus + 1")
end)

test("R07 payout timeline: coins at 0, label as they land (0.45 s), 0.60 s float", function()
	local at = {}
	for _, e in R07.proc.timeline do
		at[e.layer] = e.t
	end
	expectEq(at.coins, 0, "coins spawn at the kill")
	expectEq(at.label, R07.PAYOUT_MS, "label after the 0.45 s arc")
	expectEq(R07.proc.layers.label.dur, 600, "label float 0.60 s")
	expect(R07.proc.layers.bonus.size[1][2] > R07.proc.layers.coins.size[1][2], "bonus coin larger")
end)

test("R07 merge: cone, coin shower, ground ring, glints", function()
	local n = 0
	for _ in R07.merge.layers do
		n += 1
	end
	expectEq(n, 4, "cone + coins + ring + glints")
	expectEq(R07.merge.layers.ring.orientation, "VelocityPerpendicular", "ring lies flat")
	expectEq(R07.merge.layers.coins.burst, 12, "~12 coins")
end)

test("R07 Low / reduced-motion flags and curves", function()
	expectEq(R07.impact.layers.rays.low, "skip", "rays skipped on Low")
	expectEq(R07.impact.layers.glints.spark, true, "glints dropped when reduced")
	expectEq(R07.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(R07.proc.layers.coins.low, "halve", "coins halved on Low")
	for _, phase in PHASES do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
				expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keypoints")
			end
		end
	end
end)
