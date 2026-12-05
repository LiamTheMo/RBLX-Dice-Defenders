-- R05 Beacon profile: schema, impact stages, persistent client-only links (no invented timer), no text/mesh.
-- NOT covered (needs a Studio playtest): beam read on the board, hold glow, ring on bright ground, phone look.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R05 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R05 = require(game:GetService("ServerStorage").TestSupport.LegacyR05)

local PHASES = { launch = R05.launch, impact = R05.impact, pre = R05.pre, proc = R05.proc, status = R05.status }

test("R05 schema valid", function()
	expectEq(Dice.validate("R05", R05), nil, "valid profile")
	expectEq(Layers.validateTravel(R05.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("R05 no text or mesh layers; one-shots end by 1.2 s; only `pre` holds", function()
	for name, phase in PHASES do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "text" and layer.kind ~= "mesh", name .. "." .. e.layer .. " no text/mesh")
			if not layer.hold then
				expect(e.t + Layers.duration(layer) <= 1200, e.layer .. " ends by 1.2 s")
			end
			expect(layer.hold == nil or name == "pre", name .. "." .. e.layer .. " hold only in pre")
		end
	end
end)

test("R05 hit stages: flash at 0, ring at +100, over soon after", function()
	local at = {}
	for _, e in R05.impact.timeline do
		at[e.layer] = e.t
	end
	expectEq(at.core, 0, "hit")
	expectEq(at.ring, 100, "expand")
	expectEq(#Loop.plan(R05.impact, 0), 6, "all six stages pending at age 0")
	expectEq(#Loop.plan(R05.impact, 700), 0, "over")
end)

test("R05 links: client-only, replayed not timed, at most 4, sustain overlaps and tapers", function()
	expectEq(R05.linkCount(nil), 0, "no neighbours")
	expectEq(R05.linkCount(0), 0, "none")
	expectEq(R05.linkCount(3), 3, "three occupied")
	expectEq(R05.linkCount(9), 4, "capped at orthogonal 4")
	expect(R05.LINK_REPLAY_MS < R05.LINK_BEAM_MS, "replay overlaps the previous beam")
	expectEq(#Loop.plan(R05.status, 0), 2, "two ribbons")
	expectEq(#Loop.plan(R05.status, R05.LINK_BEAM_MS + 50), 0, "link fades on its own after the last replay")
	expectEq(#Loop.plan(R05.proc, 0), 3, "two ribbons + neighbour pulse")
	local w = R05.status.layers.glow.width
	expect(w[#w][2] < w[1][2], "tapers at the end")
end)

test("R05 Low / reduced-motion flags and curves", function()
	expectEq(R05.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(R05.impact.layers.rim.spark, true, "rim dropped when reduced")
	expectEq(R05.pre.layers.aura.hold, true, "aura is a hold layer")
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
