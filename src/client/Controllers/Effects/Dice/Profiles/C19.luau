--!strict
-- Mender: mint sparks, plus signs and a clock ring for timer restoration.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#F4FFF8", "#6FD6A0", "#2E5A46"
local RAMP = { HOT, MID, COOL }

local function spark(id: string, size: number, n: number)
	return M.pop(id, "Sparkle4", RAMP, size, "ManaMote", RAMP, n)
end

local function restore(id: string, size: number, symbol: string)
	return {
		name = id,
		dur_ms = 650,
		layers = {
			em(id .. "_ring", "RING", "TickRing", "low", 0, 430, size, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.43,
				size_start = size * 0.35,
				emit_dir = "Top",
				orient = "VelocityPerpendicular",
				neon = true,
			}),
			{
				id = id .. "_plus",
				role = "BADGE",
				kind = "text",
				tier = "low",
				start_ms = 0,
				dur_ms = 650,
				curves = { size = "backOut", alpha = "linearOut" },
				colors = { HOT, MID },
				size_studs = { 2, 1.2, 2 },
				count = 0,
				text = symbol,
				anchor = "die",
			},
		},
	}
end

return {
	schema = 2,
	id = "C19",
	name = "Mender",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { patch = { 1 }, reverse = { 2 }, mend = { 3 }, reversal = { 4 } },
	beats = {
		idle = M.idle("KA_Plus", RAMP, 1.15, nil, true),
		fire = M.fire("KA_Plus", RAMP, 1.4),
		flight = M.flight("Sparkle4", "ThinStreak", RAMP, RAMP, 1.4, 1.8, 0.28),
		hit = { normal = spark("normal", 1.3, 2), heavy = spark("heavy", 1.7, 3), boss = spark("boss", 2.3, 4) },
		ability = {
			restore("patch", 3.1, "+"),
			M.signal("reverse", "Ripple", RAMP, 4.5, "KA_Plus", RAMP, 4),
			restore("mend", 3.9, "+1"),
			restore("reversal", 4.5, "↶"),
		},
		merge = B.merge("c19", RAMP, HOT, "Sparkle4"),
		summon = B.summon("c19", RAMP, "ManaMote"),
	},
}
