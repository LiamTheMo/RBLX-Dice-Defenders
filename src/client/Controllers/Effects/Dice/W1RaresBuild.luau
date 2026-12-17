--!strict
-- Shared layer builders of the World 1 Rare profiles R01-R04 (pure data, no Instances). Adds the one thing the four dice
-- repeat, the basic-shot flight (head + comet tail + two trailing motes), on top of W1CommonsBuild.
local W1CommonsBuild = require(script.Parent.W1CommonsBuild)

local W1RaresBuild = {}

W1RaresBuild.em = W1CommonsBuild.em
W1RaresBuild.decal = W1CommonsBuild.decal
W1RaresBuild.light = W1CommonsBuild.light
W1RaresBuild.merge = W1CommonsBuild.merge
W1RaresBuild.summon = W1CommonsBuild.summon

-- Flight beat (400 ms): head sprite, CometTail ramp -> deep, two trailing motes. Every layer rides the bolt, aimed Front with
-- the trail offset behind the head (memory vfx-trail-orientation-rule). headOrient = "VelocityParallel" for lance-like heads, nil for
-- round stamps that face the camera.
function W1RaresBuild.flight(
	headTex: string,
	headSize: number,
	headOrient: string?,
	hot: { string },
	ramp: { string },
	mote: string
): { [string]: any }
	local em = W1CommonsBuild.em
	return {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", headTex, "low", 0, 400, headSize, hot, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.25,
				speed = 1.5,
				emit_dir = "Front",
				orient = headOrient,
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				neon = false,
			}),
			em("fl_tail", "TRAIL", "CometTail", "low", 0, 400, 2.4, ramp, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.6,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.3 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_motes", "SPARKS", mote, "full", 0, 400, 0.3, hot, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				neon = true,
			}),
		},
	}
end

return W1RaresBuild
